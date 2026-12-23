extends RefCounted
## ARMAS DE ÉPOCA Y MUNICIÓN (MS-07). Se suman solas a datos/objetos.gd. Los números de cada arma están en
## datos/armas.gd (misma clave); el módulo "sovietico" las pone en la mano (scripts/3d/armas/arsenal.gd).

const LISTA := {
	# de fuego
	"comisaria": {"nombre": "Kommissarka pistol", "color": Color(0.2, 0.21, 0.23), "icono": "res://assets/objetos/comisaria.png",
		"modelo": "res://assets/armas/suelo/comisaria.tscn", "peso": 0.8, "pila": 1, "modulo": "sovietico", "verbo": "Equip"},
	"revolver": {"nombre": "Nadezhda revolver", "color": Color(0.23, 0.22, 0.21), "icono": "res://assets/objetos/revolver.png",
		"modelo": "res://assets/armas/suelo/revolver.tscn", "peso": 0.9, "pila": 1, "modulo": "sovietico", "verbo": "Equip"},
	"doscanos": {"nombre": "Babushka double-barrel", "color": Color(0.42, 0.25, 0.13), "icono": "res://assets/objetos/doscanos.png",
		"modelo": "res://assets/armas/suelo/doscanos.tscn", "peso": 3.2, "pila": 1, "modulo": "sovietico", "verbo": "Equip"},
	"cerrojo": {"nombre": "Terpenie bolt rifle", "color": Color(0.45, 0.28, 0.14), "icono": "res://assets/objetos/cerrojo.png",
		"modelo": "res://assets/armas/suelo/cerrojo.tscn", "peso": 4.0, "pila": 1, "modulo": "sovietico", "verbo": "Equip"},
	"asalto": {"nombre": "Edinstvo assault rifle", "color": Color(0.5, 0.29, 0.13), "icono": "res://assets/objetos/asalto.png",
		"modelo": "res://assets/armas/suelo/asalto.tscn", "peso": 3.8, "pila": 1, "modulo": "sovietico", "verbo": "Equip"},
	"tambor": {"nombre": "Pyatiletka drum gun", "color": Color(0.46, 0.29, 0.15), "icono": "res://assets/objetos/tambor.png",
		"modelo": "res://assets/armas/suelo/tambor.tscn", "peso": 4.6, "pila": 1, "modulo": "sovietico", "verbo": "Equip"},
	# munición (escasa)
	"balas_pistola": {"nombre": "Pistol rounds", "color": Color(0.75, 0.58, 0.28), "icono": "res://assets/objetos/balas_pistola.png",
		"modelo": "res://assets/armas/suelo/balas_pistola.tscn", "peso": 0.01, "pila": 72},
	"cartuchos": {"nombre": "Shotgun shells", "color": Color(0.66, 0.15, 0.11), "icono": "res://assets/objetos/cartuchos.png",
		"modelo": "res://assets/armas/suelo/cartuchos.tscn", "peso": 0.04, "pila": 24},
	"balas_fusil": {"nombre": "Rifle rounds", "color": Color(0.7, 0.5, 0.25), "icono": "res://assets/objetos/balas_fusil.png",
		"modelo": "res://assets/armas/suelo/balas_fusil.tscn", "peso": 0.02, "pila": 60},
	# cuerpo a cuerpo
	"hoz": {"nombre": "Sickle", "color": Color(0.6, 0.58, 0.52), "icono": "res://assets/objetos/hoz.png",
		"modelo": "res://assets/armas/suelo/hoz.tscn", "peso": 0.5, "pila": 1, "modulo": "sovietico", "verbo": "Equip"},
	"martillo": {"nombre": "Hammer", "color": Color(0.5, 0.36, 0.22), "icono": "res://assets/objetos/martillo.png",
		"modelo": "res://assets/armas/suelo/martillo.tscn", "peso": 1.2, "pila": 1, "modulo": "sovietico", "verbo": "Equip"},
	"llave": {"nombre": "Pipe wrench", "color": Color(0.62, 0.17, 0.12), "icono": "res://assets/objetos/llave.png",
		"modelo": "res://assets/armas/suelo/llave.tscn", "peso": 1.6, "pila": 1, "modulo": "sovietico", "verbo": "Equip"},
	"zapador": {"nombre": "Sapper spade", "color": Color(0.37, 0.42, 0.3), "icono": "res://assets/objetos/zapador.png",
		"modelo": "res://assets/armas/suelo/zapador.tscn", "peso": 1.1, "pila": 1, "modulo": "sovietico", "verbo": "Equip"},
	"hacha": {"nombre": "Axe", "color": Color(0.55, 0.38, 0.22), "icono": "res://assets/objetos/hacha.png",
		"modelo": "res://assets/armas/suelo/hacha.tscn", "peso": 2.2, "pila": 1, "modulo": "sovietico", "verbo": "Equip"},
	"cano": {"nombre": "Heating pipe", "color": Color(0.5, 0.42, 0.36), "icono": "res://assets/objetos/cano.png",
		"modelo": "res://assets/armas/suelo/cano.tscn", "peso": 1.8, "pila": 1, "modulo": "sovietico", "verbo": "Equip"},
	"balalaika": {"nombre": "Balalaika", "color": Color(0.72, 0.42, 0.16), "icono": "res://assets/objetos/balalaika.png",
		"modelo": "res://assets/armas/suelo/balalaika.tscn", "peso": 1.0, "pila": 1, "modulo": "sovietico", "verbo": "Equip"},
	# arrojadizo
	"botella": {"nombre": "Fire bottle", "color": Color(0.42, 0.56, 0.4), "icono": "res://assets/objetos/botella.png",
		"modelo": "res://assets/armas/suelo/botella.tscn", "peso": 0.6, "pila": 4, "modulo": "sovietico", "verbo": "Equip"},
}
