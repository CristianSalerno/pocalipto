extends RefCounted
## EL CAMINO EN S de un cerro: la cinta de asfalto y los postes del borde. La malla se calcula en un hilo.

const Relieve = preload("res://scripts/3d/relieve.gd")
const MEDIO := 3.0
const MEDIO_MALLA := 4.3
const ANCHOS := [-4.3, -3.0, -1.5, 0.0, 1.5, 3.0, 4.3]

static var _material: ShaderMaterial


static func material(de_carretera: ShaderMaterial) -> ShaderMaterial:
	if _material == null:
		_material = de_carretera.duplicate()
		_material.set_shader_parameter("medio", MEDIO)
		_material.set_shader_parameter("comido", 0.15)  # (es estrecha: si el borde se come metro y medio, no se pasa)
	return _material


## Las alturas de la cuadrícula del suelo, guardadas mientras se calcula una calle: puntos vecinos piden
## siempre las mismas esquinas y cada una es una cuenta cara (sin esto tardaba 9 s en vez de décimas).
class Suelo:
	var relieve: RefCounted
	var _hechas := {}

	func _esquina(i: int, j: int) -> float:
		var k := Vector2i(i, j)
		var h = _hechas.get(k)
		if h == null:
			h = relieve.altura(i * Relieve.PASO, j * Relieve.PASO)
			_hechas[k] = h
		return h

	## Lo mismo que relieve.pisable: el suelo tal como se dibuja.
	func pisable(x: float, z: float) -> float:
		var u: float = x / Relieve.PASO
		var v: float = z / Relieve.PASO
		var i := floori(u)
		var j := floori(v)
		var fx := u - i
		var fz := v - j
		var b := _esquina(i + 1, j)
		var d := _esquina(i, j + 1)
		if fx + fz <= 1.0:
			var a := _esquina(i, j)
			return a + (b - a) * fx + (d - a) * fz
		var e := _esquina(i + 1, j + 1)
		return e + (d - e) * (1.0 - fx) + (b - e) * (1.0 - fz)

	func normal(x: float, z: float) -> Vector3:
		var p := 1.2
		return Vector3(pisable(x - p, z) - pisable(x + p, z), 2.0 * p, pisable(x, z - p) - pisable(x, z + p)).normalized()


## En un hilo: solo listas de números. {"vertices", "normales", "uv", "uv2", "indices", "postes"}
static func calcular(cerro: RefCounted, p_relieve: RefCounted) -> Dictionary:
	var relieve := Suelo.new()
	relieve.relieve = p_relieve
	var pts: PackedVector2Array = cerro.camino.duplicate()
	pts.insert(0, pts[0] * 2.0 - pts[1])  # un tramo más por debajo de la carretera, para que se unan sin corte
	var n := pts.size()
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ind := PackedInt32Array()
	var ancho := ANCHOS.size()
	var largo := (n - 2) * 3.0
	# Dos filas por cada punto del camino: el suelo cambia de cuadro cada 2 m
	for i in (n - 1) * 2 + 1:
		var a := mini(i / 2, n - 2)
		var f := i * 0.5 - a
		var p := pts[a].lerp(pts[a + 1], f)
		var antes := pts[maxi(a - 1, 0)]
		var luego := pts[mini(a + 2, n - 1)]
		var t := (pts[a + 1] - pts[a]).lerp(((pts[a] - antes) if f < 0.5 else (luego - pts[a + 1])), absf(f - 0.5) * 0.5).normalized()
		var lat := Vector2(-t.y, t.x)
		var s := (a + f - 1.0) * 3.0
		for x: float in ANCHOS:
			var m: Vector2 = cerro.a_mundo(p + lat * x)
			v.append(Vector3(m.x, relieve.pisable(m.x, m.y) + 0.035, m.y))
			nn.append(relieve.normal(m.x, m.y))
			uv.append(Vector2(x, s))
			uv2.append(Vector2(minf(largo - s, 99.0), minf(s + 2.5, 99.0)))
		if i > 0:
			for k in ancho - 1:
				var q := i * ancho + k
				ind.append_array([q - ancho, q, q - ancho + 1, q - ancho + 1, q, q + 1])
	# Que mire hacia arriba (según hacia dónde quede "lado" sale al revés)
	if (v[ind[1]] - v[ind[0]]).cross(v[ind[2]] - v[ind[0]]).y > 0.0:
		for i in range(0, ind.size(), 3):
			var c := ind[i + 1]
			ind[i + 1] = ind[i + 2]
			ind[i + 2] = c
	# Postes del borde: del lado de la bajada, cada 6 m, menos donde hay un llano
	var postes: Array[Transform3D] = []
	for i in range(14, n - 14, 2):
		var t := (pts[i + 1] - pts[i - 1]).normalized()
		var lat := Vector2(-t.y, t.x)
		if lat.dot(pts[i]) < 0.0:
			lat = -lat
		var p := pts[i] + lat * 4.1
		var vale := true
		for ll in cerro.llanos:
			if p.distance_to(ll["p"]) < ll["r"] + 1.0:
				vale = false
		if not vale or cerro.hasta_camino(p) < 3.6:
			continue
		if hash(i * 7 + cerro.semilla) % 9 == 0:
			continue  # (alguno se lo llevó un camión)
		var m: Vector2 = cerro.a_mundo(p)
		var torcido := (hash(i + cerro.semilla) % 100 - 50) * 0.003
		postes.append(Transform3D(Basis.from_euler(Vector3(torcido, atan2(lat.x, lat.y), torcido * 1.5)), Vector3(m.x, relieve.pisable(m.x, m.y), m.y)))
	return {"vertices": v, "normales": nn, "uv": uv, "uv2": uv2, "indices": ind, "postes": postes}


static func montar(padre: Node3D, d: Dictionary, mat: Material) -> void:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = d["vertices"]
	arr[Mesh.ARRAY_NORMAL] = d["normales"]
	arr[Mesh.ARRAY_TEX_UV] = d["uv"]
	arr[Mesh.ARRAY_TEX_UV2] = d["uv2"]
	arr[Mesh.ARRAY_INDEX] = d["indices"]
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.top_level = true
	padre.add_child(mi)
	var poste := BoxMesh.new()
	poste.size = Vector3(0.22, 0.9, 0.16)
	var banda := BoxMesh.new()
	banda.size = Vector3(0.235, 0.2, 0.175)
	for x in [[poste, 0.4, preload("res://scripts/3d/atrezo.gd").mat("hormigon", Color(0.8, 0.79, 0.75), 0.6)],
			[banda, 0.68, preload("res://scripts/3d/atrezo.gd").color(Color(0.55, 0.08, 0.06), 0.8)]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = x[0]
		mm.instance_count = d["postes"].size()
		for i in mm.instance_count:
			var t: Transform3D = d["postes"][i]
			mm.set_instance_transform(i, t * Transform3D(Basis.IDENTITY, Vector3(0, x[1], 0)))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = x[2]
		mmi.top_level = true
		mmi.visibility_range_end = 260.0
		padre.add_child(mmi)
