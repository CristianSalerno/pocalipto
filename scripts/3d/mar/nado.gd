extends Node
## NADAR: donde el agua cubre, el jugador se tumba y da brazadas en vez de chocar con un muro.
## Cansa; sin fuerzas te vas hundiendo (pierdes salud). También suaviza la caída desde un muelle.

const HONDO := 1.2  # con más agua que esto, se nada
const CANSA := 1.7  # energía por segundo nadando
const AHOGA := 4.0  # salud por segundo sin energía

var mundo: Node3D
var jugador: Node3D
var dentro := 0.0  # metros de agua donde está (0 = seco)
var nadando := false
var _k := 0.0
var _tumbado := 0.0
var _y_antes := 0.0
var _cae := 0.0
var _v_cae := 0.0
var _energia := -1.0
var _brazada := 0.0
var _aviso := 0.0
var _subiendo := 0.0


func _ready() -> void:
	add_to_group("nado")
	process_physics_priority = 20
	jugador = mundo.jugador
	_y_antes = jugador.global_position.y


func salir_a(p: Vector3) -> void:
	var antes: Vector3 = jugador.global_position
	jugador.global_position = p
	jugador.velocity = Vector3.ZERO
	jugador.reset_physics_interpolation()
	_y_antes = p.y
	_cae = 0.0
	_k = 0.0
	_subiendo = 1.0
	set_meta("desde", antes - p)


func _physics_process(delta: float) -> void:
	if jugador.vehiculo != null or jugador.muerto or jugador.agua_comp == null:
		nadando = false
		dentro = 0.0
		_k = 0.0
		_cae = 0.0
		_y_antes = jugador.global_position.y
		return
	var p: Vector3 = jugador.global_position
	dentro = jugador.agua_comp.hondo
	# Caer de un muelle: el cuerpo tarda en bajar lo que de verdad tardaría
	var salto := _y_antes - p.y
	if salto > 0.55 and salto < 6.0 and p.y > -2.0 and jugador.tiempo_saltando <= 0.0:
		_cae += salto
		_v_cae = 0.0
	_y_antes = p.y
	if _cae > 0.0:
		_v_cae += 11.0 * delta
		_cae -= _v_cae * delta
		if _cae <= 0.0:
			_cae = 0.0
			if dentro > 0.3:
				_agua().salpicar(p, 1.5, 0.03)
	var antes := nadando
	nadando = dentro > HONDO
	var va := Vector2(jugador.velocity.x, jugador.velocity.z).length()
	_k = move_toward(_k, 1.0 if nadando and _cae < 0.5 else 0.0, delta * 3.0)
	_tumbado = lerpf(_tumbado, 1.0 if nadando and va > 0.35 else 0.0, 1.0 - exp(-4.0 * delta))
	var modelo: Node3D = jugador.modelo
	if _k > 0.0:
		var giro := -lerpf(0.12, 1.12, _tumbado)
		var t := Time.get_ticks_msec() / 1000.0
		var cabeza := 0.2 + sin(t * 2.1) * 0.035 + _ola(p)
		var y := cabeza - 1.62 * cos(giro) - 0.1 * _tumbado
		modelo.position.y = lerpf(modelo.position.y, y - p.y, _k)
		modelo.rotation.x = lerpf(modelo.rotation.x, giro, _k)
		modelo.rotation.z += sin(t * 4.0) * 0.1 * _tumbado * _k
	if _cae > 0.0:
		modelo.position.y += _cae
	if _subiendo > 0.0:
		_subiendo = maxf(_subiendo - delta * 1.8, 0.0)
		var d: Vector3 = get_meta("desde")
		var q := smoothstep(0.0, 1.0, _subiendo)
		modelo.global_position = p + Vector3(d.x * q, minf(d.y, -1.0) * q, d.z * q)
	elif modelo.position.x != 0.0 or modelo.position.z != 0.0:
		modelo.position.x = 0.0
		modelo.position.z = 0.0
	if _k > 0.0 and _subiendo <= 0.0:
		# Tumbado gira por los pies: se echa atrás para que el cuerpo quede donde está el jugador (no metido en el bote)
		var atras := 0.8 * sin(lerpf(0.12, 1.12, _tumbado)) * _k
		modelo.position.x = sin(modelo.rotation.y) * atras
		modelo.position.z = cos(modelo.rotation.y) * atras
	if nadando:
		jugador._rig["gestos_nada"] = [Engine.get_physics_frames(), _tumbado]  # (personajes/gestos_accion.gd)
		_esfuerzo(delta, va)
		if not antes:
			mundo.mostrar_mensaje("You can't touch the bottom. Swimming is tiring: find a ladder or the shore.", 3.0, "info")
	else:
		_energia = -1.0


func _esfuerzo(delta: float, va: float) -> void:
	var s: Node = jugador.supervivencia
	if s == null:
		return
	if _energia >= 0.0:
		s.energia = minf(s.energia, _energia)
	_energia = maxf(s.energia - CANSA * (1.0 if va > 0.3 else 0.45) * delta, 0.0)
	s.energia = _energia
	_aviso -= delta
	if _energia <= 0.0:
		s.sumar("salud", -AHOGA * delta)
		if _aviso <= 0.0:
			_aviso = 6.0
			mundo.mostrar_mensaje("You are drowning! Get to the shore!", 2.5, "peligro")
	_brazada -= delta * (0.4 + va)
	if _brazada <= 0.0 and va > 0.3:
		_brazada = 1.5
		var adelante: Vector3 = jugador.velocity.normalized() * 0.7
		SonidoVivo.emitir("mar/brazada", jugador.global_position + Vector3(0, 1.4, 0), &"Pasos", -9.0, randf_range(0.93, 1.07), 16.0)
		_agua().salpicar(jugador.global_position + adelante, 0.4, 0.03, false)
		jugador.gesto_mano = 0.5


func _agua() -> Node:
	return jugador.agua_comp.agua


func _ola(p: Vector3) -> float:
	return mundo.mundo_grande.costa.ola(p.x, p.z, _agua().t) if _agua() else 0.0
