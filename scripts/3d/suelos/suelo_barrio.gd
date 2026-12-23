class_name SueloBarrio
extends RefCounted
## El suelo del barrio de salida: junta las casillas de calle y vereda del mapa de texto y las tiende
## en un solo manto (bordes comidos, cordones sueltos y rayas gastadas), sin que se vean los cuadros.

const ALTO := 0.012

var _calle := {}
var _vereda := {}
var _casas: Array[Rect2] = []


func calle(x: int, y: int) -> void:
	_calle[Vector2i(x, y)] = true


func vereda(x: int, y: int) -> void:
	_vereda[Vector2i(x, y)] = true


func casa(x: int, y: int) -> void:
	_casas.append(Rect2(x, y, 1, 1))


func tender(mundo: Node3D, caminos: Array, fuentes: Array[Rect2]) -> void:
	var m := Manto.new()
	m.casillas(Manto.ASFALTO, _calle.keys())
	m.casillas(Manto.BALDOSA, _vereda.keys())
	for t in caminos:
		m.tramo(Manto.TIERRA, t[0], t[1], 0.8)
	m.huecos = _casas
	m.huecos.append_array(fuentes)
	m.tender(mundo, ALTO)
	# Cordones: donde una casilla de calle toca una de vereda
	var bordes := []
	for c: Vector2i in _calle:
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if _vereda.has(c + d):
				var medio := Vector2(c) + Vector2(0.5, 0.5) + Vector2(d) * 0.5
				var l := Vector2(d).orthogonal() * 0.5
				bordes.append([medio - l, medio + l] if (l.x + l.y) > 0.0 else [medio + l, medio - l])
	Manto.cordones(mundo, bordes, 0.0, mundo.mat_acera)
	# Raya discontinua en el medio de las calles de dos casillas de ancho
	var rayas := []
	for c: Vector2i in _calle:
		if posmod(c.x, 3) == 0 and _calle.has(c + Vector2i.DOWN) and not _calle.has(c + Vector2i.UP) and not _calle.has(c + Vector2i(0, 2)):
			rayas.append([Vector2(c.x - 0.2, c.y + 1.0), Vector2(c.x + 1.2, c.y + 1.0), 0.13])
	Manto.rayas(mundo, rayas, ALTO + 0.006)


## El pasto de debajo del barrio. Con el suelo del mundo vivo lleva el mismo material y las mismas mezclas
## que el campo de alrededor: no se nota dónde termina uno y empieza el otro.
static func cesped(mundo: Node3D, trozos: Array[Rect2]) -> void:
	for r in trozos:
		var suelo: MeshInstance3D = mundo._plano(load("res://scripts/3d/atrezo.gd").mat("hierba", Color.WHITE, 0.22, true), Vector3(r.get_center().x, -0.01, r.get_center().y), r.size)
		suelo.name = "Hierba"
		suelo.add_to_group("cesped_barrio")


## Donde la calle del barrio llega al borde del mapa y empieza la carretera del campo: un tramo de
## asfalto que se va ensanchando, con tierra a los lados, tapa la junta.
static func empalmar(mundo: Node3D, mg: Node) -> void:
	if mundo.has_node("EmpalmeCarretera") or mg.carreteras_x.is_empty():  # (o aún no se sabe por dónde salen)
		return
	var nodo := Node3D.new()
	nodo.name = "EmpalmeCarretera"
	mundo.add_child(nodo)
	var m := Manto.de(nodo)
	for z: float in mg.carreteras_x:
		for lado: float in [-1.0, 1.0]:
			# (hasta la última casilla del mapa: mg.barrio es dos metros más grande por lado)
			var x: float = str(mundo.MAPA[clampi(floori(z), 0, mundo.MAPA.size() - 1)]).length() if lado > 0.0 else 0.0
			if mg._letra(mundo.MAPA, int(x) - (1 if lado > 0.0 else 0), floori(z)) != "=":
				continue
			var antes := Vector2(x - lado * 5.0, z)
			for paso: Array in [[1.0, 1.3, 2.9], [5.0, 2.1, 4.0], [9.0, 2.9, 4.6], [15.0, 3.3, 4.4]]:
				var c := Vector2(x + lado * float(paso[0]), z)
				m.tramo(Manto.TIERRA, antes.lerp(c, 0.4), c, paso[2])
				m.tramo(Manto.ASFALTO, antes, c, paso[1])
				antes = c
	m.tender(nodo, 0.02, mg.relieve)


## (Lo llama el mundo grande cuando ya tiene el relieve listo, y al cambiar el interruptor "suelo".)
static func vestir_cesped(mundo: Node3D, relieve, vivo: bool) -> void:
	for suelo: MeshInstance3D in mundo.get_tree().get_nodes_in_group("cesped_barrio"):
		suelo.material_override = relieve.material if vivo else load("res://scripts/3d/atrezo.gd").mat("hierba", Color.WHITE, 0.22, true)
		if not suelo.mesh is PlaneMesh:
			continue
		var talla: Vector2 = (suelo.mesh as PlaneMesh).size
		var esquina := Vector2(suelo.global_position.x, suelo.global_position.z) - talla / 2.0
		var nx := maxi(1, ceili(talla.x / 2.0))
		var nz := maxi(1, ceili(talla.y / 2.0))
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var c := PackedColorArray()
		var e := PackedFloat32Array()
		var ind := PackedInt32Array()
		for j in nz + 1:
			for i in nx + 1:
				var p := Vector2(minf(i * 2.0, talla.x), minf(j * 2.0, talla.y))
				var w: PackedFloat32Array = relieve.mezcla(esquina.x + p.x, esquina.y + p.y)
				v.append(Vector3(p.x - talla.x / 2.0, 0, p.y - talla.y / 2.0))
				n.append(Vector3.UP)
				c.append(Color(w[0], w[1], w[2], w[3]))
				e.append_array([w[4], w[5], w[6], 0.0])
				if i < nx and j < nz:
					var a := j * (nx + 1) + i
					ind.append_array([a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = v
		arrays[Mesh.ARRAY_NORMAL] = n
		arrays[Mesh.ARRAY_COLOR] = c
		arrays[Mesh.ARRAY_CUSTOM0] = e
		arrays[Mesh.ARRAY_INDEX] = ind
		var malla := ArrayMesh.new()
		malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		suelo.mesh = malla
