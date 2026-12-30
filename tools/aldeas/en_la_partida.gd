extends SceneTree
## FOTO de una aldea dentro de la partida, de día, con su gente en su puesto.
##   POCALIPTO_SEMILLA=11 POCALIPTO_ALDEA=fort_mullet tools/capturas_luz/godot_quieto.sh --path . -s res://tools/aldeas/en_la_partida.gd
## Quedan en _capturas_personajes/aldea_en_la_partida_{todo,cerca,perro,grupo}.png  (en "grupo" se los junta delante del fuego para que entren todos)

var mundo: Node


func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var a := root.get_node("Ajustes")
	a.mapa_aleatorio = true
	a.intro = false
	a.hora_inicio = 13
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	_fotos.call_deferred()


func _esperar(n: int) -> void:
	for i in n:
		await physics_frame


func _fotos() -> void:
	await _esperar(90)
	mundo = current_scene
	mundo.depuracion.inmortal = true
	mundo.clima.poner("despejado", 600.0)
	mundo.reloj.minutos = 13 * 60.0
	var m = mundo.modulo("aldeas")
	if m.aldeas.is_empty():
		print("sin aldea")
		quit(1)
		return
	var a: Node3D = m.aldeas.values()[0]
	mundo.jugador.global_position = a.to_global(Vector3(0, 0.1, 15))
	var visor := SubViewport.new()
	visor.size = Vector2i(1600, 900)
	visor.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(visor)
	var camara := Camera3D.new()
	visor.add_child(camara)
	camara.current = true
	await _esperar(420)
	for z in get_nodes_in_group("enemigos"):
		z.queue_free()
	print("gente=", a.gente.size(), " perro=", a.perro != null)
	for v in [["todo", Vector3(1.5, 3.2, 13.5), Vector3(0, 1.0, -2), 48.0], ["cerca", Vector3(1.2, 1.7, 5.5), Vector3(0, 1.1, -3), 55.0]]:
		await _foto(camara, visor, v[0], a.to_global(v[1]), a.to_global(v[2]), v[3])
	if a.perro:
		var p: Vector3 = a.perro.global_position
		await _foto(camara, visor, "perro", p + (mundo.jugador.global_position - p).normalized() * 2.6 + Vector3.UP * 0.9, p + Vector3.UP * 0.4, 35.0)
	# todos juntos, posando
	var desde := a.to_global(Vector3(0, 1.45, 9.2))
	var i := 0
	for s in a.gente.values():
		s.set_physics_process(false)
		s.set_process(false)
		s.velocity = Vector3.ZERO
		s.estado = "rebuscar"
		s.global_position = a.to_global(Vector3((i - 3) * 1.12, 0, 3.3 - absf(i - 3) * -0.12))
		s.etiqueta.visible = false
		s.burbuja.visible = false
		s.modelo.look_at(Vector3(desde.x, s.modelo.global_position.y, desde.z))
		i += 1
	if a.perro:
		a.perro.set_physics_process(false)
		a.perro._burbuja.visible = false
		a.perro.global_position = a.to_global(Vector3(0.55, 0, 4.3))
		a.perro.look_at(Vector3(desde.x, a.perro.global_position.y, desde.z))
		a.perro.modelo.poner("sentado", 0.0)
	for k in 60:
		for s in a.gente.values():
			s._animar(0.0)
		await physics_frame
	await _foto(camara, visor, "grupo", desde, a.to_global(Vector3(0, 1.15, 0)), 47.0)
	quit()


func _foto(camara: Camera3D, visor: SubViewport, nombre: String, desde: Vector3, mira: Vector3, fov: float) -> void:
	camara.fov = fov
	camara.look_at_from_position(desde, mira)
	await _esperar(20)
	await RenderingServer.frame_post_draw
	visor.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://_capturas_personajes/aldea_en_la_partida_%s.png" % nombre))
