extends "res://tools/rendimiento/ordenes.gd"
## CUÁNTO CUESTAN LOS ANIMALES DEL KOLJÓS (MS-16): cronometra el código de cada parte (microsegundos por
## fotograma para todos los que hay cerca) y cuenta las órdenes de dibujo con ellos y sin ellos.
##   tools/capturas_luz/godot_quieto.sh --path . -s res://tools/rendimiento/animales_costo.gd -- noche salida.json

const VUELTAS := 20


func _mediana(a: Array) -> float:
	a.sort()
	return a[a.size() / 2]


func _todo() -> void:
	mundo.reloj.minutos_por_segundo = 0.0
	mundo.reloj.minutos = (23.0 if hora == "noche" else 13.0) * 60.0
	mundo.clima.poner("despejado", 600)
	mundo.depuracion.inmortal = true
	var p := _koljos()
	p.y = root.get_node("MundoVivo").altura(p)
	mundo.jugador.collision_mask = 0
	mundo.jugador.collision_layer = 0
	mundo.jugador.global_position = p
	await create_timer(14.0).timeout
	for e in get_nodes_in_group("enemigos"):
		e.queue_free()
	var an := get_nodes_in_group("animales").filter(func(a): return a.global_position.distance_to(mundo.jugador.global_position) < 90.0 and a.get("modelo") != null)
	var cam := root.get_camera_3d()
	var por := {}
	for a in an:
		por[a.especie] = por.get(a.especie, 0) + 1
	print("ANIMALES ", an.size(), " ", por, " · con animación ", an.filter(func(a): return a.modelo.anim.active).size(), " · con gestos ", an.filter(func(a): return a.modelo.gestos.active).size(), " · en cámara ", an.filter(func(a): return cam.is_position_in_frustum(a.global_position + Vector3.UP * 0.5)).size(), " · niveles de pelo ", an.map(func(a): return a.modelo._nivel))
	# Cronómetro directo a cada parte (el monitor TIME_PROCESS se refresca una vez por segundo y no sirve
	# para esto). El mínimo de muchas vueltas: lo que cuesta sin que la máquina se meta en el medio.
	var partes := {
		"gestos": func(a): if a.modelo.gestos.active: a.modelo.gestos._process_modification_with_delta(0.016),
		"animación": func(a): if a.modelo.anim.active: a.modelo.anim.advance(0.0001),
		"modelo (_process)": func(a): a.modelo._process(0.0001),
		"física sin pensar": func(a): a._t_piensa = 1.0; a._physics_process(0.0167),
		"pensar (4 por segundo)": func(a): a._mirar_coches(); a._pensar(),
	}
	for q in partes:
		var mejor := INF
		var todas := []
		for v in VUELTAS * 10:
			if v % 10 == 0:
				await physics_frame
			var t := Time.get_ticks_usec()
			for a in an:
				partes[q].call(a)
			todas.append(float(Time.get_ticks_usec() - t))
			mejor = minf(mejor, todas.back())
		print("COSTO %s: los %d animales, mínimo %.0f us, mediana %.0f us" % [q, an.size(), mejor, _mediana(todas)])
	paused = true
	var con_ellos := await _contar()
	for a in an:
		a.visible = false
	print("ORDENES con ", con_ellos, " · sin animales ", await _contar())
	quit()
