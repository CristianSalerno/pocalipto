extends RefCounted
## OTRAS PERSONAS VIVAS que andan por el mapa (Fase 3B).
## Para añadir más, copia una persona y cambia los datos. Salen las primeras CUANTOS de la lista.
##
## Datos de cada persona:
##   nombre, ropa (color de camiseta), pantalon (color), gafas (sí o no)
##   frases:       rumores que te cuenta si le preguntas "¿Qué sabes de por aquí?"
##   caracter:     "amable", "desconfiado" u "hostil" (cambia cómo te saluda y cuánto se fía al principio)
##   presentacion: lo que dice si le preguntas "¿Quién eres?"
##   pide:         letra del objeto que necesita (ver datos/objetos.gd: a = agua, l = lata, v = venda...)
##   pide_frase:   cómo te lo pide
##   gracias:      lo que dice si se lo das
##   regalo:       lo que te da a cambio: {"tipo": letra del objeto, "cuantos": cantidad}
##   sexo:         "mujer" u "hombre" (el muñeco es como el protagonista, pero de mujer o de hombre)
##   aspecto:      cómo es: peinado ("rizos", "corto", "rapado", "calvo", "melena", "coleta" o "moño"),
##                 barba ("bigote", "barba", "perilla" o ""), piel, pelo, mochila (true/false)...
##                 (ver scripts/3d/guido_caricatura.gd)
##   receta:       cómo es con los personajes nuevos (ver datos/personajes/receta.gd)
##   refugio (opcional): true si vive en su propio refugio en el campo (scripts/3d/refugio_3d.gd).
##                 Lo va construyendo poco a poco y guarda provisiones en un baúl.
## Los saludos y las respuestas comunes están en scripts/3d/conversacion.gd.

const CUANTOS := 3

const LISTA := [
	{"nombre": "Marta", "ropa": Color(0.55, 0.18, 0.16), "pantalon": Color(0.2, 0.22, 0.3), "gafas": false,
		"receta": {"cuerpo": "gorda", "cara": "pera", "piel": "#e8b896", "ojos": "#5b6e3a", "pelo": "coleta", "color_pelo": "#5a3826", "cejas": "finas", "lentes": "", "sombrero": "", "torso": "telogreika", "color_torso": "#7a2c26", "piernas": "acolchado", "color_piernas": "#2f3646", "pies": "valenki", "color_pies": "#6f6a60", "espalda": "", "nariz": "papa", "cachetes": "inflados", "marca": "ojeras", "tatuaje": "mama", "lugar_tatuaje": "antebrazo_der", "cuello": "bufanda", "color_cuello": "#c9a33a", "manos": "mitones", "color_manos": "#4a4b50"},
		"frases": ["Don't come too close. I don't know if you've been bitten.", "I'm looking for cans. The houses up the street are already empty.", "They say there are people at the gas station. I don't trust it."],
		"caracter": "desconfiado",
		"presentacion": "Marta. I was a nurse at the health centre... until there was no health centre anymore.",
		"pide": "v", "pide_frase": "I cut myself on some glass and the wound won't close. A bandage would save me.",
		"gracias": "...Thank you. Really. I didn't think anyone helped anyone anymore.",
		"regalo": {"tipo": "k", "cuantos": 1},
		"sexo": "mujer", "aspecto": {"peinado": "coleta", "barba": "", "pelo": Color("#5a3826"), "piel": Color("#e3ad8a"), "mochila": false}},
	{"nombre": "Tomás", "ropa": Color(0.25, 0.4, 0.25), "pantalon": Color(0.35, 0.3, 0.22), "gafas": true,
		"receta": {"cuerpo": "neutro", "cara": "comun", "piel": "#dba178", "ojos": "#7e99a6", "pelo": "costados", "color_pelo": "#9b8a7a", "cejas": "gruesas", "barba": "barba", "color_barba": "#9b8a7a", "lentes": "cuadrados", "sombrero": "ushanka", "torso": "tapado", "color_torso": "#3d4a38", "piernas": "jean", "color_piernas": "#5c4a36", "pies": "botas", "color_pies": "#61534c", "espalda": "mochila", "color_espalda": "#8a6a42", "nariz": "larga", "orejas": "grandes", "forma_ojos": "caidos", "menton": "hundido", "marca": "pecas", "color_sombrero": "#4b3a2a", "cuello": "", "manos": "guantes", "color_manos": "#5c4a36"},
		"frases": ["Do you hear the radio at night too?", "I used to be a teacher. Now I count cans.", "The infected follow noise. Don't even think about running at night."],
		"caracter": "amable",
		"presentacion": "Tomás. I taught history at the high school. Now we're the ones writing history, eh?",
		"pide": "l", "pide_frase": "I haven't had a hot meal in a week. Or a cold one, really. Can you spare a can?",
		"gracias": "A whole can! You're a star. Here, this is no use to me.",
		"regalo": {"tipo": "c", "cuantos": 20},
		"sexo": "hombre", "aspecto": {"peinado": "calvo", "barba": "barba", "pelo": Color("#8d8680"), "piel": Color("#d79d7a"), "mochila": true}},
	{"nombre": "Lucía", "ropa": Color(0.2, 0.3, 0.55), "pantalon": Color(0.15, 0.15, 0.17), "gafas": false,
		"receta": {"cuerpo": "flaca", "cara": "caballo", "piel": "#c58a62", "ojos": "#2a1a10", "pelo": "melena", "color_pelo": "#1a1414", "cejas": "gruesas", "lentes": "", "sombrero": "gorro", "torso": "deportiva", "color_torso": "#2f5a8c", "piernas": "jogging", "color_piernas": "#2a2b30", "pies": "zapatillas", "color_pies": "#d98a9c", "espalda": "mochila", "color_espalda": "#7a4c8c", "nariz": "ganchuda", "boca": "carnosa", "forma_ojos": "separados", "marca": "lunares", "tatuaje": "delfin", "lugar_tatuaje": "pierna_der", "color_sombrero": "#d98a9c", "cuello": "", "manos": "mitones", "color_manos": "#7a4c8c"},
		"frases": ["Do you have water? I've been drinking from a puddle for two days.", "When night falls I hide and hold my breath.", "If you have a safe house... maybe we could help each other."],
		"caracter": "amable",
		"presentacion": "Lucía. I lived on the third floor with my cat. The cat's still alive. Me, more or less.",
		"pide": "a", "pide_frase": "Water. Please. Anything, even just one bottle.",
		"gracias": "Oh... that feels so good. Thank you. Here, I found this in a garage.",
		"regalo": {"tipo": "m", "cuantos": 4},
		"sexo": "mujer", "aspecto": {"peinado": "melena", "barba": "", "pelo": Color("#1f1a1c"), "piel": Color("#c98e66"), "mochila": true}},
	{"nombre": "Ruiz", "ropa": Color(0.45, 0.42, 0.38), "pantalon": Color(0.25, 0.27, 0.22), "gafas": false,
		"receta": {"cuerpo": "flaco", "cara": "huesuda", "piel": "#a5704b", "ojos": "#2a1a10", "pelo": "rapado", "color_pelo": "#302321", "cejas": "unicejo", "barba": "chiva", "color_barba": "#302321", "lentes": "", "sombrero": "ushanka_abajo", "torso": "telogreika", "color_torso": "#4a4636", "piernas": "jean", "color_piernas": "#3d5a3a", "pies": "botas", "color_pies": "#202022", "espalda": "mochila", "color_espalda": "#2f3036", "nariz": "torcida", "cachetes": "hundidos", "boca": "finita", "marca": "cicatriz", "tatuaje": "alambre", "lugar_tatuaje": "hombro_der", "color_sombrero": "#2f3036", "manos": "guantes", "color_manos": "#202022"},
		"frases": ["This is mine. Go look somewhere else.", "The Crows are taking over the streets up north.", "I'm hungry, not in the mood to chat."],
		"caracter": "hostil",
		"presentacion": "The name's Ruiz. That's all you need to know.",
		"pide": "l", "pide_frase": "Anything? Food. If you don't have food, we've got nothing to talk about.",
		"gracias": "Hmm. Fine. Maybe you're not so useless. Here, scrap. It'll be good for something.",
		"regalo": {"tipo": "h", "cuantos": 3},
		"sexo": "hombre", "aspecto": {"peinado": "rapado", "barba": "perilla", "pelo": Color("#2b2421"), "piel": Color("#b97f5c"), "mochila": true}},
	{"nombre": "Elena", "ropa": Color(0.5, 0.45, 0.2), "pantalon": Color(0.3, 0.25, 0.2), "gafas": true,
		"receta": {"cuerpo": "gorda", "cara": "comun", "piel": "#e8b896", "ojos": "#3f6f8c", "pelo": "coleta", "color_pelo": "#9b8a7a", "cejas": "gruesas", "lentes": "redondos", "sombrero": "gorro", "color_sombrero": "#8c2f2a", "torso": "piel", "color_torso": "#6b4f37", "piernas": "jean", "color_piernas": "#5c4a36", "pies": "valenki", "color_pies": "#5d5a55", "espalda": "", "nariz": "chata", "boca": "torcida", "menton": "ancho", "orejas": "chicas", "marca": "nariz_roja", "cuello": "bufanda", "color_cuello": "#8c2f2a", "manos": "mitones", "color_manos": "#5f7a63"},
		"frases": ["I built this house on my own, plank by plank.", "Don't touch my chest. I mean it.", "At night I lock the door and don't open it for anyone."],
		"caracter": "desconfiado",
		"presentacion": "Elena. I was a carpenter. Now I build shelters... mine, for now.",
		"pide": "c", "pide_frase": "I've run out of nails. With a few more I could finish the north wall.",
		"gracias": "Nails! Now we're talking. Here, I have spare ones of these.",
		"regalo": {"tipo": "m", "cuantos": 6},
		"sexo": "mujer", "aspecto": {"peinado": "moño", "barba": "", "pelo": Color("#9b8a7a"), "piel": Color("#e0a985"), "mochila": false},
		"refugio": true},
	{"nombre": "Paco", "ropa": Color(0.2, 0.35, 0.4), "pantalon": Color(0.25, 0.25, 0.3), "gafas": false,
		"receta": {"cuerpo": "enano", "cara": "frentudo", "piel": "#dba178", "ojos": "#4d301a", "pelo": "corto", "color_pelo": "#302321", "cejas": "gruesas", "barba": "bigote", "color_barba": "#302321", "lentes": "", "sombrero": "ushanka", "color_sombrero": "#6b4f37", "torso": "telogreika", "color_torso": "#1f3a4a", "piernas": "acolchado", "color_piernas": "#424653", "pies": "ojotas", "color_pies": "#a8261c", "espalda": "", "orejas": "voladoras", "boca": "trompa", "forma_ojos": "saltones", "marca": "granos", "tatuaje": "no_regerts", "lugar_tatuaje": "antebrazo_izq", "cuello": "bufanda", "color_cuello": "#8d8a82"},
		"frases": ["My shelter isn't pretty, but it holds up.", "If you're here to steal, go back the way you came.", "Every day I add another plank. One day it'll be a castle."],
		"caracter": "amable",
		"presentacion": "Paco. I had a motorbike workshop. Now I have a shelter, which is more useful.",
		"pide": "h", "pide_frase": "I need scrap to reinforce the door. Got any?",
		"gracias": "This is perfect. Have some cans, I've got plenty.",
		"regalo": {"tipo": "l", "cuantos": 2},
		"sexo": "hombre", "aspecto": {"peinado": "corto", "barba": "bigote", "pelo": Color("#3b2a22"), "piel": Color("#d59a75"), "mochila": false},
		"refugio": true},
]


## Los de siempre y, detrás, la gente de las aldeas (datos/aldeas.gd). Para buscar a alguien por su nombre
## o por su número (online). LISTA sigue siendo solo la gente suelta: los que salen al azar por el barrio.
static var _todos: Array = []

static func todos() -> Array:
	if _todos.is_empty():
		_todos = LISTA + load("res://datos/aldeas.gd").gente()
	return _todos
