extends RefCounted
## CONVERSACIÓN CON UN SUPERVIVIENTE (PS-02, ampliada en P3-56).
## Aquí se decide qué te dice cada persona y qué pasa con cada respuesta.
## La ventana que lo enseña es scripts/ventana_dialogo.gd.
## Los textos propios de cada persona (quién es, qué necesita, qué te da...) están en
## datos/supervivientes.gd. Aquí van los textos comunes según su carácter.
## (Los textos del juego están en inglés; los comentarios, en castellano.)
##
## Cada persona tiene una CONFIANZA (de -100 a 100) que sube si le ayudas o le hablas bien
## y baja si le amenazas. Con bastante confianza se viene contigo (aliado).
##
## Respuestas posibles:
##   "Who are you?"                 -> se presenta (la primera vez sube un poco la confianza)
##   "What do you know about...?"   -> te cuenta un rumor (los hostiles, solo si se fían de ti)
##   "Do you need anything?"        -> te pide un objeto; si se lo das, te da algo a cambio
##   "Let's trade."                 -> INTERCAMBIO: te ofrece cosas suyas a cambio de cosas tuyas.
##                                     Cuanto más se fía de ti, mejor precio. Cada día tiene cosas nuevas.
##   "Here, take this."             -> REGALAR comida, agua o medicinas: sube la confianza
##                                     (y si está herido, las vendas y el botiquín le curan).
##   "Could you spare something?"   -> si se fía mucho de ti, te da algo (una vez al día)
##   "Want to come with me?"        -> si se fía bastante de ti, se viene contigo (aliado)
##   "Give me everything..."        -> le amenazas: se enfada y ya no querrá hablar contigo
## Si ya va contigo (aliado): "Follow me" / "Guard this spot", "Build defenses here",
## "Here, take this.", "Let's trade.", "How are you?", "Let's split up" y "Nothing, let's go".

const Objetos = preload("res://datos/objetos.gd")

## Cuánto se fían de ti al principio, según su carácter
const CONFIANZA_INICIAL := {"amable": 15, "desconfiado": 0, "hostil": -10}

## Lo que vale cada cosa para intercambiar (más alto = más valioso)
const VALOR := {"l": 3, "a": 2, "v": 3, "k": 8, "c": 0.5, "m": 1, "h": 1.5, "t": 1, "r": 4, "e": 3, "b": 3, "p": 6, "s": 0.7, "g": 2}
## Lo que se puede regalar: [confianza que sube, salud que le cura]
const REGALOS := {"l": [8, 0], "a": [6, 0], "v": [10, 25], "k": [15, 60], "r": [8, 0], "g": [5, 0]}
## Lo que suele llevar encima cada uno para intercambiar
const SURTIDO := ["l", "l", "a", "a", "v", "c", "c", "m", "h", "t", "r", "k", "s"]

const SALUDOS := {
	"amable": ["Hi... are you okay? I've never seen you around here.", "Hey, hello again!", "It's you! Good to see you alive."],
	"desconfiado": ["Don't come any closer. What do you want?", "You again. What is it?", "Ah, it's you. You're alright."],
	"hostil": ["What are you looking at? Talk fast.", "You again...", "Fine. You can be trusted. What do you want?"],
}

var persona: Node  # el superviviente (scripts/3d/superviviente_3d.gd)
var mundo: Node
var veces_hablado := 0
var se_ha_presentado := false
var rumor_siguiente := 0
var surtido := {}  # lo que tiene para intercambiar: letra -> cuántos
var _dia_surtido := -1
var regalos_hoy := 0
var _dia_regalos := -1
var _dia_favor := -1  # el día que te dio algo por pedírselo


func _init(quien: Node, el_mundo: Node) -> void:
	persona = quien
	mundo = el_mundo


## Lo que recuerda de lo hablado (viaja por la red: scripts/red/red_gente.gd).
func memoria() -> Array:
	return [veces_hablado, se_ha_presentado, rumor_siguiente, surtido.duplicate(), _dia_surtido, regalos_hoy, _dia_regalos, _dia_favor]


func recordar(m: Array) -> void:
	veces_hablado = m[0]
	se_ha_presentado = m[1]
	rumor_siguiente = m[2]
	surtido = m[3].duplicate()
	_dia_surtido = m[4]
	regalos_hoy = m[5]
	_dia_regalos = m[6]
	_dia_favor = m[7]


## Lo primero que te dice al hablarle.
func empezar() -> Dictionary:
	if persona.aliado:
		veces_hablado += 1
		return _pantalla("What's the plan?" if persona.orden == "seguir" else "All quiet here. What do you need?")
	var saludos: Array = SALUDOS.get(persona.caracter, SALUDOS["amable"])
	var t: String = saludos[0]
	if veces_hablado > 0:
		t = saludos[2] if persona.confianza >= 40 else saludos[1]
	veces_hablado += 1
	return _pantalla(t)


## Tú eliges una respuesta: devuelve lo siguiente que pasa ({} = se acaba la conversación).
func elegir(id: String) -> Dictionary:
	if id.begins_with("cambio:"):
		return _cambiar(int(id.trim_prefix("cambio:")))
	if id.begins_with("regalo:"):
		return _regalar(id.trim_prefix("regalo:"))
	if id.begins_with("aldea:"):  # lo propio de una aldea (scripts/3d/aldea_union.gd)
		var r: Dictionary = mundo.modulo("aldeas").responder(persona, id)
		return r if r.has("opciones") else _pantalla(r["texto"])
	match id:
		"quien":
			if not se_ha_presentado:
				se_ha_presentado = true
				_cambiar_confianza(5)
			return _pantalla(persona.presentacion)
		"rumor":
			if persona.caracter == "hostil" and persona.confianza < 20:
				return _pantalla("Information? That costs. And I don't see you carrying anything.")
			if persona.frases.is_empty():
				return _pantalla("I don't know anything you don't.")
			var t: String = persona.frases[rumor_siguiente % persona.frases.size()]
			rumor_siguiente += 1
			return _pantalla(t)
		"necesitas":
			if persona.ayudado:
				return _pantalla("You already helped me once. I won't forget it.")
			return _pantalla_pedir()
		"dar":
			return _dar()
		"no_tengo":
			var t := "Oh well... If you find some, you know where I am."
			if persona.caracter == "hostil":
				t = "Then don't waste my time."
			return _pantalla(t)
		"intercambiar":
			return _pantalla_intercambio("")
		"regalar":
			return _pantalla_regalo("")
		"favor":
			return _favor()
		"volver":
			return _pantalla("Anything else?")
		"amenazar":
			return _amenazar()
		"unirse":
			return _unirse()
		"casa":
			return _pantalla(persona.excusa)
		"seguir":
			persona.seguirte()
			return _pantalla("Okay, I'm with you. Lead the way.")
		"vigilar":
			persona.vigilar_aqui()
			return _pantalla("I'll stay here. If any of them show up, they'll have to deal with me. I'll warn you if something happens.")
		"construir":
			persona.construir_aqui()
			return _pantalla("Got it. I'll fix whatever's broken and set some spike traps around here. I'll find my own materials.")
		"como_estas":
			return _pantalla(_como_esta())
		"base":
			return _pantalla(persona.informe_base())
		"separarse":
			persona.dejar_de_ser_aliado()
			return _pantalla("Understood. If you need me, you know where to find me.")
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
		{"texto": "Who are you?", "id": "quien"},
		{"texto": "What do you know about this area?", "id": "rumor"},
		{"texto": "Do you need anything?", "id": "necesitas"},
		{"texto": "Let's trade.", "id": "intercambiar"},
		{"texto": "Here, take this.  (give food, water or medicine)", "id": "regalar"},
	]
	if persona.confianza >= 60:
		opciones.append({"texto": "Could you spare something?", "id": "favor"})
	if mundo.modulo("aldeas"):
		opciones.append_array(mundo.modulo("aldeas").opciones(persona))
	if persona.get("excusa"):  # la gente de Villa Consigna: les ofreces casa y se excusan (AL-07)
		opciones.append({"texto": "There's a free home in my town. Want to move in?", "id": "casa"})
	elif not persona.get("aldea"):  # la gente de una aldea no se va de su aldea
		opciones.append({"texto": "Want to come with me?", "id": "unirse"})
	opciones.append({"texto": "Give me everything you've got. Now.", "id": "amenazar"})
	opciones.append({"texto": "Goodbye.", "id": "adios"})
	return {"texto": t, "opciones": opciones}


## Te pide un objeto. Si lo llevas en la mochila, puedes dárselo.
func _pantalla_pedir() -> Dictionary:
	var nombre_obj := _nombre(persona.pide)
	var tienes: int = mundo.mochila.cantidad(nombre_obj)
	var opciones := []
	if tienes > 0:
		opciones.append({"texto": "Here, keep it.  (give 1 %s · you have %d)" % [nombre_obj.to_lower(), tienes], "id": "dar"})
	else:
		opciones.append({"texto": "Sorry, I don't have any.  (you have no %s)" % nombre_obj.to_lower(), "id": "no_tengo", "apagada": true})
	opciones.append({"texto": "Let's talk about something else.", "id": "volver"})
	return {"texto": persona.pide_frase, "opciones": opciones}


func _dar() -> Dictionary:
	var nombre_obj := _nombre(persona.pide)
	if mundo.mochila.quitar(nombre_obj, 1) <= 0:
		return _pantalla_pedir()
	persona.ayudado = true
	_cambiar_confianza(35)
	persona.alegrarse()
	var t: String = persona.gracias
	var regalo: Dictionary = persona.regalo
	if not regalo.is_empty():
		var tipo: String = regalo["tipo"]
		var cuantos: int = regalo["cuantos"]
		var metidos: int = mundo.recoger(tipo, cuantos)
		mundo.soltar_en_suelo(tipo, cuantos - metidos)  # lo que no cabe, al suelo
		t += "  (They give you %d × %s)" % [cuantos, _nombre(tipo).to_lower()]
	return _pantalla(t)


# ---------------------------------------------------------------- intercambiar

## Lo que tiene para cambiar: unas pocas cosas al azar (según quién es), nuevas cada día.
func _preparar_surtido() -> void:
	var dia: int = mundo.reloj.dia
	if dia == _dia_surtido:
		return
	_dia_surtido = dia
	surtido.clear()
	var rnd := RandomNumberGenerator.new()
	rnd.seed = hash(persona.nombre) + dia * 101
	var regalo: Dictionary = persona.regalo
	if not regalo.is_empty():
		surtido[regalo["tipo"]] = rnd.randi_range(1, 3)  # lo que da de regalo, también lo cambia
	while surtido.size() < 3:
		var letra: String = SURTIDO[rnd.randi() % SURTIDO.size()]
		if letra != persona.pide:
			surtido[letra] = surtido.get(letra, 0) + rnd.randi_range(1, 3) * _lote(letra)


## Las cosas que valen poco (clavos, madera, trapos) se cambian de varias en varias.
func _lote(letra: String) -> int:
	return maxi(1, roundi(2.0 / float(VALOR.get(letra, 2))))


## Cuánto "cobra": los que se fían de ti te lo dejan más barato.
func _margen() -> float:
	var m := 1.5 - clampf(persona.confianza, -50.0, 100.0) / 100.0 * 0.6  # de 1,8 (no se fía) a 0,9 (confía)
	if persona.caracter == "hostil":
		m += 0.2
	if mundo.modulo("aldeas"):
		m *= mundo.modulo("aldeas").precio(persona)
	return m


## Las ofertas: una cosa suya a cambio de cosas tuyas (de un solo tipo, lo que más te sobre).
func _ofertas() -> Array:
	_preparar_surtido()
	var lista := []
	for suya in surtido:
		if surtido[suya] <= 0:
			continue
		var lote := mini(_lote(suya), surtido[suya])
		var precio: float = VALOR.get(suya, 2) * lote * _margen()
		var mejor := {}
		for tuya in VALOR:
			if tuya == suya or tuya == "p":
				continue
			var tienes: int = mundo.mochila.cantidad(_nombre(tuya))
			var cuantos := maxi(1, ceili(precio / VALOR[tuya]))
			if tienes < cuantos:
				continue
			# Prefiere lo que necesita; si no, lo que tú tengas en más cantidad
			var puntos: float = tienes - cuantos + (100.0 if tuya == persona.pide else 0.0)
			if mejor.is_empty() or puntos > mejor["puntos"]:
				mejor = {"suya": suya, "tuya": tuya, "cuantos": cuantos, "puntos": puntos, "lote": lote}
		if not mejor.is_empty():
			lista.append(mejor)
	return lista


func _pantalla_intercambio(t: String) -> Dictionary:
	if persona.enfadado:
		return _pantalla("I'm not trading with you.")
	var ofertas := _ofertas()
	var opciones := []
	for i in ofertas.size():
		var o: Dictionary = ofertas[i]
		opciones.append({"texto": "Your %s ×%d  →  their %s ×%d   (they have %d)" % [_nombre(o["tuya"]).to_lower(), o["cuantos"], _nombre(o["suya"]).to_lower(), o["lote"], surtido[o["suya"]]],
			"id": "cambio:%d" % i})
	if ofertas.is_empty():
		var que := ", ".join(surtido.keys().filter(func(k): return surtido[k] > 0).map(func(k): return _nombre(k).to_lower()))
		opciones.append({"texto": "You have nothing they want for it.", "id": "volver", "apagada": true})
		if t == "":
			t = "I've got %s. But you've got nothing worth swapping." % (que if que != "" else "nothing left")
	opciones.append({"texto": "Let's talk about something else.", "id": "volver"})
	if t == "":
		t = "Let's see what you've got..." if persona.confianza < 40 else "For you, a fair price. Take a look."
	return {"texto": t, "opciones": opciones, "comercio": true}


func _cambiar(i: int) -> Dictionary:
	var ofertas := _ofertas()
	if i < 0 or i >= ofertas.size():
		return _pantalla_intercambio("")
	var o: Dictionary = ofertas[i]
	if mundo.mochila.quitar(_nombre(o["tuya"]), o["cuantos"]) < o["cuantos"]:
		return _pantalla_intercambio("You don't have enough.")
	surtido[o["suya"]] -= o["lote"]
	var metidos: int = mundo.recoger(o["suya"], o["lote"])
	mundo.soltar_en_suelo(o["suya"], o["lote"] - metidos)
	_cambiar_confianza(2)
	if o["tuya"] == persona.pide:
		_cambiar_confianza(3)
	return _pantalla_intercambio(["Deal.", "Pleasure doing business.", "Fair enough. Here."][randi() % 3] + "  (You get %s ×%d)" % [_nombre(o["suya"]).to_lower(), o["lote"]])


# ---------------------------------------------------------------- regalar y pedir favores

func _pantalla_regalo(t: String) -> Dictionary:
	var opciones := []
	for letra in REGALOS:
		var tienes: int = mundo.mochila.cantidad(_nombre(letra))
		if tienes > 0:
			var cura: int = REGALOS[letra][1]
			var extra := "  · heals them" if cura > 0 and persona.salud < 100.0 else ""
			opciones.append({"texto": "Give 1 %s  (you have %d)%s" % [_nombre(letra).to_lower(), tienes, extra], "id": "regalo:" + letra})
	if opciones.is_empty():
		opciones.append({"texto": "You have no food, water or medicine to give.", "id": "volver", "apagada": true})
	opciones.append({"texto": "Let's talk about something else.", "id": "volver"})
	if t == "":
		t = "For me? What is it?"
	return {"texto": t, "opciones": opciones}


func _regalar(letra: String) -> Dictionary:
	if mundo.mochila.quitar(_nombre(letra), 1) <= 0:
		return _pantalla_regalo("")
	var dia: int = mundo.reloj.dia
	if dia != _dia_regalos:
		_dia_regalos = dia
		regalos_hoy = 0
	regalos_hoy += 1
	var sube: int = REGALOS[letra][0]
	if regalos_hoy > 2:
		sube = maxi(1, sube / 3)  # muchos regalos el mismo día ya no impresionan tanto
	_cambiar_confianza(sube)
	var cura: float = REGALOS[letra][1]
	var t := ""
	if cura > 0.0 and persona.salud < 100.0:
		persona.salud = minf(100.0, persona.salud + cura)
		t = "That's much better. Thank you, really."
	else:
		t = ["Thanks! I was starving.", "You're kind. Not many people share these days.", "I won't forget this."][randi() % 3]
		if letra == "a":
			t = "Water! Thank you, I was so thirsty."
		elif letra in ["v", "k", "r"]:  # medicina: nadie se la come
			t = "Medicine! I'll save it for a bad day. Thank you."
		if persona.caracter == "hostil":
			t = "...Thanks. I guess."
	persona.alegrarse()
	return _pantalla(t + "  (Trust +%d)" % sube)


## Si se fía mucho de ti, te da algo de lo suyo (una vez al día).
func _favor() -> Dictionary:
	var dia: int = mundo.reloj.dia
	if dia == _dia_favor:
		return _pantalla("I already gave you something today. I need to keep a little for myself.")
	_preparar_surtido()
	var hay := surtido.keys().filter(func(k): return surtido[k] > 0)
	if hay.is_empty():
		return _pantalla("I'm out of everything, sorry.")
	_dia_favor = dia
	var letra: String = hay[randi() % hay.size()]
	surtido[letra] -= 1
	var metidos: int = mundo.recoger(letra, 1)
	mundo.soltar_en_suelo(letra, 1 - metidos)
	return _pantalla("Sure. Here, take this. Stay safe out there.  (They give you 1 %s)" % _nombre(letra).to_lower())


# ---------------------------------------------------------------- amenazar, aliarse

## Amenazar: según su carácter, te da algo y huye, huye sin más, o te planta cara.
## Después de esto ya no querrá hablar contigo.
func _amenazar() -> Dictionary:
	_cambiar_confianza(-60)
	persona.enfadado = true
	persona.asustarse()
	var t := ""
	match persona.caracter:
		"amable":
			t = "Okay, okay! Take it, just don't hurt me!"
			var metidos: int = mundo.recoger("l", 1)
			mundo.soltar_en_suelo("l", 1 - metidos)
			t += "  (They throw you a can of food and run away)"
			persona.huir_de_ti()
		"desconfiado":
			t = "I knew you couldn't be trusted. Don't even think about following me."
			persona.huir_de_ti()
		_:
			t = "Try it and see what happens. Get lost."
	return {"texto": t, "opciones": [{"texto": "Leave.", "id": "irse"}]}


## Si va contigo (aliado): darle órdenes.
func _pantalla_aliado(t: String) -> Dictionary:
	var opciones := []
	if persona.orden == "vigilar":
		opciones.append({"texto": "Come with me. Follow me.", "id": "seguir"})
		opciones.append({"texto": "How's the base?", "id": "base"})
	else:
		opciones.append({"texto": "Stay here and keep watch.", "id": "vigilar"})
	opciones.append({"texto": "Build defenses around here.", "id": "construir"})
	opciones.append({"texto": "Here, take this.  (give food, water or medicine)", "id": "regalar"})
	opciones.append({"texto": "Let's trade.", "id": "intercambiar"})
	opciones.append({"texto": "How are you?", "id": "como_estas"})
	opciones.append({"texto": "What do you know about this area?", "id": "rumor"})
	opciones.append({"texto": "Let's split up. Go your own way.", "id": "separarse"})
	opciones.append({"texto": "Nothing, let's go.", "id": "adios"})
	return {"texto": t, "opciones": opciones}


## "Want to come with me?": solo si se fía bastante de ti y no vas ya con demasiada gente.
func _unirse() -> Dictionary:
	if persona.confianza < persona.CONFIANZA_ALIARSE:
		var no := "I don't know you well enough yet. Maybe later."
		match persona.caracter:
			"desconfiado":
				no = "Go with you? I don't know you at all. Prove you can be trusted."
			"hostil":
				no = "With you? I work alone."
		return _pantalla(no + "  (Trust %d · needs %d)" % [persona.confianza, persona.CONFIANZA_ALIARSE])
	var aliados := 0
	for s in persona.get_tree().get_nodes_in_group("supervivientes"):
		if s.aliado and (not Red.activa() or s.lider == Red.mi_id()):  # (en compañía, dos por jugador)
			aliados += 1
	if aliados >= persona.MAX_ALIADOS:
		return _pantalla("You're already travelling with a lot of people. Too many of us make too much noise.")
	_cambiar_confianza(5)
	persona.hacerse_aliado()
	persona.alegrarse()
	var si := "Of course! We stand a better chance together. I'll follow you."
	match persona.caracter:
		"desconfiado":
			si = "...Fine. You've shown you can be trusted. I'll come, but don't make me regret it."
		"hostil":
			si = "Fine. But if you cross me, you'll regret it."
	si += "  (%s comes with you: follows you and helps you fight)" % persona.nombre
	return _pantalla(si)


func _como_esta() -> String:
	var t := "I'm fine. Let's do this."
	if persona.salud < 40.0:
		t = "Everything hurts. I need to rest for a while, away from those things. A bandage would help."
	elif persona.salud < 80.0:
		t = "I've taken a few hits, but I'm holding up."
	return t + "  (Health: %d / 100)" % roundi(persona.salud)


func _despedida() -> String:
	if persona.aliado:
		return "Okay. I'm right here."
	if persona.confianza >= 40:
		return "Take care out there."
	if persona.caracter == "hostil":
		return "Yeah, get lost."
	return "Bye. Be careful."


func _cambiar_confianza(cuanto: int) -> void:
	persona.confianza = clampi(persona.confianza + cuanto, -100, 100)


func _nombre(tipo: String) -> String:
	return String(Objetos.OBJETOS.get(tipo, {}).get("nombre", tipo))
