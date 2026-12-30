class_name CatalogoPersonajes
extends RefCounted
## Todo lo que se puede elegir en un personaje: opciones por lugar (con su nombre en inglés) y colores.
## Una opción cuyo archivo todavía no existe NO se ofrece; aparece sola el día que se agrega el archivo.

const CUERPOS := "res://assets/personajes/cuerpos/"
const PIEZAS := "res://assets/personajes/piezas/"
const TEXTURAS := "res://assets/personajes/texturas/"

## lugar -> [[id, nombre en pantalla]...]. El id "" es "nada".
static var _tatuajes: Array[String] = []
static var _estampas: Array[String] = []

const OPCIONES := {
	"cuerpo": [["neutro", "Average Joe"], ["gordo", "Big Guy"], ["flaco", "Beanpole"], ["enano", "Short King"],
		["gorda", "Big Mama"], ["flaca", "Twiggy"]],
	"cara": [["comun", "Forgettable"], ["redonda", "Moon Face"], ["huesuda", "Bony"], ["pera", "Pear"],
		["caballo", "Horse"], ["frentudo", "Fivehead"]],
	"pelo": [["", "Bald"], ["rapado", "Buzz cut"], ["corto", "Mom's haircut"], ["rulos", "Curls"],
		["melena", "Metal mane"], ["coleta", "Ponytail"], ["costados", "Just the sides"]],
	"cejas": [["finas", "Thin"], ["gruesas", "Bushy"], ["unicejo", "Unibrow"]],
	"barba": [["", "None"], ["bigote", "Mustache"], ["barba", "Full beard"], ["chiva", "Goatee"]],
	"lentes": [["", "None"], ["redondos", "Round"], ["cuadrados", "Square"]],
	"sombrero": [["", "None"], ["gorra", "Cap"], ["gorro", "Beanie"],
		["ushanka", "Ushanka"], ["ushanka_abajo", "Ushanka, flaps down"], ["pasamontanas", "Balaclava"]],
	"torso": [["remera", "T-shirt"], ["musculosa", "Tank top"], ["camisa", "Shirt"],
		["telogreika", "Telogreika"], ["tapado", "Long coat"], ["piel", "Moth-eaten fur"], ["deportiva", "Two-stripe jacket"]],
	"piernas": [["short", "Shorts"], ["jean", "Jeans"], ["jogging", "Sweatpants"], ["acolchado", "Quilted pants"]],
	"pies": [["zapatillas", "Sneakers"], ["botas", "Boots"], ["valenki", "Felt boots"], ["ojotas", "Socks and slides"]],
	"cuello": [["", "Nothing"], ["bufanda", "Scarf"]],
	"manos": [["", "Bare"], ["guantes", "Gloves"], ["mitones", "Fingerless"]],
	"espalda": [["", "Nothing"], ["mochila", "Backpack"]],
	# Dibujo de la tela (lo pinta el sombreador, sirve para cualquier prenda). "" = el que trae la prenda.
	"dibujo_torso": DIBUJOS_TELA,
	"dibujo_piernas": DIBUJOS_TELA,
	# Rasgos: deforman la cara elegida (ver RasgosCara)
	"nariz": [["", "Regular"], ["papa", "Potato"], ["larga", "Long"], ["ganchuda", "Hooked"], ["chata", "Flat"], ["torcida", "Broken twice"]],
	"orejas": [["", "Regular"], ["grandes", "Big"], ["voladoras", "Satellite dishes"], ["chicas", "Tiny"]],
	"menton": [["", "Regular"], ["hundido", "Missing"], ["largo", "Long"], ["ancho", "Wide"]],
	"boca": [["", "Regular"], ["carnosa", "Fat lips"], ["finita", "Thin"], ["torcida", "Crooked"], ["trompa", "Pouting"]],
	"forma_ojos": [["", "Regular"], ["juntos", "Too close"], ["separados", "Too far"], ["saltones", "Bulging"], ["caidos", "Droopy"]],
	"cachetes": [["", "Regular"], ["inflados", "Hamster"], ["hundidos", "Hollow"]],
	"marca": [["", "Clean"], ["pecas", "Freckles"], ["lunares", "Moles"], ["cicatriz", "Scar"], ["nariz_roja", "Red nose"],
		["ojeras", "Eye bags"], ["granos", "Pimples"]],
	"lugar_tatuaje": [["antebrazo_izq", "Left forearm"], ["antebrazo_der", "Right forearm"], ["hombro_izq", "Left shoulder"],
		["hombro_der", "Right shoulder"], ["pierna_izq", "Left calf"], ["pierna_der", "Right calf"], ["cachete", "Cheek"], ["frente", "Forehead"]],
}
## Equipo que se encuentra en el mundo (datos/objetos_extra/equipo.gd). Va aparte de OPCIONES a propósito: no se elige al
## crear el personaje y no cambia a la gente que sale al azar con cada semilla.
const EQUIPO := {
	"espalda": ["avoska", "pionero", "cartero", "veshmeshok", "militar", "liquidador", "nuclear"],
	"pecho": ["diarios", "alfombra", "cartel", "miliciano"],
	"cintura": ["conscripto", "herramientas", "canana"],
	"sombrero": ["obrero", "casco_acero", "motociclista", "olla", "colador", "nuclear"],
	# el traje para entrar a la planta (datos/traje_nuclear.gd): blanco, una pieza por lugar
	"torso": ["nuclear"], "piernas": ["nuclear"], "pies": ["nuclear"], "manos": ["nuclear"],
}
## Ropa y pelo de la gente de las aldeas (datos/aldeas.gd). También aparte de OPCIONES: solo la llevan ellos, y no cambia a
## la gente que sale al azar. Lo del pecho y la espalda se cuelga como el equipo (scripts/3d/equipo/equipo_puesto.gd).
const ALDEAS := {
	"pelo": ["mullet", "mullet_largo", "melena_larga", "flequillo_largo", "flequillo_corto", "parado"],
	"sombrero": ["vaquero", "vincha", "mono", "auriculares", "boina_estrella"],
	"lentes": ["espejo", "aros"],
	"pecho": ["chaleco_bandera", "chaleco_bertha", "chaleco_caza", "delantal_wholestock", "delantal_parrilla", "pechera", "delantal_latte", "correas_bombo"],
	"espalda": ["garrafas"],
	"marca": ["maquillaje"],
	"dibujo_torso": ["arcoiris"],
}
const DIBUJOS_TELA := [["", "Original"], ["liso", "Plain"], ["rayas", "Stripes"], ["rayas_v", "Pinstripes"], ["cuadros", "Checks"],
	["camuflado", "Camo"], ["dos_tonos", "Two-tone"], ["batik", "Tie-dye"], ["lunares", "Polka dots"]]
## Los rasgos que deforman la cara, en el orden en que se escriben en su nombre ("redonda~102030")
const RASGOS_CARA := ["nariz", "orejas", "menton", "boca", "forma_ojos", "cachetes"]
## Cada imagen de esta carpeta es un tatuaje. Para sumar uno alcanza con dejar un PNG cuadrado y transparente.
const TATUAJES := "res://assets/personajes/tatuajes/"
const NOMBRES_TATUAJES := {"": "None", "mama": "MOM (sort of)", "beso": "True love", "no_regerts": "No Regerts", "leon": "Lion?",
	"ancla": "Anchor", "alambre": "Barbed wire", "retrato": "My son", "delfin": "Dolphin", "sopa": "Soup"}
## Nombres de los dibujos de la remera (los que no están aquí usan el nombre del archivo)
const ESTAMPAS := {"": "Plain", "critical": "Critical Miss", "siestas": "I love naps", "papa": "Okayest dad",
	"abs": "404 abs", "pausa": "Paused my game", "equipo": "Team building", "abrazos": "Free hugs", "apenas": "Barely surviving", "gato": "Cat"}

const LUGARES_COLOR := ["piel", "ojos", "color_pelo", "color_barba"]
## Lugares de ropa: cada uno puede tener hasta tres colores (color_, color2_, color3_)
const LUGARES_ROPA := ["torso", "piernas", "pies", "espalda", "sombrero", "lentes", "cuello", "manos"]

const PIEL := ["#f3d0b4", "#e8b896", "#dba178", "#c58a62", "#a5704b", "#7d5236", "#5a3a25"]
const OJOS := ["#4d301a", "#2a1a10", "#7a5a2c", "#5b6e3a", "#3f6f8c", "#7e99a6", "#6b6f75"]
const PELO := ["#302321", "#1a1414", "#5a3826", "#8d5a34", "#c98e4f", "#e3c07a", "#9b8a7a", "#e8e4dc", "#a3342a", "#4f7a4a"]
const ROPA := {
	"torso": ["#e0d1b3", "#f2f0ea", "#2f3036", "#8c2f2a", "#2f5a8c", "#3f6b3c", "#c9a33a", "#7a4c8c", "#d97a3a", "#d98a9c",
		"#5fa39a", "#8fb8d9", "#b8c94a", "#5a2338", "#1f3a4a", "#e8c79a", "#a34a7a", "#6f7a80", "#9ccfb0", "#c4532f"],
	"piernas": ["#424653", "#2a2b30", "#5c4a36", "#3d5a3a", "#2b3d5c", "#8a7d68", "#6b2f2f", "#8f98a3",
		"#c2b08a", "#6a86a8", "#4a3a5c", "#a8522f", "#1f4a4a", "#d8d4ca"],
	"pies": ["#61534c", "#202022", "#e8e4dc", "#8c2f2a", "#2f5a8c", "#c9a33a", "#3f6b3c", "#d98a9c", "#d97a3a", "#8f98a3"],
	"espalda": ["#4a5a3c", "#2f3036", "#8c2f2a", "#2f5a8c", "#8a6a42", "#7a4c8c"],
	"sombrero": ["#8c2f2a", "#2f3036", "#2f5a8c", "#3f6b3c", "#c9a33a", "#e0d1b3", "#d97a3a"],
	"lentes": ["#1a1a1c", "#5a3826", "#8c2f2a", "#8f98a3", "#c9a33a"],
	"cuello": ["#a8261c", "#e6d9b8", "#5f7a63", "#c98f2b", "#2f3036", "#3d5a78", "#7a4426", "#8d8a82"],
	"manos": ["#2f3036", "#5a4030", "#a8261c", "#5f6142", "#8d8a82", "#3d5a78"],
}
## Ropa de invierno: con qué colores sale al azar (los de una remera no le quedan a una telogreika)
const ROPA_INVIERNO := {
	"torso_telogreika": ["#5f6142", "#4a4e3a", "#54565c", "#3c4658", "#6b5a40", "#7a4426"],
	"torso_tapado": ["#4a4b50", "#5a4a3a", "#3a3f4c", "#6e6657", "#4c3532", "#2f3036"],
	"torso_piel": ["#6b4f37", "#4a3a30", "#8a7358", "#3a3634", "#7d5a3e"],
	"torso_deportiva": ["#27406b", "#a8261c", "#2f5a44", "#2b2c30", "#6b2a4a", "#c98f2b"],
	"piernas_acolchado": ["#5a5b3e", "#44464c", "#4e4438", "#3a4252"],
	"pies_valenki": ["#6f6a62", "#4d4a47", "#8a8172", "#3a3836"],
	"pies_ojotas": ["#d8d4c8", "#c9c2ae", "#8d8a82"],
	"sombrero_ushanka": ["#4d4b3c", "#4a4b50", "#5a3f2e", "#2f3036", "#5f6142"],
	"sombrero_ushanka_abajo": ["#4d4b3c", "#4a4b50", "#5a3f2e", "#2f3036", "#5f6142"],
	"sombrero_pasamontanas": ["#2b2b2e", "#4a4e3a", "#5a2a26", "#3c4658"],
}


## ¿Existe el archivo de esta opción? (la ropa tiene un archivo por cuerpo)
## Si esa opción existe en ese lugar, sea ropa del armario o equipo del mundo
static func vale(lugar: String, id: String) -> bool:
	return OPCIONES.get(lugar, [["", ""]]).any(func(o): return o[0] == id) or id in EQUIPO.get(lugar, []) or id in ALDEAS.get(lugar, [])


## Si eso se cuelga aparte del cuerpo, con su propia malla (equipo del mundo o ropa de aldea)
static func colgable(lugar: String, id: String) -> bool:
	return lugar in ["pecho", "cintura", "espalda"] and (id in EQUIPO.get(lugar, []) or id in ALDEAS.get(lugar, []))


static func hay(lugar: String, id: String, cuerpo := "neutro") -> bool:
	if id == "":
		return true
	match lugar:
		"cuerpo": return ResourceLoader.exists(CUERPOS + id + ".res")
		"nariz", "orejas", "menton", "boca", "forma_ojos", "cachetes", "marca", "dibujo_torso", "dibujo_piernas", "lugar_tatuaje": return true
		"tatuaje": return id in tatuajes()
		"cara": return true   # todas las caras vienen dentro de cada cuerpo
		"estampa": return ResourceLoader.exists(TEXTURAS + "estampa_%s.webp" % id)
		"manos": return true   # se hacen con la malla de la mano (scripts/3d/personajes/ropa_manos.gd)
		"torso", "piernas", "pies", "espalda", "cuello", "pecho", "cintura": return ResourceLoader.exists(PIEZAS + "%s_%s_%s.res" % [lugar, id, cuerpo])
	return ResourceLoader.exists(PIEZAS + "%s_%s.res" % [lugar, id])


## Los ids que se pueden elegir hoy en este lugar. Puede estar vacío si todavía no hay piezas.
static func ids(lugar: String, cuerpo := "neutro") -> Array[String]:
	var s: Array[String] = []
	if lugar == "estampa":
		return estampas()
	if lugar == "tatuaje":
		return tatuajes()
	for o in OPCIONES.get(lugar, [["", ""]]):  # (pecho y cintura son equipo del mundo: no están en el editor)
		if hay(lugar, o[0], cuerpo):
			s.append(o[0])
	return s


## Los dibujos de remera que haya en la carpeta de texturas ("" = lisa).
## Se mira una sola vez: listar la carpeta cuesta 10 ms y se pedía al crear la mitad de los infectados.
static func estampas() -> Array[String]:
	if _estampas.is_empty():
		_estampas.append("")
		for a in ResourceLoader.list_directory(TEXTURAS):
			if a.begins_with("estampa_") and a.get_extension() == "webp" and not a.begins_with("estampa_doble_"):  # (esas son de alguien)
				_estampas.append(a.trim_prefix("estampa_").get_basename())
	return _estampas


## Las estampas "doble_..." llevan el pecho (a la izquierda) y la espalda (a la derecha) en una sola imagen.
## caja = la del pecho que trae la prenda (remera y musculosa reparten igual la tela).
static func caja_estampa(id: String, caja: Array) -> Vector4:
	return Vector4(caja[0], caja[1], 0.748 if id.begins_with("doble_") else float(caja[2]), caja[3])


## Los tatuajes de la carpeta ("" = ninguno), por orden alfabético.
static func tatuajes() -> Array[String]:
	if _tatuajes.is_empty():
		for a in ResourceLoader.list_directory(TATUAJES):
			if a.get_extension() in ["png", "webp", "jpg", "svg"]:
				_tatuajes.append(a.get_basename())
		_tatuajes.sort()
		_tatuajes.push_front("")
	return _tatuajes


## Número de una opción en su lista (0 = la primera). Es lo que leen los sombreadores.
static func numero(lugar: String, id: String) -> int:
	for i in OPCIONES[lugar].size():
		if OPCIONES[lugar][i][0] == id:
			return i
	var propia: int = ALDEAS.get(lugar, []).find(id)   # las de las aldeas siguen la cuenta después de las de todos
	return OPCIONES[lugar].size() + propia if propia >= 0 else 0


static func nombre(lugar: String, id: String) -> String:
	if lugar == "estampa":
		return ESTAMPAS.get(id, id.capitalize())
	if lugar == "tatuaje":
		return NOMBRES_TATUAJES.get(id, id.capitalize())
	for o in OPCIONES.get(lugar, [["", ""]]):
		if o[0] == id:
			return o[1]
	return id.capitalize()


## La paleta de una clave de color de la receta: "piel", "color_torso", "color2_pies"...
static func paleta(clave: String) -> Array:
	match clave:
		"piel": return PIEL
		"ojos": return OJOS
		"color_pelo", "color_barba": return PELO
	return ROPA.get(clave.get_slice("_", 1), [])
