extends RefCounted
## OBJETOS DE LA PLANTA NUCLEAR (MS-10, 23/12/2026). Se suman solos a datos/objetos.gd.
## El traje y la máscara se ponen con el ropero del invierno ("prenda"); lo que protegen está en datos/planta.gd.

static var LISTA := {
	"traje_plomo": {"nombre": "Heavyweightski Lead Suit", "color": Color(0.45, 0.47, 0.40), "icono": "res://assets/objetos/traje_plomo.png",
		"modelo": "res://assets/planta/objetos/traje.tscn", "peso": 7.0, "pila": 1, "modulo": "planta", "verbo": "Wear",
		"prenda": ["torso", "tapado"], "color_prenda": "#7f8568"},
	"mascara_gas": {"nombre": "Gas Maskov", "color": Color(0.30, 0.33, 0.26), "icono": "res://assets/objetos/mascara_gas.png",
		"modelo": "res://assets/planta/objetos/mascara.tscn", "peso": 0.9, "pila": 1, "modulo": "planta", "verbo": "Wear",
		"prenda": ["sombrero", "pasamontanas"], "color_prenda": "#3c4334"},
	"contador": {"nombre": "Tick-Tickov Dosimeter", "color": Color(0.36, 0.42, 0.32), "icono": "res://assets/objetos/contador.png",
		"modelo": "res://assets/planta/objetos/contador.tscn", "peso": 1.4, "pila": 1, "modulo": "planta", "verbo": "Read"},
	"pastillas_yodo": {"nombre": "Glownyet Iodine Tablets", "color": Color(0.62, 0.34, 0.16), "icono": "res://assets/objetos/pastillas_yodo.png",
		"modelo": "res://assets/planta/objetos/yodo.tscn", "peso": 0.1, "pila": 6, "modulo": "planta", "verbo": "Take"},
	"suero": {"nombre": "Lastchanceski Serum", "color": Color(0.36, 0.60, 0.42), "icono": "res://assets/objetos/suero.png",
		"modelo": "res://assets/planta/objetos/suero.tscn", "peso": 0.2, "pila": 3, "modulo": "planta", "verbo": "Inject"},
	"fusible": {"nombre": "Industrial Fuseski", "color": Color(0.80, 0.76, 0.66), "icono": "res://assets/objetos/fusible.png",
		"modelo": "res://assets/planta/objetos/fusible.tscn", "peso": 0.6, "pila": 4},
}
