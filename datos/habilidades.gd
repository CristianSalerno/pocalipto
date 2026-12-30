extends RefCounted
## HABILIDADES (HA-01, interruptor "habilidades" en F2): todos los números. El plan está en PLAN_HABILIDADES.md
## Quien da la experiencia es scripts/modulos/habilidades.gd; Personajes.rasgo() multiplica por factor().

const TOPE := 10
const ENERGIA_POR_NIVEL := 5.0  # Endurance: 100 → 150

## "primero": experiencia del nivel 1; "mas": lo que se suma en cada nivel siguiente.
## "efectos": lo que cambia cada número EN EL NIVEL 10 (en los de en medio, en proporción).
const LISTA := {
	"aguante": {"nombre": "Endurance", "como": "run, swim, climb", "primero": 60.0, "mas": 35.0,
		"efectos": {"cansancio": -0.15},
		"sube": "The five-year plan for your legs is ahead of schedule."},
	"punteria": {"nombre": "Marksmanship", "como": "shoot · hits and heads count more", "primero": 20.0, "mas": 12.0,
		"efectos": {"dispersion": -0.4, "dano_bala": 0.3, "recarga": 0.25},
		"sube": "Fewer bullets per comrade. The factory thanks you."},
	"boxeo": {"nombre": "Boxing", "como": "hit things, with or without tools", "primero": 10.0, "mas": 6.0,
		"efectos": {"golpe": 0.5, "cansancio_golpe": -0.25},
		"sube": "Your fists now have voting rights."},
	"carga": {"nombre": "Hauling", "como": "walk with a heavy pack", "primero": 80.0, "mas": 40.0,
		"efectos": {"carga": 0.3},
		"sube": "Promoted to mule, first class."},
	"sigilo": {"nombre": "Sneaking", "como": "crouch-walk near the infected", "primero": 25.0, "mas": 15.0,
		"efectos": {"ruido": -0.35, "visible": -0.25},
		"sube": "Nobody saw you. The informer is very upset."},
	"cuero": {"nombre": "Thick skin", "como": "get hurt, survive", "primero": 25.0, "mas": 15.0,
		"efectos": {"dano": -0.2},
		"sube": "Pain has been declared a bourgeois sensation."},
}

## El peso del cuerpo (0 a 1): lo que cambia con el máximo.
const PANZA := {"correr": -0.18, "velocidad": -0.08, "cansancio": 0.15, "ruido": 0.15, "golpe": 0.15, "dano": -0.1}
const PANZA_POR_HAMBRE := 0.0012  # por punto de hambre que quita la comida
const PANZA_SIN_HAMBRE := 0.004  # además, por punto comido por encima de LLENO
const LLENO := 75.0
const PANZA_CORRIENDO := 0.0002  # baja por segundo de ejercicio
const PANZA_CON_HAMBRE := 0.012  # baja por hora de juego con menos de 25 de comida
const TALLES := [[0.15, "Lean"], [0.35, "Regulation size"], [0.6, "Well fed"], [0.85, "Heavy"], [2.0, "Party official"]]

static var niveles := {}  # habilidad → nivel
static var puntos := {}  # habilidad → experiencia hacia el siguiente
static var panza := 0.0
static var momento := {}  # número → multiplicador de lo que dura un rato (lo pone el módulo)
static var _factores := {}


static func limpiar() -> void:
	niveles.clear()
	puntos.clear()
	momento.clear()
	_factores.clear()
	panza = 0.0


static func nivel(cual: String) -> int:
	return int(niveles.get(cual, 0))


## Experiencia que pide el nivel siguiente.
static func pide(cual: String) -> float:
	return float(LISTA[cual]["primero"]) + float(LISTA[cual]["mas"]) * nivel(cual)


## Suma experiencia. Devuelve cuántos niveles subió.
static func sumar(cual: String, cuanto: float) -> int:
	if nivel(cual) >= TOPE or cuanto <= 0.0:
		return 0
	var subio := 0
	var tiene: float = puntos.get(cual, 0.0) + cuanto
	while nivel(cual) < TOPE and tiene >= pide(cual):
		tiene -= pide(cual)
		niveles[cual] = nivel(cual) + 1
		subio += 1
	puntos[cual] = tiene if nivel(cual) < TOPE else 0.0
	if subio > 0:
		recalcular()
	return subio


## Lo que ganaste para siempre (sin peso ni efectos de un rato).
static func ganado(clave: String) -> float:
	var x := 1.0
	for h in LISTA:
		x *= 1.0 + float(LISTA[h]["efectos"].get(clave, 0.0)) * nivel(h) / TOPE
	return x


static func recalcular() -> void:
	_factores.clear()
	var claves := {}
	for h in LISTA:
		claves.merge(LISTA[h]["efectos"])
	claves.merge(PANZA)
	claves.merge(momento)
	for c in claves:
		_factores[c] = ganado(c) * (1.0 + float(PANZA.get(c, 0.0)) * panza) * float(momento.get(c, 1.0))


## Multiplicador de "clave": 1.0 = como siempre. Se llama muchas veces por fotograma.
static func factor(clave: String) -> float:
	if _factores.is_empty() or not Fisica.on("habilidades"):
		return 1.0
	return _factores.get(clave, 1.0)


static func energia_maxima() -> float:
	return 100.0 + (ENERGIA_POR_NIVEL * nivel("aguante") if Fisica.on("habilidades") else 0.0)


## "Original → lograda", para la pantalla del personaje: lista de [qué, original, lograda, mejora].
static func cuentas(cual: String) -> Array:
	match cual:
		"aguante":
			return [["Energy", "100", "%d" % roundi(energia_maxima()), nivel(cual) > 0], _cuenta("Tiring", "cansancio")]
		"punteria":
			return [_cuenta("Spread", "dispersion"), _cuenta("Damage", "dano_bala"), _cuenta("Reload", "recarga")]
		"boxeo":
			return [_cuenta("Damage", "golpe"), _cuenta("Effort", "cansancio_golpe")]
		"carga":
			return [_cuenta("Max weight", "carga")]
		"sigilo":
			return [_cuenta("Noise", "ruido"), _cuenta("Seen", "visible")]
	return [_cuenta("Damage taken", "dano")]


static func _cuenta(que: String, clave: String) -> Array:
	return [que, "100%", "%d%%" % roundi(ganado(clave) * 100.0), not is_equal_approx(ganado(clave), 1.0)]


static func talle() -> String:
	for t in TALLES:
		if panza < t[0]:
			return t[1]
	return TALLES[-1][1]
