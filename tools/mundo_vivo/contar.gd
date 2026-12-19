extends SceneTree
## CONTAR lo que hay en el campo alrededor del jugador (sin ventana): cuántas copias de cada cosa
## (plantas, árboles, piedras...) hay en las parcelas creadas. Para revisar las reglas de reparto.
##   godot --headless --path . -s res://tools/mundo_vivo/contar.gd -- [bioma]

func _initialize() -> void:
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = true
	OS.set_environment("POCALIPTO_SEMILLA", "4242")
	ajustes.intro = false
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	_contar.call_deferred()


func _contar() -> void:
	for i in 30:
		await process_frame
	var mundo = current_scene
	var mg = mundo.mundo_grande
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		for radio in range(150, 3000, 40):
			var hallado := false
			for a in 24:
				var p: Vector3 = mg.centro + Vector3(cos(a * TAU / 24.0), 0, sin(a * TAU / 24.0)) * radio
				if mg.bioma(p.x, p.z) == args[0]:
					mundo.jugador.global_position = p
					hallado = true
					break
			if hallado:
				break
	var t0 := Time.get_ticks_msec()
	mg.crear_todo_ya()
	print("crear parcelas: %d ms, %d parcelas" % [Time.get_ticks_msec() - t0, mg.parcelas.size()])
	var cuenta := {}
	for c in mg.parcelas:
		for n in mg.parcelas[c].get_children():
			if n is MultiMeshInstance3D:
				var clave: String = n.name.rstrip("0123456789@")
				cuenta[clave] = cuenta.get(clave, 0) + n.multimesh.instance_count
	print(cuenta)
	quit()
