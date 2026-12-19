extends SceneTree
## MEDICIÓN: cuánto se mueve el cuerpo de Guido montado en la bici (sin ventana).
##   POCALIPTO_SIN_INTRO=1 godot --headless --path . -s res://tools/pruebas_fisica/medir_cuerpo_bici.gd

func _initialize() -> void:
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	_prueba.call_deferred()


func _esperar(seg: float) -> void:
	for i in int(seg * 60.0):
		await physics_frame


func _prueba() -> void:
	await _esperar(0.5)
	var mundo = current_scene
	var j = mundo.jugador
	var bici: Node3D = null
	for b in get_nodes_in_group("bicis"):
		bici = b
	if bici == null:
		bici = CharacterBody3D.new()
		bici.set_script(load("res://scripts/3d/bici_3d.gd"))
		mundo.add_child(bici)
		await _esperar(0.1)
	bici.collision_mask = 0
	j.collision_mask = 0
	bici.global_position = Vector3(-300, 0, -300)
	bici.bateria = 100.0
	j.global_position = bici.global_position + Vector3(1.2, 0, 0)
	await _esperar(0.2)
	mundo.subir_bajar.subir_a_bici(bici)
	await _esperar(1.5)
	print("montado: ", mundo.bici_actual == bici)
	Input.action_press("mover_arriba")
	for paso in 12:
		if paso == 5:
			Input.action_press("mover_izquierda")
		if paso == 9:
			Input.action_release("mover_izquierda")
		await _esperar(0.25)
		print("t=%.2f vel=%.1f fase=%.2f muslo=%.2f rodilla=%.2f tronco=(%.2f,%.2f,%.2f) cabeza_y=%.2f hombroI=%.2f bici_z=%.2f modelo_z=%.2f manillar=%.2f" % [
			(paso + 1) * 0.25, bici.velocidad, bici.fase_pedal, j.muslo_izq.rotation.x, j.rodilla_izq.rotation.x,
			j.tronco.rotation.x, j.tronco.rotation.y, j.tronco.rotation.z, j.cabeza.rotation.y, j.hombro_izq.rotation.x,
			bici.rotation.z, j.modelo.rotation.z, bici.giro_manillar])
	Input.action_release("mover_arriba")
	quit()
