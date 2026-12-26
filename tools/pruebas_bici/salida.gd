extends SceneTree
## Foto y prueba corta de la bici abandonada de la parada: que esté, que se pueda montar y que ande.
##   tools/capturas_luz/godot_quieto.sh --path . -s res://tools/pruebas_bici/salida.gd -- /carpeta/de/fotos
var mundo: Node

func _initialize() -> void:
	var aj = root.get_node("Ajustes")
	aj.mapa_aleatorio = true
	aj.intro = true
	OS.set_environment("POCALIPTO_SEMILLA", "4242")
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	DisplayServer.window_set_size(Vector2i(1600, 900))
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	_ir.call_deferred()

func _esperar(s: float) -> void:
	for i in int(s * 60): await physics_frame

func _foto(n: String) -> void:
	await process_frame
	root.get_texture().get_image().save_jpg("%s/bici_%s.jpg" % [OS.get_cmdline_user_args()[0], n], 0.88)

func _ir() -> void:
	await _esperar(4)
	mundo = current_scene
	var c: Node = mundo.modulo("campana")
	if c.intro: c.intro.terminar()
	await _esperar(3)
	var b: Node3D = mundo.get_node_or_null("bici_parada")
	print("BICI ", b, " tipo ", b.tipo, " bat ", b.bateria, " a ", snappedf(b.global_position.distance_to(mundo.jugador.global_position), 0.1), " m; local ", c.parada.to_local(b.global_position))
	await _foto("sentado")
	mundo.jugador.global_position = c.parada.to_global(Vector3(1.6, 0.2, 2.2))
	await _esperar(1.5)
	await _foto("cerca")
	mundo.subir_a_bici(b)
	await _esperar(3)
	var antes := b.global_position
	Input.action_press("arriba") if InputMap.has_action("arriba") else null
	var w := InputEventKey.new(); w.keycode = KEY_W; w.physical_keycode = KEY_W; w.pressed = true
	Input.parse_input_event(w)
	await _esperar(5)
	print("MONTADO ", mundo.bici_actual == b, " anduvo ", snappedf(antes.distance_to(b.global_position), 0.1), " m, bat ", snappedf(b.bateria, 0.1))
	await _foto("andando")
	quit()
