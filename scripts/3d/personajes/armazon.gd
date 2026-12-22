class_name ArmazonPersonaje
extends RefCounted
## Las articulaciones del muñeco (las que animan jugador_3d.gd, enemigo_3d.gd, zancada.gd...) y el
## esqueleto de la malla, puestos en el sitio que pide cada cuerpo.

## De padre a hijo. El orden es el de los huesos en las mallas (HUESOS de exportar.py): NO cambiar.
const HUESOS := ["Cadera", "Tronco", "Pecho", "Cabeza", "HombroIzq", "CodoIzq", "HombroDer", "CodoDer",
	"MusloIzq", "RodillaIzq", "MusloDer", "RodillaDer"]
const PADRES := {"Cadera": "", "Tronco": "Cadera", "Pecho": "Tronco", "Cabeza": "Pecho",
	"HombroIzq": "Pecho", "CodoIzq": "HombroIzq", "HombroDer": "Pecho", "CodoDer": "HombroDer",
	"MusloIzq": "Cadera", "RodillaIzq": "MusloIzq", "MusloDer": "Cadera", "RodillaDer": "MusloDer"}
const CLAVES := {"Cadera": "cadera", "Tronco": "tronco", "Pecho": "pecho", "Cabeza": "cabeza",
	"HombroIzq": "hombro_izq", "CodoIzq": "codo_izq", "HombroDer": "hombro_der", "CodoDer": "codo_der",
	"MusloIzq": "muslo_izq", "RodillaIzq": "rodilla_izq", "MusloDer": "muslo_der", "RodillaDer": "rodilla_der"}
## El codo y el agarre de la mano derecha en las medidas del brazo con dedos (brazos_guido.glb)
const CODO_BRAZO := Vector3(0.3996, 1.188, 0.0216)
const AGARRE_BRAZO := Vector3(0.4619, 0.8556, -0.0199)


## Crea las articulaciones debajo de raiz y devuelve el diccionario de siempre (cadera, tronco, muslo_izq...).
static func articulaciones(raiz: Node3D, art: Dictionary, escala_brazo: float) -> Dictionary:
	var rig := {}
	for h in HUESOS:
		var padre: String = PADRES[h]
		var n := Node3D.new()
		n.name = h
		n.position = art[h] - (art[padre] if padre != "" else Vector3.ZERO)
		(rig[CLAVES[padre]] if padre != "" else raiz).add_child(n)
		rig[CLAVES[h]] = n
	var mano := Node3D.new()
	mano.name = "EngancheManoDer"
	mano.position = (AGARRE_BRAZO - CODO_BRAZO) * escala_brazo
	mano.rotation.x = PI
	rig["codo_der"].add_child(mano)
	rig["mano_der"] = mano
	rig["altura_cadera"] = art["Cadera"].y   # la usan zancada.gd y jugador_3d.gd en vez de un número fijo
	rig["pantorrilla"] = art["RodillaIzq"].y - 0.02
	rig["juntar_piernas"] = 0.05 if absf(art["RodillaIzq"].x) < 0.115 else 0.0
	return rig


## Esqueleto con los huesos en reposo en las mismas articulaciones (sin giros: hueso = articulación).
static func esqueleto(art: Dictionary) -> Skeleton3D:
	var e := Skeleton3D.new()
	e.name = "Esqueleto"
	for h in HUESOS:
		var i := e.add_bone(h)
		var padre: String = PADRES[h]
		if padre != "":
			e.set_bone_parent(i, HUESOS.find(padre))
		e.set_bone_rest(i, Transform3D(Basis(), art[h] - (art[padre] if padre != "" else Vector3.ZERO)))
	e.reset_bone_poses()
	return e


## Copia la postura de las articulaciones al esqueleto (una vez por fotograma).
static func copiar(e: Skeleton3D, nodos: Array[Node3D]) -> void:
	for i in nodos.size():
		e.set_bone_pose(i, nodos[i].transform)
