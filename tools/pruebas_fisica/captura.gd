extends SceneTree
## CAPTURAS de la física nueva (necesita ventana: usar con godot_quieto.sh).
## Conduce un coche: acelera, derrapa con freno de mano (marcas en el suelo, carrocería
## inclinada) y se lleva por delante unos barriles. Guarda imágenes en _capturas_fisica/.
##   tools/pruebas_fisica/godot_quieto.sh --path . -s res://tools/pruebas_fisica/captura.gd

const CAPA_PRUEBA := 1 << 9
var Atrezo = null  # se carga al empezar (atrezo.gd usa el autoload Ajustes, que aún no existe al compilar esto)

var mundo: Node
var coche: Node3D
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
	var img := root.get_texture().get_image()
	img.save_png(carpeta + nombre + ".png")
	print("captura: ", carpeta + nombre + ".png")


func _grabar() -> void:
	Atrezo = load("res://scripts/3d/atrezo.gd")
	carpeta = ProjectSettings.globalize_path("res://_capturas_fisica/")
	DirAccess.make_dir_recursive_absolute(carpeta)
	await _esperar(2.0)
	mundo = current_scene
	mundo.depuracion.inmortal = true
	mundo.clima.poner("despejado", 600.0)
	mundo.reloj.minutos = 13 * 60.0
	await _esperar(7.0)  # que se vaya el texto de inicio
	for c in get_nodes_in_group("vehiculos"):
		if coche == null:
			coche = c
	coche.averia = ""
	coche.salud = coche.vida_max
	mundo.subir_al_coche(coche)
	coche.collision_mask = CAPA_PRUEBA
	var inicio: Vector3 = coche.global_position
	var adelante: Vector3 = -coche.global_transform.basis.z
	# Barriles en el camino (también en la capa de prueba)
	for i in 3:
		var p: Vector3 = inicio + adelante * (22.0 + i * 1.0) + coche.global_transform.basis.x * (i - 1) * 0.7
		Atrezo.barril(mundo, p, 40 + i)
	await process_frame
	for b in get_nodes_in_group("empujables"):
		b.collision_layer |= CAPA_PRUEBA
	mundo.zoom = 1.1
	Input.action_press("mover_arriba")
	await _esperar(2.4)
	await _foto("1_acelerando")
	await _esperar(0.35)
	await _foto("2_barriles")
	await _esperar(0.5)
	await _foto("3_barriles_despues")
	Input.action_press("mover_izquierda")
	Input.action_press("rodar")
	await _esperar(0.6)
	await _foto("4_derrape")
	await _esperar(0.6)
	Input.action_release("rodar")
	await _esperar(0.5)
	await _foto("5_marcas")
	print("trozos de marca: ", mundo.efectos._marcas.size())
	var z: float = mundo.zoom
	mundo.zoom = 0.55
	await _esperar(0.6)
	await _foto("5b_marcas_cerca")
	mundo.zoom = z
	Input.action_release("mover_izquierda")
	# Primera persona SIN atrapar el ratón (Pablo usa la compu mientras corre la prueba)
	if mundo.raton_fp:
		mundo.raton_fp.set_process(false)
		mundo.raton_fp.set_process_input(false)
	mundo.cambiar_vista()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Input.action_press("mover_derecha")
	await _esperar(0.8)
	await _foto("6_primera_persona_curva")
	Input.action_press("rodar")
	await _esperar(0.5)
	await _foto("7_primera_persona_derrape")
	quit()
