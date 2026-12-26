## Las dos manos en la empuñadura (primera persona, "armas_vivas"): el pulgar derecho abraza por la izquierda y no
## pasa por encima de la corredera. METAS dice dónde va cada articulación; DEDOS es el resultado, que saca
## tools/manos/estudio_armas.tscn con "ajusta".
extends RefCounted

## Corre la muñeca respecto al agarre de siempre: [giro en grados, metros] vistos desde el arma.
## "dedos": [primer hueso, articulación 2, articulación 3, yema]
const METAS := {
	"pistola_viva": {"lado": "Der", "de": "pistola", "corre": [Vector3(0, -30, 0), Vector3(-0.024, -0.016, 0.0165)], "dedos": {
		"Pulgar": [0, Vector3(-0.028, 0.028, 0.012), Vector3(-0.032, 0.034, -0.028), Vector3(-0.026, 0.036, -0.046)],
		"Indice": [1, Vector3(0.026, 0.026, -0.060), Vector3(0.010, 0.024, -0.066), Vector3(-0.004, 0.024, -0.056)]}},
	"apoyo_vivo": {"lado": "Izq", "de": "apoyo", "corre": [Vector3(-20, 0, 0), Vector3(0.004, -0.016, 0.0)], "dedos": {
		"Pulgar": [0, Vector3(-0.040, 0.016, -0.004), Vector3(-0.038, 0.026, -0.044), Vector3(-0.030, 0.029, -0.062)]}},
}

const DEDOS := {
	"pistola_viva": {
		"Pulgar0": Quaternion(0.54311, -0.17475, -0.06807, 0.81844),
		"Pulgar1": Quaternion(-0.34634, -0.00740, -0.05641, 0.93639),
		"Pulgar2": Quaternion(-0.21769, -0.00513, -0.08287, 0.97248),
		"Indice1": Quaternion(0.31467, 0.00174, -0.12131, 0.94141),
		"Indice2": Quaternion(0.56403, 0.00658, 0.00830, 0.82569),
		"Indice3": Quaternion(0.62590, 0.01900, 0.01968, 0.77942),
	},
	"apoyo_vivo": {
		"Pulgar0": Quaternion(0.21468, -0.07699, -0.00562, 0.97363),
		"Pulgar1": Quaternion(-0.22779, 0.01432, 0.05507, 0.97205),
		"Pulgar2": Quaternion(0.18688, 0.03764, 0.07399, 0.97886),
	},
}


static func muneca(mano: String, antes: Transform3D) -> Transform3D:
	var c: Array = METAS[mano]["corre"]
	return Transform3D(Basis.from_euler((c[0] as Vector3) * (PI / 180.0)), c[1]) * antes
