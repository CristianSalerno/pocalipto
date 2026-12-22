extends RefCounted
## El apodo que sale debajo del nombre en el editor ("The Well-Fed Home Chef") y los nombres al azar. Solo es gracia: no cambia nada.

const COMO := {"neutro": "Perfectly Average", "gordo": "Well-Fed", "flaco": "Structurally Unsound", "enano": "Fun-Sized", "gorda": "Load-Bearing", "flaca": "Windproof-ish"}
## Lo primero que lleve puesto de esta lista le pone el oficio.
const OFICIO := [
	["tatuaje", {"no_regerts": "Spelling Champion", "sopa": "Soup Enthusiast", "mama": "Mommy's Favorite", "ancla": "Sailor (Never Sailed)", "beso": "Hopeless Romantic",
		"alambre": "Ex-Tough Guy", "delfin": "Spring Break Survivor", "leon": "Alpha (Self-Diagnosed)", "retrato": "Superfan"}],
	["sombrero", {"gorra": "Assistant Coach", "gorro": "Indoor Camper"}],
	["marca", {"nariz_roja": "Wine Expert", "granos": "Pizza Tester", "ojeras": "Night Shift Legend", "cicatriz": "Cat Owner"}],
	["pelo", {"costados": "Divorced Accountant", "melena": "Garage Band Bassist", "coleta": "Yoga Dropout", "rulos": "Home Chef", "rapado": "Retired Bouncer", "": "Shiny Philosopher"}],
	["barba", {"bigote": "Neighborhood Watch", "barba": "Podcast Host", "chiva": "Amateur Magician"}],
	["lentes", {"redondos": "Unpaid Intern", "cuadrados": "IT Support"}],
]
const NOMBRES := ["Big Gary", "Sad Kevin", "Debra", "Uncle Rick", "Soup Dave", "Brenda", "Lil Harold", "Just Todd", "Coach Lou", "Mildred", "Wet Steve", "Nacho", "Agnes",
	"Tiny Carl", "Doris", "Chad Prime", "Linda 2", "Beto", "Greasy Joe", "Norma", "Ex-Mayor Bob", "Gladys", "Sir Hugo", "Moist Paul", "Pam", "Dr. Not Real", "Rogelio",
	"Barb", "Cousin Vic", "Slow Pete", "Karen, Sorry", "Walter", "Mrs. Beans", "Earl", "Fabio-ish", "Tina Ham"]


static func de(r: Dictionary) -> String:
	for o in OFICIO:
		if o[1].has(r.get(o[0], "-")):
			return "The %s %s" % [COMO.get(r.get("cuerpo", ""), "Mysterious"), o[1][r[o[0]]]]
	return "The %s Regular Person" % COMO.get(r.get("cuerpo", ""), "Mysterious")


## Uno al azar, distinto del que ya tiene.
static func nombre(actual := "") -> String:
	var n := actual
	while n == actual:
		n = NOMBRES[randi() % NOMBRES.size()]
	return n
