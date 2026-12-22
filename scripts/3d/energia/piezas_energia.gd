extends RefCounted
## Modelos de la energía: assets/energia/<clave>.glb y, si todavía no existe, una pieza simple de repuesto.
## Todas miran a +Z y tienen el origen en el suelo (las de pared, en la pared).

const Atrezo = preload("res://scripts/3d/atrezo.gd")
const CARPETA := "res://assets/energia/"


static func hay(clave: String) -> bool:
	return ResourceLoader.exists(CARPETA + clave + ".glb")


## Cuelga la pieza de `padre` y la devuelve.
static func poner(padre: Node3D, clave: String, pos := Vector3.ZERO, giro := 0.0) -> Node3D:
	var n: Node3D
	if hay(clave):
		n = (load(CARPETA + clave + ".glb") as PackedScene).instantiate()
	else:
		n = Node3D.new()
		_repuesto(n, clave)
	n.position = pos
	n.rotation.y = giro
	padre.add_child(n)
	return n


## Nodos del modelo cuyo nombre empieza así (surtidor_1, surtidor_2...), en orden.
static func marcas(modelo: Node, prefijo: String) -> Array:
	var lista := []
	for n in modelo.find_children(prefijo + "*", "Node3D", true, false):
		lista.append(n)
	lista.sort_custom(func(a, b): return String(a.name).naturalnocasecmp_to(String(b.name)) < 0)
	return lista


## La caja que ocupa un modelo, vista desde `base`.
static func medidas(modelo: Node3D, base: Node3D) -> AABB:
	var caja := AABB()
	var primera := true
	var mallas := modelo.find_children("*", "MeshInstance3D", true, false)
	if modelo is MeshInstance3D:
		mallas.append(modelo)
	for mi in mallas:
		var c: AABB = base.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
		caja = c if primera else caja.merge(c)
		primera = false
	return caja


static func _repuesto(n: Node3D, clave: String) -> void:
	var rojo := Atrezo.color(Color(0.62, 0.14, 0.1), 0.6, 0.2)
	var gris := Atrezo.color(Color(0.3, 0.3, 0.32), 0.6, 0.5)
	var negro := Atrezo.color(Color(0.08, 0.09, 0.1), 0.3)
	var claro := Atrezo.color(Color(0.8, 0.79, 0.74), 0.7)
	var azul := Atrezo.color(Color(0.06, 0.09, 0.2), 0.2, 0.4)
	match clave:
		"surtidor_moderno", "surtidor_antiguo":
			Atrezo.caja(n, Vector3(0.9, 1.7, 0.6), Vector3(0, 0.85, 0), rojo)
			Atrezo.caja(n, Vector3(0.7, 0.4, 0.62), Vector3(0, 1.3, 0), negro)
		"barril_nafta":
			Atrezo.cilindro(n, 0.29, 0.29, 0.88, Vector3(0, 0.44, 0), rojo)
			Atrezo.cilindro(n, 0.3, 0.3, 0.05, Vector3(0, 0.6, 0), gris)
		"molino":
			Atrezo.cilindro(n, 0.12, 0.35, 9.0, Vector3(0, 4.5, 0), gris)
			var aspas := Node3D.new()
			aspas.name = "aspas"
			aspas.position = Vector3(0, 9.0, 0.45)
			n.add_child(aspas)
			for i in 3:
				var brazo := Atrezo.raiz(aspas, Vector3.ZERO)
				brazo.rotation.z = i * TAU / 3.0
				Atrezo.caja(brazo, Vector3(0.35, 2.6, 0.06), Vector3(0, 1.4, 0), claro)
		"panel_solar_techo":
			Atrezo.caja(n, Vector3(1.7, 0.06, 1.0), Vector3(0, 0.08, 0), azul)
			Atrezo.caja(n, Vector3(1.76, 0.04, 1.06), Vector3(0, 0.05, 0), claro)
		"panel_portatil":
			Atrezo.caja(n, Vector3(1.1, 0.04, 0.7), Vector3(0, 0.3, 0), azul, Vector3(0.6, 0, 0))
			Atrezo.caja(n, Vector3(0.05, 0.45, 0.05), Vector3(0, 0.22, -0.2), gris)
		"enchufe_pared", "enchufe_interior", "cargador_pared":
			Atrezo.caja(n, Vector3(0.16, 0.2, 0.06), Vector3(0, 0, 0.03), claro)
			Atrezo.caja(n, Vector3(0.09, 0.09, 0.02), Vector3(0, 0, 0.065), negro)
		_:
			Atrezo.caja(n, Vector3(0.3, 0.3, 0.2), Vector3(0, 0.15, 0), rojo)
