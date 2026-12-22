extends RefCounted
## OPCIONES PARA CREAR TU PERSONAJE (pantalla "Create your survivor", scripts/menus/crear_personaje.gd).
## Para añadir un color, copia una línea de la lista y cambia el código (#rrggbb).
## Para añadir un peinado, tiene que existir en scripts/3d/guido_caricatura.gd (función _peinado).
## Lo que eliges se guarda en Ajustes.personaje y en la partida guardada.

## Las filas de la pantalla, en orden: [clave, título que se ve, tipo]
##   tipo "opciones": se cambia con ◀ ▶ · "colores": muestras de color · "nombre": se escribe
const FILAS := [
	["nombre", "Name", "nombre"],
	["sexo", "Body", "opciones"],
	["complexion", "Build", "opciones"],
	["altura", "Height", "opciones"],
	["piel", "Skin tone", "colores"],
	["peinado", "Hairstyle", "opciones"],
	["pelo", "Hair colour", "colores"],
	["barba", "Facial hair", "opciones"],
	["gafas", "Glasses", "opciones"],
	["camiseta", "Shirt", "colores"],
	["estampa", "Shirt print", "opciones"],
	["pantalon", "Shorts", "colores"],
	["zapato", "Shoes", "colores"],
]

## Opciones de cada fila: [valor, texto que se ve]
const OPCIONES := {
	"sexo": [["hombre", "Man"], ["mujer", "Woman"]],
	"complexion": [["delgado", "Slim"], ["normal", "Average"], ["fuerte", "Strong"]],
	"altura": [[0.94, "Short"], [1.0, "Average"], [1.06, "Tall"]],
	"peinado": [["rizos", "Curly"], ["corto", "Short"], ["rapado", "Buzz cut"], ["calvo", "Bald"],
		["melena", "Long"], ["coleta", "Ponytail"], ["moño", "Bun"]],
	"barba": [["", "None"], ["bigote", "Moustache"], ["barba", "Beard"], ["perilla", "Goatee"]],
	"gafas": [[false, "No"], [true, "Yes"]],
	"estampa": [[false, "No"], [true, "Yes"]],
}

## Colores de cada fila
const COLORES := {
	"piel": ["#f3d0b4", "#e8b896", "#dba178", "#c58a62", "#a5704b", "#7d5236", "#5a3a25"],
	"pelo": ["#302321", "#1a1414", "#5a3826", "#8d5a34", "#c98e4f", "#e3c07a", "#9b8a7a", "#e8e4dc", "#a3342a"],
	"camiseta": ["#e0d1b3", "#f2f0ea", "#2f3036", "#8c2f2a", "#2f5a8c", "#3f6b3c", "#c9a33a", "#7a4c8c", "#d97a3a"],
	"pantalon": ["#424653", "#2a2b30", "#5c4a36", "#3d5a3a", "#2b3d5c", "#8a7d68", "#6b2f2f"],
	"zapato": ["#61534c", "#202022", "#e8e4dc", "#8c2f2a", "#2f5a8c", "#c9a33a"],
}

## Cómo empieza: Guzman Barbato
const INICIAL := {
	"nombre": "Guzman Barbato",
	"sexo": "hombre",
	"complexion": "normal",
	"altura": 1.0,
	"piel": "#dba178",
	"peinado": "rizos",
	"pelo": "#302321",
	"barba": "bigote",
	"gafas": true,
	"camiseta": "#e0d1b3",
	"estampa": true,
	"pantalon": "#424653",
	"zapato": "#61534c",
}


## Pasa lo elegido (colores como texto #rrggbb) al "aspecto" que entiende guido_caricatura.gd.
static func aspecto(eleccion: Dictionary) -> Dictionary:
	var e := INICIAL.duplicate()
	e.merge(eleccion, true)
	var a := {}
	for clave in e:
		var v = e[clave]
		if clave in COLORES:
			a[clave] = Color(String(v))
		elif clave != "nombre":
			a[clave] = v
	if a.get("sexo", "hombre") == "mujer":
		a["barba"] = ""
	a["hd"] = Ajustes.guido_hd  # el Guido nuevo (alta calidad), si está encendido
	return a
