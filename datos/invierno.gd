extends RefCounted
## ROPA DE ABRIGO (MS-06): cuántos grados abriga cada prenda del catálogo de personajes y qué objeto es.
## Clave: "<lugar>_<opción>" igual que en datos/personajes/catalogo.gd. Lo que no está aquí abriga 0.

const ABRIGA := {
	"sombrero_gorra": 0.5, "sombrero_gorro": 3.0, "sombrero_ushanka": 4.0, "sombrero_ushanka_abajo": 6.0, "sombrero_pasamontanas": 4.5,
	"torso_remera": 1.0, "torso_musculosa": 0.0, "torso_camisa": 1.5, "torso_deportiva": 4.0,
	"torso_telogreika": 10.0, "torso_tapado": 11.0, "torso_piel": 15.0,
	"piernas_short": 0.0, "piernas_jean": 1.5, "piernas_jogging": 2.0, "piernas_acolchado": 6.0,
	"pies_zapatillas": 0.5, "pies_botas": 1.5, "pies_valenki": 4.5, "pies_ojotas": 0.0,
	"cuello_bufanda": 2.5, "manos_guantes": 2.0, "manos_mitones": 3.0,
}


static func abrigo_de(receta: Dictionary) -> float:
	var suma := 0.0
	for lugar in ["sombrero", "torso", "piernas", "pies", "cuello", "manos"]:
		suma += float(ABRIGA.get("%s_%s" % [lugar, receta.get(lugar, "")], 0.0))
	return suma
