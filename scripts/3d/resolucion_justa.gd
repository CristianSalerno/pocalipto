extends Node
## RESOLUCIÓN JUSTA (31/12/2026, interruptor "resolucion_justa"): para placas de video flojas.
## Si el juego va por debajo de 50 fps Y lo que frena es la placa (no el procesador), el 3D se dibuja un poco
## más chico, por escalones; la pantalla y los textos no cambian. Cuando sobra, vuelve a como lo eligió el jugador.
## Si al bajar no se ganó nada, lo deshace y no insiste por un minuto. Con una placa buena nunca hace nada.

const CADA := 0.5
const ESCALONES := [1.0, 0.85, 0.72, 0.6]
const FPS_POCOS := 50.0
const FPS_BIEN := 57.0
const PARTE_PLACA := 0.75  # la placa ocupa al menos esta parte del fotograma: es ella la que frena
const PACIENCIA_BAJAR := 6  # repasos seguidos (3 segundos)
const PACIENCIA_SUBIR := 16
const OTRA_VEZ := 60.0  # segundos sin insistir con algo que no sirvió

var _escalon := 0
var _espera := 0.0
var _placa := 0.0  # ms de la placa por fotograma, promediados
var _mal := 0
var _bien := 0
var _fps_antes := 0.0  # al bajar: para ver si sirvió
var _juzgar := 0
var _no_bajar := 0.0
var _no_subir := 0.0


func _ready() -> void:
	name = "ResolucionJusta"
	RenderingServer.viewport_set_measure_render_time(get_tree().root.get_viewport_rid(), true)


func _exit_tree() -> void:
	_poner(0)


func _process(delta: float) -> void:
	_placa = lerpf(_placa, RenderingServer.viewport_get_measured_render_time_gpu(get_tree().root.get_viewport_rid()), 0.05)
	_espera -= delta
	if _espera > 0.0:
		return
	_espera = CADA
	_no_bajar -= CADA
	_no_subir -= CADA
	if not Ajustes.con_ahorro("resolucion_justa"):
		_poner(0)
		return
	_repasar(Engine.get_frames_per_second())


func _repasar(fps: float) -> void:
	if fps < 1.0 or _placa <= 0.0:
		return  # (hay placas que no saben decir cuánto tardan)
	if _juzgar > 0:
		_juzgar -= 1
		if _juzgar == 0 and fps < _fps_antes * 1.04:
			_poner(_escalon - 1)
			_no_bajar = OTRA_VEZ
		return
	_mal = _mal + 1 if fps < FPS_POCOS and _placa > PARTE_PLACA * 1000.0 / fps else 0
	if _mal >= PACIENCIA_BAJAR and _escalon < ESCALONES.size() - 1 and _no_bajar <= 0.0:
		_fps_antes = fps
		_juzgar = 6
		_no_subir = 15.0
		_poner(_escalon + 1)
		return
	# Para volver a subir, lo que tardaría con más píxeles tiene que entrar holgado en 60 fps
	if _escalon == 0:
		return
	var mas: float = pow(ESCALONES[_escalon - 1] / ESCALONES[_escalon], 2.0)
	_bien = _bien + 1 if fps > FPS_BIEN and _placa * mas < 12.0 else 0
	if _bien >= PACIENCIA_SUBIR and _no_subir <= 0.0:
		_no_subir = OTRA_VEZ
		_poner(_escalon - 1)


func _poner(cual: int) -> void:
	_mal = 0
	_bien = 0
	if cual == _escalon:
		return
	_escalon = cual
	Ajustes.escala_justa = ESCALONES[cual]
	Ajustes.ajustar_3d()
	if OS.get_environment("PLACA_FLOJA") != "":
		print("RESOLUCION JUSTA: escalón %d a %d fps, placa %.1f ms" % [_escalon, Engine.get_frames_per_second(), _placa])
