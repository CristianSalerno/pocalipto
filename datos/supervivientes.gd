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
## Los saludos y las respuestas comunes están en scripts/3d/conversacion.gd.

const CUANTOS := 3

const LISTA := [
	{"nombre": "Marta", "ropa": Color(0.55, 0.18, 0.16), "pantalon": Color(0.2, 0.22, 0.3), "gafas": false,
		"frases": ["No te acerques mucho. No sé si estás mordido.", "Busco latas. Las casas de la calle de arriba ya están vacías.", "Dicen que en la gasolinera hay gente. No me fío."],
		"caracter": "desconfiado",
		"presentacion": "Marta. Era enfermera en el centro de salud... hasta que dejó de haber centro de salud.",
		"pide": "v", "pide_frase": "Me corté con un cristal y no se me cierra la herida. Una venda me salvaría.",
		"gracias": "...Gracias. De verdad. No esperaba que nadie ayudara a nadie a estas alturas.",
		"regalo": {"tipo": "k", "cuantos": 1}},
	{"nombre": "Tomás", "ropa": Color(0.25, 0.4, 0.25), "pantalon": Color(0.35, 0.3, 0.22), "gafas": true,
		"frases": ["¿Tú también oyes la radio por las noches?", "Yo era profesor. Ahora cuento latas.", "Los infectados siguen el ruido. Ni se te ocurra correr de noche."],
		"caracter": "amable",
		"presentacion": "Tomás. Daba clase de historia en el instituto. Ahora la historia la estamos escribiendo nosotros, ¿eh?",
		"pide": "l", "pide_frase": "No como nada caliente desde hace una semana. Bueno, ni frío. ¿Te sobra una lata?",
		"gracias": "¡Una lata entera! Eres un sol. Toma, esto a mí no me sirve de nada.",
		"regalo": {"tipo": "c", "cuantos": 20}},
	{"nombre": "Lucía", "ropa": Color(0.2, 0.3, 0.55), "pantalon": Color(0.15, 0.15, 0.17), "gafas": false,
		"frases": ["¿Tienes agua? Llevo dos días bebiendo de un charco.", "Cuando cae la noche me escondo y no respiro.", "Si tienes una casa segura... a lo mejor podríamos ayudarnos."],
		"caracter": "amable",
		"presentacion": "Lucía. Vivía en un tercero con mi gata. La gata sigue viva. Yo, más o menos.",
		"pide": "a", "pide_frase": "Agua. Por favor. Lo que sea, aunque sea una botella.",
		"gracias": "Ay... qué bien sienta. Gracias. Toma, encontré esto en un garaje.",
		"regalo": {"tipo": "m", "cuantos": 4}},
	{"nombre": "Ruiz", "ropa": Color(0.45, 0.42, 0.38), "pantalon": Color(0.25, 0.27, 0.22), "gafas": false,
		"frases": ["Esto es mío. Vete a buscar a otra parte.", "Los Cuervos se están quedando con las calles del norte.", "Tengo hambre, no ganas de charlar."],
		"caracter": "hostil",
		"presentacion": "Me llamo Ruiz. Y con eso te basta.",
		"pide": "l", "pide_frase": "¿Algo? Comida. Si no traes comida, no tenemos nada de qué hablar.",
		"gracias": "Hmm. Vale. Quizá no seas tan inútil. Toma, chatarra. Para algo servirá.",
		"regalo": {"tipo": "h", "cuantos": 3}},
]
