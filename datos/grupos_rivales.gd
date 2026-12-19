extends RefCounted
## GRUPOS RIVALES (PS-04): bandas de supervivientes que se han quedado con un trozo del mapa.
## Cada grupo tiene su TERRITORIO (un círculo con banderas en el borde y su campamento en medio).
## Si entras, primero te avisan; si no te vas, te atacan. Y de vez en cuando, de día,
## mandan a unos cuantos a asaltar TU BASE (tu casa del barrio).
## Si acabas con todos sus miembros, el grupo desaparece y ya no te molesta más.
##
## Para añadir otro grupo, copia uno y cambia los datos:
##   id:             nombre corto, sin espacios (para la partida guardada)
##   nombre:         el que se ve en el juego
##   rumbo:          hacia dónde está su campamento desde el barrio (x = este, y = sur; (0, -1) = norte)
##   distancia:      a cuántos metros del barrio (más o menos: si allí hay un lago, busca cerca)
##   radio:          metros de su territorio alrededor del campamento
##   ropa, pantalon: colores de su ropa
##   panuelo:        color del pañuelo que les tapa la cara y de sus banderas
##   miembros:       cuántos son en total (cada uno que matas, uno menos)
##   guardias:       cuántos vigilan el campamento a la vez
##   frase:          lo que sale debajo del nombre la primera vez que entras en su territorio
##   aviso:          lo que te gritan cuando te ven dentro
##   primer_ataque:  el primer día que pueden asaltar tu base
##   cada:           cada cuántos días vuelven a asaltarla (como poco)
##   atacantes:      cuántos vienen en cada asalto
##   salud, dano:    lo que aguanta cada uno (un infectado aguanta 100) y lo que quita cada golpe
##   botin:          lo que puede llevar encima (lo suelta al morir): [letra, probabilidad, mínimo, máximo]

const LISTA := [
	{"id": "cuervos", "nombre": "The Crows",
		"rumbo": Vector2(0.25, -1.0), "distancia": 1000.0, "radio": 70.0,
		"ropa": Color(0.1, 0.1, 0.12), "pantalon": Color(0.14, 0.14, 0.15), "panuelo": Color(0.62, 0.06, 0.05),
		"miembros": 9, "guardias": 4,
		"frase": "Black feathers stuck on poles. They rule here.",
		"aviso": "Hey, you! This belongs to the Crows. Turn around or we'll turn you around.",
		"primer_ataque": 3, "cada": 3, "atacantes": 3,
		"salud": 110.0, "dano": 11.0,
		"botin": [["l", 0.35, 1, 1], ["c", 0.4, 2, 6], ["v", 0.2, 1, 1], ["h", 0.3, 1, 2]]},
	{"id": "carroneros", "nombre": "The Scavengers",
		"rumbo": Vector2(1.0, 0.7), "distancia": 1300.0, "radio": 65.0,
		"ropa": Color(0.32, 0.38, 0.16), "pantalon": Color(0.3, 0.28, 0.22), "panuelo": Color(0.95, 0.78, 0.1),
		"miembros": 7, "guardias": 3,
		"frase": "Piles of scrap and tyres. It smells of petrol and smoke.",
		"aviso": "Stop! Scavenger territory. Drop what you're carrying or get lost.",
		"primer_ataque": 5, "cada": 4, "atacantes": 3,
		"salud": 100.0, "dano": 9.0,
		"botin": [["h", 0.5, 1, 3], ["a", 0.3, 1, 1], ["m", 0.3, 1, 2], ["l", 0.2, 1, 1]]},
]
