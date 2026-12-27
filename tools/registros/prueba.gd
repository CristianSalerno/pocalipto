extends SceneTree
## Juega solo un ratito y comprueba que el registro lo apunta (sin ventana):
##   POCALIPTO_REGISTRO=1 godot --headless --path . -s res://tools/registros/prueba.gd

func _initialize() -> void:
	_probar.call_deferred()

func _probar() -> void:
	var registro: Node = root.get_node("Registro")
	root.get_node("Ajustes").intro = false
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	await create_timer(12.0).timeout
	var m: Node = current_scene
	m.recoger("m", 6)
	m.alternar_pistola()
	await create_timer(1.0).timeout
	m.disparar()
	await create_timer(0.6).timeout
	m.disparar()
	var e: Node = m.crear_enemigo(m.jugador.global_position + Vector3(2, 0, 0))
	await create_timer(0.5).timeout
	e.morir()
	m.jugador_herido(5.0, m.jugador.global_position)
	m.mostrar_mensaje("Log test")
	push_error("error de prueba en " + OS.get_environment("HOME") + "/algo")
	var coche: Node = get_first_node_in_group("vehiculos")
	if coche:
		m.subir_al_coche(coche)
		await create_timer(0.6).timeout
		m.bajar_del_coche(true)
	await create_timer(1.0).timeout
	m._lanzar_horda()
	m.jugador_herido(500.0, m.jugador.global_position)
	await create_timer(11.0).timeout
	print("ARCHIVO ", ProjectSettings.globalize_path(registro.ruta))
	quit()
