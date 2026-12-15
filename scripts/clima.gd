extends Node
## CLIMA: el tiempo que hace va cambiando solo cada pocas horas del juego,
## pasando poco a poco de uno a otro (unos 40 minutos del juego).
##   despejado · nublado · niebla · lluvia · tormenta (lluvia con relámpagos) · lluvia ácida
## LLUVIA ÁCIDA: verde y espesa. Si te pilla sin techo encima, te quema la piel (baja la salud)
## y te da radiación (ver el medidor Geiger del HUD). Bajo techo, en el coche o en el búnker, nada.
## Cada clima cambia la bruma, las nubes, la luz del sol y si llueve.
## Con lluvia, los infectados te oyen menos (el ruido de la lluvia te tapa).
## Para cambiar cuánto sale cada uno, toca "probabilidad" en CLIMAS.

signal cambiado(nombre: String)  # empieza a cambiar a otro clima

const CLIMAS := {
	"despejado": {"nombre": "Despejado", "probabilidad": 4, "bruma": 0.0, "bruma_suelo": 0.0, "nubes": 0.35, "luz": 1.0, "lluvia": 0.0, "acido": 0.0},
	"nublado": {"nombre": "Nublado", "probabilidad": 3, "bruma": 0.006, "bruma_suelo": 0.0, "nubes": 0.85, "luz": 0.55, "lluvia": 0.0, "acido": 0.0},
	"niebla": {"nombre": "Niebla", "probabilidad": 2, "bruma": 0.03, "bruma_suelo": 0.35, "nubes": 0.6, "luz": 0.6, "lluvia": 0.0, "acido": 0.0},
	"lluvia": {"nombre": "Lluvia", "probabilidad": 2, "bruma": 0.007, "bruma_suelo": 0.05, "nubes": 1.0, "luz": 0.42, "lluvia": 1.0, "acido": 0.0},
	"tormenta": {"nombre": "Tormenta", "probabilidad": 1, "bruma": 0.01, "bruma_suelo": 0.05, "nubes": 1.0, "luz": 0.3, "lluvia": 1.0, "acido": 0.0},
	"acida": {"nombre": "Lluvia ácida", "probabilidad": 1, "bruma": 0.014, "bruma_suelo": 0.12, "nubes": 1.0, "luz": 0.34, "lluvia": 1.0, "acido": 1.0},
}
const DURACION_ACIDA := [60.0, 150.0]  # la lluvia ácida dura menos (entre 1 y 2,5 horas del juego)
const MINUTOS_TRANSICION := 40.0  # minutos del juego que tarda en pasar de un clima a otro
const DURACION_MINIMA := 180.0  # cada clima dura entre 3 y 8 horas del juego
const DURACION_MAXIMA := 480.0

var actual := "despejado"
var siguiente := "despejado"
var mezcla := 1.0  # 0 = todavía "actual", 1 = ya es "siguiente"
var minutos_para_cambiar := 300.0
var destello := 0.0  # > 0 justo después de un relámpago (lo usa el mundo para iluminar)
var espera_relampago := 8.0


func _ready() -> void:
	# Al empezar, un clima tranquilo al azar
	actual = ["despejado", "despejado", "nublado", "niebla"][randi() % 4]
	siguiente = actual
	minutos_para_cambiar = randf_range(DURACION_MINIMA, DURACION_MAXIMA)


## Pasan "minutos" del juego (lo llama el reloj).
func avanzar(minutos: float) -> void:
	if mezcla < 1.0:
		mezcla = minf(1.0, mezcla + minutos / MINUTOS_TRANSICION)
		if mezcla >= 1.0:
			actual = siguiente
	minutos_para_cambiar -= minutos
	if minutos_para_cambiar <= 0.0:
		cambiar_a(_elegir_otro())


func _elegir_otro() -> String:
	var total := 0
	for c in CLIMAS:
		if c != actual:
			total += CLIMAS[c]["probabilidad"]
	var tirada := randi() % total
	for c in CLIMAS:
		if c == actual:
			continue
		tirada -= CLIMAS[c]["probabilidad"]
		if tirada < 0:
			return c
	return "despejado"


## Empieza a cambiar a otro clima (poco a poco).
func cambiar_a(nombre: String) -> void:
	if mezcla < 1.0:
		actual = siguiente
	siguiente = nombre
	mezcla = 0.0
	minutos_para_cambiar = randf_range(DURACION_MINIMA, DURACION_MAXIMA)
	if nombre == "acida":
		minutos_para_cambiar = randf_range(DURACION_ACIDA[0], DURACION_ACIDA[1])
	cambiado.emit(nombre)


## Pone un clima de golpe (al cargar una partida).
func poner(nombre: String, minutos_restantes: float) -> void:
	actual = nombre
	siguiente = nombre
	mezcla = 1.0
	minutos_para_cambiar = minutos_restantes


## Valor actual de algo ("bruma", "nubes", "luz", "lluvia"...), mezclando los dos climas.
func valor(clave: String) -> float:
	return lerpf(CLIMAS[actual][clave], CLIMAS[siguiente][clave], mezcla)


func nombre() -> String:
	return CLIMAS[siguiente if mezcla >= 0.5 else actual]["nombre"]


func hay_tormenta() -> bool:
	return siguiente == "tormenta" and mezcla > 0.6 or actual == "tormenta" and mezcla < 0.4


func _process(delta: float) -> void:
	destello = maxf(0.0, destello - delta * 4.0)
	if hay_tormenta():
		espera_relampago -= delta
		if espera_relampago <= 0.0:
			espera_relampago = randf_range(5.0, 16.0)
			destello = 1.0
			# A veces un segundo relámpago justo después
			if randf() < 0.4:
				get_tree().create_timer(0.18).timeout.connect(func(): destello = 0.8)
