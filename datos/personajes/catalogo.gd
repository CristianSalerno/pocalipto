class_name CatalogoPersonajes
extends RefCounted
## Todo lo que se puede elegir en un personaje: opciones por lugar (con su nombre en inglés) y colores.
## Una opción cuyo archivo todavía no existe NO se ofrece; aparece sola el día que se agrega el archivo.

const CUERPOS := "res://assets/personajes/cuerpos/"
const PIEZAS := "res://assets/personajes/piezas/"
const TEXTURAS := "res://assets/personajes/texturas/"

## lugar -> [[id, nombre en pantalla]...]. El id "" es "nada".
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
	"sombrero": [["", "None"], ["gorra", "Cap"], ["gorro", "Beanie"]],
	"torso": [["remera", "T-shirt"], ["musculosa", "Tank top"], ["camisa", "Shirt"]],
	"piernas": [["short", "Shorts"], ["jean", "Jeans"], ["jogging", "Sweatpants"]],
	"pies": [["zapatillas", "Sneakers"], ["botas", "Boots"]],
	"espalda": [["", "Nothing"], ["mochila", "Backpack"]],
}
## Nombres de los dibujos de la remera (los que no están aquí usan el nombre del archivo)
const ESTAMPAS := {"": "Plain", "critical": "Critical Miss"}

const LUGARES_COLOR := ["piel", "ojos", "color_pelo", "color_barba"]
## Lugares de ropa: cada uno puede tener hasta tres colores (color_, color2_, color3_)
const LUGARES_ROPA := ["torso", "piernas", "pies", "espalda", "sombrero", "lentes"]

const PIEL := ["#f3d0b4", "#e8b896", "#dba178", "#c58a62", "#a5704b", "#7d5236", "#5a3a25"]
const OJOS := ["#4d301a", "#2a1a10", "#7a5a2c", "#5b6e3a", "#3f6f8c", "#7e99a6", "#6b6f75"]
const PELO := ["#302321", "#1a1414", "#5a3826", "#8d5a34", "#c98e4f", "#e3c07a", "#9b8a7a", "#e8e4dc", "#a3342a", "#4f7a4a"]
const ROPA := {
	"torso": ["#e0d1b3", "#f2f0ea", "#2f3036", "#8c2f2a", "#2f5a8c", "#3f6b3c", "#c9a33a", "#7a4c8c", "#d97a3a", "#d98a9c"],
	"piernas": ["#424653", "#2a2b30", "#5c4a36", "#3d5a3a", "#2b3d5c", "#8a7d68", "#6b2f2f", "#8f98a3"],
	"pies": ["#61534c", "#202022", "#e8e4dc", "#8c2f2a", "#2f5a8c", "#c9a33a"],
	"espalda": ["#4a5a3c", "#2f3036", "#8c2f2a", "#2f5a8c", "#8a6a42", "#7a4c8c"],
	"sombrero": ["#8c2f2a", "#2f3036", "#2f5a8c", "#3f6b3c", "#c9a33a", "#e0d1b3", "#d97a3a"],
	"lentes": ["#1a1a1c", "#5a3826", "#8c2f2a", "#8f98a3", "#c9a33a"],
}


## ¿Existe el archivo de esta opción? (la ropa tiene un archivo por cuerpo)
static func hay(lugar: String, id: String, cuerpo := "neutro") -> bool:
	if id == "":
		return true
	match lugar:
		"cuerpo": return ResourceLoader.exists(CUERPOS + id + ".res")
		"cara": return true   # todas las caras vienen dentro de cada cuerpo
		"estampa": return ResourceLoader.exists(TEXTURAS + "estampa_%s.webp" % id)
		"torso", "piernas", "pies", "espalda": return ResourceLoader.exists(PIEZAS + "%s_%s_%s.res" % [lugar, id, cuerpo])
	return ResourceLoader.exists(PIEZAS + "%s_%s.res" % [lugar, id])


## Los ids que se pueden elegir hoy en este lugar. Puede estar vacío si todavía no hay piezas.
static func ids(lugar: String, cuerpo := "neutro") -> Array[String]:
	var s: Array[String] = []
	if lugar == "estampa":
		return estampas()
	for o in OPCIONES[lugar]:
		if hay(lugar, o[0], cuerpo):
			s.append(o[0])
	return s


## Los dibujos de remera que haya en la carpeta de texturas ("" = lisa).
static func estampas() -> Array[String]:
	var s: Array[String] = [""]
	for a in ResourceLoader.list_directory(TEXTURAS):
		if a.begins_with("estampa_") and a.get_extension() == "webp":
			s.append(a.trim_prefix("estampa_").get_basename())
	return s


static func nombre(lugar: String, id: String) -> String:
	if lugar == "estampa":
		return ESTAMPAS.get(id, id.capitalize())
	for o in OPCIONES[lugar]:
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
