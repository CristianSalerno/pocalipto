extends SceneTree
## Mide (con ventana) cuánto salta el personaje EN PANTALLA de un cuadro al siguiente
## mientras corre. Si los saltos van "grande, cero, grande, cero", el temblor viene de que
## el jugador se mueve a 60 Hz (física) y la cámara a la frecuencia de la pantalla.
## tools/pruebas_fisica/godot_quieto.sh --path . -s res://tools/pruebas_fisica/prueba_temblor_pantalla.gd

func _initialize() -> void:
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	_prueba.call_deferred()

func _prueba() -> void:
	for i in 30: await process_frame
	var mundo = current_scene
	var j = mundo.jugador
	var fisica = root.get_node("Fisica")
	j.collision_mask = 0
	print("refresco pantalla: ", DisplayServer.screen_get_refresh_rate(), " Hz · física: ", Engine.physics_ticks_per_second, " · interpolación: ", get_root().physics_interpolation_mode, " ", ProjectSettings.get_setting("physics/common/physics_interpolation"))
	for caso in [["NUEVA", ""], ["VIEJA", ""], ["NUEVA", "mover_derecha"], ["VIEJA", "mover_derecha"], ["NUEVA", "correr"], ["VIEJA", "correr"]]:
		var modo: String = caso[0]
		fisica.poner_todas(modo == "NUEVA")
		if caso[1] != "":
			Input.action_press("mover_derecha")
		if caso[1] == "correr":
			Input.action_press("correr")
		for i in 90: await process_frame
		var antes: Vector2 = mundo.camara.unproject_position(_dibujo(j) * Vector3(0, 1.7, 0))
		var saltos := []
		var mundial := []
		var camx := []
		var x_antes: float = _dibujo(j).origin.x
		var cx_antes: float = mundo.camara.global_position.x
		for i in 120:
			await process_frame
			var ahora: Vector2 = mundo.camara.unproject_position(_dibujo(j) * Vector3(0, 1.7, 0))
			saltos.append(snappedf((ahora - antes).length(), 0.01))
			mundial.append(snappedf(_dibujo(j).origin.x - x_antes, 0.001))
			camx.append(snappedf(mundo.camara.global_position.x - cx_antes, 0.001))
			x_antes = _dibujo(j).origin.x
			cx_antes = mundo.camara.global_position.x
			antes = ahora
		Input.action_release("mover_derecha")
		Input.action_release("correr")
		var m := 0.0
		for s in saltos: m += s
		m /= saltos.size()
		var desv := 0.0
		for s in saltos: desv += (s - m) * (s - m)
		print(modo, " ", caso[1], "  rot %.3f %.3f" % [j.modelo.rotation.x, j.modelo.rotation.z], "  fps ", Engine.get_frames_per_second(), "  salto medio %.2f px  desviación %.2f px  primeros: %s" % [m, sqrt(desv / saltos.size()), str(saltos.slice(0, 16))])
		print("   jugador x: ", mundial.slice(0, 12), "\n   camara x: ", camx.slice(0, 12))
		for i in 30: await process_frame
	quit()


## Dónde se dibuja el modelo (con el suavizado, si está prendido).
func _dibujo(j) -> Transform3D:
	var s = j.get_node_or_null("SuavizadoVisual")
	return s.a_visual(j.modelo.global_transform) if s else j.modelo.global_transform
