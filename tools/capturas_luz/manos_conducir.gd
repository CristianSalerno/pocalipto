extends SceneTree
## Fotos en primera persona de las manos en la bici y en el volante (22/12/2026), sin atrapar el ratón.
##   QUIETO_MAX=60 tools/capturas_luz/godot_quieto.sh --path . -s res://tools/capturas_luz/manos_conducir.gd -- CARPETA

var mundo: Node
var carpeta := "/tmp"


func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var a := root.get_node("Ajustes")
	a.mapa_aleatorio = false
	a.intro = false
	a.hora_inicio = 13
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		carpeta = args[0]
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	_fotos.call_deferred()


func _esperar(cuadros: int) -> void:
	for i in cuadros:
		await physics_frame


func _foto(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	var i := root.get_texture().get_image()
	i.resize(1000, int(1000.0 * i.get_height() / i.get_width()))
	i.save_jpg(carpeta + "/" + nombre + ".jpg", 0.85)


func _fotos() -> void:
	await _esperar(90)
	mundo = current_scene
	mundo.depuracion.inmortal = true
	mundo.clima.poner("despejado", 600.0)
	mundo.reloj.minutos = 13 * 60.0
	var raton := mundo.find_children("*", "Node", true, false).filter(func(n): return n.get_script() and n.get_script().resource_path.ends_with("raton_fp.gd"))
	for r in raton:
		r.process_mode = Node.PROCESS_MODE_DISABLED   # que nunca atrape el ratón
	mundo.primera_persona = true
	mundo.jugador.primera_persona = true
	var sitio: Vector3 = mundo.jugador.global_position
	var bici: Node3D = mundo.crear_bici(sitio + Vector3(1, 0, 0), 0.0, "foto_bici")
	await _esperar(10)
	mundo.subir_a_bici(bici)
	await _esperar(70)
	await _foto("bici")
	Input.action_press("mover_izquierda")
	await _esperar(25)
	await _foto("bici_giro")
	Input.action_release("mover_izquierda")
	mundo.bajar_de_bici() if mundo.has_method("bajar_de_bici") else null
	mundo.bici_actual = null
	await _esperar(5)
	var coche: Node3D = get_nodes_in_group("vehiculos")[0]
	mundo.subir_al_coche(coche)
	mundo.coche_actual = coche
	await _esperar(70)
	await _foto("auto_0")
	Input.action_press("mover_izquierda")
	for k in 6:
		await _esperar(7)
		await _foto("auto_izq%d" % k)
	Input.action_release("mover_izquierda")
	Input.action_press("mover_derecha")
	await _esperar(45)
	await _foto("auto_der")
	Input.action_release("mover_derecha")
	await _esperar(80)
	await _foto("auto_vuelta")
	quit()
