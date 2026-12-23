extends RefCounted
## LAS TIENDAS (MS-05): planos, sus aparatos (persianas, alarma, cámara frigorífica) y dónde se levantan.
## Los planos tienen el mismo formato que datos/plantas_casas.gd. Los usa el módulo scripts/modulos/tiendas.gd.
##   APARATOS  por planta: [mueble, x, y, z, giro en grados, ¿por fuera?]   metros desde la esquina noroeste
##   COLA      por planta: dónde empieza la cola de la puerta y hacia dónde crece, [x, z, dx, dz, cuántos]

const PLANTAS := {
	"supermercado": {"nombre": "Abundance No. 4 supermarket", "pieles": ["oficial"], "rotulo": ["ИЗОБИЛИЕ № 4", "ABUNDANCE No. 4 · Fully stocked. Come back yesterday."],
		"pisos": [{"plano": ["DDDDDDDFFFFFOOOOOBBBBB", "DDDDDDDFFFFFOOOOOBBBBB", "DDDDDDDFFFFFOOOOOBBBBB", "DDDDDDDFFFFFOOOOOBBBBB",
				"SSSSSSSSSSSSSSSSSSSSSS", "SSSSSSSSSSSSSSSSSSSSSS", "SSSSSSSSSSSSSSSSSSSSSS", "SSSSSSSSSSSSSSSSSSSSSS", "SSSSSSSSSSSSSSSSSSSSSS",
				"SSSSSSSSSSSSSSSSSSSSSS", "SSSSSSSSSSSSSSSSSSSSSS", "SSSSSSSSSSSSSSSSSSSSSS", "SSSSSSSSSSSSSSSSSSSSSS", "SSSSSSSSSSSSSSSSSSSSSS"],
			"cuartos": {"D": "trastienda", "F": "frigorifica", "O": "oficina", "B": "bano", "S": "supermercado"},
			"puertas": ["10,13,s", "11,13,s", "3,4,n", "14,4,n", "19,4,n", "1,0,n"], "arcos": ["9,4,n"]}],
		"tejados": [{"r": [0, 0, 22, 14], "y": 3.0, "tipo": "plano", "alto": 0.9}], "piezas": [["portal", 11.0, 0, 14.0, 0, 0]]},
	"farmacia": {"nombre": "the pharmacy", "pieles": ["revoque", "oficial"], "rotulo": ["АПТЕКА", "Aspirin on Thursdays. It is never Thursday."],
		"pisos": [{"plano": ["DDDDCCCCC", "DDDDCCCCC", "DDDDCCCCC", "FFFFFFFFF", "FFFFFFFFF", "FFFFFFFFF", "FFFFFFFFF", "FFFFFFFFF"],
			"cuartos": {"D": "trastienda", "C": "consultorio", "F": "farmacia"}, "puertas": ["4,7,s", "2,3,n", "6,3,n", "1,0,n"]}],
		"tejados": [{"r": [0, 0, 9, 8], "y": 3.0, "tipo": "plano", "alto": 0.7}], "piezas": [["portal", 4.5, 0, 8.0, 0, 0]]},
	"panaderia": {"nombre": "the bakery", "pieles": ["ladrillo", "revoque"], "rotulo": ["ХЛЕБ", "BREAD. One kind. Dark."],
		"pisos": [{"plano": ["HHHHHHHDDD", "HHHHHHHDDD", "HHHHHHHDDD", "HHHHHHHDDD", "PPPPPPPPPP", "PPPPPPPPPP", "PPPPPPPPPP", "PPPPPPPPPP", "PPPPPPPPPP"],
			"cuartos": {"H": "obrador", "D": "trastienda", "P": "panaderia"}, "puertas": ["4,8,s", "3,4,n", "8,4,n", "8,0,n"]}],
		"tejados": [{"r": [0, 0, 10, 9], "y": 3.0, "tipo": "plano", "alto": 0.7}], "piezas": [["portal", 4.5, 0, 9.0, 0, 0]]},
	"bar": {"nombre": "the vodka bar", "pieles": ["ladrillo", "revoque"], "rotulo": ["РЮМОЧНАЯ", "THE LAST SHOT · No singing before noon."],
		"pisos": [{"plano": ["DDDDDDDBBBB", "DDDDDDDBBBB", "DDDDDDDBBBB", "TTTTTTTTTTT", "TTTTTTTTTTT", "TTTTTTTTTTT", "TTTTTTTTTTT", "TTTTTTTTTTT", "TTTTTTTTTTT"],
			"cuartos": {"D": "trastienda", "B": "bano", "T": "bar"}, "puertas": ["5,8,s", "6,3,n", "9,3,n", "1,0,n"]}],
		"tejados": [{"r": [0, 0, 11, 9], "y": 3.0, "tipo": "plano", "alto": 0.7}], "piezas": [["portal", 5.5, 0, 9.0, 0, 0]]},
	"comedor": {"nombre": "People's Canteen No. 7", "pieles": ["oficial", "revoque"], "rotulo": ["СТОЛОВАЯ № 7", "PEOPLE'S CANTEEN · Today: soup. Tomorrow: the same soup."],
		"pisos": [{"plano": ["CCCCCCCCDDDBBB", "CCCCCCCCDDDBBB", "CCCCCCCCDDDBBB", "CCCCCCCCDDDBBB", "SSSSSSSSSSSSSS", "SSSSSSSSSSSSSS", "SSSSSSSSSSSSSS", "SSSSSSSSSSSSSS", "SSSSSSSSSSSSSS", "SSSSSSSSSSSSSS"],
			"cuartos": {"C": "cocina_popular", "D": "trastienda", "B": "bano", "S": "comedor_popular"}, "puertas": ["6,9,s", "7,9,s", "2,4,n", "8,1,o", "12,4,n", "4,0,n"]}],
		"tejados": [{"r": [0, 0, 14, 10], "y": 3.0, "tipo": "plano", "alto": 0.7}], "piezas": [["portal", 7.0, 0, 10.0, 0, 0]]},
	"kiosco": {"nombre": "Kiosk No. 1", "pieles": ["tabla", "chapa"], "rotulo": ["КИОСК № 1", "Open from 9:00 to 9:05"],
		"pisos": [{"plano": ["KKKK", "KKKK", "KKKK", "KKKK"], "cuartos": {"K": "kiosco"}, "puertas": ["1,3,s"]}],
		"tejados": [{"r": [0, 0, 4, 4], "y": 3.0, "tipo": "plano", "alto": 0.5}], "piezas": [["portal", 1.5, 0, 4.0, 0, 0]]},
}

const APARATOS := {
	"supermercado": [["persiana", 11.0, 0.0, 14.14, 0, true], ["alarma", 13.4, 2.35, 14.13, 0, true], ["camara_marco", 9.5, 0.0, 4.09, 0, false], ["camara_puerta", 9.5, 0.0, 4.09, 0, false]],
	"farmacia": [["persiana_chica", 4.5, 0.0, 8.14, 0, true], ["alarma", 6.1, 2.35, 8.13, 0, true]],
	"panaderia": [["persiana_chica", 4.5, 0.0, 9.14, 0, true]],
	"bar": [["persiana_chica", 5.5, 0.0, 9.14, 0, true]],
	"comedor": [["persiana", 7.0, 0.0, 10.14, 0, true]],
	"kiosco": [["persiana_chica", 1.5, 0.0, 4.14, 0, true]],
	"tienda": [["persiana", 5.0, 0.0, 8.14, 0, true], ["alarma", 7.0, 2.35, 8.13, 0, true]],
}
## Probabilidad de encontrar la persiana echada (las demás se abandonaron a medio cerrar).
const ECHADA := {"supermercado": 1.0, "farmacia": 0.75, "panaderia": 0.4, "bar": 0.35, "comedor": 0.5, "kiosco": 0.7, "tienda": 0.5}
const COLA := {"supermercado": [11.0, 15.5, -1.0, 0.0, 7], "panaderia": [4.5, 10.4, 1.0, 0.0, 3]}

## La avenida comercial: mismo formato que datos/barrios.gd
const AVENIDA := {"nombre": "Abundance Avenue", "frase": "Everything for the citizen. The citizen is still waiting.", "tam": Vector2(100, 70), "lejos": 300.0,
	"parcelas": [],
	"casas": [["farmacia", 12, 17, 0], ["supermercado", 39, 8, 0], ["comedor", 74, 15, 0], ["panaderia", 14, 43, 2], ["kiosco", 36, 43, 2], ["bar", 66, 43, 2]],
	"calles": [["asfalto", 0, 36, 100, 36, 7]],
	"plazas": [[34, 23, 32, 9]],
	"salida": 50.0,
	"piezas": [["mosaico", 86, 48, 0], ["busto", 37, 27, 0], ["banco", 63, 25, 0], ["banco", 63, 29, 180], ["farola", 35.5, 31.4, 0], ["farola", 64.5, 31.4, 0], ["farola", 10, 31.4, 0], ["farola", 90, 31.4, 0], ["farola", 30, 40.6, 180], ["farola", 60, 40.6, 180],
		["tablon", 25, 27, 0], ["buzones", 71, 30, 0], ["fuente", 88, 58, 0]]}

## Tiendas sueltas dentro de los pueblos que ya había: barrio -> [[planta, x, z, giro]]
const EN_BARRIOS := {
	"dachas": [["bar", 42, 60, 1], ["kiosco", 60, 60, 3]],
	"microdistrito": [["panaderia", 43, 64, 2], ["kiosco", 77, 63, 2]],
	"koljos": [["comedor", 56, 44, 2]],
}
## A pie de carretera: [planta, distancia al barrio inicial]
const EN_RUTAS := [["kiosco", 130], ["farmacia", 260], ["bar", 480], ["tienda", 640], ["kiosco", 820], ["comedor", 1000]]


static func lista() -> Dictionary:
	return PLANTAS


## Lo que se suma dentro de las tres gasolineras del campo: [mueble, x, y, z, giro en grados] en el sitio del lugar (lugar_3d.gd).
const EN_GASOLINERAS := {
	"gasolinera": [["expendedora", 0.4, 0.08, -10.7, 0.0], ["piramide_latas", 1.1, 0.08, -7.8, 0.0], ["caja_fuerte", 4.25, 0.08, -9.3, -90.0], ["cartel_agotado", 2.2, 0.08, -5.5, 0.0]],
	"gasolinera_media": [["expendedora", -1.6, 0.08, -2.75, 180.0], ["piramide_latas", 0.8, 0.08, -5.5, 0.0], ["cartel_almuerzo", 1.1, 0.08, -2.95, 0.0]],
	"gasolinera_chica": [["expendedora", 1.0, 0.15, -2.4, -90.0], ["cajon_chico", -0.7, 0.15, -3.75, 0.0]],
}
