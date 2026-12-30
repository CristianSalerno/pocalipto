extends SceneTree
## COMPROBACIÓN DE LOS CERROS (sin ventana): que haya cerros, que se llegue de la carretera a la cima sin
## saltos, que se entre a la mina y se recorra, y que las paredes de roca frenen.
##   godot --headless --path . --fixed-fps 60 -s res://tools/cerros/comprobar.gd -- [semilla]

var n := 0
var fallos := 0
var espera := 0
var i := 0
var desde := 0
var llego := 0
var m: Node = null
var _etapa := ""


func _initialize() -> void:
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _ok(si: bool, t: String) -> void:
	print("bien  " if si else "FALLA ", t)
	fallos += 0 if si else 1


func _process(_d: float) -> bool:
	m = current_scene
	if m == null or m.get("jugador") == null:
		return false
	n += 1
	if n == 5:
		desde = Time.get_ticks_msec()
		print("mundo cargado en %.0f s" % (desde / 1000.0))
	if n > 5 and Time.get_ticks_msec() - desde > 60000:
		print("FALLA: no terminó a tiempo (cerro %d, %d fotogramas)" % [i, espera])
		quit(1)
		return true
	if n < 5:
		return false
	var cs = m.modulo("cerros")
	if n == 5:
		_ok(cs != null and cs.lista.size() == 3, "tres cerros (%d)" % (cs.lista.size() if cs else -1))
		if cs == null or cs.lista.is_empty():
			quit(1)
		return false
	if i == 0 and espera == 0:
		for o in cs.lista:
			for q: Dictionary in m.mundo_grande.relieve.cerros:
				if o.zona.grow(q["radio"]).has_point(q["c"]):
					_ok(false, "%s pisa el cerro de un legendario" % o.nombre)
		print("   cerros de legendarios en el mapa: ", m.mundo_grande.relieve.cerros.size())
	if i >= cs.lista.size():
		print("FALLOS: ", fallos)
		quit(1 if fallos else 0)
		return true
	var c = cs.lista[i]
	var nodo = cs._nodos[i]
	m.jugador.global_position = Vector3(c.pie.x, 1, c.pie.y)
	espera += 1
	if espera == 1:
		llego = Time.get_ticks_msec()
	var etapa := "sin empezar" if nodo._tarea == -1 and nodo._datos.is_empty() else ("en el hilo" if nodo._datos.is_empty() else ("en la cola" if nodo.mina == null else "lista"))
	if etapa != _etapa:
		_etapa = etapa
		print("   mina ", etapa, " a los ", Time.get_ticks_msec() - llego, " ms (fotograma ", espera, ")")
	if nodo.mina == null and Time.get_ticks_msec() - llego < 18000:
		return false
	if espera < 40:
		return false
	var t0 := Time.get_ticks_usec()
	var calle: Dictionary = nodo.Camino.calcular(c, m.mundo_grande.relieve)
	var t1 := Time.get_ticks_usec()
	nodo.Mina.calcular(c)
	print("   calculado aquí mismo: calle %d ms, mina %d ms" % [(t1 - t0) / 1000, (Time.get_ticks_usec() - t1) / 1000])
	var dif := 0.0
	for k in range(0, calle["vertices"].size(), 37):
		var q: Vector3 = calle["vertices"][k]
		dif = maxf(dif, absf(q.y - 0.035 - m.mundo_grande.relieve.pisable(q.x, q.z)))
	print("--- cerro %d %s (%s) alto %.0f en %s, a %.0f m del barrio; mina lista en %.1f s" % [i, c.nombre, c.tipo, c.alto, c.centro, c.centro.distance_to(Vector2(m.mundo_grande.centro.x, m.mundo_grande.centro.z)), (Time.get_ticks_msec() - llego) / 1000.0])
	_ok(nodo.mina != null, "la mina se montó")
	_ok(dif < 0.02, "la calle pega con el suelo dibujado (%.3f m)" % dif)
	var salto := 0.0
	var antes := INF
	for k in range(0, c.camino.size() - 1):
		var w: Vector2 = c.a_mundo(c.camino[k])
		var h: float = root.get_node("MundoVivo").altura(Vector3(w.x, 200, w.y))
		if antes < INF:
			salto = maxf(salto, absf(h - antes))
		antes = h
	_ok(salto < 0.9, "calle sin saltos: mayor escalón %.2f cada 3 m; final a %.1f m" % [salto, antes])
	# A pie por la mina: el suelo sigue bajo los pies y no se sube al cerro
	var malo := 0
	var cuenta := 0
	var y := 1.0
	for p in c.pasillos:
		y = 1.0
		for t in 21:
			var q: Vector2 = c.de_cueva(p[0].lerp(p[1], t / 20.0))
			y = root.get_node("MundoVivo").altura(Vector3(q.x, y, q.y))
			cuenta += 1
			if y > 3.0:
				malo += 1
	_ok(malo == 0, "suelo de la mina: %d de %d puntos mal" % [malo, cuenta])
	# Paredes: rayos desde el centro de cada pasillo hacia los lados
	var esp: PhysicsDirectSpaceState3D = m.get_world_3d().direct_space_state
	var pasa := 0
	var tapado := 0
	for p in c.pasillos:
		var a: Vector2 = p[0].lerp(p[1], 0.5)
		var d: Vector2 = (p[1] - p[0]).normalized().orthogonal()
		if p != c.pasillos[0]:
			for s in [-1, 1]:
				var o: Vector2 = c.de_cueva(a)
				var f: Vector2 = c.de_cueva(a + d * s * 14.0)
				var r := PhysicsRayQueryParameters3D.create(Vector3(o.x, 1.6, o.y), Vector3(f.x, 1.6, f.y))
				if esp.intersect_ray(r).is_empty():
					pasa += 1
		# Se tiene que poder pasar por el medio o por uno de los costados
		var libre := false
		var que := ""
		for lado in [0.0, 1.35, -1.35]:
			var ini: Vector2 = c.de_cueva(p[0].lerp(p[1], 0.03) + d * lado)
			var fin: Vector2 = c.de_cueva(p[0].lerp(p[1], 0.9) + d * lado)
			var r2 := PhysicsRayQueryParameters3D.create(Vector3(ini.x, 1.0, ini.y), Vector3(fin.x, 1.0, fin.y))
			var g := esp.intersect_ray(r2)
			if g.is_empty():
				libre = true
				break
			que += "%s en %s; " % [g.collider.name, c.a_cueva(c.a_local(g.position.x, g.position.z))]
		if not libre:
			tapado += 1
			print("   tapado el pasillo ", c.pasillos.find(p), ": ", que)
	_ok(pasa <= 1, "paredes que dejan pasar: %d" % pasa)
	_ok(tapado == 0, "pasillos tapados: %d" % tapado)
	i += 1
	espera = 0
	return false
