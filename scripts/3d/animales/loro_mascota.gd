extends Node3D
## EL LORO DEL PARTIDO: vive en una jaula abandonada hasta que lo sueltas. Va en tu hombro, repite
## consignas aprendidas de los altavoces y grita cuando ve infectados que tú no has visto. No muere: el
## Partido lo declaró eterno. Lo lleva scripts/modulos/mascota.gd.

const FRASES := [
	"GLORY TO THE FIVE-YEAR PLAN!", "SQUAWK! QUOTA NOT MET!", "THE REACTOR IS FINE! THE REACTOR IS FINE!",
	"WORKERS OF THE WORLD, GOT A CRACKER?", "POLLY WANTS COLLECTIVE PROPERTY!", "3.6 ROENTGEN! NOT GREAT!",
	"THERE IS NO QUEUE! STAND IN THE QUEUE!", "BREAD! TOMORROW THERE WILL BE BREAD!", "WHO REPORTED COMRADE DIMA? NOT ME!",
	"YOUR SHOULDER IS STATE PROPERTY!", "SPARE A COIN, COMRADE! SPARE A COIN!", "I SAW NOTHING! I HEARD NOTHING!",
	"SMILE! MORALE IS MANDATORY!", "BOURGEOIS! YOU HAVE TWO SHOES!", "THE WEST ENVIES OUR CONCRETE!",
	"LONG LIVE THE... THE... SQUAWK!", "FORM 27-B! WHERE IS FORM 27-B?"]
const NOCHE := ["LIGHTS OUT, COMRADE!", "WHO IS WALKING AT THIS HOUR?", "THE NIGHT IS ALSO COLLECTIVE!"]
const HAMBRE := ["YOU EAT, POLLY WATCHES! TYPICAL!", "HUNGER IS A CAPITALIST RUMOUR!"]
const HERIDO := ["COMRADE IS LEAKING!", "SICK LEAVE DENIED!"]
const ALARMA := ["INFILTRATORS! INFILTRATORS!", "BEHIND YOU, COMRADE!", "UNAUTHORISED GATHERING!", "ENEMY OF THE PEOPLE!"]

var mundo: Node3D
var modelo: ModeloAnimal
var nombre := ""
var en_hombro := false
var _t_frase := 25.0
var _t_mira := 1.0
var _t_alarma := 0.0
var _t_habla := 0.0
var _t_gesto := 0.0
var _vuela := 0.0
var _de := Transform3D()
var _letrero: Label3D


func preparar(p_mundo: Node3D) -> void:
	mundo = p_mundo
	modelo = ModeloAnimal.new()
	add_child(modelo)
	modelo.preparar("loro", 0, false, 3)
	modelo.gestos.fuerza_mira = 1.0
	_letrero = Label3D.new()
	_letrero.font = load("res://assets/fuentes/Pocalipto-Cartilla.ttf")
	_letrero.font_size = 40
	_letrero.pixel_size = 0.0026
	_letrero.outline_size = 14
	_letrero.modulate = Color("e6d9b8")
	_letrero.outline_modulate = Color(0.35, 0.05, 0.03, 0.9)
	_letrero.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_letrero.no_depth_test = true
	_letrero.fixed_size = false
	_letrero.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_letrero.width = 620
	_letrero.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_letrero.visible = false
	add_child(_letrero)
	_letrero.top_level = true


func al_hombro() -> void:
	en_hombro = true
	_de = global_transform
	_vuela = 1.0
	modelo.poner("volar", 0.1)
	SonidoVivo.emitir("pajaros/aleteo", global_position, &"Bichos", 0.0, 1.2, 20.0)


func decir(texto: String, db := 0.0) -> void:
	_letrero.text = texto
	_letrero.visible = true
	_t_habla = 2.6 + texto.length() * 0.03
	SonidoVivo.emitir("animales/loro_habla", global_position, &"Bichos", db, randf_range(0.95, 1.08), 30.0)
	_t_gesto = 1.2
	modelo.gesto("ladrar", 0.1)


func _process(delta: float) -> void:
	var j: Node3D = mundo.jugador
	_t_gesto -= delta
	_t_habla -= delta
	if _t_habla <= 0.0:
		_letrero.visible = false
	else:
		modelo.gestos.boca = absf(sin(_t_habla * 17.0)) * 0.8
		_letrero.global_position = global_position + Vector3(0, 0.42, 0)
		_letrero.modulate.a = clampf(_t_habla * 3.0, 0.0, 1.0)
		_letrero.outline_modulate.a = _letrero.modulate.a * 0.9
	if not en_hombro:
		if j.global_position.distance_squared_to(global_position) < 100.0:
			modelo.gestos.mira = j.global_position + Vector3(0, 1.5, 0)
			_t_frase -= delta
			if _t_frase <= 0.0:
				_t_frase = randf_range(7.0, 14.0)
				decir(["HELLO COMRADE!", "FREE POLITICAL PRISONER!", "AMNESTY! AMNESTY!", "OPEN! BY ORDER OF THE COMMITTEE!"].pick_random())
		else:
			modelo.gestos.mira = null
		if _t_gesto <= 0.0:
			modelo.poner("quieto", 0.2)
		return
	visible = j.visible and not j.primera_persona
	if j.primera_persona:
		_letrero.visible = false
	var hombro: Vector3 = j.hombro_izq.global_position
	var meta := Transform3D(Basis(Vector3.UP, j.global_rotation.y + j.modelo.rotation.y if mundo.coche_actual else j.mirando), hombro + Vector3(0, 0.075, 0))
	if _vuela > 0.0:
		_vuela -= delta * 0.9
		var k := smoothstep(0.0, 1.0, 1.0 - _vuela)
		global_transform = _de.orthonormalized().interpolate_with(meta, k)
		global_position.y += sin(k * PI) * 0.7
		if _vuela <= 0.0:
			modelo.poner("quieto", 0.2)
		return
	global_transform = meta
	if _t_gesto <= 0.0:
		var agita: bool = j.modo in ["correr", "rodar"]
		modelo.poner("aletear" if agita and fmod(Time.get_ticks_msec() * 0.001, 5.0) < 1.0 else ("dormir" if mundo.reloj.luz_del_dia() < 0.1 and j.modo == "parado" else "quieto"), 0.2)
	_t_alarma -= delta
	_t_mira -= delta
	if _t_mira <= 0.0:
		_t_mira = 0.5
		_vigilar()
	_t_frase -= delta
	if _t_frase <= 0.0 and j.modo != "agachado" and not mundo.supervivencia.esta_muerto:
		_t_frase = randf_range(45.0, 110.0)
		var sup: Node = mundo.supervivencia
		var lista: Array = FRASES
		if float(sup.salud) < 35.0:
			lista = HERIDO
		elif float(sup.hambre) < 25.0:
			lista = HAMBRE
		elif mundo.reloj.luz_del_dia() < 0.15 and randf() < 0.5:
			lista = NOCHE
		decir(lista.pick_random(), -3.0)


## Avisa de los que tienes detrás o acercándose sin que los mires. Si vas agachado, solo te mira nervioso.
func _vigilar() -> void:
	var j: Node3D = mundo.jugador
	var frente := Vector3(-sin(j.mirando), 0, -cos(j.mirando))
	var mejor: Node3D = null
	var md := 14.0
	for e in get_tree().get_nodes_in_group("enemigos") + get_tree().get_nodes_in_group("animales"):
		if e.is_in_group("animales") and not (e.infectado or e.estado in ["cazar", "embestir"]):
			continue
		var h: Vector3 = e.global_position - j.global_position
		var d := h.length()
		if d < md and absf(h.y) < 2.5 and (h.normalized().dot(frente) < 0.35 or d < 6.0):
			md = d
			mejor = e
	if mejor == null:
		modelo.gestos.mira = null
		return
	modelo.gestos.mira = mejor.global_position + Vector3.UP
	if _t_alarma <= 0.0:
		_t_alarma = 14.0
		if j.modo == "agachado":
			_t_gesto = 1.0
			modelo.gesto("aletear", 0.1)
			SonidoVivo.emitir("pajaros/aleteo", global_position, &"Bichos", -8.0, 1.3, 10.0)
			return
		decir(ALARMA.pick_random(), 3.0)
		mundo.energia_mundo.ruido(global_position, 9.0)
