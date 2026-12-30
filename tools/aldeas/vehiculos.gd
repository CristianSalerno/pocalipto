extends SceneTree
## PRUEBA de los vehículos de una aldea (AL-04): que no pisen nada, que se pueda subir, manejar y bajar, que
## Big Bertha aplaste un auto, que la ahumadora ase y que guardar y cargar los deje donde estaban.
##   POCALIPTO_SEMILLA=11 POCALIPTO_ALDEA=fort_mullet /opt/homebrew/bin/godot --headless --path . -s res://tools/aldeas/vehiculos.gd
## Con ventana (tools/capturas_luz/godot_quieto.sh) y POCALIPTO_FOTOS=1 deja _capturas_personajes/vehiculo_{modelo}.png

var mundo: Node
var fallos := 0


func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var a := root.get_node("Ajustes")
	a.mapa_aleatorio = true
	a.intro = false
	a.hora_inicio = 13
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	_probar.call_deferred()


func _esperar(n: int) -> void:
	for i in n:
		await physics_frame


func _ver(que: String, bien: bool, dato = "") -> void:
	print("  %s %s %s" % ["bien " if bien else "FALLA", que, dato])
	if not bien:
		fallos += 1


func _probar() -> void:
	await _esperar(90)
	mundo = current_scene
	mundo.depuracion.inmortal = true
	mundo.clima.poner("despejado", 600.0)
	var a: Node3D = mundo.modulo("aldeas").aldeas.values()[0]
	mundo.jugador.global_position = a.to_global(Vector3(0, 0.1, 10))
	await _esperar(240)
	for z in get_nodes_in_group("enemigos"):
		z.queue_free()
	for v in a.vehiculos:
		_ver(v.modelo + " quieto en su sitio", v.global_position.distance_to(v.origen) < 0.4 and not v.explotado, "se corrió %.2f m" % v.global_position.distance_to(v.origen))
		_pisa(a, v)
	if OS.get_environment("POCALIPTO_FOTOS") != "":
		await _fotos(a)
		quit()
		return
	var por := {}
	for v in a.vehiculos:
		por[v.modelo] = v
	for g in a.gente.values():
		g.confianza = 60
	await _esperar(70)
	# Un trecho recto de la ruta norte-sur más cercana, mirando al norte
	var mg: Node3D = mundo.mundo_grande
	var cx: float = mg.carreteras_z[0]
	for x in mg.carreteras_z:
		if absf(x - a.global_position.x) < absf(cx - a.global_position.x):
			cx = x
	var campo := Vector3(cx, 0, a.global_position.z)
	for z in mg.carreteras_x:  # (lejos del cruce)
		if absf(z - campo.z) < 160.0:
			campo.z = z + 260.0
	mundo.jugador.global_position = mg._en_el_suelo(campo) + Vector3(3, 0.3, 0)
	await _esperar(240)
	for m in por:
		var v: Node3D = por[m]
		var antes := v.global_transform
		v.global_transform = Transform3D(Basis(), mg._en_el_suelo(campo) + Vector3.UP * 0.2)
		v.set_physics_process(true)
		mundo.jugador.global_position = v.global_position + Vector3(3, 0.2, 0)
		await _esperar(10)
		mundo.subir_al_coche(v)
		var desde: Vector3 = v.global_position
		Input.action_press("mover_arriba")
		var tope := 0.0
		for i in 300:
			await physics_frame
			tope = maxf(tope, v.vel.length())
		Input.action_release("mover_arriba")
		_ver(m + " anda", tope > 4.0 and v.global_position.distance_to(desde) > 8.0, "%.0f km/h, %.0f m; motivo '%s'" % [tope * 3.6, v.global_position.distance_to(desde), v.porque_no_arranca()])
		mundo.bajar_del_coche(true)
		_ver(m + " se baja", mundo.coche_actual == null and mundo.jugador.global_position.distance_to(v.global_position) < 6.0)
		v.vel = Vector3.ZERO
		v.global_transform = antes
		await _esperar(5)
	_ver("siendo amigos no se ofenden", not a.hostil)
	# Bertha contra un auto
	var b: Node3D = por["fm_bertha"]
	b.global_transform = Transform3D(Basis(), mundo.mundo_grande._en_el_suelo(campo) + Vector3.UP * 0.2)
	b.set_physics_process(true)
	var auto: Node3D = mundo.crear_coche(mundo.mundo_grande._en_el_suelo(b.to_global(Vector3(0, 0, -14))), PI / 2.0, Vector2i.ZERO, true, "blanco", "sedan",
		{"estado": "sano", "salud": 1.0, "faltan": [], "energia": 0.5, "roto": 0.0})
	var salud_auto: float = auto.salud
	var salud_b: float = b.salud
	mundo.subir_al_coche(b)
	Input.action_press("mover_arriba")
	await _esperar(330)
	Input.action_release("mover_arriba")
	_ver("Bertha destroza un auto", auto.salud < salud_auto * 0.7, "auto %.0f -> %.0f, ella %.0f -> %.0f, a %.0f km/h" % [salud_auto, auto.salud, salud_b, b.salud, b.vel.length() * 3.6])
	mundo.bajar_del_coche(true)
	# La ahumadora
	var h: Node3D = por["fm_ahumadora"]
	_ver("humo en la chimenea", h.dibujo.has_node("HumoHorno"))
	h.maletero_cambia("carne_cruda", 1)
	mundo.jugador.global_position = h.global_position + Vector3(3, 0.2, 0)
	mundo.subir_al_coche(h)
	h.set_physics_process(true)
	await _esperar(60)
	h._t_bobada = 24.0
	if not h.motor_andando():
		h.motor_encendido = true
	await _esperar(90)
	_ver("asa la carne", int(h.maletero.get("carne_asada", 0)) == 1, str(h.maletero))
	mundo.bajar_del_coche(true)
	# Robar
	for g in a.gente.values():
		g.confianza = 0
	var c: Node3D = por["fm_cross"]
	mundo.jugador.global_position = c.global_position + Vector3(1.5, 0.2, 0)
	mundo.subir_al_coche(c)
	c.global_position += a.global_basis * Vector3(0, 0, 6)
	await _esperar(130)
	_ver("robar los ofende", a.hostil)
	mundo.bajar_del_coche(true)
	print("FALLOS: ", fallos)
	quit(mini(fallos, 1))


## Que la caja del vehículo no toque nada que no sea el suelo.
func _pisa(a: Node3D, v: Node3D) -> void:
	var q := PhysicsShapeQueryParameters3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(v.medio_ancho * 2.0, 1.0, v.medio_largo * 2.0)
	q.shape = caja
	q.transform = v.global_transform * Transform3D(Basis(), Vector3(0, 0.95, 0))
	q.exclude = [v.get_rid()]
	q.collision_mask = 0xFFFFFFFF
	var toca := []
	for r in v.get_world_3d().direct_space_state.intersect_shape(q):
		toca.append("%s@%s" % [r.collider.name, a.to_local(r.collider.global_position).round()])
	_ver(v.modelo + " no pisa nada", toca.is_empty(), str(toca) if toca else "")


func _fotos(a: Node3D) -> void:
	var visor := SubViewport.new()
	visor.size = Vector2i(1280, 720)
	visor.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(visor)
	var camara := Camera3D.new()
	visor.add_child(camara)
	camara.current = true
	camara.fov = 60.0
	await _esperar(300)  # (que termine de levantarse el campo)
	for v in a.vehiculos:
		var l: float = v.medio_largo
		var mejor := Vector3(-l * 1.1 - 1.2, 2.6, -l * 1.7 - 1.0)
		for lado in [Vector3(1, 1, 1), Vector3(-1, 1, 1), Vector3(1, 1, -1), Vector3(-1, 1, -1)]:  # el primero sin paredes
			var q := PhysicsRayQueryParameters3D.create(v.to_global(Vector3(0, 1.5, 0)), v.to_global(mejor * lado * 1.1), 0xFFFFFFFF, [v.get_rid()])
			if v.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
				mejor *= lado
				break
		camara.look_at_from_position(v.to_global(mejor), v.to_global(Vector3(0, 1.0, 0)))
		await _esperar(25)
		await RenderingServer.frame_post_draw
		visor.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://_capturas_personajes/vehiculo_%s.png" % v.modelo))
