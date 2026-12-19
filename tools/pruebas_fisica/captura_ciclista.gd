extends SceneTree
## CAPTURAS del ciclista: pedaleando, doblando, frenando y parado (necesita ventana).
##   tools/pruebas_fisica/godot_quieto.sh --path . -s res://tools/pruebas_fisica/captura_ciclista.gd

var mundo: Node
var carpeta := ""


func _initialize() -> void:
	root.get_node("Ajustes").hora_inicio = 13
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	_grabar.call_deferred()


func _esperar(seg: float) -> void:
	for i in int(seg * 60.0):
		await physics_frame


func _foto(nombre: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(carpeta + nombre + ".png")
	print("captura: ", nombre)


func _grabar() -> void:
	carpeta = ProjectSettings.globalize_path("res://_capturas_fisica/")
	DirAccess.make_dir_recursive_absolute(carpeta)
	await _esperar(2.0)
	mundo = current_scene
	mundo.depuracion.inmortal = true
	mundo.clima.poner("despejado", 600.0)
	mundo.reloj.minutos = 13 * 60.0
	await _esperar(5.0)
	var j = mundo.jugador
	var bici: Node3D = null
	for b in get_nodes_in_group("bicis"):
		bici = b
	if bici == null:
		bici = CharacterBody3D.new()
		bici.set_script(load("res://scripts/3d/bici_3d.gd"))
		mundo.add_child(bici)
		await _esperar(0.1)
	# En la calle, mirando a lo largo de ella y sin chocar con nada
	j.global_position += Vector3(0, 0, 9)
	bici.global_position = j.global_position + Vector3(1.5, 0, 0)
	bici.rotation = Vector3(0, PI / 2, 0)
	bici.collision_mask = 0
	j.collision_mask = 0
	bici.bateria = 100.0
	await _esperar(0.5)
	mundo.subir_bajar.subir_a_bici(bici)
	await _esperar(1.5)
	await _foto("ciclista_1_parado")
	Input.action_press("mover_arriba")
	await _esperar(1.6)
	await _foto("ciclista_2_pedaleando")
	Input.action_press("mover_izquierda")
	await _esperar(0.6)
	await _foto("ciclista_3_doblando_izq")
	Input.action_release("mover_izquierda")
	Input.action_press("mover_derecha")
	await _esperar(0.9)
	await _foto("ciclista_4_doblando_der")
	Input.action_release("mover_derecha")
	Input.action_release("mover_arriba")
	Input.action_press("mover_abajo")
	await _esperar(0.3)
	await _foto("ciclista_5_frenando")
	await _esperar(1.5)
	Input.action_release("mover_abajo")
	await _esperar(0.6)
	await _foto("ciclista_6_parado_pie")
	quit()
