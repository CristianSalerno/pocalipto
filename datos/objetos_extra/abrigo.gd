extends RefCounted
## ROPA DE ABRIGO (MS-06, 23/12/2026). Se suma sola a datos/objetos.gd.
## La prenda se queda en la mochila (y pesa): "Wear" la pone y la saca (scripts/3d/invierno/ropero.gd).
##   prenda: [lugar, opción] de datos/personajes/catalogo.gd; luego: a qué opción pasa si se vuelve a usar
##   color_prenda: el de la tela ("" = el de fábrica)
## Cuánto abriga cada una: datos/invierno.gd. Iconos: tools/personajes/iconos_ropa.gd

static var LISTA := {
	"ushanka": {"nombre": "Earflapski Ushanka", "color": Color(0.30, 0.29, 0.24), "icono": "res://assets/objetos/ushanka.png",
		"modelo": "res://assets/invierno/ushanka.tscn", "peso": 0.4, "pila": 1, "modulo": "frio", "verbo": "Wear",
		"prenda": ["sombrero", "ushanka"], "color_prenda": "#4d4b3c", "luego": "ushanka_abajo"},
	"gorro_lana": {"nombre": "Warmish Beanie", "color": Color(0.48, 0.18, 0.16), "icono": "res://assets/objetos/gorro_lana.png",
		"modelo": "res://assets/invierno/gorro_lana.tscn", "peso": 0.15, "pila": 1, "modulo": "frio", "verbo": "Wear",
		"prenda": ["sombrero", "gorro"], "color_prenda": "#7a2f28"},
	"pasamontanas": {"nombre": "Nofaceski Balaclava", "color": Color(0.17, 0.17, 0.18), "icono": "res://assets/objetos/pasamontanas.png",
		"modelo": "res://assets/invierno/pasamontanas.tscn", "peso": 0.15, "pila": 1, "modulo": "frio", "verbo": "Wear",
		"prenda": ["sombrero", "pasamontanas"], "color_prenda": "#2b2b2e"},
	"telogreika": {"nombre": "Napski Padded Jacket", "color": Color(0.37, 0.38, 0.26), "icono": "res://assets/objetos/telogreika.png",
		"modelo": "res://assets/invierno/telogreika.tscn", "peso": 2.2, "pila": 1, "modulo": "frio", "verbo": "Wear",
		"prenda": ["torso", "telogreika"], "color_prenda": "#5f6142"},
	"tapado": {"nombre": "Loiterov Long Coat", "color": Color(0.35, 0.29, 0.23), "icono": "res://assets/objetos/tapado.png",
		"modelo": "res://assets/invierno/tapado.tscn", "peso": 3.0, "pila": 1, "modulo": "frio", "verbo": "Wear",
		"prenda": ["torso", "tapado"], "color_prenda": "#5a4a3a"},
	"tapado_piel": {"nombre": "Mothski Old Fur Coat", "color": Color(0.43, 0.29, 0.20), "icono": "res://assets/objetos/tapado_piel.png",
		"modelo": "res://assets/invierno/tapado_piel.tscn", "peso": 4.0, "pila": 1, "modulo": "frio", "verbo": "Wear",
		"prenda": ["torso", "piel"], "color_prenda": "#6b4f37"},
	"campera": {"nombre": "Squatski Track Jacket", "color": Color(0.15, 0.25, 0.42), "icono": "res://assets/objetos/campera.png",
		"modelo": "res://assets/invierno/campera.tscn", "peso": 0.8, "pila": 1, "modulo": "frio", "verbo": "Wear",
		"prenda": ["torso", "deportiva"], "color_prenda": "#27406b"},
	"bufanda": {"nombre": "Itchy Scarfski", "color": Color(0.66, 0.15, 0.11), "icono": "res://assets/objetos/bufanda.png",
		"modelo": "res://assets/invierno/bufanda.tscn", "peso": 0.25, "pila": 1, "modulo": "frio", "verbo": "Wear",
		"prenda": ["cuello", "bufanda"], "color_prenda": "#a8261c"},
	"guantes": {"nombre": "Itchy Wool Glovski", "color": Color(0.29, 0.31, 0.23), "icono": "res://assets/objetos/guantes.png",
		"modelo": "res://assets/invierno/guantes.tscn", "peso": 0.15, "pila": 1, "modulo": "frio", "verbo": "Wear",
		"prenda": ["manos", "guantes"], "color_prenda": "#4a4e3a"},
	"mitones": {"nombre": "Half-Finished Glovski", "color": Color(0.29, 0.29, 0.31), "icono": "res://assets/objetos/mitones.png",
		"modelo": "res://assets/invierno/mitones.tscn", "peso": 0.12, "pila": 1, "modulo": "frio", "verbo": "Wear",
		"prenda": ["manos", "mitones"], "color_prenda": "#4a4b50"},
	"valenki": {"nombre": "Stompski Felt Boots", "color": Color(0.44, 0.42, 0.38), "icono": "res://assets/objetos/valenki.png",
		"modelo": "res://assets/invierno/valenki.tscn", "peso": 1.6, "pila": 1, "modulo": "frio", "verbo": "Wear",
		"prenda": ["pies", "valenki"], "color_prenda": "#6f6a62"},
	"acolchado": {"nombre": "Quilted Pantski", "color": Color(0.27, 0.27, 0.30), "icono": "res://assets/objetos/acolchado.png",
		"modelo": "res://assets/invierno/acolchado.tscn", "peso": 1.4, "pila": 1, "modulo": "frio", "verbo": "Wear",
		"prenda": ["piernas", "acolchado"], "color_prenda": "#44464c"},
	"medias_ojotas": {"nombre": "Dontcare Socks & Sandals", "color": Color(0.85, 0.83, 0.78), "icono": "res://assets/objetos/medias_ojotas.png",
		"modelo": "res://assets/invierno/medias_ojotas.tscn", "peso": 0.4, "pila": 1, "modulo": "frio", "verbo": "Wear",
		"prenda": ["pies", "ojotas"], "color_prenda": "#d8d4c8"},
}
