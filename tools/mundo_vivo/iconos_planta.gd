extends SceneTree
## Saca los iconos de los objetos de la planta (256 x 256, fondo transparente) a assets/objetos/.
##   tools/capturas_luz/godot_quieto.sh --path . -s res://tools/mundo_vivo/iconos_planta.gd [-- nombre ...]

const GIROS := {"traje_plomo": ["traje", Vector3(0.5, 0.35, 0)], "mascara_gas": ["mascara", Vector3(0.35, 0.45, 0)],
	"contador": ["contador", Vector3(0.6, 0.5, 0)], "yodo": ["yodo", Vector3(0.45, 3.44, 0)],
	"suero": ["suero", Vector3(0.9, 0.4, 0.5)], "llave_director": ["llave", Vector3(1.2, 0.5, 0)],
	"fusible": ["fusible", Vector3(0.6, 0.5, 0.3)]}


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
	var pedidos := OS.get_cmdline_user_args()
	for nombre in GIROS:
		if not pedidos.is_empty() and not nombre in pedidos:
			continue
		var n: Node3D = load("res://assets/planta/objetos/%s.tscn" % GIROS[nombre][0]).instantiate()
		var eje := Node3D.new()
		sv.add_child(eje)
		eje.add_child(n)
		eje.rotation = GIROS[nombre][1]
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
		cam.global_position = caja.get_center() + Vector3(0, 0, 4)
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
		img.resize(256, 256, Image.INTERPOLATE_LANCZOS)
		img.save_png("res://assets/objetos/%s.png" % nombre)
		print("# ", nombre, " ", usado)
		eje.queue_free()
		await process_frame
	quit()
