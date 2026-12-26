extends SceneTree
## LA CAMA QUE CONSTRUYES: mide como una de verdad, ocupa dos casillas, se guarda y se carga igual, no atraviesa muros
## y en un hueco de un metro queda el catre corto. Deja carpeta/cama.png (con el personaje al lado y un aliado dormido).
##   QUIETO_MAX=120 tools/capturas_luz/godot_quieto.sh --path . --fixed-fps 60 --resolution 960x600 \
##       -s res://tools/pruebas_casas/camas.gd -- carpeta
var a
var m: Node3D
var mal := 0


func mira(que: String, bien: bool) -> void:
	mal += 0 if bien else 1
	print("bien  " if bien else "MAL   ", que)


func _initialize() -> void:
	await process_frame
	a = load("res://tools/pruebas_casas/ayuda.gd").new()
	await a.cargar(self)
	m = a.m
	for e in get_nodes_in_group("enemigos"):
		e.queue_free()
	var claro: Vector3 = a.claro()
	m.jugador.global_position = claro + Vector3(0, 0, 2.5)
	await a.cuadros(60)
	for t in get_nodes_in_group("arboles"):
		if t.global_position.distance_to(claro) < 12.0:
			t.queue_free()
	await a.cuadros(3)
	var c := Vector2i(floori(claro.x), floori(claro.z))
	var p: Node3D = m.crear_construccion("cama", c, true, 0.0, 0.0, 0)
	await a.cuadros(3)
	mira("ocupa las dos casillas", m.construccion_en(c) == p and m.construccion_en(c + Vector2i(1, 0)) == p and m.construccion_en(c + Vector2i(2, 0)) == null)
	var caja: Vector3 = p.forma.shape.size
	mira("mide %.2f x %.2f m" % [caja.x, caja.z], caja.x > 1.85 and caja.z < 1.0)
	for i in 4:
		var q: Node3D = m.crear_construccion("cama", c + Vector2i(-6, -6 + i * 4), true, 0.0, 0.0, i)
		var hacia: Vector3 = q.global_basis * Vector3(1, 0, 0)
		var toca: Vector2i = q.PIES[i]
		mira("pies hacia %d" % i, Vector2(hacia.x, hacia.z).distance_to(Vector2(toca)) < 0.01)
		mira("   se guarda y se lee igual", q.forma_guardada() == i)
	# Una vieja (sin dirección) en un hueco cerrado por tres lados: sale por el libre
	var h := c + Vector2i(8, 0)
	for d in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		m.crear_construccion("hormigon", h + d, true)
	await a.cuadros(3)
	mira("se acomoda sola hacia el lado libre", m.pies_de_cama(h, 0.0) == 2)
	m.crear_construccion("hormigon", h + Vector2i(-1, 0), true)
	await a.cuadros(3)
	var corta: Node3D = m.crear_construccion("cama", h, true)
	mira("en un hueco de 1 m queda el catre", corta.pies == -1 and corta.forma.shape.size.x <= 1.0)
	mira("contra un muro no deja", m.motivo_pies_de_cama(c + Vector2i(6, 0), 0.0, 0) != "")
	# Modo construcción: la pieza fantasma
	m.jugador.global_position = claro + Vector3(0.5, 0, 6.5)
	await a.cuadros(5)
	m.construccion.indice_pieza = m.construccion.lista().find("cama")
	m.mochila.infinito = true
	m.construccion.entrar()
	await a.cuadros(3)
	m.construccion._actualizar()
	print("   modo construcción: casilla ", m.construccion.casilla, " pies ", m.construccion._pies, " problema «", m.construccion.problema, "»")
	m.construccion.salir()
	m.quitar_construccion(p)
	await a.cuadros(2)
	mira("al quitarla quedan libres las dos", m.construccion_en(c) == null and m.construccion_en(c + Vector2i(1, 0)) == null)
	# La foto
	p = m.crear_construccion("cama", c, true, 0.0, 0.0, 0)
	var otra: Node3D = m.crear_construccion("cama", c + Vector2i(0, -2), true, 0.0, 0.0, 0)
	m.jugador.global_position = claro + Vector3(0.6, 0, 1.6)
	var gente := get_nodes_in_group("supervivientes")
	if not gente.is_empty():
		var s = gente[0]
		s.cama = otra
		s.set_physics_process(false)
		s._tumbarse()
	for capa in root.find_children("*", "CanvasLayer", true, false):
		capa.visible = false
	for g in m.find_children("*", "MultiMeshInstance3D", true, false):
		g.visible = false
	await a.cuadros(20)
	var cam := Camera3D.new()
	m.add_child(cam)
	cam.fov = 45
	cam.global_position = claro + Vector3(3.6, 2.6, 3.6)
	cam.look_at(claro + Vector3(0.6, 0.4, -0.3))
	cam.make_current()
	await a.cuadros(3)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/cama.png")
	print("RESULTADO: ", "bien" if mal == 0 else "%d fallos" % mal)
	quit(mal)
