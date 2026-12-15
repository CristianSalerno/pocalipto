extends RefCounted
## CONVERSACIÓN CON UN SUPERVIVIENTE (PS-02).
## Aquí se decide qué te dice cada persona y qué pasa con cada respuesta.
## La ventana que lo enseña es scripts/ventana_dialogo.gd.
## Los textos propios de cada persona (quién es, qué necesita, qué te da...) están en
## datos/supervivientes.gd. Aquí van los textos comunes según su carácter.
##
## Cada persona tiene una CONFIANZA (de -100 a 100) que sube si le ayudas o le hablas bien
## y baja si le amenazas. Servirá para poder aliarse con ella más adelante (PS-03).
##
## Respuestas posibles:
##   "¿Quién eres?"            -> se presenta (la primera vez sube un poco la confianza)
##   "¿Qué sabes de por aquí?" -> te cuenta un rumor (los hostiles, solo si se fían de ti)
##   "¿Necesitas algo?"        -> te pide un objeto; si se lo das, te da algo a cambio
##   "¿Quieres venir conmigo?" -> si se fía bastante de ti, se viene contigo (PS-03, aliado)
##   "Dame lo que lleves."     -> le amenazas: se enfada y ya no querrá hablar contigo
## Si ya va contigo (aliado), las respuestas son otras: "Sígueme" / "Quédate aquí vigilando",
## "¿Cómo estás?", "¿Qué sabes de por aquí?", "Separémonos" y "Nada, sigamos".
##   "Adiós."                  -> termina

const Objetos = preload("res://datos/objetos.gd")

## Cuánto se fían de ti al principio, según su carácter
const CONFIANZA_INICIAL := {"amable": 15, "desconfiado": 0, "hostil": -10}

const SALUDOS := {
	"amable": ["Hola... ¿estás bien? No te había visto nunca por aquí.", "¡Eh, hola otra vez!", "¡Eres tú! Me alegro de verte con vida."],
	"desconfiado": ["No te acerques más. ¿Qué quieres?", "Otra vez tú. ¿Qué pasa?", "Ah, eres tú. Contigo no hay problema."],
	"hostil": ["¿Qué miras? Habla rápido.", "Tú otra vez...", "Vale. Tú eres de fiar. ¿Qué quieres?"],
}

var persona: Node  # el superviviente (scripts/3d/superviviente_3d.gd)
var mundo: Node
var veces_hablado := 0
var se_ha_presentado := false
var rumor_siguiente := 0


func _init(quien: Node, el_mundo: Node) -> void:
	persona = quien
	mundo = el_mundo


## Lo primero que te dice al hablarle.
func empezar() -> Dictionary:
	if persona.aliado:
		veces_hablado += 1
		return _pantalla("¿Qué hacemos?" if persona.orden == "seguir" else "Todo tranquilo por aquí. ¿Qué necesitas?")
	var saludos: Array = SALUDOS.get(persona.caracter, SALUDOS["amable"])
	var t: String = saludos[0]
	if veces_hablado > 0:
		t = saludos[2] if persona.confianza >= 40 else saludos[1]
	veces_hablado += 1
	return _pantalla(t)


## Tú eliges una respuesta: devuelve lo siguiente que pasa ({} = se acaba la conversación).
func elegir(id: String) -> Dictionary:
	match id:
		"quien":
			if not se_ha_presentado:
				se_ha_presentado = true
				_cambiar_confianza(5)
			return _pantalla(persona.presentacion)
		"rumor":
			if persona.caracter == "hostil" and persona.confianza < 20:
				return _pantalla("¿Información? Eso se paga. Y no veo que traigas nada.")
			if persona.frases.is_empty():
				return _pantalla("No sé nada que tú no sepas.")
			var t: String = persona.frases[rumor_siguiente % persona.frases.size()]
			rumor_siguiente += 1
			return _pantalla(t)
		"necesitas":
			if persona.ayudado:
				return _pantalla("Ya me ayudaste antes. No lo olvido.")
			return _pantalla_pedir()
		"dar":
			return _dar()
		"no_tengo":
			var t := "Vaya... Bueno, si encuentras, ya sabes dónde estoy."
			if persona.caracter == "hostil":
				t = "Entonces no me hagas perder el tiempo."
			return _pantalla(t)
		"volver":
			return _pantalla("¿Algo más?")
		"amenazar":
			return _amenazar()
		"unirse":
			return _unirse()
		"seguir":
			persona.seguirte()
			return _pantalla("Vale, voy contigo. Tú delante.")
		"vigilar":
			persona.vigilar_aqui()
			return _pantalla("Me quedo aquí. Si viene alguno, se las verá conmigo. Y si pasa algo, te aviso.")
		"como_estas":
			return _pantalla(_como_esta())
		"separarse":
			persona.dejar_de_ser_aliado()
			return _pantalla("Entendido. Si me necesitas, ya sabes dónde encontrarme.")
		"adios":
			persona.decir(_despedida(), 2.5)
			return {}
		"irse":
			return {}
	return {}


## La pantalla normal: lo que te dice y las respuestas de siempre.
func _pantalla(t: String) -> Dictionary:
	if persona.aliado:
		return _pantalla_aliado(t)
	var opciones := [
		{"texto": "¿Quién eres?", "id": "quien"},
		{"texto": "¿Qué sabes de por aquí?", "id": "rumor"},
		{"texto": "¿Necesitas algo?", "id": "necesitas"},
		{"texto": "¿Quieres venir conmigo?", "id": "unirse"},
		{"texto": "Dame todo lo que lleves. Ya.", "id": "amenazar"},
		{"texto": "Adiós.", "id": "adios"},
	]
	return {"texto": t, "opciones": opciones}


## Te pide un objeto. Si lo llevas en la mochila, puedes dárselo.
func _pantalla_pedir() -> Dictionary:
	var nombre_obj := _nombre(persona.pide)
	var tienes: int = mundo.mochila.cantidad(nombre_obj)
	var opciones := []
	if tienes > 0:
		opciones.append({"texto": "Toma, quédatelo.  (dar 1 %s · tienes %d)" % [nombre_obj.to_lower(), tienes], "id": "dar"})
	else:
		opciones.append({"texto": "No tengo, lo siento.  (no llevas %s)" % nombre_obj.to_lower(), "id": "no_tengo", "apagada": true})
	opciones.append({"texto": "Hablemos de otra cosa.", "id": "volver"})
	return {"texto": persona.pide_frase, "opciones": opciones}


func _dar() -> Dictionary:
	var nombre_obj := _nombre(persona.pide)
	if mundo.mochila.quitar(nombre_obj, 1) <= 0:
		return _pantalla_pedir()
	persona.ayudado = true
	_cambiar_confianza(35)
	var t: String = persona.gracias
	var regalo: Dictionary = persona.regalo
	if not regalo.is_empty():
		var tipo: String = regalo["tipo"]
		var cuantos: int = regalo["cuantos"]
		var metidos: int = mundo.recoger(tipo, cuantos)
		mundo.soltar_en_suelo(tipo, cuantos - metidos)  # lo que no cabe, al suelo
		t += "  (Te da %d × %s)" % [cuantos, _nombre(tipo).to_lower()]
	return _pantalla(t)


## Amenazar: según su carácter, te da algo y huye, huye sin más, o te planta cara.
## Después de esto ya no querrá hablar contigo.
func _amenazar() -> Dictionary:
	_cambiar_confianza(-60)
	persona.enfadado = true
	var t := ""
	match persona.caracter:
		"amable":
			t = "¡Vale, vale! ¡Toma, pero no me hagas daño!"
			var metidos: int = mundo.recoger("l", 1)
			mundo.soltar_en_suelo("l", 1 - metidos)
			t += "  (Te tira una lata de comida y sale corriendo)"
			persona.huir_de_ti()
		"desconfiado":
			t = "Sabía que no eras de fiar. Ni se te ocurra seguirme."
			persona.huir_de_ti()
		_:
			t = "Inténtalo y verás lo que pasa. Largo de aquí."
	return {"texto": t, "opciones": [{"texto": "Irte.", "id": "irse"}]}


## Si va contigo (aliado): darle órdenes.
func _pantalla_aliado(t: String) -> Dictionary:
	var opciones := []
	if persona.orden == "vigilar":
		opciones.append({"texto": "Ven conmigo. Sígueme.", "id": "seguir"})
	else:
		opciones.append({"texto": "Quédate aquí vigilando.", "id": "vigilar"})
	opciones.append({"texto": "¿Cómo estás?", "id": "como_estas"})
	opciones.append({"texto": "¿Qué sabes de por aquí?", "id": "rumor"})
	opciones.append({"texto": "Separémonos. Sigue tu camino.", "id": "separarse"})
	opciones.append({"texto": "Nada, sigamos.", "id": "adios"})
	return {"texto": t, "opciones": opciones}


## "¿Quieres venir conmigo?": solo si se fía bastante de ti y no vas ya con demasiada gente.
func _unirse() -> Dictionary:
	if persona.confianza < persona.CONFIANZA_ALIARSE:
		var no := "Todavía no te conozco lo suficiente. Quizá más adelante."
		match persona.caracter:
			"desconfiado":
				no = "¿Ir contigo? No te conozco de nada. Demuéstrame que eres de fiar."
			"hostil":
				no = "¿Contigo? Yo voy por libre."
		return _pantalla(no)
	var aliados := 0
	for s in persona.get_tree().get_nodes_in_group("supervivientes"):
		if s.aliado:
			aliados += 1
	if aliados >= persona.MAX_ALIADOS:
		return _pantalla("Ya vas con mucha gente. Tantos juntos hacemos demasiado ruido.")
	_cambiar_confianza(5)
	persona.hacerse_aliado()
	var si := "¡Claro que sí! Juntos tenemos más posibilidades. Te sigo."
	match persona.caracter:
		"desconfiado":
			si = "...Vale. Me has demostrado que eres de fiar. Voy contigo, pero no me hagas arrepentirme."
		"hostil":
			si = "Vale. Pero si me la juegas, te enteras."
	si += "  (%s va contigo: te sigue y te ayuda a pelear)" % persona.nombre
	return _pantalla(si)


func _como_esta() -> String:
	var t := "Estoy bien. Vamos a por ello."
	if persona.salud < 40.0:
		t = "Me duele todo. Necesito descansar un rato, lejos de esos bichos."
	elif persona.salud < 80.0:
		t = "Me han dado algún golpe, pero aguanto."
	return t + "  (Salud: %d de 100)" % roundi(persona.salud)


func _despedida() -> String:
	if persona.aliado:
		return "Vale. Aquí estoy."
	if persona.confianza >= 40:
		return "Cuídate ahí fuera."
	if persona.caracter == "hostil":
		return "Eso, largo."
	return "Adiós. Ten cuidado."


func _cambiar_confianza(cuanto: int) -> void:
	persona.confianza = clampi(persona.confianza + cuanto, -100, 100)


func _nombre(tipo: String) -> String:
	return String(Objetos.OBJETOS.get(tipo, {}).get("nombre", tipo))
