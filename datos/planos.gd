extends RefCounted
## PLANOS DE BÚNKER ya hechos (modo libre, tecla O, y luego Q hasta llegar a los planos).
## Se colocan con el ratón (R los gira) y con Intro se construye todo de golpe si tienes los
## materiales (y la pala). Para añadir uno nuevo, copia un bloque y dibuja su mapa con estas letras:
##   .  suelo (se cava y se reviste de hormigón)
##   #  pared de hormigón
##   P  puerta blindada
##   C  cama          M  mesa de trabajo          L  lámpara de obra          A  caja de almacén
##   E  la entrada: arriba una trampilla y abajo la escalera (deja libres las 8 casillas de alrededor)
##   (espacio)  nada: tierra
## Las paredes de fuera no hace falta dibujarlas: al revestir, la tierra de alrededor queda de hormigón.

const PLANOS := [
	{
		"nombre": "Small shelter",
		"descripcion": "A 7 × 5 m room with two beds, a workbench and two lamps.",
		"mapa": [
			".......",
			".C...M.",
			".......",
			"...E...",
			".L...C.",
		],
	},
	{
		"nombre": "Medium bunker",
		"descripcion": "Bedroom and workshop separated by an armoured door.",
		"mapa": [
			".......#.......",
			".C.C...#..M..L.",
			".......P.......",
			".L.....#...E...",
			".......#.......",
		],
	},
	{
		"nombre": "Large bunker",
		"descripcion": "Corridor with the entrance and three rooms: bedroom, workshop and storeroom.",
		"mapa": [
			".......#.......#.......",
			".C.C.C.#.M...M.#.A.A.L.",
			".......#.......#.......",
			".L.....#...L...#.......",
			"###P#######P#######P###",
			".......................",
			".L.........E.........L.",
			".......................",
		],
	},
]

## Qué pieza va en cada letra (las que no salen aquí son solo suelo)
const PIEZA := {"#": "hormigon", "P": "puerta_blindada", "C": "cama", "M": "mesa", "L": "lampara", "A": "almacen"}
