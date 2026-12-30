extends SceneTree
## Saca los iconos de los objetos legendarios (256 x 256, fondo transparente) a assets/objetos/.
##   tools/capturas_luz/godot_quieto.sh --path . -s res://tools/legendarios/iconos.gd [-- nombre ...]

## Con "lamina=RUTA.png" saca además una foto de cada modelo (también las estructuras), todas juntas.
const GIROS := {"leg_clima": ["clima", Vector3(0.3, 0.55, 0)], "leg_tesla": ["tesla", Vector3(0.3, 0.55, 0)],
	"leg_sputnik": ["sputnik", Vector3(0.3, 0.55, 0)], "leg_exo": ["exo", Vector3(0.2, 0.55, 0)],
	"leg_samovar": ["samovar", Vector3(0.3, 0.45, 0)], "leg_acordeon": ["acordeon", Vector3(0.35, 0.45, 0)],
	"leg_laika": ["laika", Vector3(0.25, 0.8, 0)], "leg_cohete": ["cohete", Vector3(0.25, 0.55, 0)],
	"leg_valija": ["valija", Vector3(0.45, 0.45, 0)], "leg_copiadora": ["copiadora", Vector3(0.35, 0.55, 0)]}
const OTROS := {"_cofre": ["cofre", Vector3(0.4, 0.5, 0)], "_torre": ["torre", Vector3(0.15, 0.5, 0)],
	"_tanque": ["tanque", Vector3(0.15, 0.5, 0)], "_puno": ["puno", Vector3(0.15, 2.6, 0)],
	"_trampolin": ["trampolin", Vector3(0.15, 1.9, 0)], "_capsula": ["capsula", Vector3(0.3, 0.5, 0)]}


func _initialize() -> void:
	_sacar()


func _sacar() -> void:
	var sv := SubViewport.new()
	sv.size = Vector2i(512, 512)
	sv.transparent_bg = true
	sv.own_world_3d = true
	sv.msaa_3d = Viewport.MSAA_4X
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.86, 0.9, 1.0)
	e.ambient_light_energy = 0.75
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	we.environment = e
	sv.add_child(we)
	for d in [[Vector3(-35, 35, 0), 1.35, Color(1, 0.96, 0.88)], [Vector3(-10, -120, 0), 0.7, Color(0.75, 0.85, 1.0)]]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = d[0]
		l.light_energy = d[1]
		l.light_color = d[2]
		sv.add_child(l)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	sv.add_child(cam)
	cam.current = true
	cam.far = 200.0
	var pedidos := []
	var lamina := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("lamina="):
			lamina = a.trim_prefix("lamina=")
		else:
			pedidos.append(a)
	var todos: Dictionary = GIROS.duplicate()
	if lamina != "":
		todos.merge(OTROS)
	var fotos: Array[Image] = []
	for nombre in todos:
		if not pedidos.is_empty() and not nombre in pedidos:
			continue
		var n: Node3D = load("res://assets/legendarios/%s.glb" % todos[nombre][0]).instantiate()
		var eje := Node3D.new()
		sv.add_child(eje)
		eje.add_child(n)
		eje.rotation = todos[nombre][1]
		for i in 6:
			await process_frame
		var caja := AABB()
		var primera := true
		for m in eje.find_children("*", "MeshInstance3D", true, false):
			if not m.is_visible_in_tree() or m.mesh == null:
				continue
			var c: AABB = m.global_transform * m.get_aabb()
			caja = c if primera else caja.merge(c)
			primera = false
		cam.size = maxf(caja.size.x, caja.size.y) * 1.08
		cam.global_position = caja.get_center() + Vector3(0, 0, 60)
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := sv.get_texture().get_image()
		var usado := img.get_used_rect()
		if usado.size.x > 0:   # recorta y centra: que llene el cuadro
			var lado := int(maxi(usado.size.x, usado.size.y) * 1.1)
			var lienzo := Image.create(lado, lado, false, img.get_format())
			lienzo.blit_rect(img, usado, (Vector2i(lado, lado) - usado.size) / 2)
			img = lienzo
		img.convert(Image.FORMAT_RGBA8)
		var foto: Image = img.duplicate()
		foto.resize(440, 440, Image.INTERPOLATE_LANCZOS)
		fotos.append(foto)
		img.resize(256, 256, Image.INTERPOLATE_LANCZOS)
		if nombre in GIROS:
			img.save_png("res://assets/objetos/%s.png" % nombre)
		print("# ", nombre, " ", usado)
		eje.queue_free()
		await process_frame
	if lamina != "":
		var hoja := Image.create(440 * 4, 440 * ceili(fotos.size() / 4.0), false, Image.FORMAT_RGBA8)
		hoja.fill(Color(0.55, 0.58, 0.6))
		for i in fotos.size():
			hoja.blend_rect(fotos[i], Rect2i(0, 0, 440, 440), Vector2i(i % 4, i / 4) * 440)
		hoja.save_png(lamina)
	quit()
