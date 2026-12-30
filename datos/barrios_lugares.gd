extends RefCounted
## DÓNDE VA CADA LUGAR NUEVO (27/12/2026). Mismo formato que datos/barrios.gd, y además:
##   muros   [[x0, z0, x1, z1]]   muro de placas de hormigón con alambre de espino
##   autos   como en datos/pueblos.gd BARRIOS
## Los levanta scripts/modulos/lugares.gd, después de todo lo demás (así nada de lo que ya había cambia de sitio).

const COMUNES := ["lata", "lata", "lata_familiar", "hatch", "sedan", "rural"]

const BARRIOS := {
	"kremlin": {"nombre": "The People's Kremlin", "frase": "Closed to the people. Until further notice: forever.", "tam": Vector2(100, 100), "lejos": 640.0, "suelo": "asfalto",
		"parcelas": [],
		"casas": [["k_torre_no", 0, 20, 0], ["k_torre_ne", 91, 20, 0], ["k_torre_so", 0, 75, 0], ["k_torre_se", 91, 75, 0], ["k_puerta", 45, 74, 0],
			["k_muralla_20", 9, 23, 2], ["k_muralla_rota_21", 29, 23, 2], ["k_muralla_20", 50, 23, 2], ["k_muralla_21", 70, 23, 2],
			["k_muralla_23", 3, 29, 3], ["k_muralla_23", 3, 52, 3], ["k_muralla_23", 94, 29, 1], ["k_muralla_23", 94, 52, 1],
			["k_muralla_18", 9, 78, 0], ["k_muralla_18", 27, 78, 0], ["k_muralla_18", 55, 78, 0], ["k_muralla_18", 73, 78, 0],
			["k_catedral", 14, 32, 0], ["k_campanario", 41, 33, 0], ["k_palacio", 57, 32, 0], ["k_arsenal", 14, 61, 2], ["k_caseta", 48, 2, 0], ["k_tuneles", 22, 2, 0]],
		"calles": [["asfalto", 50, 66, 50, 100, 6], ["tierra", 50, 7, 50, 11, 1.5], ["tierra", 50, 11, 41, 18, 1.5], ["tierra", 41, 18, 40, 29, 1.5], ["tierra", 24, 56, 40, 56, 2], ["tierra", 60, 56, 86, 56, 2]],
		"plazas": [[36, 49, 28, 18]], "salida": 50.0,
		"piezas": [["estatua", 50, 55, 0], ["busto", 40, 53, 90], ["busto", 60, 53, -90], ["banco", 41, 60, 90], ["banco", 59, 60, -90], ["farola", 38, 50, 45], ["farola", 62, 50, -45], ["farola", 45, 68, 90], ["farola", 55, 68, -90],
			["lapidas", 39, 42, 0], ["lapidas", 39, 46.5, 8], ["bolsas_arena", 47, 88, 10], ["bolsas_arena", 53.4, 89, -12], ["barrera", 45.4, 86, 0], ["farola", 44, 90, 135], ["farola", 56, 90, -135],
			["mosaico", 72, 72.6, 0], ["tablon", 58.5, 87, 0], ["garita_alta", 36, 88, 0], ["tractor", 78, 64, 60], ["pacas", 84, 66, 20]],
		"pueblo": {"autos": [["blindado", 66, 62, 80, "calle", 0.9], ["funebre", 34, 57, 60, "calle", 0.8]]}},
	"centro": {"nombre": "Riverdale District Centre", "frase": "Everything you need, one floor above where you can go.", "tam": Vector2(140, 124), "lejos": 760.0, "suelo": "asfalto",
		"parcelas": [],
		"casas": [["escuela", 4, 10, 0], ["hospital", 52, 11, 0], ["bloque9", 86, 16, 0], ["bloque9", 113, 16, 0],
			["cine", 6, 42, 2], ["correos", 32, 42, 2], ["metro_boca", 64, 44, 2], ["mercado", 92, 42, 2], ["metro_anden", 50, 40, 0],
			["banya", 6, 76, 0], ["ruina", 30, 77, 0], ["bomberos", 60, 76, 0], ["obra", 96, 75, 0], ["torre_agua_ladrillo", 128, 68, 0],
			["jruschovka_mosaico", 4, 102, 2], ["jruschovka_mosaico", 28, 102, 2], ["casa_dos!quemada", 68, 102, 2], ["tienda!quemada", 86, 102, 2], ["jruschovka", 106, 102, 2]],
		"calles": [["asfalto", 0, 36, 140, 36, 7], ["asfalto", 0, 96, 140, 96, 7], ["asfalto", 52, 39, 52, 124, 6], ["tierra", 124, 40, 124, 92, 3]],
		"plazas": [[57, 41, 24, 22]], "salida": 52.0,
		"piezas": [["fuente", 76, 57, 0], ["banco", 60, 58, 90], ["banco", 60, 48, 90], ["farola", 58, 42, 0], ["farola", 80, 42, 0], ["farola", 80, 62, 180], ["cohete", 34, 62, 0], ["columpio", 20, 32, 0], ["cohete_juego", 30, 31, 20],
			["mosaico", 47, 60, 90], ["tablon", 61, 62, 0], ["buzones", 46, 50, 90], ["farola", 48.4, 31.6, 0], ["farola", 82, 31.6, 0], ["farola", 108, 31.6, 0], ["farola", 48, 91, 0], ["farola", 90, 91, 0], ["farola", 26, 91, 0],
			["grua_torre", 121, 86, 200], ["andamio", 100, 87, 0], ["andamio", 108, 87, 0], ["banco", 91, 29, 0], ["banco", 118, 29, 0], ["tendedero", 104, 30, 0], ["torre_agua", 134, 56, 0], ["busto", 24, 30, 0]],
		"pueblo": {"autos": [["ambulancia", 60, 33.4, 90, "calle"], ["ambulancia", 70, 33.4, 90, "calle", 0.6], [COMUNES, 90, 33.4, 90, "calle", 0.7], [COMUNES, 100, 38.6, -90, "calle", 0.7], [COMUNES, 20, 38.6, -90, "calle", 0.7], ["bus", 38, 33.4, 90, "calle", 0.8],
			[COMUNES, 14, 93.4, 90, "calle", 0.7], [COMUNES, 84, 98.6, -90, "roto", 0.8], [COMUNES, 112, 93.4, 90, "calle", 0.6], ["reparto", 96, 62, 20, "calle", 0.8], [COMUNES, 126, 98.6, -90, "calle", 0.6]]}},
	"estacion": {"nombre": "Riverdale-Passenger", "frase": "The 17:40 leaves on time. Every day. Without moving.", "tam": Vector2(112, 52), "lejos": 520.0, "suelo": "asfalto",
		"parcelas": [], "casas": [["estacion", 43, 24, 0], ["vagon", 24, 10, 0], ["vagon", 42, 10, 0], ["vagon", 60, 10, 0], ["torre_agua_ladrillo", 12, 24, 0]],
		"calles": [["asfalto", 20, 42, 92, 42, 6]], "plazas": [[22, 15.2, 66, 7.4]], "salida": 56.0,
		"piezas": [["farola", 26, 20, 0], ["farola", 40, 20, 0], ["farola", 72, 20, 0], ["farola", 86, 20, 0], ["banco", 32, 20, 180], ["banco", 78, 20, 180], ["tope_via", 106, 11.5, 0], ["tope_via", 106, 5, 0], ["vagon_carga", 84.5, 5, 0], ["vagon_carga", 40, 5, 0], ["vagon_carga", 88, 11.5, 0],
			["tablon", 41, 35, 0], ["garita_alta", 98, 20, 0], ["farola", 40, 37.6, 0], ["farola", 72, 37.6, 0], ["busto", 56, 47.4, 0], ["buzones", 71, 35.4, 0]],
		"vias": [[2, 106, 5], [2, 106, 11.5]], "pueblo": {"autos": [["bus", 34, 39.5, 90, "calle", 0.8], [COMUNES, 78, 39.5, 90, "calle", 0.7], [COMUNES, 86, 44.5, -90, "calle", 0.7]]}},
	"cuartel": {"nombre": "Military Unit No. 27", "frase": "Secret. Ask at the bus stop for directions.", "tam": Vector2(84, 66), "lejos": 900.0, "suelo": "tierra",
		"parcelas": [], "casas": [["tropa", 8, 10, 0], ["tropa", 50, 10, 0], ["hangar", 8, 34, 0], ["casa_dos!quemada", 60, 38, 0]],
		"calles": [["tierra", 42, 26, 42, 66, 6], ["tierra", 8, 27, 76, 27, 4]], "plazas": [[34, 28, 18, 14]], "salida": 42.0,
		"muros": [[2, 3, 82, 3], [2, 3, 2, 62], [82, 3, 82, 62], [2, 62, 37.5, 62], [46.5, 62, 82, 62]],
		"piezas": [["garita_alta", 5, 6, 0], ["garita_alta", 79, 6, 0], ["garita_alta", 5, 59, 180], ["garita_alta", 79, 59, 180], ["bolsas_arena", 38, 59.6, 0], ["bolsas_arena", 46, 59.6, 0], ["barrera", 38, 63, 0], ["busto", 43, 24, 0], ["farola", 35, 30, 0], ["farola", 51, 30, 0],
			["cohete", 36, 14, 0], ["mosaico", 42, 6.5, 0], ["tablon", 32, 24, 0]],
		"pueblo": {"autos": [["blindado", 14, 52, 0, "calle"], ["blindado", 22, 52, 0, "roto", 0.7], ["sidecar", 32, 38, 40, "calle", 0.8], ["camioneta", 70, 32, 90, "calle", 0.8]]}},
	"prision": {"nombre": "Correctional Facility No. 9", "frase": "Overbooked since opening. Now with vacancies.", "tam": Vector2(66, 54), "lejos": 1080.0, "suelo": "tierra",
		"parcelas": [], "casas": [["prision", 15, 9, 0]], "calles": [["tierra", 33, 38, 33, 54, 5], ["tierra", 10, 19, 12, 38, 3], ["tierra", 12, 38, 48, 36, 3]], "plazas": [], "salida": 33.0,
		"muros": [[3, 3, 63, 3], [3, 3, 3, 50], [63, 3, 63, 50], [3, 50, 29, 50], [37, 50, 63, 50], [3, 25, 8, 25], [55, 25, 63, 25]],
		"piezas": [["garita_alta", 6, 6, 0], ["garita_alta", 60, 6, 0], ["garita_alta", 6, 47, 180], ["garita_alta", 60, 47, 180], ["farola", 28, 47, 0], ["farola", 38, 47, 0], ["alfombrero", 44, 34, 0], ["columpio", 52, 40, 0], ["bolsas_arena", 30, 47, 0], ["tablon", 24, 48, 0]],
		"pueblo": {"autos": [["patrullero", 40, 43, 70, "calle"], ["bus", 20, 42, 90, "calle", 0.8]]}},
	"radio": {"nombre": "Radio Unanimity", "frase": "The voice of everyone, read by one person.", "tam": Vector2(48, 40), "lejos": 430.0, "suelo": "tierra",
		"parcelas": [], "casas": [["radio", 6, 16, 0]], "calles": [["tierra", 24, 24, 24, 40, 4]], "plazas": [], "salida": 24.0,
		"muros": [[24.5, 6, 46, 6], [46, 6, 46, 30], [24.5, 6, 24.5, 18]],
		"piezas": [["torre_radio", 35, 18, 0], ["farola", 21, 28, 0], ["banco", 9, 28, 0], ["tablon", 16, 29, 0], ["torre_agua", 40, 33, 0]], "pueblo": {"autos": [["reparto", 30, 32, 30, "calle", 0.7]]}},
	"iglesia": {"nombre": "the forest church", "frase": "The Party does not believe in it. It believes in itself.", "tam": Vector2(44, 46), "lejos": 340.0, "suelo": "tierra",
		"parcelas": [], "casas": [["iglesia", 17, 12, 0]], "calles": [["tierra", 21.5, 28, 21.5, 46, 2.5]], "plazas": [], "salida": 21.5,
		"piezas": [["lapidas", 33, 14, 0], ["lapidas", 33, 20, 6], ["lapidas", 38, 17, -8], ["lapidas", 9, 16, 4], ["lapidas", 9, 22, -5], ["banco", 26, 30, 0], ["lena", 28.6, 20, 90], ["bomba", 14, 31, 0], ["farola", 24.5, 32, 0]]},
	"feria": {"nombre": "Pioneer Park", "frase": "Fun: Sundays from 10 to 11. Bring your certificate.", "tam": Vector2(92, 78), "lejos": 1180.0, "suelo": "tierra",
		"parcelas": [], "casas": [["terror", 66, 8, 0], ["metro_boca", 8, 48, 2], ["metro_anden", 6, 40, 0], ["kiosco", 62, 52, 2]],
		"calles": [["tierra", 46, 12, 46, 78, 5], ["tierra", 8, 44, 84, 44, 4]], "plazas": [[37, 24, 18, 16], [60, 28, 16, 12]], "salida": 46.0,
		"piezas": [["noria", 22, 24, 0], ["carrusel", 46, 20, 0], ["taquilla_feria", 38, 52, 0], ["taquilla_feria", 54, 52, 0], ["arco", 46, 66, 0], ["cohete", 82, 56, 0], ["columpio", 30, 56, 0], ["cohete_juego", 26, 62, 30], ["columpio", 20, 58, 90],
			["farola", 40, 42, 0], ["farola", 52, 42, 0], ["farola", 58, 42, 0], ["farola", 78, 42, 0], ["banco", 38, 40.6, 180], ["banco", 54, 40.6, 180], ["banco", 30, 41, 180], ["fuente", 46, 34, 0], ["mosaico", 72, 68, 180]],
		"pueblo": {"autos": [["chocador", 63, 31, 20, "calle"], ["chocador", 67, 35, 140, "calle"], ["chocador", 71, 31, 250, "calle"], ["chocador", 73, 37, 80, "roto"], ["cisne", 30, 34, 60, "roto"], ["inodoro", 80, 48, 200, "calle", 0.6]]}},
	"sanatorio": {"nombre": "Sanatorium 'Red Wave'", "frase": "Your holiday was approved. You did not ask for it.", "tam": Vector2(68, 56), "lejos": 0.0, "suelo": "tierra", "mar": true,
		"parcelas": [], "casas": [["sanatorio", 14, 10, 0]], "calles": [["tierra", 32, 26, 32, 56, 4], ["tierra", 12, 40, 56, 40, 3]], "plazas": [[22, 25.6, 20, 12]], "salida": 32.0,
		"piezas": [["piscina_tanque", 50, 32, 0], ["busto", 32, 35, 0], ["banco", 24, 28, 90], ["banco", 40, 28, -90], ["farola", 23, 26, 0], ["farola", 41, 26, 0], ["farola", 12, 37, 0], ["farola", 56, 37, 0], ["mosaico", 12, 46, 30], ["estatua", 54, 47, 0], ["cohete_juego", 14, 32, 0], ["tendedero", 58, 18, 90]],
		"pueblo": {"autos": [["bus", 22, 43, 90, "calle", 0.9], [COMUNES, 46, 43, 90, "calle", 0.7]]}},
}

## Choques de las piezas de fuera: [centro, tamaño], como en scripts/3d/casas/barrio_casas.gd.
const CHOQUES := {
	"garita_alta": [[Vector3(-1.2, 2, -1.2), Vector3(0.25, 4, 0.25)], [Vector3(1.2, 2, -1.2), Vector3(0.25, 4, 0.25)], [Vector3(-1.2, 2, 1.2), Vector3(0.25, 4, 0.25)], [Vector3(1.2, 2, 1.2), Vector3(0.25, 4, 0.25)]],
	"torre_radio": [[Vector3(-3.2, 2, -3.2), Vector3(0.8, 4, 0.8)], [Vector3(3.2, 2, -3.2), Vector3(0.8, 4, 0.8)], [Vector3(-3.2, 2, 3.2), Vector3(0.8, 4, 0.8)], [Vector3(3.2, 2, 3.2), Vector3(0.8, 4, 0.8)]],
	"torre_agua": [[Vector3(-2, 2, -2), Vector3(0.4, 4, 0.4)], [Vector3(2, 2, -2), Vector3(0.4, 4, 0.4)], [Vector3(-2, 2, 2), Vector3(0.4, 4, 0.4)], [Vector3(2, 2, 2), Vector3(0.4, 4, 0.4)]],
	"grua_torre": [[Vector3(0, 2, 0), Vector3(2.4, 4, 2.4)]], "vagon_carga": [[Vector3(0, 2, 0), Vector3(13.6, 4, 2.9)]], "tope_via": [[Vector3(-0.4, 0.5, 0), Vector3(1.2, 1.1, 2.6)]],
	"noria": [[Vector3(-4, 2, 0), Vector3(0.8, 4, 3.4)], [Vector3(4, 2, 0), Vector3(0.8, 4, 3.4)], [Vector3(0, 1, 0), Vector3(2.4, 2.2, 1.6)]],
	"carrusel": [[Vector3(0, 1.2, 0), Vector3(2.0, 2.4, 2.0)], [Vector3(0, 0.15, 0), Vector3(6.4, 0.3, 6.4)]], "taquilla_feria": [[Vector3(0, 1.4, 0), Vector3(2.3, 2.8, 2.3)]],
	"lapidas": [[Vector3(-1.2, 0.5, -0.6), Vector3(0.9, 1.0, 1.2)], [Vector3(1.0, 0.5, 0.4), Vector3(0.9, 1.0, 1.2)]], "andamio": [[Vector3(0, 1, 0.85), Vector3(3.0, 2, 1.0)]],
}
const LEJOS := ["garita_alta", "torre_radio", "torre_agua", "grua_torre", "vagon_carga", "noria", "carrusel"]  # se ven desde muy lejos

## Cuántos infectados hay dentro, de entrada ([mínimo, máximo]). Lo que no está, como cualquier casa.
const INFECTADOS := {"k_puerta": [3, 4], "k_catedral": [3, 5], "k_palacio": [3, 5], "k_arsenal": [1, 2], "k_campanario": [0, 1], "hospital": [6, 8], "escuela": [4, 6], "prision": [6, 9], "tropa": [2, 4], "hangar": [1, 2],
	"cine": [3, 4], "mercado": [2, 4], "estacion": [2, 3], "vagon": [0, 2], "sanatorio": [4, 6], "bomberos": [1, 3], "banya": [1, 2], "correos": [1, 1], "iglesia": [0, 1], "obra": [2, 3], "terror": [1, 2], "ruina": [1, 2],
	"metro_boca": [0, 1], "k_caseta": [0, 0], "metro_anden": [0, 0], "k_tuneles": [0, 0], "radio": [1, 1]}
