extends RefCounted
## OBJETOS DE LOS ANIMALES (23/12/2026). Los usa scripts/modulos/animales.gd y scripts/modulos/mascota.gd.
## Modelos e iconos hechos en Blender por código: _referencias/blender/animales/objetos.py e iconos.py
##   "modulo" = al usarlo desde la mochila responde ese módulo (usar_objeto). "perro" = cuánta hambre le quita al perro.

const LISTA := {
	"carne_cruda": {"nombre": "Raw Meatski", "modelo": "res://assets/animales/objetos/carne_cruda.glb", "color": Color(0.6, 0.12, 0.1),
		"icono": "res://assets/objetos/carne_cruda.png", "peso": 0.5, "pila": 10, "modulo": "animales", "verbo": "Eat it raw", "perro": 45.0},
	"carne_asada": {"nombre": "Roast Meatski", "modelo": "res://assets/animales/objetos/carne_asada.glb", "color": Color(0.4, 0.2, 0.1),
		"icono": "res://assets/objetos/carne_asada.png", "peso": 0.4, "pila": 10, "consumir": {"hambre": 45.0}, "verbo": "Eat", "perro": 55.0},
	"cuero": {"nombre": "Animal Hideski", "modelo": "res://assets/animales/objetos/cuero.glb", "color": Color(0.42, 0.28, 0.16),
		"icono": "res://assets/objetos/cuero.png", "peso": 1.2, "pila": 5},
	"hueso": {"nombre": "Boneski", "modelo": "res://assets/animales/objetos/hueso.glb", "color": Color(0.85, 0.8, 0.68),
		"icono": "res://assets/objetos/hueso.png", "peso": 0.3, "pila": 10, "modulo": "mascota", "verbo": "Give to your dog", "perro": 15.0},
	"alimento_perros": {"nombre": "Dog Foodski", "modelo": "res://assets/animales/objetos/alimento_perros.glb", "color": Color(0.66, 0.15, 0.11),
		"icono": "res://assets/objetos/alimento_perros.png", "peso": 0.8, "pila": 5, "consumir": {"hambre": 18.0}, "verbo": "Eat (no shame)", "perro": 70.0},
	"collar": {"nombre": "Dog Collarski", "modelo": "res://assets/animales/objetos/collar.glb", "color": Color(0.66, 0.15, 0.11),
		"icono": "res://assets/objetos/collar.png", "peso": 0.1, "pila": 1, "modulo": "mascota", "verbo": "Put on your dog"},
	"leche": {"nombre": "Milkov", "modelo": "res://assets/animales/objetos/leche.glb", "color": Color(0.9, 0.88, 0.8),
		"icono": "res://assets/objetos/leche.png", "peso": 0.8, "pila": 5, "consumir": {"sed": 30.0, "hambre": 14.0}, "verbo": "Drink", "perro": 20.0},
	"huevo": {"nombre": "Eggski", "modelo": "res://assets/animales/objetos/huevo.glb", "color": Color(0.8, 0.6, 0.42),
		"icono": "res://assets/objetos/huevo.png", "peso": 0.06, "pila": 12, "consumir": {"hambre": 10.0}, "verbo": "Eat", "perro": 12.0},
	"fogon": {"nombre": "Sparkski Campfire Kit", "modelo": "res://assets/animales/objetos/fogon.glb", "color": Color(0.55, 0.55, 0.52),
		"icono": "res://assets/objetos/fogon.png", "peso": 5.0, "pila": 1, "modulo": "animales", "verbo": "Build it here"},
}
