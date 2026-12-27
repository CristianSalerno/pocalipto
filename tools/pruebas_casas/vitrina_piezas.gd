extends SceneTree
## VITRINA: fotos de piezas sueltas de assets/casas, sin cargar el mundo (rápido, para repasar modelos).
## Uso: godot --path . -s tools/pruebas_casas/vitrina_piezas.gd -- carpeta pieza1,pieza2,... [noche]


func _initialize() -> void:
	await process_frame
	var arg := OS.get_cmdline_user_args()
	var Mat = load("res://scripts/3d/casas/materiales_casa.gd")
	var raiz := Node3D.new()
	root.add_child(raiz)
	var noche := arg.size() > 2
	RenderingServer.global_shader_parameter_set("noche", 1.0 if noche else 0.0)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-40, 35, 0)
	sol.light_energy = 0.15 if noche else 1.3
	sol.shadow_enabled = true
	raiz.add_child(sol)
	var w := WorldEnvironment.new()
	w.environment = Environment.new()
	w.environment.background_mode = Environment.BG_COLOR
	w.environment.background_color = Color("#6f7a80") if not noche else Color("#101418")
	w.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	w.environment.ambient_light_color = Color.WHITE
	w.environment.ambient_light_energy = 0.1 if noche else 0.55
	raiz.add_child(w)
	var cam := Camera3D.new()
	cam.fov = 32
	raiz.add_child(cam)
	var nombres: PackedStringArray = arg[1].split(",")
	var lado := 320
	var cols := mini(5, nombres.size())
	var hoja := Image.create(lado * cols, lado * ceili(nombres.size() / float(cols)), false, Image.FORMAT_RGB8)
	root.size = Vector2i(lado, lado)
	for i in nombres.size():
		var m := MeshInstance3D.new()
		m.mesh = Mat.pieza(nombres[i])
		if m.mesh == null:
			print("FALTA ", nombres[i])
			continue
		raiz.add_child(m)
		var c: AABB = m.mesh.get_aabb()
		var r := c.size.length() / 2.0
		cam.position = c.get_center() + Vector3(0.45, 0.3, 1.0).normalized() * r / sin(deg_to_rad(15.0))
		cam.look_at(c.get_center())
		cam.far = r * 20.0
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(lado, lado)
		hoja.blit_rect(im, Rect2i(0, 0, lado, lado), Vector2i(i % cols, i / cols) * lado)
		m.free()
	hoja.save_png(arg[0] + "/vitrina.png")
	print("FIN")
	quit()
