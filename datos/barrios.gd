extends RefCounted
## LOS BARRIOS NUEVOS, dibujados como un plano: metros desde la esquina de arriba a la izquierda (x derecha, z abajo).
##   parcelas  [planta, x, z, ancho, fondo, lado]   lado "n" = al norte de la calle (la casa mira al sur) / "s" al revés
##   casas     [planta, x, z, giro]                 sin valla. giro: 0 mira al sur, 1 al este, 2 al norte, 3 al oeste
##   calles    [tipo, x0, z0, x1, z1, ancho]        tipo "asfalto" o "tierra"
##   plazas    [x, z, ancho, fondo]
##   piezas    [modelo, x, z, giro en grados]
## La salida a la carretera se hace sola desde "salida" (x) hacia abajo.

const BARRIOS := {
	"dachas": {"nombre": "New Dawn village", "frase": "The sun belongs to everyone. Delivery is delayed.", "tam": Vector2(112, 80), "lejos": 230.0,
		"parcelas": [
			["dacha_galeria", 0, 4, 21, 32, "n"], ["dacha_altillo", 22, 4, 20, 32, "n"], ["dacha", 70, 4, 20, 32, "n"], ["casa_dos", 91, 4, 21, 32, "n"],
			["dacha_torre", 0, 44, 18, 32, "s"], ["dacha", 19, 44, 20, 32, "s"], ["casa_doble", 68, 44, 24, 32, "s"], ["dacha_altillo", 93, 44, 19, 32, "s"]],
		"casas": [["tienda", 51, 6, 0]],
		"calles": [["tierra", 2, 40, 110, 40, 5], ["tierra", 56, 56, 56, 80, 5]],
		"plazas": [[45, 22, 22, 34]],
		"salida": 56.0,
		"piezas": [["fuente", 56, 46, 0], ["estatua", 56, 29, 0], ["arco", -3, 40, 90], ["bomba", 47.5, 52, 30], ["banco", 47, 34, 90], ["banco", 47, 44, 90],
			["banco", 65, 34, -90], ["banco", 65, 46, -90], ["farola", 46, 24, 45], ["farola", 66, 24, -45], ["farola", 46, 55, 135], ["farola", 66, 55, -135],
			["farola", 22, 37, 0], ["farola", 90, 43, 180], ["buzones", 49.0, 23.2, 0], ["tablon", 64.5, 23.5, -20]]},
	"microdistrito": {"nombre": "Microdistrict No. 5", "frase": "Numbers 1 to 4 were better. Officially.", "tam": Vector2(120, 108), "lejos": 420.0,
		"parcelas": [],
		"casas": [["jruschovka", 4, 6, 0], ["jruschovka", 26, 6, 0], ["jruschovka", 79, 6, 0], ["jruschovka", 101, 6, 0],
			["cultura", 50, 6, 0], ["milicia", 6, 64, 2], ["consultorio", 26, 64, 2], ["tienda", 82, 64, 2], ["garajes", 100, 66, 2],
			["jruschovka", 4, 90, 0], ["jruschovka", 28, 90, 0], ["jruschovka", 84, 90, 0]],
		"calles": [["asfalto", 0, 55, 120, 55, 7], ["asfalto", 60, 58, 60, 108, 6], ["tierra", 12, 18, 12, 50, 2], ["tierra", 34, 18, 34, 50, 2], ["tierra", 87, 18, 87, 50, 2], ["tierra", 109, 18, 109, 50, 2]],
		"plazas": [[46, 21, 28, 29]],
		"salida": 60.0,
		"piezas": [["cohete", 60, 36, 0], ["mosaico", 77.5, 34, -90], ["busto", 50, 25, 0], ["busto", 70, 25, 0], ["fuente", 72, 78, 0],
			["banco", 53, 30, 90], ["banco", 53, 42, 90], ["banco", 67, 30, -90], ["banco", 67, 42, -90], ["banco", 9, 18, 0], ["banco", 31, 18, 0], ["banco", 84, 18, 0], ["banco", 106, 18, 0],
			["farola", 47, 22, 45], ["farola", 73, 22, -45], ["farola", 47, 49, 135], ["farola", 73, 49, -135], ["farola", 20, 50.4, 0], ["farola", 96, 50.4, 0], ["farola", 56, 70, 90], ["farola", 56, 92, 90],
			["buzones", 15.2, 17.6, 0], ["buzones", 37.2, 17.6, 0], ["buzones", 90.2, 17.6, 0], ["tablon", 45, 48, 30], ["tendedero", 20, 28, 0], ["tendedero", 24, 32, 10], ["tendedero", 98, 30, 0],
			["alfombrero", 20, 38, 0], ["columpio", 97, 40, 0], ["cohete_juego", 90.5, 38, 30], ["columpio", 23, 80, 90], ["tendedero", 46, 96, 90]]},
	"koljos": {"nombre": "the Bright Path kolkhoz", "frase": "Harvest beat the plan by 200%. Nobody ate it.", "tam": Vector2(104, 80), "lejos": 560.0,
		"parcelas": [["casa_campo", 0, 4, 30, 32, "n"], ["dacha", 74, 4, 28, 32, "n"], ["casa_doble", 72, 44, 30, 32, "s"]],
		"casas": [["oficina", 48, 8, 0], ["barraca", 2, 46, 2], ["barraca", 24, 46, 2], ["cabana", 62, 66, 0]],
		"calles": [["tierra", 0, 40, 104, 40, 5], ["tierra", 52, 40, 52, 80, 5]],
		"plazas": [[42, 20, 20, 17]],
		"salida": 52.0,
		"piezas": [["tractor", 52, 29, 0], ["arco", 52, 76, 0], ["bomba", 40, 44, 0], ["banco", 44, 27, 90], ["banco", 60, 27, -90], ["farola", 43, 36, 135], ["farola", 61, 36, -135],
			["tablon", 58.5, 21, 0], ["letrina", 14, 62, 180], ["letrina", 16, 62, 180], ["letrina", 34, 62, 180], ["tendedero", 30, 60, 90], ["alfombrero", 8, 60, 0], ["pacas", 38, 12, 0], ["pacas", 35, 22, 70], ["pacas", 64, 56, 20]]},
}
## Casas sueltas por el campo: planta y a qué distancia del barrio inicial (más o menos).
const SALVAJES := [["cabana", 90], ["dacha", 160], ["dacha_torre", 220], ["cabana", 300], ["casa_campo", 340], ["dacha_altillo", 400], ["dacha", 520],
	["cabana", 620], ["casa_dos", 700], ["dacha_galeria", 800], ["cabana", 900], ["dacha_torre", 1000], ["casa_campo", 1150], ["cabana", 1300]]
