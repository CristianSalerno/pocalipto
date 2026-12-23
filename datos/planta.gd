extends RefCounted
## DATOS DE LA PLANTA NUCLEAR (MS-10): lo que protege cada cosa, el botín, las notas, lo que mienten los altavoces y los decretos.
## Los números que cambian la dificultad están arriba, juntos.

const FUSIBLES := 3  # los que pide el cuadro
const SEGUNDOS_MANIVELA := 46.0  # girando sin parar y sin ayuda
const AYUDA_COMPANERO := 0.5  # cada compañero cerca suma la mitad de lo que haces tú
const BAJA_SOLA := 0.3  # sin nadie en la manivela, la tapa sigue bajando a este ritmo (para poder pelear)
const CADA_OLEADA := 7.0  # segundos entre grupos durante el ataque

const RAD_PATIO := 0.5  # radiación por segundo
const RAD_NAVES := 2.4
const RAD_REACTOR := 8.0
const RAD_ALCANCE := 95.0  # metros desde el centro
const QUEMA_DESDE := 3.0  # si lo que te llega pasa de aquí, además quita vida
const SELLADA := 0.12  # lo que queda después de cerrar la tapa

const PROTEGE := {"traje_plomo": 0.28, "mascara_gas": 0.6, "yodo": 0.55}  # se multiplican entre sí
const SEGUNDOS_YODO := 420.0


## Infectados que viven ahí según el día (sin contar los del ataque).
static func infectados(dia: int) -> int:
	return clampi(3 + int(dia * 1.2), 4, 22)


## Cuántos puede haber vivos a la vez durante el ataque.
static func tope_ataque(dia: int) -> int:
	return clampi(8 + int(dia * 0.6), 9, 18)


## Cajones y taquillas: clave -> [texto, [[tipo, cantidad]...]]. "@arma" = algo de las armas soviéticas, si existen.
const BOTIN := {
	"vestuario": ["Open locker No. 4", [["traje_plomo", 1], ["mascara_gas", 1]]],
	"vestuario2": ["Open locker No. 9", [["pastillas_yodo", 2], ["a", 2]]],
	"enfermeria": ["Search the medicine cabinet", [["suero", 2], ["pastillas_yodo", 3], ["k", 1], ["r", 2]]],
	"deposito": ["Search the fuse drawer", [["fusible", 2], ["h", 4], ["y", 1]]],
	"garita": ["Search the guard post", [["contador", 1], ["f", 2], ["pastillas_yodo", 1]]],
	"camion": ["Search the truck", [["fusible", 1], ["n", 1], ["v", 2]]],
	"taller": ["Search the tool chest", [["fusible", 1], ["x", 1], ["h", 6]]],
	"armero": ["Open the guards' gun locker", [["@arma", 1], ["f", 3]]],
	"reactor": ["Search the dropped pack", [["suero", 1], ["r", 1], ["moneda", 25]]],
}

## Notas: [título, texto, estilo de papel] (scripts/3d/muebles/lectura.gd)
const NOTAS := {
	"garita": ["GATE LOG", "02:10  Loud noise. Reported as thunder.\n02:14  Roof is on the lawn. Reported as construction.\n02:20  Told to write that nothing happened.\n02:21  Nothing happened.\n\nSuits: changing room, office block, ground floor.\nIF YOU GO IN WITHOUT ONE, SIGN HERE: ______", "maquina"],
	"director": ["MEMO No. 1 (THERE IS NO No. 2)", "Comrades,\nthe lid is hanging over the reactor. It only has to come down.\n\n1. Three fuses in the board, turbine hall.\n2. Fuel in the generator beside it.\n3. My key in the console, control room, next door.\n4. Turn the winch by hand. It is heavy. It is loud. Everyone will hear.\n\nI would do it myself but I have a meeting.\n— The Director", "maquina"],
	"operador": ["NIGHT SHIFT, PAGE 1 OF 1", "The dial says 3.6. The dial only goes up to 3.6.\n\nI told them the lid can still be lowered with the hand winch. They told me there is nothing to cover.\n\nIf you read this: take iodine BEFORE you go in. Stay out of the light.", "mano"],
	"rumor": ["THE EVENING TRUTH", "THE PLANT DID NOT EXPLODE\n\nThe glow seen every night is a new kind of street lighting, and it is free.\n\nCitizens are reminded that the plant is %s of town, that it is closed, and that there is no lid to lower.\n\nWeather: warm. Snow: also warm.", "diario"],
}

## Lo que dicen los altavoces mientras baja la tapa.
const MENTIRAS := [
	"Attention. This is not an alarm. This is a song.",
	"The lid you see is decorative. Please do not lower it.",
	"Workers are walking to the reactor out of pure enthusiasm.",
	"There is no fire. The fire is under control.",
	"Whoever is turning the winch: your break was not approved.",
	"The dead have volunteered for the night shift.",
	"Radiation today: 3.6. Radiation tomorrow: also 3.6.",
	"Form 12-B is required to save the world. The office is closed.",
]

const RUMORES_RADIO := [
	"The plant, %s of town, did not explode. Do not go and look.",
	"There is no lid at the plant. If there were, it could be lowered by hand.",
]

## Se desbloquea uno por victoria (el módulo "campana" los usará como dificultades).
const DECRETOS := [
	["bread", "DECREE No. 1: BREAD IS A STATE OF MIND", "Food shelves half empty. Morale: full."],
	["night", "DECREE No. 2: THE NIGHT SHIFT IS NOW LONGER", "Nights last more. Overtime is not paid."],
	["queue", "DECREE No. 3: FORM AN ORDERLY QUEUE", "Bigger hordes, better organised."],
	["rain", "DECREE No. 4: THE RAIN IS PERFECTLY SAFE", "More acid rain. Umbrellas are forbidden."],
	["coin", "DECREE No. 5: YOUR COINS ARE OUR COINS", "The dead smell money from farther away."],
	["plan", "THE FIVE-YEAR PLAN IN FOUR DAYS", "Everything at once. Congratulations."],
]


static func rumbo(desde: Vector3, hasta: Vector3) -> String:
	var a := fposmod(rad_to_deg(atan2(hasta.x - desde.x, -(hasta.z - desde.z))) + 22.5, 360.0)
	return ["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"][int(a / 45.0)]
