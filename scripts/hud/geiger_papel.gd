extends Control
## SONIDO DE LA RADIACIÓN (HUD nuevo). Sustituye al medidor grande scripts/geiger.gd:
## lo que se VE ahora es el chip "Radiation" de la columna de estados (scripts/hud/estados.gd);
## aquí solo se guardan los números y se genera el sonido.
##   - Sin radiación: silencio total (el reproductor ni siquiera suena).
##   - Con radiación: chasquidos de contador Geiger, al azar como la radiación de verdad,
##     más seguidos cuanta más radiación hay donde estás.
##   - Con mucha (nivel > ZUMBIDO_DESDE): además un zumbido grave suave que sube con el nivel.
## Se genera todo por código (AudioStreamGenerator), sin archivos de sonido.
## API (la misma que geiger.gd): actualizar(nivel, dosis, acido) y las variables nivel, dosis, acido.

const MUESTREO := 22050.0
const CHASQUIDO := 70  # muestras que dura un chasquido (unos 3 ms)
const ZUMBIDO_DESDE := 0.6  # nivel a partir del que suena el zumbido grave
const ZUMBIDO_HZ := 52.0

var nivel := 0.0  # radiación de ahora donde estás (0 = nada; 1 = mucha)
var dosis := 0.0  # 0..100, la acumulada (supervivencia.radiacion)
var acido := false  # te está mojando la lluvia ácida
var ultimo_chasquido := -10.0  # segundos (para que el chip parpadee con cada chasquido)

var _reproductor: AudioStreamPlayer
var _salida: AudioStreamGeneratorPlayback
var _hasta_chasquido := 0.0
var _muestras_chasquido := 0
var _fase := 0.0
var _zumbido := 0.0  # volumen del zumbido (suave, sigue al nivel)
var _tiempo := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE  # (no se ve: es un Control solo para encajar en hud.geiger)
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = MUESTREO
	gen.buffer_length = 0.15
	_reproductor = AudioStreamPlayer.new()
	_reproductor.stream = gen
	_reproductor.volume_db = -8.0
	add_child(_reproductor)


func actualizar(p_nivel: float, p_dosis: float, p_acido: bool) -> void:
	nivel = p_nivel
	dosis = p_dosis
	acido = p_acido


## true durante un instante después de cada chasquido.
func chasquido_reciente() -> bool:
	return _tiempo - ultimo_chasquido < 0.07


func _process(delta: float) -> void:
	_tiempo += delta
	var suena := nivel > 0.001 or _zumbido > 0.001 or _muestras_chasquido > 0
	if not suena:
		if _reproductor.playing:
			_reproductor.stop()  # silencio total: ni se genera nada
			_salida = null
		return
	if not _reproductor.playing:
		_reproductor.play()
		_salida = _reproductor.get_stream_playback() as AudioStreamGeneratorPlayback
		_hasta_chasquido = _espera_al_azar()
	_sonar()


func _espera_al_azar() -> float:
	var por_segundo := maxf(0.01, nivel * 30.0)
	return -log(maxf(randf(), 0.0001)) / por_segundo  # al azar, como la radiación de verdad


func _sonar() -> void:
	if _salida == null:
		return
	var meta_zumbido := clampf((nivel - ZUMBIDO_DESDE) / 1.2, 0.0, 1.0) * 0.12
	for i in _salida.get_frames_available():
		var v := 0.0
		# Chasquido: ruido muy corto que se apaga
		if _muestras_chasquido > 0:
			v = randf_range(-1.0, 1.0) * (float(_muestras_chasquido) / CHASQUIDO) * 0.9
			_muestras_chasquido -= 1
		elif nivel > 0.001:
			_hasta_chasquido -= 1.0 / MUESTREO
			if _hasta_chasquido <= 0.0:
				_hasta_chasquido = _espera_al_azar()
				_muestras_chasquido = CHASQUIDO
				ultimo_chasquido = _tiempo
		# Zumbido grave (sube y baja despacio para que no dé saltos)
		_zumbido = move_toward(_zumbido, meta_zumbido, 0.5 / MUESTREO)
		if _zumbido > 0.0005:
			_fase = fmod(_fase + ZUMBIDO_HZ / MUESTREO, 1.0)
			var onda := sin(_fase * TAU) + 0.35 * sin(_fase * TAU * 2.0) + 0.12 * sin(_fase * TAU * 3.0)
			v += onda * _zumbido * (0.8 + 0.2 * sin(_tiempo * 3.0))
		_salida.push_frame(Vector2(v, v))
