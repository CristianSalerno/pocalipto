## RECARGAS CON ESTILO (26/12/2026, interruptor "recargas_estilo"): tres por arma, sale una de cada tres recargas.
## Cada una es la recarga normal (datos/armas_animacion.gd) con un trozo cambiado: aquí se copia la normal, se le
## abre lugar ("pausa") y se le ponen claves nuevas ("pone"). Todo en SEGUNDOS; al final se pasa a 0..1.
## Las balas entran en el mismo paso que en la normal, y ninguna dura más de un 35 % de más.
##
## Una secuencia con estilo se llama "tactica:giro" (la normal, dos puntos, la variante) y además puede traer
##   "vuelos": [{"de", "a", "va", "vueltas", "cruza", "pivote"}]  el arma SUELTA de la mano: la mano se queda y el
##       arma sale, da vueltas y vuelve. "va" = hasta dónde llega (metros, vista desde la mano); "vueltas" = grados
##       sobre X y Z; "cruza" = grados que se atraviesa a mitad de camino (para que un arma larga no toque la
##       cámara); "pivote" = alrededor de qué gira ("" = el gatillo).
##   "dura": cuánto dura contra la normal (1.2 = un 20 % más).
class_name ArmasEstilo
extends RefCounted

const CERO := Vector3.ZERO
const MAS := 1.35          # nunca más largo que esto contra la recarga normal
const CADA := 3            # una de cada tres
## El orden importa: es el número que viaja por la red (codigo / nombre_de)
const VARIANTES := {
	"pistola": ["giro", "voltereta", "alvuelo"],
	"asalto": ["latigazo", "malabar", "tirabuzon"],
	"doscanos": ["latigazo", "alaire", "cierravolando"],
	"cerrojo": ["baston", "peinealaire", "guardia"],
}
const BASES := {"pistola": ["tactica", "vacia"], "asalto": ["tactica", "vacia"], "doscanos": ["dos", "una"], "cerrojo": ["peine"]}
## Las que se pueden hacer con el celular alumbrando en la otra mano
const UNA_MANO := {"pistola": ["giro", "voltereta"]}

## PARA PROBAR: "" = al azar; "no" = siempre la normal; el nombre de una variante = siempre esa.
static var forzar := ""

static var _hechas := {}   # clave -> {nombre: secuencia}
static var _bolsa := {}    # clave -> [cuál de las tres toca con estilo, por cuál va]
static var _ultima := {}   # clave -> la última variante que salió


## La secuencia que toca: la misma que llega, o una con estilo ("tactica:giro").
static func elegir(clave: String, base: String, una_mano: bool) -> String:
	if not VARIANTES.has(clave) or forzar == "no" or not Fisica.on("recargas_estilo"):
		return base
	var puede: Array = (UNA_MANO.get(clave, []) if una_mano else VARIANTES[clave]).duplicate()
	if forzar != "":
		return "%s:%s" % [base, forzar] if forzar in puede else base
	var b: Array = _bolsa.get(clave, [])
	if b.is_empty() or b[1] >= CADA:   # de cada tres recargas, una (cualquiera de las tres)
		b = [randi() % CADA, 0]
	b[1] += 1
	_bolsa[clave] = b
	if b[1] - 1 != b[0]:
		return base
	puede.erase(_ultima.get(clave, ""))
	if puede.is_empty():
		return base
	_ultima[clave] = puede.pick_random()
	return "%s:%s" % [base, _ultima[clave]]


static func dura(clave: String, cual: String) -> float:
	return float(secuencia(clave, cual).get("dura", 1.0))


## La secuencia con estilo, o {} si no existe. Se arman todas las del arma la primera vez.
static func secuencia(clave: String, cual: String) -> Dictionary:
	if not _hechas.has(clave):
		preparar(clave)
	return _hechas[clave].get(cual, {})


static func preparar(clave: String) -> void:
	var todas := {}
	_hechas[clave] = todas
	for base in BASES.get(clave, []):
		for v in VARIANTES[clave]:
			var nombre := "%s:%s" % [base, v]
			todas[nombre] = _armar(clave, base, v, false)
			if v in UNA_MANO.get(clave, []):
				todas["una_" + nombre] = _armar(clave, base, v, true)


## El número de una secuencia con estilo para mandarla por la red: 0 = la normal.
static func codigo(clave: String, cual: String) -> int:
	if ":" not in cual or not VARIANTES.has(clave):
		return 0
	var b: int = BASES[clave].find(cual.get_slice(":", 0))
	var v: int = VARIANTES[clave].find(cual.get_slice(":", 1))
	return 1 + b * 3 + v if b >= 0 and v >= 0 else 0


static func nombre_de(clave: String, numero: int) -> String:
	if not VARIANTES.has(clave) or numero < 1 or numero > BASES[clave].size() * 3:
		return ""
	return "%s:%s" % [BASES[clave][(numero - 1) / 3], VARIANTES[clave][(numero - 1) % 3]]


# ------------------------------------------------------------------ las doce

static func _armar(clave: String, base: String, v: String, una: bool) -> Dictionary:
	var d: Dictionary = Armas.ARMAS[clave]
	var seg: float
	match base:
		"dos": seg = float(d["recarga"]) + float(d["cada_bala"]) * 2.0
		"una": seg = float(d["recarga"]) + float(d["cada_bala"])
		"vacia", "peine": seg = d["recarga_vacia"]
		_: seg = d["recarga"]
	var s := _abrir(clave, base, seg, una)
	match clave + " " + v:
		"pistola giro": _pistola_giro(s, _es(s, "toque") + 0.07 if base == "tactica" else _es(s, "corredera") + 0.07, una)
		"pistola voltereta": _pistola_voltereta(s, _es(s, "toque") + 0.07 if base == "tactica" else _es(s, "corredera") + 0.07, una)
		"pistola alvuelo": _pistola_alvuelo(s)
		"asalto latigazo": _asalto_latigazo(s)
		"asalto malabar": _asalto_malabar(s)
		"asalto tirabuzon": _asalto_tirabuzon(s, _es(s, "toque") + 0.10 if base == "tactica" else _es(s, "corredera") + 0.12)
		"doscanos latigazo": _doscanos_latigazo(s)
		"doscanos alaire": _doscanos_alaire(s, base == "dos")
		"doscanos cierravolando": _doscanos_cierravolando(s)
		"cerrojo baston": _cerrojo_baston(s)
		"cerrojo peinealaire": _cerrojo_peinealaire(s)
		"cerrojo guardia": _cerrojo_guardia(s)
	return _cerrar(s, seg)


## Dos vueltas en el índice, la agarra de golpe, se la lleva a la boca y le sopla el caño.
static func _pistola_giro(s: Dictionary, o: float, una: bool) -> void:
	_pone(s, "arma", o + (0.2 if una else 0.0), INF, o, [
		[0.10, Vector3(-0.05, 0.055, 0.0), Vector3(10, 4, -4)], [0.26, Vector3(-0.05, 0.068, 0.0), Vector3(8, 2, -4)],
		[0.45, Vector3(-0.05, 0.05, 0.0), Vector3(9, 2, -4)], [0.50, Vector3(-0.05, 0.028, 0.012), Vector3(-5, 2, -7)],
		[0.65, Vector3(-0.10, -0.07, 0.15), Vector3(72, 4, 2)], [0.71, Vector3(-0.10, -0.075, 0.155), Vector3(76, 4, 2)],
		[0.79, Vector3(-0.10, -0.066, 0.145), Vector3(69, 4, 3)], [1.01, CERO, CERO]])
	_pone(s, "der", o, INF, o, [[0.0, "empunadura", "pistola"], [0.09, "gatillo", "dedo"], [0.41, "gatillo", "dedo"], [0.47, "empunadura", "pistola"]])
	_pone(s, "izq", o, INF, o, _izquierda_aparte(0.72, 0.98))
	_vuela(s, o + 0.05, o + 0.46, CERO, Vector3(-720, 0, 0), 0.0, "")
	_suena(s, o, [[0.06, "giro"], [0.47, "atrapa"], [0.69, "soplo"]])


## Al aire con una vuelta entera, y la atrapa por la empuñadura: la mano cede con el peso y rebota.
static func _pistola_voltereta(s: Dictionary, o: float, una: bool) -> void:
	_pone(s, "arma", o + (0.14 if una else 0.0), INF, o, [
		[0.10, Vector3(-0.05, 0.0, 0.0), Vector3(0, 3, -3)], [0.18, Vector3(-0.05, 0.06, -0.01), Vector3(16, 3, -2)],
		[0.31, Vector3(-0.05, 0.03, 0.0), Vector3(8, 3, -2)], [0.62, Vector3(-0.05, 0.046, 0.0), Vector3(6, 3, -2)],
		[0.70, Vector3(-0.05, -0.02, 0.012), Vector3(-9, 3, -4)], [0.81, Vector3(-0.04, 0.014, 0.005), Vector3(4, 2, -3)], [1.0, CERO, CERO]])
	_mano_que_lanza(s, o, 0.17, 0.65)
	_pone(s, "izq", o, INF, o, _izquierda_aparte(0.72, 0.96))
	_vuela(s, o + 0.17, o + 0.65, Vector3(0.0, 0.22, -0.04), Vector3(360, 0, 0), 0.0, "")
	_suena(s, o, [[0.15, "lanza"], [0.65, "atrapa"]])


## El cargador nuevo sale lanzado desde abajo, da una vuelta y se mete solo; la palma lo termina de clavar.
static func _pistola_alvuelo(s: Dictionary) -> void:
	_pausa(s, _es(s, "meter") - 0.30, 0.22)
	var o := _es(s, "meter")
	_pone(s, "piezas/cargador", o - 0.58, o + 0.01, o, [
		[-0.57, Vector3(-0.12, -0.42, 0.12), Vector3(20, 0, 10)], [-0.55, Vector3(-0.12, -0.42, 0.12), Vector3(-360, 0, 0)],
		[-0.36, Vector3(-0.045, -0.24, 0.08), Vector3(-372, 0, 0)], [-0.28, Vector3(-0.04, -0.268, 0.085), Vector3(-382, 0, 0)],
		[-0.21, Vector3(-0.024, -0.20, 0.06), Vector3(-350, 0, 0)], [-0.10, Vector3(-0.006, -0.12, 0.03), Vector3(-170, 0, 0)],
		[-0.035, Vector3(0, -0.06, 0.015), Vector3(-10, 0, 0)], [0.0, CERO, CERO]])
	_pone(s, "izq", o - 0.5, o + 0.15, o, [[-0.21, "cargador", "cargador"], [-0.14, "cargador_fijo", "abierta", Vector3(-0.024, -0.20, 0.055)],
		[-0.04, "cargador_fijo", "abierta", Vector3(-0.01, -0.17, 0.035)], [0.065, "cargador_fijo", "abierta", Vector3(0, -0.012, 0)],
		[0.13, "cargador_fijo", "abierta", Vector3(-0.015, -0.055, 0.01)]])
	_pone(s, "arma", o - 0.32, o + 0.005, o, [[-0.28, Vector3(-0.045, 0.06, 0.03), Vector3(23, 11, -24)],
		[-0.08, Vector3(-0.045, 0.074, 0.03), Vector3(27, 11, -22)], [0.0, Vector3(-0.045, 0.036, 0.03), Vector3(17, 11, -22)]])
	_suena(s, o, [[-0.21, "lanza"], [0.06, "palmada"]])


## El cargador vacío sale volando de un latigazo de muñeca, sin tocarlo.
static func _asalto_latigazo(s: Dictionary) -> void:
	_pausa(s, 0.01, 0.10)
	var o := _es(s, "sacar")
	_quita(s, "agarra")
	_pone(s, "arma", 0.02, o + 0.17, o, [[-0.28, Vector3(-0.03, 0.03, 0.0), Vector3(9, 4, 12)], [-0.09, Vector3(-0.015, 0.045, 0.0), Vector3(14, -6, 42)],
		[0.02, Vector3(-0.065, 0.066, -0.015), Vector3(16, 17, -52)], [0.13, Vector3(-0.055, 0.042, 0.012), Vector3(12, 11, -26)]])
	_pone(s, "piezas/cargador", 0.02, o + 0.4, o, [[-0.02, CERO, CERO], [0.015, Vector3(-0.005, -0.02, -0.02), Vector3(18, 0, 4)],
		[0.10, Vector3(-0.15, -0.05, -0.10), Vector3(60, 0, 90)], [0.22, Vector3(-0.48, -0.14, -0.25), Vector3(150, 0, 260)],
		[0.34, Vector3(-0.95, -0.50, -0.35), Vector3(250, 0, 420)], [0.345, Vector3(-0.16, -0.42, 0.06), Vector3(20, 0, 24)]])
	_pone(s, "izq", 0.02, o + 0.47, o, [[0.05, "apoyo", "guarda"], [0.12, "quieta", "abierta", Vector3(-0.03, -0.05, 0.0)],
		[0.38, "cargador_fijo", "cargador", Vector3(-0.16, -0.42, 0.06)], [0.44, "cargador", "cargador"]])
	_suena(s, o, [[-0.05, "giro"]])
	_suena(s, _es(s, "toque"), [[0.0, "palmada"]])


## Tira el cargador nuevo al aire, da dos vueltas delante de la cara, lo atrapa y lo engancha.
static func _asalto_malabar(s: Dictionary) -> void:
	_pausa(s, _es(s, "meter") - 0.42, 0.55)
	var o := _es(s, "meter")
	_pone(s, "piezas/cargador", o - 0.99, o - 0.12, o, [
		[-0.985, Vector3(-0.16, -0.42, 0.06), Vector3(20, 0, 24)], [-0.97, Vector3(-0.16, -0.42, 0.06), Vector3(-700, 0, 0)],
		[-0.80, Vector3(-0.14, -0.15, -0.02), Vector3(-710, 0, 8)], [-0.74, Vector3(-0.14, -0.18, -0.02), Vector3(-726, 0, 8)],
		[-0.68, Vector3(-0.14, -0.10, -0.03), Vector3(-690, 0, 8)], [-0.60, Vector3(-0.13, 0.015, -0.04), Vector3(-560, 0, 6)],
		[-0.52, Vector3(-0.12, 0.072, -0.05), Vector3(-410, 0, 5)], [-0.47, Vector3(-0.115, 0.08, -0.052), Vector3(-320, 0, 4)],
		[-0.42, Vector3(-0.11, 0.068, -0.055), Vector3(-230, 0, 4)], [-0.34, Vector3(-0.105, 0.0, -0.055), Vector3(-90, 0, 3)],
		[-0.27, Vector3(-0.10, -0.10, -0.05), Vector3(24, 0, 3)], [-0.22, Vector3(-0.10, -0.135, -0.05), Vector3(32, 0, 3)],
		[-0.16, Vector3(-0.06, -0.09, -0.055), Vector3(36, 0, 3)]])
	_pone(s, "izq", o - 0.9, o - 0.01, o, [[-0.68, "cargador", "cargador"], [-0.61, "cargador_fijo", "abierta", Vector3(-0.14, -0.13, -0.03)],
		[-0.36, "cargador_fijo", "abierta", Vector3(-0.10, -0.12, -0.05)], [-0.265, "cargador", "cargador"]])
	_pone(s, "arma", o - 0.97, o - 0.2, o, [[-0.82, Vector3(-0.005, 0.02, 0.0), Vector3(12, 10, -14)], [-0.32, Vector3(-0.005, 0.02, 0.0), Vector3(12, 10, -14)],
		[-0.24, Vector3(-0.01, 0.006, 0.0), Vector3(10, 10, -16)]])
	_suena(s, o, [[-0.69, "lanza"], [-0.27, "atrapa"]])


## Cargado, lo lanza rodando sobre sí mismo y lo atrapa con las dos manos.
static func _asalto_tirabuzon(s: Dictionary, o: float) -> void:
	_pone(s, "arma", o, INF, o, [[0.11, Vector3(-0.03, -0.015, 0.03), Vector3(0, 3, -10)], [0.20, Vector3(-0.03, 0.06, -0.02), Vector3(7, 2, 5)],
		[0.34, Vector3(-0.03, 0.035, -0.01), Vector3(4, 2, 0)], [0.68, Vector3(-0.03, 0.046, 0.0), Vector3(3, 2, 0)],
		[0.76, Vector3(-0.03, -0.03, 0.02), Vector3(-5, 3, -5)], [0.88, Vector3(-0.015, 0.012, 0.01), Vector3(2, 1, -1)], [1.08, CERO, CERO]])
	_mano_que_lanza(s, o, 0.19, 0.71)
	_izquierda_suelta(s, o, 0.12, 0.19, 0.71)
	_vuela(s, o + 0.19, o + 0.71, Vector3(-0.04, 0.12, -0.14), Vector3(0, 0, -720), 28.0, Vector3(0, 0.05, -0.15))
	_suena(s, o, [[0.17, "lanza"], [0.24, "giro"], [0.71, "atrapa"]])


## Metidos los cartuchos, la otra mano se aparta y la cierra de un latigazo con una sola.
static func _doscanos_latigazo(s: Dictionary) -> void:
	var o := _es(s, "bala", true) + 0.06
	_quita(s, "corredera")
	_quita(s, "cierra")
	_pone(s, "arma", o, INF, o, [[0.13, Vector3(-0.05, 0.0, 0.03), Vector3(16, 6, -14)], [0.27, Vector3(-0.045, -0.05, 0.03), Vector3(-5, 5, -22)],
		[0.37, Vector3(-0.03, 0.08, -0.01), Vector3(35, 4, 5)], [0.46, Vector3(-0.035, 0.045, 0.0), Vector3(20, 4, 0)],
		[0.60, Vector3(-0.03, 0.03, 0.0), Vector3(9, 3, -2)], [0.90, CERO, CERO]])
	_pone(s, "piezas/canos", o, INF, o, [[0.20, CERO, Vector3(-37, 0, 0)], [0.31, CERO, Vector3(-44, 0, 0)], [0.385, CERO, CERO]])
	_pone(s, "izq", o, INF, o, [[0.02, "cartucho_2", "abierta", Vector3(-0.03, 0.02, 0.03)], [0.16, "quieta", "abierta", Vector3(-0.13, -0.10, 0.10)],
		[0.56, "quieta", "abierta", Vector3(-0.13, -0.12, 0.10)], [0.82, "apoyo", "guarda"]])
	_suena(s, o, [[0.29, "giro"], [0.385, "corredera"], [0.39, "cierra"]])


## Los cartuchos van por el aire, uno detrás del otro, y caen cada uno en su caño.
static func _doscanos_alaire(s: Dictionary, dos: bool) -> void:
	_pausa(s, 0.45, 0.35 if dos else 0.28)
	var b1 := _es(s, "bala")
	var b2 := _es(s, "bala", true)
	var tira := 0.46                    # segundos en el aire
	var bajo := Vector3(-0.12, -0.34, 0.16)
	var mano := Vector3(-0.09, -0.13, 0.14)
	var carga := Vector3(-0.095, -0.175, 0.145)
	var aparece := 0.42
	for i in ([1, 2] if dos else [2]):
		var b := b1 if i == 1 else b2
		var claves := [[aparece, _en_canos(bajo), Vector3(-360, 0, 0)]]
		if i == 2 and dos:   # el segundo espera en la mano mientras ella lanza el primero
			claves += [[b1 - tira - 0.07, _en_canos(carga + Vector3(0.02, 0, 0)), Vector3(-360, 0, 0)], [b1 - tira, _en_canos(mano + Vector3(0.02, 0, 0)), Vector3(-360, 0, 0)]]
		claves += [[b - tira - 0.07, _en_canos(carga), Vector3(-360, 0, 0)]]
		claves += _arco(b - tira, b - 0.05, mano, 0.26)
		claves += [[b, CERO, CERO]]
		_pone(s, "piezas/cartucho_%d" % i, 0.0, INF, 0.0, claves)
	_pone(s, "izq", 0.40, b2 + 0.1, 0.0, [[0.44, "cartucho_2", "pinza"], [b2 - tira, "cartucho_2", "pinza"],
		[b2 - tira + 0.07, "cartucho_2_fijo", "abierta", mano + Vector3(0, 0.03, 0)], [b2 - 0.08, "cartucho_2_fijo", "abierta", mano + Vector3(-0.02, -0.03, 0)]])
	for b in ([b1, b2] if dos else [b2]):
		_suena(s, b, [[-tira, "lanza"]])


## Abierta y cargada, la tira cruzada: da la vuelta en el aire, se cierra sola y la atrapa cerrada.
static func _doscanos_cierravolando(s: Dictionary) -> void:
	var o := _es(s, "bala", true) + 0.06
	_quita(s, "corredera")
	_quita(s, "cierra")
	_pone(s, "arma", o, INF, o, [[0.12, Vector3(-0.05, -0.03, 0.03), Vector3(8, 4, -10)], [0.21, Vector3(-0.05, 0.06, -0.04), Vector3(18, 2, 0)],
		[0.36, Vector3(-0.05, 0.03, -0.04), Vector3(8, 2, 0)], [0.73, Vector3(-0.05, 0.045, -0.04), Vector3(6, 2, 0)],
		[0.81, Vector3(-0.05, -0.035, 0.0), Vector3(-6, 2, -5)], [0.90, Vector3(-0.02, 0.012, 0.0), Vector3(3, 1, -1)], [1.03, CERO, CERO]])
	_pone(s, "piezas/canos", o, INF, o, [[0.24, CERO, Vector3(-37, 0, 0)], [0.66, CERO, CERO]])
	_mano_que_lanza(s, o, 0.20, 0.76)
	_pone(s, "izq", o, INF, o, [[0.02, "cartucho_2", "abierta", Vector3(-0.03, 0.02, 0.03)], [0.15, "quieta", "abierta", Vector3(-0.03, -0.06, 0.02)],
		[0.69, "quieta", "abierta", Vector3(-0.01, -0.035, 0.0)], [0.765, "quieta", "guarda"], [0.80, "apoyo", "guarda"]])
	_vuela(s, o + 0.20, o + 0.76, Vector3(-0.06, 0.13, -0.32), Vector3(0, 0, 360), 80.0, Vector3(0, 0.05, -0.2))
	_suena(s, o, [[0.19, "lanza"], [0.27, "giro"], [0.655, "corredera"], [0.66, "cierra"], [0.76, "atrapa"]])


## El bastón de desfile: dos vueltas delante del pecho.
static func _cerrojo_baston(s: Dictionary) -> void:
	var o := _es(s, "cierra") + 0.05
	_pone(s, "arma", o, INF, o, [[0.17, Vector3(-0.04, -0.03, 0.02), Vector3(0, 4, -6)], [0.28, Vector3(-0.05, 0.05, -0.05), Vector3(9, 2, 0)],
		[0.45, Vector3(-0.05, 0.025, -0.05), Vector3(5, 2, 0)], [0.91, Vector3(-0.05, 0.04, -0.05), Vector3(5, 2, 0)],
		[0.99, Vector3(-0.05, -0.04, 0.0), Vector3(-6, 2, -5)], [1.09, Vector3(-0.02, 0.012, 0.0), Vector3(3, 1, -1)], [1.24, CERO, CERO]])
	_mano_que_lanza(s, o, 0.27, 0.93, 0.13)
	_izquierda_suelta(s, o, 0.20, 0.27, 0.93)
	_vuela(s, o + 0.27, o + 0.93, Vector3(-0.08, 0.10, -0.42), Vector3(0, 0, -720), -84.0, Vector3(0, 0.04, -0.22))
	_suena(s, o, [[0.25, "lanza"], [0.32, "giro"], [0.60, "giro"], [0.93, "atrapa"]])


## El peine al aire: una vuelta, lo caza con dos dedos y lo planta en la guía.
static func _cerrojo_peinealaire(s: Dictionary) -> void:
	_pausa(s, _es(s, "peine") - 0.30, 0.42)
	var o := _es(s, "peine")
	var v := Vector3(0, 0, -360)
	_pone(s, "piezas/peine", 0.0, o + 0.001, o, [[-0.83, Vector3(0.18, -0.36, 0.2), v + Vector3(0, 0, -20)], [-0.66, Vector3(0.12, -0.06, 0.09), v],
		[-0.60, Vector3(0.12, -0.09, 0.09), v + Vector3(0, 0, -10)], [-0.53, Vector3(0.11, -0.01, 0.07), v + Vector3(0, 0, 14)],
		[-0.45, Vector3(0.095, 0.095, 0.055), Vector3(0, 0, -265)], [-0.36, Vector3(0.08, 0.142, 0.045), Vector3(0, 0, -160)],
		[-0.27, Vector3(0.065, 0.115, 0.04), Vector3(0, 0, -60)], [-0.20, Vector3(0.055, 0.07, 0.035), CERO],
		[-0.15, Vector3(0.05, 0.045, 0.03), CERO], [-0.09, Vector3(0.012, 0.06, 0.012), Vector3(-6, 0, -3)], [0.0, CERO, CERO]])
	_pone(s, "der", o - 0.9, o - 0.01, o, [[-0.80, "peine", "pinza"], [-0.53, "peine", "pinza"], [-0.46, "peine_fijo", "abierta", Vector3(0.11, -0.01, 0.07)],
		[-0.28, "peine_fijo", "abierta", Vector3(0.06, 0.03, 0.04)], [-0.20, "peine", "pinza"]])
	_suena(s, o, [[-0.54, "lanza"], [-0.20, "atrapa"]])


## Cambio de guardia: parado, lo tira para arriba girando sobre el caño, y lo clava en la mano.
static func _cerrojo_guardia(s: Dictionary) -> void:
	var o := _es(s, "cierra") + 0.05
	_pone(s, "arma", o, INF, o, [[0.18, Vector3(-0.07, -0.05, -0.18), Vector3(68, 0, 0)], [0.27, Vector3(-0.07, -0.10, -0.18), Vector3(76, 0, 0)],
		[0.35, Vector3(-0.07, -0.01, -0.19), Vector3(80, 0, 0)], [0.50, Vector3(-0.07, -0.05, -0.19), Vector3(79, 0, 0)],
		[0.81, Vector3(-0.07, -0.03, -0.19), Vector3(79, 0, 0)], [0.89, Vector3(-0.07, -0.11, -0.18), Vector3(75, 0, 0)],
		[0.98, Vector3(-0.065, -0.065, -0.16), Vector3(72, 0, 0)], [1.24, CERO, CERO]])
	_mano_que_lanza(s, o, 0.34, 0.84, 0.13)
	_izquierda_suelta(s, o, 0.27, 0.34, 0.84)
	_vuela(s, o + 0.34, o + 0.84, Vector3(0, 0, -0.26), Vector3(0, 0, 720), 0.0, Vector3(0, 0.03, -0.2))
	_suena(s, o, [[0.32, "lanza"], [0.42, "giro"], [0.84, "atrapa"], [0.845, "palmada"]])


# ------------------------------------------------------------------ gestos que se repiten

## La derecha abre los dedos al soltar, baja un poco, y se cierra justo cuando el arma vuelve.
static func _mano_que_lanza(s: Dictionary, o: float, suelta: float, atrapa: float, llega := 0.0) -> void:
	_pone(s, "der", o + llega, INF, o, [[maxf(llega, suelta - 0.05), "empunadura", "pistola"], [suelta + 0.05, "empunadura", "abierta", Vector3(0.01, -0.03, 0.01)],
		[atrapa - 0.09, "empunadura", "abierta", Vector3(0.008, -0.025, 0.008)], [atrapa, "empunadura", "pistola"]])


static func _izquierda_suelta(s: Dictionary, o: float, llega: float, suelta: float, atrapa: float) -> void:
	_pone(s, "izq", o, INF, o, [[llega, "apoyo", "guarda"], [suelta - 0.02, "apoyo", "guarda"], [suelta + 0.05, "quieta", "abierta", Vector3(-0.01, -0.04, 0.0)],
		[atrapa - 0.08, "quieta", "abierta", Vector3(-0.005, -0.03, 0.0)], [atrapa, "quieta", "guarda"], [atrapa + 0.02, "apoyo", "guarda"]])


static func _izquierda_aparte(hasta: float, llega: float) -> Array:
	return [[0.14, "quieta", "relajada", Vector3(-0.10, -0.15, 0.05)], [hasta, "quieta", "relajada", Vector3(-0.10, -0.17, 0.05)], [llega, "apoyo", "apoyo"]]


## Un cartucho por el aire desde la mano hasta la boca de su caño (claves para su pista, con una vuelta).
static func _arco(de: float, a: float, desde: Vector3, alto: float) -> Array:
	var r := []
	var hasta := _en_canos(Vector3.ZERO) + Vector3(0, 0.002, 0.085)   # detrás del caño abierto
	for i in 8:
		var u := i / 7.0
		r.append([lerpf(de, a, u), _en_canos(desde).lerp(hasta, u) + _en_canos(Vector3.UP * alto * 4.0 * u * (1.0 - u)), Vector3(-360.0 * (1.0 - u), 0, 0)])
	return r


## Un desplazamiento visto desde el arma, dicho en los ejes de los caños abiertos (36° hacia abajo).
static func _en_canos(v: Vector3) -> Vector3:
	return Basis(Vector3.RIGHT, deg_to_rad(36.0)) * v


# ------------------------------------------------------------------ las tijeras

## Copia la recarga normal con los tiempos en segundos.
static func _abrir(clave: String, base: String, seg: float, una: bool) -> Dictionary:
	var de: Dictionary = ArmasAnimacion.ARMAS[clave]["secuencias"][base]
	var s: Dictionary = de.duplicate(true)
	if una:
		s.erase("ve")
		s.merge((ArmasAnimacion.ARMAS[clave]["secuencias"]["una_" + base] as Dictionary).duplicate(true), true)
	if not s.has("der"):
		s["der"] = [[0.0, "empunadura", "pistola"]]
	if not s.has("izq"):
		s["izq"] = [[0.0, "apoyo", "guarda"]]
	s["vuelos"] = []
	for p in _pistas(s):
		for c in p:
			c[0] = float(c[0]) * seg
	return s


static func _pistas(s: Dictionary) -> Array:
	var r := [s["eventos"], s["arma"], s["izq"], s["der"]]
	r.append_array((s["piezas"] as Dictionary).values())
	r.append_array((s.get("ve", {}) as Dictionary).values())
	return r


## Cuándo pasa un evento (segundos).
static func _es(s: Dictionary, evento: String, ultimo := false) -> float:
	var t := -1.0
	for e in s["eventos"]:
		if e[1] == evento and (t < 0.0 or ultimo):
			t = e[0]
	return t


## Abre lugar: todo lo que viene después de `en` pasa `cuanto` más tarde.
static func _pausa(s: Dictionary, en: float, cuanto: float) -> void:
	for p in _pistas(s):
		for c in p:
			if c[0] > en:
				c[0] += cuanto


## Cambia un trozo de una pista: quita las claves entre desde y hasta y pone otras (sus tiempos, contados desde `o`).
static func _pone(s: Dictionary, donde: String, desde: float, hasta: float, o: float, claves: Array) -> void:
	var padre: Dictionary = s
	var nombre := donde
	if "/" in donde:
		padre = s[donde.get_slice("/", 0)]
		nombre = donde.get_slice("/", 1)
	var queda := []
	for c in padre.get(nombre, []):
		if c[0] < desde or c[0] > hasta:
			queda.append(c)
	for c in claves:
		var n: Array = c.duplicate()
		n[0] = float(n[0]) + o
		if n[0] >= desde - 0.0001 or desde == 0.0:
			queda.append(n)
	queda.sort_custom(func(a, b): return a[0] < b[0])
	padre[nombre] = queda


static func _suena(s: Dictionary, o: float, cuales: Array) -> void:
	for c in cuales:
		s["eventos"].append([o + float(c[0]), c[1]])
	(s["eventos"] as Array).sort_custom(func(a, b): return a[0] < b[0])


static func _quita(s: Dictionary, evento: String) -> void:
	s["eventos"] = (s["eventos"] as Array).filter(func(e): return e[1] != evento)


static func _vuela(s: Dictionary, de: float, a: float, va: Vector3, vueltas: Vector3, cruza: float, pivote: Variant) -> void:
	s["vuelos"].append({"de": de, "a": a, "va": va, "vueltas": vueltas, "cruza": cruza, "pivote": pivote})


## De segundos a 0..1.
static func _cerrar(s: Dictionary, seg: float) -> Dictionary:
	var fin := seg * 0.5
	for c in s["arma"]:
		fin = maxf(fin, c[0])
	for p in _pistas(s):
		for c in p:
			c[0] = float(c[0]) / fin
	for v in s["vuelos"]:
		v["de"] /= fin
		v["a"] /= fin
	s["dura"] = fin / seg
	if fin / seg > MAS + 0.001:
		push_warning("Recarga con estilo demasiado larga: %.2f" % (fin / seg))
	return s
