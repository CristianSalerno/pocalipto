extends RefCounted
## LAS PIEZAS DEL TRAJE PARA LA PLANTA (30/12/2026). Se suman solas a datos/objetos.gd.
## La séptima pieza es el dosímetro de siempre ("contador", en datos/objetos_extra/planta.gd). La lista: datos/traje_nuclear.gd.

const AMARILLO := Color(0.98, 0.82, 0.05)
const BLANCO := Color(0.92, 0.93, 0.90)

static var LISTA := {
	"capucha_nuclear": {"nombre": "Plant Suit Hood", "color": BLANCO, "icono": "res://assets/objetos/capucha_nuclear.png",
		"modelo": "res://assets/invierno/capucha_nuclear.tscn", "peso": 1.2, "pila": 1, "modulo": "frio", "verbo": "Wear",
		"prenda": ["sombrero", "nuclear"], "color_prenda": ""},
	"chaqueta_nuclear": {"nombre": "Plant Suit Jacket", "color": BLANCO, "icono": "res://assets/objetos/chaqueta_nuclear.png",
		"modelo": "res://assets/invierno/chaqueta_nuclear.tscn", "peso": 2.5, "pila": 1, "modulo": "frio", "verbo": "Wear",
		"prenda": ["torso", "nuclear"], "color_prenda": ""},
	"pantalon_nuclear": {"nombre": "Plant Suit Trousers", "color": BLANCO, "icono": "res://assets/objetos/pantalon_nuclear.png",
		"modelo": "res://assets/invierno/pantalon_nuclear.tscn", "peso": 1.8, "pila": 1, "modulo": "frio", "verbo": "Wear",
		"prenda": ["piernas", "nuclear"], "color_prenda": ""},
	"guantes_nucleares": {"nombre": "Plant Suit Gloves", "color": AMARILLO, "icono": "res://assets/objetos/guantes_nucleares.png",
		"modelo": "res://assets/invierno/guantes_nucleares.tscn", "peso": 0.4, "pila": 1, "modulo": "frio", "verbo": "Wear",
		"prenda": ["manos", "nuclear"], "color_prenda": ""},
	"botas_nucleares": {"nombre": "Plant Suit Boots", "color": AMARILLO, "icono": "res://assets/objetos/botas_nucleares.png",
		"modelo": "res://assets/invierno/botas_nucleares.tscn", "peso": 1.6, "pila": 1, "modulo": "frio", "verbo": "Wear",
		"prenda": ["pies", "nuclear"], "color_prenda": ""},
	"tanque_aire": {"nombre": "Plant Air Tank", "color": AMARILLO, "icono": "res://assets/objetos/tanque_aire.png",
		"modelo": "res://assets/equipo/tanque_aire.tscn", "peso": 4.0, "pila": 1, "modulo": "equipo", "verbo": "Wear",
		"prenda": ["espalda", "nuclear"], "color_prenda": "", "equipo": {"kilos": 42.0, "huecos": 20, "suena": "chapa",
			"frase": "Certified air. Bottled before the certificate.", "pero": "Clanks, and glows in every photograph"}},
}
