extends Node3D
## LA MARCHA de Villa Consigna (AL-07): se juntan, dan la vuelta a la plaza cantando, llegan al portón, no lo
## cruzan y vuelven. Detrás va la Marchomóvil (con baño, aire y enchufes).
##
## Lo decide el anfitrión. En un invitado la gente llega por la red (estado "marchar") y de ahí se deduce por dónde
## va la fila: así la Marchomóvil y los cantos funcionan sin mandar nada más.

const Piezas = preload("res://scripts/3d/aldeas/piezas_consigna.gd")
const Atrezo = preload("res://scripts/3d/atrezo.gd")
const VELOCIDAD := 1.1
const DESCANSO := 40.0
const JUNTARSE := 15.0
const EN_EL_PORTON := 7.0
const COLA := 5.0  # metros del primero al último
const FURGON_ATRAS := 9.0
const FILA := {"Luna": [0.0, 0.0], "Río": [1.4, -0.7], "Teo": [1.6, 0.7], "Bruno": [3.2, 0.8], "Kiki": [3.2, -0.7], "Ernesto": [4.8, 0.6], "Sol": [4.8, -0.6]}

var aldea: Node3D
var curva := Curve3D.new()
var largo := 0.0
var porton := 0.0  # metros del recorrido en los que Luna está en el portón
var fase := "descanso"  # descanso, juntarse, andar, porton
var avance := COLA
var vueltas := 0
var furgon: AnimatableBody3D
var furgon_s := 0.0
var _mirar_delante_ms := 0
var _tapado := false
var _t := 12.0
var _t_canto := 3.0
var _turno := 0
var _espera := 0.0
var _paro := false


func preparar(p_aldea: Node3D) -> void:
	aldea = p_aldea
	aldea.set_meta("marcha", self)
	curva.bake_interval = 0.25
	var a0 := atan2(2.4, 7.65)  # donde el camino toca la vuelta a la plaza
	for i in 41:
		var a := lerpf(a0, TAU - a0, i / 40.0)
		curva.add_point(Vector3(sin(a), 0, cos(a)) * 8.0)
	curva.add_point(Vector3(-2.4, 0, 15))
	curva.add_point(Vector3(-2.4, 0, 22))
	for i in 17:  # la vuelta en la rotonda del portón
		var a := lerpf(deg_to_rad(-125), deg_to_rad(125), i / 16.0)
		curva.add_point(Vector3(sin(a) * 3.6, 0, 27.0 + cos(a) * 3.6))
	curva.add_point(Vector3(2.4, 0, 22))
	curva.add_point(Vector3(2.4, 0, 15))
	curva.add_point(curva.get_point_position(0))
	largo = curva.get_baked_length()
	porton = curva.get_closest_offset(Vector3(0, 0, 30.6))
	furgon_s = largo + COLA - FURGON_ATRAS
	_crear_furgon()


func _crear_furgon() -> void:
	furgon = AnimatableBody3D.new()
	furgon.sync_to_physics = false
	add_child(furgon)
	var v: ModeloVehiculo = Piezas.vestir(aldea, furgon, "marchomovil", 27)
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	forma.shape.size = v.caja.size * Vector3(0.92, 0.95, 1.0)
	forma.position = v.caja.get_center()
	furgon.add_child(forma)
	_poner_furgon()


func en_marcha() -> bool:
	return fase != "descanso"


func _punto(s: float) -> Vector3:
	return curva.sample_baked(fposmod(s, largo), true)


func _direccion(s: float) -> Vector3:
	return (_punto(s + 0.5) - _punto(s - 0.5)).normalized()


## Dónde le toca estar ahora a cada uno (en el mundo).
func lugar_de(quien: String) -> Vector3:
	var f: Array = FILA.get(quien, [COLA, 0.0])
	var s: float = avance - f[0]
	var d := _direccion(s)
	return to_global(_punto(s) + Vector3(-d.z, 0, d.x) * f[1])


func mirar_de(quien: String) -> Vector3:
	return global_basis * _direccion(avance - FILA.get(quien, [COLA, 0.0])[0])


func _physics_process(delta: float) -> void:
	if aldea == null or aldea.mundo == null or not aldea.visible:
		return
	if not Red.es_cliente():
		_llevar(delta)
	var fila := _los_que_marchan()
	_cantar(fila, delta)
	_mover_furgon(fila, delta)


## La gente que está marchando ahora mismo, tanto en el anfitrión como en un invitado.
func _los_que_marchan() -> Array:
	var r := []
	for s in get_tree().get_nodes_in_group("supervivientes"):
		if s.estado == "marchar" and FILA.has(s.nombre) and not s.muerto and aldea.dentro(s.global_position):
			r.append(s)
	return r


func _llevar(delta: float) -> void:
	_t -= delta
	var se_puede: bool = not aldea.gente.is_empty() and not aldea.hostil and aldea.mundo.reloj.fase() != "Noche"
	if not se_puede:
		if en_marcha():
			_descansar()
		return
	match fase:
		"descanso":
			if _t <= 0.0:
				fase = "juntarse"
				avance = COLA
				_t = JUNTARSE
		"juntarse":
			if _t <= 0.0 or _mas_atrasado() < 1.2:
				fase = "andar"
				_paro = false
		"andar", "porton":
			if fase == "porton":
				if _t <= 0.0:
					fase = "andar"
				return
			# Se espera a los que se quedaron hablando con alguien, pero no para siempre
			if _mas_atrasado() > 3.5 and _espera < 12.0:
				_espera += delta
				return
			_espera = maxf(0.0, _espera - delta * 0.5)
			avance += VELOCIDAD * delta
			if not _paro and avance >= porton:
				_paro = true
				fase = "porton"
				_t = EN_EL_PORTON
			elif avance >= largo + COLA:
				vueltas += 1
				_descansar()


func _descansar() -> void:
	fase = "descanso"
	_t = DESCANSO


func _mas_atrasado() -> float:
	var peor := 0.0
	for n in aldea.gente:
		var s = aldea.gente[n]
		if is_instance_valid(s) and not s.muerto:
			var d: Vector3 = lugar_de(n) - s.global_position
			peor = maxf(peor, Vector2(d.x, d.z).length())
	return peor


func _cantar(fila: Array, delta: float) -> void:
	_t_canto -= delta
	if _t_canto > 0.0 or fila.is_empty():
		return
	_t_canto = 5.0
	_turno += 1
	var s: Node3D = fila[_turno % fila.size()]
	if s.get("cantos"):
		s.cantar(s.cantos[(_turno / fila.size()) % s.cantos.size()], 4.4)


# ---------------------------------------------------------------- la Marchomóvil

func _mover_furgon(fila: Array, delta: float) -> void:
	var meta := largo + COLA - FURGON_ATRAS  # su sitio de siempre, en el camino de vuelta
	if not fila.is_empty():
		var s: Node3D = fila[0]
		meta = curva.get_closest_offset(to_local(s.global_position)) + FILA[s.nombre][0] - FURGON_ATRAS
	var falta := wrapf(meta - furgon_s, -largo / 2.0, largo / 2.0)
	if fila.is_empty():
		falta = fposmod(meta - furgon_s + 0.5, largo) - 0.5  # siempre hacia delante, nunca marcha atrás
	if falta < 0.15 or _hay_alguien_delante():
		return
	furgon_s += minf(falta, minf(falta * 0.8, VELOCIDAD * 1.8) * delta)
	_poner_furgon()


func _poner_furgon() -> void:
	furgon.position = _punto(furgon_s)
	# (mira al centro entre lo que tiene delante y lo que tiene detrás: dobla suave)
	var d := _punto(furgon_s + 1.6) - _punto(furgon_s - 1.6)
	furgon.rotation.y = atan2(-d.x, -d.z)


## (rendimiento, 29/12/2026: mira 6 veces por segundo, no en cada paso de física, y descarta por
## distancia antes de hacer la cuenta de verdad)
func _hay_alguien_delante() -> bool:
	var ahora := Time.get_ticks_msec()
	if ahora >= _mirar_delante_ms:
		_mirar_delante_ms = ahora + 160
		_tapado = _buscar_delante()
	return _tapado


func _buscar_delante() -> bool:
	for grupo in ["supervivientes", "enemigos", "jugadores", "vehiculos"]:
		for n in get_tree().get_nodes_in_group(grupo):
			if n is Node3D and _estorba_paso(n):
				return true
	return _estorba_paso(aldea.mundo.jugador)


func _estorba_paso(n: Node3D) -> bool:
	var p := n.global_position
	if p.distance_squared_to(furgon.global_position) > 36.0:
		return false
	var l := furgon.to_local(p)
	return absf(l.x) < 1.7 and l.z < 0.0 and l.z > -4.1 and absf(l.y) < 3.0
