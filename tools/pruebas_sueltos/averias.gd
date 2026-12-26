extends SceneTree
## Averías de los vehículos (VH-08): frenos, fuga y charcos que arden, cadena de la bici, empujar entre dos.
## godot --headless --fixed-fps 60 --path . -s res://tools/pruebas_sueltos/averias.gd -- [partes] [carpeta_fotos]
## partes: letras de "fncepg" (frenos, nafta, cadena, empujar, guardar). Vacío = todas.
var m; var aj; var fis; var j; var fotos := ""; var partes := "fnceg"
var sitio := Vector3.ZERO
var Averias
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size(): partes = a[0]
	if a.size() > 1: fotos = a[1]
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	aj = root.get_node("Ajustes"); fis = root.get_node("Fisica")
	aj.mapa_aleatorio = true; aj.intro = false; aj.patio_vehiculos = false; aj.hora_inicio = 12
	_correr()
func _abrir(cargar: bool) -> void:
	aj.cargar_partida = cargar
	if cargar: reload_current_scene()
	else: change_scene_to_file("res://escenas/mundo_3d.tscn")
	for i in 5: await process_frame
	m = current_scene
	while m == null or not m.is_node_ready():
		await process_frame
		m = current_scene
	for i in 60: await process_frame
	while m.precalentando(): await process_frame
	m.reloj.minutos_por_segundo = 0.0
	j = m.jugador
	_sin_malos()
func _sin_malos() -> void:
	for e in get_nodes_in_group("enemigos") + get_nodes_in_group("rivales"): e.queue_free()
	m.supervivencia.salud = 100.0
func _fisicos(n: int) -> void:
	for i in n: await physics_frame
func _hasta(cond: Callable, seg: float) -> float:
	var t := 0.0
	while t < seg and not cond.call():
		await physics_frame
		t += 1.0 / 60.0
	return t
## Una franja llana y vacía (hacia -Z) para probar.
func _llano() -> void:
	var viv = root.get_node("MundoVivo")
	var azar := RandomNumberGenerator.new(); azar.seed = 5
	var caja := BoxShape3D.new(); caja.size = Vector3(7, 2, 50)
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = caja
	for i in 6000:
		var p: Vector3 = j.global_position + Vector3(azar.randf_range(-45, 45), 0, azar.randf_range(-45, 45))
		p.y = viv.altura(p)
		var ok := true
		for k in range(-24, 25, 3):
			for x in [-2.0, 2.0]:
				ok = ok and absf(viv.altura(p + Vector3(x, 0, k)) - p.y) < 0.15
		if not ok: continue
		q.transform = Transform3D(Basis(), p + Vector3(0, 1.4, 0))
		if m.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			sitio = p; print("sitio llano ", p); return
	print("SIN SITIO")
## Un tramo recto de carretera (norte-sur), para ver bien las cosas en las fotos.
func _asfalto() -> void:
	var viv = root.get_node("MundoVivo")
	var x: float = m.mundo_grande.carreteras_z[0]
	for i in range(0, 600, 5):
		for lado in [1.0, -1.0]:
			var p := Vector3(x, 0, j.global_position.z + lado * i)
			p.y = viv.altura(p)
			var ok := true
			for k in range(-24, 25, 3):
				ok = ok and absf(viv.altura(p + Vector3(0, 0, k)) - p.y) < 0.25 and m.mundo_grande.en_carretera(x, p.z + k, -1.0)
			if not ok: continue
			j.global_position = p
			for q in 240: await process_frame
			_sin_malos()
			var caja := BoxShape3D.new(); caja.size = Vector3(5, 2, 50)
			var q := PhysicsShapeQueryParameters3D.new(); q.shape = caja; q.exclude = [j.get_rid()]
			q.transform = Transform3D(Basis(), p + Vector3(0, 1.4, 0))
			if m.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
				sitio = p; print("asfalto ", p); return
	print("SIN ASFALTO")
func _auto(modelo: String, z := 0.0, x := 0.0) -> Node3D:
	var v = m.crear_coche(sitio + Vector3(x, 0.05, z), 0.0, Vector2i(900 + randi() % 90, 900), true, "prueba_%d" % (randi() % 99999), modelo, {"estado": "abandonado", "salud": 1.0, "energia": 1.0, "faltan": [], "roto": 0.0})
	for p in v.partes: v.partes[p] = true
	v.extra.clear(); v.salud = v.vida_max; v.energia = v.energia_max
	v._repasar_averia(); v._actualizar_estado(); v.despertar()
	await _fisicos(20)
	return v
func _foto(nombre: String, desde: Vector3, a: Vector3) -> void:
	if fotos == "": return
	var c := Camera3D.new(); m.add_child(c); c.fov = 50
	c.look_at_from_position(desde, a); c.make_current()
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [fotos, nombre])
	c.queue_free()
	if j.has_node("Camara"): j.get_node("Camara").make_current()
func _correr() -> void:
	await process_frame
	Averias = load("res://scripts/3d/vehiculos/averias_vehiculo.gd")
	await process_frame
	await _abrir(false)
	if fotos != "":
		m.hud.visible = false
		m.clima.poner("despejado", 300); m.clima.fijo = true
		m.reloj.minutos = 11 * 60.0
	if "r" in partes: await _asfalto()
	else: await _llano()
	if "f" in partes: await _frenos()
	if "n" in partes: await _nafta()
	if "c" in partes: await _cadena()
	if "e" in partes: await _empujar()
	if "h" in partes: await _alturas()
	if "a" in partes: await _arreglar()
	if "g" in partes: await _guardar()
	print("FIN")
	quit()
func _frenos() -> void:
	for caso in ["sanos", "gastados", "gastados, interruptor apagado", "reparados"]:
		var v = await _auto("sedan", 20.0)
		if caso != "sanos": v.extra["frenos"] = true
		fis.activas["frenos"] = not "apagado" in caso
		if caso == "reparados": v.arreglar_chapa()
		j.global_position = v.lado_de(1)
		m.subir_al_coche(v)
		await _fisicos(30)
		v.vel = Vector3(0, 0, -12); v.velocidad = 12.0
		await _fisicos(2)
		var p0: Vector3 = v.global_position
		Input.action_press("mover_abajo")
		var t: float = await _hasta(func(): return v.vel.length() < 0.4 or v.vel.z > 0.0, 12.0)
		Input.action_release("mover_abajo")
		print("frenos %-30s 12 m/s → 0 en %.1f m, %.1f s | resumen '%s' necesita arreglo %s '%s'" % [caso, p0.distance_to(v.global_position), t, v.resumen(), v.necesita_chapa(), Averias.que_arreglar(v)])
		m.bajar_del_coche(true)
		v.queue_free(); await _fisicos(3)
	fis.activas["frenos"] = true
func _nafta() -> void:
	var n = m.modulo("nafta")
	var v = await _auto("sedan", 12.0)
	v.extra["fuga"] = true
	j.global_position = sitio + Vector3(3.2, 0.1, 14)
	await _fisicos(40)
	print("fuga parada: charcos ", n.hay(), " (el de debajo)")
	await _foto("nafta_charco", v.global_position + Vector3(2.8, 1.5, 4.6), v.global_position + Vector3(0, 0.0, 1.2))
	m.subir_al_coche(v); await _fisicos(20)
	var e0: float = v.energia
	v.vel = Vector3(0, 0, -5)
	Input.action_press("mover_arriba"); await _fisicos(110); Input.action_release("mover_arriba")
	Input.action_press("freno_mano") if InputMap.has_action("freno_mano") else null
	await _fisicos(60)
	Input.action_release("freno_mano") if InputMap.has_action("freno_mano") else null
	print("fuga andando: charcos ", n.hay(), " energia ", e0, " → ", v.energia)
	m.bajar_del_coche(true)
	var lejos: Vector3 = Vector3.ZERO
	for c in n.charcos:
		if c["queda"] > 0 and (lejos == Vector3.ZERO or c["nodo"].position.z > lejos.z): lejos = c["nodo"].position
	j.global_position = sitio + Vector3(3.2, 0.1, 10)
	await _fisicos(10)
	await _foto("nafta_rastro", lejos + Vector3(2.6, 2.6, 3.2), lejos + Vector3(0, 0, -3))
	# un tiro lejos del charco no prende; uno al lado sí
	print("tiro a 3 m: ", n.prender_cerca(lejos + Vector3(3, 0, 0), 0.25))
	m.energia_mundo.disparo(lejos + Vector3(0, 1.4, 6), Vector3(0, -0.2, -1).normalized(), lejos, 7.0)
	var antes: int = n.hay()
	await _fisicos(95)
	await _foto("nafta_arde_cerca", lejos + Vector3(2.2, 1.6, 1.0), lejos + Vector3(0, 0.2, -3))
	await _foto("nafta_arde", lejos + Vector3(3.4, 2.6, 4.5), lejos + Vector3(0, 0, -3))
	var t: float = await _hasta(func(): return v.ardiendo, 8.0)
	print("tiro al charco: quedaban %d; el auto a %.1f m arde %s tras %.1f s; quedan %d" % [antes, lejos.distance_to(v.global_position), v.ardiendo, t + 1.58, n.hay()])
	v.queue_free(); await _fisicos(400)
	for c in n.charcos: c["queda"] = 0.0
	# fogata, botella
	n.poner(sitio, 0.5); await _fisicos(40)
	print("sin fuego cerca sigue: ", n.hay() == 1)
	m.arsenal.botellas.romper(sitio + Vector3(1.6, 0, 0)); await _fisicos(90)
	print("botella a 1,6 m: prendió ", n.hay() == 0)
	await _fisicos(500)
	fis.activas["fuga"] = false
	var w = await _auto("sedan", 12.0); w.extra["fuga"] = true
	await _fisicos(60); print("interruptor apagado: charcos ", n.hay()); fis.activas["fuga"] = true
	w.queue_free()
	var el = await _auto("golf", 12.0)
	for i in 30: Averias.por_golpe(el, 18.0)
	print("fuga en eléctrico tras 30 golpes (debe ser false): ", el.extra.get("fuga", false)); el.queue_free()
	var cuenta := {"frenos": 0, "fuga": 0}
	var g = await _auto("sedan", 12.0)
	for i in 400:
		g.semilla = i * 37 + 5; g.extra.clear(); Averias.sortear(g, "golpeado")
		for k in cuenta: cuenta[k] += int(g.extra.has(k))
	print("de 400 golpeados: ", cuenta); g.queue_free()
	await _fisicos(5)
	for c in n.charcos: c["queda"] = 0.0
func _cadena() -> void:
	for tipo in ["clasica", "ebike"]:
		var b = m.crear_bici(sitio + Vector3(0, 0.02, 15), 0.0, "bici_prueba_" + tipo)
		b.tipo = tipo; b.bateria = 80.0; b.poner_cadena(); b.rehacer_modelo()
		j.global_position = b.global_position + Vector3(1, 0, 0)
		await _fisicos(20)
		for mal in [false, true]:
			if mal: b.sacar_cadena()
			m.subir_a_bici(b); await _fisicos(20)
			var p: Vector3 = b.global_position
			Input.action_press("mover_arriba"); await _fisicos(180); Input.action_release("mover_arriba")
			print("bici %s cadena salida %s: 3 s pedaleando = %.1f m" % [tipo, mal, p.distance_to(b.global_position)])
			b.velocidad = 0.0; b.vel = Vector3.ZERO
			m.bajar_de_bici() if m.has_method("bajar_de_bici") else m.subir_bajar.bajar_de_bici()
			await _fisicos(20)
			b.global_position = sitio + Vector3(0, 0.02, 15); b.rotation = Vector3.ZERO
		j.global_position = b.global_position + Vector3(0.9, 0, 0)
		j.velocity = Vector3.ZERO
		await _fisicos(60)
		var bp: Vector3 = b.global_position
		await _foto("cadena_" + tipo, bp + b.global_basis * Vector3(1.0, 0.55, 0.35), bp + Vector3(0, 0.3, 0.1))
		print("pistas ", b.pistas_accion(), " montado ", b.conducido)
		print("R: ", b.usar_segundo(m))
		await _hasta(func(): return not b.cadena_salida, 6.0)
		print("puesta: ", not b.cadena_salida)
		b.queue_free(); await _fisicos(3)
func _aliado(pos: Vector3) -> Node3D:
	var s = m.crear_superviviente_campo(pos, RandomNumberGenerator.new())
	if s == null:  # ya están todos en el mundo: se trae uno
		for q in get_nodes_in_group("supervivientes"):
			if not q.muerto if "muerto" in q else true:
				s = q
				break
	s.global_position = pos
	await _fisicos(5)
	s.hacerse_aliado()
	return s
func _empujar() -> void:
	var s = null
	for caso in [["sedan", false], ["hatch", false], ["sedan", true], ["camioneta", true], ["bus", true], ["golf", true]]:
		var v = await _auto(caso[0], 18.0)
		for p in v.partes:
			if p == "bateria": v.partes[p] = false
		v._repasar_averia()
		if v.datos.energia == "electrica": v.energia = 0.0
		var atras: Vector3 = v.to_global(Vector3(0.35, 0, v.medio_largo + 0.45))
		j.global_position = atras; j.velocity = Vector3.ZERO
		if caso[1]:
			if s == null: s = await _aliado(atras + Vector3(-3, 0, 3))
			else: s.global_position = atras + Vector3(-2, 0, 2)
		await _fisicos(30)
		var texto: String = Averias.texto_empujar(v, false)
		if texto == "": print("   sin texto: se_empuja %s, arranca %s, lado %s, local %s, medio_largo %.2f, masa %.0f" % [Averias.se_empuja(v), v.puede_arrancar(), Averias.lado(v, j.global_position), v.to_local(j.global_position), v.medio_largo, v.masa])
		Averias.alternar_empuje(v)
		var p0: Vector3 = v.global_position
		Input.action_press("mover_arriba")
		var maxv := 0.0; var dos := 0; var t := 0.0
		while t < 9.0 and not v.motor_encendido:
			await physics_frame; t += 1.0 / 60.0
			maxv = maxf(maxv, v.vel.length()); dos = maxi(dos, v.empujan.size())
			if caso[0] == "sedan" and absf(t - 1.4) < 0.009: 
				await _foto("empujar_%d" % (2 if caso[1] else 1), v.global_position + Vector3(4.2, 1.7, 5.2), v.global_position + Vector3(0, 0.7, 1.6))
		Input.action_release("mover_arriba")
		print("empujar %-10s con ayuda %-5s '%s': %d personas, %.1f m en %.1f s, máx %.2f m/s, arrancó %s, soltado %s" % [caso[0], caso[1], texto, dos, p0.distance_to(v.global_position), t, maxv, v.motor_encendido, j.empuja_a == null])
		if v.motor_encendido:
			m.subir_al_coche(v); await _fisicos(20)
			var p1: Vector3 = v.global_position
			Input.action_press("mover_arriba"); await _fisicos(120); Input.action_release("mover_arriba")
			print("   al volante avanza %.1f m sin batería" % p1.distance_to(v.global_position))
			m.bajar_del_coche(true); await _fisicos(5)
			print("   al bajar: motor %s, '%s'" % [v.motor_encendido, v.porque_no_arranca()])
		j.empuja_a = null
		v.queue_free(); await _fisicos(5)
	if s: s.queue_free()


## Doce charcos en tres filas sobre el asfalto: se tienen que ver todos.
func _alturas() -> void:
	var n = m.modulo("nafta")
	for i in 12:
		n.poner(sitio + Vector3(-1.4 + 0.9 * (i % 4), 0, 6.0 - 1.5 * (i / 4)), 0.4)
	j.global_position = sitio + Vector3(3.2, 0.1, 6)
	await _foto("charcos_fila", sitio + Vector3(0, 3.2, 10), sitio + Vector3(0, 0, 5))
	for i in 60: await process_frame
	for c in n.charcos:
		if c["queda"] > 0.0: print("charco ", c["nodo"].name, " ", c["nodo"].global_position, " ", c["nodo"].scale, " ve ", c["nodo"].is_visible_in_tree(), " ", c["nodo"].transparency, " ", c["nodo"].layers)
	await _foto("charcos_fila2", sitio + Vector3(0, 3.2, 10), sitio + Vector3(0, 0, 5))


## Con la tecla R: gasta un repuesto y pasa por la barra de tarea.
func _arreglar() -> void:
	var v = await _auto("sedan", 12.0)
	v.extra["frenos"] = true; v.extra["fuga"] = true
	j.global_position = v.to_global(v.lado_de(1)) + Vector3.UP * 0.1; j.velocity = Vector3.ZERO
	await _fisicos(20)
	var tipo: String = load("res://datos/vehiculos.gd").chapa_de("sedan").pide
	var kit: String = m.mochila.datos_de_tipo(tipo)["nombre"]
	m.arreglar_coche(v)
	print("arreglar sin repuesto: averías ", v.extra, " tarea ", m.talando != null)
	for h in m.get_children():
		if h.get_script() and h.get_script().resource_path.ends_with("ventana_capo.gd"): h.cerrar()  # sin repuesto abre el capó
	await _fisicos(5)
	m.mochila.anadir(tipo, 1)
	m.arreglar_coche(v)
	var titulo: String = m.tarea.get("titulo", "SIN TAREA")
	Input.action_press("reparar")
	var t: float = await _hasta(func(): return not v.extra.has("fuga"), 20.0)
	Input.action_release("reparar")
	print("arreglar '%s' en %.1f s: averías %s, quedan %d de %s" % [titulo, t, v.extra, m.mochila.cantidad(kit), kit])
	v.queue_free(); await _fisicos(5)


func _guardar() -> void:
	var v = await _auto("sedan", 12.0)
	v.extra["frenos"] = true; v.extra["fuga"] = true; v.tomado = true
	var nom := String(v.name)
	var b = m.crear_bici(sitio + Vector3(2, 0.02, -8), 0.0, "bici_prueba_g"); b.poner_cadena(); b.sacar_cadena(true)
	m.modulo("nafta").poner(sitio + Vector3(0, 0, -3), 0.8); await _fisicos(40)
	var n0: int = m.modulo("nafta").hay()
	print("guardar '", m.guardar_partida(), "' charcos ", n0)
	await _abrir(true)
	var w = m.get_node_or_null(nom); var b2 = m.get_node_or_null("bici_prueba_g")
	print("cargada: auto ", w.extra if w else "NO ESTÁ", " charcos ", m.modulo("nafta").hay(), " cadena salida ", b2.cadena_salida if b2 else "NO ESTÁ")
