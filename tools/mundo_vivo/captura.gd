extends SceneTree
## CAPTURAS del mundo (necesita ventana: usar con godot_quieto.sh). Va a varios sitios fijos
## del mismo mapa y saca una foto desde arriba y otra en primera persona en cada uno.
## Sirve para comparar antes y después de cada lote de MUNDO_VIVO.md.
##   tools/mundo_vivo/godot_quieto.sh --path . -s res://tools/mundo_vivo/captura.gd -- NOMBRE [sitios]
##   (con POCALIPTO_MUNDO_VIEJO=1 delante, saca el juego de antes; POCALIPTO_HORA y POCALIPTO_APAGAR, ver abajo)
## Las fotos salen en _capturas_mundo/NOMBRE_<sitio>_<vista>.png
## "sitios" (opcional): lista separada por comas para sacar solo algunos (por ejemplo: pradera,bosque)

var mundo: Node
var carpeta := ""
var nombre := "prueba"
var solo: PackedStringArray = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 1:
		nombre = args[0]
	if args.size() >= 2:
		solo = args[1].split(",", false)
	var ajustes = root.get_node("Ajustes")
	ajustes.hora_inicio = 13
	ajustes.mapa_aleatorio = true
	if OS.get_environment("POCALIPTO_SEMILLA") == "":
		OS.set_environment("POCALIPTO_SEMILLA", "4242")  # siempre el mismo mapa, para poder comparar
	ajustes.intro = false
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	DisplayServer.window_set_size(Vector2i(1600, 900))
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	_grabar.call_deferred()


func _esperar(seg: float) -> void:
	for i in int(seg * 60.0):
		await physics_frame


func _foto(sitio: String) -> void:
	await process_frame
	root.get_texture().get_image().save_png("%s%s_%s.png" % [carpeta, nombre, sitio])
	print("captura: %s_%s.png" % [nombre, sitio])


func _sitio(clave: String, destino: Vector3, mirar := 0.0) -> void:
	if not solo.is_empty() and not clave in solo:
		return
	mundo.depuracion.teletransportar(destino)
	await _esperar(1.2)
	var p: Vector3 = mundo.jugador.global_position
	print("%s: jugador en (%.1f, %.2f, %.1f)" % [clave, p.x, p.y, p.z])
	await _foto(clave + "_arriba")
	mundo.jugador.mirando = mirar
	mundo.jugador.modelo.rotation.y = mirar
	mundo.cambiar_vista()
	await _esperar(1.0)
	mundo.mirada_vertical = -0.12  # el ratón de quien usa la compu mueve la mirada: se fija justo antes de la foto
	mundo.jugador.mirando = mirar
	await _foto(clave + "_ojos")
	mundo.cambiar_vista()
	await _esperar(0.4)


## Busca alrededor del barrio el punto más cercano de un bioma (como hace el menú F2).
func _buscar(bioma: String) -> Vector3:
	var mg: Node = mundo.mundo_grande
	for radio in range(150, 3000, 40):
		for a in 24:
			var p: Vector3 = mg.centro + Vector3(cos(a * TAU / 24.0), 0, sin(a * TAU / 24.0)) * radio
			if mg.bioma(p.x, p.z) == bioma and not mg.en_carretera(p.x, p.z, 12.0) and not mg._reservado(p.x, p.z, 40.0):
				return p
	return mg.centro


func _grabar() -> void:
	carpeta = ProjectSettings.globalize_path("res://_capturas_mundo/")
	DirAccess.make_dir_recursive_absolute(carpeta)
	await _esperar(2.0)
	mundo = current_scene
	mundo.depuracion.inmortal = true
	# NUNCA atrapar el ratón de quien usa la compu: en primera persona el juego lo captura, así que se apaga
	mundo.raton_fp.set_process(false)
	mundo.raton_fp.set_process_input(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for clave in load("res://datos/vinetas.gd").VINETAS:
		mundo.vinetas_vistas.append(clave)  # que no salte ninguna viñeta en medio de las fotos
	mundo.clima.poner("despejado", 900.0)
	# POCALIPTO_HORA=7.5 cambia la hora de las fotos; POCALIPTO_APAGAR=cielo,aire apaga esas mejoras
	var hora := OS.get_environment("POCALIPTO_HORA")
	mundo.reloj.minutos = (float(hora) if hora != "" else 13.0) * 60.0
	for clave in OS.get_environment("POCALIPTO_APAGAR").split(",", false):
		root.get_node("MundoVivo").poner(clave, false)
	for e in get_nodes_in_group("enemigos"):
		e.queue_free()
	await _esperar(6.5)  # que se vaya el texto de inicio
	var mg: Node = mundo.mundo_grande
	await _sitio("barrio", mundo.jugador.global_position)
	var cz: float = mg.carreteras_x[0]
	await _sitio("carretera", Vector3(mg.centro.x + 260.0, 0, cz), -PI / 2.0)
	await _sitio("pradera", _buscar("pradera"))
	await _sitio("bosque", _buscar("bosque"))
	await _sitio("secarral", _buscar("secarral"))
	await _sitio("campo", _buscar("campo"))
	await _sitio("lago", _buscar("lago") + Vector3(14, 0, 0))
	quit()
