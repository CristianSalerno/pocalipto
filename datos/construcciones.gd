fextends RefCounted
## DATOS DE LAS PIEZAS QUE SE PUEDEN CONSTRUIR (tecla B)
## Para añadir una nueva, copia un bloque, cambia la clave y los datos,
## y añade su dibujo en scripts/3d/construccion_3d.gd (función "dibujar").
##   nombre:      el que se ve en el juego
##   coste:       letra del objeto -> cuántos hacen falta (ver datos/objetos.gd)
##   saltable:    true si el jugador puede saltarla con Espacio (como las vallas)
##   alto:        metros de alto
##   vida:        golpes que aguanta (cada golpe de infectado quita 10)
##   reparar:     lo que cuesta dejarla como nueva
##   descripcion: frase corta que se ve al elegirla
##   solo_en_puertas (opcional): true si solo se puede poner en una puerta cerrada o en una ventana
##   fondo (opcional): metros de fondo (si no se pone, 0,14: una valla o un muro son finos)
##   accion (opcional): lo que pone al acercarse ("E: usar mesa de trabajo")
##   bloquea (opcional): false si los infectados pueden pasar por encima (suelo, pinchos, escotilla)
##   sin_choque (opcional): true si no choca con nada (se pisa)
##   herramienta (opcional): letra del objeto que hace falta llevar (no se gasta), p. ej. "p" = pala
##   segundos (opcional): lo que tardas en hacerla (cavando, por ejemplo)
##   donde (opcional): "fuera" = solo en la superficie · "bunker" = solo bajo tierra
##   macizo (opcional): true si ocupa la casilla entera (como las paredes de las casas)
##   minutos: lo que se tarda en hacerla en el modo libre (pasa el tiempo del juego)

## BLINDAJE DEL COCHE (modo construcción mirando a un coche): cada nivel, lo que cuesta y lo que añade
const BLINDAJE := [
	{"nombre": "tablas y chapas", "coste": {"m": 6, "c": 12, "h": 2},
		"descripcion": "Tablas en las ventanas y chapas en las puertas: los infectados casi no lo frenan."},
	{"nombre": "ariete con pinchos", "coste": {"m": 4, "c": 8, "h": 4},
		"descripcion": "Un ariete delante: atropellar hace el doble de daño y aparta a los infectados."},
]

const ORDEN := ["valla", "muro", "chapa", "hormigon", "puerta", "puerta_blindada", "barricada", "pinchos", "suelo", "suelo_hormigon", "techo", "hoguera", "lampara", "cama", "mesa", "escotilla"]  # orden con Q
## Bajo tierra (en el búnker) se cambia entre estas:
const ORDEN_BUNKER := ["cavar", "revestir", "hormigon", "puerta_blindada", "muro", "chapa", "puerta", "lampara", "cama", "mesa", "hoguera"]

const PIEZAS := {
	"valla": {
		"nombre": "Valla de madera",
		"coste": {"m": 2, "c": 4},
		"saltable": true,
		"alto": 1.1,
		"vida": 60.0,
		"reparar": {"m": 1, "c": 2},
		"descripcion": "Frena a los infectados. Tú puedes saltarla con Espacio.",
	},
	"muro": {
		"nombre": "Muro de tablas",
		"coste": {"m": 4, "c": 8},
		"saltable": false,
		"alto": 1.8,
		"vida": 150.0,
		"reparar": {"m": 2, "c": 4},
		"descripcion": "Alto y macizo: no lo atraviesa nadie.",
	},
	"barricada": {
		"nombre": "Barricada",
		"coste": {"m": 3, "c": 6},
		"saltable": false,
		"alto": 1.55,
		"vida": 120.0,
		"reparar": {"m": 1, "c": 3},
		"solo_en_puertas": true,
		"descripcion": "Tablas clavadas en una puerta cerrada o una ventana: nadie pasa.",
	},
	"chapa": {
		"nombre": "Muro de chapa",
		"coste": {"h": 3, "c": 6, "m": 1},
		"saltable": false,
		"alto": 2.0,
		"vida": 260.0,
		"reparar": {"h": 1, "c": 2},
		"descripcion": "Chapas oxidadas sobre postes: aguanta el doble que la madera.",
	},
	"puerta": {
		"nombre": "Puerta de tablas",
		"coste": {"m": 5, "c": 8, "h": 1},
		"saltable": false,
		"alto": 2.0,
		"vida": 140.0,
		"reparar": {"m": 2, "c": 3},
		"accion": "abrir la puerta",
		"descripcion": "Para entrar y salir de tu base. E: abrir o cerrar. Los infectados la rompen si está cerrada.",
	},
	"pinchos": {
		"nombre": "Trampa de pinchos",
		"coste": {"m": 3, "c": 10},
		"saltable": false,
		"alto": 0.45,
		"fondo": 0.9,
		"vida": 80.0,
		"reparar": {"m": 1, "c": 4},
		"bloquea": false,
		"sin_choque": true,
		"donde": "fuera",
		"descripcion": "Estacas en el suelo: hiere a los infectados que pasan (y se va gastando).",
	},
	"suelo": {
		"nombre": "Suelo de tablones",
		"coste": {"m": 2, "c": 2},
		"saltable": false,
		"alto": 0.06,
		"fondo": 1.0,
		"vida": 60.0,
		"reparar": {"m": 1},
		"bloquea": false,
		"sin_choque": true,
		"descripcion": "Tablones para el suelo de tu base o de tu búnker.",
	},
	"techo": {
		"nombre": "Tejadillo de chapa",
		"coste": {"m": 3, "h": 2, "c": 4},
		"saltable": false,
		"alto": 2.5,
		"fondo": 1.0,
		"vida": 90.0,
		"reparar": {"h": 1, "c": 2},
		"bloquea": false,
		"sin_choque": true,
		"donde": "fuera",
		"descripcion": "Cuatro postes y una chapa por encima: un porche o un cobertizo.",
	},
	"hoguera": {
		"nombre": "Hoguera",
		"coste": {"m": 4},
		"saltable": false,
		"alto": 0.5,
		"fondo": 0.8,
		"vida": 40.0,
		"reparar": {"m": 2},
		"descripcion": "Da luz y calor. Cuidado: de noche se ve desde lejos.",
	},
	"cama": {
		"nombre": "Cama de campaña",
		"coste": {"m": 4, "t": 4, "c": 4},
		"saltable": false,
		"alto": 0.5,
		"fondo": 0.9,
		"vida": 60.0,
		"reparar": {"m": 1, "t": 1},
		"accion": "dormir",
		"descripcion": "Para dormir hasta que amanezca (si no hay infectados cerca).",
	},
	"escotilla": {
		"nombre": "Entrada de búnker",
		"coste": {"m": 6, "h": 4, "c": 10},
		"saltable": false,
		"alto": 0.25,
		"fondo": 1.0,
		"vida": 300.0,
		"reparar": {"h": 2, "c": 4},
		"bloquea": false,
		"sin_choque": true,
		"herramienta": "p",
		"segundos": 8.0,
		"donde": "fuera",
		"accion": "bajar al búnker",
		"descripcion": "Cava un agujero con la pala y pon una trampilla: abajo empieza tu búnker.",
	},
	"cavar": {
		"nombre": "Cavar (búnker)",
		"coste": {},
		"saltable": false,
		"alto": 2.6,
		"fondo": 1.0,
		"vida": 1.0,
		"reparar": {},
		"herramienta": "p",
		"segundos": 4.0,
		"donde": "bunker",
		"descripcion": "Cavas la tierra con la pala y el búnker se hace más grande.",
	},
	"hormigon": {
		"nombre": "Pared de hormigón",
		"coste": {"b": 3},
		"saltable": false,
		"alto": 2.6,
		"fondo": 1.0,
		"macizo": true,
		"vida": 700.0,
		"reparar": {"b": 1},
		"descripcion": "Una pared de verdad, como las de las casas: ocupa la casilla entera y aguanta muchísimo.",
	},
	"puerta_blindada": {
		"nombre": "Puerta blindada",
		"coste": {"h": 6, "b": 2, "c": 6},
		"saltable": false,
		"alto": 2.3,
		"vida": 600.0,
		"reparar": {"h": 2, "c": 2},
		"accion": "abrir la puerta",
		"descripcion": "Puerta de acero en un marco de hormigón. E: abrir y cerrar.",
	},
	"suelo_hormigon": {
		"nombre": "Suelo de hormigón",
		"coste": {"b": 1},
		"saltable": false,
		"alto": 0.06,
		"fondo": 1.0,
		"vida": 200.0,
		"reparar": {"b": 1},
		"bloquea": false,
		"sin_choque": true,
		"donde": "fuera",
		"descripcion": "Losa de hormigón para el suelo de tu casa.",
	},
	"revestir": {
		"nombre": "Revestir de hormigón",
		"coste": {"b": 1},
		"saltable": false,
		"alto": 0.05,
		"fondo": 1.0,
		"vida": 1.0,
		"reparar": {},
		"donde": "bunker",
		"descripcion": "Suelo, techo y paredes de hormigón en esta casilla del búnker: como una casa.",
	},
	"lampara": {
		"nombre": "Lámpara de obra",
		"coste": {"h": 2, "c": 2},
		"saltable": false,
		"alto": 1.7,
		"fondo": 0.4,
		"vida": 50.0,
		"reparar": {"h": 1},
		"bloquea": false,
		"accion": "encender o apagar la lámpara",
		"descripcion": "Un foco en un trípode que alumbra la habitación (E: encender y apagar).",
	},
	"mesa": {
		"nombre": "Mesa de trabajo",
		"coste": {"m": 6, "c": 10},
		"saltable": false,
		"alto": 0.95,
		"fondo": 0.7,
		"vida": 100.0,
		"reparar": {"m": 2, "c": 2},
		"accion": "usar mesa de trabajo",
		"descripcion": "Junto a ella puedes fabricar más cosas (en el inventario).",
	},
}
