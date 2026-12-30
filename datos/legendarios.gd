extends RefCounted
## CÓMO SE USA CADA OBJETO LEGENDARIO. El aparato se apoya en el suelo y se abre su panel: hay que hacer los pasos
## en orden. Cada paso es un minijuego de scripts/3d/legendarios/panel_aparato.gd:
##   material   gasta "n" objetos de letra "que"
##   bombear    apretar E muchas veces; la presión se escapa
##   aguja      apretar E con la aguja en la zona verde, "veces" veces
##   dial       elegir una opción (A/D) y confirmar (E); se guarda en "guarda"
##   frecuencia mover con A/D hasta captar la señal y sostenerla
##   codigo     memorizar "largo" flechas y repetirlas
##   ritmo      tocar "largo" flechas a tiempo
##   equilibrio sostener la aguja en la zona verde "seg" segundos
##   llaves     girar las dos llaves a la vez (A y D juntas)
##   objeto     elegir algo de la mochila
## cargas = usos antes de romperse (0 = no se rompe) · fallo = daño al equivocarse · diario = un uso por día.

const Controles = preload("res://scripts/controles.gd")

const CLAVES := ["leg_clima", "leg_tesla", "leg_sputnik", "leg_exo", "leg_samovar", "leg_acordeon", "leg_laika",
	"leg_cohete", "leg_valija", "leg_copiadora"]

## La tecla que el jugador tiene puesta para "reparar" (R de fábrica).
static func tecla_r() -> String:
	return Controles.nombre_tecla(Controles.tecla_principal("reparar", Ajustes.teclas_propias))


static var FICHAS := {
	"leg_clima": {"modelo": "clima", "titulo": "RED OCTOBER SKY", "cargas": 3, "fallo": 6.0,
		"lema": "The Party controls the weather. Now you are the Party.",
		"hace": "Changes the weather for the whole map.",
		"pasos": [
			{"tipo": "material", "que": "n", "n": 1, "texto": "Fill the tank"},
			{"tipo": "bombear", "golpes": 14, "texto": "Pump up the pressure"},
			{"tipo": "dial", "guarda": "clima", "texto": "Choose tomorrow's truth", "opciones": [
				["despejado", "CLEAR"], ["niebla_densa", "THICK FOG"], ["tormenta", "STORM"], ["relampagos", "LIGHTNING"],
				["acida", "ACID RAIN"], ["ventisca", "BLIZZARD"]]},
			{"tipo": "aguja", "veces": 3, "ancho": 0.17, "vel": 0.95, "texto": "Ignite the shell"}]},
	"leg_tesla": {"modelo": "tesla", "titulo": "COMRADE VOLT", "cargas": 0, "fallo": 9.0,
		"lema": "Electricity for everyone. Whether they asked or not.",
		"hace": "Electrocutes every infected within 9 m for 40 seconds.",
		"pasos": [
			{"tipo": "material", "que": "y", "n": 1, "texto": "Connect a car battery"},
			{"tipo": "ritmo", "largo": 10, "paso": 0.62, "texto": "Crank in rhythm"},
			{"tipo": "equilibrio", "seg": 5.0, "zona": 0.24, "texto": "Balance the voltage"}]},
	"leg_sputnik": {"modelo": "sputnik", "titulo": "SPUTNIK-K UPLINK", "cargas": 0, "fallo": 0.0, "diario": true,
		"lema": "It has been waiting for orders since 1961. It is very bored.",
		"hace": "Orbital strike 20 seconds later, right where you point. Once a day.",
		"pasos": [
			{"tipo": "material", "que": "y", "n": 1, "texto": "Power the uplink"},
			{"tipo": "frecuencia", "seg": 2.2, "texto": "Find the satellite"},
			{"tipo": "codigo", "largo": 6, "texto": "Launch code"},
			{"tipo": "dial", "guarda": "lejos", "texto": "Distance ahead of the dish", "opciones": [
				[20.0, "20 M (BRAVE)"], [35.0, "35 M"], [50.0, "50 M"], [70.0, "70 M"], [100.0, "100 M (WISE)"]]}]},
	"leg_exo": {"modelo": "exo", "titulo": "STAKHANOV-5", "cargas": 0, "fallo": 7.0,
		"lema": "Do fourteen men's work. Get one man's soup.",
		"hace": "4 minutes of speed, triple punches and a huge load.",
		"pasos": [
			{"tipo": "material", "que": "y", "n": 1, "texto": "Insert a car battery"},
			{"tipo": "material", "que": "h", "n": 2, "texto": "Replace the worn plates"},
			{"tipo": "codigo", "largo": 5, "texto": "Buckle up in the right order"},
			{"tipo": "aguja", "veces": 4, "ancho": 0.15, "vel": 1.15, "texto": "Start the hydraulics"}]},
	"leg_samovar": {"modelo": "samovar", "titulo": "ETERNAL TEA REACTOR", "cargas": 5, "fallo": 4.0,
		"lema": "Half-life: 24,000 years. Tea time: five minutes.",
		"hace": "One cup heals everything, even radiation. Spill it and it leaks.",
		"pasos": [
			{"tipo": "material", "que": "a", "n": 2, "texto": "Pour in water"},
			{"tipo": "equilibrio", "seg": 8.0, "zona": 0.2, "texto": "Hold the reactor steady"},
			{"tipo": "aguja", "veces": 2, "ancho": 0.12, "vel": 0.9, "texto": "Close the tap in time"}]},
	"leg_acordeon": {"modelo": "acordeon", "titulo": "COMRADE BAYAN", "cargas": 0, "fallo": 0.0,
		"lema": "No one attacks during the national folk dance.",
		"hace": "Every infected within 25 m dances for 30 seconds.",
		"pasos": [
			{"tipo": "codigo", "largo": 4, "texto": "Remember the melody"},
			{"tipo": "ritmo", "largo": 16, "paso": 0.5, "texto": "Play it with soul"}]},
	"leg_laika": {"modelo": "laika", "titulo": "LAIKA-2", "cargas": 0, "fallo": 0.0,
		"lema": "This time she came back.",
		"hace": "A steel dog that bites infected and sniffs out legendary loot.",
		"pasos": [
			{"tipo": "material", "que": "y", "n": 1, "texto": "Give her a heart (car battery)"},
			{"tipo": "frecuencia", "seg": 2.0, "texto": "Tune in to her bark"},
			{"tipo": "codigo", "largo": 5, "texto": "Say the secret words"}]},
	"leg_cohete": {"modelo": "cohete", "titulo": "GAGARIN ROCKET PACK", "cargas": 0, "fallo": 8.0,
		"lema": "Poyekhali! Landing is a problem for the next five-year plan.",
		"hace": "Hold Space to fly. Watch the heat or it cuts out.",
		"pasos": [
			{"tipo": "material", "que": "n", "n": 1, "texto": "Fill it with fuel"},
			{"tipo": "bombear", "golpes": 18, "texto": "Pressurise the tanks"},
			{"tipo": "equilibrio", "seg": 4.0, "zona": 0.22, "texto": "Level the gyroscope"},
			{"tipo": "aguja", "veces": 3, "ancho": 0.14, "vel": 1.2, "texto": "Ignition"}]},
	"leg_valija": {"modelo": "valija", "titulo": "LITTLE COMRADE", "cargas": 1, "fallo": 0.0,
		"lema": "Equality at last: everyone within 60 metres.",
		"hace": "Kills everything within 60 m. You get 60 seconds to run. Single use.",
		"pasos": [
			{"tipo": "codigo", "largo": 7, "texto": "Launch code from Moscow"},
			{"tipo": "llaves", "seg": 2.5, "texto": "Turn both keys together"},
			{"tipo": "aguja", "veces": 3, "ancho": 0.12, "vel": 1.25, "texto": "Arm the core"}]},
	"leg_copiadora": {"modelo": "copiadora", "titulo": "PEOPLE'S PHOTOCOPIER", "cargas": 3, "fallo": 0.0,
		"lema": "From each according to his ability, to each a copy.",
		"hace": "Duplicates one thing from your bag. Three copies of ink left.",
		"pasos": [
			{"tipo": "objeto", "guarda": "objeto", "texto": "Put something on the glass"},
			{"tipo": "material", "que": "papel", "n": 2, "texto": "Load the paper"},
			{"tipo": "equilibrio", "seg": 5.0, "zona": 0.2, "texto": "Calibrate the light"},
			{"tipo": "ritmo", "largo": 8, "paso": 0.6, "texto": "Turn the crank evenly"}]},
}
