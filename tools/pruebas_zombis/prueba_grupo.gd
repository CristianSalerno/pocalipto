extends SceneTree
## PRUEBA del andar de los infectados: pone 8 detrás del jugador, que se queda quieto,
## y mide cuánto se amontonan (distancia mínima entre dos) y si llegan hasta él.
## Lo hace con las mejoras "zombis_grupo" y "zombis_andar" apagadas y luego encendidas.
##   godot --headless --path . -s res://tools/pruebas_zombis/prueba_grupo.gd
## Con ventana y captura (guarda en _capturas_fisica/):
##   tools/pruebas_fisica/godot_quieto.sh --path . -s res://tools/pruebas_zombis/prueba_grupo.gd -- foto

var mundo: Node
var foto := false


func _initialize() -> void:
	foto = "foto" in OS.get_cmdline_user_args()
	root.get_node("Ajustes").hora_inicio = 13
	root.get_node("Ajustes").intro = false  # sin la llegada en bici
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	_probar.call_deferred()


func _esperar(seg: float) -> void:
	for i in int(seg * 60.0):
		await physics_frame


func _probar() -> void:
	await _esperar(2.0)
	mundo = current_scene
	mundo.depuracion.inmortal = true
	mundo.reloj.minutos = 13 * 60.0
	for e in get_nodes_in_group("enemigos"):
		e.queue_free()
	await _esperar(0.5)
	root.get_node("Fisica").poner("sigilo_sospecha", false)  # aquí solo se mide el andar
	root.get_node("Fisica").poner("sigilo_cadena", false)
	mundo.jugador.global_position += Vector3(0, 0, 9)  # en la calle, sin la casa en medio
	await _esperar(0.5)
	for nuevo in [false, true]:
		root.get_node("Fisica").poner("zombis_grupo", nuevo)
		root.get_node("Fisica").poner("zombis_andar", nuevo)
		await _ronda("NUEVO" if nuevo else "VIEJO")
	quit()


func _ronda(nombre: String) -> void:
	var j: Node3D = mundo.jugador
	var zombis := []
	for i in 8:
		var pos: Vector3 = j.global_position + Vector3(-9.0 + (i % 4) * 0.4, 0, -1.0 + (i / 4) * 0.4)
		var z = mundo.crear_enemigo(pos)
		z.estado = "perseguir"
		z._ir_a(j.global_position, true)
		zombis.append(z)
	var vecino := 0.0  # distancia media de cada uno a su vecino más cercano
	var lados := 0.0  # de 8 "porciones de tarta" alrededor del jugador, cuántas tienen alguno
	var muestras := 0
	for t in 9:
		await _esperar(1.0)
		if t < 5:
			continue  # todavía están llegando
		var suma := 0.0
		var porciones := {}
		for a in zombis:
			var m := 99.0
			for b in zombis:
				if a != b:
					m = minf(m, Vector2(a.global_position.x, a.global_position.z).distance_to(Vector2(b.global_position.x, b.global_position.z)))
			suma += m
			var d: Vector3 = a.global_position - j.global_position
			porciones[int(floor((atan2(d.z, d.x) + PI) / TAU * 8.0)) % 8] = true
		vecino += suma / zombis.size()
		lados += porciones.size()
		muestras += 1
	var cerca := 0
	for z in zombis:
		if z.global_position.distance_to(j.global_position) < 2.2:
			cerca += 1
	print("%s: vecino mas cercano (media) = %.2f m, lados ocupados alrededor = %.1f de 8, junto al jugador = %d de 8" % [nombre, vecino / muestras, lados / muestras, cerca])
	if foto:
		var carpeta := ProjectSettings.globalize_path("res://_capturas_fisica/")
		DirAccess.make_dir_recursive_absolute(carpeta)
		if mundo.ventana_inventario.visible:
			mundo.ventana_inventario.alternar()  # a veces se abre sola al arrancar con ventana
		await _esperar(0.3)
		root.get_texture().get_image().save_png(carpeta + "zombis_" + nombre + ".png")
	for z in zombis:
		z.queue_free()
	await _esperar(0.5)
