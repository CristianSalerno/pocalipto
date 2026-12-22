class_name Ampollas
extends RefCounted
## Racimos de ampollas que brillan, pegados a la piel del cuerpo que toque (infectados radiactivos).
## Por cada cuerpo se busca una sola vez dónde está la piel; las mallas y el material se comparten.
##   Ampollas.poner(rig, capa)     # rig de PersonajeBarato o PersonajeDetalle

## articulación, desde dónde se mira (0 = esa articulación, 1 = la siguiente), hacia dónde, tamaño de la más grande, cuántas
const RACIMOS := [
	["Pecho", "Cabeza", 0.55, Vector3(0.45, 0.15, 1.0), 0.058, 9],
	["Pecho", "Cabeza", 0.1, Vector3(-0.75, 0.0, 0.8), 0.040, 6],
	["Tronco", "Pecho", 0.4, Vector3(-0.55, 0.0, -1.0), 0.045, 7],
	["Cabeza", "", 0.13, Vector3(0.75, 0.35, 0.75), 0.034, 7],
	["HombroDer", "CodoDer", 0.3, Vector3(0.9, 0.5, 0.3), 0.044, 7],
	["CodoDer", "", -0.10, Vector3(0.9, 0.2, 0.4), 0.032, 5],
	["MusloIzq", "RodillaIzq", 0.45, Vector3(-0.7, 0.0, -0.8), 0.040, 5],
]
const BRAZO_ENORME := Vector3(1.6, 1.15, 1.6)   # el derecho va agrandado: las ampollas no tienen que estirarse con él

static var _mallas := {}      # cuerpo|cara -> [[articulación, malla]]
static var _material: ShaderMaterial


static func poner(rig: Dictionary, capa := 1) -> void:
	var p = rig["personaje"]
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = preload("res://scripts/3d/personajes/ampollas.gdshader")
	for par in de_cuerpo(p.cuerpo, String(p.receta.get("cara", ""))):
		var m := MeshInstance3D.new()
		m.mesh = par[1]
		m.material_override = _material
		m.layers = capa
		m.visibility_range_end = 60.0
		rig[ArmazonPersonaje.CLAVES[par[0]]].add_child(m)


## Las del cuerpo son iguales con cualquier cara; la de la cabeza depende de la cara.
static func de_cuerpo(c: CuerpoPersonaje, cara: String) -> Array:
	return _lista(c, "") + _lista(c, cara)


static func _lista(c: CuerpoPersonaje, cara: String) -> Array:
	var clave := c.nombre + "|" + cara
	if not _mallas.has(clave):
		var lista := []
		var col: PackedColorArray = c.arreglos[Mesh.ARRAY_COLOR]
		var piel := PackedVector3Array()
		var sin_brazos := PackedVector3Array()   # los brazos cuelgan pegados a las piernas: que no se confundan
		if cara == "":
			piel = c.arreglos[Mesh.ARRAY_VERTEX]
			for i in piel.size():
				if col[i].r < 0.3:
					sin_brazos.append(piel[i])
		for i in RACIMOS.size():
			var r: Array = RACIMOS[i]
			if (r[0] == "Cabeza") != (cara != ""):
				continue
			var desde: Vector3 = c.art[r[0]]
			if r[1] != "":
				desde = desde.lerp(c.art[r[1]], r[2])
			else:
				desde.y += r[2]
			var en_brazo: bool = r[0].ends_with("Der")
			var v := c.cabeza.vertices(0, cara) if cara != "" else (piel if en_brazo else sin_brazos)
			lista.append([r[0], _racimo(v, desde, r[3].normalized(), r[4], r[5], c.art[r[0]], en_brazo, hash(clave) + i)])
		_mallas[clave] = lista
	return _mallas[clave]


## Una ampolla grande donde la piel queda más afuera en esa dirección, y las demás apretadas alrededor.
static func _racimo(v: PackedVector3Array, desde: Vector3, hacia: Vector3, grande: float, cuantas: int, origen: Vector3, en_brazo: bool, semilla: int) -> ArrayMesh:
	var centro := desde
	var mejor := -1.0
	for p in v:
		var d := p - desde
		var t := d.dot(hacia)
		if t > mejor and t < 0.45 and (d - hacia * t).length_squared() < 0.0012:
			mejor = t
			centro = p
	var cerca := PackedVector3Array()
	for p in v:
		if p.distance_squared_to(centro) < grande * grande * 9.0:
			cerca.append(p)
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla
	var puestas: Array[Vector4] = [Vector4(centro.x, centro.y, centro.z, grande)]
	for intento in 160:
		if puestas.size() >= cuantas or cerca.is_empty():
			break
		var p := cerca[rng.randi() % cerca.size()]
		var radio := grande * rng.randf_range(0.22, 0.62)
		var entra := true
		for q in puestas:
			entra = entra and p.distance_to(Vector3(q.x, q.y, q.z)) > (radio + q.w) * 0.78
		if entra:
			puestas.append(Vector4(p.x, p.y, p.z, radio))
	var bola := SphereMesh.new()
	bola.radius = 1.0
	bola.height = 2.0
	bola.radial_segments = 12
	bola.rings = 7
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in puestas:
		var escala := Vector3.ONE * q.w
		if en_brazo:
			escala = escala * 1.3 / BRAZO_ENORME
		st.append_from(bola, 0, Transform3D(Basis.from_scale(escala), Vector3(q.x, q.y, q.z) - origen - hacia * q.w * 0.3))
	return st.commit()
