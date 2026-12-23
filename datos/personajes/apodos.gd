extends RefCounted
## El apodo que sale debajo del nombre en el editor ("The Well-Fed Home Chef"). Los nombres al azar están en nombres.gd. Solo es gracia: no cambia nada.

const COMO := {"neutro": "Perfectly Average", "gordo": "Well-Fed", "flaco": "Structurally Unsound", "enano": "Fun-Sized", "gorda": "Load-Bearing", "flaca": "Windproof-ish"}
## Lo primero que lleve puesto de esta lista le pone el oficio.
const OFICIO := [
	["tatuaje", {"no_regerts": "Spelling Champion", "sopa": "Soup Enthusiast", "mama": "Mommy's Favorite", "ancla": "Sailor (Never Sailed)", "beso": "Hopeless Romantic",
		"alambre": "Ex-Tough Guy", "delfin": "Spring Break Survivor", "leon": "Alpha (Self-Diagnosed)", "retrato": "Superfan"}],
	["sombrero", {"gorra": "Assistant Coach", "gorro": "Indoor Camper", "ushanka": "Deputy Tractor Inspector", "ushanka_abajo": "Selective Listener", "pasamontanas": "Totally Innocent Bystander"}],
	["marca", {"nariz_roja": "Wine Expert", "granos": "Pizza Tester", "ojeras": "Night Shift Legend", "cicatriz": "Cat Owner"}],
	["pelo", {"costados": "Divorced Accountant", "melena": "Garage Band Bassist", "coleta": "Yoga Dropout", "rulos": "Home Chef", "rapado": "Retired Bouncer", "": "Shiny Philosopher"}],
	["barba", {"bigote": "Neighborhood Watch", "barba": "Podcast Host", "chiva": "Amateur Magician"}],
	["lentes", {"redondos": "Unpaid Intern", "cuadrados": "IT Support"}],
]


static func de(r: Dictionary) -> String:
	for o in OFICIO:
		if o[1].has(r.get(o[0], "-")):
			return "The %s %s" % [COMO.get(r.get("cuerpo", ""), "Mysterious"), o[1][r[o[0]]]]
	return "The %s Regular Person" % COMO.get(r.get("cuerpo", ""), "Mysterious")
