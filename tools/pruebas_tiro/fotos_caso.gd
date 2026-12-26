extends RefCounted
const Heridas := preload("res://scripts/3d/armas/heridas.gd")
const EfectosFisica := preload("res://scripts/3d/efectos_fisica.gd")
var arbol: SceneTree
var m: Node3D
var carpeta := ""
var con_hud := false


func cada() -> void:
	m.hud.visible = con_hud
	if m.ventana_inventario.abierta:
		m.ventana_inventario.visible = false
	if m.get("tutorial") and m.tutorial:
		m.tutorial.visible = false


func espera(c: int) -> void:
	for i in c:
		await arbol.process_frame


func foto(nombre: String, recorte := Rect2i()) -> void:
	await RenderingServer.frame_post_draw
	var im := arbol.root.get_texture().get_image()
	if recorte.size.x > 0:
		im = im.get_region(recorte)
	elif im.get_width() > 1280:
		im.resize(1280, 1280 * im.get_height() / im.get_width())
	im.save_jpg("%s/tiro_%s.jpg" % [carpeta, nombre], 0.88)
	print("FOTO ", nombre)


func todo(args: PackedStringArray) -> void:
	m = arbol.current_scene
	carpeta = args[0]
	m.reloj.minutos_por_segundo = 0.0
	m.clima.poner("despejado", 300)
	m.clima.fijo = true
	for v in ["fabrica", "zona_vertedero", "zona_cisterna", "zona_crater", "lugar_gasolinera", "lugar_granja", "lugar_pueblo"]:
		m.vinetas_vistas.append(v)
	for grupo in ["supervivientes", "enemigos"]:
		for x in arbol.get_nodes_in_group(grupo):
			x.queue_free()
	if m.raton_fp:
		m.raton_fp.set_process(false)
		m.raton_fp.set_process_input(false)
	m.cambiar_vista()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for s in args.slice(1):
		await call(s)
	print("FOTO FIN")
	arbol.quit()


func hora(h: float) -> void:
	m.reloj.minutos = h * 60.0


func arma(clave: String) -> void:
	if clave == "pistola":
		m.arsenal.guardar_arma(true)
		if not m.lleva_pistola:
			m.alternar_pistola()
	else:
		m.arsenal.equipar(clave, true)
	if m.disparos.arma.clave != clave:
		m.disparos.poner_arma(clave)
	await espera(50)
	m.disparos.arma.balas = int(m.disparos.arma.d["cargador"])
	m.disparos.arma.espera = 0.0


func mirar(p: Vector3) -> void:
	var h: Vector3 = p - m.camara.global_position
	m.jugador.mirando = atan2(-h.x, -h.z)
	m.jugador.modelo.rotation.y = m.jugador.mirando
	m.mirada_vertical = atan2(h.y, Vector2(h.x, h.z).length())


func rafaga(nombre: String) -> void:
	for clave in m.disparos.LAS_CUATRO:
		await arma(clave)
		m.disparos.gatillo()
		await foto("%s_%s_0" % [nombre, clave])
		await foto("%s_%s_1" % [nombre, clave])
		await espera(4)
		await foto("%s_%s_2" % [nombre, clave])
		await espera(60)


func en_casa() -> Node3D:
	var mejor: Node3D = null
	for l in arbol.get_nodes_in_group("luces"):
		if l.get("casillas") == null or l.casillas.size() < 9:
			continue
		if mejor == null or l.global_position.distance_to(m.jugador.global_position) < mejor.global_position.distance_to(m.jugador.global_position):
			mejor = l
	if mejor.encendida:
		mejor.alternar()
	var cs: Array = mejor.casillas.keys()
	var a: Vector2i = cs[0]
	var b: Vector2i = cs[0]
	for c in cs:
		for d in cs:
			if (c - d).length_squared() > (a - b).length_squared():
				a = c
				b = d
	m.jugador.global_position = Vector3(a.x + 0.5, m.jugador.global_position.y, a.y + 0.5)
	await espera(20)
	mirar(Vector3(b.x + 0.5, 1.4, b.y + 0.5))
	await espera(20)
	return mejor


func noche_dentro() -> void:
	hora(23)
	await en_casa()
	await foto("dentro_antes")
	await rafaga("dentro")


func afuera() -> void:
	var f: Node3D = null
	for x in arbol.get_nodes_in_group("farolas"):
		if f == null or x.global_position.distance_to(m.jugador.global_position) < f.global_position.distance_to(m.jugador.global_position):
			f = x
	m.jugador.global_position = Vector3(f.global_position.x + 9.0, 0, f.global_position.z + 1.5)
	m.jugador.mirando = PI / 2
	m.jugador.modelo.rotation.y = PI / 2
	m.mirada_vertical = -0.03
	await espera(40)


func noche_fuera() -> void:
	hora(23)
	await afuera()
	await foto("fuera_antes")
	await rafaga("fuera")


func dia() -> void:
	hora(13)
	await afuera()
	await rafaga("dia")


func vainas() -> void:
	hora(13)
	await en_casa()
	await arma("asalto")
	for i in 400:
		m.disparos.gatillo()
		await espera(1)
		if m.disparos.arma.balas <= 0:
			break
	await foto("vainas_humo")
	for clave in ["cerrojo", "doscanos"]:
		await arma(clave)
		for i in 900:
			if m.disparos.arma.recargando <= 0.0 and m.disparos.arma.balas > 0:
				m.disparos.gatillo()
			elif m.disparos.arma.balas <= 0 and m.disparos.arma.recargando <= 0.0 and m.disparos.arma.espera <= 0.0:
				break
			await espera(1)
		m.disparos.recargar()
		await espera(150)
	print("FOTO vainas en el suelo: ", m.disparos.efectos.casquillos.cuantas())
	var suma := Vector3.ZERO
	var cu := 0
	for t in m.disparos.efectos.casquillos._tipos.values():
		for v in t["vainas"]:
			if v["vida"] > 0:
				suma += v["pos"]
				cu += 1
	mirar(suma / maxi(cu, 1))
	m.arsenal.guardar_arma(true)
	await espera(20)
	m.lleva_pistola = false
	await espera(20)
	var fov: float = m.camara.fov
	await foto("vainas_suelo")
	var cam := Camera3D.new()
	m.add_child(cam)
	cam.global_position = suma / maxi(cu, 1) + Vector3(0.35, 0.45, 0.35)
	cam.look_at(suma / maxi(cu, 1))
	cam.fov = 45
	cam.current = true
	await espera(6)
	await foto("vainas_cerca")
	cam.queue_free()
	m.camara.current = true
	await espera(2)


## Un tiro a cada material: se fabrica el impacto en el sitio y se mira de cerca.
func impactos() -> void:
	hora(13)
	await afuera()
	await arma("pistola")
	var j: Vector3 = m.jugador.global_position
	var im = m.disparos.efectos.impactos
	var cam := Camera3D.new()
	m.add_child(cam)
	cam.fov = 40
	for tipo in ["tierra", "asfalto", "hormigon", "madera", "metal", "vidrio", "agua", "carne"]:
		var suelo: bool = tipo in ["tierra", "asfalto", "agua"]
		var p := j + Vector3(0, 0.02 if suelo else 1.2, -3.0)
		var normal := Vector3.UP if suelo else Vector3.BACK
		var pared: MeshInstance3D = null
		if not suelo:
			pared = MeshInstance3D.new()
			var caja := BoxMesh.new()
			caja.size = Vector3(1.6, 1.6, 0.1)
			pared.mesh = caja
			var mat := StandardMaterial3D.new()
			mat.albedo_color = {"hormigon": Color(0.55, 0.54, 0.5), "madera": Color(0.45, 0.3, 0.17), "metal": Color(0.35, 0.4, 0.42), "vidrio": Color(0.5, 0.62, 0.65), "carne": Color(0.35, 0.38, 0.28)}[tipo]
			pared.mesh.material = mat
			m.add_child(pared)
			pared.global_position = p - normal * 0.05
		else:
			p.y = MundoVivo.altura(p) + 0.01
		cam.global_position = p + Vector3(0.5, 0.45, 1.3)
		cam.look_at(p + Vector3.UP * 0.12)
		cam.current = true
		await espera(12)
		if tipo == "carne":
			im.carne(p + Vector3.BACK * 0.3, Vector3.FORWARD, "cabeza")
			im._marcar(p, normal, "sangre", 0.62, null, -1)
		else:
			im.dar(p, normal, true, tipo == "metal", null, -1, tipo)
		await espera(4)
		await foto("impacto_%s" % tipo)
		await espera(50)
		await foto("marca_%s" % tipo)
		if pared:
			pared.queue_free()
	cam.queue_free()
	m.camara.current = true


func marca() -> void:
	hora(13)
	await afuera()
	con_hud = true
	await arma("pistola")
	await espera(420)   # que se vaya el rótulo del día 1
	for caso in ["cuerpo", "cabeza", "matar_cuerpo"]:
		var j: Node3D = m.jugador
		var delante := Vector3(-sin(j.mirando), 0, -cos(j.mirando))
		var e = m.crear_enemigo(j.global_position + delante * 3.2)
		await espera(12)
		e.set_physics_process(false)
		if caso == "matar_cuerpo":
			e.salud = 10.0
		mirar(Heridas.centro_cabeza(e) if caso == "cabeza" else e.tronco.global_position)
		await espera(12)
		m.disparos.arma.espera = 0.0
		m.disparos.arma.calor = 0.0
		m.disparos.gatillo()
		e.set_physics_process(true)
		await espera(3)
		await foto("mira_%s" % caso)
		await espera(5)
		await foto("mira_%s_b" % caso)
		await espera(40)
		await foto("mira_%s_c" % caso)
		print("FOTO ultimo ", m.disparos.ultimo)
		e.queue_free()
	con_hud = false


## Un cargador entero contra una pared: de cadera y apuntando, en primera y en tercera persona, con la cruz encima.
func cargador() -> void:
	for clave in m.disparos.LAS_CUATRO:
		await call("cargador_" + clave)


func cargador_pistola() -> void:
	await _cargador("pistola")


func cargador_asalto() -> void:
	await _cargador("asalto")


func cargador_doscanos() -> void:
	await _cargador("doscanos")


func cargador_cerrojo() -> void:
	await _cargador("cerrojo")


func _cargador(clave: String) -> void:
	hora(13)
	con_hud = true
	var j: Node3D = m.jugador
	j.mirando = 0.0
	j.global_position = load("res://tools/pruebas_tiro/caso.gd").new()._llano(m)
	await espera(420)   # que se vaya el rótulo del día 1
	var pared := StaticBody3D.new()
	pared.collision_layer = 1
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(9, 5, 0.3)
	forma.shape = caja
	pared.add_child(forma)
	var malla := MeshInstance3D.new()
	malla.mesh = BoxMesh.new()
	malla.mesh.size = caja.size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.8, 0.78, 0.72)
	malla.mesh.material = mat
	pared.add_child(malla)
	m.add_child(pared)
	pared.global_position = j.global_position + Vector3(0, 2.0, -7.0)
	for fp in [true, false]:
		if m.primera_persona != fp:
			m.cambiar_vista()
		await arma(clave)
		for apunta in [false, true]:
			var nombre := "%s_%s_%s" % [clave, "1a" if fp else "3a", "mira" if apunta else "cadera"]
			m.arsenal.manejo.forzar_mira = apunta
			m.arsenal.muneco.forzar_mira = apunta
			j.mirando = 0.0
			j.modelo.rotation.y = 0.0
			m.mirada_vertical = 0.0
			pared.position.x = j.position.x + (1.0 if fp else -3.0) + (2.0 if apunta else 0.0)   # pared limpia cada vez (las marcas van con ella)
			pared.position.z = j.position.z - (7.0 if fp else 4.5)
			m.disparos.arma.recargando = 0.0
			m.disparos.arma.balas = int(m.disparos.arma.d["cargador"])
			await espera(60)
			await foto(nombre + "_0")
			var van := 0
			for i in 900:
				if m.disparos.arma.balas <= 0:
					break
				if m.disparos.arma.espera <= 0.0 and m.disparos.gatillo():
					van += 1
					if fp:   # la mano corrige la subida, como quien juega
						m.mirada_vertical = 0.0
					if van == 3 or clave == "doscanos" and van == 1:
						for k in 4:
							await espera(2)
							await foto("%s_tiro%d" % [nombre, k])
				await espera(1)
			await foto(nombre + "_1")
			await espera(45)
			await foto(nombre + "_2")
			print("FOTO tiros ", nombre, " ", van)
	pared.queue_free()
	m.arsenal.manejo.forzar_mira = false
	m.arsenal.muneco.forzar_mira = false
	m.cambiar_vista()
	con_hud = false
