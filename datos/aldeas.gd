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
##   perro          (opcional) {"nombre", "especie" de datos/animales.gd, "puesto", "frase"}: scripts/3d/aldea_perro.gd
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
		"perro": {"nombre": "Duke", "especie": "perro_duke", "puesto": Vector2(3.0, -5.2), "frase": "Woof."},
		"gente": [
			{"nombre": "Dwayne", "puesto": Vector2(1.5, -4.5), "sexo": "hombre",
				"ropa": Color("#f0ebe0"), "pantalon": Color("#3d5478"), "gafas": false,
				"presentacion": "Son, freedom ain't free, but the brisket is.",
				"lleva": {"pose": "cruzados", "boca": "cigarro"},
				"receta": {"agarre": "arma", "cuerpo": "gordo", "cara": "redonda", "pelo": "mullet", "cejas": "gruesas", "barba": "bigote", "sombrero": "vaquero",
					"torso": "camisa", "dibujo_torso": "liso", "espalda": "", "lentes": "", "estampa": "", "pecho": "chaleco_bandera", "cintura": "canana", "piernas": "jean", "pies": "botas",
					"nariz": "papa", "marca": "nariz_roja", "cachetes": "inflados", "menton": "ancho",
					"piel": Color("#dfa184"), "ojos": Color("#5b86a8"), "color_pelo": Color("#deb060"), "color_barba": Color("#edbf78"),
					"color_sombrero": Color("#ece6d8"), "color2_sombrero": Color("#a3231c"), "color3_sombrero": Color("#c79a3a"),
					"color_torso": Color("#ece6d8"), "color_piernas": Color("#3d5478"), "color_pies": Color("#6b4226")}},
			{"nombre": "Darlene", "puesto": Vector2(6.5, 5.0), "sexo": "mujer",
				"ropa": Color("#e58aa6"), "pantalon": Color("#4a648c"), "gafas": false,
				"presentacion": "Honey, we don't do queues here.",
				"lleva": {"pose": "megafono", "objeto": "megafono"},
				"receta": {"agarre": "megafono", "cuerpo": "gorda", "cara": "pera", "pelo": "melena_larga", "cejas": "finas", "sombrero": "mono",
					"torso": "camisa", "espalda": "", "lentes": "", "estampa": "", "dibujo_torso": "cuadros", "pecho": "delantal_wholestock", "piernas": "jean", "pies": "botas",
					"boca": "carnosa", "cachetes": "inflados", "nariz": "papa", "marca": "maquillaje",
					"piel": Color("#e8b094"), "ojos": Color("#5fa0b8"), "color_pelo": Color("#dba858"), "color_sombrero": Color("#e0508a"), "color2_sombrero": Color("#e0a92c"),
					"color_torso": Color("#e58aa6"), "color2_torso": Color("#f4ece6"), "color_piernas": Color("#4a648c"), "color_pies": Color("#d8638c")}},
			{"nombre": "Cody", "puesto": Vector2(-10.5, 4.5), "sexo": "hombre",
				"ropa": Color("#f0ebe0"), "pantalon": Color("#41597f"), "gafas": true,
				"presentacion": "If it fits, it ain't big enough.",
				"lleva": {"pose": "arma", "arma": "doscanos"},
				"receta": {"agarre": "arma", "cuerpo": "flaco", "cara": "huesuda", "pelo": "mullet", "cejas": "finas", "barba": "bigote", "sombrero": "gorra", "lentes": "espejo",
					"torso": "musculosa", "espalda": "", "estampa": "", "pecho": "chaleco_bertha", "piernas": "jean", "pies": "botas",
					"tatuaje": "no_regerts", "lugar_tatuaje": "hombro_izq", "menton": "largo", "cachetes": "hundidos",
					"piel": Color("#dba07c"), "ojos": Color("#6b5a3c"), "color_pelo": Color("#dbab5a"), "color_barba": Color("#edbf78"),
					"color_sombrero": Color("#b3261e"), "color2_sombrero": Color("#1d1d20"), "color_lentes": Color("#d9a637"),
					"color_torso": Color("#f0ebe0"), "color_piernas": Color("#41597f"), "color_pies": Color("#6b4226")}},
			{"nombre": "Brisket", "puesto": Vector2(10.5, -0.5), "sexo": "hombre", "escala": 1.12,
				"ropa": Color("#33333a"), "pantalon": Color("#3a4f72"), "gafas": false,
				"presentacion": "Low and slow, baby.",
				"lleva": {"pose": "arma", "objeto": "lanzallamas", "espalda": "manguera", "palma": Vector3(0.19, 1.03, -0.43), "giro": Vector3(-0.36, 1.2, 0), "apoyo": Vector3(0, 0.03, -0.2), "codo_izq": Vector3(1.0, -0.1, -0.5)},
				"receta": {"agarre": "arma", "cuerpo": "gordo", "cara": "pera", "pelo": "mullet_largo", "cejas": "gruesas", "barba": "barba", "sombrero": "vincha",
					"torso": "musculosa", "lentes": "", "estampa": "", "pecho": "delantal_parrilla", "espalda": "garrafas", "piernas": "jean", "pies": "botas",
					"tatuaje": "mama", "lugar_tatuaje": "hombro_der", "nariz": "chata", "forma_ojos": "caidos",
					"piel": Color("#d99a78"), "ojos": Color("#6b4a30"), "color_pelo": Color("#d8a552"), "color_barba": Color("#edbf78"),
					"color_sombrero": Color("#b3271e"), "color_torso": Color("#33333a"), "color_piernas": Color("#3a4f72"), "color_pies": Color("#3a2c24")}},
			{"nombre": "Rhonda", "puesto": Vector2(-4.5, 14.0), "sexo": "mujer",
				"ropa": Color("#6d7a45"), "pantalon": Color("#5d6641"), "gafas": false,
				"presentacion": "I seen you comin' since Tuesday.",
				"lleva": {"pose": "arma", "arma": "cerrojo", "mira": true, "boca": "pajita", "labios": Vector3(0.022, 1.58, -0.178)},
				"receta": {"agarre": "arma", "cuerpo": "flaca", "cara": "caballo", "pelo": "mullet_largo", "cejas": "finas", "sombrero": "gorra",
					"torso": "musculosa", "espalda": "", "lentes": "", "estampa": "", "pecho": "chaleco_caza", "piernas": "jogging", "dibujo_piernas": "camuflado", "pies": "botas",
					"marca": "ojeras", "orejas": "grandes", "boca": "finita", "forma_ojos": "saltones",
					"piel": Color("#e3ab8d"), "ojos": Color("#6fb4d6"), "color_pelo": Color("#d6a350"),
					"color_sombrero": Color("#5d6641"), "color2_sombrero": Color("#1f211c"), "color_torso": Color("#6d7a45"),
					"color_piernas": Color("#6b7349"), "color2_piernas": Color("#3c4429"), "color_pies": Color("#5e3c25")}},
			{"nombre": "Earl", "puesto": Vector2(-7.0, -4.5), "sexo": "hombre",
				"ropa": Color("#5c7a4c"), "pantalon": Color("#3f587f"), "gafas": true,
				"presentacion": "That's what they want ya to think.",
				"lleva": {"pose": "arma", "arma": "doscanos"},
				"receta": {"agarre": "arma", "cuerpo": "flaco", "cara": "huesuda", "pelo": "melena_larga", "cejas": "gruesas", "barba": "barba", "lentes": "redondos", "sombrero": "auriculares",
					"torso": "remera", "espalda": "", "estampa": "", "dibujo_torso": "cuadros", "pecho": "pechera", "piernas": "jean", "pies": "botas",
					"nariz": "larga", "marca": "nariz_roja", "cachetes": "hundidos", "orejas": "grandes",
					"piel": Color("#dca183"), "ojos": Color("#7390a0"), "color_pelo": Color("#e8e4da"), "color_barba": Color("#e8e4da"),
					"color_torso": Color("#3d5a34"), "color2_torso": Color("#1c3320"), "color_sombrero": Color("#26262a"), "color2_sombrero": Color("#b02a20"), "color3_sombrero": Color("#9a9a98"), "color_piernas": Color("#3f587f"), "color_pies": Color("#6b4226")}},
			{"nombre": "Skeeter", "puesto": Vector2(3.5, 11.5), "sexo": "hombre",
				"ropa": Color("#2fa39b"), "pantalon": Color("#5a78a6"), "gafas": true,
				"presentacion": "Hold my soda and watch this.",
				"lleva": {"pose": "arma", "arma": "asalto", "cargador": Color("#b3261e")},
				"receta": {"agarre": "arma", "cuerpo": "flaco", "cara": "huesuda", "pelo": "mullet_largo", "cejas": "finas", "barba": "", "lentes": "espejo",
					"torso": "musculosa", "espalda": "", "estampa": "doble_dallas", "piernas": "short", "pies": "zapatillas",
					"tatuaje": "beso", "lugar_tatuaje": "pierna_izq", "marca": "granos", "orejas": "voladoras", "menton": "hundido",
					"piel": Color("#e2a983"), "ojos": Color("#6b5a3c"), "color_pelo": Color("#d8a24c"), "color_lentes": Color("#e85fa8"),
					"color_torso": Color("#2fa39b"), "color_piernas": Color("#5a78a6"), "color_pies": Color("#c0302a"), "color2_pies": Color("#f0ebe0")}},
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
