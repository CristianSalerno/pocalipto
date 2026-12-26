extends SceneTree
## Cambia puertas, ventanas, luces, muebles, techos y construcciones; guarda, vuelve a cargar el mundo y compara.
## Usa la partida de pruebas (scripts/partida.gd la aparta sola con -s). Luego prueba una partida vieja, con casi nada.
var m: Node3D
var a
var malos := 0


func _initialize() -> void:
	await process_frame
	a = load("res://tools/pruebas_casas/ayuda.gd").new()
	await a.cargar(self)
	m = a.m
	var elegidos := []
	var antes := {}  # se mira con el edificio aún montado: al alejarse se desmonta
	for planta in ["dacha", "tienda", "casa_dos"]:
		for i in a.casas.edificios.size():
			if a.casas.edificios[i].nombre == planta:
				elegidos.append(i)
				break
	print("EDIFICIOS ", elegidos)
	if "vieja" in OS.get_cmdline_user_args():  # solo la partida vieja (la prueba entera tarda 7 minutos)
		m.guardar_partida()
		await partida_vieja(elegidos[0])
		quit()
		return
	for q in a.casas.edificios[elegidos[1]].obra.puertas:
		print("  puerta de tienda ", q["pos"], " fuera=", q["fuera"])
	for i in elegidos:
		var e = a.casas.edificios[i]
		await a.montar(e)
		for n in e.puertas.size():
			if n % 2 == 0 and not e.puertas[n].rota:
				e.puertas[n].usar(m)
		if e.puertas.size() > 1:
			e.puertas[1].romper(false)
		for n in e.ventanas.size():
			if n % 3 == 0:
				e.ventanas[n].romper(false)
			elif n % 3 == 1:
				e.ventanas[n].abrir(true)
		if not e.luces.is_empty():
			e.luces[0].usar(m)
		# registra seis muebles
		var n := 0
		for v in vivos(e):
			if v.guarda and not v.registrado and v.is_in_group("interactuables") and n < 6:
				m.jugador.global_position = v.global_position + Vector3(0, 0, 0.6)
				v.usar(m)
				n += 1
				await a.cuadros(4)
		await a.cuadros(30)
		if m.hud.has_method("cerrar_todo"):
			m.hud.cerrar_todo()
		antes[i] = foto(e)
	await construir()
	var cons := construidas()
	var bunker: Array = m.bunker.excavadas.keys()
	print("GUARDAR: '", m.guardar_partida(), "'")
	await volver_a_cargar()
	for i in elegidos:
		await a.montar(a.casas.edificios[i])
		comparar("edificio %d %s" % [i, a.casas.edificios[i].nombre], antes[i], foto(a.casas.edificios[i]))
	comparar("construcciones", {"lista": cons}, {"lista": construidas()})
	comparar("bunker", {"lista": bunker}, {"lista": m.bunker.excavadas.keys()})
	await partida_vieja(elegidos[0])
	print("FIN malos=", malos)
	quit()


## Una partida vieja: sin lo que añadieron los módulos.
func partida_vieja(cual: int) -> void:
	var P = load("res://scripts/partida.gd")
	var d: Dictionary = P.cargar()
	print("MODULOS ", d.get("modulos", {}).keys())
	d["modulos"] = {}
	for k in ["bunker_hormigon", "energia_mundo", "almacen", "notas_almacen", "refugios", "mapa_papel", "luces_encendidas", "aliados"]:
		d.erase(k)
	P.guardar(d)
	await volver_a_cargar()
	await a.montar(a.casas.edificios[cual])
	print("PARTIDA VIEJA cargada: ", foto(a.casas.edificios[cual]))


func volver_a_cargar() -> void:
	root.get_node("Ajustes").cargar_partida = true
	print("RECARGA ", reload_current_scene(), " a los ", Time.get_ticks_msec() / 1000, " s")
	await a.cuadros(60)
	m = current_scene
	print("ESCENA ", m, " a los ", Time.get_ticks_msec() / 1000, " s")
	while m.precalentando():
		await process_frame
	m.reloj.minutos_por_segundo = 0
	a.m = m
	a.casas = m.modulo("casas")
	a.ventanas = m.modulo("hogar").ventanas


func foto(e: Node3D) -> Dictionary:
	var muebles := []
	for v in vivos(e):
		if v.guarda:
			muebles.append("%s %s" % [v.clave(), v.registrado])
	muebles.sort()
	return {"puertas": e.puertas.map(func(p): return "R" if p.rota else ("A" if p.abierta else "c")),
		"ventanas": e.ventanas.map(func(v): return ("R" if v.rota else "") + ("A" if v.abierta else "") + ("L" if v.limpia else "")),
		"registrados": muebles.filter(func(t): return t.ends_with("true")).size(),
		"luces": e.luces.map(func(l): return l.encendida), "muebles": muebles}


func vivos(e: Node3D) -> Array:
	return get_nodes_in_group("vivos_mueble").filter(func(v): return not v.is_queued_for_deletion() and e.is_ancestor_of(v))


func construidas() -> Array:
	var r := []
	for p in get_nodes_in_group("construcciones"):
		if not p.has_meta("refugio"):
			r.append("%s %s x%s n%s ab%s s%d" % [p.pieza, p.casilla, p.a_lo_largo_x, p.nivel, p.abierta, p.salud])
	r.sort()
	return r


func comparar(que: String, x: Dictionary, y: Dictionary) -> void:
	for k in x:
		if str(x[k]) == str(y[k]):
			print("IGUAL ", que, " ", k, " ", str(x[k]).left(90))
		else:
			malos += 1
			if x[k] is Array and y[k] is Array:
				print("   faltan ", x[k].filter(func(q): return not q in y[k]).slice(0, 6), " sobran ", y[k].filter(func(q): return not q in x[k]).slice(0, 6), " de ", x[k].size(), " y ", y[k].size())
			print("DISTINTO ", que, " ", k, "\n   antes ", str(x[k]).left(420), "\n   luego ", str(y[k]).left(420))


## Con el modo construcción de verdad: cada pieza en la primera casilla libre cerca del refugio.
func construir() -> void:
	var c = m.construccion
	for o in load("res://datos/objetos.gd").OBJETOS.values():
		m.mochila.contenido[o["nombre"]] = 200
	var base: Vector3 = m.refugio
	var piezas: Array = load("res://datos/construcciones.gd").ORDEN
	c.entrar()
	c._usa_raton = false
	for pieza in piezas:
		c.indice_pieza = c.lista().find(pieza)
		var puesta := false
		var motivos := {}
		for r in range(3, 26):
			for k in 12:
				var q := base + Vector3(cos(k * TAU / 12.0), 0, sin(k * TAU / 12.0)) * r
				q = Vector3(floorf(q.x) + 0.5, 0, floorf(q.z) + 0.5)
				q.y = a.altura(q)
				m.jugador.global_position = q
				c._actualizar()
				if c.problema == "" and c.pieza_debajo == null and c.mueble_debajo == null and c.coche_debajo == null:
					puesta = true
					break
				motivos[c.problema] = motivos.get(c.problema, 0) + 1
			if puesta:
				break
		if not puesta:
			print("CONSTRUIR ", pieza, " NO: ", motivos)
			continue
		var donde: Vector2i = c.casilla
		var texto: String = str(c.datos_pieza()["nombre"])
		c.colocar()
		if c.datos_pieza().has("segundos"):
			for i in 1500:
				await process_frame
				if m.construccion_en(donde, 0.0) != null:
					break
			c.salir(); c.entrar(); c._usa_raton = false
		var p = m.construccion_en(donde, 0.0)
		if p == null:
			print("CONSTRUIR ", pieza, " NO aparece en ", donde)
			continue
		await a.cuadros(3)
		var accion := ""
		if p.is_in_group("interactuables") and p.has_method("texto_accion"):
			accion = p.texto_accion()
			if pieza in ["puerta", "lampara"]:
				p.usar(m)
		print("CONSTRUIR ", pieza, " ok (", texto, ") acción '", accion, "' altura ", snappedf(p.global_position.y - a.altura(p.global_position), 0.01))
	c.salir()
	for p in get_nodes_in_group("construcciones"):
		if p.pieza == "escotilla":
			m.bunker.cavar(p.casilla + Vector2i(1, 0))
			m.bunker.bajar(p)
			await a.cuadros(90)
			print("BUNKER abajo suelo_y=", m.jugador.suelo_y, " y=", m.jugador.global_position.y)
			m.bunker.subir(p)
			await a.cuadros(90)
			print("BUNKER arriba suelo_y=", m.jugador.suelo_y, " y=", snappedf(m.jugador.global_position.y, 0.01))
			break
