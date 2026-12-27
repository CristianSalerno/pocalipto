## Los SONIDOS de las armas de fuego: qué archivo suena por arma, evento, entorno y distancia.
## Los hace tools/mundo_vivo/sonido/armas_vivas.py (assets/audio/mundo/armas/) y los toca
## scripts/audio/armas_vivas.gd. Aquí solo hay datos y funciones para pedirlos; no suena nada.
##
##   ArmasSonido.pedir("asalto", "tiro", "calle", 80.0)
##     → [{"nombre": "asalto_tiro", "db": -4.2, "retraso": 0.23}, {"nombre": "asalto_cola_calle", ...}, ...]
##   ArmasSonido.pedir("cerrojo", "sacar")  → [{"nombre": "cerrojo_sacar", "db": 0.0, "retraso": 0.0}]
## Lista vacía = esta arma no tiene sonido nuevo para eso (el que llama toca el de antes).
class_name ArmasSonido
extends RefCounted

const VELOCIDAD_SONIDO := 343.0  # metros por segundo
const FUERA_DE_OIDO := 900.0     # más lejos no se oye nada
# De cerca se oye el tiro entero; de lejos, la versión lejana. Entre estos metros se cruzan.
const CRUCE := [40.0, 120.0]

# tiro_db / cola_db: volumen de cada capa. baja: cuántos dB se agacha el ambiente tras el tiro.
# supersonica: la bala pasa con latigazo (si no, con silbido). vaina: calibre de su vaina.
# eventos: evento → [sonido, dB]. Los que no tienen sonido propio usan el más parecido del arma.
const ARMAS := {
	"pistola": {
		"tiro_db": 0.0, "cola_db": -4.0, "baja": 6.0, "supersonica": false, "vaina": "9x18",
		"eventos": {
			"sacar": ["sacar", 0.0], "meter": ["meter", 0.0], "toque": ["toque", 0.0],
			"corredera": ["corredera", 0.0], "destraba": ["corredera", 0.0], "atasco": ["atasco", 0.0],
		},
	},
	"asalto": {
		"tiro_db": -0.5, "cola_db": -5.0, "baja": 8.0, "supersonica": true, "vaina": "545",
		"eventos": {
			"sacar": ["sacar", 0.0], "meter": ["meter", 0.0], "toque": ["toque", 0.0],
			"corredera": ["corredera", 0.0], "cerrojo": ["corredera", 0.0], "destraba": ["corredera", 0.0],
			"selector": ["selector", 0.0], "atasco": ["atasco", 0.0],
		},
	},
	"doscanos": {
		"tiro_db": 0.5, "cola_db": -2.0, "baja": 11.0, "supersonica": false, "vaina": "12",
		"eventos": {
			"abre": ["abre", 0.0], "sacar": ["sacar", 0.0], "bala": ["bala", 0.0], "meter": ["bala", 0.0],
			"cierra": ["cierra", 0.0], "corredera": ["cierra", 0.0], "destraba": ["cierra", 0.0],
		},
	},
	"cerrojo": {
		"tiro_db": 0.5, "cola_db": -2.0, "baja": 11.0, "supersonica": true, "vaina": "762r",
		"eventos": {
			"abre": ["abre", 0.0], "sacar": ["sacar", 0.0], "corredera": ["corredera", 0.0],
			"cerrojo": ["corredera", 0.0], "cierra": ["cierra", 0.0], "bala": ["bala", 0.0],
			"peine": ["peine", 0.0], "empuja": ["empuja", 0.0], "meter": ["meter", 0.0],
			"destraba": ["destraba", 0.0], "atasco": ["destraba", 0.0],
		},
	},
}
# Estos los tienen todas
const EVENTOS_COMUNES := {
	"vacio": ["vacio", 0.0], "equipar": ["equipar", 0.0], "guardar": ["guardar", 0.0],
	"agarra": ["agarra", 0.0], "apuntar": ["apuntar", 0.0],
}
# Las recargas con estilo (datos/armas_estilo.gd): suenan igual con todas
const EVENTOS_ESTILO := {
	"lanza": ["estilo_lanza", -5.0], "giro": ["estilo_giro", -5.0], "atrapa": ["estilo_atrapa", -1.0],
	"soplo": ["estilo_soplo", -4.0], "palmada": ["estilo_palmada", -1.0],
}

# Lugar del juego (SonidoVivo.lugar) → cola del tiro. Lo que no está aquí es campo abierto.
const ENTORNOS := {"interior": "interior", "barrio": "calle", "calle": "calle"}
const COLAS := ["campo", "calle", "interior"]

# Suelo que se pisa (SonidoVivo.suelo) → superficie donde cae la vaina
const SUELO_VAINA := {"piedra": "hormigon", "madera": "madera", "metal": "metal"}  # el resto, tierra
# Lo que devuelve EfectosFisica.material_de, o el suelo → contra qué pega la bala
const IMPACTOS := {
	"arbol": "madera", "auto": "metal", "bici": "metal", "objeto": "metal", "pared": "hormigon", "cuerpo": "carne",
	"piedra": "asfalto", "pasto": "tierra", "arena": "tierra", "barro": "tierra", "grava": "tierra", "nieve": "tierra",
}
const MATERIALES := ["tierra", "asfalto", "hormigon", "madera", "metal", "vidrio", "agua", "carne", "cabeza"]
const REBOTES := {"metal": 0.3, "hormigon": 0.15, "asfalto": 0.12}  # probabilidad de que la bala salga silbando


## Lo que hay que tocar: lista de {"nombre", "db", "retraso"} (retraso = segundos que tarda en llegar el sonido).
##   entorno: "campo", "calle", "interior" (o un lugar de SonidoVivo) · distancia: metros a los oídos
## Los dB no llevan la caída por distancia del tiro (la hace el reproductor 3D), solo el cruce cerca/lejos.
static func pedir(clave: String, evento: String, entorno := "campo", distancia := 0.0) -> Array:
	if not ARMAS.has(clave) or distancia > FUERA_DE_OIDO:
		return []
	var a: Dictionary = ARMAS[clave]
	var retraso := distancia / VELOCIDAD_SONIDO if distancia > 10.0 else 0.0
	if EVENTOS_ESTILO.has(evento):
		return [{"nombre": EVENTOS_ESTILO[evento][0], "db": EVENTOS_ESTILO[evento][1], "retraso": retraso}]
	if evento != "tiro":
		var e: Array = a["eventos"].get(evento, EVENTOS_COMUNES.get(evento, []))
		return [] if e.is_empty() else [{"nombre": "%s_%s" % [clave, e[0]], "db": e[1], "retraso": retraso}]
	var lista := []
	var lejos := clampf(inverse_lerp(CRUCE[0], CRUCE[1], distancia), 0.0, 1.0)
	if lejos < 1.0:
		var cruce := linear_to_db(maxf(cos(lejos * PI * 0.5), 0.001))
		lista.append({"nombre": clave + "_tiro", "db": float(a["tiro_db"]) + cruce, "retraso": retraso})
		lista.append({"nombre": "%s_cola_%s" % [clave, cola(entorno)], "db": float(a["cola_db"]) + cruce, "retraso": retraso})
	if lejos > 0.0:
		lista.append({"nombre": clave + "_lejos", "db": linear_to_db(maxf(sin(lejos * PI * 0.5), 0.001)), "retraso": retraso})
	return lista


## Qué cola toca en un lugar: "campo", "calle" o "interior".
static func cola(lugar: String) -> String:
	return ENTORNOS.get(lugar, "campo")


## El sonido de su vaina al caer en un suelo ("" si esta arma no tiene).
static func vaina(clave: String, suelo: String) -> String:
	if not ARMAS.has(clave):
		return ""
	return "vaina_%s_%s" % [ARMAS[clave]["vaina"], SUELO_VAINA.get(suelo, "tierra")]


## El sonido de la bala contra un material (acepta los nombres del juego: "arbol", "auto", "piedra"...).
static func impacto(material: String) -> String:
	var m: String = IMPACTOS.get(material, material)
	return "impacto_" + (m if m in MATERIALES else "tierra")


## La clave de un arma a partir de su ficha de datos/armas.gd ("" si no es una de ARMAS, como la torreta).
static func clave_de(ficha: Dictionary) -> String:
	for clave in ARMAS:  # por el nombre: Godot no da siempre el mismo diccionario al leer una constante
		if ficha.has("nombre") and Armas.ARMAS.has(clave) and Armas.ARMAS[clave]["nombre"] == ficha["nombre"]:
			return clave
	return ""


## Todos los nombres que puede pedir un arma, los más urgentes primero (para cargarlos antes de que hagan falta).
static func todos() -> Array[String]:
	var lista: Array[String] = []
	for clave in ARMAS:
		lista.append(clave + "_tiro")
		for c in COLAS:
			lista.append("%s_cola_%s" % [clave, c])
	for m in MATERIALES:
		lista.append("impacto_" + m)
	lista.append_array(["impacto_rebote", "acierto", "acierto_cabeza", "bala_silbido", "bala_latigazo"])
	for e in EVENTOS_ESTILO:
		lista.append(EVENTOS_ESTILO[e][0])
	for clave in ARMAS:
		for e in [ARMAS[clave]["eventos"], EVENTOS_COMUNES]:
			for evento in e:
				var n := "%s_%s" % [clave, e[evento][0]]
				if not lista.has(n):
					lista.append(n)
		for s in ["hormigon", "madera", "tierra", "metal"]:
			lista.append("vaina_%s_%s" % [ARMAS[clave]["vaina"], s])
		lista.append(clave + "_lejos")
	return lista
