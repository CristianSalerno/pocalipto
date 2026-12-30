extends RefCounted
## CAMPAÑA (23/12/2026): los decretos del Plan Quinquenal (dificultades), las cuotas (el objetivo a pasitos)
## y cómo cambia el mundo con los días. Todo lo que se puede tocar está aquí.

## Los decretos, en el orden en que se desbloquean: cada uno se abre al ganar con el anterior.
## "numeros" son los efectos (los que no salen se quedan como siempre):
##   igualdad  true = todo el mundo sale gordo (tú, los infectados y la gente)
##   prisa     por cuánto se multiplica la velocidad de los infectados que te persiguen (nunca más que tú corriendo)
##   grados    grados de más o de menos en la calle    nieve  nieve que nunca se quita (0 a 1)
##   botin     por cuánto se multiplica la suerte al registrar muebles y maleteros    vodka  lo mismo, solo el vodka
##   huecos    huecos de la mochila (12 = siempre)
const DECRETOS := [
	{"id": "base", "titulo": "THE FIVE-YEAR PLAN", "numero": "Decree Nº 1",
		"frase": "Everything belongs to everyone. That is why there is nothing left.",
		"efecto": "The world as it was approved.",
		"numeros": {}},
	{"id": "igualdad", "titulo": "DECREE OF EQUALITY", "numero": "Decree Nº 2",
		"frase": "All citizens are now equal. The measurement was taken from the Director.",
		"efecto": "Everybody is fat: you, the living and the other ones.",
		"numeros": {"igualdad": true}},
	{"id": "estajanov", "titulo": "STAKHANOVITE SHIFT", "numero": "Decree Nº 3",
		"frase": "The infected have pledged to exceed the quota by 125%. Applaud them while running.",
		"efecto": "Faster infected. You still outrun them. Barely.",
		"numeros": {"prisa": 1.28}},
	{"id": "invierno", "titulo": "ETERNAL WINTER", "numero": "Decree Nº 4",
		"frase": "Spring has been postponed due to lack of personnel.",
		"efecto": "Snow that never melts. Every degree must be earned.",
		"numeros": {"grados": -7.0, "nieve": 0.8}},
	{"id": "raciones", "titulo": "RATIONED VODKA", "numero": "Decree Nº 5",
		"frase": "One bottle per family per plan. Families are being merged to save bottles.",
		"efecto": "Half of what you would find. Almost no vodka.",
		"numeros": {"botin": 0.5, "vodka": 0.2}},
	{"id": "bolsillo", "titulo": "ONE POCKET PER CITIZEN", "numero": "Decree Nº 6",
		"frase": "The second pocket was found to be private property.",
		"efecto": "Your backpack has 4 slots.",
		"numeros": {"huecos": 4}},
	{"id": "todo", "titulo": "THE PLAN IN FOUR YEARS", "numero": "Decree Nº 7",
		"frase": "All decrees at once. Volunteers have already been chosen: you.",
		"efecto": "Everything above, at the same time.",
		"numeros": {"suma": true}},
]

## Las cuotas: el objetivo, en pasitos. Se tachan solas y no hace falta hacerlas en orden.
## "que" lo mira scripts/3d/campana/cuotas.gd.
const CUOTAS := [
	{"id": "carta", "texto": "Read your mail", "corto": "Check the mailbox by the bus stop", "hecha": "One citizen informed."},
	{"id": "pueblo", "texto": "Reach an inhabited place", "corto": "Follow the road to an inhabited place", "hecha": "The inhabitants could not attend."},
	{"id": "comer", "texto": "Eat or drink something", "corto": "Eat or drink something", "hecha": "Consumption goals exceeded."},
	{"id": "arma", "texto": "Obtain a tool of production", "corto": "Find something to swing or shoot", "hecha": "The means of production are in your hands."},
	{"id": "noche", "texto": "Survive one night shift", "corto": "Survive one night", "hecha": "Overtime will not be paid."},
	{"id": "abrigo", "texto": "Assemble the full Plant suit", "corto": "Find the 7 pieces of the Plant suit", "hecha": "Protection approved. It protects the State."},
	{"id": "planta", "texto": "Report to the Plant", "corto": "Reach the Plant. Follow the smoke", "hecha": "You are 1,340 days late."},
	{"id": "sellar", "texto": "Put the lid on the reactor", "corto": "Put the lid on the reactor", "hecha": "The Plan has been fulfilled."},
]
## La cuota "abrigo" con el interruptor "traje_nuclear" apagado (como era antes del traje).
const ABRIGO_ANTES := {"texto": "Get protection for the Plant", "corto": "Find a gas mask, a suit or iodine"}
## Cosas que valen para esa cuota de antes (las que no existan en el juego no cuentan; si no existe ninguna, la cuota no sale).
const PROTECCION := ["mascara_gas", "traje_plomo", "pastillas_yodo"]  # ("yodo" es el de curar heridas: ese no vale)
const CERCA_DE_LA_PLANTA := 95.0  # metros

const CARTA := ["SUMMONS  ·  FORM 27-B", """Comrade citizen:

You are the last citizen who still works. You have been assigned to the Plant, to put the lid back on the reactor. The previous 340 volunteers are no longer reachable.

DIRECTIONS: %s. Look for the smoke. The bus will take you there. The bus does not exist.

DRESS CODE: the white Plant suit, all 7 pieces. It was issued to people who no longer need it. Search them. Come armed.

On the back you will find your quotas. Tick them off yourself: the inspector has been eaten.

This is not an order. Refusal is punished.

       The Committee"""]

## El horario de la parada (se lee de cerca).
const HORARIO := ["ROUTE 5  ·  TIMETABLE", """MONDAY        06:10   (cancelled)
TUESDAY       yes
WEDNESDAY     see Tuesday
THURSDAY      06:10   (last Thursday)
FRIDAY        the bus waits for you
SATURDAY      voluntary walking
SUNDAY        there is no Sunday

Average delay: 4 years.
Waiting here counts as work."""]

const RUMBOS := ["east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east"]

## Cosas que dices al tocar la parada
const BANCO := ["You sit down. The bus is not coming, but now it is not coming comfortably.", "You wait. Productivity rises by 2%.",
	"The bench belongs to everyone. It is very tired."]
const BUZON_VACIO := ["Empty. The postman was also delivered.", "Nothing else. No news is approved news.", "A receipt for your previous summons."]
const LETRERO := ["PLANT: %d km. Somebody has added: \"on foot\".", "The sign has been corrected four times. The Plant has not moved."]
const CIUDADANO := ["He is holding number 4,111. You are next.", "He did not lose his place in the queue.", "His suitcase belongs to everyone. That includes you."]
const TELEFONO := ["Your call is important. You are number 4,112 in the queue.", "\"The Committee is having lunch.\" It has been since the accident.",
	"Somebody breathes. Then asks if you have any change."]

## Lo mínimo que hay en la parada. En el Invierno Eterno, además, ropa.
const REGALO := [["a", 1], ["l", 1]]
const REGALO_FRIO := [["ushanka", 1], ["telogreika", 1]]

## CÓMO CAMBIA EL MUNDO CON LOS DÍAS. Infectados del campo: por cuánto se multiplica la probabilidad de cada trozo.
const CALMA_RADIO := 170.0     # metros alrededor de la parada sin infectados sueltos...
const SIN_COCHES := 110.0  # metros alrededor de la parada sin coches abandonados
const CALMA_DIAS := 1          # ...mientras el día sea este o menos
const PLANTA_RADIO := 750.0    # hasta aquí se nota la cercanía de la planta
const PLANTA_PRIMER_DIA := 1.1
const PLANTA_POR_DIA := 0.13
const PLANTA_MAXIMO := 2.3
const CAMPO_POR_DIA := 0.03    # en el resto del campo, muy poquito
const CAMPO_MAXIMO := 1.5

## Lo que anuncia el parte de cada mañana (del día 2 en adelante). Después del último se repiten los de "SIEMPRE".
const PARTES := {
	2: "The Committee congratulates you on day 2. Nobody had planned for it.",
	3: "More comrades have been seen walking towards the Plant. They say they forgot something.",
	4: "Radiation has exceeded its quota. The bakery will be asked to do the same.",
	5: "The queue at the Plant gate is now 3 km long. Not everybody in it is waiting.",
	6: "The lid of the reactor is still missing. Citizens are asked to check at home.",
	7: "First week completed. The week has been awarded a medal.",
	8: "The smoke is approved for breathing on even days.",
	10: "Day 10. The Plan is on schedule. The schedule has been burned.",
	12: "The Plant is hiring. Previous staff will stay on.",
	15: "Halfway through the month. The other half has been rationed.",
	20: "Day 20. A statue of you is under discussion. It is lying down.",
	30: "One month. The Committee no longer remembers what it sent you to do. You should.",
}
const SIEMPRE := [
	"The number of comrades near the Plant has increased again. This is called growth.",
	"The smoke continues. Fishing in it is forbidden.",
	"The Plant is still open. That is precisely the problem.",
	"Today's quota is the same as yesterday's, plus yesterday's.",
]


static func decreto(id: String) -> Dictionary:
	for d in DECRETOS:
		if d.id == id:
			return d
	return DECRETOS[0]


static func puesto(id: String) -> int:
	for i in DECRETOS.size():
		if DECRETOS[i].id == id:
			return i
	return 0


static func parte(dia: int) -> String:
	return PARTES.get(dia, SIEMPRE[dia % SIEMPRE.size()])
