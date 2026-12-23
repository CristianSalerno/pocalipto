extends Node3D
## La grúa del puerto. Con E gira la pluma chirriando (se oye lejos) y, la primera vez, suelta una carga.

const Piezas = preload("res://scripts/3d/mar/piezas_mar.gd")
const Modulos = preload("res://scripts/modulos/modulos.gd")

var usada := false
var _giro: Node3D
var _gancho: Node3D
var _cable: MeshInstance3D
var _trabaja := 0.0
var _baja := 1.0
var _carga: Node3D


func _ready() -> void:
	add_to_group("interactuables")
	rotation.y = PI / 2.0
	Piezas.poner(self, "grua_base", Vector3.ZERO, 0.0, 380.0)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			Piezas.choque(self, Vector3(3.0 * sx, 2, 2.4 * sz), Vector3(0.7, 4, 1.0))
	_giro = Piezas.modelo("grua_giro")
	_giro.position.y = 7.98
	_giro.rotation.y = 0.5
	add_child(_giro)
	var punta: Node3D = _giro.find_child("punta*", true, false)
	_gancho = Node3D.new()
	(punta if punta else _giro).add_child(_gancho)
	Piezas.poner(_gancho, "grua_gancho", Vector3.ZERO, 0.0, 200.0)
	_carga = Piezas.poner(_gancho, "cajas_pila", Vector3(0, -4.2, 0), 0.4, 200.0)


func distancia_a(p: Vector3) -> float:
	return maxf(Vector2(p.x - global_position.x, p.z - global_position.z).length() - 4.5, 0.0)


func texto_accion() -> String:
	return "work the crane" if _trabaja <= 0.0 else ""


func usar(mundo: Node) -> void:
	mundo.jugador.gesto_mano = 1.0
	if Red.activa():
		Red.extra.grua()  # que gire para todos y suelte la carga una sola vez
	else:
		girar(mundo)


func ocupada() -> bool:
	return _trabaja > 0.0


func girar(mundo: Node) -> void:
	_trabaja = 5.0
	SonidoVivo.emitir("mar/grua", _giro.global_position, &"Pasos", 4.0, randf_range(0.9, 1.05), 60.0)
	if mundo.energia_mundo:
		mundo.energia_mundo.ruido(global_position, 45.0)
	var t := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(_giro, "rotation:y", _giro.rotation.y + (1.3 if _giro.rotation.y < 1.0 else -1.3), 4.5)
	if usada:
		mundo.mostrar_mensaje("The crane turns. It has no other plans.", 2.5)
	else:
		t.tween_callback(_soltar.bind(mundo))


func _soltar(mundo: Node) -> void:
	usada = true
	var p := _carga.global_position
	_carga.top_level = true
	_carga.global_position = p
	var suelo := MundoVivo.altura(global_position)
	var cae := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	cae.tween_property(_carga, "global_position:y", suelo, 0.9)
	cae.tween_callback(func():
		SonidoVivo.emitir("suspenso/madera", _carga.global_position, &"Pasos", 2.0, 0.6, 40.0)
		_carga.visible = false
		var s := global_position + Vector3(0, 0, 4.5)
		if Red.es_cliente():
			return  # la carga la reparte el anfitrión
		for q in [["m", 3], ["h", 3], ["l", 2], ["c", 12]]:
			mundo.soltar_en_suelo(q[0], q[1]) if s.distance_to(mundo.jugador.global_position) < 3.0 else mundo._crear_objeto(q[0], s + Vector3(randf_range(-1.2, 1.2), 0, randf_range(-1, 1)), q[1])
		mundo.mostrar_mensaje("The crane drops its cargo. Forty years late, but delivered.", 3.5, "botin"))


func vaciar() -> void:  # (al cargar una partida en la que ya soltó la carga)
	usada = true
	_carga.visible = false


func _process(delta: float) -> void:
	if _trabaja > 0.0:
		_trabaja -= delta
	# El gancho se mece con el viento, y más cuando gira
	var t := Time.get_ticks_msec() / 1000.0
	var f := 0.03 + (0.07 if _trabaja > 0.0 else 0.0)
	_gancho.rotation = Vector3(sin(t * 1.1) * f, 0, cos(t * 0.8) * f)
