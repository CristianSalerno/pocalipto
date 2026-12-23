extends RefCounted
## PIEZAS DEL BOTÍN: carga los modelos de assets/botin (hechos por código en _referencias/blender/botin/) con los
## materiales compartidos de las casas, y pone copias baratas (MultiMesh) y choques.

const Mats = preload("res://scripts/3d/casas/materiales_casa.gd")
const RUTA := "res://assets/botin/%s.glb"

static var _mallas := {}
static var _escenas := {}


## La malla de una pieza (o de uno de sus nodos, si trae varios).
static func malla(nombre: String, nodo := "") -> Mesh:
	var clave := nombre + "/" + nodo
	if not _mallas.has(clave):
		var e := modelo(nombre)
		var mi: MeshInstance3D = null
		for n in e.find_children("*", "MeshInstance3D", true, false) + ([e] if e is MeshInstance3D else []):
			if mi == null and n.name == (nodo if nodo != "" else nombre):
				mi = n
		if mi == null:
			mi = e.find_children("*", "MeshInstance3D", true, false)[0]
		_mallas[clave] = mi.mesh
		e.free()
	return _mallas[clave]


## La pieza entera, con sus hijos y marcas.
static func modelo(nombre: String) -> Node3D:
	if not _escenas.has(nombre):
		_escenas[nombre] = load(RUTA % nombre)
	var e: Node3D = (_escenas[nombre] as PackedScene).instantiate()
	for mi in e.find_children("*", "MeshInstance3D", true, false):
		if not mi.mesh.has_meta("vestida"):
			Mats.vestir(mi.mesh)
			mi.mesh.set_meta("vestida", true)
	return e


static func t(pos: Vector3, giro := 0.0, escala := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, giro).scaled_local(escala), pos)


static func poner(padre: Node3D, nombre: String, pos: Vector3, giro := 0.0, lejos := 260.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nombre
	mi.mesh = malla(nombre)
	mi.transform = t(pos, giro)
	mi.visibility_range_end = lejos
	padre.add_child(mi, true)
	return mi


## Muchas iguales en un solo dibujo. El nodo se pone en el centro de todas para que "lejos" mida bien.
static func copias(padre: Node3D, nombre: String, lista: Array, lejos := 260.0, sombra := true) -> MultiMeshInstance3D:
	if lista.is_empty():
		return null
	var medio := Vector3.ZERO
	for q: Transform3D in lista:
		medio += q.origin
	medio /= lista.size()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malla(nombre)
	mm.instance_count = lista.size()
	var ancho := 0.0
	for i in lista.size():
		var q: Transform3D = lista[i]
		q.origin -= medio
		ancho = maxf(ancho, q.origin.length())
		mm.set_instance_transform(i, q)
	var n := MultiMeshInstance3D.new()
	n.name = "Copias_" + nombre
	n.multimesh = mm
	n.position = medio
	n.visibility_range_end = lejos + ancho
	if not sombra:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(n, true)
	return n


## Una caja que choca. "centro" y "tam" en metros, en las coordenadas del padre.
static func choque(padre: Node3D, centro: Vector3, tam: Vector3, giro := 0.0) -> StaticBody3D:
	var c := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = tam
	f.shape = b
	c.add_child(f)
	c.position = centro
	c.rotation.y = giro
	padre.add_child(c)
	return c
