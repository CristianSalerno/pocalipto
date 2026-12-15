extends RefCounted
## MAPA DEL JUEGO
## Dibujo de texto del mapa: cada letra es una casilla (1 casilla = 32 píxeles en 2D = 1 metro en 3D).
## Lo usan la versión 2D (scripts/main.gd) y la 3D (scripts/3d/mundo_3d.gd).
## Para cambiar el mapa, edita las filas de abajo respetando la leyenda.

# Leyenda del mapa:
#   ' '  exterior (tierra / hierba)
#   '.'  suelo de la casa
#   '#'  pared (bloquea el paso y la luz)
#   'D'  puerta (se abre y se cierra con E)
#   'O'  ventana (se ve a través; los infectados la rompen; se tapia con una barricada)
#   'A'  armario, 'J' cajonera (se registran con E y dan objetos al azar)
#   'P'  posición inicial del jugador (sobre el camino)
#   ','  camino de tierra
#   'T'  árbol seco, 'b' arbusto, 'r' roca, 'X' coche abandonado (decoración del exterior)
#   Dentro de la casa (3D): 'B' cama, 'S' sofá, 'E' estantería (estos tres se pegan a la pared),
#        'W' mesa con sillas, 'R' alfombra, 'Z' cajas de cartón
#   Fuera (3D): 'F' valla (se une sola con las vecinas), 'V' farola (se enciende de noche),
#        'G' barril, 'N' neumáticos, 'U' contenedor de basura, '_' acera, '=' carretera
#   'I'  infectado (enemigo): aparece ahí al empezar la partida
#   'K'  coche que funciona (en la carretera): con E te subes
#   'm' madera, 'c' clavos, 'l' lata de comida, 'a' botella de agua
const MAPA := [
	"                                 b           b ",
	"                                               ",
	" b   ###O########O#########O####        T      ",
	"     #A.....J#J...S...A#J.....A#   G           ",
	"   r #..m....#....l....#...c...#    G       b  ",
	"     O......B#E...R....#...W...#               ",
	"     #.......#.........#.......#               ",
	"   I ####D####.........###D#####    r          ",
	"     #......R.............a....#               ",
	" b   #.........................O           T   ",
	"     ####D####....m....###D#####      N        ",
	"     #B.....E#.........#.Z...Z.#               ",
	"  T  O...l...#S.....W..#...m...#   b           ",
	"     #J.....A#.........#A.....J#          I    ",
	"     ###O#####.......Z.####O####      r      b ",
	"             #........J#          U            ",
	"             ##O##D##O##                       ",
	"   FFFFFFFFFFFFF  ,  FFFFFFFFFFFFFF            ",
	"   b              P      r                     ",
	"            b     ,               T   I        ",
	"                  ,        b                   ",
	"__________V_________________V_______________V__",
	"==============K================================",
	"======================================X========",
	"_______________________________________________",
]
