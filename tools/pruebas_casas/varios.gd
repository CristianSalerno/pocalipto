extends SceneTree
## Persianas de verdad (tres tirones y se entra), dormir (de día, con infectados cerca y de noche) y el baúl de los refugios de supervivientes: textos y efecto.
var a
var m: Node3D


func _initialize() -> void:
	await process_frame
	a = load("res://tools/pruebas_casas/ayuda.gd").new()
	await a.cargar(self)
	m = a.m
	for e in get_nodes_in_group("enemigos"):
		e.free()
	var s: Node = m.supervivencia
	m.reloj.minutos = 13.0 * 60.0
	m.dormir()
	print("DORMIR de día: hora ", m.reloj.hora())
	m.reloj.minutos = 23.0 * 60.0
	var dia: int = m.reloj.dia
	s.energia = 20.0
	m.dormir()
	print("DORMIR de noche: día ", dia, " -> ", m.reloj.dia, " hora ", m.reloj.hora(), " energía ", s.energia)
	for r in get_nodes_in_group("refugios"):
		m.jugador.global_position = r.global_position + Vector3(0, 0.2, 0.3)
		await a.cuadros(10)
		var caja = r._caja
		var antes: int = r.cosas_en_baul()
		print("REFUGIO ", r.dueno_nombre, " piezas ", r.piezas.size(), " baúl ", antes, " | ", caja.texto_accion())
		caja.usar(m)
		await a.cuadros(5)
		print("   quedan ", r.cosas_en_baul(), " | ", caja.texto_accion())
		caja.usar(m)
	await persianas()
	await camara_fria()
	muebles_de(11, "despacho", 1)
	print("FIN")
	quit()


## En las tiendas del mapa: tira de la persiana hasta que sube y mira si se cruza la puerta; luego la baja.
func persianas() -> void:
	var van := {}
	for e in a.casas.edificios:
		if van.has(e.nombre):
			continue
		van[e.nombre] = true
		await a.montar(e)
		var v = m.modulo("tiendas")._persiana_de(e)
		if v == null:
			continue
		m.modulo("tiendas")._poner_persiana(v, 0.0)
		m.modulo("tiendas")._trabar(v, true, e)
		m.modulo("tiendas")._datos(v)["abierta"] = false
		var p: Vector3 = v.global_position
		p.y = a.altura(p + Vector3(0, 0.5, 0))
		m.jugador.global_position = p + v.global_basis.z.normalized() * 1.4
		await a.cuadros(10)
		var pasos := []
		for i in 3:
			pasos.append([v.texto_accion(), a.choca(p).size()])
			v.usar(m)
			await create_timer(0.6).timeout
		await create_timer(2.0).timeout
		for q in e.puertas:
			if q.global_position.distance_to(v.global_position) < 1.6 and not q.abierta and not q.rota:
				q.usar(m)
		await create_timer(1.0).timeout
		print("PERSIANA ", e.nombre, " ", pasos, " después: ", v.texto_accion(), " choca ", a.quien(p), " en ", e.a_local(p))
		v.usar(m)
		await create_timer(1.2).timeout
		print("   bajada: ", v.texto_accion(), " choca ", a.quien(p))


## La cámara fría del supermercado: cuatro golpes a la palanca, se entra, se cierra y se vuelve a abrir.
func camara_fria() -> void:
	for e in a.casas.edificios:
		if e.nombre != "supermercado" and not String(e.name).contains("supermercado"):
			continue
		await a.montar(e)
		var tiendas: Node = m.modulo("tiendas")
		for v in tiendas._de_vivo:
			if not is_instance_valid(v) or v.id != "camara_puerta" or tiendas._de_vivo[v] != e:
				continue
			var p: Vector3 = v.global_position
			p.y = a.altura(p + Vector3(0, 0.5, 0))
			m.jugador.global_position = p + v.global_basis.z.normalized() * 1.2
			await a.cuadros(10)
			var pasos := [[v.texto_accion(), a.choca(p).size()]]
			for i in 4:
				v.usar(m)
				await create_timer(0.7).timeout
			await create_timer(1.5).timeout
			pasos.append([v.texto_accion(), a.choca(p).size(), a.quien(p)])
			v.usar(m)
			await create_timer(1.5).timeout
			pasos.append([v.texto_accion(), a.choca(p).size()])
			print("CAMARA FRIA ", pasos)


## Lista los muebles de un cuarto con su sitio (para ver qué cierra el paso).
func muebles_de(indice: int, tipo: String, piso: int) -> void:
	var e: Node3D = a.casas.edificios[indice]
	for h in e.cuartos:
		if h["tipo"] != tipo or h["piso"] != piso:
			continue
		for q in a.casas.get_tree().get_nodes_in_group("muebles"):
			var l: Vector3 = e.a_local(q.global_position)
			if h["rect"].has_point(Vector2(l.x, l.z)) and int(round(l.y / 3.0)) == piso:
				print("MUEBLE ", q.get("id"), " ", l, " giro ", snappedf(q.global_rotation.y - e.global_rotation.y, 0.01))
