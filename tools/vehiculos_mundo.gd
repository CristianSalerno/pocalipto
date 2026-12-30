extends SceneTree
## Prueba en el patio de vehículos de verdad, con las teclas de verdad (VR-03 y VR-04): la cuerda, y tirar la lancha al lago.
## tools/capturas_luz/godot_quieto.sh --path . -s res://tools/vehiculos_mundo.gd -- carpeta

var m: Node
var salida := ""
var REM: Script


func _initialize() -> void:
	salida = OS.get_cmdline_user_args()[0]
	root.size = Vector2i(1280, 720)
	root.get_node("Ajustes").patio_vehiculos = true
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	for i in 200:
		await process_frame
	m = current_scene
	REM = load("res://scripts/3d/vehiculos/remolque_vehiculo.gd")
	print("vehiculos ", get_nodes_in_group("vehiculos").size(), " lago ", m.patio.lago)
	await create_timer(4.0).timeout  # (que se vaya el cartel del principio)
	var parte: String = OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else ""
	if parte != "lancha":
		await _cuerda()
	if parte != "cuerda":
		await _lancha()
	quit()


func _espera(n: int) -> void:
	for i in n:
		await physics_frame


func _tecla(a: String) -> void:
	for si in [true, false]:
		var e := InputEventAction.new()
		e.action = a
		e.pressed = si
		Input.parse_input_event(e)
		await _espera(5)


func _parar_en(p: Vector3, mirar: Vector3) -> void:
	m.jugador.global_position = Vector3(p.x, load("res://scripts/mundo_vivo.gd") and root.get_node("MundoVivo").altura(p) + 0.05, p.z)
	var d := mirar - p
	m.jugador.mirando = atan2(-d.x, -d.z)
	await _espera(6)


func _foto(n: String) -> void:
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	var i := root.get_texture().get_image()
	i.save_png(salida.path_join(n + ".png"))


func _cuerda() -> void:
	var a: Node3D = m.get_node("patio_sedan")
	var b: Node3D = m.get_node("patio_lata")
	b.global_position = a.global_transform * Vector3(0, 0, 8.0)
	b.reset_physics_interpolation()
	m.mochila.anadir("soga", 1)
	var g: Vector3 = REM.gancho(a, 1.0)
	await _parar_en(g + a.global_basis.z * 0.9 + a.global_basis.x * 0.3, g)
	print("a pie, detrás del sedán: ", REM.texto(a, false))
	await _foto("cuerda1")
	await _tecla("fabricar")
	print("  después de G: punta ", a.extra.get("punta"), " sogas ", m.mochila.cantidad("Tow rope"))
	g = REM.gancho(b, -1.0)
	await _parar_en(g - b.global_basis.z * 0.9 + b.global_basis.x * 0.3, g)
	print("delante de la lata: ", REM.texto(b, false))
	await _foto("cuerda2")
	await _tecla("fabricar")
	print("  después de G: ", a.extra.get("cuerda"), " / ", b.extra.get("atado"))
	m.subir_al_coche(a)
	await _espera(30)
	a.motor_encendido = true
	Input.action_press("mover_arriba")
	await _espera(240)
	print("arrastra: ", snappedf(a.velocidad * 3.6, 0.1), " km/h la lata ", snappedf(b.vel.length() * 3.6, 0.1), " separados ", snappedf(a.global_position.distance_to(b.global_position), 0.1))
	await _foto("cuerda3")
	Input.action_release("mover_arriba")
	Input.action_press("mover_abajo")
	await _espera(60)
	Input.action_release("mover_abajo")
	m.bajar_del_coche(true)
	await _espera(10)


func _lancha() -> void:
	m.patio.ir_al_lago()
	for i in 240:
		await process_frame
	var a: Node3D = m.get_node_or_null("patio_tren_auto")
	var t: Node3D = m.get_node_or_null("patio_tren_trailer")
	var b: Node3D = m.get_node_or_null("patio_tren_lancha")
	print("tren: ", a, " ", t, " ", b)
	if a == null:
		return
	print("auto ", a.global_position, " tráiler ", t.global_position, " lancha ", b.global_position, " sobre ", b.extra)
	await _parar_en(t.global_transform * Vector3(2.0, 0, 0), t.global_position)
	print("al lado del tráiler: G ", REM.texto(t, false), " · E ", t.texto_accion())
	await _foto("lago1")
	await _parar_en(REM.gancho(t, -1.0) + t.global_basis.x * 1.2, REM.gancho(t, -1.0))
	print("en la lanza: ", REM.texto(t, false))
	m.subir_al_coche(a)
	await _espera(60)
	await _foto("lago2")
	Input.action_press("mover_abajo")
	for i in 900:
		await physics_frame
		if i % 60 == 0:
			print("  ", i / 60, "s auto ", snappedf(a.velocidad * 3.6, 0.1), " agua ", snappedf(a.hondo_agua, 0.01), " tráiler agua ", snappedf(t.hondo_agua, 0.01), " y ", snappedf(b.global_position.y, 0.01), " ", b.extra.get("sobre", ""))
		if b.has_meta("cuna") and b.get_meta("cuna").vs > 0.0:
			break
	Input.action_release("mover_abajo")
	Input.action_press("mover_arriba")
	await _espera(25)
	Input.action_release("mover_arriba")
	await _foto("lago3")
	await _espera(180)
	print("flota: ", b.extra.get("sobre", "") == "", " a ", snappedf(b.global_position.distance_to(t.global_position), 0.1), " m del tráiler")
	await _foto("lago4")
	Input.action_press("mover_arriba")
	for i in 6:
		await _espera(30)
		var c := a.get_last_slide_collision() as KinematicCollision3D
		var ct := t.get_last_slide_collision() as KinematicCollision3D
		print("   ", snappedf(a.velocidad * 3.6, 0.1), " km/h z ", snappedf(a.global_position.z, 0.1), " auto toca ", c.get_collider() if c else "nada", " tráiler toca ", ct.get_collider() if ct else "nada")
	Input.action_release("mover_arriba")
	print("sale: ", snappedf(a.velocidad * 3.6, 0.1), " km/h, agua ", snappedf(a.hondo_agua, 0.01))
