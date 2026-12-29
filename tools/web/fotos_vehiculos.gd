extends SceneTree
## Una foto de cada vehículo con el fondo transparente, para la página. Uso:
## tools/capturas_luz/godot_quieto.sh --path . -s res://tools/web/fotos_vehiculos.gd -- carpeta [clave clave…]
## Después, tools/web/recortar_vehiculos.py las recorta y las pasa a webp.

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var carpeta: String = a[0]
	var claves: Array = Array(a.slice(1))
	if claves.is_empty():
		claves = load("res://datos/vehiculos.gd").LISTA.keys()
	get_root().size = Vector2i(1200, 800)
	get_root().transparent_bg = true
	var w := Node3D.new()
	get_root().add_child(w)
	await process_frame
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.sky = Sky.new()
	env.environment.sky.sky_material = ProceduralSkyMaterial.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment.ssao_enabled = true
	w.add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-48, -140, 0)
	sol.shadow_enabled = true
	sol.light_energy = 1.4
	w.add_child(sol)
	var cam := Camera3D.new()
	cam.fov = 26
	w.add_child(cam)
	cam.current = true
	var Modelo = load("res://scripts/3d/vehiculos/modelo_vehiculo.gd")
	for i in claves.size():
		var m = Modelo.new()
		w.add_child(m)
		m.armar(claves[i], 5 + i * 13)
		m.desgaste(0.12, 0.25)
		var centro: Vector3 = m.caja.get_center()
		var d: float = m.caja.size.length() * 0.5 / sin(deg_to_rad(cam.fov * 0.5))
		cam.position = centro + Vector3(-0.62, 0.36, -0.95).normalized() * d
		cam.look_at(centro)
		for n in 20:
			await process_frame
		get_root().get_texture().get_image().save_png(carpeta.path_join(claves[i] + ".png"))
		m.queue_free()
	print("listas ", claves.size())
	quit()
