extends SceneTree
## FOTOS de los edificios de una aldea, por fuera y por dentro, en la partida (AL-03).
##   POCALIPTO_SEMILLA=11 POCALIPTO_ALDEA=fort_mullet tools/capturas_luz/godot_quieto.sh --path . -s res://tools/aldeas/edificios.gd
##   POCALIPTO_CUALES=fm_rancho,todo   solo esos ("todo" = la aldea desde arriba)
##   POCALIPTO_HORA=22                 a otra hora (13 si no se dice)
## Quedan en _capturas_personajes/edificio_{planta}_{fuera,dentro,oeste,este}.png y aldea_todo_{1,2}.png

var mundo: Node
var visor: SubViewport
var camara: Camera3D


func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var a := root.get_node("Ajustes")
	a.mapa_aleatorio = true
	a.intro = false
	a.hora_inicio = _hora()
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	_fotos.call_deferred()


func _hora() -> int:
	var h := OS.get_environment("POCALIPTO_HORA")
	return int(h) if h != "" else 13


func _esperar(n: int) -> void:
	for i in n:
		await physics_frame


func _fotos() -> void:
	await _esperar(90)
	mundo = current_scene
	mundo.depuracion.inmortal = true
	mundo.clima.poner("despejado", 600.0)
	var m = mundo.modulo("aldeas")
	if m.aldeas.is_empty():
		print("sin aldea")
		quit(1)
		return
	var a: Node3D = m.aldeas.values()[0]
	visor = SubViewport.new()
	visor.size = Vector2i(1600, 900)
	visor.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(visor)
	camara = Camera3D.new()
	visor.add_child(camara)
	camara.current = true
	mundo.jugador.global_position = a.to_global(Vector3(0, 0.1, 10))
	var cuales := OS.get_environment("POCALIPTO_CUALES").split(",", false)
	await _esperar(300)
	for z in get_nodes_in_group("enemigos"):
		z.queue_free()
	mundo.reloj.minutos = _hora() * 60.0
	if cuales.is_empty() or "todo" in cuales:
		await _foto("aldea_todo_1", a.to_global(Vector3(10, 26, 62)), a.to_global(Vector3(0, 0, -4)), 55.0)
		await _foto("aldea_todo_2", a.to_global(Vector3(1.5, 2.2, 30)), a.to_global(Vector3(0, 2.0, -10)), 70.0)
	for e in a.edificios:
		var n: String = e.obra.nombre_planta
		if not cuales.is_empty() and not n in cuales:
			continue
		var t: Vector2i = mundo.modulo("casas").tamano(n)
		mundo.jugador.global_position = e.to_global(Vector3(t.x + 2.0, 0.1, t.y + 5.0))  # (a un costado, que no salga)
		e.montar(0)
		await _esperar(150)
		for s in a.gente.values():
			s.etiqueta.visible = false
		await _foto("edificio_%s_fuera" % n, e.to_global(Vector3(t.x * 0.5 - 4.0, 2.2, t.y + t.x * 0.95)), e.to_global(Vector3(t.x * 0.5, 2.6, t.y)), 60.0)
		await _foto("edificio_%s_dentro" % n, e.to_global(Vector3(t.x * 0.5 - 0.6, 1.75, t.y - 0.45)), e.to_global(Vector3(t.x * 0.5, 1.35, 0)), 88.0)
		await _foto("edificio_%s_oeste" % n, e.to_global(Vector3(t.x - 0.6, 1.9, t.y - 0.6)), e.to_global(Vector3(0, 1.2, t.y * 0.3)), 80.0)
		await _foto("edificio_%s_este" % n, e.to_global(Vector3(0.6, 1.9, t.y - 0.6)), e.to_global(Vector3(t.x, 1.2, t.y * 0.3)), 80.0)
	quit()


func _foto(nombre: String, desde: Vector3, mira: Vector3, fov: float) -> void:
	camara.fov = fov
	camara.look_at_from_position(desde, mira)
	await _esperar(20)
	await RenderingServer.frame_post_draw
	visor.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://_capturas_personajes/%s.png" % nombre))
