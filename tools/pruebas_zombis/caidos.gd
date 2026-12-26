extends SceneTree
## LA CAÍDA, DESMEMBRAR Y DISPARAR A LOS ALIADOS. Deja en carpeta: caida_1.png (de espaldas), caida_2.png (de bruces) y
## trozos.png, y comprueba que las balas arrancan partes, que se guardan, y qué hace un aliado al que le disparas.
##   tools/capturas_luz/godot_quieto.sh --path . --fixed-fps 60 --resolution 960x600 \
##       -s res://tools/pruebas_zombis/caidos.gd -- carpeta
var a
var m: Node3D
var mal := 0
var cam: Camera3D
var dir := ""


func mira(que: String, bien: bool) -> void:
	mal += 0 if bien else 1
	print("bien  " if bien else "MAL   ", que)


func foto() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


func nuevo(p: Vector3, giro: float, semilla: int) -> Node3D:
	var e := CharacterBody3D.new()
	e.set_script(load("res://scripts/3d/enemigo_3d.gd"))
	e.mundo = m
	e.jugador = m.jugador
	e.semilla_aspecto = semilla
	e.position = p
	m.add_child(e)
	e.global_position.y = root.get_node("MundoVivo").altura(p)
	e.set_physics_process(false)
	e.modelo.rotation.y = giro
	return e


func _initialize() -> void:
	dir = OS.get_cmdline_user_args()[0]
	await process_frame
	a = load("res://tools/pruebas_casas/ayuda.gd").new()
	await a.cargar(self)
	m = a.m
	for e in get_nodes_in_group("enemigos"):
		e.queue_free()
	var claro: Vector3 = a.claro()
	m.jugador.global_position = claro + Vector3(0, 0, 6.0)
	await a.cuadros(60)
	for t in get_nodes_in_group("arboles"):
		if t.global_position.distance_to(claro) < 12.0:
			t.queue_free()
	for capa in root.find_children("*", "CanvasLayer", true, false):
		capa.visible = false
	for g in m.find_children("*", "MultiMeshInstance3D", true, false):
		g.visible = false
	cam = Camera3D.new()
	m.add_child(cam)
	cam.fov = 42
	cam.global_position = claro + Vector3(3.6, 1.7, 0.9)
	cam.look_at(claro + Vector3(0, 0.75, 0))
	# --- las dos caídas, cada 7 fotogramas
	var ultimo: Node3D
	for vez in 2:
		var e := nuevo(claro, 0.0, 40 + vez)
		await a.cuadros(8)
		e.caida_lado = 1.0 if vez == 0 else -1.0
		e.salud = 1.0
		e.recibir_golpe(50.0, claro + Vector3(0, 1, -4.0 if vez == 0 else 4.0))
		var tira := Image.create(480 * 4, 300 * 3, false, Image.FORMAT_RGBA8)
		for i in 12:
			cam.make_current()
			var f: Image = await foto()
			f.resize(480, 300)
			f.convert(Image.FORMAT_RGBA8)
			tira.blit_rect(f, Rect2i(0, 0, 480, 300), Vector2i(i % 4 * 480, i / 4 * 300))
			await a.cuadros(7)
		tira.save_png(dir + "/caida_%d.png" % (vez + 1))
		await a.cuadros(60)
		mira("caída %d: se queda quieta" % (vez + 1), not e.caido.is_processing())
		var medio: Vector3 = e.caido.rig["cadera"].global_position
		var antes := cam.global_transform
		cam.global_position = medio + Vector3(2.6, 0.25, 0.3)
		cam.look_at(medio)
		cam.make_current()
		(await foto()).save_png(dir + "/tumbado_%d.png" % (vez + 1))
		cam.global_transform = antes
		if vez == 0:
			for c in m.modulo("botin").cuerpos.duplicate():
				m.modulo("botin").retirar(c)
			e.visible = false
			await a.cuadros(3)
		ultimo = e
	# --- a balazos
	var pistola: Dictionary = load("res://datos/armas.gd").ARMAS["pistola"]
	var d: Node = m.disparos
	for hueso in ["Cabeza", "CodoIzq", "RodillaDer", "HombroDer"]:
		var tiros := 0
		while not ultimo.caido._quitados.has(hueso) and tiros < 4:
			var n: Node3D = ultimo.caido._nodo(hueso)
			var hasta: String = ultimo.caido.PARTES[hueso][0]
			var punta: Vector3 = ultimo.caido._nodo(hasta).global_position if hasta != "" else n.global_transform * (ultimo.caido.PUNTAS[hueso] as Vector3)
			var p: Vector3 = (n.global_position + punta) / 2.0
			var desde := p + Vector3(0.3, 2.0, 0.2)
			d._bala(desde, (p - desde).normalized(), pistola)
			tiros += 1
		mira("%s se suelta con %d tiros" % [hueso, tiros], tiros == 2)
	await a.cuadros(150)
	cam.global_position = claro + Vector3(1.6, 2.2, 1.9)
	cam.look_at(ultimo.caido.rig["tronco"].global_position)
	cam.make_current()
	(await foto()).save_png(dir + "/trozos.png")
	mira("los trozos se quedan quietos", not ultimo.caido.is_processing())
	mira("los cortes quedan en la ficha", ultimo.caido.ficha.get("cortes", []).size() == 4)
	var botin: Node = m.modulo("botin")
	var g: Dictionary = botin.guardar()
	for c in botin.cuerpos.duplicate():
		botin.retirar(c)
	await a.cuadros(200)
	botin.cargar(g)
	await a.cuadros(60)
	var vuelto := get_nodes_in_group("caidos")
	mira("al cargar vuelve sin esas partes", not g["cuerpos"].is_empty() and vuelto.size() == 1 and vuelto[0].cortes.size() == 4)
	# --- a los aliados
	var gente := get_nodes_in_group("supervivientes")
	var s = gente[0]
	s.global_position = claro + Vector3(-3, 0, 0)
	s.hacerse_aliado()
	s.confianza = 60
	var tiro := func(): d._bala(s.global_position + Vector3(0, 1.1, 5), Vector3(0, 0, -1), pistola)
	tiro.call()
	mira("la bala le da a un aliado (%s, salud %.0f)" % [d.ultimo["pega"], s.salud], d.ultimo["pega"] == "persona" and s.salud < 60.0)
	mira("la primera la perdona", s.aliado)
	s.salud = 100.0
	tiro.call()
	mira("a la segunda deja de ser aliado", not s.aliado and s.enfadado)
	s.salud = 10.0
	tiro.call()
	mira("se muere", s.muerto)
	await a.cuadros(120)
	mira("y cae al suelo", absf(absf(s.modelo.rotation.x) - PI / 2.0) < 0.5 or absf(s.modelo.global_basis.y.normalized().y) < 0.4)
	m.jugador.mirando = 0.0
	print("RESULTADO: ", "bien" if mal == 0 else "%d fallos" % mal)
	quit(mal)
