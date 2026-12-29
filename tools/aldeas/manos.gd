extends SceneTree
## Deja hechas las MANOS CERRADAS del muñeco de la partida (el barato trae siempre los dedos estirados):
##   godot --headless --path . -s res://tools/aldeas/manos.gd
## Toma los brazos con dedos de cada cuerpo, los dobla con las poses de scripts/3d/brazos_guido_datos.gd, los simplifica y
## guarda uno por cuerpo en assets/aldeas/manos/<pose>_<cuerpo>.res. Se piden en la receta con "agarre": "arma" o "megafono".
## Volver a correrla solo si cambian los cuerpos o las poses.

const POSES := {"arma": {"Der": "pistola", "Izq": "linterna"}, "megafono": {"Der": "puno", "Izq": "senalar"}}
const CUPO := 420   # triángulos por mano


func _initialize() -> void:
	_hacer.call_deferred()


func _hacer() -> void:
	var barato: GDScript = load("res://scripts/3d/personajes/personaje_barato.gd")
	var armazon: GDScript = load("res://scripts/3d/personajes/armazon.gd")
	var guido: GDScript = load("res://scripts/3d/brazo_guido.gd")
	DirAccess.make_dir_recursive_absolute("res://assets/aldeas/manos")
	for cuerpo in ["neutro", "gordo", "flaco", "enano", "gorda", "flaca"]:
		var c: Resource = load("res://assets/personajes/cuerpos/%s.res" % cuerpo)
		for pose in POSES:
			var partes := []
			for lado in ["Der", "Izq"]:
				var b: Node3D = guido.crear(lado, 1, {"piel": Color.WHITE})
				root.add_child(b)
				b.malla.mesh = c.brazo_der if lado == "Der" else c.brazo_izq
				var p: Dictionary = barato._recortar(_doblado(c, b, lado, POSES[pose][lado], armazon), [_piel(b)], 0.0)
				b.free()
				_a_la_piel(p, c.art["Codo" + lado])
				barato._simplificar(p, CUPO)
				partes.append(p)
			var p: Dictionary = barato._juntar(partes)
			var r := Resource.new()
			r.set_meta("parte", p)
			ResourceSaver.save(r, "res://assets/aldeas/manos/%s_%s.res" % [pose, cuerpo], ResourceSaver.FLAG_COMPRESS)
			print("MANOS %s %s: %d vértices, %d triángulos" % [pose, cuerpo, p["v"].size(), p["niveles"][0].size() / 3])
	quit()


## Los brazos de primera persona traen otras coordenadas de textura: con ellas caían en la ropa interior pintada del cuerpo
## (manchas violetas en palmas y muñecas). Aquí se llevan a un trozo limpio de piel, igual en los seis cuerpos.
func _a_la_piel(p: Dictionary, codo: Vector3) -> void:
	const TROZO := Rect2(0.21, 0.71, 0.20, 0.09)
	for i in p["v"].size():
		var d: Vector3 = p["v"][i] - codo
		p["uv"][i] = TROZO.position + TROZO.size * Vector2(clampf(0.5 + (d.x + d.z) * 2.5, 0.0, 1.0), clampf(-d.y / 0.5, 0.0, 1.0))


func _piel(b: Node3D) -> PackedInt32Array:
	return b.malla.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]


## La piel del brazo ya doblada, en el lugar que ocupa en el cuerpo y toda del hueso del codo.
func _doblado(c: Resource, b: Node3D, lado: String, pose: String, armazon: GDScript) -> Array:
	var s: Skeleton3D = b.esqueleto
	var skin: Skin = b.malla.skin
	var signo := 1.0 if lado == "Der" else -1.0
	var codo: Vector3 = armazon.CODO_BRAZO * Vector3(signo, 1, 1)
	var al_cuerpo: Transform3D = Transform3D(Basis.from_scale(Vector3.ONE * c.escala_brazo), c.art["Codo" + lado] - codo * c.escala_brazo) * b._nodo_glb.transform * s.transform
	for h in b._indice:
		var q: Quaternion = s.get_bone_rest(b._indice[h]).basis.get_rotation_quaternion()
		if h != "Antebrazo":
			q = b._poses["relajada" if h == "Muneca" else pose].get(h, q)
		s.set_bone_pose_rotation(b._indice[h], q)
	var pasa: Array[Transform3D] = []
	for i in skin.get_bind_count():
		var h := s.find_bone(skin.get_bind_name(i)) if skin.get_bind_bone(i) < 0 else skin.get_bind_bone(i)
		pasa.append(al_cuerpo * s.get_bone_global_pose(h) * skin.get_bind_pose(i))
	var a: Array = b.malla.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var t: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
	var hb := PackedInt32Array(Array(a[Mesh.ARRAY_BONES]))
	var hw: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var k := hb.size() / v.size()
	var bb := PackedInt32Array()
	var ww := PackedFloat32Array()
	var col := PackedColorArray()
	var del_codo: int = armazon.HUESOS.find("Codo" + lado)
	var ante: Vector3 = c.art["Muneca" + lado] - c.art["Codo" + lado]
	for i in v.size():
		var g := Vector3.ZERO
		var gn := Vector3.ZERO
		var gt := Vector3.ZERO
		for j in k:
			var w := hw[i * k + j]
			if w > 0.0:
				var m := pasa[hb[i * k + j]]
				g += m * v[i] * w
				gn += m.basis * n[i] * w
				gt += m.basis * Vector3(t[i * 4], t[i * 4 + 1], t[i * 4 + 2]) * w
		v[i] = g
		n[i] = gn.normalized()
		gt = gt.normalized()
		t[i * 4] = gt.x
		t[i * 4 + 1] = gt.y
		t[i * 4 + 2] = gt.z
		bb.append_array([del_codo, 0, 0, 0])
		ww.append_array([1.0, 0.0, 0.0, 0.0])
		col.append(Color(0.5 + 0.5 * clampf((g - c.art["Codo" + lado]).dot(ante) / ante.length_squared(), 0.0, 1.0), 0, 0, 1))
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TANGENT] = t
	a[Mesh.ARRAY_BONES] = bb
	a[Mesh.ARRAY_WEIGHTS] = ww
	a[Mesh.ARRAY_COLOR] = col
	return a
