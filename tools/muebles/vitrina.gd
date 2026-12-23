extends SceneTree
# Vitrina de muebles: una tira de fotos con todas las piezas de un tema, en filas, junto a una silueta de 1,75 m.
# godot ... -s tools/muebles/vitrina.gd -- <salida sin .jpg> <tema> [abierto] [claves,separadas]
const ANCHO := 1900

func _initialize() -> void:
	_correr()

func _correr() -> void:
	var a := OS.get_cmdline_user_args()
	var tema: String = a[1]
	var abierto := a.has("abierto")
	var solo: PackedStringArray = a[a.size() - 1].split(",") if a.size() > 2 and a[a.size() - 1] != "abierto" else PackedStringArray()
	var raiz := Node3D.new()
	root.add_child(raiz)
	root.size = Vector2i(ANCHO, 1000)
	var am := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.36, 0.36, 0.34)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.8, 0.85, 0.9)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	am.environment = e
	raiz.add_child(am)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-42, 35, 0)
	sol.light_energy = 1.5
	sol.light_color = Color(1, 0.95, 0.86)
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 25
	raiz.add_child(sol)
	var piso := MeshInstance3D.new()
	piso.mesh = PlaneMesh.new()
	(piso.mesh as PlaneMesh).size = Vector2(60, 60)
	var mp := StandardMaterial3D.new()
	mp.albedo_color = Color(0.42, 0.4, 0.36)
	piso.material_override = mp
	raiz.add_child(piso)
	var cam := Camera3D.new()
	cam.fov = 22
	raiz.add_child(cam)
	for i in 20:
		await process_frame
	var grandes := []
	var chicos := []
	for k in MueblesMedidas.M:
		var m: Array = MueblesMedidas.M[k]
		if (tema != "todo" and m[0] != tema and solo.is_empty()) or (not solo.is_empty() and not solo.has(k)):
			continue
		var t: Vector3 = m[2]
		(grandes if maxf(t.x, maxf(t.y, t.z)) > 0.62 else chicos).append(k)
	var tiras: Array[Image] = []
	for grupo in [[grandes, 6.5, 0.22], [chicos, 2.2, 0.08]]:
		var fila := []
		var x := 0.0
		var lista: Array = grupo[0]
		for i in lista.size() + 1:
			var fin := i == lista.size()
			var ancho: float = 0.0 if fin else float(MueblesMedidas.M[lista[i]][2].x) + grupo[2]
			if (fin or x + ancho > grupo[1]) and not fila.is_empty():
				tiras.append(await _fila(raiz, cam, fila, x, abierto))
				fila = []
				x = 0.0
			if not fin:
				fila.append([lista[i], x + grupo[2] / 2])
				x += ancho
	var alto := 0
	for t in tiras:
		alto += t.get_height()
	var hoja := Image.create(ANCHO, maxi(alto, 1), false, Image.FORMAT_RGB8)
	var y := 0
	for t in tiras:
		t.convert(Image.FORMAT_RGB8)
		hoja.blit_rect(t, Rect2i(0, 0, ANCHO, t.get_height()), Vector2i(0, y))
		y += t.get_height()
	hoja.save_jpg(a[0] + ".jpg", 0.9)
	print("# vitrina ", tema, " ", grandes.size() + chicos.size(), " piezas ", hoja.get_size())
	quit()

func _fila(raiz: Node3D, cam: Camera3D, fila: Array, ancho: float, abierto: bool) -> Image:
	var nodos := Node3D.new()
	raiz.add_child(nodos)
	var alto := 0.1
	for f in fila:
		var m: Array = MueblesMedidas.M[f[0]]
		var pz := ModelosMuebles.dar(f[0])
		var n := Node3D.new()
		nodos.add_child(n)
		n.position = Vector3(f[1] - m[1].x - ancho / 2, 0.0 if m[1].y > -0.1 else -m[1].y, 0)
		alto = maxf(alto, m[2].y)
		var mi := MeshInstance3D.new()
		mi.mesh = pz.get("malla")
		n.add_child(mi)
		for p in pz.get("partes", {}):
			var q := MeshInstance3D.new()
			q.mesh = pz.partes[p][0]
			q.position = pz.partes[p][1]
			n.add_child(q)
			if abierto:
				match String(p).left(2):
					"pi": q.rotation_degrees.y = -100
					"pd": q.rotation_degrees.y = 100
					"cj": q.position.z += 0.22
					"ta": q.rotation_degrees.x = -75
					"pa": q.rotation_degrees.x = 80
		var l := Label3D.new()
		l.text = f[0]
		l.font_size = 40
		l.pixel_size = ancho / 2600.0
		l.position = Vector3(m[1].x + m[2].x / 2, 0.0, m[1].z + m[2].z + ancho * 0.02)
		l.rotation_degrees.x = -30
		l.no_depth_test = true
		n.add_child(l)
	var d := (ancho * 0.52) / tan(deg_to_rad(cam.fov / 2)) / (float(ANCHO) / 1000.0)
	d = maxf(d, alto * 0.62 / tan(deg_to_rad(cam.fov / 2)))
	cam.position = Vector3(ancho * 0.07, alto * 0.5 + d * 0.3, d)
	cam.look_at(Vector3(0, alto * 0.45, 0))
	for i in 6:
		await process_frame
	var im := root.get_texture().get_image()
	if im.get_width() != ANCHO:
		im.resize(ANCHO, int(im.get_height() * float(ANCHO) / im.get_width()))
	nodos.queue_free()
	var px := 1000.0 / (2.0 * d * tan(deg_to_rad(cam.fov / 2)))
	var h := mini(im.get_height(), int((alto * 1.0 + ancho * 0.1 + 0.25) * px))
	return im.get_region(Rect2i(0, (im.get_height() - h) / 2, ANCHO, h))
