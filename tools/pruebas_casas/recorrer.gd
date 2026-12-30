extends SceneTree
## Recorre edificios enteros y dice qué no funciona: cuartos a los que no se llega, puertas y ventanas tapadas,
## caídas, muebles en el aire. Uso (sin ventana): -s tools/pruebas_casas/recorrer.gd -- salida.tsv [desde] [cuantos] [planta,otra planta]
var a  # ayuda.gd (se carga después de los autoload: antes no compila)
var lineas: PackedStringArray = []


func _initialize() -> void:
	_correr()


func _correr() -> void:
	var g := OS.get_cmdline_user_args()
	await process_frame
	a = load("res://tools/pruebas_casas/ayuda.gd").new()
	await a.cargar(self)
	var lista: Array = a.casas.edificios
	if g.size() > 3:
		lista = lista.filter(func(e): return e.nombre in g[3].split(","))
	var desde := int(g[1]) if g.size() > 1 else 0
	var hasta := mini(lista.size(), desde + (int(g[2]) if g.size() > 2 else 999))
	var t0 := Time.get_ticks_msec()
	var i := desde
	while i < hasta and Time.get_ticks_msec() - t0 < (maxi(int(OS.get_environment("TOPE_S")), 60) * 1000):
		await _uno(lista[i])
		i += 1
	print("HECHOS ", desde, "..", i, " de ", lista.size(), " en ", (Time.get_ticks_msec() - t0) / 1000.0)
	var f := FileAccess.open(g[0], FileAccess.READ_WRITE if FileAccess.file_exists(g[0]) else FileAccess.WRITE)
	f.seek_end()
	for l in lineas:
		f.store_line(l)
	f.close()
	OS.kill(OS.get_process_id())  # (con todo montado, salir por las buenas tarda minutos)


func falla(e: Node3D, que: String, detalle: String) -> void:
	lineas.append("%d\t%s\t%s\t%s" % [e.indice, e.nombre, que, detalle])


func _uno(e: Node3D) -> void:
	await a.montar(e)
	for q in e.puertas:
		if not q.abierta and not q.rota:
			q.abierta = true
			q.forma.disabled = true
	await physics_frame
	await physics_frame
	var o = e.obra
	var desde := []
	for q in e.puertas:
		var d: Dictionary = o.puertas[e.puertas.find(q)]
		if d["fuera"] and d["piso"] == 0:
			for s in [1.0, -1.0]:
				var p: Vector3 = q.global_position + q.global_basis.z.normalized() * 1.0 * s
				if not e.dentro(p):
					desde.append(Vector3(p.x, 0, p.z))
	for q in o.planta.get("usos", []):  # bajo tierra se empieza donde deja el viaje: junto a cada salida
		if e.bajo_tierra and q[0] == "viaje":
			desde.append(e.global_transform * Vector3(q[1], 0.0, q[3]))
	for d in o.portones:
		for s in [1.2, -1.2]:
			for eje in [Vector3(0, 0, s), Vector3(s, 0, 0)]:
				var p: Vector3 = e.global_transform * (d["pos"] + eje)
				if not e.dentro(p):
					desde.append(Vector3(p.x, 0, p.z))
	if not e.bajo_tierra and (desde.is_empty() or o.puertas.is_empty()):  # sin puertas a la calle (muralla, obra): por los cuatro lados
		for p in [Vector3(o.ancho / 2.0, 0, -1), Vector3(o.ancho / 2.0, 0, o.fondo + 1), Vector3(-1, 0, o.fondo / 2.0), Vector3(o.ancho + 1, 0, o.fondo / 2.0)]:
			desde.append(e.global_transform * p)
	var caidas := []
	a.empujando = true  # (andando se apartan: solo cuenta lo que no se puede mover)
	var visto: Dictionary = a.inundar(e, desde, caidas)
	if desde.is_empty() or visto.is_empty():
		falla(e, "ENTRADA", "no se puede ni empezar: %d entradas; choca con %s" % [desde.size(), a.quien(desde[0]) if desde.size() > 0 else ""])
	# cuartos
	var cuenta := []
	cuenta.resize(e.cuartos.size())
	cuenta.fill(0)
	for p in visto.values():
		var l: Vector3 = e.a_local(p)
		for i in e.cuartos.size():
			var h: Dictionary = e.cuartos[i]
			if absf(l.y - h["y"]) < 0.5 and h["rect"].has_point(Vector2(l.x, l.z)):
				cuenta[i] += 1
	for i in cuenta.size():
		var h: Dictionary = e.cuartos[i]
		if cuenta[i] == 0:
			falla(e, "CUARTO", "%s piso %d %s sin acceso" % [h["tipo"], h["piso"], h["rect"]])
			for g in get_nodes_in_group("enemigos") + get_nodes_in_group("supervivientes"):  # (alguien parado en el paso también corta)
				var l: Vector3 = e.a_local(g.global_position)
				if absf(l.y - h["y"]) < 1.0 and h["rect"].grow(3.5).has_point(Vector2(l.x, l.z)):
					falla(e, "ALGUIEN", "%s en %s" % [g.name, l])
	# puertas
	var n := 0
	for i in e.puertas.size():
		var q: Node3D = e.puertas[i]
		if a.quien(q.global_position).contains("persiana"):
			n += 1  # (tienda con la persiana echada: se levanta a tirones; ver usar_muebles.gd)
			continue
		var lados := []
		for s in [0.55, -0.55]:
			var p: Vector3 = q.global_position + q.global_basis.z.normalized() * s
			lados.append(a.cerca(visto, p, 0.35))
		if lados[0] and lados[1]:
			n += 1
		else:
			var c: Vector3 = q.global_position
			falla(e, "PUERTA", "%d piso %d fuera=%s lados=%s centro:%s z+:%s z-:%s" % [i, o.puertas[i]["piso"], o.puertas[i]["fuera"], lados, a.quien(c),
				a.quien(c + q.global_basis.z * 0.55), a.quien(c - q.global_basis.z * 0.55)])
	a.empujando = false
	# ventanas (rotas: se cruzan en los dos sentidos si son de planta baja)
	var vb := 0
	var vt := 0
	for i in e.ventanas.size():
		var v: Node3D = e.ventanas[i]
		if not v.trepable():
			continue
		vt += 1
		var bien := 0
		for s in [0.7, -0.7]:
			var p: Vector3 = v.global_position + v.global_basis.z.normalized() * s
			if a.ventanas.sitio_al_otro_lado(v, p) != Vector3.INF:
				bien += 1
			else:
				falla(e, "VENTANA", "%d %s: no se cae al otro lado" % [i, "de fuera adentro" if not e.dentro(p) else "de dentro afuera"])
		if bien == 2:
			vb += 1
	# caídas
	var zonas := {}
	for c in caidas:
		var l: Vector3 = e.a_local(c[0])
		if c[0].y > 0.8:
			zonas["%d,%d y%.1f->%.1f" % [floori(l.x), floori(l.z), c[0].y, c[1].y]] = true
	if not zonas.is_empty():
		falla(e, "CAIDA", " ".join(zonas.keys()))
	# muebles
	var piezas := 0
	for h in a.habitaciones(e):
		if h.trabajo == null:
			falla(e, "MUEBLES", "sin montar " + str(h.hab["tipo"]))
			continue
		piezas += h.trabajo.puestos.size()
		_flotan(e, h)
	lineas.append("%d\t%s\tRESUMEN\tcuartos %d/%d puertas %d/%d ventanas %d/%d(%d) piezas %d pasos %d" % [e.indice, e.nombre,
		cuenta.filter(func(x): return x > 0).size(), cuenta.size(), n, e.puertas.size(), vb, vt, e.ventanas.size(), piezas, visto.size()])


func _flotan(e: Node3D, h: Node3D) -> void:
	var cajas := []
	for p in h.trabajo.puestos:
		cajas.append(p["t"] * a.caja(p["id"]))
	var y0: float = h.hab["y"]
	for i in cajas.size():
		var p: Dictionary = h.trabajo.puestos[i]
		var c: AABB = cajas[i]
		if p.get("colgado", false) or c.position.y < y0 + 0.05:
			if c.position.y < y0 - 0.15:
				falla(e, "HUNDIDO", "%s %.2f en %s" % [p["id"], c.position.y - y0, h.hab["tipo"]])
			continue
		var medio := Vector2(c.get_center().x, c.get_center().z)
		var apoyo := false
		for k in cajas.size():
			if k != i and Rect2(cajas[k].position.x, cajas[k].position.z, cajas[k].size.x, cajas[k].size.z).has_point(medio) \
					and c.position.y > cajas[k].position.y - 0.02 and c.position.y < cajas[k].end.y + 0.04:
				apoyo = true
		if not apoyo:
			falla(e, "FLOTA", "%s a %.2f en %s piso %d (%.1f, %.1f)" % [p["id"], c.position.y - y0, h.hab["tipo"], h.hab["piso"], medio.x, medio.y])

