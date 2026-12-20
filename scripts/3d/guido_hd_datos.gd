extends RefCounted
## GENERADO por _referencias/blender/guido_hd/exportar_juego.py: no tocar a mano.
## Dónde está cada articulación del Guido nuevo (coordenadas del muñeco, metros; frente = -Z).

const ARTICULACIONES := {
	"Cadera": Vector3(0.0, 0.95, -0.0),
	"Tronco": Vector3(0.0, 0.97, -0.0),
	"Pecho": Vector3(0.0, 1.19, -0.0),
	"Cabeza": Vector3(0.0, 1.566, -0.0),
	"MusloIzq": Vector3(-0.135, 0.9288, -0.0),
	"RodillaIzq": Vector3(-0.1782, 0.459, -0.0108),
	"MusloDer": Vector3(0.135, 0.9288, 0.0),
	"RodillaDer": Vector3(0.1782, 0.459, -0.0108),
	"HombroIzq": Vector3(-0.2214, 1.458, 0.0108),
	"CodoIzq": Vector3(-0.3996, 1.188, 0.0216),
	"HombroDer": Vector3(0.2214, 1.458, 0.0108),
	"CodoDer": Vector3(0.3996, 1.188, 0.0216),
}
const PADRES := {
	"Cadera": "",
	"Tronco": "Cadera",
	"Pecho": "Tronco",
	"Cabeza": "Pecho",
	"MusloIzq": "Cadera",
	"RodillaIzq": "MusloIzq",
	"MusloDer": "Cadera",
	"RodillaDer": "MusloDer",
	"HombroIzq": "Pecho",
	"CodoIzq": "HombroIzq",
	"HombroDer": "Pecho",
	"CodoDer": "HombroDer",
}
## Donde agarra la mano derecha (pistola, pala)
const AGARRE_DER := Vector3(0.4619, 0.8556, -0.0199)
const TRIANGULOS := 55712
