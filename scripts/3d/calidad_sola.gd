extends Node
## CALIDAD AUTOMÁTICA (29/12/2026): si el juego anda lento un buen rato, baja un escalón la calidad
## gráfica (alta → baja → muy baja), la guarda y avisa. Nunca sube sola: así no va y viene.
## Se apaga en Opciones ("Automatic quality"). En las pruebas y mediciones no hace nada.

const Partida := preload("res://scripts/partida.gd")
const ESPERA := 15.0  # segundos del principio que no cuentan (se está terminando de cargar)
const TRAMO := 5.0  # se mira la media de cada tramo de 5 segundos
const TRAMOS_LENTOS := 2  # tramos lentos seguidos para bajar
const FPS_MINIMO := 32.0

var _espera := ESPERA
var _tiempo := 0.0
var _fotogramas := 0
var _lentos := 0
var _antes := 0.0
var guardar := true  # las pruebas lo apagan


func _ready() -> void:
	name = "CalidadSola"
	set_process(not Partida.es_prueba())


func _process(_delta: float) -> void:
	# El reloj de verdad: con el juego muy lento, delta puede venir recortado
	var ahora := Time.get_ticks_usec() / 1000000.0
	var paso := ahora - _antes
	_antes = ahora
	# Sin el foco, el sistema frena el juego a propósito: ese rato no cuenta. Un parón suelto, tampoco
	if not Ajustes.calidad_sola or not get_window().has_focus() or paso > 1.0:
		_tiempo = 0.0
		_fotogramas = 0
		return
	if _espera > 0.0:
		_espera -= paso
		return
	_tiempo += paso
	_fotogramas += 1
	if _tiempo < TRAMO:
		return
	tramo(_fotogramas / _tiempo)
	_tiempo = 0.0
	_fotogramas = 0


## Lo que hace con la media de fps de un tramo (aparte, para poder probarlo)
func tramo(fps: float) -> void:
	var minimo := FPS_MINIMO
	if Engine.max_fps > 0:
		minimo = minf(minimo, Engine.max_fps * 0.8)  # si se eligió un tope bajo, no es lentitud
	_lentos = _lentos + 1 if fps < minimo else 0
	if _lentos < TRAMOS_LENTOS or Ajustes.calidad() >= 2:
		return
	_lentos = 0
	_espera = ESPERA  # darle tiempo a notarse antes de bajar otra vez
	Ajustes.poner_calidad(Ajustes.calidad() + 1)
	if guardar:
		Ajustes.guardar()
	var mundo := get_parent()
	if mundo.has_method("mostrar_mensaje"):
		mundo.mostrar_mensaje("The game was running slow. Graphics quality is now: %s. (Options to change it)" % Ajustes.CALIDADES[Ajustes.calidad()], 6.0)
