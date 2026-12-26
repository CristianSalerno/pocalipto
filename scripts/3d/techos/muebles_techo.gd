extends RefCounted
## LO QUE HAY ARRIBA: trastos, historias y botín de los áticos, y lo que la gente sube a una azotea.
## Se calcula (en otro hilo) con el azar propio de cada edificio y se funde en una malla por zona.

const Malla = preload("res://scripts/3d/casas/malla_casa.gd")
const Mat = preload("res://scripts/3d/casas/materiales_casa.gd")
const PIEZAS := ["ventilacion", "tanque_agua", "palomar", "cartel_azotea", "silla_plegable", "botellas", "puesto_tirador",
	"baul", "cajas_viejas", "colchon", "radio_vieja", "retrato", "telarana", "destileria", "archivo", "tendedero"]


static func calcular(plan: RefCounted, semilla: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash("trastos%d" % semilla)
	var d := {"choques": [], "botin": [], "luz": Vector3.INF}
	if not plan.atico.is_empty():
		_atico(plan, r, d)
	if not plan.azotea.is_empty():
		_azotea(plan, r, d)
	return d


static func _poner(m: Malla, pieza: String, t: Transform3D, tinte := Color.WHITE) -> void:
	var p := Mat.pieza(pieza)
	if p != null:
		m.malla(p, t, tinte)


static func _t(p: Vector3, giro: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, giro), p)


static func _atico(plan: RefCounted, r: RandomNumberGenerator, d: Dictionary) -> void:
	var a: Dictionary = plan.atico
	var m := Malla.new()
	var y: float = a["y"]
	var bm: float = a["bm"]
	var medio: float = a["r"].size.y / 2
	var hoyo: Vector2 = plan.pasos[a["trampilla"]]["c"]
	var tema: String = ["escondite", "archivo", "destileria", "trastero", "trastero"][r.randi() % 5]
	d["tema"] = tema
	# ranuras a los dos lados del pasillo del medio
	var sitios := []
	var x: float = a["x0"] + 1.0
	while x < a["x1"] - 0.9:
		for l in [-1.0, 1.0]:
			if absf(x - hoyo.x) > 1.25 or (hoyo.y - bm) * l < -0.2:
				sitios.append([x, l])
		x += 1.35
	for i in range(sitios.size() - 1, 0, -1):
		var k := r.randi() % (i + 1)
		var q = sitios[i]
		sitios[i] = sitios[k]
		sitios[k] = q
	var piezas: Array = {"escondite": ["colchon", "B:mochila", "radio_vieja", "botellas", "baul", "B:militar"],
		"archivo": ["archivo", "B:valija", "retrato", "cajas_viejas", "silla_plegable", "retrato"],
		"destileria": ["destileria", "botellas", "cajas_viejas", "botellas", "B:paquete", "silla_plegable"],
		"trastero": ["baul", "cajas_viejas", "B:valija", "retrato", "radio_vieja", "cajas_viejas", "B:atado"]}[tema]
	if r.randf() < 0.18:
		piezas.insert(2, "B:tirado")
	for i in mini(piezas.size(), sitios.size()):
		var n: String = piezas[i]
		var l: float = sitios[i][1]
		var p := Vector3(sitios[i][0], y, bm + l * (medio - 0.02))
		var giro := (0.0 if l < 0.0 else PI) + r.randf_range(-0.18, 0.18)  # mira al pasillo
		if n.begins_with("B:"):
			p.z = bm + l * (medio - 0.2)
			d["botin"].append([n.substr(2), p, giro])
			continue
		match n:
			"colchon":
				giro += PI / 2
			"retrato":  # apoyado contra las tablas
				_poner(m, n, _t(p + Vector3(0, 0.36, l * 0.1), giro) * Transform3D(Basis(Vector3(1, 0, 0), -0.25), Vector3.ZERO))
				continue
			"radio_vieja":
				_poner(m, "cajas_viejas", _t(p, giro))
				m.caja("madera", p + Vector3(0, 0.2, -l * 0.5), Vector3(0.5, 0.4, 0.36), Color(0.5, 0.38, 0.26), false, Basis(Vector3.UP, giro))
				_poner(m, n, _t(p + Vector3(0, 0.4, -l * 0.5), giro))
				d["choques"].append([_t(p + Vector3(0, 0.4, -l * 0.15), giro), Vector3(0.9, 0.8, 1.0)])
				continue
		_poner(m, n, _t(p, giro))
		var tam: Vector3 = {"baul": Vector3(1.08, 0.6, 0.56), "cajas_viejas": Vector3(1.0, 0.8, 0.7), "destileria": Vector3(1.5, 1.2, 0.6),
			"archivo": Vector3(1.4, 1.4, 0.94)}.get(n, Vector3.ZERO)
		if tam != Vector3.ZERO:
			d["choques"].append([_t(p + Vector3(0, tam.y / 2, 0), giro), tam])
	# telarañas en los rincones de los frontones y en la cumbrera
	for q in [[a["x0"] + 0.16, PI / 2], [a["x1"] - 0.16, -PI / 2]]:
		for l in [-1.0, 1.0]:
			if r.randf() < 0.75:
				_poner(m, "telarana", _t(Vector3(q[0], y + a["alto"] - 1.0 - r.randf() * 0.5, bm + l * r.randf_range(0.35, 0.6)), q[1]))
	if tema != "trastero" or r.randf() < 0.3:  # alguien dejó una bombilla de pilas
		var lz := Vector3(clampf(hoyo.x + (1.6 if hoyo.x < (a["x0"] + a["x1"]) / 2 else -1.6), a["x0"] + 0.8, a["x1"] - 0.8), y + 1.82, bm)
		d["luz"] = lz
		# cuelga de la cumbrera y se va con las vigas: si no, al ocultar el tejado quedaba flotando
		var g := Malla.new()
		var cable: float = y + a["alto"] - 0.26 - (lz.y + 0.12)
		g.caja("metal", lz + Vector3(0, 0.1, 0), Vector3(0.06, 0.08, 0.06), Color(0.2, 0.18, 0.16))
		g.caja("pintura", lz, Vector3(0.07, 0.1, 0.07), Color(1.0, 0.85, 0.55))
		if cable > 0.02:
			g.caja("metal", lz + Vector3(0, 0.12 + cable / 2, 0), Vector3(0.012, cable, 0.012), Color(0.1, 0.1, 0.1))
		d["colgante"] = g.hacer()
	if not m.vacia():
		d["atico"] = m.hacer()


static func _azotea(plan: RefCounted, r: RandomNumberGenerator, d: Dictionary) -> void:
	var a: Dictionary = plan.azotea
	var m := Malla.new()
	var y: float = a["y"]
	var z: Rect2 = a["r"].grow(-0.45)
	var ocupado: Array[Rect2] = []
	if plan.caseton.size != Vector2.ZERO:
		ocupado.append(plan.caseton.grow(0.9))
	for p in plan.pasos:
		ocupado.append(Rect2(p["c"], Vector2.ZERO).grow(1.3))
	for e in plan.escalas:
		ocupado.append(Rect2(Vector2(e["salida"].x, e["salida"].z), Vector2.ZERO).grow(1.0))
	for n in plan.nodos:
		if not n["suelo"] and n["p"].y > y - 0.5:
			ocupado.append(Rect2(Vector2(n["p"].x, n["p"].z), Vector2.ZERO).grow(0.65))
	for q in plan.obra.planta["piezas"]:
		if q[5] == 9:
			ocupado.append(Rect2(Vector2(q[1], q[3]), Vector2.ZERO).grow(0.9))
	var area := z.size.x * z.size.y
	if z.size.x > 8.5 and r.randf() < 0.55:  # el cartel que se lee desde la calle
		var c := Vector2(z.get_center().x, z.end.y - 0.1)
		var hueco := Rect2(c - Vector2(3.7, 1.5), Vector2(7.4, 1.8))
		if not ocupado.any(func(o): return o.intersects(hueco)):
			var mc := Malla.new()
			_poner(mc, "cartel_azotea", _t(Vector3(c.x, y, c.y), 0))
			if not mc.vacia():
				d["cartel"] = mc.hacer()
				ocupado.append(hueco)
				d["choques"].append([_t(Vector3(c.x, y + 1.2, c.y), 0), Vector3(7.0, 2.4, 0.2)])
	var tam := {"ventilacion": Vector3(0.96, 1.12, 0.76), "tanque_agua": Vector3(1.97, 2.5, 1.78), "palomar": Vector3(2.09, 1.9, 1.49),
		"puesto_tirador": Vector3(1.95, 0.6, 1.87), "silla_plegable": Vector3(0.6, 0.9, 0.6), "botellas": Vector3(0.4, 0.4, 0.4), "tendedero": Vector3(3.2, 1.9, 0.6)}
	var quiere := ["ventilacion"]
	if area > 45.0:
		quiere += ["tanque_agua", "ventilacion"]
	if area > 90.0:
		quiere += ["palomar" if r.randf() < 0.6 else "tanque_agua", "ventilacion", "tendedero"]
	quiere += [["puesto_tirador", "silla_plegable", "silla_plegable"][r.randi() % 3]]
	if r.randf() < 0.6:
		quiere.append("B:" + ["militar", "mochila", "sentado", "valija"][r.randi() % 4])
	for n: String in quiere:
		var t: Vector3 = tam.get(n, Vector3(0.9, 0.5, 0.7))
		for intento in 14:
			var giro: float = (r.randi() % 4) * PI / 2
			var s := Vector2(t.x, t.z) if int(round(giro / (PI / 2))) % 2 == 0 else Vector2(t.z, t.x)
			if s.x + 0.4 > z.size.x or s.y + 0.4 > z.size.y:
				continue
			var c := Vector2(r.randf_range(z.position.x + s.x / 2, z.end.x - s.x / 2), r.randf_range(z.position.y + s.y / 2, z.end.y - s.y / 2))
			if n == "puesto_tirador":  # pegado al borde de la calle
				giro = 0.0
				c.y = z.end.y - s.y / 2 + 0.2
			var hueco := Rect2(c - s / 2, s)
			if ocupado.any(func(o): return o.intersects(hueco)):
				continue
			ocupado.append(hueco.grow(0.55))
			if n.begins_with("B:"):
				d["botin"].append([n.substr(2), Vector3(c.x, y, c.y), giro])
				break
			var gi := giro + (r.randf_range(-0.5, 0.5) if n == "silla_plegable" else 0.0)
			_poner(m, n, _t(Vector3(c.x, y, c.y), gi))
			if n == "silla_plegable":
				_poner(m, "botellas", _t(Vector3(c.x, y, c.y) + Basis(Vector3.UP, gi) * Vector3(0.55, 0, 0.1), 0.4))
			elif n == "tendedero":
				pass
			else:
				d["choques"].append([_t(Vector3(c.x, y + t.y / 2, c.y), giro), t])
			break
	if not m.vacia():
		d["techo"] = m.hacer()
