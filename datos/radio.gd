extends RefCounted
## RADIO UNANIMIDAD (23/12/2026): lo que dice el locutor (y los altavoces de la calle).
## Cada texto tiene su voz en assets/audio/radio/voz/<id>.ogg (tools/propaganda/locutor.py la hace leyendo este archivo).
## Para cambiar una voz por otra grabada: pon otro .ogg con el mismo nombre. Si no hay archivo, sale solo el texto.
## Las CANCIONES están en datos/radio_canciones.gd.
## calle = true: también lo dicen los altavoces. dia = desde qué día puede salir.

const EMISORA := "Radio Unanimity"

const LOCUTOR := [
	{"id": "n35", "texto": "You are listening to Radio Unanimity. There is no other station. We checked."},
	{"id": "n01", "texto": "Good morning, comrades. The plant did not explode. It has simply expanded.", "calle": true},
	{"id": "n02", "texto": "Today's weather: warm, green, with light ash in the afternoon. Do not eat the snow."},
	{"id": "n03", "texto": "The bread queue has reached the next town. The next town has also run out of bread.", "calle": true},
	{"id": "n04", "texto": "Production of shoes rose forty percent. All of them are for the left foot."},
	{"id": "n05", "texto": "Money belongs to everyone. If you have a coin, the dead will kindly remind you.", "calle": true},
	{"id": "n06", "texto": "Citizens who glow at night are asked to stand near the road. This saves on street lamps.", "calle": true},
	{"id": "n07", "texto": "Auto Lata. The people's car. It is mostly a car. Waiting time: eleven years."},
	{"id": "n08", "texto": "Vodka Pueblo. It cleans the wound, the engine and the memory."},
	{"id": "n09", "texto": "Collective Mattress. One bed, nine comrades, no secrets."},
	{"id": "n10", "texto": "Truth toilet paper. Yesterday's news, today's comfort."},
	{"id": "n11", "texto": "Radiation is at a normal level. We have changed the word normal.", "calle": true},
	{"id": "n12", "texto": "Contest! Guess how many people work at the ministry. Correct answer: about half."},
	{"id": "n13", "texto": "The winner of last week's contest has been found. He is no longer hiding.", "dia": 2},
	{"id": "n14", "texto": "Lost: one dog, two heads. Answers to both names."},
	{"id": "n15", "texto": "If your neighbour bites, fill in form twelve. If he bites again, use the other side.", "calle": true},
	{"id": "n16", "texto": "There is no shortage of meat. There is a surplus of patience."},
	{"id": "n17", "texto": "The five year plan was completed in four. Nobody remembers what it was."},
	{"id": "n18", "texto": "Reminder: death is not a valid reason to miss work.", "calle": true},
	{"id": "n19", "texto": "Tomorrow will be better than the day after tomorrow.", "calle": true},
	{"id": "n20", "texto": "Iodine tablets are available at the pharmacy. The pharmacy is not available."},
	{"id": "n21", "texto": "Ask not what is in the soup. The soup does not ask about you."},
	{"id": "n22", "texto": "Warning: acid rain. It is good for the potatoes. It is not good for the hats."},
	{"id": "n23", "texto": "The doctor will see you now. He has been dead since Tuesday, but he is very dedicated."},
	{"id": "n24", "texto": "This hour's silence was brought to you by the Ministry of Noise."},
	{"id": "n25", "texto": "The lift is broken. Please use the lift in the other building."},
	{"id": "n26", "texto": "Everyone is equal. Some are waiting inside.", "calle": true},
	{"id": "n27", "texto": "Your opinion matters to us. It is already on file.", "calle": true},
	{"id": "n28", "texto": "The beach is open. Do not touch the water, the sand, or the fish with legs."},
	{"id": "n29", "texto": "Comrade Tax reminds you: he only takes half. He takes it twice."},
	{"id": "n30", "texto": "The following song was approved by the committee. Please enjoy it with both hands visible."},
	{"id": "n31", "texto": "Street party tonight. Attendance is free and compulsory.", "calle": true},
	{"id": "n32", "texto": "If you hear scratching at the door, do not open. It is the census.", "calle": true},
	{"id": "n33", "texto": "The clock in the square is correct again. Set your life accordingly."},
	{"id": "n34", "texto": "A worker lost his hand in the machine. The hand has been promoted.", "dia": 2},
	{"id": "n36", "texto": "Bedtime, comrades. Dream only in the colours provided."},
]

## EL PARTE DEL DÍA (campaña, 23/12/2026): lo primero que cuenta el locutor en cada tanda de noticias. El del día en
## que estés o, si ese día no tiene, uno de los últimos (los que van con dia = 0), que valen siempre.
const PARTES := [
	{"id": "c01", "texto": "Day one of the new plan. The last plan is not missing. It is resting.", "dia": 1},
	{"id": "c02", "texto": "Day two. The committee thanks those who are still alive. It was not expected.", "dia": 2},
	{"id": "c03", "texto": "Day three. More comrades are walking to the plant. They say they forgot something.", "dia": 3},
	{"id": "c04", "texto": "Day four. Radiation has exceeded its quota. Bread will be asked to do the same.", "dia": 4},
	{"id": "c05", "texto": "Day five. The queue at the plant gate is long. Not everyone in it is waiting.", "dia": 5},
	{"id": "c06", "texto": "Day six. The lid of the reactor is still missing. Please check at home.", "dia": 6},
	{"id": "c07", "texto": "Day seven. The first week is completed. The week will receive a medal.", "dia": 7},
	{"id": "c08", "texto": "There are more comrades near the plant again. This is called growth.", "dia": 0},
	{"id": "c09", "texto": "The plant is still open. That is the problem.", "dia": 0},
	{"id": "c10", "texto": "A form is waiting at the plant. It has been waiting for years. So have we.", "dia": 0},
]


static func parte(dia: int) -> Dictionary:
	var siempre: Array = PARTES.filter(func(p): return p.dia == 0)
	for p in PARTES:
		if p.dia == dia:
			return p
	return siempre[dia % siempre.size()]

