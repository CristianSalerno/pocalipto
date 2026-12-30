extends RefCounted
## Las pruebas de probar.gd (aparte, porque un guion que arranca con -s todavía no conoce los autoloads).
var mal := 0
var arbol: SceneTree
const Estilo = preload("res://scripts/hud/estilo_papel.gd")
const Heridas := preload("res://scripts/3d/armas/heridas.gd")


func ok(bien: bool, texto: String) -> void:
	mal += 0 if bien else 1
	print("PRUEBA ", "bien  " if bien else "MAL   ", texto)


func cuadros(c: int) -> void:
	for i in c:
		await arbol.physics_frame


## Campo de tiro: quita los choques de alrededor (postes, cercas, coches, perros) para que el azar del mapa no decida.
func campo_libre(m: Node, centro: Vector3, menos: Array = []) -> void:
	for c in m.find_children("*", "CollisionObject3D", true, false):
		if c == m.jugador or c in menos or c is Area3D or c.is_in_group("enemigos") or c.is_in_group("campo_de_tiro"):
			continue
		if c.global_position.distance_to(centro) < 60.0:
			c.collision_layer = 0


## Infectado quieto (sin pensar) en un sitio, de pie salvo que se diga otra cosa.
func _infectado(m: Node, p: Vector3) -> Node3D:
	campo_libre(m, p, [m.coche_actual])
	var e = m.crear_enemigo(p)
	await cuadros(6)
	e.set_physics_process(false)
	e.set_process(false)
	return e


## Le tira a esa zona con las cuentas de verdad (rayo y zonas), sin dispersión.
func _tirar(m: Node, e: Node3D, zona: String, metros: float) -> void:
	var d = m.disparos
	var a: Vector3 = Heridas.centro_cabeza(e) if zona == "cabeza" else (e.tronco.global_position.lerp(e.cadera.global_position, 0.3) if zona == "cuerpo" else e.muslos[0].global_position.lerp(e.rodillas[0].global_position, 0.6))
	var lado: Vector3 = e.global_basis.z if e.estado != "caido" else Vector3(0.25, 0.9, 0.1).normalized()
	var desde := a + lado * metros
	d.ultimo = {}
	if d.arma.d.has("perdigones"):
		d._perdigonada(desde, -lado, desde)
	else:
		d._bala(desde, -lado, d.arma.d)
	if d.ultimo.get("zona", "") != zona:
		var toca: Dictionary = m.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(desde, a, 1 | 16, d._excluidos()))
		print("PRUEBA       en medio: ", toca.get("collider"), " a ", desde.distance_to(toca.get("position", desde)), " de ", metros, " · ", d.ultimo.get("pega"))


func todo() -> void:
	var m = arbol.current_scene
	var j = m.jugador
	var d = m.disparos
	for grupo in ["supervivientes", "enemigos"]:
		for x in arbol.get_nodes_in_group(grupo):
			x.queue_free()
	m.reloj.minutos_por_segundo = 0.0
	j.set_physics_process(false)
	await cuadros(3)
	var libre := _llano(m)
	print("PRUEBA fuente del HUD con ∞: ", Estilo.fuente(Estilo.FUENTE_HUD).has_char("∞".unicode_at(0)))
	for clave in d.LAS_CUATRO:
		ok(clave == "pistola" or m.mochila.cantidad(m.OBJETOS[clave]["nombre"]) == 1, "tiene %s" % clave)
	# --- zonas por arma
	for clave in d.LAS_CUATRO:
		d.poner_arma(clave)
		var fila := []
		for zona in ["cabeza", "cuerpo", "piernas"]:
			for metros in ([8.0, 25.0] if zona == "cabeza" else [8.0]):
				var e = await _infectado(m, libre)
				var tiros := 0
				var bien := true
				var cayo := 0
				while not d._murio(e) and tiros < 12:
					_tirar(m, e, zona, metros if clave != "doscanos" or metros < 9.0 else 12.0)
					tiros += 1
					# (un perdigón tirado a las piernas puede subir al cuerpo: cuenta la zona más grave)
					bien = bien and (d.ultimo.get("zona", "") == zona or clave == "doscanos" and zona == "piernas" and d.ultimo.get("zona", "") == "cuerpo")
					if cayo == 0 and e.estado == "caido":
						cayo = tiros
						if not d._murio(e):
							break
				fila.append("%s a %d m: %d tiros%s%s" % [zona, metros, tiros, "" if bien else " (ZONA %s)" % d.ultimo.get("zona", "ninguna"), " cae al %d" % cayo if cayo else ""])
				ok(bien and (zona != "cabeza" or tiros == 1), "%s · %s" % [clave, fila[-1]])
				e.free()
		var g = m.crear_enemigo(libre, true)
		await cuadros(4)
		g.set_physics_process(false)
		var t := 0
		while not d._murio(g) and t < 12:
			_tirar(m, g, "cabeza", 8.0)
			t += 1
		print("PRUEBA       %s · radiactivo a la cabeza: %d tiros" % [clave, t])
		g.free()
	# --- agachado y caído
	d.poner_arma("pistola")
	var c = await _infectado(m, libre)
	c.cadera.position.y *= 0.55
	c.tronco.rotation.x -= 0.6
	_tirar(m, c, "cabeza", 10.0)
	ok(d.ultimo.get("zona") == "cabeza" and d._murio(c), "agachado, a la cabeza: %s" % [d.ultimo.get("zona")])
	c.free()
	c = await _infectado(m, libre)
	c.caer(Vector3.ZERO, 0.0, false)
	c._con_heridas().empezar_caida(Vector3.FORWARD, 3.0, false)
	for i in 80:
		c.heridas.posar_caida(1.0 / 60.0)
	ok(Heridas.centro_cabeza(c).y - c.global_position.y < 0.6, "caído: la cabeza está a %.2f m del suelo" % (Heridas.centro_cabeza(c).y - c.global_position.y))
	_tirar(m, c, "cabeza", 6.0)
	ok(d.ultimo.get("zona") == "cabeza" and d._murio(c), "caído, a la cabeza: %s" % [d.ultimo.get("zona")])
	c.free()
	# --- trepado a un coche
	var coche = null
	for x in m.find_children("*", "Node3D", true, false):
		if x.has_method("hueco_para") and x.is_inside_tree():
			coche = x
			break
	if coche:
		m.coche_actual = coche
		c = await _infectado(m, coche.global_position + coche.global_basis.x * 1.9)
		for i in 400:
			if c.estado == "trepado":
				break
			c._intentar_trepar(0.2)
		c.set_physics_process(true)
		for i in 50:
			c.agarre = 1.0
			await arbol.physics_frame
		c.set_physics_process(false)
		m.coche_actual = null
		var trepaba: bool = c.estado == "trepado"
		if not trepaba:
			print("PRUEBA       no llegó a trepar (sitio del coche al azar): repetir")
		_tirar(m, c, "cabeza", 6.0)
		ok(trepaba and d.ultimo.get("zona") == "cabeza" and c.salud <= 0.0 and c.estado != "trepado", "trepado %s, a la cabeza: %s, queda %s" % [trepaba, d.ultimo.get("zona"), c.estado])
		c.queue_free()
	else:
		print("PRUEBA       sin coche para el trepado")
	# --- el Mosin atraviesa
	d.poner_arma("cerrojo")
	var uno = await _infectado(m, libre)
	var dos = await _infectado(m, libre - uno.global_basis.z * 1.6)
	_tirar(m, uno, "cuerpo", 8.0)
	ok(uno.salud < 100.0 and dos.salud < 100.0, "el Mosin atraviesa: quedan %.0f y %.0f" % [uno.salud, dos.salud])
	uno.free()
	dos.free()
	# --- cargador, recarga y vainas
	j.global_position = libre
	m.lleva_pistola = true
	for clave in d.LAS_CUATRO:
		d.poner_arma(clave)
		var cabe := int(d.arma.d["cargador"])
		d.arma.balas = cabe
		var antes: int = d.efectos.casquillos.cuantas()
		var salieron := 0
		var vueltas := 0
		while d.arma.balas > 0 and vueltas < 3000:
			vueltas += 1
			var habia: int = d.arma.balas
			d.gatillo()  # si llega un pelo antes, el clic queda guardado y sale en el cuadro que toca
			await arbol.process_frame
			salieron += maxi(habia - d.arma.balas, 0)
		await arbol.create_timer(1.6).timeout  # en segundos: sin ventana, 60 cuadros no alcanzan para el cerrojo
		d.arma.espera = 0.0
		var vacio: String = d.texto()
		d.gatillo()  # vacía: recarga sola
		var recarga: bool = d.arma.recargando > 0.0
		var t0 := Time.get_ticks_msec()
		vueltas = 0
		while d.arma.recargando > 0.0 and Time.get_ticks_msec() - t0 < 8000:
			vueltas += 1
			await arbol.process_frame
		var hay: int = d.efectos.casquillos.cuantas() - antes
		ok(salieron == cabe and recarga and d.arma.balas == cabe and hay == cabe, "%s: %d tiros, \"%s\", recarga sola %s, queda \"%s\", vainas %d" % [clave, salieron, vacio, recarga, d.texto(), hay])
	# --- ruido
	await _ruido(m, d, libre)
	print("PRUEBA FIN: %d mal" % mal)
	arbol.quit(1 if mal else 0)


func _ruido(m: Node, d: Node, p: Vector3) -> void:
	for clave in d.LAS_CUATRO:
		var radio := float(Armas.de(clave)["ruido"])
		var lejos := []
		for k in [0.15, 0.6, 1.6]:
			var a := randf() * TAU
			var e = m.crear_enemigo(p + Vector3(cos(a), 0, sin(a)) * radio * k)
			lejos.append(e)
		await cuadros(3)
		for e in lejos:
			e.estado = "deambular"
			e.mirando = randf() * TAU
		d.ruido_tiro.sonar(p, radio, 0)
		var oido := lejos.map(func(e): return snappedf(e._grunido_en, 0.01))
		var u = d.ruido_tiro.ultimo
		for i in 90:
			await arbol.physics_frame
		var est := lejos.map(func(e): return e.estado)
		ok(oido[0] >= 0.0 and oido[2] < 0.0, "%s: ruido %.0f m → %s, tardan %s s; al rato %s" % [clave, radio, u, oido, est])
		for e in lejos:
			e.free()


## Un sitio llano y sin nada cerca del jugador.
func _llano(m: Node) -> Vector3:
	var esp: PhysicsDirectSpaceState3D = m.get_world_3d().direct_space_state
	var caja := SphereShape3D.new()
	caja.radius = 5.0
	for i in 3000:
		if i == 1500:
			caja.radius = 2.5
		var p: Vector3 = m.jugador.global_position + Vector3(randf_range(-90, 90), 0, randf_range(-90, 90))
		p.y = MundoVivo.altura(p)
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = caja
		q.transform.origin = p + Vector3.UP * caja.radius
		q.exclude = [m.jugador.get_rid()]
		if esp.intersect_shape(q, 1).is_empty() and not SonidoVivo.bajo_techo(p) and absf(MundoVivo.altura(p + Vector3(0, 0, 8)) - p.y) < 0.4:
			return p
	print("PRUEBA sin sitio llano")
	return m.jugador.global_position
