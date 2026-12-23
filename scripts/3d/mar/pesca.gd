extends Node3D
## PESCAR: con la caña en la mochila ("Cast"), mirando al agua. El corcho flota, y cuando se hunde hay
## un momento para tirar con E. Antes o después, el pez se va. Este nodo es el corcho.

const Piezas = preload("res://scripts/3d/mar/piezas_mar.gd")
const Agua = preload("res://scripts/3d/agua.gd")
const VENTANA := 1.7

var mundo: Node3D
var pescando := false
var _t := 0.0
var _pica := 0.0
var _desde := Vector3.ZERO
var _vuelo := 0.0
var _cana: Node3D
var _punta: Node3D
var _hilo: MeshInstance3D
var _corcho: MeshInstance3D
var _malla := ImmediateMesh.new()


func _ready() -> void:
	add_to_group("interactuables")
	_corcho = Piezas.poner(self, "flotador", Vector3.ZERO, 0.0, 80.0)
	_cana = Piezas.modelo("cana")
	_punta = _cana.find_child("punta*", true, false)
	mundo.jugador.modelo.add_child(_cana)
	_cana.position = Vector3(0.3, 1.0, -0.35)
	_cana.rotation.x = 0.55
	_hilo = MeshInstance3D.new()
	_hilo.mesh = _malla
	_hilo.top_level = true
	_hilo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.85, 0.85, 0.8, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hilo.material_override = m
	add_child(_hilo)
	_guardar()


func _guardar() -> void:
	pescando = false
	visible = false
	_cana.visible = false


func distancia_uso(_p: Vector3) -> float:
	return 0.2


func texto_accion() -> String:
	if not pescando:
		return ""
	return "PULL!" if _pica > 0.0 else "reel in"


func lanzar() -> void:
	var j: Node3D = mundo.jugador
	if pescando:
		return
	if j.vehiculo != null or j.en_agua > 0.4:
		mundo.mostrar_mensaje("Not from here. Stand on the shore or on a pier.", 2.0)
		return
	var hacia := Vector3(-sin(j.mirando), 0, -cos(j.mirando))
	for abre: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, PI]:
		for lejos: float in [6.0, 4.5, 3.0]:
			var q := j.global_position + hacia.rotated(Vector3.UP, abre) * lejos
			if mundo.mundo_grande.agua_en(q.x, q.z).x > 0.45 and mundo.mundo_grande.costa.tablero(q.x, q.z) == -INF:
				_echar(q)
				return
	mundo.mostrar_mensaje("There's no water in front of you. Not even the plan covers that.", 2.5)


func _echar(q: Vector3) -> void:
	var j: Node3D = mundo.jugador
	pescando = true
	visible = true
	_cana.visible = true
	global_position = Vector3(q.x, 0.03, q.z)
	_desde = j.global_position
	_vuelo = 0.0
	_pica = 0.0
	_t = randf_range(5.0, 14.0)
	j.gesto_mano = 0.6
	var d := q - j.global_position
	j.mirando = atan2(-d.x, -d.z)
	SonidoVivo.emitir("mar/cana_tirar", j.global_position + Vector3(0, 1.3, 0), &"Pasos", -4.0, 1.0, 14.0)
	mundo.mostrar_mensaje("Wait for the float to go under. Then pull.", 3.0)


func usar(_m: Node) -> void:
	var j: Node3D = mundo.jugador
	j.gesto_mano = 0.6
	SonidoVivo.emitir("mar/cana_recoger", j.global_position + Vector3(0, 1.2, 0), &"Pasos", -5.0, 1.0, 14.0)
	var agua: Node = Agua.de(self)
	if _pica > 0.0:
		if agua:
			agua.salpicar(global_position, 1.1, 0.03)
		var suerte := randf()
		if suerte < 0.8:
			_dar("pescado", ["A fish! Officially, it belongs to the people.", "A fish. It looks as tired as you.", "One fish. The quota was two hundred."].pick_random())
		elif suerte < 0.92:
			_dar("t", "You caught a wet rag. It fought bravely.")
		else:
			_dar("h", "You caught scrap. Production target met.")
	else:
		mundo.mostrar_mensaje("Nothing on the hook. Too early, comrade.", 2.0)
	_guardar()


func _dar(tipo: String, texto: String) -> void:
	if mundo.recoger(tipo, 1) < 1:
		mundo.soltar_en_suelo(tipo, 1)
	mundo.mostrar_mensaje(texto, 3.0, "botin")


func _process(delta: float) -> void:
	if not pescando:
		return
	var j: Node3D = mundo.jugador
	if j.vehiculo != null or j.muerto or j.global_position.distance_to(_desde) > 2.5:
		_guardar()
		mundo.mostrar_mensaje("You reel the line in.", 1.5)
		return
	var agua: Node = Agua.de(self)
	var ahora: float = agua.t if agua else 0.0
	_vuelo = minf(_vuelo + delta / 0.7, 1.0)
	if _vuelo < 1.0:
		_corcho.global_position = (_desde + Vector3(0, 2, 0)).lerp(global_position, _vuelo) + Vector3(0, sin(_vuelo * PI) * 1.6, 0)
		if _vuelo + delta / 0.7 >= 1.0 and agua:
			agua.salpicar(global_position, 0.4, 0.03)
	else:
		_t -= delta
		if _pica > 0.0:
			_pica -= delta
			if _pica <= 0.0:
				_t = randf_range(5.0, 12.0)
				mundo.mostrar_mensaje("It got away with the bait.", 2.0)
		elif _t <= 0.0:
			_pica = VENTANA
			SonidoVivo.emitir("mar/pique", global_position, &"Pasos", 0.0, 1.0, 22.0)
			if agua:
				agua.salpicar(global_position, 0.6, 0.03, false)
		var baja := -0.16 + sin(ahora * 22.0) * 0.05 if _pica > 0.0 else sin(ahora * 2.0) * 0.02 - (0.05 if _t < 1.2 and sin(ahora * 9.0) > 0.0 else 0.0)
		_corcho.position = Vector3(0, baja + mundo.mundo_grande.costa.ola(global_position.x, global_position.z, ahora), 0)
	_cana.rotation.x = lerpf(_cana.rotation.x, 0.25 if _pica > 0.0 else 0.55, 1.0 - exp(-8.0 * delta))
	# El hilo, de la punta de la caña al corcho
	_hilo.global_transform = Transform3D.IDENTITY
	_malla.clear_surfaces()
	_malla.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	var a: Vector3 = _punta.global_position if _punta else _cana.global_position
	var b := _corcho.global_position + Vector3(0, 0.08, 0)
	for i in 11:
		var k := i / 10.0
		_malla.surface_add_vertex(a.lerp(b, k) - Vector3(0, sin(k * PI) * (0.05 if _pica > 0.0 else 0.35), 0))
	_malla.surface_end()
