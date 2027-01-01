extends SceneTree
## Carga el mundo 3D sin ventana y cuenta cómo salió la red de caminos (CA-01).
## godot --headless --path . -s res://tools/caminos/revisar.gd   (POCALIPTO_SEMILLA=n fija el mapa)

var _n := 0


func _initialize() -> void:
	if OS.get_environment("CALLES_VIEJAS") != "":
		root.get_node("Fisica").activas["calles_nuevas"] = false  # (sin guardarlo)
	if OS.get_environment("MUNDO_VACIO") != "":
		root.get_node("Fisica").activas["mundo_lleno"] = false
	_empezar.call_deferred()


## En diferido: Ajustes lee su archivo al arrancar, después de _initialize, y pisaría estos valores.
func _empezar() -> void:
	var a := root.get_node("Ajustes")
	a.mapa_aleatorio = OS.has_environment("POCALIPTO_SEMILLA")
	a.intro = false
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _process(_d: float) -> bool:
	_n += 1
	if _n < 4 or _n == 20:
		printerr("[cuadro] ", _n, " ms ", Time.get_ticks_msec())
	if _n < 6:
		return false
	var m := current_scene
	var mg = m.get("mundo_grande") if m else null
	if mg == null:
		print("EL MUNDO NO CARGÓ")
		return true
	var red = mg.red
	if red == null:
		print("SIN RED (interruptor apagado o no se armó)")
		return true
	_contar(mg, red, "")
	if OS.get_environment("CONTENIDO") != "":
		_contenido(m, mg)
	# OTRAS=7,23 arma además la red de esas semillas, sin volver a cargar el mundo
	for otra in OS.get_environment("OTRAS").split(",", false):
		print("--- semilla ", otra)
		var r := RedCaminos.new(mg, int(otra))
		mg.relieve.montes = r
		r.construir()
		_contar(mg, r, "_" + otra)
	return true


## CONTENIDO=1: qué hay para encontrar en una de cada nueve parcelas de tierra firme (autos, bicis, escenas...).
func _contenido(m: Node, mg: Node) -> void:
	var t0 := Time.get_ticks_msec()
	var n := 0
	var hay := {"autos": 0, "bicis": 0, "escenas": 0, "choques": 0, "botin": 0, "parcelas_vacias": 0}
	var peor := 0
	var botin = m.modulo("botin")
	for x in range(-78, 78, 3):
		for y in range(-78, 78, 3):
			var c := Vector2i(x, y)
			var medio: Vector2 = (Vector2(c) + Vector2.ONE * 0.5) * mg.TAM
			if mg.bioma(medio.x, medio.y) == "lago" or (mg.costa and mg.costa.hondura(medio.x, medio.y) > 0.0):
				continue
			n += 1
			var u0 := Time.get_ticks_usec()
			var d: Dictionary = mg.ambiente.calcular(c)
			peor = maxi(peor, Time.get_ticks_usec() - u0)
			for k in ["autos", "bicis", "escenas", "choques"]:
				hay[k] += d[k].size()
			var b: int = botin._escenas.de_parcela(c, {}).size() if botin and botin.activo() else 0
			hay["botin"] += b
			if d["autos"].is_empty() and d["bicis"].is_empty() and d["escenas"].is_empty() and b == 0:
				hay["parcelas_vacias"] += 1
	print("CONTENIDO ", n, " parcelas ", hay, " | ", Time.get_ticks_msec() - t0, " ms, la peor ", peor / 1000.0, " ms")


func _contar(mg: Node, red: RedCaminos, cola: String) -> void:
	print("TARDANZA ", red.tardanza)
	var metros := [0.0, 0.0, 0.0, 0.0, 0.0]
	var cuantas := [0, 0, 0, 0, 0]
	var tun := [0.0, 0.0, 0.0, 0.0, 0.0]
	var bocas := []
	var pend := [0.0, 0.0, 0.0, 0.0, 0.0]
	var alto := 0.0
	for v in red.vias:
		metros[v.nivel] += v.largo
		cuantas[v.nivel] += 1
		for i in v.pts.size() - 1:
			var l: float = v.pts[i].distance_to(v.pts[i + 1])
			alto = maxf(alto, v.h[i])
			if v.tun[i]:
				tun[v.nivel] += l
				if i == 0 or not v.tun[i - 1]:
					bocas.append([v.nivel, v.pts[i].round()])
			pend[v.nivel] = maxf(pend[v.nivel], absf(v.h[i + 1] - v.h[i]) / maxf(l, 0.1))
	print("VIAS ", cuantas, "  METROS ", metros, "  TUNEL ", tun, "  PENDIENTE MAX ", pend, "  ALTO MAX DE VIA ", alto)
	var huella := []
	for v in red.vias:
		huella.append([v.nivel, v.pts, v.h, v.tun])
	print("SEMILLA ", current_scene.semilla_mapa, "  AL AZAR ", current_scene.MAPA_ALEATORIO)
	print("HUELLA ", hash(huella), "  RESERVAS ", hash(mg.reservas), " ", mg.reservas.size())  # la misma semilla da siempre la misma
	print("CRUCES ", red.cruces.size(), "  BOCAS ", bocas.slice(0, 12))
	# ¿Quedó todo conectado?
	var padre := range(red.vias.size())
	var raiz := func(x: int) -> int:
		while padre[x] != x:
			x = padre[x]
		return x
	for c in red.cruces:
		padre[raiz.call(c.vias[0])] = raiz.call(c.vias[1])
	# Los puentes y el barrio cortan la carretera vieja en trozos, y las dos viejas se cruzan en recta: también unen
	for i in red.vias.size():
		for q in range(i + 1, red.vias.size()):
			if red.vias[i].nivel == 1 and red.vias[q].nivel == 1 and _trozos_unidos(mg, red.vias[i].pts, red.vias[q].pts):
				padre[raiz.call(i)] = raiz.call(q)
	var grupos := {}
	for i in red.vias.size():
		var g: int = raiz.call(i)
		grupos[g] = grupos.get(g, 0) + 1
	print("GRUPOS SUELTOS ", grupos.size(), " ", grupos.values())
	for i in red.vias.size():
		if grupos[raiz.call(i)] < red.vias.size() / 4.0:
			print("   suelta: ", i, " nivel ", red.vias[i].nivel, " de ", red.vias[i].pts[0].round(), " a ", red.vias[i].pts[-1].round(), " puntas a ", _otra(red, i, 0), " / ", _otra(red, i, -1))
	var maximo := 0.0
	var donde := Vector2.ZERO
	for x in range(-4500, 4500, 60):
		for z in range(-4500, 4500, 60):
			var h: float = mg.relieve.natural(x, z)
			if h > maximo:
				maximo = h
				donde = Vector2(x, z)
	print("CIMA ", maximo, " en ", donde)
	_mapa(mg, red, cola)


func _trozos_unidos(mg: Node, a: PackedVector2Array, b: PackedVector2Array) -> bool:
	for p: Vector2 in [a[0], a[-1]]:
		for q: Vector2 in [b[0], b[-1]]:
			var recto := minf(absf(p.x - q.x), absf(p.y - q.y)) < 3.0
			if (recto and p.distance_to(q) < 60.0) or (mg.barrio.grow(12.0).has_point(p) and mg.barrio.grow(12.0).has_point(q)):
				return true
	for p in a:
		for q in b:
			if p.distance_squared_to(q) < 36.0:
				return true
	return false


## A cuánto queda la punta de una vía de la vía más cercana que no es ella
func _otra(red: RedCaminos, i: int, punta: int) -> float:
	var p: Vector2 = red.vias[i].pts[punta]
	var d := INF
	for q in red.vias.size():
		if q != i:
			for o: Vector2 in red.vias[q].pts:
				d = minf(d, o.distance_to(p))
	return snappedf(d, 0.1)


## Un mapa de la red para mirarlo de un vistazo.
func _mapa(mg: Node, red: RedCaminos, cola: String) -> void:
	var lado := 1000
	var k := 9.0
	var im := Image.create(lado, lado, false, Image.FORMAT_RGB8)
	for x in lado:
		for y in lado:
			var h: float = red.montana((x - lado / 2) * k, (y - lado / 2) * k)
			var g := clampf(0.18 + h / 130.0, 0.0, 1.0)
			im.set_pixel(x, y, Color(g, g * 1.05, g * 0.85))
	var col := [Color.BLACK, Color.RED, Color.ORANGE, Color(0.9, 0.75, 0.4), Color(0.4, 0.9, 0.9)]
	for v in red.vias:
		for i in v.pts.size() - 1:
			for t in 4:
				var p: Vector2 = v.pts[i].lerp(v.pts[i + 1], t / 4.0) / k + Vector2.ONE * lado / 2
				var c: Color = Color.MAGENTA if v.tun[i] else col[v.nivel]
				for a in (2 if v.nivel < 3 else 1):
					for b in (2 if v.nivel < 3 else 1):
						if p.x + a < lado and p.y + b < lado and p.x > 0 and p.y > 0:
							im.set_pixel(int(p.x) + a, int(p.y) + b, c)
	for r: Rect2 in mg.reservas:
		if maxf(r.size.x, r.size.y) > 15.0:
			var p: Vector2 = r.position / k + Vector2.ONE * lado / 2
			im.fill_rect(Rect2i(Vector2i(p), Vector2i((r.size / k).ceil())), Color.BLUE)
	var destino := OS.get_environment("MAPA_PNG")
	if destino != "":
		im.save_png(destino.replace(".png", cola + ".png"))
