extends RefCounted
## SEÑAL DEL CELULAR: cuántas rayitas (0 a 4) hay en un punto del mundo.
## No hay antenas de verdad en el mapa: se hace como si las hubiera en los sitios con gente
## (el barrio, el pueblo, la gasolinera, la granja). Cuanto más lejos, menos señal.
##   - BAJA con: la radiación (el medidor Geiger), las tormentas y los rayos, la lluvia fuerte,
##     estar bajo tierra (búnker: nada) y, un poco, estar dentro de una casa.
##   - SUBE un poco en zonas altas (colinas) y en los pisos de arriba.
##   - Se mueve sola un poquito (como la de verdad), sin saltar a lo loco.
## Se usa así:  var q := Senal.calidad(mundo, posicion)   (0 a 1)   ·   Senal.rayitas(q)  (0 a 4)

## Sitios con "antena": [radio en el que hay señal llena, metros que tarda en apagarse del todo, fuerza]
const ANTENAS := {
	"barrio": [180.0, 1300.0, 1.0],
	"pueblo": [70.0, 650.0, 0.9],
	"gasolinera": [30.0, 420.0, 0.7],
	"gasolinera_media": [25.0, 350.0, 0.6],
	"gasolinera_chica": [20.0, 300.0, 0.5],
	"granja": [20.0, 300.0, 0.6],
}


## Calidad de la señal (0 = nada, 1 = perfecta) en el punto "p".
static func calidad(mundo: Node, p: Vector3) -> float:
	if mundo == null:
		return 0.0
	var q := 0.0
	# 1) Lo cerca que estás de un sitio con gente
	var centro_barrio := Vector3(mundo.tamano_mapa.x / 2.0, 0, mundo.tamano_mapa.y / 2.0)
	q = maxf(q, _de_antena(p, centro_barrio, ANTENAS["barrio"]))
	for lugar in mundo.get_tree().get_nodes_in_group("lugares"):
		var datos: Array = ANTENAS.get(str(lugar.get("tipo")), [])
		if not datos.is_empty():
			q = maxf(q, _de_antena(p, lugar.global_position, datos))
	# 2) Zonas altas: un poco mejor (las colinas y los pisos de arriba)
	var mg: Node = mundo.get("mundo_grande")
	if mg and mg.has_method("altura"):
		var alto := clampf(mg.altura(p.x, p.z) / 30.0, 0.0, 0.2)
		q += alto * minf(1.0, q * 3.0 + 0.25)  # ayuda sobre todo donde ya llega algo de señal
	if p.y > 2.2:
		q += 0.1 * minf(1.0, q * 3.0 + 0.25)
	# 3) Bajo tierra (búnker): casi nada
	if p.y < -1.0:
		q *= 0.08
	elif mundo.has_method("a_cubierto") and mundo.a_cubierto():
		q *= 0.85  # dentro de una casa, un poco menos
	# 4) El tiempo: lluvia fuerte, tormenta, rayos
	var clima: Node = mundo.get("clima")
	if clima:
		var lluvia: float = clima.valor("lluvia")
		q *= 1.0 - 0.3 * clampf((lluvia - 0.4) / 0.6, 0.0, 1.0)  # la llovizna casi no se nota
		q *= 1.0 - 0.4 * clampf(clima.valor("rayos"), 0.0, 1.0)  # la tormenta corta mucho
		q *= 1.0 - 0.25 * clima.valor("acido")
	# 5) Radiación: la "interferencia" del medidor Geiger
	var rad: float = float(mundo.get("nivel_radiacion")) if mundo.get("nivel_radiacion") != null else 0.0
	q *= 1.0 - clampf(rad * 0.9, 0.0, 0.95)
	# 6) Se mueve sola un poquito
	var t := Time.get_ticks_msec() / 1000.0
	q *= 1.0 + (sin(t * 0.21 + p.x * 0.01) * 0.6 + sin(t * 0.53 + p.z * 0.013) * 0.4) * 0.1
	if p.y < -1.0:
		q = minf(q, 0.05)  # bajo tierra no hay nada que hacer
	return clampf(q, 0.0, 1.0)


## Calidad -> rayitas (0 a 4).
static func rayitas(q: float) -> int:
	if q < 0.1:
		return 0
	if q < 0.3:
		return 1
	if q < 0.52:
		return 2
	if q < 0.75:
		return 3
	return 4


## Las rayitas dibujadas con letras: "▂▄▆█" llenas y "·" vacías.
static func dibujo(n: int) -> String:
	var llenas := ["▂", "▄", "▆", "█"]
	var t := ""
	for i in 4:
		t += llenas[i] if i < n else "·"
	return t


static func _de_antena(p: Vector3, donde: Vector3, datos: Array) -> float:
	var d := Vector2(p.x - donde.x, p.z - donde.z).length()
	var lleno: float = datos[0]
	var apaga: float = datos[1]
	if d <= lleno:
		return datos[2]
	return float(datos[2]) * clampf(1.0 - (d - lleno) / apaga, 0.0, 1.0)
