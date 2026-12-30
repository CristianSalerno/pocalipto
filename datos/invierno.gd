extends RefCounted
## ROPA DE ABRIGO (MS-06): cuántos grados abriga cada prenda del catálogo de personajes y qué objeto es.
## Clave: "<lugar>_<opción>" igual que en datos/personajes/catalogo.gd. Lo que no está aquí abriga 0.

const ABRIGA := {
	"sombrero_gorra": 0.5, "sombrero_vaquero": 0.8, "sombrero_gorro": 3.0, "sombrero_ushanka": 4.0, "sombrero_ushanka_abajo": 6.0, "sombrero_pasamontanas": 4.5,
	"torso_remera": 1.0, "torso_musculosa": 0.0, "torso_camisa": 1.5, "torso_deportiva": 4.0,
	"torso_telogreika": 10.0, "torso_tapado": 11.0, "torso_piel": 15.0,
	"piernas_short": 0.0, "piernas_jean": 1.5, "piernas_jogging": 2.0, "piernas_acolchado": 6.0,
	"pies_zapatillas": 0.5, "pies_botas": 1.5, "pies_valenki": 4.5, "pies_ojotas": 0.0,
	"cuello_bufanda": 2.5, "manos_guantes": 2.0, "manos_mitones": 3.0,
	"pecho_diarios": 2.0, "pecho_alfombra": 4.5, "sombrero_motociclista": 2.0,
	"sombrero_nuclear": 3.0, "torso_nuclear": 6.0, "piernas_nuclear": 4.0, "pies_nuclear": 2.0, "manos_nuclear": 2.0,
}


static func abrigo_de(receta: Dictionary) -> float:
	var suma := 0.0
	for lugar in ["sombrero", "torso", "piernas", "pies", "cuello", "manos", "pecho"]:
		suma += float(ABRIGA.get("%s_%s" % [lugar, receta.get(lugar, "")], 0.0))
	return suma


## Lo que además puede salir al registrar un mueble (mismo formato que "botin" en datos/muebles.gd). Se suma en mueble_3d.gd.
const EN_MUEBLES := {
	"armario": [["telogreika", 0.10, 1, 1], ["tapado", 0.09, 1, 1], ["tapado_piel", 0.04, 1, 1], ["campera", 0.09, 1, 1],
		["ushanka", 0.10, 1, 1], ["acolchado", 0.09, 1, 1], ["valenki", 0.09, 1, 1], ["bufanda", 0.10, 1, 1], ["vodka", 0.10, 1, 1]],
	"cajonera": [["gorro_lana", 0.11, 1, 1], ["pasamontanas", 0.07, 1, 1], ["guantes", 0.11, 1, 1], ["mitones", 0.09, 1, 1],
		["bufanda", 0.09, 1, 1], ["medias_ojotas", 0.10, 1, 1], ["cigarrillos", 0.22, 2, 6]],
}


static func en_mueble(clase: String) -> Array:
	var lista: Array = EN_MUEBLES.get(clase, [])
	return lista.filter(func(e): return Fisica.on("vicios" if e[0] in ["vodka", "cigarrillos"] else "frio"))
