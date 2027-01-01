extends RefCounted
## DATOS DE LOS VEHÍCULOS. Hay UNA física para todos (scripts/3d/vehiculo_3d.gd); aquí están los
## números con los que cada uno la adapta. El dibujo sale de assets/vehiculos/nuevos/<clave>.glb.
## Lo que no se escribe en un vehículo vale lo que dice BASE.

const CARPETA := "res://assets/vehiculos/nuevos/"

const BASE := {
	"nombre": "Car",
	# --- energía: "nafta" (litros), "electrica" (0 a 100) o "" (a pulmón)
	"energia": "nafta", "tanque": 40.0,
	"alcance": 2600.0,  # metros que hace con el tanque lleno
	# --- movimiento
	"masa": 1000.0,  # kg
	"velocidad": 14.0,  # m/s
	"atras": 5.0,  # marcha atrás, m/s
	"aceleracion": 6.5,  # m/s²
	"frenada": 16.0,
	"agarre": 1.0,  # 1 = normal · menos = patina
	"derrape": 1.0,  # cuánto agarra con el freno de mano (menos = se va más)
	"giro": 33.0,  # grados que doblan las ruedas parado
	"lateral": 9.5,  # m/s² que aguanta en una curva
	"campo": 0.62,  # qué parte de su velocidad alcanza fuera de la calle
	"rebote": 0.15,  # cuánto rebota al chocar
	"altura": 0.5,  # 0 = pegado al suelo · 1 = alto, cabecea y puede volcar
	"vuelca": false,  # doblar fuerte lo puede volcar
	# --- interruptores de la misma física
	"inclina": false, "gira_en_el_lugar": false, "agua": false,
	"vuela": false, "autonomia": 0.0,  # (lo que vuela) segundos que dura el tanque lleno quieto en el aire
	"caballito": 0.0,  # cuánto levanta la rueda de adelante con gas + espacio (0 = no puede)
	# --- golpes
	"vida": 100.0, "fragil": 1.35,  # daño por choque ×esto
	"golpes_vidrio": 3,  # golpes de infectado que aguanta un vidrio (0 = no se rompe)
	"atropello": 1.0,
	"aplasta": 0.0,  # 0 = choca como todos · más = le pasa por arriba a otros coches: los rompe y casi no se frena
	# --- ruido y luces
	"ruido": 1.1, "motor": "normal", "tono": 1.0, "bocina": 1.0,
	"luz": 1.0,  # fuerza de los faros (0 = no tiene)
	# --- gente y cosas
	"abierto": false,  # sin puertas: se sube y se baja de un salto, y los infectados te alcanzan
	"botin": [], "bultos": 2,  # qué puede haber en el baúl y cuántas tiradas
	"maletero": 12,  # huecos del baúl (0 = no tiene dónde guardar)
	"especial": "",  # lo que hace la G
	"pista": "",  # cómo se llama lo que hace la G
	"desventaja": "",  # "bateria_fuego", "se_moja" o "carga_pesa"
	"tose": 0.0,  # el motor no quiere arrancar: una de cada tantas (genio_vehiculo.gd)
	"arreglo": 1.0,  # segundos de cualquier arreglo ×esto
	"chapa": "x",  # qué objeto pide la chapa (la Lata, chatarra)
	"calle": 0.0,  # cuánto aparece en las calles (0 = no aparece ahí)
	"solo_sano": false,
	"familia": "",  # el modelo del que copia puertas y asientos (los de las aldeas salen de uno que ya existe)
	"colores": [Color(0.55, 0.12, 0.1), Color(0.75, 0.7, 0.58), Color(0.16, 0.26, 0.42), Color(0.24, 0.32, 0.24), Color(0.8, 0.8, 0.78), Color(0.12, 0.12, 0.13)],
	"color2": Color(0.85, 0.85, 0.82),
}

# Qué hay en el baúl y en la guantera: la clase, de datos/botin.gd (VEHICULOS y CABINA)
const BOTIN_AUTO := "auto"
const BOTIN_CHICO := "chico"
const BOTIN_MEDICO := "medico"
const BOTIN_CARGA := "carga"
const BOTIN_MILITAR := "militar"

const PASTEL := [Color(0.85, 0.45, 0.5), Color(0.45, 0.7, 0.72), Color(0.9, 0.75, 0.35), Color(0.5, 0.68, 0.45), Color(0.85, 0.85, 0.82)]

const LATA_COLORES := [Color(0.56, 0.69, 0.71), Color(0.90, 0.85, 0.72), Color(0.66, 0.15, 0.11), Color(0.79, 0.56, 0.17), Color(0.37, 0.48, 0.39), Color(0.81, 0.80, 0.76), Color(0.25, 0.37, 0.49), Color(0.42, 0.29, 0.21)]
const BOTIN_LATA := "lata"

const LISTA := {
	# ------------------------------------------------------------ Fort Mullet (AL-04): no salen en la calle, están en la aldea
	"fm_bertha": {"nombre": "Big Bertha", "familia": "camioneta", "maletero": 40, "tanque": 120.0, "alcance": 900.0, "masa": 5200.0, "velocidad": 14.0, "atras": 4.5, "aceleracion": 5.2, "frenada": 11.0,
		"giro": 38.0, "agarre": 0.95, "campo": 1.0, "altura": 1.0, "vida": 260.0, "fragil": 0.5, "atropello": 3.0, "aplasta": 1.0, "ruido": 3.0, "motor": "diesel", "tono": 0.55, "bocina": 0.6, "luz": 1.3,
		"botin": BOTIN_CARGA, "bultos": 2, "colores": [Color("#a3201c")], "color2": Color("#f1ede2")},
	"fm_cupe": {"nombre": "Dwayne's '71", "familia": "cupe", "maletero": 8, "tanque": 65.0, "alcance": 1300.0, "masa": 1450.0, "velocidad": 23.5, "aceleracion": 11.0, "agarre": 0.72, "derrape": 0.65,
		"campo": 0.34, "altura": 0.3, "vida": 110.0, "ruido": 2.1, "motor": "v8", "tono": 0.66, "bocina": 0.8, "abierto": true,
		"botin": BOTIN_AUTO, "bultos": 1, "colores": [Color("#f1ede2")], "color2": Color("#22396b")},
	"fm_ahumadora": {"nombre": "Boone's Rolling Smoker", "familia": "camioneta", "maletero": 24, "tanque": 70.0, "alcance": 2100.0, "masa": 2600.0, "velocidad": 13.0, "aceleracion": 5.0, "frenada": 12.0,
		"campo": 0.85, "altura": 0.8, "vida": 160.0, "fragil": 1.0, "atropello": 1.3, "ruido": 1.5, "motor": "diesel", "tono": 0.78, "bocina": 0.8,
		"botin": BOTIN_CARGA, "bultos": 2, "colores": [Color("#2b2a2b")], "color2": Color("#c9641e")},
	"fm_buggy": {"nombre": "Rhonda's Hunting Buggy", "familia": "buggy", "maletero": 8, "tanque": 25.0, "alcance": 2000.0, "masa": 580.0, "velocidad": 17.0, "aceleracion": 8.8, "agarre": 0.88,
		"campo": 1.0, "altura": 0.6, "vida": 95.0, "fragil": 0.95, "atropello": 1.0, "ruido": 1.2, "motor": "moto", "tono": 0.8, "bocina": 1.4, "abierto": true,
		"botin": BOTIN_CHICO, "bultos": 1, "colores": [Color("#5c6338")], "color2": Color("#2b2d26")},
	"fm_micro": {"nombre": "Papaw FM, the Bus", "familia": "bus", "maletero": 40, "tanque": 110.0, "alcance": 2400.0, "masa": 6200.0, "velocidad": 12.5, "atras": 3.5, "aceleracion": 3.2, "frenada": 9.0,
		"giro": 42.0, "altura": 1.0, "campo": 0.55, "vida": 230.0, "fragil": 0.7, "golpes_vidrio": 8, "atropello": 2.2, "ruido": 1.7, "motor": "diesel", "tono": 0.68, "bocina": 0.7, "luz": 1.1,
		"botin": BOTIN_CARGA, "bultos": 3, "colores": [Color("#5f7f86")], "color2": Color("#f1ede2")},
	"fm_golf": {"nombre": "Honey Express", "familia": "golf", "maletero": 18, "energia": "electrica", "tanque": 100.0, "alcance": 1700.0, "masa": 560.0, "velocidad": 8.0, "aceleracion": 3.5, "frenada": 10.0,
		"giro": 38.0, "campo": 0.85, "altura": 0.8, "vuelca": true, "vida": 65.0, "ruido": 0.25, "motor": "electrico", "tono": 1.15, "bocina": 1.7, "luz": 0.6, "abierto": true, "atropello": 0.6,
		"botin": BOTIN_CHICO, "bultos": 3, "colores": [Color("#e88fb4")], "color2": Color("#f6ead6")},
	"fm_cross": {"nombre": "Skeeter's Dirt Bike", "familia": "cross", "maletero": 0, "tanque": 9.0, "alcance": 1700.0, "masa": 105.0, "velocidad": 18.0, "atras": 1.5, "aceleracion": 9.5, "frenada": 13.0,
		"giro": 36.0, "campo": 1.0, "inclina": true, "caballito": 1.0, "vida": 55.0, "ruido": 1.8, "motor": "moto", "tono": 1.65, "bocina": 1.9, "luz": 0.7, "abierto": true, "atropello": 0.35,
		"bultos": 0, "colores": [Color("#6fb4d6")], "color2": Color("#f1ede2")},
	# ------------------------------------------------------------ la Lata (MS-07): la mitad de los coches de la calle
	# Floja, ruidosa y blanda; arranca cuando quiere ("tose"), pero se arregla con chatarra y a los golpes.
	"lata": {"nombre": "Lazya Offski", "maletero": 18, "tanque": 39.0, "alcance": 3000.0, "masa": 950.0, "velocidad": 12.5, "aceleracion": 4.8, "vida": 90.0, "bultos": 3, "calle": 22.0,
		"giro": 34.0, "agarre": 0.88, "lateral": 8.2, "frenada": 12.5, "rebote": 0.2, "campo": 0.68, "fragil": 1.45, "ruido": 1.25, "tono": 1.06, "bocina": 1.3,
		"tose": 0.24, "arreglo": 0.4, "chapa": "h", "botin": BOTIN_LATA, "colores": LATA_COLORES, "color2": Color(0.90, 0.85, 0.72)},
	"lata_familiar": {"nombre": "Lazya Napwagon", "maletero": 28, "tanque": 45.0, "alcance": 2900.0, "masa": 1010.0, "velocidad": 12.0, "aceleracion": 4.4, "vida": 95.0, "bultos": 4, "calle": 11.0,
		"giro": 34.0, "agarre": 0.88, "lateral": 8.2, "frenada": 12.5, "rebote": 0.2, "campo": 0.68, "fragil": 1.45, "ruido": 1.25, "tono": 1.06, "bocina": 1.3,
		"tose": 0.24, "arreglo": 0.4, "chapa": "h", "botin": BOTIN_LATA, "colores": LATA_COLORES, "color2": Color(0.90, 0.85, 0.72)},
	"lata_cargada": {"nombre": "Lazya Evictsky", "maletero": 34, "tanque": 39.0, "alcance": 2500.0, "masa": 1120.0, "velocidad": 11.5, "aceleracion": 4.0, "vida": 90.0, "bultos": 6, "calle": 7.0, "altura": 0.75,
		"giro": 34.0, "agarre": 0.88, "lateral": 8.2, "frenada": 12.5, "rebote": 0.2, "campo": 0.68, "fragil": 1.45, "ruido": 1.25, "tono": 1.06, "bocina": 1.3,
		"tose": 0.24, "arreglo": 0.4, "chapa": "h", "botin": BOTIN_LATA, "colores": LATA_COLORES, "color2": Color(0.90, 0.85, 0.72)},
	# ------------------------------------------------------------ autos
	"hatch": {"nombre": "Napsburg Parknyet", "maletero": 14, "tanque": 35.0, "alcance": 3200.0, "masa": 780.0, "velocidad": 13.0, "aceleracion": 6.5,
		"giro": 36.0, "vida": 80.0, "fragil": 1.7, "ruido": 1.05, "tono": 1.12, "bocina": 1.25, "botin": BOTIN_AUTO, "bultos": 2, "calle": 2.5},
	"sedan": {"nombre": "Mondayoff Sickdayov", "maletero": 18, "tanque": 50.0, "masa": 1150.0, "velocidad": 14.0, "vida": 100.0, "botin": BOTIN_AUTO, "bultos": 3, "calle": 2.5},
	"rural": {"nombre": "Nopevo Workov", "maletero": 28, "tanque": 55.0, "masa": 1400.0, "velocidad": 14.0, "aceleracion": 5.6, "frenada": 12.5, "vida": 110.0,
		"tono": 0.95, "botin": BOTIN_AUTO, "bultos": 5, "calle": 2.5},
	"suv": {"nombre": "Hungover Mornink", "maletero": 22, "energia": "electrica", "tanque": 100.0, "alcance": 2300.0, "masa": 1950.0, "velocidad": 16.0, "aceleracion": 7.5,
		"campo": 0.82, "altura": 0.95, "vuelca": true, "vida": 135.0, "ruido": 0.4, "motor": "electrico", "tono": 0.85,
		"botin": BOTIN_AUTO, "bultos": 3, "desventaja": "se_moja", "calle": 1.2},
	"cupe": {"nombre": "Skipwork Slacker V8", "maletero": 8, "tanque": 60.0, "alcance": 1500.0, "masa": 1350.0, "velocidad": 21.0, "aceleracion": 10.0,
		"agarre": 0.72, "derrape": 0.7, "altura": 0.3, "vida": 100.0, "ruido": 1.8, "motor": "v8", "tono": 0.72, "bocina": 0.85,
		"botin": BOTIN_AUTO, "bultos": 1, "calle": 1.5, "colores": [Color(0.62, 0.1, 0.06), Color(0.85, 0.5, 0.08), Color(0.08, 0.08, 0.09), Color(0.12, 0.25, 0.5), Color(0.75, 0.68, 0.2)]},
	"electrico": {"nombre": "Chargelater Voltnyet", "maletero": 20, "energia": "electrica", "tanque": 100.0, "alcance": 3000.0, "masa": 1850.0, "velocidad": 18.0,
		"aceleracion": 11.0, "altura": 0.3, "vida": 110.0, "ruido": 0.35, "motor": "electrico", "botin": BOTIN_AUTO, "bultos": 3,
		"desventaja": "bateria_fuego", "calle": 1.0, "colores": [Color(0.88, 0.9, 0.92), Color(0.08, 0.08, 0.09), Color(0.28, 0.4, 0.5), Color(0.55, 0.1, 0.1)]},
	# ------------------------------------------------------------ chicos
	"monopatin": {"nombre": "Scootnyet", "maletero": 0, "energia": "electrica", "tanque": 100.0, "alcance": 1400.0, "masa": 18.0, "velocidad": 8.0, "aceleracion": 3.5,
		"frenada": 9.0, "giro": 40.0, "campo": 0.35, "inclina": true, "vida": 35.0, "ruido": 0.25, "motor": "electrico", "tono": 1.5, "bocina": 2.2, "luz": 0.45,
		"abierto": true, "atropello": 0.15, "especial": "plegar", "pista": "Fold and carry", "calle": 0.8, "bultos": 0},
	"segway": {"nombre": "Leanski", "maletero": 0, "energia": "electrica", "tanque": 100.0, "alcance": 1500.0, "masa": 45.0, "velocidad": 6.5, "atras": 3.0, "aceleracion": 3.0,
		"frenada": 8.0, "campo": 0.55, "gira_en_el_lugar": true, "vida": 40.0, "ruido": 0.2, "motor": "electrico", "tono": 1.35, "bocina": 2.0, "luz": 0.35,
		"abierto": true, "atropello": 0.2, "calle": 0.6, "bultos": 0},
	"bici_carga": {"nombre": "Pedalazy", "maletero": 10, "energia": "", "masa": 45.0, "velocidad": 7.0, "atras": 1.5, "aceleracion": 2.2, "frenada": 8.0, "giro": 34.0, "campo": 0.6,
		"inclina": true, "vida": 50.0, "ruido": 0.25, "motor": "ninguno", "bocina": 2.6, "luz": 0.4, "abierto": true, "atropello": 0.2,
		"botin": BOTIN_CHICO, "bultos": 2, "calle": 1.6, "colores": PASTEL},
	"silla": {"nombre": "Nostandski", "maletero": 4, "energia": "electrica", "tanque": 100.0, "alcance": 1200.0, "masa": 90.0, "velocidad": 3.2, "atras": 1.6, "aceleracion": 2.0,
		"frenada": 8.0, "campo": 0.4, "gira_en_el_lugar": true, "vida": 55.0, "ruido": 0.15, "motor": "electrico", "tono": 1.2, "bocina": 2.3, "luz": 0.0,
		"abierto": true, "atropello": 0.15, "botin": BOTIN_CHICO, "bultos": 1, "calle": 1.0},
	"golf": {"nombre": "Bourgeoiski", "maletero": 8, "energia": "electrica", "tanque": 100.0, "alcance": 1700.0, "masa": 480.0, "velocidad": 8.0, "aceleracion": 3.8, "frenada": 10.0,
		"giro": 38.0, "campo": 0.85, "altura": 0.8, "vuelca": true, "vida": 60.0, "ruido": 0.25, "motor": "electrico", "tono": 1.1, "bocina": 1.6, "luz": 0.6,
		"abierto": true, "atropello": 0.6, "botin": BOTIN_CHICO, "bultos": 2, "calle": 0.7, "colores": [Color(0.88, 0.87, 0.8), Color(0.2, 0.4, 0.28), Color(0.75, 0.68, 0.5)]},
	"cross": {"nombre": "Oversleepi 125", "maletero": 0, "tanque": 9.0, "alcance": 1700.0, "masa": 110.0, "velocidad": 18.0, "atras": 1.5, "aceleracion": 9.0, "frenada": 13.0, "giro": 34.0,
		"campo": 0.95, "inclina": true, "caballito": 1.0, "vida": 55.0, "ruido": 1.7, "motor": "moto", "tono": 1.55, "bocina": 1.8, "luz": 0.7, "abierto": true, "atropello": 0.35,
		"calle": 2.0, "bultos": 0, "colores": [Color(0.8, 0.3, 0.04), Color(0.1, 0.45, 0.15), Color(0.1, 0.2, 0.6), Color(0.85, 0.75, 0.1)]},
	"sidecar": {"nombre": "Barely Workinov", "maletero": 6, "tanque": 16.0, "alcance": 1900.0, "masa": 290.0, "velocidad": 14.0, "atras": 2.0, "aceleracion": 5.5, "frenada": 11.0, "giro": 30.0,
		"campo": 0.7, "caballito": 0.6, "vida": 70.0, "ruido": 1.35, "motor": "moto", "tono": 0.95, "bocina": 1.4, "luz": 0.8, "abierto": true, "atropello": 0.5,
		"especial": "soltar_sidecar", "pista": "Drop the sidecar", "botin": BOTIN_CHICO, "bultos": 1, "calle": 2.6},
	# ------------------------------------------------------------ graciosos y de campo
	"cortadora": {"nombre": "Grassnap Mowlaterov", "maletero": 4, "tanque": 8.0, "alcance": 1500.0, "masa": 210.0, "velocidad": 4.5, "atras": 2.0, "aceleracion": 2.2, "frenada": 9.0, "giro": 42.0,
		"campo": 1.0, "vida": 70.0, "ruido": 1.2, "motor": "chico", "tono": 0.9, "bocina": 1.7, "luz": 0.45, "abierto": true, "atropello": 0.5,
		"especial": "cuchillas", "pista": "Blades", "calle": 1.0, "bultos": 0, "colores": [Color(0.75, 0.12, 0.06), Color(0.15, 0.4, 0.12), Color(0.85, 0.45, 0.05)]},
	"chocador": {"nombre": "Crashnik", "maletero": 0, "energia": "electrica", "tanque": 100.0, "alcance": 700.0, "masa": 260.0, "velocidad": 8.0, "atras": 4.0, "aceleracion": 5.0, "frenada": 3.5, "giro": 60.0,
		"campo": 0.5, "rebote": 1.05, "altura": 0.2, "vida": 130.0, "fragil": 0.35, "ruido": 0.6, "motor": "electrico", "tono": 0.7, "bocina": 2.1, "luz": 0.5,
		"abierto": true, "atropello": 1.6, "calle": 1.0, "bultos": 0, "colores": [Color(0.75, 0.08, 0.35), Color(0.1, 0.45, 0.75), Color(0.85, 0.65, 0.05), Color(0.4, 0.12, 0.6)]},
	"salchicha": {"nombre": "Maybe Meatski", "maletero": 14, "tanque": 55.0, "alcance": 1900.0, "masa": 1700.0, "velocidad": 13.0, "aceleracion": 4.8, "frenada": 12.0, "altura": 1.0, "vuelca": true, "lateral": 8.0,
		"vida": 115.0, "ruido": 1.3, "tono": 0.88, "bocina": 0.7, "botin": [["l", 0.95, 2, 4], ["a", 0.5, 1, 2], ["t", 0.4, 1, 2]], "bultos": 3, "calle": 0.8,
		"colores": [Color(0.85, 0.62, 0.12), Color(0.75, 0.15, 0.08)]},
	"buggy": {"nombre": "Cheapski Dunebumov", "maletero": 6, "tanque": 25.0, "alcance": 1800.0, "masa": 560.0, "velocidad": 17.0, "aceleracion": 8.5, "agarre": 0.85, "campo": 1.0, "altura": 0.6, "vida": 85.0, "fragil": 1.0,
		"ruido": 1.6, "motor": "moto", "tono": 0.85, "bocina": 1.5, "abierto": true, "atropello": 0.8, "calle": 0.8, "bultos": 1, "botin": BOTIN_CHICO,
		"colores": [Color(0.85, 0.4, 0.05), Color(0.2, 0.5, 0.5), Color(0.8, 0.7, 0.15), Color(0.6, 0.08, 0.08)]},
	"helicoptero": {"nombre": "Kolibri-2 Air Taxi", "maletero": 4, "tanque": 90.0, "alcance": 2600.0, "autonomia": 150.0, "masa": 1100.0, "velocidad": 19.0, "aceleracion": 4.0, "calle": 0.0, "bultos": 1,
		"vida": 90.0, "fragil": 1.4, "ruido": 3.0, "motor": "diesel", "tono": 1.35, "bocina": 0.0, "vuela": true, "botin": BOTIN_CHICO,
		"colores": [Color("#6f7d56"), Color("#7d8a7c")], "color2": Color("#d9d2bd")},
	"tractor": {"nombre": "Yawn Potatov", "maletero": 4, "tanque": 70.0, "alcance": 3500.0, "masa": 3200.0, "velocidad": 6.5, "atras": 3.0, "aceleracion": 2.2, "frenada": 9.0, "giro": 45.0, "campo": 1.0, "altura": 0.8,
		"vida": 190.0, "fragil": 0.6, "atropello": 1.6, "ruido": 1.5, "motor": "diesel", "tono": 0.65, "bocina": 0.9, "luz": 0.8, "abierto": true,
		"especial": "acoplar", "pista": "Hitch / drop trailer", "calle": 1.6, "bultos": 0,
		"colores": [Color(0.66, 0.15, 0.11), Color(0.37, 0.48, 0.39)]},
	"acoplado": {"nombre": "Lazyrus Dragski", "maletero": 40, "energia": "", "masa": 700.0, "velocidad": 0.0, "aceleracion": 0.0, "campo": 1.0, "vida": 120.0, "fragil": 0.5, "ruido": 0.0, "motor": "ninguno",
		"luz": 0.0, "abierto": true, "botin": BOTIN_CARGA, "bultos": 4, "colores": [Color(0.42, 0.3, 0.18), Color(0.3, 0.36, 0.24)]},
	# Tráiler para lanchas: se engancha, se baja al agua de culata y la cama bascula (remolque_vehiculo.gd, VR-04)
	"trailer": {"nombre": "Dry Dock No. 1", "maletero": 6, "energia": "", "masa": 420.0, "velocidad": 0.0, "aceleracion": 0.0, "campo": 1.0, "vida": 120.0, "fragil": 0.5, "ruido": 0.0, "motor": "ninguno",
		"luz": 0.0, "abierto": true, "bultos": 1, "colores": [Color(0.18, 0.37, 0.53), Color(0.55, 0.2, 0.15), Color(0.3, 0.36, 0.24)]},
	# ------------------------------------------------------------ medianos
	"camioneta": {"nombre": "Loadnyet Pickuplater", "maletero": 36, "tanque": 70.0, "masa": 1950.0, "velocidad": 15.0, "aceleracion": 6.2, "campo": 0.88, "altura": 0.8, "vida": 140.0, "fragil": 1.1, "atropello": 1.2,
		"ruido": 1.4, "motor": "diesel", "tono": 0.85, "bocina": 0.9, "botin": BOTIN_CARGA, "bultos": 4, "calle": 5.0,
		"colores": [Color(0.37, 0.48, 0.39), Color(0.56, 0.69, 0.71), Color(0.54, 0.48, 0.31)]},
	"funebre": {"nombre": "Casketski Deadlinov", "maletero": 24, "tanque": 65.0, "alcance": 1900.0, "masa": 1900.0, "velocidad": 13.0, "aceleracion": 4.6, "frenada": 12.0, "vida": 110.0, "ruido": 1.05, "tono": 0.8, "bocina": 0.75,
		"especial": "cajon", "pista": "Open the coffin", "botin": BOTIN_AUTO, "bultos": 2, "calle": 1.2, "colores": [Color(0.03, 0.03, 0.035), Color(0.1, 0.1, 0.11), Color(0.16, 0.08, 0.12)]},
	"patrullero": {"nombre": "Bribemobil Officerov", "maletero": 18, "tanque": 45.0, "tose": 0.08, "arreglo": 0.6, "masa": 1080.0, "velocidad": 16.5, "aceleracion": 7.6, "vida": 125.0, "fragil": 1.1, "ruido": 1.3, "tono": 1.08, "bocina": 1.0,
		"especial": "sirena", "pista": "Siren", "botin": [["k", 0.5, 1, 1], ["v", 0.6, 1, 2], ["a", 0.4, 1, 1], ["x", 0.2, 1, 1], ["r", 0.3, 1, 1]], "bultos": 3, "calle": 3.0,
		"colores": [Color(0.79, 0.60, 0.17)], "color2": Color(0.15, 0.29, 0.53)},
	"ambulancia": {"nombre": "Wuz Alive Maybe Still", "maletero": 26, "tanque": 75.0, "masa": 2900.0, "velocidad": 15.0, "aceleracion": 5.2, "frenada": 13.0, "altura": 0.9, "vida": 155.0, "fragil": 1.0, "golpes_vidrio": 10, "atropello": 1.3,
		"ruido": 1.35, "motor": "diesel", "tono": 0.9, "bocina": 0.95, "especial": "sirena", "pista": "Siren", "botin": BOTIN_MEDICO, "bultos": 4, "calle": 1.8,
		"colores": [Color(0.90, 0.89, 0.82)], "color2": Color(0.66, 0.15, 0.11)},
	"reparto": {"nombre": "Gasnyet Krumbsky", "maletero": 48, "energia": "electrica", "tanque": 100.0, "alcance": 2100.0, "masa": 2600.0, "velocidad": 13.0, "aceleracion": 5.5, "frenada": 13.0, "altura": 0.9,
		"vida": 145.0, "fragil": 1.0, "golpes_vidrio": 10, "atropello": 1.3, "ruido": 0.45, "motor": "electrico", "tono": 0.7, "bocina": 1.0, "botin": BOTIN_CARGA, "bultos": 6,
		"desventaja": "carga_pesa", "calle": 3.0,
		"colores": [Color(0.56, 0.69, 0.71), Color(0.37, 0.48, 0.39)], "color2": Color(0.90, 0.85, 0.72)},
	# ------------------------------------------------------------ grandes
	"bus": {"nombre": "Busnyet Nevercomesky", "maletero": 40, "tanque": 140.0, "alcance": 3000.0, "masa": 8500.0, "velocidad": 13.0, "atras": 3.5, "aceleracion": 3.0, "frenada": 9.0, "giro": 42.0, "altura": 1.0, "campo": 0.5,
		"vida": 280.0, "fragil": 0.6, "golpes_vidrio": 10, "atropello": 2.5, "ruido": 1.8, "motor": "diesel", "tono": 0.6, "bocina": 0.6, "luz": 1.15, "botin": BOTIN_CARGA, "bultos": 6, "calle": 1.4,
		"colores": [Color(0.86, 0.55, 0.05)], "color2": Color(0.05, 0.05, 0.05)},
	"blindado": {"nombre": "Ourmoneyski Vaultnyet", "maletero": 36, "tanque": 160.0, "alcance": 1100.0, "masa": 11000.0, "velocidad": 12.0, "atras": 4.0, "aceleracion": 3.6, "frenada": 11.0, "giro": 38.0, "altura": 0.9, "campo": 0.95,
		"vida": 520.0, "fragil": 0.3, "golpes_vidrio": 0, "atropello": 3.0, "ruido": 2.0, "motor": "diesel", "tono": 0.5, "bocina": 0.65, "luz": 1.1, "botin": BOTIN_MILITAR, "bultos": 5, "calle": 0.4,
		"colores": [Color(0.24, 0.27, 0.17), Color(0.5, 0.43, 0.3)]},
	# ------------------------------------------------------------ agua
	"bote": {"nombre": "Manyana Rowski", "maletero": 8, "energia": "", "masa": 140.0, "velocidad": 3.4, "atras": 1.6, "aceleracion": 2.2, "frenada": 1.4, "agua": true, "rebote": 0.3, "vida": 70.0, "fragil": 0.7, "ruido": 0.2,
		"motor": "ninguno", "bocina": 0.0, "luz": 0.0, "abierto": true, "atropello": 0.2, "bultos": 1, "botin": BOTIN_CHICO, "colores": [Color(0.3, 0.42, 0.42), Color(0.55, 0.2, 0.12), Color(0.8, 0.76, 0.65)]},
	"lancha": {"nombre": "Snooznik", "maletero": 14, "tanque": 45.0, "alcance": 1400.0, "masa": 750.0, "velocidad": 15.0, "atras": 3.0, "aceleracion": 5.5, "frenada": 3.0, "agua": true, "rebote": 0.25, "vida": 90.0, "ruido": 1.5,
		"motor": "moto", "tono": 0.75, "bocina": 0.8, "luz": 0.8, "abierto": true, "bultos": 2, "botin": BOTIN_AUTO},
	"cisne": {"nombre": "Swanski", "maletero": 4, "energia": "", "masa": 180.0, "velocidad": 2.6, "atras": 1.3, "aceleracion": 1.7, "frenada": 1.4, "agua": true, "rebote": 0.45, "vida": 80.0, "fragil": 0.6, "ruido": 0.3,
		"motor": "ninguno", "bocina": 3.0, "luz": 0.0, "abierto": true, "atropello": 0.2, "bultos": 0, "colores": [Color(0.92, 0.91, 0.87)], "color2": Color(0.88, 0.42, 0.06)},
	# ------------------------------------------------------------ tontos
	"inodoro": {"nombre": "Flushnik Turdbo", "maletero": 3, "tanque": 5.0, "alcance": 1100.0, "masa": 85.0, "velocidad": 9.0, "atras": 3.0, "aceleracion": 5.5, "frenada": 7.0, "gira_en_el_lugar": true, "campo": 0.5, "vida": 40.0,
		"fragil": 2.0, "ruido": 1.4, "motor": "chico", "tono": 1.35, "bocina": 1.9, "luz": 0.4, "abierto": true, "atropello": 0.3, "botin": [["t", 1.0, 1, 3]], "bultos": 1, "calle": 0.6,
		"colores": [Color(0.92, 0.92, 0.88), Color(0.85, 0.65, 0.68), Color(0.55, 0.72, 0.66)]},
	"supermercado": {"nombre": "Shopliftski", "maletero": 16, "tanque": 4.0, "alcance": 1000.0, "masa": 60.0, "velocidad": 11.0, "atras": 2.0, "aceleracion": 6.0, "frenada": 5.0, "agarre": 0.55, "giro": 40.0, "campo": 0.35, "vida": 45.0,
		"ruido": 1.6, "motor": "chico", "tono": 1.7, "bocina": 2.4, "luz": 0.0, "abierto": true, "atropello": 0.3, "botin": [["l", 0.9, 1, 4], ["a", 0.6, 1, 2]], "bultos": 2, "calle": 0.7,
		"colores": [Color(0.75, 0.1, 0.08), Color(0.1, 0.35, 0.6)]},
	"cama": {"nombre": "Bednik Zzz", "maletero": 8, "tanque": 12.0, "alcance": 1400.0, "masa": 210.0, "velocidad": 10.0, "atras": 3.0, "aceleracion": 4.5, "frenada": 7.0, "agarre": 0.7, "campo": 0.5, "vida": 65.0, "fragil": 0.9,
		"ruido": 1.2, "motor": "chico", "tono": 1.0, "bocina": 1.5, "luz": 0.4, "abierto": true, "atropello": 0.5, "botin": [["t", 0.9, 1, 3], ["l", 0.3, 1, 1]], "bultos": 1, "calle": 0.6, "colores": PASTEL},
	"zapatilla": {"nombre": "Shoeviet Stinkov", "maletero": 14, "tanque": 30.0, "alcance": 1700.0, "masa": 850.0, "velocidad": 14.0, "aceleracion": 6.5, "agarre": 0.9, "campo": 0.65, "altura": 0.7, "vida": 95.0, "fragil": 0.9,
		"ruido": 1.1, "tono": 1.05, "bocina": 1.35, "abierto": true, "botin": BOTIN_CHICO, "bultos": 2, "calle": 0.7, "colores": [Color(0.75, 0.1, 0.08), Color(0.1, 0.3, 0.65), Color(0.12, 0.5, 0.3)]},
}

## Los repuestos: cuatro y nada más. Todos se sacan de un vehículo y se ponen en otro.
## "pide" es la letra del objeto; "sin" es lo que pasa cuando falta.
const PARTES := {
	"bateria": {"nombre": "Battery", "texto": "no battery", "pide": "y", "segundos": 3.0, "sin": "It won't start without one"},
	"motor": {"nombre": "Engine part", "texto": "broken engine", "pide": "z", "segundos": 5.0, "sin": "It won't start without one"},
	"radiador": {"nombre": "Radiator", "texto": "no radiator", "pide": "d", "segundos": 4.0, "sin": "It starts, but it boils over"},
	"rueda": {"nombre": "Wheel", "texto": "missing wheel", "pide": "w", "segundos": 4.0, "sin": "It limps along at half speed"},
}
## La chapa (golpes, humo, vidrios): un kit de mecánica y queda andando bien.
const ARREGLO_CHAPA := {"pide": "x", "segundos": 7.0}

static var _hechos := {}


## Lo que cuesta arreglarle la chapa a este: {pide, segundos}
static func chapa_de(clave: String) -> Dictionary:
	var d := de(clave)
	return {"pide": d.chapa, "segundos": ARREGLO_CHAPA.segundos * d.arreglo}


## Los datos completos de un vehículo (BASE + lo suyo).
static func de(clave: String) -> Dictionary:
	if not _hechos.has(clave):
		var d: Dictionary = BASE.duplicate()
		d.merge(LISTA.get(clave, {}), true)
		_hechos[clave] = d
	return _hechos[clave]


static func existe(clave: String) -> bool:
	return LISTA.has(clave) and ResourceLoader.exists(CARPETA + clave + ".glb")


## Uno al azar para una calle, según cuánto aparece cada uno.
static func al_azar(azar: RandomNumberGenerator) -> String:
	var total := 0.0
	for c in LISTA:
		if existe(c):
			total += de(c).calle
	var n := azar.randf() * total
	for c in LISTA:
		if existe(c):
			n -= de(c).calle
			if n <= 0.0 and de(c).calle > 0.0:
				return c
	return "lata"


## Qué repuestos lleva cada uno: los eléctricos, los livianos (se enfrían
## con aire) y los barcos no tienen radiador, los barcos no tienen ruedas
## y los que andan a pulmón solo tienen ruedas.
static func partes_de(clave: String) -> PackedStringArray:
	var d := de(clave)
	var lista := PackedStringArray()
	if d.energia != "":
		lista.append("bateria")
		lista.append("motor")
		if d.energia == "nafta" and d.masa >= 700.0 and not d.agua:
			lista.append("radiador")
	if not d.agua and not d.vuela:
		lista.append("rueda")
	return lista


## Cuánto rinde el tanque (y la batería de los eléctricos) sobre el «alcance» de cada modelo.
## Con 1,0 se acababa en unos minutos de manejo.
const RINDE := 1.5


## En qué estado aparece en la calle. Dos de cada tres se pueden hacer andar (el
## resto son ruinas) y más o menos uno de cada tres anda tal cual está.
## Devuelve {estado, salud, faltan (repuestos), energia (0 a 1), roto (0 a 1)}
static func estado_al_azar(clave: String, azar: RandomNumberGenerator) -> Dictionary:
	var n := azar.randf()
	if n < 0.33:
		# 0.08 ardiendo · 0.10 explotado · 0.15 quemado hace tiempo
		var e := "ardiendo" if n < 0.08 else ("explotado" if n < 0.18 else "quemado")
		return {"estado": e, "salud": 0.0, "faltan": [], "energia": 0.0, "roto": 1.0}
	var sano := azar.randf() < 0.32
	# lo normal es que falte uno; a veces ninguno, a veces dos y rara vez tres
	var cuantas := 0
	var a := azar.randf()
	if sano:
		cuantas = 1 if a < 0.25 else 0
	else:
		cuantas = 0 if a < 0.28 else (1 if a < 0.80 else (2 if a < 0.95 else 3))
	var quedan := Array(partes_de(clave))
	var faltan: Array = []
	while cuantas > 0 and not quedan.is_empty():
		faltan.append(quedan.pop_at(azar.randi_range(0, quedan.size() - 1)))
		cuantas -= 1
	var energia := 0.0 if azar.randf() < 0.33 else azar.randf_range(0.2, 0.7)
	return {"estado": "sano" if sano else "golpeado", "salud": azar.randf_range(0.85, 1.0) if sano else azar.randf_range(0.35, 0.7),
		"faltan": faltan, "energia": energia, "roto": azar.randf_range(0.0, 0.12) if sano else azar.randf_range(0.3, 0.8)}
