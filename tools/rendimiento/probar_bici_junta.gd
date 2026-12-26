extends "res://tools/rendimiento/ordenes.gd"
## PRUEBA de las bicis aparcadas de una pieza (MS-25): se duermen y se juntan; al montarlas, empujarlas,
## tumbarlas, moverlas, cargarlas, cambiarles el dibujo o apagar el interruptor vuelven las piezas sueltas.
## Compara vértice a vértice la copia unida con las piezas de verdad y, con FOTOS, saca pares de cerca
## (de pie, tirada, mojada y nevada).
##   tools/capturas_luz/godot_quieto.sh --path . -s res://tools/rendimiento/probar_bici_junta.gd -- dia

var fallos := 0
var cam: Camera3D


func _ok(si: bool, que: String) -> void:
	print("PRUEBA ", "bien" if si else "MAL ", " · ", que)
	if not si:
		fallos += 1


func _esperar(s: float) -> void:
	await create_timer(s).timeout


func _junta(b: Node3D) -> bool:
	var j := b.get_node_or_null("BiciJunta")
	return j != null and not j._dibujos.is_empty() and not b._cuerpo.visible


func _suelta(b: Node3D) -> bool:
	var j := b.get_node_or_null("BiciJunta")
	return (j == null or j._dibujos.is_empty()) and b._cuerpo.visible


## Lo más lejos que queda un vértice de la copia de la pieza de la que salió (m), y cuántos se miraron.
func _error(b: Node3D) -> Array:
	var suyos := {}   # malla unida: posiciones por rejilla de 1 mm
	var cuantos := 0
	var j := b.get_node("BiciJunta")
	for d: MeshInstance3D in j._dibujos:
		for s in d.mesh.get_surface_count():
			var a := d.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var uv = a[Mesh.ARRAY_TEX_UV]
			for i in v.size():
				var p := v[i]
				if uv is PackedVector2Array and uv.size() > 0 and uv[i].y > 0.5:  # lo que hace el sombreador
					var giro := Basis(Vector3.RIGHT, -b.fase_pedal)
					if uv[i].y < 1.5:
						p = j.D.PEDALIER + giro * (p - j.D.PEDALIER)
					else:
						var c: Vector3 = j.D.PEDAL * (1.0 if uv[i].y < 2.5 else -1.0)
						p += giro * c - c
				var mundo_p: Vector3 = d.global_transform * p
				suyos[Vector3i((mundo_p * 500.0).round())] = true
				cuantos += 1
	var perdidos := 0
	var mirados := 0
	for mi: MeshInstance3D in b._cuerpo.find_children("*", "MeshInstance3D", true, false):
		if not mi.visible or mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			for p in mi.global_transform * (mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				mirados += 1
				var c := Vector3i((p * 500.0).round())
				var esta := false
				for x in [0, -1, 1]:
					for y in [0, -1, 1]:
						for z in [0, -1, 1]:
							if not esta and suyos.has(c + Vector3i(x, y, z)):
								esta = true
				if not esta:
					perdidos += 1
	return [perdidos, mirados, cuantos]


func _bien_puesta(b: Node3D, que: String) -> void:
	_ok(_junta(b), que + ": junta")
	if _junta(b):
		var e := _error(b)
		_ok(e[0] == 0 and e[1] == e[2], "%s: vértices sin pareja a 4 mm: %d de %d (en la copia, %d)" % [que, e[0], e[1], e[2]])


func _fotos_de(b: Node3D, nombre: String) -> void:
	var fotos := OS.get_environment("FOTOS")
	if fotos == "":
		return
	DirAccess.make_dir_recursive_absolute(fotos)
	var ajustes = root.get_node("Ajustes")
	cam.current = true
	cam.look_at_from_position(b.global_position + Vector3(1.0, 1.0, 1.7), b.global_position + Vector3(0, 0.5, 0))
	paused = true
	var j := b.get_node("BiciJunta")
	j.process_mode = Node.PROCESS_MODE_ALWAYS
	root.get_node("Reparto").process_mode = Node.PROCESS_MODE_ALWAYS
	for paso in [["no", false], ["si", true], ["ctrl", true]]:
		ajustes.ahorro["bicis_juntas"] = paso[1]
		await _esperar(1.5)
		if paso[1] != _junta(b):
			_ok(false, "foto %s %s: el interruptor no hizo efecto" % [nombre, paso[0]])
		root.get_texture().get_image().save_png("%s/cerca_%s_%s_%s.png" % [fotos, nombre, hora, paso[0]])
	j.process_mode = Node.PROCESS_MODE_INHERIT
	paused = false


func _todo() -> void:
	var m = mundo
	var ajustes = root.get_node("Ajustes")
	m.depuracion.inmortal = true
	m.reloj.minutos_por_segundo = 0.0
	m.reloj.minutos = (23.0 if hora == "noche" else 13.0) * 60.0
	m.clima.poner("despejado", 600)
	for e in get_nodes_in_group("enemigos"):
		e.queue_free()
	cam = Camera3D.new()
	cam.fov = 45
	m.add_child(cam)
	for c in root.find_children("*", "CanvasLayer", true, false):
		if c != m.get("depuracion"):
			c.visible = false
	var sitio: Vector3 = m.jugador.global_position
	var bs := []
	for i in 2:
		var b: Node3D = m.crear_bici(sitio + Vector3(1.6 + i * 2.2, 0, 0), 0.4, "prueba_%d" % i)
		b.tipo = ["ebike", "clasica"][i]
		b.rehacer_modelo()
		b.bateria = [60.0, 0.0][i]
		bs.append(b)
	await _esperar(6.0)
	for b in bs:
		_bien_puesta(b, "aparcada " + b.tipo)
		await _fotos_de(b, "aparcada_" + b.tipo)
	var e: Node3D = bs[0]
	var c: Node3D = bs[1]
	# Montarse, pedalear girando y bajarse
	for b in [e, c]:
		var antes: Vector3 = b.global_position
		m.subir_a_bici(b)
		await _esperar(0.3)
		_ok(_suelta(b) and m.bici_actual == b, "montado en " + b.tipo + ": piezas sueltas")
		Input.action_press("mover_arriba")
		Input.action_press("mover_izquierda")
		await _esperar(1.5)
		Input.action_release("mover_arriba")
		_ok(b.global_position.distance_to(antes) > 0.5 and b.bielas.is_visible_in_tree(), "%s anda (%.1f m) y se ve pedalear" % [b.tipo, b.global_position.distance_to(antes)])
		m.bajar_de_bici()
		Input.action_release("mover_izquierda")
		await _esperar(9.0)
		_bien_puesta(b, "después de usarla " + b.tipo)
		print("   manillar %.2f, pedales %.2f, %s" % [b.giro_manillar, b.fase_pedal, b.tipo])
	# Empujada, tirada, movida, cargada
	e.vel = Vector3(2.5, 0, 0)
	await _esperar(0.15)
	_ok(_suelta(e), "empujada: suelta")
	await _esperar(9.0)
	_bien_puesta(e, "después del empujón")
	e.tirar_quieta(1.0)
	await _esperar(0.1)
	_ok(_suelta(e), "tirada: suelta al momento")
	await _esperar(6.0)
	_bien_puesta(e, "tirada en el suelo")
	await _fotos_de(e, "tirada")
	c.global_position += Vector3(0, 0, 0.7)
	await _esperar(0.1)
	_ok(_suelta(c), "movida: suelta")
	e.cargar_energia(10.0)
	await _esperar(0.1)
	_ok(_suelta(e), "cargada: suelta")
	await _esperar(6.0)
	_bien_puesta(c, "movida y otra vez aparcada")
	# Interruptor y cambio de dibujo con la bici dormida
	ajustes.ahorro["bicis_juntas"] = false
	await _esperar(0.3)
	_ok(_suelta(c) and _suelta(e), "interruptor apagado: sueltas")
	ajustes.ahorro["bicis_juntas"] = true
	await _esperar(1.5)
	_ok(_junta(c) and _junta(e), "interruptor prendido: juntas")
	c.color_cuadro = Color(0.7, 0.2, 0.1)
	c.rehacer_modelo()
	await _esperar(1.0)
	_bien_puesta(c, "repintada y rehecha")
	ajustes.bici_hd = false
	c.rehacer_modelo()
	await _esperar(5.0)
	_ok(_suelta(c), "la bici de antes se queda suelta")
	ajustes.bici_hd = true
	c.rehacer_modelo()
	await _esperar(5.0)
	_ok(_junta(c), "de vuelta a la nueva: junta")
	# La cadena se sale y se vuelve a poner (VH-08) con la bici aparcada
	c.sacar_cadena(true)
	await _esperar(0.1)
	_ok(_suelta(c), "sin cadena: suelta al momento")
	await _esperar(5.0)
	_ok(_suelta(c), "sin cadena: sigue suelta aunque duerma")
	c.poner_cadena()
	await _esperar(5.0)
	_bien_puesta(c, "cadena puesta otra vez")
	# Mojada y nevada
	m.clima.poner("tormenta", 600)
	await _esperar(14.0)
	var j := e.get_node("BiciJunta")
	_ok(is_equal_approx(j._material.get_shader_parameter("mojado"), m.find_children("*", "", true, false).filter(func(n): return n.get_script() and n.get_script().resource_path.ends_with("mojado_3d.gd"))[0]._aplicado), "se moja igual que las sueltas (%.2f)" % j._material.get_shader_parameter("mojado"))
	m.clima.poner("despejado", 600)
	await _fotos_de(c, "mojada")
	RenderingServer.global_shader_parameter_set("nieve", 0.8)
	await _fotos_de(c, "nevada")
	var bicis := get_nodes_in_group("bicis")
	var juntas := bicis.filter(func(b): return _junta(b)).size()
	var distintas := {}
	for b in bicis:
		if _junta(b):
			distintas[b.get_node("BiciJunta")._dibujos[0].mesh] = true
	_ok(juntas > bicis.size() * 0.8, "en el mundo: %d bicis, %d juntas, con %d mallas distintas" % [bicis.size(), juntas, distintas.size()])
	m.remove_child(c)
	c.free()
	print("PRUEBA FIN: %d fallos" % fallos)
	quit(1 if fallos else 0)
