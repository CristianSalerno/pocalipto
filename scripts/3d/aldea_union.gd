extends Node
## ENCONTRAR UNA ALDEA Y UNIRSE (AL-05). Lo lleva una aldea (scripts/3d/aldea_3d.gd) y guarda en qué punto vas:
## la guardiana te frena al entrar → el perro te acepta (si la gente ya te aprecia) → el jefe te ofrece el sombrero.
## Aceptarlo no tiene vuelta atrás. Los textos: datos/aldeas_textos.gd.
##
## Online: unirse es de cada jugador. Se guarda el del anfitrión; el de un invitado dura lo que dura la visita.

const Textos = preload("res://datos/aldeas_textos.gd")
const Objetos = preload("res://datos/objetos.gd")
const LE_CAES_BIEN := 15.0  # confianza media para que el perro te acepte
const DE_LOS_SUYOS := 60  # al unirte, nadie de la aldea te tiene menos confianza que esto
const SOMBRERO := "sombrero_vaquero"
const REBAJA := 0.75  # lo que te cobra la vendedora si eres de los suyos
## Un encargo por día: trae `n` de `pide` y te quedas con `k` de `da`.
const ENCARGOS := [
	{"pide": "h", "n": 10, "da": "f", "k": 2},
	{"pide": "l", "n": 5, "da": "v", "k": 2},
	{"pide": "m", "n": 12, "da": "k", "k": 1},
]

var mundo: Node3D
var aldea: Node3D
var textos := {}
var encontrada := false
var frenado := false
var perro_te_quiere := false
var unido := false
var dia_encargo := 0  # el último día que hiciste el encargo
var pieza_dada := false  # la pieza del traje de la planta: por las buenas al unirte, o en el bolsillo del jefe muerto
var _t := 0.0
var _fuera := true


func preparar(p_aldea: Node3D) -> void:
	aldea = p_aldea
	mundo = aldea.mundo
	textos = Textos.DE.get(aldea.id, {})
	set_process(not textos.is_empty())


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or mundo.jugador == null:
		return
	_t = 0.5
	if not aldea.dentro(mundo.jugador.global_position):
		_fuera = true
		return
	encontrada = true
	if not pieza_dada and textos.has("pieza") and _jefe_muerto():
		_dar_pieza()
		mundo.mostrar_mensaje(textos.pieza_muerto, 6.0)
	if not frenado and not aldea.hostil:
		_frenar()
	if unido and _fuera:
		_fuera = false
		_de_los_suyos()


func _frenar() -> void:
	var quien: Node3D = aldea.gente.get(textos.freno[0])
	if not is_instance_valid(quien) or quien.muerto or quien.estado == "hablando":
		return
	frenado = true
	quien.decir(textos.freno[1], 6.0)
	mundo.mostrar_mensaje("%s: \"%s\"" % [textos.freno[0], textos.freno[1]], 6.0)


## Acariciaste al perro (scripts/3d/aldea_perro.gd).
func acariciado() -> void:
	if textos.is_empty() or perro_te_quiere:
		return
	perro_te_quiere = aldea.confianza_media() >= LE_CAES_BIEN
	mundo.mostrar_mensaje(textos.perro_si if perro_te_quiere else textos.perro_no, 5.0)


# ---------------------------------------------------------------- hablando con el jefe

func opciones(persona: Node) -> Array:
	if textos.is_empty() or persona.nombre != textos.jefe:
		return []
	return [{"texto": textos.trabajo, "id": "aldea:trabajo"}] if unido else [{"texto": textos.pedir, "id": "aldea:sombrero"}]


## Devuelve {"texto"} (sigue la charla de siempre) o {"texto", "opciones"} (una pantalla propia).
func responder(id: String) -> Dictionary:
	match id:
		"aldea:sombrero":
			return _ofrecer()
		"aldea:si":
			if unido or _ofrecer().get("opciones", []).is_empty():
				return {"texto": textos.pensar}
			unirse()
			return {"texto": textos.bienvenida + (" " + textos.pieza_vivo if textos.has("pieza") else "")}
		"aldea:trabajo":
			return _encargo()
		"aldea:entregar":
			return _entregar()
	return {"texto": textos.pensar}


func _ofrecer() -> Dictionary:
	if not Red.es_cliente():  # (en un invitado, al perro y a la guardiana los mueve el anfitrión)
		if not frenado and _vive(textos.freno[0]):
			return {"texto": textos.falta_freno}
		if not perro_te_quiere and is_instance_valid(aldea.perro) and not aldea.perro.estado in ["muerto", "caido"]:
			return {"texto": textos.falta_perro}
	return {"texto": textos.oferta, "opciones": [{"texto": textos.si, "id": "aldea:si"}, {"texto": textos.no, "id": "aldea:no"}]}


func _vive(nombre: String) -> bool:
	return is_instance_valid(aldea.gente.get(nombre)) and not aldea.gente[nombre].muerto


func unirse() -> void:
	unido = true
	encontrada = true
	_de_los_suyos()
	if mundo.recoger(SOMBRERO, 1) > 0:
		var equipo: Node = mundo.modulo("equipo")
		if equipo and equipo._ropero():
			equipo._ropero().usar_callado(SOMBRERO)
	else:
		mundo.soltar_en_suelo(SOMBRERO, 1)
	_dar_pieza()
	mundo.mostrar_mensaje(textos.aviso_unido, 6.0)
	mundo.modulo("aldeas").anunciar(textos.traidor)


func _jefe_muerto() -> bool:
	var jefe: Node = aldea.gente.get(textos.jefe) if is_instance_valid(aldea.gente.get(textos.jefe)) else null
	return textos.jefe in aldea._muertos or (jefe != null and jefe.muerto)


func _dar_pieza() -> void:
	if pieza_dada or not textos.has("pieza"):
		return
	pieza_dada = true
	if mundo.recoger(textos.pieza, 1) == 0:
		mundo.soltar_en_suelo(textos.pieza, 1)


func _de_los_suyos() -> void:
	if aldea.hostil:
		return
	for s in aldea.gente.values():
		if is_instance_valid(s):
			s.confianza = maxi(s.confianza, DE_LOS_SUYOS)


## Cuánto cambia el precio al comerciar con esta persona.
func precio(persona: Node) -> float:
	return REBAJA if unido and persona.nombre == textos.get("vendedora", "") else 1.0


# ---------------------------------------------------------------- el encargo del día

func _hoy() -> Dictionary:
	return ENCARGOS[int(mundo.reloj.dia) % ENCARGOS.size()]


func _nombre(tipo: String) -> String:
	return Objetos.OBJETOS[tipo]["nombre"]


func _encargo() -> Dictionary:
	if dia_encargo == mundo.reloj.dia:
		return {"texto": textos.trabajo_manana}
	var e := _hoy()
	var tienes: int = mundo.mochila.cantidad(_nombre(e.pide))
	var o := {"texto": textos.trabajo_falta % [tienes, e.n], "id": "volver", "apagada": true}
	if tienes >= e.n:
		o = {"texto": textos.trabajo_dar % [e.n, _nombre(e.pide).to_lower(), tienes], "id": "aldea:entregar"}
	return {"texto": textos.trabajo_pide % [e.n, _nombre(e.pide).to_lower(), e.k, _nombre(e.da).to_lower()],
		"opciones": [o, {"texto": "Let's talk about something else.", "id": "volver"}]}


func _entregar() -> Dictionary:
	var e := _hoy()
	if not unido or dia_encargo == mundo.reloj.dia or mundo.mochila.cantidad(_nombre(e.pide)) < e.n:
		return _encargo()
	mundo.mochila.quitar(_nombre(e.pide), e.n)
	dia_encargo = mundo.reloj.dia
	var metidos: int = mundo.recoger(e.da, e.k)
	mundo.soltar_en_suelo(e.da, e.k - metidos)  # lo que no cabe, al suelo
	return {"texto": textos.trabajo_hecho + "  (You get %d × %s)" % [e.k, _nombre(e.da).to_lower()]}


# ---------------------------------------------------------------- partida guardada

func guardar() -> Dictionary:
	return {"encontrada": encontrada, "frenado": frenado, "perro": perro_te_quiere, "unido": unido, "dia_encargo": dia_encargo, "pieza": pieza_dada}


func cargar(d: Dictionary) -> void:
	if Red.es_cliente():  # lo que llega es lo del anfitrión, no lo tuyo
		return
	encontrada = d.get("encontrada", false)
	frenado = d.get("frenado", false)
	perro_te_quiere = d.get("perro", false)
	unido = d.get("unido", false)
	dia_encargo = d.get("dia_encargo", 0)
	pieza_dada = d.get("pieza", false)
