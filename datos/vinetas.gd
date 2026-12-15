extends RefCounted
## VIÑETAS DE CÓMIC que salen la primera vez que descubres un sitio.
## Cada una: la imagen de la página entera y dónde está cada viñeta dentro de ella
## (Rect2(x, y, ancho, alto) en píxeles), en el orden en que se leen.
## Para añadir una: pon la imagen en assets/vinetas/ y copia una entrada.
## Sitios que la lanzan: el mundo llama a mostrar_vineta("clave") al llegar.

const VINETAS := {
	"fabrica": {
		"imagen": "res://assets/vinetas/fabrica.png",
		"paneles": [Rect2(6, 7, 1186, 393), Rect2(6, 409, 518, 407), Rect2(533, 409, 659, 407),
			Rect2(6, 825, 444, 480), Rect2(459, 825, 733, 480)],
	},
}
