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
		v.abrir(false)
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


## Detrás de cada vehículo alto, con la cámara del juego.
func vehiculos() -> void:
	var n := 0
	for v in get_nodes_in_group("vehiculos"):
		var caja: AABB = m._caja_de(v)
		if caja.size.y < 1.7 or n >= 3:
			continue
		var lejos: Vector3 = v.global_position - Vector3(0, 0, 1) * (minf(caja.size.x, caja.size.z) / 2 + 1.1)
		lejos.y = a.altura(lejos)
		if not a.choca(lejos).is_empty():
			continue
		n += 1
		for modo in [false, true]:
			root.get_node("Fisica").activas["vehiculos_fantasma"] = modo
			m.jugador.global_position = lejos
			await create_timer(1.4).timeout
			await sacar("vehiculo_%d_%s" % [n, "si" if modo else "no"], 20)
		print("VEHICULO ", v.name, " alto=", caja.size.y, " tapan=", m._tapan.size())
