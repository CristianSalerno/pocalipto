extends RefCounted
## PIEZAS DE BLENDER de la planta (assets/planta/*.glb), con los materiales compartidos de las casas.
## poner() cuelga una copia: las mallas se comparten, así que repetir una pieza sale barato.

const Mat = preload("res://scripts/3d/casas/materiales_casa.gd")

static var _escenas := {}


static func poner(nombre: String, padre: Node3D, pos := Vector3.ZERO, giro := 0.0, escala := 1.0) -> Node3D:
	var n := sola(nombre)
	padre.add_child(n)
	n.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(giro)).scaled(Vector3.ONE * escala), pos)
	return n


static func sola(nombre: String) -> Node3D:
	if not _escenas.has(nombre):
		_escenas[nombre] = load("res://assets/planta/%s.glb" % nombre)
	var n: Node3D = (_escenas[nombre] as PackedScene).instantiate()
	n.name = nombre.capitalize().replace(" ", "")
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		Mat.vestir(mi.mesh)
	return n


## Una parte con nombre dentro de la pieza (la rueda, el volante, un fusible...).
static func parte(pieza: Node3D, nombre: String) -> Node3D:
	return pieza.find_child(nombre, true, false) as Node3D
