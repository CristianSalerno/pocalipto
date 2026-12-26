extends SceneTree
## Las acciones de verdad dentro de la partida: provoca cada una, comprueba que termina bien y, si hay ventana,
## deja una tira de 6 momentos por acción.   -- <carpeta> <si|no: interruptor gestos_clip> [acción,acción...]
##   con fotos: tools/capturas_luz/godot_quieto.sh --path . -s res://tools/animaciones/en_partida.gd -- <carpeta> si
##   sin ventana: tools/animaciones/correr.sh res://tools/animaciones/en_partida.gd -- - no

const CELDA := Vector2i(330, 330)
var m: Node3D
var j: Node3D
var camara := Camera3D.new()
var carpeta := "-"
var solo: PackedStringArray = []
var fallos := 0
var tiras: Array[Image] = []
var nombres: Array[String] = []
var sitio := Vector3.ZERO
var tablero: Node3D
var piso: MeshInstance3D  # se pone justo bajo los pies de quien sale en la foto (cada uno se apoya a su altura)


func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var a := OS.get_cmdline_user_args()
	carpeta = a[0]
	root.get_node("Fisica").activas["gestos_clip"] = a[1] == "si"
	if a.size() > 2:
		solo = a[2].split(",")
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.hora_inicio = 12
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	_guion.call_deferred()


## El juego apoya al jugador en el terreno de abajo: acá se lo deja sobre el tablero.
func _sujetar() -> void:
	j.global_position = sitio
	j.suelo_y = sitio.y - root.get_node("MundoVivo").altura(sitio)


func q(s: float) -> void:
	await create_timer(s).timeout


func ok(bien: bool, que: String) -> void:
	print("ok    " if bien else "FALLA ", que)
	if not bien:
		fallos += 1


func _guion() -> void:
	while current_scene == null or current_scene.get("jugador") == null or current_scene.get("movil") == null:
		await process_frame
	m = current_scene
	j = m.jugador
	m.depuracion.inmortal = true
	await q(4.0)
	print("vista en primera persona: ", m.primera_persona)
	if m.primera_persona:
		m.cambiar_vista()
	m.tope_enemigos = 0
	m.hud.visible = false
	for n in root.find_children("*", "CanvasLayer", true, false):
		n.visible = false
	m.add_child(camara)
	# Un claro aparte y vacío, lejos de todo
	sitio = j.global_position + Vector3(0, 40, 0)
	tablero = StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = Vector3(60, 1, 60)
	tablero.add_child(c)
	piso = MeshInstance3D.new()
	piso.mesh = BoxMesh.new()
	piso.mesh.size = Vector3(60, 1, 60)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.42, 0.44, 0.38)
	piso.material_override = mat
	tablero.add_child(piso)
	m.add_child(tablero)
	tablero.global_position = sitio - Vector3(0, 0.5, 0)
	physics_frame.connect(_sujetar)
	var luz := OmniLight3D.new()
	luz.omni_range = 14.0
	luz.light_energy = 1.6
	luz.omni_attenuation = 0.4
	luz.position = Vector3(2.0, 2.0, 0)
	camara.add_child(luz)
	await q(0.6)
	print("jugador a ", j.global_position - sitio, " modo ", j.modo)
	for f in ["zarpazo", "golpe", "muerte", "muerte2", "levanta", "gente_golpe", "gente_obra", "gente_rebusca", "gente_muere",
			"tala", "arregla", "fuego", "gesto", "come", "herido", "empuja", "nada", "remoto_salta", "remoto_rueda", "remoto_cae", "cae", "hundidos"]:
		if solo.is_empty() or f in solo:
			await call("_" + f)
	_guardar()
	print("EN PARTIDA: ", "BIEN" if fallos == 0 else "%d FALLOS" % fallos)
	quit(fallos)


## Seis momentos de ese cuerpo, repartidos en esos segundos.
func tira(nombre: String, quien: Node3D, segundos: float, giro := 2.5, alto := 0.95) -> void:
	var img := Image.create(CELDA.x * 6, CELDA.y, false, Image.FORMAT_RGB8)
	# (la gente y los tirados se apoyan en el terreno, que queda abajo: para la foto se los sube al tablero)
	var alla := Vector3(quien.global_position.x, sitio.y, quien.global_position.z)
	var sujeta := func():
		if is_instance_valid(quien):
			quien.global_position = alla
	if quien != j:
		process_frame.connect(sujeta)
	piso.global_position = alla - Vector3(0, 0.5, 0)
	for i in 6:
		if carpeta != "-" and is_instance_valid(quien):
			camara.projection = Camera3D.PROJECTION_ORTHOGONAL
			camara.size = 2.5
			var p := alla
			var hacia := Vector3(sin(giro), 0.35, cos(giro)) * 6.0
			camara.global_position = p + hacia + Vector3(0, alto, 0)
			camara.look_at(p + Vector3(0, alto, 0))
			camara.make_current()
			await RenderingServer.frame_post_draw
			var f := root.get_texture().get_image()
			var lado := mini(f.get_width(), f.get_height())
			f = f.get_region(Rect2i((f.get_width() - lado) / 2, (f.get_height() - lado) / 2, lado, lado))
			f.resize(CELDA.x, CELDA.y)
			f.convert(Image.FORMAT_RGB8)
			img.blit_rect(f, Rect2i(Vector2i.ZERO, CELDA), Vector2i(i * CELDA.x, 0))
		await q(segundos / 5.0)
	if quien != j:
		process_frame.disconnect(sujeta)
	tiras.append(img)
	nombres.append(nombre)


func _guardar() -> void:
	if carpeta == "-":
		return
	DirAccess.make_dir_recursive_absolute(carpeta)
	for n in range(0, tiras.size(), 5):
		var cuantas := mini(5, tiras.size() - n)
		var hoja := Image.create(CELDA.x * 6, CELDA.y * cuantas, false, Image.FORMAT_RGB8)
		for i in cuantas:
			hoja.blit_rect(tiras[n + i], Rect2i(Vector2i.ZERO, tiras[n + i].get_size()), Vector2i(0, i * CELDA.y))
		hoja.save_jpg("%s/partida_%d.jpg" % [carpeta, n / 5 + 1], 0.88)
		print("HOJA ", n / 5 + 1, ": ", ", ".join(nombres.slice(n, n + cuantas)))


func zombie(lejos := 9.0) -> Node3D:
	var e = m.crear_enemigo(sitio + Vector3(lejos, 0, 0))
	await q(0.5)
	return e


func quitar(e) -> void:
	if is_instance_valid(e):
		e.queue_free()


func de_pie(rig: Dictionary) -> bool:
	return rig["cadera"].position.y > rig["altura_cadera"] * 0.8 and rig["cadera"].basis.y.y > 0.9


func _zarpazo() -> void:
	var e = await zombie()
	e.set_physics_process(true)
	e._zarpazo()
	await tira("zarpazo", e, 0.8)
	await q(0.4)
	ok(de_pie(e._rig), "zarpazo: sigue de pie")
	quitar(e)


func _golpe() -> void:
	var e = await zombie()
	e.salud = 500.0
	e.recibir_golpe(10.0, sitio)
	await tira("golpe recibido", e, 0.6)
	await q(0.5)
	ok(de_pie(e._rig) and not e._rig.get("gestos_clip", null) or not e._rig["gestos_clip"].activo(), "golpe: termina")
	quitar(e)


func _muere(nombre: String) -> void:
	var e = await zombie()
	var modelo: Node3D = e.modelo
	var detras: Vector3 = Vector3(sin(modelo.rotation.y), 0, cos(modelo.rotation.y)) * 0.8
	e.morir()
	await tira(nombre, e, 2.2, 2.5, 0.5)
	await q(0.4)
	var centro: Vector3 = e._rig["cadera"].global_position - e.global_position if e._rig.has("gestos_clip") else detras
	print("  centro del cuerpo ", centro, " botín en ", detras)
	ok(Vector2(centro.x - detras.x, centro.z - detras.z).length() < 0.25, nombre + ": queda donde se busca el botín")
	quitar(e)


func _muerte() -> void:
	await _muere("zombie muere")


## Mata a varios y mide cuánto se entierra o flota cada parte del cuerpo ya quieto (de verdad: vértice a vértice).
func _hundidos() -> void:
	if not root.get_node("Fisica").on("gestos_clip"):
		return    # apagado no hay clip que medir
	for n in 5:
		var e = await zombie(4.0 + n)
		e.morir()
		await q(3.0)
		var g = e._rig["gestos_clip"]
		var bajo := mas_bajo_por_hueso(e._rig, e.global_position.y)
		var peor: float = bajo.values().min()
		print("  %s espejo %s  %s  altura sobre el tablero %.3f" % [g.nombre, g._op.get("espejo"), bajo, e.global_position.y - sitio.y])
		ok(peor > -0.12 and peor < 0.06, "tirado sobre el suelo (%.2f)" % peor)
		quitar(e)


func mas_bajo_por_hueso(rig: Dictionary, suelo: float) -> Dictionary:
	var cuerpo = rig["personaje"].cuerpo
	var v: PackedVector3Array = cuerpo.arreglos[Mesh.ARRAY_VERTEX]
	var h: PackedInt32Array = cuerpo.arreglos[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = cuerpo.arreglos[Mesh.ARRAY_WEIGHTS]
	var por := h.size() / v.size()
	var nodos: Array = rig["gestos_clip"]._n
	var claves: Array = ArmazonPersonaje.HUESOS
	var fuera := {}
	for i in v.size():
		var y := 0.0
		for k in por:
			if w[i * por + k] > 0.0:
				var b := h[i * por + k]
				y += w[i * por + k] * (nodos[b].global_transform * (v[i] - cuerpo.art[claves[b]])).y
		var c: String = claves[h[i * por]]
		fuera[c] = snappedf(minf(fuera.get(c, 9.0), y - suelo), 0.01)
	return fuera


func _muerte2() -> void:
	await _muere("zombie muere (otra)")


func _levanta() -> void:
	var e = await zombie()
	e.salud = 500.0
	e.aplicar_atropello(Vector3(5, 0, 0), 7.0, null)
	var t := 0.0
	while is_instance_valid(e) and e.estado == "caido" and not e._rig.has("gestos_alza") and t < 8.0:
		await physics_frame
		t += 1.0 / 60.0
	print("  empieza a levantarse a los ", t, " s; estado ", e.estado, " con clip ", e._rig.has("gestos_alza"))
	await tira("zombie se levanta", e, 1.2, 2.5, 0.6)
	await q(0.6)
	ok(e.estado != "caido" and de_pie(e._rig) and absf(e.modelo.basis.y.normalized().y - 1.0) < 0.1, "se levanta: de pie, " + e.estado)
	quitar(e)


func gente() -> Node3D:
	var r := RandomNumberGenerator.new()
	r.seed = 7
	for otro in get_nodes_in_group("supervivientes"):
		otro.free()   # (los nombres no se repiten: hay que dejar alguno libre)
	var s = m.crear_superviviente_campo(sitio + Vector3(-8, 0, 0), r)
	await q(0.6)
	s.global_position = sitio + Vector3(-8, 0, 0)
	return s


func _gente_golpe() -> void:
	var s = await gente()
	s._parpadeo_rojo()
	await tira("superviviente golpeado", s, 0.6)
	quitar(s)


func _gente_obra() -> void:
	var s = await gente()
	s.encargar_obra(s.global_position + Vector3(0, 0, 0.8), 4.0, func(): pass)
	await q(1.0)
	await tira("superviviente construye", s, 1.2)
	print("  estado ", s.estado)
	quitar(s)


func _gente_rebusca() -> void:
	var s = await gente()
	s.set_physics_process(false)
	s.estado = "rebuscar"
	s.velocity = Vector3.ZERO
	var anima := func(): s._animar(0.0)
	physics_frame.connect(anima)
	await q(0.8)
	await tira("superviviente rebusca", s, 2.0)
	s.estado = "mirar"
	await q(1.0)
	ok(de_pie(s.rig), "rebusca: se pone de pie")
	physics_frame.disconnect(anima)
	quitar(s)


func _gente_muere() -> void:
	var s = await gente()
	s._morir()
	await tira("superviviente muere", s, 2.2, 2.5, 0.5)
	quitar(s)


func tarea(titulo: String) -> Node3D:
	var o := Node3D.new()
	m.add_child(o)
	o.global_position = j.global_position + Vector3(0, 0, -1.2)
	m.empezar_tarea(o, titulo, 4.0, func(): pass)
	return o


func _tareas(titulo: String, nombre: String) -> void:
	j.velocity = Vector3.ZERO
	var o := tarea(titulo)
	await q(0.7)
	await tira(nombre, j, 1.2)
	ok(is_instance_valid(m.talando), nombre + ": la tarea sigue")
	m.talando = null
	await q(0.7)
	ok(de_pie(j._rig), nombre + ": vuelve a estar de pie")
	o.queue_free()


func _tala() -> void:
	await _tareas("CHOPPING TREE", "jugador tala")


func _arregla() -> void:
	await _tareas("REPAIRING THE BODYWORK", "jugador arregla")


func _fuego() -> void:
	await _tareas("PUTTING THE FIRE OUT", "jugador apaga fuego")


func _gesto() -> void:
	j.gesto_abajo = false
	j.gesto_mano = 0.9
	await tira("jugador toma algo", j, 1.2)
	await q(0.4)
	ok(de_pie(j._rig), "gesto: termina")
	j.gesto_abajo = true


func _come() -> void:
	m.modulos.llamar("al_consumir", ["a", {"verbo": "Eat"}])
	await tira("jugador come", j, 1.5)


func _herido() -> void:
	m.modulos.llamar("al_herir", [10.0])
	await tira("jugador herido", j, 0.6)


func _empuja() -> void:
	j.set("empuja_a", tablero)
	await q(0.3)
	print("  empuja_a ", j.empuja_a)
	await tira("jugador empuja", j, 1.0)
	j.empuja_a = null


func _nada() -> void:
	var f := func(): j._rig["gestos_nada"] = [Engine.get_physics_frames(), 1.0]
	physics_frame.connect(f)
	var tumba := func(): j.modelo.rotation.x = -1.2
	process_frame.connect(tumba)
	await q(0.6)
	await tira("jugador nada", j, 1.2)
	process_frame.disconnect(tumba)
	j.modelo.rotation.x = 0.0
	physics_frame.disconnect(f)
	await q(0.5)


var _r: Node3D
func remoto() -> Node3D:
	if _r == null:
		_r = CharacterBody3D.new() if load("res://scripts/3d/jugador_remoto.gd").get_instance_base_type() == "CharacterBody3D" else Node3D.new()
		_r.set_script(load("res://scripts/3d/jugador_remoto.gd"))
		if "mundo" in _r:
			_r.mundo = m
		m.add_child(_r)
		_r.global_position = sitio + Vector3(0, 0, 8)
		_r._destino = _r.global_position
		await q(0.6)
	return _r


func _remoto_salta() -> void:
	var r = await remoto()
	r.modo = "saltar"
	r._alto = 0.5
	await tira("otro jugador salta", r, 0.6)
	r.modo = "parado"
	r._alto = 0.0
	await q(0.5)
	ok(de_pie(r.rig), "salto ajeno: vuelve")


func _remoto_rueda() -> void:
	var r = await remoto()
	r.modo = "rodar"
	await tira("otro jugador rueda", r, 0.6)
	r.modo = "parado"
	await q(0.6)
	ok(de_pie(r.rig), "rodar ajeno: vuelve")


func _remoto_cae() -> void:
	var r = await remoto()
	r.muerto = true
	load("res://scripts/3d/personajes/gestos_accion.gd").morir(r, r.modelo, r.rig, false)
	await tira("otro jugador cae", r, 2.0, 2.5, 0.5)
	r.muerto = false
	await tira("otro jugador se levanta", r, 0.9, 2.5, 0.5)
	await q(0.5)
	ok(de_pie(r.rig), "ajeno: de pie otra vez")


func _cae() -> void:
	j.morir()
	await tira("jugador cae", j, 2.0, 2.5, 0.5)
	j.muerto = false
	j.create_tween().tween_property(j.modelo, "rotation:x", 0.0, 0.5)
	j.create_tween().tween_property(j.modelo, "position:y", 0.0, 0.5)
	await tira("jugador se levanta", j, 0.9, 2.5, 0.5)
	j.puede_moverse = true
	await q(0.5)
	ok(de_pie(j._rig), "jugador: de pie otra vez")
