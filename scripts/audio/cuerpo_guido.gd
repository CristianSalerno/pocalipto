extends Node
## EL CUERPO DE GUIDO (sonido vivo, lote 9): lo que se oye "por dentro", en el medio de la cabeza.
##   - Respiración agitada: sube corriendo, con poca energía y con miedo (infectados en alerta o persiguiendo).
##   - Jadeo: al pararse después de correr un buen rato.
##   - Latidos: con miedo o con poca salud; más rápidos y fuertes cuanto peor.
##   - Alivio: un resoplido cuando el peligro pasa después de un buen susto.
## El miedo lo da el director de tensión (SonidoVivo.miedo); si está apagado, se calcula aquí más simple.

var esfuerzo := 0.0  # 0 a 1: sube corriendo, baja parado
var miedo := 0.0  # 0 a 1 (suavizado)
var _respiracion: AudioStreamPlayer
var _latido: AudioStreamPlayer
var _suelto: AudioStreamPlayer
var _vol_respiracion := 0.0
var _hasta_latido := 0.0
var oscuro := 0.0  # 0..1: cuánto lleva Guido a oscuras (de noche, sin luz)
var _modo_antes := ""
var _susto_maximo := 0.0


func _ready() -> void:
	_respiracion = _reproductor()
	var s := SonidoVivo.uno("cuerpo/respiracion")
	if s:
		_respiracion.stream = SonidoVivo.en_bucle(s)
	_latido = _reproductor()
	_latido.stream = SonidoVivo.uno("cuerpo/latido")
	_suelto = _reproductor()


func _reproductor() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = &"Cuerpo"
	p.volume_db = -80.0
	add_child(p)
	return p


func _process(delta: float) -> void:
	var sv := SonidoVivo
	if sv.mundo == null or get_tree().paused:
		return
	var jugador: Node = sv.mundo.jugador
	var vida: Node = sv.mundo.get("supervivencia")
	var activo: bool = sv.on("cuerpo") and vida != null and not vida.esta_muerto
	var modo: String = jugador.modo
	var corriendo: bool = modo == "correr" and not sv.mundo.get("coche_actual") and not sv.mundo.get("bici_actual")
	esfuerzo = clampf(esfuerzo + delta * (0.07 if corriendo else -0.05), 0.0, 1.0)
	var cansancio: float = 1.0 - smoothstep(10.0, 35.0, vida.energia) if vida else 0.0
	var objetivo_miedo: float = sv.miedo if sv.miedo >= 0.0 else maxf(sv.persecucion, (1.0 - sv.calma) * 0.6)
	miedo = move_toward(miedo, objetivo_miedo, delta * (0.8 if objetivo_miedo > miedo else 0.12))
	_susto_maximo = maxf(_susto_maximo, miedo)
	# A oscuras: de noche, sin luz cerca y sin linterna, el cuerpo se pone alerta (latido y respiración muy leves)
	var noche: float = 1.0 - sv.mundo.reloj.luz_del_dia() if sv.mundo.get("reloj") else 0.0
	var sin_luz: bool = not bool(sv.mundo.get("jugador_iluminado")) and not bool(sv.mundo.get("lleva_linterna"))
	oscuro = move_toward(oscuro, smoothstep(0.6, 0.95, noche) if sin_luz else 0.0, delta * 0.15)
	# Respiración (agotado: cansancio o esfuerzo de correr; con miedo; un poco a oscuras)
	var resp := clampf(maxf(esfuerzo, cansancio) * 0.9 + miedo * 0.45 + oscuro * 0.18, 0.0, 1.0)
	if not activo:
		resp = 0.0
	_vol_respiracion = lerpf(_vol_respiracion, resp, 1.0 - exp(-delta * 2.0))
	_respiracion.volume_db = linear_to_db(maxf(_vol_respiracion, 0.0001)) - 11.0  # (antes -6: más sutil)
	_respiracion.pitch_scale = 1.0 + _vol_respiracion * 0.18
	if _vol_respiracion > 0.03 and not _respiracion.playing:
		_respiracion.play(randf() * 3.0)
	elif _vol_respiracion <= 0.03 and _respiracion.playing:
		_respiracion.stop()
	# Jadeo al pararse después de correr
	if activo and _modo_antes == "correr" and modo in ["parado", "andar"] and esfuerzo > 0.55:
		_soltar("cuerpo/jadeo", -10.0)
	_modo_antes = modo
	# Latidos
	var herido: float = 1.0 - smoothstep(15.0, 40.0, vida.salud) if vida else 0.0
	var pulso := maxf(maxf(miedo, herido), oscuro * 0.42)  # a oscuras: un latido lento y bajito, de fondo
	_hasta_latido -= delta
	if activo and pulso > 0.3 and _hasta_latido <= 0.0:
		var por_minuto := lerpf(70.0, 140.0, pulso)
		_hasta_latido = 60.0 / por_minuto
		_latido.volume_db = lerpf(-28.0, -8.0, smoothstep(0.3, 1.0, pulso))  # (antes -20 a -3)
		_latido.pitch_scale = lerpf(0.95, 1.1, pulso)
		_latido.play()
	# Alivio: pasó un buen susto
	if miedo < 0.1 and _susto_maximo > 0.6:
		_susto_maximo = 0.0
		if activo:
			_soltar("cuerpo/alivio", -6.0)


func _soltar(nombre: String, volumen_db: float) -> void:
	if _suelto.playing:
		return
	_suelto.stream = SonidoVivo.uno(nombre)
	_suelto.volume_db = volumen_db
	_suelto.pitch_scale = randf_range(0.95, 1.05)
	_suelto.play()
