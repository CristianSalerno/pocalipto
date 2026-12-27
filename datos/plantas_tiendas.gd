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
			"puertas": ["10,13,s", "11,13,s", "3,4,n", "14,4,n", "19,4,n", "1,0,n"], "arcos": ["9,4,n"], "vidrieras": ["2,13,s", "5,13,s", "16,13,s", "19,13,s"]}],
		"hojas": {"10,13,s,0": "vidrio", "11,13,s,0": "vidrio"}, "tejados": [{"r": [0, 0, 22, 14], "y": 3.0, "tipo": "plano", "alto": 0.9}], "piezas": [["letras_super", 11.0, 3.88, 13.95, 0, 9], ["portal", 11.0, 0, 14.0, 0, 0]]},
	"farmacia": {"nombre": "the pharmacy", "pieles": ["revoque", "oficial"], "rotulo": ["АПТЕКА", "Aspirin on Thursdays. It is never Thursday."],
		"pisos": [{"plano": ["DDDDCCCCC", "DDDDCCCCC", "DDDDCCCCC", "FFFFFFFFF", "FFFFFFFFF", "FFFFFFFFF", "FFFFFFFFF", "FFFFFFFFF"],
			"cuartos": {"D": "trastienda", "C": "consultorio", "F": "farmacia"}, "puertas": ["4,7,s", "2,3,n", "6,3,n", "1,0,n"], "vidrieras": ["1,7,s", "7,7,s"]}],
		"hojas": {"4,7,s,0": "reja"}, "tejados": [{"r": [0, 0, 9, 8], "y": 3.0, "tipo": "plano", "alto": 0.7}], "piezas": [["cartel_farmacia", 0.3, 3.3, 8.14, 0, 9], ["portal", 4.5, 0, 8.0, 0, 0]]},
	"panaderia": {"nombre": "the bakery", "pieles": ["ladrillo", "revoque"], "rotulo": ["ХЛЕБ", "BREAD. One kind. Dark."],
		"pisos": [{"plano": ["HHHHHHHDDD", "HHHHHHHDDD", "HHHHHHHDDD", "HHHHHHHDDD", "PPPPPPPPPP", "PPPPPPPPPP", "PPPPPPPPPP", "PPPPPPPPPP", "PPPPPPPPPP"],
			"cuartos": {"H": "obrador", "D": "trastienda", "P": "panaderia"}, "puertas": ["4,8,s", "3,4,n", "8,4,n", "8,0,n"], "vidrieras": ["1,8,s", "7,8,s"]}],
		"tejados": [{"r": [0, 0, 10, 9], "y": 3.0, "tipo": "plano", "alto": 0.7}], "piezas": [["cartel_pan", 0.3, 3.3, 9.14, 0, 9], ["portal", 4.5, 0, 9.0, 0, 0]]},
	"bar": {"nombre": "the vodka bar", "pieles": ["ladrillo", "revoque"], "rotulo": ["РЮМОЧНАЯ", "THE LAST SHOT · No singing before noon."],
		"pisos": [{"plano": ["DDDDDDDBBBB", "DDDDDDDBBBB", "DDDDDDDBBBB", "TTTTTTTTTTT", "TTTTTTTTTTT", "TTTTTTTTTTT", "TTTTTTTTTTT", "TTTTTTTTTTT", "TTTTTTTTTTT"],
			"cuartos": {"D": "trastienda", "B": "bano", "T": "bar"}, "puertas": ["5,8,s", "6,3,n", "9,3,n", "1,0,n"], "vidrieras": ["2,8,s", "8,8,s"]}],
		"tejados": [{"r": [0, 0, 11, 9], "y": 3.0, "tipo": "plano", "alto": 0.7}], "piezas": [["cartel_bar", 0.3, 3.3, 9.14, 0, 9], ["portal", 5.5, 0, 9.0, 0, 0]]},
	"comedor": {"nombre": "People's Canteen No. 7", "pieles": ["oficial", "revoque"], "rotulo": ["СТОЛОВАЯ № 7", "PEOPLE'S CANTEEN · Today: soup. Tomorrow: the same soup."],
		"pisos": [{"plano": ["CCCCCCCCDDDBBB", "CCCCCCCCDDDBBB", "CCCCCCCCDDDBBB", "CCCCCCCCDDDBBB", "SSSSSSSSSSSSSS", "SSSSSSSSSSSSSS", "SSSSSSSSSSSSSS", "SSSSSSSSSSSSSS", "SSSSSSSSSSSSSS", "SSSSSSSSSSSSSS"],
			"cuartos": {"C": "cocina_popular", "D": "trastienda", "B": "bano", "S": "comedor_popular"}, "puertas": ["6,9,s", "7,9,s", "2,4,n", "8,1,o", "12,4,n", "4,0,n"], "vidrieras": ["2,9,s", "11,9,s"]}],
		"hojas": {"6,9,s,0": "vidrio", "7,9,s,0": "vidrio"}, "tejados": [{"r": [0, 0, 14, 10], "y": 3.0, "tipo": "plano", "alto": 0.7}], "piezas": [["cartel_comedor", 0.3, 3.3, 10.14, 0, 9], ["portal", 7.0, 0, 10.0, 0, 0]]},
	"kiosco": {"nombre": "Kiosk No. 1", "pieles": ["tabla", "chapa"], "rotulo": ["КИОСК № 1", "Open from 9:00 to 9:05"],
		"pisos": [{"plano": ["KKKK", "KKKK", "KKKK", "KKKK"], "cuartos": {"K": "kiosco"}, "puertas": ["1,3,s"]}],
		"tejados": [{"r": [0, 0, 4, 4], "y": 3.0, "tipo": "plano", "alto": 0.5}], "piezas": [["cartel_kiosco", 0.3, 3.3, 4.14, 0, 9], ["portal", 1.5, 0, 4.0, 0, 0]]},
}

const APARATOS := {
	"supermercado": [["persiana", 11.0, 0.0, 14.14, 0, true], ["alarma", 13.4, 2.35, 14.13, 0, true], ["camara_marco", 9.5, 0.0, 4.09, 0, false], ["camara_puerta", 9.5, 0.0, 4.09, 0, false]],
	"farmacia": [["persiana_chica", 4.5, 0.0, 8.14, 0, true], ["alarma", 6.1, 2.35, 8.13, 0, true]],
	"panaderia": [["persiana_chica", 4.5, 0.0, 9.14, 0, true]],
	"bar": [["persiana_chica", 5.5, 0.0, 9.14, 0, true]],
	"comedor": [["persiana", 7.0, 0.0, 10.14, 0, true]],
	"kiosco": [["persiana_chica", 1.5, 0.0, 4.14, 0, true], ["mesa_plegable", 3.35, 0.0, 4.72, 0, true]],
	"tienda": [["persiana", 5.0, 0.0, 8.14, 0, true], ["alarma", 7.0, 2.35, 8.13, 0, true]],
}
## El puesto de desayuno, junto a la puerta: planta -> [[objeto, x, alto, z, cantidad]] (sobre la mesa de APARATOS).
const PUESTOS := {"kiosco": [["vodka", 3.12, 0.75, 4.64, 1], ["cafe", 3.38, 0.75, 4.8, 1], ["cigarrillos", 3.58, 0.75, 4.66, 6]]}
## Probabilidad de encontrar la persiana echada (las demás se abandonaron a medio cerrar).
const ECHADA := {"supermercado": 1.0, "farmacia": 0.75, "panaderia": 0.4, "bar": 0.35, "comedor": 0.5, "kiosco": 0.7, "tienda": 0.5}
const COLA := {"supermercado": [11.0, 15.5, -1.0, 0.0, 7], "panaderia": [4.5, 10.4, 1.0, 0.0, 3]}

## La avenida comercial: mismo formato que datos/barrios.gd
const AVENIDA := {"nombre": "Abundance Avenue", "frase": "Everything for the citizen. The citizen is still waiting.", "tam": Vector2(100, 70), "lejos": 300.0,
	"parcelas": [],
	"casas": [["farmacia", 12, 17, 0], ["supermercado", 39, 8, 0], ["comedor", 74, 15, 0], ["panaderia", 14, 43, 2], ["kiosco", 36, 43, 2], ["bar", 66, 43, 2]],
	"calles": [["asfalto", 9, 36, 91, 36, 7]],
	# Lo que dobla: [suelo, ancho, puntos]. Avenida, entrada y ruta son una sola red; la punta del oeste se pierde en el campo.
	"curvas": [["asfalto", 6, [54, 37, 54.4, 44, 54.6, 52, 52.8, 61, 50, 70, 50, 74]],
		["tierra", 5, [88, 36, 93, 37.2, 96, 41, 97, 48, 96, 58, 93, 67, 91.5, 75, 92, 83.5]], ["tierra", 5, [12, 36, 5, 36.4, -1, 38.6]], ["tierra", 1.5, [-1, 38.6, -6, 41.5, -9, 46]],
		["tierra", 4, [51, 73.5, 60, 72.6, 72, 73.4, 82, 72.4, 92, 73]], ["tierra", 3.4, [63.5, 7, 65.4, 15, 68.6, 24, 69, 32]],
		["tierra", 1.5, [51, 66, 41, 65.6, 32, 62, 27.4, 55, 27, 48, 29, 40.5]], ["tierra", 1.5, [49, 75, 38, 74.6, 27, 75, 17, 72, 14, 64]], ["tierra", 1.5, [55, 57, 62, 60, 71, 59.6, 79, 57, 86, 54, 96, 55]],
		["tierra", 1.5, [78.6, 41, 79.4, 47, 79, 57]], ["tierra", 1.5, [16.5, 24.6, 17.4, 28, 17, 32]], ["tierra", 1.5, [81, 25, 80.4, 28, 81, 32]], ["tierra", 1.5, [17, 28, 25, 28.6, 35, 27.6]], ["tierra", 1.5, [65, 27.6, 73, 28.6, 81, 27.6]]],
	"plazas": [[34, 23, 32, 9]],
	"salida": 50.0,
	"piezas": [["mosaico", 86, 43.4, 0], ["busto", 37, 27, 0], ["banco", 63, 25, 0], ["banco", 63, 29, 180], ["farola", 35.5, 31.4, 0], ["farola", 64.5, 31.4, 0], ["farola", 10, 31.4, 0], ["farola", 90, 31.4, 0], ["farola", 30, 40.6, 180], ["farola", 60, 40.6, 180],
		["tablon", 25, 27, 0], ["buzones", 71, 30, 0], ["fuente", 57.6, 27.4, 0], ["farola", 50.2, 52, 90], ["farola", 57.4, 60, -90], ["farola", 45.8, 71, 90]]}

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


## La avenida con sus curvas partidas en tramos cortos: el mismo pedido de calles rectas que usan los demás barrios.
static func avenida() -> Dictionary:
	var p := AVENIDA.duplicate(true)
	for q in AVENIDA["curvas"]:
		var c := Curve2D.new()
		var pts: Array[Vector2] = []
		for i in range(0, q[2].size(), 2):
			pts.append(Vector2(q[2][i], q[2][i + 1]))
		for i in pts.size():
			var t := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]) / 6.0
			c.add_point(pts[i], -t, t)
		var n := maxi(2, roundi(c.get_baked_length() / 2.5))
		for i in n:
			var a := c.sample_baked(c.get_baked_length() * i / n)
			var b := c.sample_baked(c.get_baked_length() * (i + 1) / n)
			p["calles"].append([q[0], a.x, a.y, b.x, b.y, q[1]])
	return p
