extends SceneTree
## Convierte la salida de _referencias/blender/personajes/ (json + bin) en recursos del juego.
##   godot --headless --path . -s res://tools/personajes/empaquetar.gd -- [nombres de cuerpos o piezas]

const SALIDA := "res://_referencias/blender/personajes/salida/"
const DESTINO := "res://assets/personajes/"
const BRAZOS := "res://assets/personaje/brazos_guido/brazos_guido.glb"
const CUERPOS := ["neutro", "gordo", "flaco", "gorda", "flaca", "enano"]


func _init() -> void:
	var pedidos := OS.get_cmdline_user_args()
	var carpeta := ProjectSettings.globalize_path(SALIDA)
	for c in CUERPOS:
		if (pedidos.is_empty() or c in pedidos) and FileAccess.file_exists(carpeta + c + "_cuerpo.json"):
			_cuerpo(c)
	for f in DirAccess.get_files_at(carpeta):
		if f.ends_with(".json"):
			var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(carpeta + f))
			if d["tipo"] in ["pieza", "prenda"] and (pedidos.is_empty() or d["nombre"] in pedidos):
				_pieza(leer(d["nombre"]))
	quit()


## Lee un json + bin: devuelve {"campos": {nombre: arreglo de Godot}, "datos": ...}
static func leer(nombre: String) -> Dictionary:
	var base := ProjectSettings.globalize_path(SALIDA) + nombre
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(base + ".json"))
	var b := FileAccess.get_file_as_bytes(base + ".bin")
	var campos := {}
	for c in d["campos"]:
		var n := 4
		for x in c["forma"]:
			n *= int(x)
		var trozo := b.slice(int(c["desde"]), int(c["desde"]) + n)
		var columnas := int(c["forma"][1]) if c["forma"].size() > 1 else 1
		if c["tipo"] == "i32":
			campos[c["nombre"]] = trozo.to_int32_array()
		else:
			var f := trozo.to_float32_array()
			match columnas:
				2: campos[c["nombre"]] = _v2(f)
				3: campos[c["nombre"]] = _v3(f)
				_: campos[c["nombre"]] = f
	d["campos"] = campos
	return d


static func _v3(f: PackedFloat32Array) -> PackedVector3Array:
	var s := PackedVector3Array()
	s.resize(f.size() / 3)
	for i in s.size():
		s[i] = Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2])
	return s


static func _v2(f: PackedFloat32Array) -> PackedVector2Array:
	var s := PackedVector2Array()
	s.resize(f.size() / 2)
	for i in s.size():
		s[i] = Vector2(f[i * 2], f[i * 2 + 1])
	return s


static func _colores(f: PackedFloat32Array) -> PackedColorArray:
	var s := PackedColorArray()
	s.resize(f.size() / 4)
	for i in s.size():
		s[i] = Color(f[i * 4], f[i * 4 + 1], f[i * 4 + 2], f[i * 4 + 3])
	return s


## Arreglos de Mesh a partir de los campos "<pre>v, <pre>n..." (el dibujo de Godot es al revés: se da vuelta cada triángulo)
static func arreglos(c: Dictionary, pre := "", idx := "idx") -> Array:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = c[pre + "v"]
	a[Mesh.ARRAY_NORMAL] = c[pre + "n"]
	if c.has(pre + "t"):
		a[Mesh.ARRAY_TANGENT] = c[pre + "t"]
	if c.has(pre + "uv"):
		a[Mesh.ARRAY_TEX_UV] = c[pre + "uv"]
	if c.has(pre + "col"):
		a[Mesh.ARRAY_COLOR] = _colores(c[pre + "col"])
	if c.has(pre + "huesos"):
		a[Mesh.ARRAY_BONES] = c[pre + "huesos"]
		a[Mesh.ARRAY_WEIGHTS] = c[pre + "pesos"]
	a[Mesh.ARRAY_INDEX] = _al_derecho(c[pre + idx], a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL])
	return a


## Godot dibuja la cara cuyos vértices giran como el reloj: se da vuelta la malla si hace falta.
static func _al_derecho(idx: PackedInt32Array, v: PackedVector3Array, n: PackedVector3Array) -> PackedInt32Array:
	var votos := 0
	for t in range(0, idx.size(), 3):
		var cara := (v[idx[t + 1]] - v[idx[t]]).cross(v[idx[t + 2]] - v[idx[t]])
		votos += 1 if cara.dot(n[idx[t]]) > 0.0 else -1
	if votos > 0:
		for t in range(0, idx.size(), 3):
			var x := idx[t + 1]
			idx[t + 1] = idx[t + 2]
			idx[t + 2] = x
	return idx


## Versiones con menos triángulos para cuando se ve de lejos: {distancia: índices}
static func lods(a: Array) -> Dictionary:
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
	im.generate_lods(25.0, 60.0, [])
	var s := {}
	for i in im.get_surface_lod_count(0):
		s[im.get_surface_lod_size(0, i)] = im.get_surface_lod_indices(0, i)
	return s


func _cuerpo(nombre: String) -> void:
	var d := leer(nombre + "_cuerpo")
	var r := CuerpoPersonaje.new()
	r.nombre = nombre
	r.arreglos = arreglos(d["campos"])
	r.lods = lods(r.arreglos)
	r.indices_manos = arreglos(d["campos"], "", "idx_manos")[Mesh.ARRAY_INDEX]
	r.alto = d["datos"]["alto"]
	r.escala_brazo = d["datos"]["k_brazo"]
	for h in d["datos"]["art"]:
		var p: Array = d["datos"]["art"][h]
		r.art[h] = Vector3(p[0], p[1], p[2])
	r.brazo_izq = _brazo(nombre, "Izq")
	r.brazo_der = _brazo(nombre, "Der")
	r.cabeza = _cabeza(nombre)
	var error := ResourceSaver.save(r, DESTINO + "cuerpos/" + nombre + ".res", ResourceSaver.FLAG_COMPRESS)
	print("cuerpo ", nombre, " error=", error, " triángulos=", r.arreglos[Mesh.ARRAY_INDEX].size() / 3, " lods=", r.lods.values().map(func(x): return x.size() / 3))


## El brazo con dedos de siempre con los vértices movidos: mismos huesos, colores y materiales.
func _brazo(nombre: String, lado: String) -> ArrayMesh:
	var c: Dictionary = leer(nombre + "_brazo_" + lado)["campos"]
	var e: Node = load(BRAZOS).instantiate()
	var m := ArrayMesh.new()
	for hijo in e.get_children():
		if not String(hijo.name).contains(lado):
			continue
		var original: Mesh = (hijo.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		for s in original.get_surface_count():
			var a: Array = original.surface_get_arrays(s)
			a[Mesh.ARRAY_VERTEX] = c["v%d" % s]
			a[Mesh.ARRAY_NORMAL] = c["n%d" % s]
			a[Mesh.ARRAY_TANGENT] = null
			a[Mesh.ARRAY_INDEX] = c["i%d" % s]
			if c.has("orig%d" % s):   # la piel: con la hoja de textura del cuerpo, tiene vértices repetidos
				var orig: PackedInt32Array = c["orig%d" % s]
				a[Mesh.ARRAY_TEX_UV] = c["uv%d" % s]
				a[Mesh.ARRAY_TANGENT] = c["t%d" % s]
				a[Mesh.ARRAY_COLOR] = _colores(c["col%d" % s])
				a[Mesh.ARRAY_TEX_UV2] = null
				var huesos := PackedInt32Array()
				var pesos := PackedFloat32Array()
				for o in orig:
					for k in 4:
						huesos.append(a[Mesh.ARRAY_BONES][o * 4 + k])
						pesos.append(a[Mesh.ARRAY_WEIGHTS][o * 4 + k])
				a[Mesh.ARRAY_BONES] = huesos
				a[Mesh.ARRAY_WEIGHTS] = pesos
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			m.surface_set_material(s, original.surface_get_material(s))
			m.surface_set_name(s, original.surface_get_name(s))
	e.free()
	return m


func _cabeza(nombre: String) -> PiezaPersonaje:
	var d := leer(nombre + "_cabeza")
	var c: Dictionary = d["campos"]
	var p := PiezaPersonaje.new()
	p.nombre = nombre + "_cabeza"
	var piel := arreglos(c)
	var ojos := arreglos(c, "ojo_")
	var n: int = ojos[Mesh.ARRAY_VERTEX].size()
	var huesos := PackedInt32Array()
	var pesos := PackedFloat32Array()
	for i in n:   # los ojos van enteros con la cabeza (hueso 3)
		huesos.append_array([3, 0, 0, 0])
		pesos.append_array([1.0, 0.0, 0.0, 0.0])
	ojos[Mesh.ARRAY_BONES] = huesos
	ojos[Mesh.ARRAY_WEIGHTS] = pesos
	p.partes = [
		{"nombre": "piel", "arreglos": piel, "lods": lods(piel)},
		{"nombre": "ojos", "arreglos": ojos, "lods": {}},
	]
	for f in d["datos"]["caras"]:
		p.formas[f] = [{"v": c["cara_" + f], "n": c["cara_n_" + f]}, {"v": c["cara_ojo_" + f]}]
	p.datos = {"ojos": d["datos"]["ojos"]}
	return p


## Pelo, barba, lentes ("pieza": se acomodan a la cara) y ropa ("prenda": una por cuerpo, malla directa).
func _pieza(d: Dictionary) -> void:
	var c: Dictionary = d["campos"]
	var nombres: Array = d["datos"].get("partes", [""])
	if d["tipo"] == "prenda":
		var m := ArrayMesh.new()
		for i in nombres.size():
			var a := arreglos(c, nombres[i])
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods(a))
			m.surface_set_name(i, String(nombres[i]).trim_suffix("_"))
		m.set_meta(&"datos", d["datos"])
		print("prenda ", d["nombre"], " error=", ResourceSaver.save(m, DESTINO + "piezas/" + d["nombre"] + ".res", ResourceSaver.FLAG_COMPRESS))
		return
	var p := PiezaPersonaje.new()
	p.nombre = d["nombre"]
	for pre in nombres:
		var a := arreglos(c, pre)
		var parte := {"nombre": String(pre).trim_suffix("_"), "arreglos": a, "lods": lods(a)}
		if c.has(pre + "ancla"):
			parte["ancla"] = c[pre + "ancla"]
			parte["ancla_peso"] = c[pre + "ancla_peso"]
		p.partes.append(parte)
	for f in d["datos"].get("formas", []):
		p.formas[f] = nombres.map(func(pre): return {"v": c[pre + "forma_" + f]})
	p.datos = d["datos"]
	print("pieza ", d["nombre"], " error=", ResourceSaver.save(p, DESTINO + "piezas/" + d["nombre"] + ".res", ResourceSaver.FLAG_COMPRESS))
