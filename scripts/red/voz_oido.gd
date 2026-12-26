## Lo que se oye de UN jugador (P3-85 y P3-86): junta sus paquetes, los pone en orden, tapa los que faltan y los
## reproduce por dos sitios: su cabeza (cercanía) y el auricular (llamada). Lo crea y lo borra scripts/red/red_voz.gd.
extends Node

const Codec = preload("res://scripts/red/voz_codec.gd")

const CERCA := 1  # banderas del paquete
const LLAMADA := 2

const ESPERA_INICIAL := 2  # paquetes que se juntan antes de empezar a sonar (80 ms)
const COLCHON := 0.05  # con menos sonido que esto por delante, el paquete que falta se da por perdido
const RETRASO_MAXIMO := 0.24  # si se acumula más, se salta un paquete para ponerse al día
const COLA_MAXIMA := 12
const INVENTADOS := 3  # paquetes seguidos que se tapan repitiendo el último, cada vez más bajo
const PARED_DB := 14.0  # lo que baja con una pared en medio

var cerca: AudioStreamPlayer3D
var telefono: AudioStreamPlayer
var hablando := false  # ¿está sonando ahora?
var nivel := 0.0
var pared := 0.0  # 0 = nada en medio, 1 = pared entera (se mueve poco a poco)
var pared_meta := 0.0
var rayas := 4  # la peor señal de los dos (0 a 4)
var acople := 0.0  # 0 a 1: los dos teléfonos juntos se pisan y pitan
var volumen_db := 0.0
var por_telefono := false

var recibidos := 0
var perdidos := 0
var tardios := 0
var cortes := 0  # trozos comidos por la mala señal

var _cola := {}  # número → paquete
var _siguiente := -1
var _delante := 0.0  # segundos de sonido ya entregados que todavía no sonaron
var _ultimo := PackedFloat32Array()
var _inventados := 0
var _callado := 0.0
var _esperando := 0.0
var _suave := 0.0  # memoria del filtro de pared
var _fase := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	cerca = AudioStreamPlayer3D.new()
	cerca.stream = _generador()
	cerca.bus = &"Voces"
	cerca.unit_size = 5.0
	cerca.max_distance = 24.0
	cerca.max_db = 0.0
	cerca.attenuation_filter_cutoff_hz = 20500.0
	add_child(cerca)
	telefono = AudioStreamPlayer.new()
	telefono.stream = _generador()
	telefono.bus = &"VozTelefono"
	add_child(telefono)


func _generador() -> AudioStreamGenerator:
	var g := AudioStreamGenerator.new()
	g.mix_rate = Codec.MUESTRAS_S
	g.buffer_length = 0.4
	return g


func recibir(p: PackedByteArray) -> void:
	var n := Codec.numero(p)
	recibidos += 1
	if _siguiente >= 0:
		if absi(n - _siguiente) > 50:
			_reiniciar()  # empezó a contar de nuevo
		elif n < _siguiente:
			tardios += 1
			return
	_cola[n] = p
	while _cola.size() > COLA_MAXIMA:
		_cola.erase(_cola.keys().min())


func avanzar(delta: float) -> void:
	_delante = maxf(_delante - delta, 0.0)
	pared = move_toward(pared, pared_meta, delta * 4.0)
	cerca.volume_db = volumen_db - PARED_DB * pared
	if _siguiente < 0:
		_esperando = _esperando + delta if not _cola.is_empty() else 0.0
		if _cola.size() < ESPERA_INICIAL and _esperando < 0.12:
			_apagar_si_calla(delta)
			return
		_siguiente = _cola.keys().min()
		_esperando = 0.0
		if not cerca.playing:
			cerca.play()
		if not telefono.playing:
			telefono.play()
	while _delante < RETRASO_MAXIMO:
		if _cola.has(_siguiente):
			var p: PackedByteArray = _cola[_siguiente]
			_cola.erase(_siguiente)
			_siguiente += 1
			_inventados = 0
			_ultimo = Codec.decodificar(p)
			_sonar(_ultimo, Codec.banderas(p), _siguiente)
		elif not _cola.is_empty() and _delante < COLCHON:
			# Falta uno y ya no hay tiempo de esperarlo
			perdidos += 1
			_siguiente += 1
			_inventados += 1
			if _inventados > INVENTADOS or _ultimo.is_empty():
				_siguiente = _cola.keys().min()
				continue
			for i in _ultimo.size():
				_ultimo[i] *= 0.55
			_sonar(_ultimo, CERCA if not por_telefono else CERCA | LLAMADA, _siguiente)
		else:
			break
	if _delante >= RETRASO_MAXIMO and _cola.size() > 3:
		_cola.erase(_siguiente)
		_siguiente += 1
	_apagar_si_calla(delta)


func _apagar_si_calla(delta: float) -> void:
	if _delante > 0.0:
		_callado = 0.0
		hablando = true
		return
	_callado += delta
	if _callado > 0.25:
		hablando = false
		nivel = 0.0
		por_telefono = false
		if _siguiente >= 0:
			_reiniciar()
	if _callado > 1.5 and cerca.playing:
		cerca.stop()
		telefono.stop()


func _reiniciar() -> void:
	_cola.clear()
	_siguiente = -1
	_ultimo = PackedFloat32Array()
	_inventados = 0


func callar() -> void:
	_reiniciar()
	_delante = 0.0
	hablando = false
	por_telefono = false
	nivel = 0.0
	cerca.stop()
	telefono.stop()


func _sonar(s: PackedFloat32Array, banderas: int, n: int) -> void:
	_delante += float(s.size()) / Codec.MUESTRAS_S
	nivel = Codec.nivel(s)
	por_telefono = banderas & LLAMADA != 0
	if banderas & CERCA:
		_empujar(cerca.get_stream_playback(), _tras_pared(s) if pared > 0.02 else s)
	if por_telefono:
		_empujar(telefono.get_stream_playback(), _por_la_linea(s, n))


func _empujar(sitio: AudioStreamGeneratorPlayback, s: PackedFloat32Array) -> void:
	if sitio == null or not sitio.can_push_buffer(s.size()):
		return
	var pares := PackedVector2Array()
	pares.resize(s.size())
	for i in s.size():
		pares[i] = Vector2(s[i], s[i])
	sitio.push_buffer(pares)


## Una pared se come los agudos: quedan los graves.
func _tras_pared(s: PackedFloat32Array) -> PackedFloat32Array:
	var fuera := s.duplicate()
	var a := lerpf(1.0, 0.2, pared)
	var y := _suave
	for i in fuera.size():
		y += a * (fuera[i] - y)
		fuera[i] = y
	_suave = y
	return fuera


## Qué parte de los trozos se come la línea con estas rayitas.
static func parte_cortada(cuantas: int) -> float:
	return [1.0, 0.4, 0.12, 0.0, 0.0][clampi(cuantas, 0, 4)]


## La línea: con mala señal se corta a ratos (de a 120 ms, así se pierden sílabas enteras) y chista; con los dos
## teléfonos juntos, pita.
func _por_la_linea(s: PackedFloat32Array, n: int) -> PackedFloat32Array:
	var cortado := float(hash(n / 3) % 1000) / 1000.0 < parte_cortada(rayas)
	if cortado:
		cortes += 1
	elif rayas > 2 and acople <= 0.0:
		return s
	var fuera := s.duplicate()
	var chista := 0.0 if rayas > 2 else (0.02 if rayas == 2 else 0.05)
	var pito := acople * (0.06 + minf(nivel, 0.3))
	for i in fuera.size():
		var x := 0.0 if cortado else fuera[i]
		if chista > 0.0:
			x += randf_range(-chista, chista)
		if pito > 0.0:
			_fase += TAU * 1900.0 / Codec.MUESTRAS_S
			x += sin(_fase) * pito
		fuera[i] = x
	_fase = fmod(_fase, TAU)
	return fuera
