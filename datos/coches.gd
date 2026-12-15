extends RefCounted
## MODELOS DE COCHE (inventados, sin marcas): de los años 80 a 2026.
## Cada coche se dibuja "de perfil" y se estira a lo ancho, como un molde de galletas:
##   - "perfil": la silueta de la carrocería vista de lado, desde abajo delante, por arriba,
##     hasta abajo detrás. Cada punto es (z, y) en metros: z negativa = delante, y = altura.
##     Los huecos de las ruedas se recortan solos.
##   - "cristales": la silueta de la parte de las ventanas (parabrisas, techo y luneta).
##   - "ruedas": [z de las de delante, z de las de detrás, radio].
##   - "velocidad": máxima en m/s · "ruido": lo que oyen los infectados (1 = normal).
##   - "colores": se elige uno al azar.
## Para añadir un modelo: copia uno, cambia el nombre y los números, y añádelo a ORDEN.

const ORDEN := ["berlina", "compacto", "todoterreno", "pickup", "furgoneta", "electrico"]

const MODELOS := {
	"berlina": {
		"nombre": "Berlina de 1984", "largo": 4.4, "ancho": 1.7, "ancho_cristal": 0.9, "suelo": 0.3,
		"perfil": [Vector2(-2.2, 0.3), Vector2(-2.24, 0.62), Vector2(-2.16, 0.79), Vector2(-0.95, 0.86),
			Vector2(1.3, 0.86), Vector2(2.18, 0.83), Vector2(2.23, 0.6), Vector2(2.2, 0.3)],
		"cristales": [Vector2(-0.95, 0.86), Vector2(-0.3, 1.38), Vector2(0.88, 1.38), Vector2(1.3, 0.86)],
		"ruedas": [-1.35, 1.32, 0.31], "velocidad": 14.0, "aceleracion": 6.5, "ruido": 1.1, "vida": 100.0,
		"colores": [Color(0.55, 0.12, 0.1), Color(0.75, 0.7, 0.58), Color(0.2, 0.28, 0.42), Color(0.3, 0.35, 0.25)],
		"cromo": true,
	},
	"compacto": {
		"nombre": "Compacto de 1993", "largo": 3.8, "ancho": 1.64, "ancho_cristal": 0.9, "suelo": 0.3,
		"perfil": [Vector2(-1.9, 0.3), Vector2(-1.93, 0.6), Vector2(-1.84, 0.77), Vector2(-0.95, 0.87),
			Vector2(1.72, 0.9), Vector2(1.9, 0.76), Vector2(1.9, 0.3)],
		"cristales": [Vector2(-0.95, 0.87), Vector2(-0.22, 1.42), Vector2(1.5, 1.42), Vector2(1.78, 0.9)],
		"ruedas": [-1.2, 1.25, 0.3], "velocidad": 13.0, "aceleracion": 7.0, "ruido": 1.0, "vida": 85.0,
		"colores": [Color(0.85, 0.85, 0.82), Color(0.15, 0.32, 0.55), Color(0.62, 0.15, 0.12), Color(0.18, 0.4, 0.25)],
		"cromo": false,
	},
	"todoterreno": {
		"nombre": "Todoterreno de 2004", "largo": 4.6, "ancho": 1.86, "ancho_cristal": 0.92, "suelo": 0.45,
		"perfil": [Vector2(-2.3, 0.45), Vector2(-2.33, 0.86), Vector2(-2.2, 1.03), Vector2(-1.0, 1.09),
			Vector2(2.25, 1.11), Vector2(2.31, 0.9), Vector2(2.3, 0.45)],
		"cristales": [Vector2(-1.0, 1.09), Vector2(-0.48, 1.72), Vector2(2.18, 1.74), Vector2(2.25, 1.11)],
		"ruedas": [-1.42, 1.45, 0.4], "velocidad": 15.0, "aceleracion": 6.0, "ruido": 1.3, "vida": 140.0,
		"colores": [Color(0.12, 0.13, 0.13), Color(0.45, 0.45, 0.42), Color(0.32, 0.36, 0.26), Color(0.55, 0.5, 0.4)],
		"cromo": false, "rueda_atras": true,
	},
	"pickup": {
		"nombre": "Pickup de 2012", "largo": 5.2, "ancho": 1.9, "ancho_cristal": 0.92, "suelo": 0.48,
		"perfil": [Vector2(-2.6, 0.48), Vector2(-2.63, 0.9), Vector2(-2.5, 1.06), Vector2(-1.15, 1.13),
			Vector2(2.58, 1.16), Vector2(2.62, 0.92), Vector2(2.6, 0.48)],
		"cristales": [Vector2(-1.15, 1.13), Vector2(-0.62, 1.8), Vector2(0.42, 1.82), Vector2(0.55, 1.13)],
		"ruedas": [-1.65, 1.68, 0.41], "velocidad": 15.0, "aceleracion": 6.5, "ruido": 1.4, "vida": 150.0,
		"colores": [Color(0.75, 0.75, 0.73), Color(0.5, 0.08, 0.06), Color(0.1, 0.18, 0.3), Color(0.2, 0.2, 0.2)],
		"cromo": true, "caja_abierta": true,
	},
	"furgoneta": {
		"nombre": "Furgoneta de 2018", "largo": 4.9, "ancho": 1.95, "ancho_cristal": 0.97, "suelo": 0.36,
		"perfil": [Vector2(-2.45, 0.36), Vector2(-2.48, 0.76), Vector2(-2.3, 0.99), Vector2(-1.75, 1.12),
			Vector2(2.42, 1.15), Vector2(2.46, 0.9), Vector2(2.45, 0.36)],
		"cristales": [Vector2(-1.75, 1.12), Vector2(-1.05, 1.96), Vector2(2.4, 1.98), Vector2(2.42, 1.15)],
		"ventanas_delante": -0.45,  # furgón: solo hay cristal delante de esta z; el resto es chapa
		"ruedas": [-1.55, 1.6, 0.36], "velocidad": 12.0, "aceleracion": 5.0, "ruido": 1.2, "vida": 130.0,
		"colores": [Color(0.92, 0.92, 0.9), Color(0.85, 0.8, 0.3), Color(0.45, 0.48, 0.5)],
		"cromo": false,
	},
	"electrico": {
		"nombre": "Eléctrico de 2026", "largo": 4.5, "ancho": 1.9, "ancho_cristal": 0.88, "suelo": 0.36,
		"perfil": [Vector2(-2.25, 0.36), Vector2(-2.29, 0.62), Vector2(-2.15, 0.8), Vector2(-1.1, 0.93),
			Vector2(1.6, 0.96), Vector2(2.22, 0.86), Vector2(2.27, 0.6), Vector2(2.25, 0.36)],
		"cristales": [Vector2(-1.1, 0.93), Vector2(-0.55, 1.36), Vector2(-0.1, 1.54), Vector2(0.9, 1.52), Vector2(1.6, 0.96)],
		"ruedas": [-1.42, 1.42, 0.37], "velocidad": 17.0, "aceleracion": 10.0, "ruido": 0.45, "vida": 110.0,
		"colores": [Color(0.92, 0.93, 0.95), Color(0.08, 0.08, 0.09), Color(0.3, 0.42, 0.5), Color(0.55, 0.12, 0.12)],
		"cromo": false, "barra_luz": true,
	},
}

## Averías que puede tener un coche abandonado: qué le pasa y qué hace falta para arreglarlo.
## (h = chatarra, t = trapo, c = clavos · segundos que tardas)
const AVERIAS := {
	"rueda": {"texto": "rueda pinchada", "coste": {"h": 1, "t": 2}, "segundos": 5.0},
	"bateria": {"texto": "batería muerta", "coste": {"h": 2, "t": 1}, "segundos": 6.0},
	"motor": {"texto": "motor roto", "coste": {"h": 3, "c": 4}, "segundos": 9.0},
}
## Arreglar la chapa (golpes, cristales, humo): deja el coche como nuevo.
const ARREGLO_CHAPA := {"coste": {"h": 2, "c": 3}, "segundos": 7.0}
