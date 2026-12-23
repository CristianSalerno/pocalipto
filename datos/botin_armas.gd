class_name BotinArmas
extends RefCounted
## DÓNDE APARECEN LAS ARMAS DE ÉPOCA Y LA MUNICIÓN (MS-07). La munición es escasa a propósito.
## Cada fila es [tipo de objeto, probabilidad, mínimo, máximo], igual que los demás botines del juego.
## Las tiendas, la planta u otros lugares pueden usar estas mismas listas:
##     for f in BotinArmas.LISTAS["planta"]: ...        o        BotinArmas.sortear("tienda", azar)

const LISTAS := {
	# En las casas: herramientas, una escopeta de la abuela muy de vez en cuando
	"casa": [["balas_pistola", 0.05, 2, 6], ["cartuchos", 0.04, 1, 3], ["martillo", 0.025, 1, 1], ["hoz", 0.02, 1, 1],
		["llave", 0.015, 1, 1], ["cano", 0.02, 1, 1], ["balalaika", 0.012, 1, 1], ["hacha", 0.01, 1, 1],
		["doscanos", 0.007, 1, 1], ["revolver", 0.006, 1, 1], ["botella", 0.02, 1, 1]],
	# En los baúles de los coches corrientes
	"baul": [["llave", 0.06, 1, 1], ["martillo", 0.05, 1, 1], ["cano", 0.03, 1, 1], ["hoz", 0.03, 1, 1], ["hacha", 0.02, 1, 1],
		["cartuchos", 0.05, 1, 4], ["balas_pistola", 0.04, 2, 6], ["doscanos", 0.012, 1, 1], ["balalaika", 0.02, 1, 1], ["botella", 0.03, 1, 1]],
	# Patrulleros y puestos de la milicia
	"milicia": [["balas_pistola", 0.75, 6, 16], ["comisaria", 0.3, 1, 1], ["revolver", 0.14, 1, 1], ["cartuchos", 0.3, 2, 6],
		["cerrojo", 0.07, 1, 1], ["tambor", 0.04, 1, 1], ["balas_fusil", 0.18, 3, 8]],
	# Vehículos y sitios del ejército
	"militar": [["balas_fusil", 0.8, 8, 20], ["zapador", 0.4, 1, 1], ["cerrojo", 0.22, 1, 1], ["asalto", 0.12, 1, 1],
		["balas_pistola", 0.5, 8, 20], ["tambor", 0.07, 1, 1], ["comisaria", 0.2, 1, 1]],
	# Lo que lleva encima la gente de otros grupos
	"rival": [["balas_pistola", 0.22, 2, 6], ["cartuchos", 0.1, 1, 3], ["balas_fusil", 0.08, 2, 5], ["comisaria", 0.05, 1, 1],
		["cano", 0.06, 1, 1], ["zapador", 0.04, 1, 1], ["revolver", 0.02, 1, 1], ["cerrojo", 0.015, 1, 1], ["botella", 0.06, 1, 1]],
	# Para la tienda Abundancia (casi nada, como todo allí)
	"tienda": [["martillo", 0.08, 1, 1], ["hoz", 0.08, 1, 1], ["botella", 0.06, 1, 2], ["cartuchos", 0.04, 1, 2]],
	# Para la planta: herramienta pesada y lo que dejaron los guardias
	"planta": [["llave", 0.25, 1, 1], ["cano", 0.25, 1, 1], ["hacha", 0.12, 1, 1], ["balas_pistola", 0.2, 3, 9],
		["comisaria", 0.06, 1, 1], ["asalto", 0.02, 1, 1], ["tambor", 0.02, 1, 1], ["balas_fusil", 0.1, 3, 8]],
}


const DE_COCHE := {"patrullero": "milicia", "blindado": "militar"}  # los demás, "baul"
const DE_MUEBLE := {"armero": "militar", "comercio": "tienda"}  # armeros de los cuarteles y mostradores de las tiendas


## El botín de un mueble con su lista de aquí. Lo que ya traía el mueble de esa lista se cambia, no se sortea dos veces.
static func sumar(clase: String, botin: Array) -> Array:
	if not DE_MUEBLE.has(clase):
		return botin
	var mia: Array = LISTAS[DE_MUEBLE[clase]]
	return botin.filter(func(e): return not mia.any(func(f): return f[0] == e[0])) + mia


## Tira los dados de una lista: devuelve [[tipo, cantidad], ...].
static func sortear(lista: String, azar: RandomNumberGenerator) -> Array:
	var sale := []
	for f in LISTAS.get(lista, []):
		if azar.randf() < float(f[1]):
			sale.append([f[0], azar.randi_range(int(f[2]), int(f[3]))])
	return sale
