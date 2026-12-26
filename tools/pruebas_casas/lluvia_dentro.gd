extends SceneTree
## LLUVIA Y TECHOS: dentro de las casas no puede llover ni salpicar, fuera sí, y algunas casas gotean.
##   QUIETO_MAX=120 tools/capturas_luz/godot_quieto.sh --path . --fixed-fps 60 --resolution 960x600 \
##       -s res://tools/pruebas_casas/lluvia_dentro.gd -- carpeta
## Comprueba el mapa de techos casilla a casilla y deja fotos de una casa con goteras (dentro_arriba, dentro_ojos).
var a
var m: Node3D
var mal := 0


func _initialize() -> void:
	await process_frame
	a = load("res://tools/pruebas_casas/ayuda.gd").new()
	await a.cargar(self)
	m = a.m
	var carpeta: String = OS.get_cmdline_user_args()[0]
	for e in get_nodes_in_group("enemigos"):
		e.queue_free()
	m.clima.poner("tormenta", 9999.0)
	m.vinetas_vistas.append("fabrica")  # (el cómic de la fábrica pararía el juego)
	var cob: Node = load("res://scripts/3d/cobijos.gd").de(m)
	var goteras: Node3D = m.get_node("Goteras")
	# 1) Cada tipo de sitio con techo: el punto de dentro está tapado y el de 12 m más allá no siempre
	var sitios := []
	for e in a.casas.edificios.slice(0, 6):
		sitios.append(["casa " + e.nombre, e.global_transform * Vector3(e.obra.ancho / 2.0, 0, e.obra.fondo / 2.0)])
	for l in get_nodes_in_group("lugares"):
		if l.has_method("a_cubierto"):
			if not m.vinetas_vistas.has(l.get("tipo")):
				m.vinetas_vistas.append(l.get("tipo"))
			for q in [Vector3(-9, 0, -6), Vector3(10, 0, -4), Vector3.ZERO]:
				var p: Vector3 = l.to_global(q)
				if l.a_cubierto(p):
					sitios.append([str(l.get("tipo")), p])
	if m.fabrica:
		sitios.append(["fabrica", m.fabrica.to_global(Vector3(0, 0, -10))])
	for t in get_nodes_in_group("techos"):
		if not t.casillas.is_empty():
			var c: Vector2i = t.casillas.keys()[t.casillas.size() / 2]
			sitios.append(["techo del barrio", Vector3(c.x + 0.5, 0, c.y + 0.5)])
			break
	var claro: Vector3 = a.claro()
	for s in sitios:
		m.jugador.global_position = s[1]
		cob.revisar()
		await a.cuadros(3)
		if paused:
			print("   (juego en pausa en ", s[0], ")")
			paused = false
			await a.cuadros(3)
		var h: float = cob.alto(s[1])
		var bien: bool = h > s[1].y + 1.8
		mal += 0 if bien else 1
		if not bien:
			print("   jugador %s, punto %s, fuentes %s" % [m.jugador.global_position, s[1], cob._fuentes])
		print("%s  %s: tapado hasta %.1f m" % ["bien" if bien else "MAL ", s[0], h - s[1].y])
	m.jugador.global_position = claro
	cob.revisar()
	await a.cuadros(3)
	var libre: bool = cob.alto(claro) < claro.y
	mal += 0 if libre else 1
	print("%s  campo abierto: %s" % ["bien" if libre else "MAL ", "llueve" if libre else "tapado"])
	# 2) Cuántas casas gotean
	var con := []
	for e in a.casas.edificios:
		if not goteras.goteras_de(e).is_empty():
			con.append(e)
	print("casas con goteras: %d de %d" % [con.size(), a.casas.edificios.size()])
	# 3) Fotos
	con = con.filter(func(e): return goteras.goteras_de(e)[0]["pos"].y - e.global_position.y < 0.5)
	if con.is_empty():
		mal += 1
	else:
		var e: Node3D = con[0]
		a.montar(e)
		var g: Dictionary = goteras.goteras_de(e)[0]
		m.jugador.global_position = g["pos"] + Vector3(0.9, 0, 0.9)
		print("   %s: gotera en %s, cuarto %s" % [e.name, g, e.obra.tipo_de(0, e.obra.letra(0, floori(e.a_local(g["pos"]).x), floori(e.a_local(g["pos"]).z)))])
		await a.cuadros(150)
		for capa in root.find_children("*", "CanvasLayer", true, false):
			capa.visible = false
		await _foto(carpeta + "/dentro_arriba.png")
		var c := Camera3D.new()
		m.add_child(c)
		c.fov = 75
		m.primera_persona = true
		c.global_position = g["pos"] + Vector3(0.9, 1.6, 1.1)
		c.look_at(g["pos"] + Vector3(0, 0.6, 0))
		c.make_current()
		var visto := false
		for i in 200:
			await process_frame
			c.make_current()
			if goteras._puestos[0]["cae"] > 0.45:
				visto = true
				break
		mal += 0 if visto else 1
		print("   lluvia %.2f, casa %s, jugador %s, gotera %s" % [m.clima.valor("lluvia"), goteras._casa, m.jugador.global_position, goteras._puestos[0]["g"]])
		print("%s  cae la gota" % ["bien" if visto else "MAL "])
		await _foto(carpeta + "/dentro_ojos.png")
		c.look_at(g["pos"] + Vector3(0, 2.6, 0))
		await a.cuadros(4)
		await _foto(carpeta + "/dentro_mancha.png")
	print("RESULTADO: ", "bien" if mal == 0 else "%d fallos" % mal)
	quit(mal)


func _foto(archivo: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(archivo)
