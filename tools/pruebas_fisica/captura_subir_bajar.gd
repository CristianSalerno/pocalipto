extends SceneTree
## CAPTURAS de subir y bajar (necesita ventana: usar con godot_quieto.sh).
##   tools/pruebas_fisica/godot_quieto.sh --path . -s res://tools/pruebas_fisica/captura_subir_bajar.gd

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
	await _esperar(2.0)
	mundo = current_scene
	mundo.depuracion.inmortal = true
	mundo.clima.poner("despejado", 600.0)
	mundo.reloj.minutos = 13 * 60.0
	await _esperar(6.0)
	var j = mundo.jugador
	var coche: Node3D = get_nodes_in_group("vehiculos")[0]
	coche.averia = ""
	j.global_position = coche.global_transform * Vector3(-2.2, 0, 0.3)
	await _esperar(0.5)
	mundo.subir_bajar.subir_al_coche(coche)
	await _esperar(0.55)
	await _foto("sb_1_entrando_coche")
	await _esperar(1.5)
	Input.action_press("mover_arriba")
	await _esperar(2.0)
	Input.action_release("mover_arriba")
	mundo.subir_bajar.pedir_bajar(coche)
	await _esperar(0.05)
	mundo.subir_bajar.pedir_bajar(coche)
	await _esperar(0.25)
	await _foto("sb_2_tirarse_coche")
	await _esperar(2.0)
	var bici: Node3D = null
	for b in get_nodes_in_group("bicis"):
		bici = b
	if bici:
		bici.global_position = j.global_position + Vector3(1.5, 0, 0)
		mundo.subir_bajar.subir_a_bici(bici)
		await _esperar(1.3)
		Input.action_press("mover_arriba")
		await _esperar(2.0)
		Input.action_release("mover_arriba")
		mundo.subir_bajar.pedir_bajar(bici)
		await _esperar(0.05)
		mundo.subir_bajar.pedir_bajar(bici)
		await _esperar(1.0)
		await _foto("sb_3_bici_tirada")
	quit()
