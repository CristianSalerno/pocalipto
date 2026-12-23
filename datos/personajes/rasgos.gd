class_name RasgosPersonaje
extends RefCounted
## Ventajas y desventajas de cada elección. Todo lo que da algo, quita algo (entre 5 y 20 %).
## El color de piel, de ojos, de pelo o de ropa no cambia nada.
##
## numeros(receta) devuelve multiplicadores (1.0 = como siempre). El juego los lee con Personajes.rasgo("número").
## Dónde va cada uno (líneas del 22/12/2026, pueden correrse):
##   velocidad     scripts/3d/jugador_3d.gd:445 vel_andar() y :453 vel_agachado() -> multiplicar lo que devuelven
##   correr        scripts/3d/jugador_3d.gd:449 vel_correr() -> multiplicar
##   cansancio     scripts/3d/jugador_3d.gd:229 (correr), :365 (saltar), :403 (golpear) -> multiplicar lo que se gasta
##   recuperacion  scripts/supervivencia.gd:85 var ritmo := ENERGIA_RECUPERACION -> multiplicar
##   dano          scripts/3d/mundo_3d.gd:1451 sumar("salud", -dano) -> multiplicar el daño (1.1 = duele más)
##   curacion      scripts/supervivencia.gd:65 CURACION_POR_HORA -> multiplicar
##   hambre        scripts/supervivencia.gd:57 HAMBRE_POR_HORA -> multiplicar
##   sed           scripts/supervivencia.gd:58 SED_POR_HORA -> multiplicar
##   frio          scripts/3d/jugador_agua.gd:177 FRIO_POR_HORA -> multiplicar
##   carga         scripts/mochila.gd peso_maximo() -> multiplicar
##   ruido         scripts/3d/jugador_3d.gd:466 _ruido_base() (lo oye enemigo_3d.gd:534) -> multiplicar
##   visible       scripts/3d/sigilo.gd:85 (lo usa enemigo_3d.gd:417) -> multiplicar antes del clampf
##   golpe         scripts/3d/jugador_3d.gd:416 DANO_PALA / DANO_GOLPE -> multiplicar
##   alcance       scripts/3d/jugador_3d.gd:405 var alcance -> multiplicar
## No hay "vida" (la salud máxima es fija, 100: se usa "dano") ni "agarre" (los infectados no agarran al jugador).

const NUMEROS := ["velocidad", "correr", "cansancio", "recuperacion", "dano", "curacion", "hambre", "sed", "frio",
	"carga", "ruido", "visible", "golpe", "alcance"]

## lugar -> opción -> [[bueno, texto en pantalla, {número: multiplicador}]...]
const RASGOS := {
	"cuerpo": {
		"neutro": [[true, "Painfully average: infected look right past you", {"visible": 0.93}],
			[false, "Painfully average: punches like a mild opinion", {"golpe": 0.95}]],
		"gordo": [[true, "Built-in airbag: hits hurt less", {"dano": 0.85}], [true, "Throws that weight around", {"golpe": 1.1}],
			[false, "Running is a rumor", {"correr": 0.9, "cansancio": 1.1}], [false, "Second breakfast is not optional", {"hambre": 1.15}]],
		"flaco": [[true, "Legs for days: runs fast", {"correr": 1.1}], [true, "Arms for weeks: longer reach", {"alcance": 1.1}],
			[false, "Folds like a lawn chair", {"dano": 1.15}], [false, "Can barely lift a grudge", {"carga": 0.88}]],
		"enano": [[true, "Below eye level: harder to spot", {"visible": 0.85}], [true, "Runs on crumbs", {"hambre": 0.9}],
			[false, "Short legs, long road", {"velocidad": 0.95, "correr": 0.93}], [false, "Shorter reach", {"alcance": 0.9}]],
		"gorda": [[true, "Carries the whole family's groceries", {"carga": 1.15}], [true, "Cozy: shrugs off the cold", {"frio": 0.8}],
			[false, "Everybody hears it coming", {"ruido": 1.1}], [false, "Gets thirsty just thinking about it", {"sed": 1.1}]],
		"flaca": [[true, "Walks like a cat", {"ruido": 0.88}], [true, "Light on those feet", {"velocidad": 1.05}],
			[false, "Hits like a strongly worded letter", {"golpe": 0.88}], [false, "Always freezing, even in July", {"frio": 1.2}]],
	},
	"cara": {
		"redonda": [[true, "Cheeks full of emergency snacks", {"hambre": 0.95}], [false, "Shines in the moonlight", {"visible": 1.05}]],
		"huesuda": [[true, "Already looks dead: infected hesitate", {"visible": 0.94}], [false, "Heals like a skeleton", {"curacion": 0.88}]],
		"pera": [[true, "Low center of gravity: tires less", {"cansancio": 0.95}], [false, "Loud chewer", {"ruido": 1.05}]],
		"caballo": [[true, "Horse lungs: catches breath faster", {"recuperacion": 1.08}], [false, "Drinks like one too", {"sed": 1.08}]],
		"frentudo": [[true, "Devastating headbutt energy", {"golpe": 1.06}], [false, "That forehead reflects headlights", {"visible": 1.06}]],
	},
	"pelo": {
		"": [[true, "Aerodynamic", {"correr": 1.05}], [false, "Loses heat through the dome", {"frio": 1.1}]],
		"melena": [[true, "Natural scarf", {"frio": 0.9}], [false, "Hair in the eyes, always", {"golpe": 0.95}]],
		"rulos": [[true, "Curls cushion the blow", {"dano": 0.95}], [false, "Recognizable silhouette", {"visible": 1.05}]],
		"coleta": [[true, "Hair tied, means business", {"cansancio": 0.95}], [false, "It swishes. Audibly.", {"ruido": 1.05}]],
		"costados": [[true, "Nothing left to lose: takes it better", {"dano": 0.95}], [false, "Bad knees came with the haircut", {"velocidad": 0.96}]],
	},
	"cejas": {
		"unicejo": [[true, "Intimidating glare", {"golpe": 1.05}], [false, "Frowning burns calories", {"hambre": 1.05}]],
	},
	"barba": {
		"bigote": [[true, "Saves soup for later", {"hambre": 0.95}], [false, "Whistles when breathing", {"ruido": 1.05}]],
		"barba": [[true, "Face blanket", {"frio": 0.88}], [false, "Itchy: never quite rests", {"recuperacion": 0.94}]],
		"chiva": [[true, "Unearned confidence", {"golpe": 1.05}], [false, "Nobody feels like patching you up", {"curacion": 0.92}]],
	},
	"lentes": {
		"redondos": [[true, "Actually sees what they're hitting", {"golpe": 1.06}], [false, "Glints in the dark", {"visible": 1.05}]],
		"cuadrados": [[true, "Judges distance like an engineer", {"alcance": 1.06}], [false, "Constantly pushing them up", {"cansancio": 1.05}]],
	},
	"sombrero": {
		"gorra": [[true, "Shade for the face: harder to spot", {"visible": 0.95}], [false, "Sweaty forehead", {"sed": 1.05}]],
		"ushanka": [[true, "Fur hat, approved by the committee", {"frio": 0.82}], [false, "Tall hat: hard to miss", {"visible": 1.05}]],
		"ushanka_abajo": [[true, "Ears fully nationalized", {"frio": 0.76}], [false, "Hears nothing, chews louder", {"ruido": 1.06}]],
		"pasamontanas": [[true, "Nobody you know", {"visible": 0.93}], [false, "Breathes own soup all day", {"recuperacion": 0.94}]],
		"gorro": [[true, "Warm ears", {"frio": 0.85}], [false, "Warm everything: gets winded", {"recuperacion": 0.94}]],
		"obrero": [[false, "Bright yellow: visible from the next shift", {"visible": 1.06}]],
		"casco_acero": [[false, "Ears of ice, neck of iron", {"frio": 1.05, "cansancio": 1.05}]],
		"motociclista": [[false, "Fogged up from the inside", {"recuperacion": 0.90}]],
		"olla": [[false, "Rings like a school bell", {"ruido": 1.10}]],
		"colador": [[false, "Excellent ventilation", {"frio": 1.04}]],
	},
	"torso": {
		"remera": [[true, "Breathable cotton", {"recuperacion": 1.05}], [false, "Zero protection against October", {"frio": 1.06}]],
		"musculosa": [[true, "Sun's out, guns out", {"golpe": 1.08}], [false, "Nothing between you and the teeth", {"dano": 1.08}]],
		"telogreika": [[true, "Quilted cotton: teeth get stuck", {"frio": 0.75, "dano": 0.95}], [false, "Built like a mattress", {"velocidad": 0.97}]],
		"tapado": [[true, "Wool to the knees", {"frio": 0.75}], [false, "Flaps when you sprint", {"correr": 0.95}]],
		"piel": [[true, "Three foxes and a cat", {"frio": 0.68}], [false, "Heavy. Moths included", {"cansancio": 1.08}]],
		"deportiva": [[true, "Two stripes: legally faster", {"correr": 1.04}], [false, "Swishes", {"ruido": 1.06}]],
		"camisa": [[true, "Long sleeves, fewer scratches", {"dano": 0.94}], [false, "Dressed for the office, not for cardio", {"cansancio": 1.06}]],
	},
	"piernas": {
		"short": [[true, "Free knees", {"correr": 1.05}], [false, "Cold knees", {"frio": 1.08}]],
		"jean": [[true, "Tough denim", {"dano": 0.95}], [false, "Chafing", {"velocidad": 0.97}]],
		"acolchado": [[true, "Trousers with a duvet inside", {"frio": 0.85}], [false, "Knees do not fully bend", {"correr": 0.96}]],
		"jogging": [[true, "Maximum comfort", {"recuperacion": 1.06}], [false, "Pockets? What pockets", {"carga": 0.95}]],
	},
	"pies": {
		"zapatillas": [[true, "Soft soles", {"ruido": 0.92}], [false, "Kicks like a slipper", {"golpe": 0.96}]],
		"valenki": [[true, "Pressed felt: warm and hushed", {"frio": 0.85, "ruido": 0.92}], [false, "Zero ankle", {"correr": 0.97}]],
		"ojotas": [[true, "Peak comfort", {"recuperacion": 1.06}], [false, "Wet socks by noon", {"frio": 1.08}]],
		"botas": [[true, "Steel toes", {"golpe": 1.08}], [false, "Clomp. Clomp. Clomp.", {"ruido": 1.1}]],
	},
	"espalda": {
		"mochila": [[true, "Room for bad decisions", {"carga": 1.12}], [false, "Big, bouncy and easy to spot", {"visible": 1.05}]],
		"": [[true, "Travels light", {"velocidad": 1.03}], [false, "Everything goes in the pockets", {"carga": 0.92}]],
		# Equipo (datos/objetos_extra/equipo.gd): cuánto cargan va allí; aquí, lo que tienen de malo y de bueno
		"avoska": [[true, "Weighs nothing", {"velocidad": 1.02}], [false, "Everybody sees your groceries", {"visible": 1.10}]],
		"pionero": [[false, "Red: always ready to be seen", {"visible": 1.08}]],
		"cartero": [[false, "Swings when you swing", {"golpe": 0.95}]],
		"veshmeshok": [[false, "Ropes for straps", {"recuperacion": 0.95}]],
		"militar": [[false, "A wardrobe with straps", {"cansancio": 1.15, "visible": 1.10, "velocidad": 0.96}]],
		"liquidador": [[false, "Clanks and clicks", {"ruido": 1.12}]],
	},
	"pecho": {
		"diarios": [[true, "Insulated with good news", {"frio": 0.95}]],
		"alfombra": [[true, "Warm as a living room", {"frio": 0.90}], [false, "It is a carpet", {"velocidad": 0.98, "recuperacion": 0.93}]],
		"cartel": [[false, "Rattles like a tram", {"ruido": 1.12}]],
		"miliciano": [[false, "Steel plates, regulation weight", {"velocidad": 0.97, "cansancio": 1.08}]],
	},
	"cintura": {
		"conscripto": [[false, "Shiny buckle", {"visible": 1.02}]],
		"herramientas": [[false, "Jingles", {"ruido": 1.08}]],
		"canana": [[false, "Bandolier bounce", {"correr": 0.97}]],
	},
}


## Lo que se muestra en pantalla: [{id, texto, bueno, lugar}], en el orden de la receta.
static func lista(receta: Dictionary) -> Array[Dictionary]:
	var s: Array[Dictionary] = []
	for lugar in RASGOS:
		var de_esta: Array = RASGOS[lugar].get(receta.get(lugar, ""), [])
		for i in de_esta.size():
			s.append({"id": "%s_%s_%d" % [lugar, receta.get(lugar, ""), i], "lugar": lugar, "texto": de_esta[i][1], "bueno": de_esta[i][0]})
	return s


## Los multiplicadores ya combinados, siempre con todas las claves de NUMEROS y nunca más de un 30 % arriba o abajo.
static func numeros(receta: Dictionary) -> Dictionary:
	var n := {}
	for clave in NUMEROS:
		n[clave] = 1.0
	for lugar in RASGOS:
		for rasgo in RASGOS[lugar].get(receta.get(lugar, ""), []):
			for clave in rasgo[2]:
				n[clave] *= rasgo[2][clave]
	for clave in n:
		n[clave] = clampf(n[clave], 0.7, 1.3)
	return n
