extends RefCounted
## CIELO DE DÍA (20/12/2026): los colores de la luz según la hora, como se ven de verdad.
## Se usa si Ajustes.cielo_nuevo está encendido (menú F2); si no, queda la luz de antes.
##
## Cómo es en la realidad (y cómo lo hacen los juegos con ciclo de día):
##   - AMANECER: el aire de la mañana está limpio y frío. Antes de que salga el sol todo es azul
##     ("hora azul"); cuando sale, la luz directa es suave (un dorado rosado pálido) pero lo que
##     está a la sombra lo ilumina el cielo, que es azul-lavanda: sombras largas y azuladas.
##   - MEDIODÍA: el sol es casi blanco y alto (sombras cortas); el cielo ilumina con un azul
##     muy suave. La bruma lejana es gris-azulada clara, no marrón.
##   - ATARDECER: después de todo el día el aire tiene polvo y humedad, y el sol bajo atraviesa
##     mucha atmósfera: llega naranja, y el cielo y la bruma se tiñen de naranja-rosado.
##     Justo después de ponerse, un rato morado (crepúsculo) y luego la noche.
##   - NIEBLA DE DÍA: no es oscura: la luz del cielo rebota dentro de ella y la hace brillar
##     (blanco-gris). Se ve menos lejos, pero lo de cerca se ve bien.
## Los juegos lo hacen igual: una tabla de colores por hora para el sol, el cielo (luz ambiente)
## y la niebla, y se mezcla entre una hora y la siguiente.
##
## Cada fila: hora · color del sol · luz ambiente (el cielo, lo que ilumina las sombras) · niebla
## (bruma a lo lejos y fondo). De noche manda la noche de siempre: mundo_3d.gd mezcla estos colores
## con los de la noche según cuánta luz de día hay (reloj.luz_del_dia()).
const TRAMOS := [
	[4.0, Color(0.70, 0.72, 1.00), Color(0.30, 0.36, 0.66), Color(0.24, 0.28, 0.48)],  # alba: todo azul
	[6.0, Color(1.00, 0.74, 0.64), Color(0.46, 0.54, 0.86), Color(0.60, 0.62, 0.86)],  # sale el sol: rosado suave, cielo azul-lavanda
	[7.2, Color(1.00, 0.85, 0.74), Color(0.55, 0.63, 0.88), Color(0.70, 0.75, 0.90)],  # mañana fresca
	[9.5, Color(1.00, 0.94, 0.86), Color(0.60, 0.67, 0.84), Color(0.76, 0.80, 0.87)],
	[13.0, Color(1.00, 0.97, 0.92), Color(0.62, 0.68, 0.80), Color(0.78, 0.80, 0.84)],  # mediodía: casi blanco
	[16.5, Color(1.00, 0.90, 0.76), Color(0.64, 0.66, 0.74), Color(0.80, 0.78, 0.76)],  # tarde: se entibia
	[18.5, Color(1.00, 0.68, 0.38), Color(0.72, 0.60, 0.60), Color(0.92, 0.70, 0.56)],
	[19.5, Color(1.00, 0.50, 0.22), Color(0.72, 0.50, 0.52), Color(0.96, 0.60, 0.44)],  # atardecer: naranja-rosado
	[20.4, Color(0.95, 0.38, 0.30), Color(0.42, 0.32, 0.52), Color(0.46, 0.30, 0.42)],  # crepúsculo morado
	[21.5, Color(0.60, 0.40, 0.60), Color(0.22, 0.24, 0.44), Color(0.10, 0.10, 0.20)],
]

## Niebla que VA Y VIENE: cuánto de la niebla del clima hay ahora (0,3 = se abre, 0,85 = lo más
## espeso). Tres olas lentas de distinto largo (en minutos del juego), así nunca se repite igual:
## a la velocidad normal, se espesa y se abre en uno o dos minutos reales.
## (Lo más espeso es un 15 % menos que la niebla de antes, para que siempre se vea algo.)
const RESPIRO_MIN := 0.3
const RESPIRO_MAX := 0.85


static func _tramo(hora: float, columna: int) -> Color:
	if hora <= TRAMOS[0][0]:
		return TRAMOS[0][columna]
	for i in range(1, TRAMOS.size()):
		if hora <= TRAMOS[i][0]:
			var a: Array = TRAMOS[i - 1]
			var b: Array = TRAMOS[i]
			var t := smoothstep(0.0, 1.0, (hora - a[0]) / (b[0] - a[0]))
			return (a[columna] as Color).lerp(b[columna], t)
	return TRAMOS[TRAMOS.size() - 1][columna]


static func sol(hora: float) -> Color:
	return _tramo(hora, 1)


static func ambiente(hora: float) -> Color:
	return _tramo(hora, 2)


static func niebla(hora: float) -> Color:
	return _tramo(hora, 3)


## De 0 (niebla abierta) a 1 (lo más espeso), según el momento (minutos del juego).
static func ola_niebla(minutos: float) -> float:
	var s := sin(minutos / 140.0 * TAU) * 0.5 + sin(minutos / 233.0 * TAU + 1.3) * 0.33 + sin(minutos / 61.0 * TAU + 4.0) * 0.17
	return clampf(s * 0.5 + 0.5, 0.0, 1.0)


static func respiro(minutos: float) -> float:
	return lerpf(RESPIRO_MIN, RESPIRO_MAX, ola_niebla(minutos))
