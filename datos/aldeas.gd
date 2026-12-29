extends RefCounted
## LAS ALDEAS (AL-01): pueblos chicos con gente propia que aparecen al azar en el campo.
## Una aldea nueva = una entrada más en LISTA (y las piezas nuevas que necesite). Guía: ALDEAS.md.
##
## Cada aldea:
##   id, nombre     (el nombre sale en el mapa cuando la encuentras)
##   frase          subtítulo del cartel al llegar ("" = sin subtítulo)
##   probabilidad   0 a 1: en cuántas partidas existe
##   distancia      [mínima, máxima] desde el barrio, en metros
##   lado           metros de lado del terreno (cuadrado, se aplana y queda sin árboles)
##   piezas         lo que hay puesto: {"tipo", "pos" (x, z desde el centro), "giro" en grados, ...}
##                  Los tipos están en scripts/3d/aldea_3d.gd (_poner_pieza).
##   gente          mismo formato que datos/supervivientes.gd, y además:
##                    puesto (x, z desde el centro), escala (1 = normal)
##
## Los nombres de la gente no se pueden repetir con los de otra aldea ni con los de datos/supervivientes.gd.

const GUION := "res://scripts/3d/aldeano_3d.gd"

const LISTA := [
	{
		"id": "fort_mullet", "nombre": "Fort Mullet", "frase": "",
		"probabilidad": 0.6, "distancia": [700.0, 2200.0], "lado": 64.0,
		"piezas": [
			{"tipo": "hoguera", "pos": Vector2(0, 0)},
			{"tipo": "tronco", "pos": Vector2(0, 2.6), "giro": 0},
			{"tipo": "tronco", "pos": Vector2(-2.7, -0.2), "giro": 90},
			{"tipo": "tronco", "pos": Vector2(2.7, 0.2), "giro": 90},
			{"tipo": "carpa", "pos": Vector2(-11, -9), "giro": 35, "color": Color("#8a2f28")},
			{"tipo": "carpa", "pos": Vector2(-4, -13), "giro": 8, "color": Color("#c9b48a")},
			{"tipo": "carpa", "pos": Vector2(5, -13), "giro": -10, "color": Color("#34507a")},
			{"tipo": "carpa", "pos": Vector2(12, -8), "giro": -40, "color": Color("#6f7350")},
			{"tipo": "mastil", "pos": Vector2(0, -7), "color": Color("#a3271f"), "color2": Color("#22396b")},
			{"tipo": "cartel", "pos": Vector2(0, 17), "giro": 0, "texto": "FORT MULLET"},
			{"tipo": "mesa", "pos": Vector2(7, 3), "giro": 20},
			{"tipo": "barril", "pos": Vector2(9, -3)},
			{"tipo": "barril", "pos": Vector2(9.8, -2.5)},
			{"tipo": "cajas", "pos": Vector2(-9, -2)},
			{"tipo": "neumaticos", "pos": Vector2(-12, 3)},
			{"tipo": "neumaticos", "pos": Vector2(-12.9, 3.6)},
			{"tipo": "valla", "pos": Vector2(-16, 17), "largo": 11},
			{"tipo": "valla", "pos": Vector2(5, 17), "largo": 11},
		],
		"gente": [
			{"nombre": "Dwayne", "puesto": Vector2(1.5, -4.5), "sexo": "hombre",
				"ropa": Color("#f0ebe0"), "pantalon": Color("#3d5478"), "gafas": false,
				"presentacion": "Son, freedom ain't free, but the brisket is.",
				"receta": {"cuerpo": "gordo", "cara": "redonda", "pelo": "melena", "barba": "bigote", "torso": "camisa", "piernas": "jean", "pies": "botas",
					"nariz": "papa", "marca": "nariz_roja", "color_pelo": Color("#d8b25a"), "color_barba": Color("#d8b25a"), "color_torso": Color("#f0ebe0")}},
			{"nombre": "Darlene", "puesto": Vector2(6.5, 5.0), "sexo": "mujer",
				"ropa": Color("#e58aa6"), "pantalon": Color("#4a648c"), "gafas": false,
				"presentacion": "Honey, we don't do queues here.",
				"receta": {"cuerpo": "gorda", "cara": "redonda", "pelo": "melena", "torso": "camisa", "piernas": "jean", "pies": "botas",
					"color_pelo": Color("#e0bd62"), "dibujo_torso": "cuadros", "color_torso": Color("#e58aa6"), "color2_torso": Color("#f4ece6")}},
			{"nombre": "Cody", "puesto": Vector2(-10.5, 4.5), "sexo": "hombre",
				"ropa": Color("#f0ebe0"), "pantalon": Color("#41597f"), "gafas": true,
				"presentacion": "If it fits, it ain't big enough.",
				"receta": {"cuerpo": "flaco", "cara": "huesuda", "pelo": "melena", "barba": "bigote", "torso": "musculosa", "piernas": "jean", "pies": "botas",
					"sombrero": "gorra", "color_sombrero": Color("#b3261e"), "color_pelo": Color("#cfa550"), "color_barba": Color("#cfa550"), "color_torso": Color("#f0ebe0")}},
			{"nombre": "Brisket", "puesto": Vector2(10.5, -0.5), "sexo": "hombre", "escala": 1.12,
				"ropa": Color("#33333a"), "pantalon": Color("#3a4f72"), "gafas": false,
				"presentacion": "Low and slow, baby.",
				"receta": {"cuerpo": "gordo", "cara": "pera", "pelo": "melena", "barba": "barba", "torso": "musculosa", "piernas": "jean", "pies": "botas",
					"color_pelo": Color("#cda14c"), "color_barba": Color("#cda14c"), "color_torso": Color("#33333a")}},
			{"nombre": "Rhonda", "puesto": Vector2(-4.5, 14.0), "sexo": "mujer",
				"ropa": Color("#6d7a45"), "pantalon": Color("#5d6641"), "gafas": false,
				"presentacion": "I seen you comin' since Tuesday.",
				"receta": {"cuerpo": "flaca", "cara": "huesuda", "pelo": "melena", "torso": "musculosa", "piernas": "jogging", "pies": "botas",
					"sombrero": "gorra", "color_sombrero": Color("#5d6641"), "color_pelo": Color("#d9b45c"), "color_torso": Color("#6d7a45"), "dibujo_piernas": "camuflado", "color_piernas": Color("#6b7349"), "color2_piernas": Color("#3c4429")}},
			{"nombre": "Earl", "puesto": Vector2(-7.0, -4.5), "sexo": "hombre",
				"ropa": Color("#5c7a4c"), "pantalon": Color("#3f587f"), "gafas": true,
				"presentacion": "That's what they want ya to think.",
				"receta": {"cuerpo": "flaco", "cara": "huesuda", "pelo": "melena", "barba": "barba", "lentes": "redondos", "torso": "remera", "piernas": "jean", "pies": "botas",
					"marca": "nariz_roja", "nariz": "larga", "color_pelo": Color("#e8e4da"), "color_barba": Color("#e8e4da"), "dibujo_torso": "cuadros", "color_torso": Color("#5c7a4c"), "color2_torso": Color("#d8d3b8")}},
			{"nombre": "Skeeter", "puesto": Vector2(3.5, 11.5), "sexo": "hombre",
				"ropa": Color("#2fa39b"), "pantalon": Color("#5a78a6"), "gafas": true,
				"presentacion": "Hold my soda and watch this.",
				"receta": {"cuerpo": "flaco", "cara": "caballo", "pelo": "melena", "barba": "chiva", "torso": "musculosa", "piernas": "short", "pies": "zapatillas",
					"color_pelo": Color("#d9b154"), "color_barba": Color("#b98d45"), "color_torso": Color("#2fa39b"), "color_pies": Color("#c0302a")}},
		],
	},
	preload("res://datos/aldea_villa_consigna.gd").ALDEA,
]

static var _gente: Array = []


static func de(id: String) -> Dictionary:
	for a in LISTA:
		if a["id"] == id:
			return a
	return {}


## La gente de todas las aldeas, lista para sumarse a la de datos/supervivientes.gd.
static func gente() -> Array:
	if _gente.is_empty():
		for a in LISTA:
			for g in a["gente"]:
				var p: Dictionary = g.duplicate()
				p["aldea"] = a["id"]
				p["guion"] = p.get("guion", GUION)
				p["caracter"] = p.get("caracter", "desconfiado")
				p["frases"] = p.get("frases", [])
				_gente.append(p)
	return _gente
