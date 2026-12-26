extends SceneTree
## Grifos, bañera, ducha, inodoros, bomba, balde, piscinas y fuego. Imprime cada acción con su aviso y su efecto.
var a
var m: Node3D
var h: Node
var ag: Node


func _initialize() -> void:
	await process_frame
	a = load("res://tools/pruebas_casas/ayuda.gd").new()
	await a.cargar(self)
	m = a.m
	for e in get_nodes_in_group("enemigos"):
		e.queue_free()
	Engine.time_scale = 3.0
	h = m.modulo("hogar")
	ag = h.agua
	var sitio: Vector3 = m.jugador.global_position
	var s: Node = m.supervivencia
	for id in ["mesada_pileta", "mesada_pileta_celeste", "lavabo_pie", "lavabo_pared", "banera_patas", "ducha", "bomba_agua", "inodoro_cadena", "inodoro_mochila"]:
		var c = m.modulo("muebles").crear(id, m, Transform3D(Basis(), sitio + Vector3(0, 0, -1.0)))
		await a.cuadros(4)
		var f = null
		for k in ag.vivas:
			if c.is_ancestor_of(ag.vivas[k]) or ag.vivas[k].mueble == c or ag.vivas[k].global_position.distance_to(c.global_position) < 0.4:
				f = ag.vivas[k]
		if f == null:
			print("SIN FUENTE ", id)
			c.queue_free()
			continue
		f.casa = "" if f.t.has("pozo") else "prueba_" + id
		if f.casa != "":
			ag.casas[f.casa] = {"l": 100.0, "q": "clean"}
		m.jugador.global_position = sitio
		m.jugador.mirando = 0.0
		s.sed = 40.0
		s.radiacion = 50.0
		print("== ", id, " ", textos(f))
		await hace(id + " E", func(): ag.usar(f), 3.4)
		await hace(id + " E mantenida", func():
			Input.action_press("interactuar")
			ag.usar(f), 6.0)
		Input.action_release("interactuar")
		var l0: float = f.litros()
		await hace(id + " R", func(): ag.segundo(f), 4.0)
		print("   litros ", l0, " -> ", f.litros(), "  ahora ", textos(f))
		await hace(id + " R otra", func(): ag.segundo(f), 3.0)
		# balde
		h.balde._tomar(0.0, "clean")
		await a.cuadros(3)
		print("   con balde: ", textos(f))
		await hace(id + " balde llenar", func(): ag.usar(f), 5.0)
		print("   balde lleva ", h.balde.litros())
		h.balde._l = 6.0
		if f.t["litros"] > 0:
			f.dato()["l"] = 0.0
		if f.casa != "":
			ag.casas[f.casa]["l"] = 0.0
		print("   con balde y casa seca: ", textos(f))
		h.balde._soltar_manos()
		f.dato()["l"] = 0.0
		if not f.t.has("pozo"):
			await hace(id + " seca E", func(): ag.usar(f), 2.0)
		c.queue_free()
		await a.cuadros(3)
	# --- balde: dejar, coger, beber, tirar sobre una fogata
	h.balde._tomar(9.0, "clean")
	await hace("balde dejar", func(): h.balde.dejar(), 1.5)
	var b = get_nodes_in_group("baldes")
	b.sort_custom(func(x, y): return x.global_position.distance_to(m.jugador.global_position) < y.global_position.distance_to(m.jugador.global_position))
	print("   en el suelo ", b.size() > 0 and b[0].global_position.distance_to(m.jugador.global_position) < 1.5, " litros ", b[0].litros if b.size() > 0 else -1)
	if b.size() > 0:
		print("   texto ", b[0].texto_accion(), " ", b[0].pistas_accion())
		await hace("balde beber", func(): h.balde.beber_de(b[0]), 1.5)
		await hace("balde coger", func(): h.balde.coger(b[0]), 1.5)
	var fg = load("res://scripts/3d/animales/fogon.gd").new()
	m.add_child(fg)
	var frente := Vector3(-sin(m.jugador.mirando), 0, -cos(m.jugador.mirando))
	fg.global_position = m.jugador.global_position + frente * 1.9
	fg.preparar(m)
	await a.cuadros(20)
	print("   fogon encendido ", fg.get("encendida"), " texto ", fg.texto_accion(), " balde ", h.balde.litros())
	await hace("fogon E", func(): fg.usar(m), 1.5)
	await hace("tirar el agua", func(): h.balde._golpear(), 3.0)
	print("   fogon encendido ", fg.get("encendida"), " balde ", h.balde.litros())
	h.balde._soltar_manos()
	# --- piscinas
	var vistas := {}
	for p in h.piscinas.lista if h.get("piscinas") else []:
		if vistas.has(p.tipo):
			continue
		vistas[p.tipo] = true
		p.fuente.dato()["l"] = p._d["litros"] * 0.8
		p.nivel_cambiado()
		var borde: Vector2 = p._borde(Vector2(9, 0))
		m.jugador.global_position = p._mundo_de(borde * 1.0 + borde.normalized() * 0.6)
		await a.cuadros(20)
		print("== piscina ", p.tipo, " ", textos_de(p.pistas_accion()))
		await hace("piscina entrar", func(): p.usar_segundo(m), 3.0)
		print("   dentro ", p._estoy_dentro(), " ", textos_de(p.pistas_accion()), " mojado ", s.mojado)
		await hace("piscina salir", func(): p.usar_segundo(m), 3.0)
		print("   fuera ", not p._estoy_dentro(), " choca ", a.quien(m.jugador.global_position))
		p.helada = true
		print("   helada ", textos_de(p.pistas_accion()))
		await hace("piscina romper hielo", func(): p.usar(m), 4.0)
		print("   helada ahora ", p.helada)
	print("FIN piscinas ", vistas.keys())
	quit()


func textos(f) -> String:
	return textos_de(ag.pistas_de(f))


func textos_de(l: Array) -> String:
	return " / ".join(l.map(func(p): return "%s:%s (%s)" % [p["accion"], p["texto"], p.get("detalle", "")]))


func hace(que: String, f: Callable, seg: float) -> void:
	for x in m.hud.avisos.get_children():
		x.free()
	var s: Node = m.supervivencia
	var antes := [s.sed, s.radiacion, s.salud]
	f.call()
	var avisos := {}
	var fin := Time.get_ticks_msec() + int(seg * 1000 / Engine.time_scale)
	while Time.get_ticks_msec() < fin:
		await process_frame
		for x in m.hud.avisos.get_children():
			avisos[x.get_meta("texto", "?")] = true
	print("%s | %s | sed %+.0f rad %+.0f salud %+.0f%s" % [que, " · ".join(avisos.keys()), s.sed - antes[0], s.radiacion - antes[1], s.salud - antes[2], " OCUPADO" if m.subir_bajar.ocupado else ""])
