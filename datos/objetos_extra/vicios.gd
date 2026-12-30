extends RefCounted
## VICIOS (MS-08, 23/12/2026). Se suma sola a datos/objetos.gd. Sátira para adultos: quitan el miedo y pasan factura.
## Qué hacen: scripts/modulos/vicios.gd. Modelos: _referencias/blender/vicios/objetos.py

static var LISTA := {
	"cigarrillos": {"nombre": "Smokebreak Cigarettes", "color": Color(0.561, 0.69, 0.71), "icono": "res://assets/objetos/cigarrillos.png",
		"modelo": "res://assets/vicios/cigarrillos.tscn", "peso": 0.01, "pila": 20, "modulo": "vicios", "verbo": "Smoke",
		"categorias": ["desayuno"], "en_muebles": {"oficina": [0.14, 1, 4], "mesada": [0.08, 1, 3], "alacena": [0.05, 1, 3]}},
	"vodka": {"nombre": "Blackoutski Vodka", "color": Color(0.659, 0.149, 0.11), "icono": "res://assets/objetos/vodka.png",
		"modelo": "res://assets/vicios/vodka.tscn", "peso": 0.8, "pila": 3, "modulo": "vicios", "verbo": "Drink",
		"categorias": ["desayuno"], "en_muebles": {"alacena": [0.09, 1, 1], "mesada": [0.05, 1, 1], "kiosco": [0.15, 1, 1], "oficina": [0.05, 1, 1]}},
	"botella_vacia": {"nombre": "Empty Bottleski", "color": Color(0.62, 0.75, 0.70), "icono": "res://assets/objetos/botella_vacia.png",
		"modelo": "res://assets/vicios/botella_vacia.tscn", "peso": 0.35, "pila": 5, "modulo": "vicios", "verbo": "Throw"},
}
