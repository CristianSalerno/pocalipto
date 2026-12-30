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
##   edificios      {"planta" (datos/plantas_aldeas.gd), "pos" (el centro del edificio), "giro": 0 la puerta mira al
##                  sur (Z+), 1 al este (X+), 2 al norte, 3 al oeste}: se levantan como las casas del barrio
##   vehiculos      (opcional) {"modelo" de datos/vehiculos.gd, "pos", "giro" en grados: 0 el frente al norte (Z-),
##                  90 al oeste, 180 al sur, 270 al este}: quedan estacionados, sanos y con algo de combustible
##   gente          mismo formato que datos/supervivientes.gd, y además:
##                    puesto (x, z desde el centro), escala (1 = normal)
##   perro          (opcional) {"nombre", "especie" de datos/animales.gd, "puesto", "frase"}: scripts/3d/aldea_perro.gd
##
## Los nombres de la gente no se pueden repetir con los de otra aldea ni con los de datos/supervivientes.gd.

const GUION := "res://scripts/3d/aldeano_3d.gd"

const LISTA := [
	{
		"id": "fort_mullet", "nombre": "Fort Mullet", "frase": "",
		"probabilidad": 0.6, "distancia": [700.0, 2200.0], "lado": 76.0,
		"piezas": [
			{"tipo": "hoguera", "pos": Vector2(0, 0)},
			{"tipo": "tronco", "pos": Vector2(0, 2.6), "giro": 0},
			{"tipo": "tronco", "pos": Vector2(-2.7, -0.2), "giro": 90},
			{"tipo": "tronco", "pos": Vector2(2.7, 0.2), "giro": 90},
			{"tipo": "mastil", "pos": Vector2(0, -7), "color": Color("#a3271f"), "color2": Color("#22396b")},
			{"tipo": "cartel", "pos": Vector2(0, 33), "giro": 0, "texto": "FORT MULLET"},
			{"tipo": "mesa", "pos": Vector2(7, 3), "giro": 20},
			{"tipo": "barril", "pos": Vector2(9, -3)},
			{"tipo": "barril", "pos": Vector2(9.8, -2.5)},
			{"tipo": "cajas", "pos": Vector2(-9, -2)},
			{"tipo": "neumaticos", "pos": Vector2(-16.5, 5)},
			{"tipo": "neumaticos", "pos": Vector2(-17.4, 5.6)},
			{"tipo": "carpa", "pos": Vector2(-7, 27), "giro": 35, "color": Color("#8a2f28")},
			{"tipo": "carpa", "pos": Vector2(9, 27), "giro": -30, "color": Color("#34507a")},
			{"tipo": "pieza", "modelo": "fm_torre", "pos": Vector2(-13, 27), "giro": 0, "radio": 2.2, "choques": [
				[Vector3(0.3, 4.6, 0.3), Vector3(-1.3, 2.3, -1.3)], [Vector3(0.3, 4.6, 0.3), Vector3(1.3, 2.3, -1.3)],
				[Vector3(0.3, 4.6, 0.3), Vector3(-1.3, 2.3, 1.3)], [Vector3(0.3, 4.6, 0.3), Vector3(1.3, 2.3, 1.3)]]},
			{"tipo": "pieza", "modelo": "fm_mastil", "pos": Vector2(27, -23), "radio": 1.5, "choques": [[Vector3(1.6, 13, 1.6), Vector3(0, 6.5, 0)]]},
			{"tipo": "pieza", "modelo": "fm_molino", "pos": Vector2(-20, -25), "radio": 2.5, "choques": [
				[Vector3(1.8, 7, 1.8), Vector3(0, 3.5, 0)], [Vector3(1.6, 1.6, 1.6), Vector3(1.9, 0.8, 0)]]},
			{"tipo": "pieza", "modelo": "fm_mesa_picnic", "pos": Vector2(12, 21), "giro": 90, "radio": 1.4, "choques": [[Vector3(2.0, 0.78, 1.8), Vector3(0, 0.39, 0)]]},
			{"tipo": "pieza", "modelo": "fm_mesa_picnic", "pos": Vector2(12, 13.5), "giro": 80, "radio": 1.4, "choques": [[Vector3(2.0, 0.78, 1.8), Vector3(0, 0.39, 0)]]},
			{"tipo": "valla", "pos": Vector2(-34, 33), "largo": 29},
			{"tipo": "valla", "pos": Vector2(5, 33), "largo": 29},
		],
		"edificios": [
			{"planta": "fm_rancho", "pos": Vector2(0, -23), "giro": 0},
			{"planta": "fm_garage", "pos": Vector2(-27, -4), "giro": 1},
			{"planta": "fm_wholestock", "pos": Vector2(27, -4), "giro": 3},
			{"planta": "fm_ahumadero", "pos": Vector2(23, 17), "giro": 3},
			{"planta": "fm_cabana", "pos": Vector2(-23, 17), "giro": 1},
			{"planta": "fm_radio", "pos": Vector2(18, -24), "giro": 0},
		],
		"vehiculos": [
			{"modelo": "fm_bertha", "pos": Vector2(-15.5, -11.5), "giro": 90},
			{"modelo": "fm_cupe", "pos": Vector2(-9.5, -15.0), "giro": 200},
			{"modelo": "fm_golf", "pos": Vector2(17.0, 4.5), "giro": 250},
			{"modelo": "fm_ahumadora", "pos": Vector2(16.0, 26.0), "giro": 20},
			{"modelo": "fm_buggy", "pos": Vector2(-14.0, 14.0), "giro": 235},
			{"modelo": "fm_micro", "pos": Vector2(27.0, -15.5), "giro": 90},
			{"modelo": "fm_cross", "pos": Vector2(5.5, 14.5), "giro": 300},
		],
		"perro": {"nombre": "Duke", "especie": "perro_duke", "puesto": Vector2(3.0, -9.0), "frase": "Woof."},
		"gente": [
			{"nombre": "Dwayne", "puesto": Vector2(1.5, -8.5), "sexo": "hombre",
				"ropa": Color("#f0ebe0"), "pantalon": Color("#3d5478"), "gafas": false,
				"presentacion": "Son, freedom ain't free, but the brisket is.",
				"lleva": {"pose": "cruzados", "boca": "cigarro"},
				"receta": {"agarre": "arma", "cuerpo": "gordo", "cara": "redonda", "pelo": "mullet", "cejas": "gruesas", "barba": "bigote", "sombrero": "vaquero",
					"torso": "camisa", "dibujo_torso": "liso", "espalda": "", "lentes": "", "estampa": "", "pecho": "chaleco_bandera", "cintura": "canana", "piernas": "jean", "pies": "botas",
					"nariz": "papa", "marca": "nariz_roja", "cachetes": "inflados", "menton": "ancho",
					"piel": Color("#dfa184"), "ojos": Color("#5b86a8"), "color_pelo": Color("#deb060"), "color_barba": Color("#edbf78"),
					"color_sombrero": Color("#ece6d8"), "color2_sombrero": Color("#a3231c"), "color3_sombrero": Color("#c79a3a"),
					"color_torso": Color("#ece6d8"), "color_piernas": Color("#3d5478"), "color_pies": Color("#6b4226")}},
			{"nombre": "Darlene", "puesto": Vector2(15.0, -2.0), "sexo": "mujer",
				"ropa": Color("#e58aa6"), "pantalon": Color("#4a648c"), "gafas": false,
				"presentacion": "Honey, we don't do queues here.",
				"lleva": {"pose": "megafono", "objeto": "megafono"},
				"receta": {"agarre": "megafono", "cuerpo": "gorda", "cara": "pera", "pelo": "melena_larga", "cejas": "finas", "sombrero": "mono",
					"torso": "camisa", "espalda": "", "lentes": "", "estampa": "", "dibujo_torso": "cuadros", "pecho": "delantal_wholestock", "piernas": "jean", "pies": "botas",
					"boca": "carnosa", "cachetes": "inflados", "nariz": "papa", "marca": "maquillaje",
					"piel": Color("#e8b094"), "ojos": Color("#5fa0b8"), "color_pelo": Color("#dba858"), "color_sombrero": Color("#e0508a"), "color2_sombrero": Color("#e0a92c"),
					"color_torso": Color("#e58aa6"), "color2_torso": Color("#f4ece6"), "color_piernas": Color("#4a648c"), "color_pies": Color("#d8638c")}},
			{"nombre": "Cody", "puesto": Vector2(-13.5, -1.0), "sexo": "hombre",
				"ropa": Color("#f0ebe0"), "pantalon": Color("#41597f"), "gafas": true,
				"presentacion": "If it fits, it ain't big enough.",
				"lleva": {"pose": "arma", "arma": "doscanos"},
				"receta": {"agarre": "arma", "cuerpo": "flaco", "cara": "huesuda", "pelo": "mullet", "cejas": "finas", "barba": "bigote", "sombrero": "gorra", "lentes": "espejo",
					"torso": "musculosa", "espalda": "", "estampa": "", "pecho": "chaleco_bertha", "piernas": "jean", "pies": "botas",
					"tatuaje": "no_regerts", "lugar_tatuaje": "hombro_izq", "menton": "largo", "cachetes": "hundidos",
					"piel": Color("#dba07c"), "ojos": Color("#6b5a3c"), "color_pelo": Color("#dbab5a"), "color_barba": Color("#edbf78"),
					"color_sombrero": Color("#b3261e"), "color2_sombrero": Color("#1d1d20"), "color_lentes": Color("#d9a637"),
					"color_torso": Color("#f0ebe0"), "color_piernas": Color("#41597f"), "color_pies": Color("#6b4226")}},
			{"nombre": "Brisket", "puesto": Vector2(13.5, 17.0), "sexo": "hombre", "escala": 1.12,
				"ropa": Color("#33333a"), "pantalon": Color("#3a4f72"), "gafas": false,
				"presentacion": "Low and slow, baby.",
				"lleva": {"pose": "arma", "objeto": "lanzallamas", "espalda": "manguera", "palma": Vector3(0.19, 1.03, -0.43), "giro": Vector3(-0.36, 1.2, 0), "apoyo": Vector3(0, 0.03, -0.2), "codo_izq": Vector3(1.0, -0.1, -0.5)},
				"receta": {"agarre": "arma", "cuerpo": "gordo", "cara": "pera", "pelo": "mullet_largo", "cejas": "gruesas", "barba": "barba", "sombrero": "vincha",
					"torso": "musculosa", "lentes": "", "estampa": "", "pecho": "delantal_parrilla", "espalda": "garrafas", "piernas": "jean", "pies": "botas",
					"tatuaje": "mama", "lugar_tatuaje": "hombro_der", "nariz": "chata", "forma_ojos": "caidos",
					"piel": Color("#d99a78"), "ojos": Color("#6b4a30"), "color_pelo": Color("#d8a552"), "color_barba": Color("#edbf78"),
					"color_sombrero": Color("#b3271e"), "color_torso": Color("#33333a"), "color_piernas": Color("#3a4f72"), "color_pies": Color("#3a2c24")}},
			{"nombre": "Rhonda", "puesto": Vector2(-10.5, 20.0), "sexo": "mujer",
				"ropa": Color("#6d7a45"), "pantalon": Color("#5d6641"), "gafas": false,
				"presentacion": "I seen you comin' since Tuesday.",
				"lleva": {"pose": "arma", "arma": "cerrojo", "mira": true, "boca": "pajita", "labios": Vector3(0.022, 1.58, -0.178)},
				"receta": {"agarre": "arma", "cuerpo": "flaca", "cara": "caballo", "pelo": "mullet_largo", "cejas": "finas", "sombrero": "gorra",
					"torso": "musculosa", "espalda": "", "lentes": "", "estampa": "", "pecho": "chaleco_caza", "piernas": "jogging", "dibujo_piernas": "camuflado", "pies": "botas",
					"marca": "ojeras", "orejas": "grandes", "boca": "finita", "forma_ojos": "saltones",
					"piel": Color("#e3ab8d"), "ojos": Color("#6fb4d6"), "color_pelo": Color("#d6a350"),
					"color_sombrero": Color("#5d6641"), "color2_sombrero": Color("#1f211c"), "color_torso": Color("#6d7a45"),
					"color_piernas": Color("#6b7349"), "color2_piernas": Color("#3c4429"), "color_pies": Color("#5e3c25")}},
			{"nombre": "Earl", "puesto": Vector2(16.0, -15.0), "sexo": "hombre",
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
