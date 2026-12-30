extends RefCounted
## LAS RADIOS (23/12/2026; cuatro emisoras desde el 27/12): lo que dicen los locutores (y los altavoces de la calle).
## Cada texto tiene su voz en assets/audio/radio/voz/<id>.ogg (tools/propaganda/voces_radio.py las hace leyendo este archivo).
## Para cambiar una voz por otra grabada: pon otro .ogg con el mismo nombre. Si no hay archivo, sale solo el texto.
## Las CANCIONES están en datos/radio_canciones.gd.
## calle = true: también lo dicen los altavoces. dia = desde qué día puede salir.

const EMISORA := "Radio Unanimity"

## Las cuatro emisoras, en el orden del botón. "pone": qué suena en cada tanda. "hola": el identificador que la presenta.
const EMISORAS := [
	{"nombre": "Radio Unanimity", "dial": "66.6 FM", "lema": "News, songs and agreement", "hola": "", "pone": ["cancion", "noticias", "anuncio"]},
	{"nombre": "Tractor FM", "dial": "88.8 FM", "lema": "Only music. The tractor insists", "hola": "e02", "pone": ["cancion", "cancion"]},
	{"nombre": "Ad-Free Radio", "dial": "99.9 FM", "lema": "Only ads. The ads are free", "hola": "e03", "pone": ["anuncio", "anuncio", "anuncio", "anuncio"]},
	{"nombre": "Radio It Works", "dial": "101 FM", "lema": "Communism works. Ask anyone. Anyone", "hola": "e04", "pone": ["charla", "charla", "charla"]},
]

## Los identificadores de emisora (los dice cada una cada tanto).
const SALUDOS := [
	{"id": "e02", "texto": "Tractor FM. All music, no talking. This was the talking.", "voz": "musica"},
	{"id": "e03", "texto": "This is Ad-Free Radio. The ads are free. Everything else has a queue.", "voz": "anuncio"},
	{"id": "e04", "texto": "Radio It Works. The station that explains how well it is going.", "voz": "charla"},
]

## ANUNCIOS de las marcas del juego (tools/marcas/hacer_marcas.py). "chica": la letra chica, leída a toda velocidad.
const ANUNCIOS := [
	{"id": "a01", "texto": "The new Lazya Offski! Zero to sixty. Eventually.", "chica": "Sixty not included. Zero is standard."},
	{"id": "a02", "texto": "Lazya Napwagon. Room for five comrades, or one comrade and his furniture.", "chica": "The furniture belongs to everyone."},
	{"id": "a03", "texto": "Napsburg Parknyet. So small, you can park it anywhere. So broken, you already did."},
	{"id": "a04", "texto": "Mondayoff Sickdayov. The only car that calls in sick for you.", "chica": "Doctor's note sold separately."},
	{"id": "a05", "texto": "Nopevo Workov. Does it work? The answer is in the name."},
	{"id": "a06", "texto": "Hungover Mornink. Starts slowly. Makes terrible noises. Just like you.", "chica": "Do not drive the Hungover while hungover."},
	{"id": "a07", "texto": "Skipwork Slacker, with a V8 engine! Eight cylinders. One of them is employed."},
	{"id": "a08", "texto": "Chargelater Voltnyet. One hundred percent electric. Zero percent electricity.", "chica": "Range: the driveway."},
	{"id": "a09", "texto": "Cheapski Dunebumov. Built for sand, mud and unpaid leave."},
	{"id": "a10", "texto": "Loadnyet Pickuplater. It carries one ton of promises.", "chica": "Actual ton arrives next year."},
	{"id": "a11", "texto": "Bribemobil Officerov. You were not speeding, comrade. But you could have been.", "chica": "Payment in coins or cigarettes."},
	{"id": "a12", "texto": "Wuz Alive ambulances, model Maybe Still. We arrive. That is the promise."},
	{"id": "a13", "texto": "Casketski Deadlinov. The last car you will ever share.", "chica": "One careful owner. Many careless passengers."},
	{"id": "a14", "texto": "Busnyet Nevercomesky. Your bus is on its way. It has always been on its way."},
	{"id": "a15", "texto": "Yawn Potatov. The tractor that feeds the nation. The nation is still hungry, but it is a lovely tractor."},
	{"id": "a16", "texto": "Trade in your old Lazya for a new Lazya! It is the same Lazya.", "chica": "Waiting time eleven years. Morning or afternoon? The plumber comes in the morning."},
]

## CHARLAS: vecinos contando lo bien que funciona el comunismo.
const CHARLAS := [
	{"id": "h01", "texto": "People ask me: does communism work? Of course. It is the only one that does.", "voz": "charla"},
	{"id": "h02", "texto": "Before, I had nothing. Now we all have nothing, together. The company is much better.", "voz": "vecina"},
	{"id": "h03", "texto": "Inequality is finished. Yesterday I was dead and my boss was alive. Today, we are both dead.", "voz": "vecino"},
	{"id": "h04", "texto": "My car is everyone's car. I have not seen it since March. I am very proud.", "voz": "vecino"},
	{"id": "h05", "texto": "Unemployment has been solved. We stopped asking.", "voz": "charla"},
	{"id": "h06", "texto": "One man works, and eight billion rest. That is not a flaw. That is efficiency.", "voz": "charla"},
	{"id": "h07", "texto": "I shared my sandwich with the whole building. I now own a crumb. It is a very good crumb.", "voz": "vecina"},
	{"id": "h08", "texto": "In the old system, only the rich had two houses. Now, nobody has a door.", "voz": "vecino"},
	{"id": "h09", "texto": "A listener asks: when will the queue end? Dear listener. The queue is the destination.", "voz": "charla"},
	{"id": "h10", "texto": "My husband bit the neighbour. The neighbour bit me. This is what I call community.", "voz": "vecina"},
	{"id": "h11", "texto": "They said it would never work. And look around you! Nobody is saying that any more.", "voz": "charla"},
	{"id": "h12", "texto": "I gave according to my ability. I received according to my need. It turns out that I need very little.", "voz": "vecino"},
	{"id": "h13", "texto": "We have free healthcare, free housing and free time. The healthcare is mostly the free time.", "voz": "vecina"},
	{"id": "h14", "texto": "Tonight's debate: is it perfect, or only excellent? Both guests agreed. The third guest has left us.", "voz": "charla"},
]

const LOCUTOR := [
	{"id": "n35", "texto": "You are listening to Radio Unanimity. There are four stations. They all agree."},
	{"id": "n01", "texto": "Good morning, comrades. The plant did not explode. It has simply expanded.", "calle": true},
	{"id": "n02", "texto": "Today's weather: warm, green, with light ash in the afternoon. Do not eat the snow."},
	{"id": "n03", "texto": "The bread queue has reached the next town. The next town has also run out of bread.", "calle": true},
	{"id": "n04", "texto": "Production of shoes rose forty percent. All of them are for the left foot."},
	{"id": "n05", "texto": "Money belongs to everyone. If you have a coin, the dead will kindly remind you.", "calle": true},
	{"id": "n06", "texto": "Citizens who glow at night are asked to stand near the road. This saves on street lamps.", "calle": true},
	{"id": "n07", "texto": "Lazya. The people's car. It is mostly a car. Waiting time: eleven years."},
	{"id": "n08", "texto": "Blackoutski Vodka. It cleans the wound, the engine and the memory."},
	{"id": "n09", "texto": "Collective Mattress. One bed, nine comrades, no secrets."},
	{"id": "n10", "texto": "Truth toilet paper. Yesterday's news, today's comfort."},
	{"id": "n11", "texto": "Radiation is at a normal level. We have changed the word normal.", "calle": true},
	{"id": "n12", "texto": "Contest! Guess how many people still work. Correct answer: one."},
	{"id": "n13", "texto": "The winner of last week's contest has been found. He is no longer hiding.", "dia": 2},
	{"id": "n14", "texto": "Lost: one dog, two heads. Answers to both names."},
	{"id": "n15", "texto": "If your neighbour bites, fill in form twelve. If he bites again, use the other side.", "calle": true},
	{"id": "n16", "texto": "There is no shortage of meat. There is a surplus of patience."},
	{"id": "n17", "texto": "The five year plan was completed in four. Nobody remembers what it was."},
	{"id": "n18", "texto": "Reminder: one citizen still works. Please form a queue.", "calle": true},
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
	{"id": "n34", "texto": "The last factory has left the country. We wish it a good conscience.", "dia": 2},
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



## Lo que dice entero (con la letra chica, si tiene).
static func dicho(n: Dictionary) -> String:
	return n.texto + (" " + n.chica if n.has("chica") else "")
