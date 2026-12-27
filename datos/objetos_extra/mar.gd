extends RefCounted
## Objetos del mar (MS-09): la caña y lo que sale con ella. Los usa scripts/modulos/mar.gd.

const LISTA := {
	"cana": {"nombre": "Fishing Rodski", "color": Color(0.55, 0.4, 0.22), "icono": "res://assets/objetos/cana.png",
		"modelo": "res://assets/mar/cana.glb", "peso": 0.8, "pila": 1, "verbo": "Cast", "modulo": "mar"},
	"pescado": {"nombre": "State Fishski", "color": Color(0.5, 0.6, 0.62), "icono": "res://assets/objetos/pescado.png",
		"modelo": "res://assets/mar/pescado.glb", "peso": 0.6, "pila": 5,
		"consumir": {"hambre": 14.0, "salud": -6.0}, "verbo": "Eat raw", "perro": 40.0},
	"pescado_asado": {"nombre": "Roast Fishski", "color": Color(0.6, 0.38, 0.18), "icono": "res://assets/objetos/pescado_asado.png",
		"modelo": "res://assets/mar/pescado_asado.glb", "peso": 0.5, "pila": 5,
		"consumir": {"hambre": 42.0}, "verbo": "Eat", "perro": 50.0},
}
