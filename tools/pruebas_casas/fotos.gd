extends SceneTree
## Fotos de casas: gesto de la ventana, bombilla del ático, paredes que se ocultan y piezas puestas por ti.
## Uso: godot_quieto.sh --path . -s tools/pruebas_casas/fotos.gd -- carpeta [ventana,atico,paredes]
var a
var m: Node3D
var dir := ""


func _initialize() -> void:
	await process_frame
	a = load("res://tools/pruebas_casas/ayuda.gd").new()
	await a.cargar(self)
	m = a.m
	var arg := OS.get_cmdline_user_args()
	dir = arg[0]
	var que: PackedStringArray = (arg[1] if arg.size() > 1 else "ventana,atico,paredes").split(",")
	for e in get_nodes_in_group("enemigos"):
		e.queue_free()
	for q in que:
		await call(q)
	print("FIN")
	quit()


func sacar(nombre: String, n := 6) -> void:
	await a.cuadros(n)
	root.get_texture().get_image().save_png(dir + "/" + nombre + ".png")


func camara(ojo: Vector3, mira: Vector3, fov := 45.0) -> Camera3D:
	var c := Camera3D.new()
	m.add_child(c)
	c.fov = fov
	c.global_position = ojo
	c.look_at(mira)
	c.make_current()
	return c


func edificio(planta: String) -> Node3D:
	for e in a.casas.edificios:
		if e.nombre == planta:
			return e
	return null


func ventana() -> void:
	var e := edificio("dacha")
	await a.montar(e)
	for v in e.ventanas:
		if absf(v.global_position.y - e.global_position.y) > 1.5 or not v.trepable():
			continue
		var n: Vector3 = v.global_basis.z.normalized()
		var dentro: Vector3 = v.global_position + n * 0.8
		if e.dentro(dentro):
			n = -n
		var p: Vector3 = v.global_position + n * 0.9
		p.y = a.altura(p + Vector3(0, 0.5, 0))
		if not a.choca(p).is_empty():
			continue
		v.abrir(true)
		if a.ventanas.sitio_al_otro_lado(v, p) == Vector3.INF:
			continue
		m.jugador.global_position = p
		m.jugador.mirando = atan2(n.x, n.z)
		await a.cuadros(20)
		var eje: Vector3 = v.global_basis.x.normalized()
		var c := camara(v.global_position + n * 2.6 + eje * 2.2 + Vector3(0, 1.7, 0), v.global_position + Vector3(0, 0.9, 0))
		await sacar("ventana_0", 20)
		a.ventanas.usar(v)
		for i in 7:
			await create_timer(0.2).timeout
			await sacar("ventana_%d" % (i + 1), 1)
		await create_timer(0.8).timeout
		print("VENTANA dentro=", e.dentro(m.jugador.global_position), " modo=", m.jugador.modo)
		c.queue_free()
		await sacar("ventana_fin", 40)
		return


func atico() -> void:
	for planta in ["dacha", "casa_doble", "cabana"]:
		var e := edificio(planta)
		await a.montar(e)
		var luz: Node3D = e.alto._luz
		if luz == null:
			print("ATICO sin luz ", planta)
			continue
		var p := luz.global_position
		p.y = a.altura(p + Vector3(0, 0.0, 0))
		m.jugador.global_position = p + Vector3(0.7, 0.05, 0)
		await create_timer(1.2).timeout
		await sacar("atico_%s_juego" % planta, 30)
		print("ATICO ", planta, " sitio=", e.alto.sitio, " y=", snappedf(m.jugador.global_position.y - e.global_position.y, 0.01))
		var c := camara(luz.global_position + Vector3(2.0, 0.1, 0.5), luz.global_position + Vector3(0, 0.2, 0), 70.0)
		await sacar("atico_%s_cerca" % planta, 20)
		c.queue_free()


func paredes() -> void:
	for planta in ["casa_dos", "tienda"]:
		var e := edificio(planta)
		await a.montar(e)
		var h: Dictionary = a.habitaciones(e)[0].hab
		var r: Rect2 = h["rect"]
		var p := Vector3.INF
		for x in range(int(r.position.x), int(r.end.x)):
			for z in range(int(r.position.y), int(r.end.y)):
				var q: Vector3 = e.global_transform * Vector3(x + 0.5, 0.05, z + 0.5)
				if a.choca(q).is_empty():
					p = q
		m.jugador.global_position = p
		await create_timer(1.6).timeout
		await sacar("paredes_%s_dentro" % planta, 30)
		m.jugador.global_position = e.global_transform * Vector3(e.obra.ancho / 2.0, 0, -1.6)
		await create_timer(1.6).timeout
		await sacar("paredes_%s_detras" % planta, 30)
		m.jugador.global_position = e.global_transform * Vector3(e.obra.ancho / 2.0, 0, e.obra.fondo + 2.0)
		await create_timer(1.6).timeout
		await sacar("paredes_%s_delante" % planta, 30)


## Detrás de cada vehículo alto, con la cámara del juego. El tractor es bajo: no tiene que aclararse.
func vehiculos() -> void:
	var sitio: Vector3 = Vector3.INF
	for r in range(6, 60, 3):
		for k in 16:
			var q: Vector3 = m.refugio + Vector3(cos(k * TAU / 16.0), 0, sin(k * TAU / 16.0)) * r
			var libre := true
			for x in range(-6, 7, 2):
				for z in range(-4, 4, 2):
					var w: Vector3 = q + Vector3(x, 0, z)
					w.y = a.altura(w)
					libre = libre and a.choca(w).is_empty()
			if libre and sitio == Vector3.INF:
				sitio = q
	for modelo in ["bus", "ambulancia", "reparto", "blindado", "tractor"]:
		var v: Node3D = m.crear_coche(sitio, PI / 2, Vector2i(floori(sitio.x), floori(sitio.z)), false, "prueba_" + modelo, modelo)
		await a.cuadros(20)
		var caja: AABB = m._caja_de(v)
		var lejos: Vector3 = sitio - Vector3(0, 0, 1) * (minf(caja.size.x, caja.size.z) / 2 + 0.8)
		lejos.y = a.altura(lejos)
		for modo in [false, true]:
			root.get_node("Fisica").activas["vehiculos_fantasma"] = modo
			m.jugador.global_position = lejos
			await create_timer(1.4).timeout
			await sacar("vehiculo_%s_%s" % [modelo, "si" if modo else "no"], 20)
		print("VEHICULO ", modelo, " caja=", caja.size, " tapan=", m._tapan.size())
		v.queue_free()
		await a.cuadros(5)



## La puerta de calle de dos casas salvajes y el frente de los garajes, desde arriba y delante.
func entradas() -> void:
	for planta in ["cabana", "dacha_torre", "casa_dos", "garajes"]:
		var cuantas := 0
		for e in a.casas.edificios:
			if e.nombre != planta or cuantas >= 2:
				continue
			cuantas += 1
			await a.montar(e)
			for i in e.puertas.size():
				var d: Dictionary = e.obra.puertas[i]
				if not d["fuera"] or d["piso"] != 0:
					continue
				var q: Node3D = e.puertas[i]
				var n: Vector3 = q.global_basis.z.normalized()
				if e.dentro(q.global_position + n * 1.2):
					n = -n
				m.jugador.global_position = q.global_position + n * 1.6 + Vector3(0, 0.1, 0)
				await a.cuadros(20)
				var c := camara(q.global_position + n * 6.5 + Vector3(0, 5.0, 0), q.global_position + Vector3(0, 0.6, 0), 50.0)
				await sacar("entrada_%s_%d" % [planta, cuantas], 12)
				c.queue_free()
				break


## El baño de cada casa del barrio inicial, visto desde arriba: no puede estar en la sala.
func banos() -> void:
	var ci = m.modulo("hogar").casa_inicial
	var n := 0
	for ficha in ci.casas:
		if not ficha.has("bano"):
			print("BAÑO ", ficha["nodo"].name, " no tiene")
			continue
		var r: Rect2i = ficha["bano"]
		var letras := ""
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				letras += m._letra(x, y)
			letras += "/"
		print("BAÑO ", ficha["nodo"].name, " ", letras, " sala=", "S" in letras or "W" in letras)
		var medio := Vector3(r.position.x + r.size.x / 2.0, 0, r.position.y + r.size.y / 2.0)
		m.jugador.global_position = medio
		await a.cuadros(30)
		camara(medio + Vector3(0, 11, 4.5), medio)
		await sacar("bano_%d" % n, 20)
		n += 1
