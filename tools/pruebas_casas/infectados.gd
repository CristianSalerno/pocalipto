extends SceneTree
## Infectados que te buscan en el piso de arriba (MS-26). Con y sin "zombis_rodean".
## Uso: [APAGAR=ahorro,…] [CASA=Casa2_] -s tools/pruebas_casas/infectados.gd -- [plantas,separadas,por,comas]
var a
var m: Node3D


func _initialize() -> void:
	await process_frame
	a = load("res://tools/pruebas_casas/ayuda.gd").new()
	await a.cargar(self)
	m = a.m
	Engine.time_scale = 4.0
	Engine.physics_ticks_per_second = 240
	Engine.max_physics_steps_per_frame = 60
	# APAGAR=guiones_justos,… para comparar con y sin un ahorro
	for clave in OS.get_environment("APAGAR").split(",", false):
		root.get_node("Ajustes").ahorro[clave] = false
	var arg := OS.get_cmdline_user_args()
	var plantas: PackedStringArray = (arg[0] if arg.size() > 0 else "dacha_torre,casa_dos,dacha_altillo,jruschovka").split(",")
	for e in get_nodes_in_group("enemigos"):
		e.queue_free()
	for planta in plantas:
		var van := 0
		for e in a.casas.edificios:
			if e.nombre != planta or van >= 2 or not String(e.name).begins_with(OS.get_environment("CASA")):
				continue
			van += 1
			await a.montar(e)
			for p in e.puertas:
				if not p.abierta and not p.rota:
					p.romper(false)
			for modo in [false, true]:
				root.get_node("Fisica").activas["zombis_rodean"] = modo
				await tanda(e, planta, modo)
	print("FIN")
	quit()


func tanda(e: Node3D, planta: String, modo: bool) -> void:
	# arriba, en el sitio libre más lejos de la entrada
	var arriba := Vector3.INF
	for s in e.obra.superficies:
		if s["rampa"] or s["piso"] == 0:
			continue
		var p: Vector3 = e.global_transform * Vector3(s["c"].x + 0.5, s["h0"], s["c"].y + 0.5)
		if a.choca(p).is_empty():
			arriba = p
	if arriba == Vector3.INF:
		print("SIN SITIO ", planta)
		return
	m.jugador.global_position = arriba
	var ancho: float = e.obra.ancho
	var fondo: float = e.obra.fondo
	var bichos := []
	for l in [Vector3(-4, 0, fondo / 2), Vector3(ancho + 4, 0, fondo / 2), Vector3(ancho / 2, 0, -4), Vector3(ancho / 2, 0, fondo + 4), Vector3(-4, 0, -4), Vector3(ancho + 4, 0, fondo + 4)]:
		var q: Vector3 = e.global_transform * l
		q.y = a.altura(q + Vector3(0, 0.5, 0))
		if not a.choca(q).is_empty() or _en_garaje(q):
			continue
		bichos.append(m.crear_enemigo(q))
	await a.cuadros(3)
	for b in bichos:
		b.salud = 9999.0
		b.ir_al_refugio(arriba)
	var llego := {}
	var t0 := 0.0
	var visto := []  # tramos sin moverse
	var antes: Array = bichos.map(func(b): return b.global_position)
	while t0 < 45.0 and llego.size() < bichos.size():
		await create_timer(2.0).timeout
		t0 += 2.0
		m.supervivencia.salud = 100.0
		m.jugador.global_position = arriba
		for i in bichos.size():
			var b = bichos[i]
			if not is_instance_valid(b) or llego.has(i):
				continue
			if b.global_position.distance_to(arriba) < 2.2:
				llego[i] = t0
			elif b.global_position.distance_to(antes[i]) < 0.25 and b.estado != "romper":
				var con := []
				for k in b.get_slide_collision_count():
					con.append(String(m.get_path_to(b.get_slide_collision(k).get_collider())).right(46))
				var l: Vector3 = e.a_local(b.global_position)
				visto.append("%d@%d(%.1f,%.1f,%.1f %s)%s" % [i, t0, l.x, l.y, l.z, b.estado, ",".join(con)])
			antes[i] = b.global_position
			if b.estado in ["deambular", "investigar"]:
				b.ir_al_refugio(arriba)  # (aquí se mide si llegan, no si pierden el interés)
	print("INFECTADOS %s %s rodean=%s llegan %d/%d %s" % [planta, e.name, modo, llego.size(), bichos.size(), llego.values()])
	for v in visto.slice(-5):
		print("    parado ", v)
	for b in bichos:
		if is_instance_valid(b):
			b.queue_free()
	await a.cuadros(5)


func _en_garaje(p: Vector3) -> bool:
	for g in root.find_children("Garage_*", "Node3D", true, false):
		if g.global_position.distance_to(p) < 6.0:
			return true
	return false
