extends SceneTree
## Fotos de sitios del mundo grande (orillas, campamentos...).
## … -s res://tools/pruebas_sueltos/sitios.gd -- carpeta nombre:x:z:distancia [...]
func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var aj = root.get_node("Ajustes")
	aj.mapa_aleatorio = true; aj.intro = false; aj.patio_vehiculos = false
	_correr(OS.get_cmdline_user_args())
func _correr(a: PackedStringArray) -> void:
	await process_frame
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	for i in 5: await process_frame
	var m = current_scene
	while m == null or not m.is_node_ready():
		await process_frame
		m = current_scene
	for i in 60: await process_frame
	while m.precalentando(): await process_frame
	m.reloj.minutos_por_segundo = 0.0
	m.reloj.minutos = 11 * 60.0
	m.hud.visible = false
	m.clima.poner("despejado", 300); m.clima.fijo = true
	var c := Camera3D.new(); m.add_child(c); c.fov = 55
	for s in a.slice(1):
		var p := s.split(":")
		var d := float(p[3])
		var q := Vector3(float(p[1]), 0, float(p[2]))
		for paso in 2:
			q.y = root.get_node("MundoVivo").altura(q)
			m.jugador.global_position = q
			m.supervivencia.salud = 100.0
			for i in 300: await process_frame
		for vista in 2:
			c.look_at_from_position(q + Vector3(d if vista == 0 else -d, d * 0.55, d * 0.6), q)
			c.make_current()
			for i in 30: await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s_%d.png" % [a[0], p[0], vista])
		print(p[0], " ", q, " agua ", root.get_node("MundoVivo").profundidad_agua(q) if root.get_node("MundoVivo").has_method("profundidad_agua") else "?")
	print("FIN")
	quit()
