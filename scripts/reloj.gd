extends Node
## Reloj del juego: cuenta los días y la hora, y calcula cuánta luz de día hay.
## La luz cambia poco a poco: amanece entre las 5:00 y las 8:00
## y anochece entre las 18:00 y las 21:00.

signal nuevo_dia(numero: int)  # se emite cada vez que pasa la medianoche
signal tiempo_pasado(minutos: float)  # se emite cada vez que avanza el reloj
signal cambio_de_fase(fase: String)  # "Amanecer", "Día", "Atardecer" o "Noche"

## Velocidad del tiempo: minutos de juego que pasan por cada segundo real.
## Con 2.0, un día entero dura 12 minutos reales.
const MINUTOS_POR_SEGUNDO := 2.0
## Tecla de prueba: mientras se mantiene pulsada, el tiempo va así de rápido.
const ACELERACION_PRUEBA := 30.0

## La hora a la que empieza la partida se elige en el menú: Opciones > Hora de inicio
## (se guarda en scripts/ajustes.gd). Por defecto, las 16:00.
const AMANECER_EMPIEZA := 5.0
const AMANECER_TERMINA := 8.0
const ANOCHECER_EMPIEZA := 18.0
const ANOCHECER_TERMINA := 21.0

var dia := 1
var hora_inicio := 16.0  # se cambia en _ready() con lo elegido en Opciones
var minutos := hora_inicio * 60.0  # minutos desde la medianoche (0 a 1440)
var acelerado := false
var minutos_por_segundo := MINUTOS_POR_SEGUNDO  # se cambia en Opciones → Duración del día
var fase_actual := ""


func _ready() -> void:
	hora_inicio = float(Ajustes.hora_inicio)
	minutos = hora_inicio * 60.0
	minutos_por_segundo = Ajustes.minutos_por_segundo()


func _process(delta: float) -> void:
	acelerado = Input.is_action_pressed("acelerar_tiempo") and not Red.es_cliente()  # (online: solo el anfitrión)
	var velocidad := minutos_por_segundo * (ACELERACION_PRUEBA if acelerado else 1.0)
	avanzar(delta * velocidad)


## Hace pasar "cantidad" minutos de juego.
func avanzar(cantidad: float) -> void:
	minutos += cantidad
	tiempo_pasado.emit(cantidad)
	var f := fase()
	if f != fase_actual:
		var era := fase_actual
		fase_actual = f
		if era != "":
			cambio_de_fase.emit(f)
	while minutos >= 1440.0:
		minutos -= 1440.0
		dia += 1
		nuevo_dia.emit(dia)


## Parte del día: "Amanecer", "Día", "Atardecer" o "Noche".
func fase() -> String:
	var h := hora()
	if h >= AMANECER_EMPIEZA and h < AMANECER_TERMINA:
		return "Amanecer"
	if h >= AMANECER_TERMINA and h < ANOCHECER_EMPIEZA:
		return "Día"
	if h >= ANOCHECER_EMPIEZA and h < ANOCHECER_TERMINA:
		return "Atardecer"
	return "Noche"


## Hora actual con decimales (por ejemplo 19.5 = las 19:30).
func hora() -> float:
	return minutos / 60.0


## Cuánta luz de día hay: 0 = noche cerrada, 1 = pleno día.
func luz_del_dia() -> float:
	var h := hora()
	if h < AMANECER_EMPIEZA or h >= ANOCHECER_TERMINA:
		return 0.0
	if h < AMANECER_TERMINA:
		return smoothstep(AMANECER_EMPIEZA, AMANECER_TERMINA, h)
	if h < ANOCHECER_EMPIEZA:
		return 1.0
	return 1.0 - smoothstep(ANOCHECER_EMPIEZA, ANOCHECER_TERMINA, h)


## Texto para la pantalla: "Día 1 · 19:05"
func texto() -> String:
	var total := int(minutos)
	var fases := {"Amanecer": "Dawn", "Día": "Day", "Atardecer": "Dusk", "Noche": "Night"}  # (en pantalla, en inglés)
	return "Day %d · %02d:%02d  ·  %s" % [dia, floori(total / 60.0), total % 60, fases.get(fase(), fase())]
