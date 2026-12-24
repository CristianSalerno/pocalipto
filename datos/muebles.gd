extends RefCounted
## DATOS DE LOS MUEBLES
## Muebles que se pueden registrar con la tecla E.
##   letra:   la que se usa en el mapa de texto (scripts/main.gd)
##   clase:   "armario" o "cajonera" (cambia el dibujo)
##   tamaño:  en píxeles (una casilla mide 32)
##   textura: dibujo con 2 fotogramas: cerrado y ya registrado
##   botin:   su clase en la tabla central (datos/botin.gd, SITIOS)

## MUEBLES QUE SE PUEDEN DESMONTAR (modo construcción: B, mirar al mueble y E)
##   letra del mapa -> nombre, segundos que se tarda y lo que da (letra del objeto -> cuántos)
const DESMONTAR := {
	"A": {"nombre": "Wardrobe", "segundos": 5.0, "da": {"m": 4, "c": 2}},
	"J": {"nombre": "Chest of drawers", "segundos": 4.0, "da": {"m": 2, "c": 2, "h": 1}},
	"B": {"nombre": "Bed", "segundos": 6.0, "da": {"m": 3, "h": 1, "t": 2}},
	"S": {"nombre": "Sofa", "segundos": 5.0, "da": {"m": 1, "h": 2, "t": 2}},
	"E": {"nombre": "Shelf", "segundos": 4.0, "da": {"m": 3, "c": 1}},
	"W": {"nombre": "Table with chairs", "segundos": 5.0, "da": {"m": 4, "c": 2}},
	"Z": {"nombre": "Cardboard boxes", "segundos": 2.0, "da": {"t": 1}},
}

const MUEBLES := {
	"A": {
		"clase": "armario", "nombre": "Wardrobe", "tamaño": Vector2(30, 30),
		"textura": "res://assets/objetos/armario.png",
		"color": Color(0.40, 0.25, 0.13),
		"botin": "armario",  # datos/botin.gd
	},
	"J": {
		"clase": "cajonera", "nombre": "Chest of drawers", "tamaño": Vector2(28, 22),
		"textura": "res://assets/objetos/cajonera.png",
		"color": Color(0.48, 0.32, 0.18),
		"botin": "cajonera",
	},
}
