extends Node
## CLIMA: el tiempo que hace va cambiando solo cada pocas horas del juego,
## pasando MUY poco a poco de uno a otro (4 horas del juego: unos 2 minutos de verdad), y por etapas:
## primero se juntan las nubes, baja la luz y se levanta viento; recién después caen las primeras gotas,
## y al final los rayos. Al despejar, al revés: primero afloja la lluvia y después se abre el cielo (ETAPAS).
##   Tranquilos: despejado · nublado
##   Niebla:     niebla · niebla espesa (casi no se ve a 15 metros)
##   Mojados:    llovizna · lluvia · tormenta (lluvia fuerte, viento y rayos) · lluvia ácida
##   Raro:       relámpagos (sin lluvia: rayos a lo lejos, cielo cargado)
## El tiempo NO se sortea suelto: sigue un "frente" (FRENTES), como el de verdad. Después de nublado
## suele llover; la lluvia se pone fuerte y se larga la tormenta; la tormenta despeja; la niebla sale
## sobre todo de noche y de madrugada. A la larga: ~40 % tranquilo, ~15 % niebla, ~45 % mojado.
## Cada clima cambia la bruma, las nubes, la luz del sol, la lluvia, el viento y los rayos.
## Lo que se ve y se oye (rayos, truenos, sonido de la lluvia, viento) lo hace scripts/3d/tormenta_3d.gd.
## LLUVIA ÁCIDA: verde y espesa. Si te pilla sin techo encima, te quema la piel (baja la salud)
## y te da radiación (ver el medidor Geiger del HUD). Bajo techo, en el coche o en el búnker, nada.
## Con lluvia, los infectados te oyen menos (el ruido de la lluvia te tapa).
## VITRINA DEL CLIMA (F7): para elegir cualquier clima y la hora y probarlos (scripts/vitrina_clima.gd).

signal cambiado(nombre: String)  # empieza a cambiar a otro clima

## Cada clima:
##   bruma: niebla general · bruma_suelo: niebla pegada al suelo · nubes: sombras de nubes en el suelo
##   luz: cuánto sol llega (1 = todo) · lluvia: cuánta lluvia (0 a 1) · acido: lluvia ácida
##   viento: lo que tuerce la lluvia y hace sonar las ráfagas · rayos: cuántos caen (1 = uno cada 3 s)
##   rayos_cerca: cuánto pueden acercarse (0 = solo en el horizonte, 1 = encima tuyo)
##   duracion: cuántas horas del juego dura (entre una y otra)
const CLIMAS := {
	"despejado": {"nombre": "Despejado", "bruma": 0.0, "bruma_suelo": 0.0, "nubes": 0.35, "luz": 1.0, "lluvia": 0.0, "acido": 0.0,
		"viento": 0.15, "rayos": 0.0, "rayos_cerca": 0.0, "duracion": [3.0, 7.0]},
	"nublado": {"nombre": "Nublado", "bruma": 0.006, "bruma_suelo": 0.0, "nubes": 0.85, "luz": 0.55, "lluvia": 0.0, "acido": 0.0,
		"viento": 0.35, "rayos": 0.0, "rayos_cerca": 0.0, "duracion": [2.5, 6.0]},
	"niebla": {"nombre": "Niebla", "bruma": 0.03, "bruma_suelo": 0.35, "nubes": 0.6, "luz": 0.6, "lluvia": 0.0, "acido": 0.0,
		"viento": 0.05, "rayos": 0.0, "rayos_cerca": 0.0, "duracion": [3.0, 6.0]},
	"niebla_densa": {"nombre": "Niebla espesa", "bruma": 0.042, "bruma_suelo": 0.6, "nubes": 0.7, "luz": 0.45, "lluvia": 0.0, "acido": 0.0,
		"viento": 0.0, "rayos": 0.0, "rayos_cerca": 0.0, "duracion": [2.0, 4.0]},
	"llovizna": {"nombre": "Llovizna", "bruma": 0.012, "bruma_suelo": 0.12, "nubes": 0.95, "luz": 0.48, "lluvia": 0.3, "acido": 0.0,
		"viento": 0.3, "rayos": 0.0, "rayos_cerca": 0.0, "duracion": [2.5, 5.0]},
	"lluvia": {"nombre": "Lluvia", "bruma": 0.009, "bruma_suelo": 0.06, "nubes": 1.0, "luz": 0.4, "lluvia": 0.75, "acido": 0.0,
		"viento": 0.5, "rayos": 0.08, "rayos_cerca": 0.0, "duracion": [2.5, 5.0]},
	"tormenta": {"nombre": "Tormenta", "bruma": 0.012, "bruma_suelo": 0.06, "nubes": 1.0, "luz": 0.26, "lluvia": 1.0, "acido": 0.0,
		"viento": 1.0, "rayos": 1.0, "rayos_cerca": 1.0, "duracion": [2.0, 4.0]},
	"relampagos": {"nombre": "Relámpagos", "bruma": 0.008, "bruma_suelo": 0.03, "nubes": 1.0, "luz": 0.38, "lluvia": 0.0, "acido": 0.0,
		"viento": 0.6, "rayos": 0.55, "rayos_cerca": 0.15, "duracion": [1.5, 3.0]},
	"acida": {"nombre": "Lluvia ácida", "bruma": 0.014, "bruma_suelo": 0.12, "nubes": 1.0, "luz": 0.34, "lluvia": 1.0, "acido": 1.0,
		"viento": 0.4, "rayos": 0.15, "rayos_cerca": 0.3, "duracion": [1.0, 2.5]},
	# Nieve (MS-06): se junta de a poco en todo (scripts/3d/invierno/nevada.gd)
	"nevada": {"nombre": "Nevada", "bruma": 0.011, "bruma_suelo": 0.05, "nubes": 0.95, "luz": 0.5, "lluvia": 0.0, "acido": 0.0,
		"nieve": 0.55, "viento": 0.22, "rayos": 0.0, "rayos_cerca": 0.0, "duracion": [3.0, 6.0]},
	"ventisca": {"nombre": "Ventisca", "bruma": 0.034, "bruma_suelo": 0.2, "nubes": 1.0, "luz": 0.36, "lluvia": 0.0, "acido": 0.0,
		"nieve": 1.0, "viento": 0.95, "rayos": 0.0, "rayos_cerca": 0.0, "duracion": [1.5, 3.0]},
}
## El orden en que salen en la vitrina y en FRENTES.
const ORDEN := ["despejado", "nublado", "niebla", "niebla_densa", "llovizna", "lluvia", "tormenta", "relampagos", "acida", "nevada", "ventisca"]
## FRENTES: de cada clima (fila, en el orden de ORDEN), qué chance hay de pasar a cada uno (columnas).
## Cada fila suma más o menos 1 (da igual: se reparte). Para que llueva más o menos, mover números entre columnas de la misma fila.
const FRENTES := [
	# desp  nubl  nieb  densa llov  lluv  torm  relam acida nevad venti
	[0.30, 0.50, 0.15, 0.03, 0.00, 0.00, 0.00, 0.02, 0.00, 0.00, 0.00],  # despejado (para llover, antes se nubla)
	[0.15, 0.05, 0.08, 0.02, 0.25, 0.20, 0.12, 0.07, 0.06, 0.13, 0.00],  # nublado
	[0.30, 0.20, 0.10, 0.20, 0.15, 0.05, 0.00, 0.00, 0.00, 0.05, 0.00],  # niebla
	[0.10, 0.15, 0.45, 0.05, 0.20, 0.05, 0.00, 0.00, 0.00, 0.04, 0.00],  # niebla espesa
	[0.08, 0.17, 0.15, 0.05, 0.10, 0.30, 0.12, 0.00, 0.03, 0.05, 0.00],  # llovizna
	[0.05, 0.15, 0.05, 0.00, 0.20, 0.15, 0.35, 0.00, 0.05, 0.03, 0.00],  # lluvia
	[0.10, 0.20, 0.05, 0.00, 0.15, 0.30, 0.15, 0.05, 0.00, 0.00, 0.00],  # tormenta
	[0.15, 0.30, 0.00, 0.00, 0.05, 0.15, 0.35, 0.00, 0.00, 0.00, 0.00],  # relámpagos
	[0.20, 0.40, 0.10, 0.00, 0.15, 0.15, 0.00, 0.00, 0.00, 0.00, 0.00],  # lluvia ácida
	[0.15, 0.35, 0.05, 0.00, 0.05, 0.00, 0.00, 0.00, 0.00, 0.20, 0.20],  # nevada
	[0.10, 0.25, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00, 0.00, 0.60, 0.05],  # ventisca
]
const MINUTOS_TRANSICION := 240.0  # minutos del juego que tarda en pasar de un clima a otro
## ETAPAS: en qué parte del cambio (0 = empieza, 1 = termina) se mueve cada cosa:
## [empieza y termina si sube, empieza y termina si baja].
const ETAPAS := {
	"nubes": [0.0, 0.6, 0.35, 1.0],
	"luz": [0.35, 1.0, 0.05, 0.75],  # (la luz baja con las nubes y vuelve cuando se abren)
	"viento": [0.0, 0.85, 0.1, 1.0],
	"bruma": [0.05, 1.0, 0.0, 0.95],
	"bruma_suelo": [0.05, 1.0, 0.0, 0.95],
	"lluvia": [0.35, 1.0, 0.0, 0.65],
	"nieve": [0.35, 1.0, 0.0, 0.65],
	"acido": [0.3, 0.7, 0.0, 0.65],
	"rayos": [0.5, 1.0, 0.0, 0.5],
	"rayos_cerca": [0.6, 1.0, 0.0, 0.5],
}

var actual := "despejado"
var siguiente := "despejado"
var mezcla := 1.0  # 0 = todavía "actual", 1 = ya es "siguiente"
var minutos_cambio := MINUTOS_TRANSICION  # lo que dura el cambio que está pasando
var _desde := {}  # los valores que se veían al empezar el cambio (vacío = los de "actual"): así nunca salta
var minutos_para_cambiar := 300.0
var destello := 0.0  # > 0 justo después de un relámpago (lo pone tormenta_3d.gd; el mundo ilumina con él)
var fijo := false  # la vitrina puede dejar el clima quieto (no cambia solo)
var reloj: Node  # (para que la niebla salga más de noche; lo pone el mundo)


func _ready() -> void:
	# Al empezar, un clima tranquilo al azar
	actual = ["despejado", "despejado", "nublado", "niebla"][randi() % 4]
	siguiente = actual
	minutos_para_cambiar = _duracion(actual)


## Pasan "minutos" del juego (lo llama el reloj).
func avanzar(minutos: float) -> void:
	if mezcla < 1.0:
		mezcla = minf(1.0, mezcla + minutos / minutos_cambio)
		if mezcla >= 1.0:
			actual = siguiente
			_desde = {}
	if fijo:
		return
	minutos_para_cambiar -= minutos
	if minutos_para_cambiar <= 0.0:
		cambiar_a(_elegir_otro())


## El clima que sigue, según el frente (FRENTES). La niebla, el doble de probable de noche y de madrugada.
func _elegir_otro() -> String:
	if Decreto.invierno():
		return ["nublado", "nevada", "nevada", "ventisca"].pick_random()
	var fila: Array = FRENTES[maxi(ORDEN.find(siguiente), 0)]
	var pesos := []
	var total := 0.0
	var hora := 12.0
	if reloj:
		hora = reloj.hora()
	var madrugada := hora < 9.0 or hora > 21.0
	for i in ORDEN.size():
		var p: float = fila[i]
		if madrugada and ORDEN[i] in ["niebla", "niebla_densa"]:
			p *= 2.0
		if ORDEN[i] in ["nevada", "ventisca"] and not Fisica.on("frio"):
			p = 0.0
		pesos.append(p)
		total += p
	var tirada := randf() * total
	for i in ORDEN.size():
		tirada -= pesos[i]
		if tirada < 0.0:
			return ORDEN[i]
	return "despejado"


func _duracion(nombre_clima: String) -> float:
	var d: Array = CLIMAS[nombre_clima]["duracion"]
	return randf_range(d[0], d[1]) * 60.0


## Empieza a cambiar a otro clima (poco a poco, desde lo que se ve ahora aunque estuviera a medio cambio).
## `minutos`: cuánto tarda el cambio (el menú de pruebas usa uno más corto).
func cambiar_a(nombre_clima: String, minutos := MINUTOS_TRANSICION) -> void:
	if nombre_clima != siguiente:
		var foto := {}
		for k in ETAPAS:
			foto[k] = valor(k)
		actual = clave()
		siguiente = nombre_clima
		_desde = foto
		mezcla = 0.0
		minutos_cambio = maxf(minutos, 1.0)
	minutos_para_cambiar = _duracion(nombre_clima) + (1.0 - mezcla) * minutos_cambio
	cambiado.emit(nombre_clima)


## Pone un clima de golpe (al cargar una partida y en la vitrina).
func poner(nombre_clima: String, minutos_restantes: float) -> void:
	if not CLIMAS.has(nombre_clima):
		nombre_clima = "despejado"
	actual = nombre_clima
	siguiente = nombre_clima
	mezcla = 1.0
	_desde = {}
	minutos_para_cambiar = minutos_restantes


## Valor actual de algo ("bruma", "nubes", "luz", "lluvia", "viento", "rayos"...), mezclando los dos climas.
func valor(clave_valor: String) -> float:
	var hasta: float = CLIMAS[siguiente].get(clave_valor, 0.0)
	if mezcla >= 1.0:
		return hasta
	var desde: float = _desde.get(clave_valor, CLIMAS[actual].get(clave_valor, 0.0))
	var e: Array = ETAPAS.get(clave_valor, [0.0, 1.0, 0.0, 1.0])
	var i := 0 if hasta > desde else 2
	return lerpf(desde, hasta, smoothstep(e[i], e[i + 1], mezcla))


func nombre() -> String:
	return CLIMAS[clave()]["nombre"]


## La clave del clima que más se ve ahora ("tormenta", "niebla"...).
func clave() -> String:
	return siguiente if mezcla >= 0.5 else actual


func hay_tormenta() -> bool:
	return valor("rayos") > 0.3


func _process(delta: float) -> void:
	destello = maxf(0.0, destello - delta * 4.0)
