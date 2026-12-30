extends SceneTree
## Dibuja el icono de la radio de bolsillo a partir de su modelo 3D:
##   tools/capturas_luz/godot_quieto.sh --path . -s res://tools/propaganda/icono_radio.gd -- assets/objetos/radio_portatil.png

func _initialize() -> void:
	_dibujar.call_deferred()


func _dibujar() -> void:
	var v := SubViewport.new()
	v.size = Vector2i(256, 256)
	v.transparent_bg = true
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_8X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	v.add_child(load("res://assets/objetos/radio_portatil.tscn").instantiate())
	var aire := WorldEnvironment.new()
	aire.environment = Environment.new()
	aire.environment.background_mode = Environment.BG_COLOR
	aire.environment.background_color = Color(0, 0, 0, 0)
	aire.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	aire.environment.ambient_light_color = Color(1, 0.95, 0.88)
	aire.environment.ambient_light_energy = 0.7
	v.add_child(aire)
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.8, -0.5, 0)
	sol.light_energy = 1.4
	v.add_child(sol)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 0.29
	v.add_child(cam)
	cam.look_at_from_position(Vector3(-0.3, 0.3, 0.7), Vector3(0, 0.125, 0))
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	v.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit()
