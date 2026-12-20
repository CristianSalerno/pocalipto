extends SceneTree
## VITRINA: pone en fila, en un claro del campo, todos los elementos nuevos de un lote (cada variante
## con su nombre encima) y saca una foto con una cámara propia. Necesita ventana (godot_quieto.sh).
##   tools/mundo_vivo/godot_quieto.sh --path . -s res://tools/mundo_vivo/vitrina.gd -- LOTE
## LOTE: lote2 (plantas), lote3 (árboles)... La foto sale en _capturas_mundo/vitrina_LOTE.png

var mundo: Node
var lote := "lote3"
var sufijo := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 1:
		lote = args[0]
	# vista: "orilla" (sin elementos, solo mira una orilla de lago). Con "sin": apaga esa mejora.
	if args.size() >= 2:
		root.get_node("MundoVivo").activas[args[1]] = false
		sufijo = "_sin_" + args[1]
	var ajustes = root.get_node("Ajustes")
	ajustes.hora_inicio = 13
	ajustes.mapa_aleatorio = true
	OS.set_environment("POCALIPTO_SEMILLA", "4242")
	ajustes.intro = false
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	DisplayServer.window_set_size(Vector2i(1800, 900))
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	_armar.call_deferred()


func _esperar(seg: float) -> void:
	for i in int(seg * 60.0):
		await physics_frame


## [nombre, malla] de cada cosa del lote.
func _elementos() -> Array:
	var mg: Node = mundo.mundo_grande
	var Flora = load("res://scripts/3d/flora.gd")
	var lista := []
	match lote:
		"lote2":
			for k in mg.PLANTAS:
				var d: Array = mg.PLANTAS[k]
				lista.append([k, Flora.malla(d[0], d[1], d[2])])
		"lote3":
			for tipo in mg.ARBOLES:
				for v in mg.ARBOLES[tipo]:
					lista.append(["%s (%s)" % [tipo, v[0]], Flora.malla(v[0], v[1], 6.0)])
			lista.append(["tocon", mg._malla_tocon()])
		"lote4":
			for tipo in mg.PIEDRAS:
				for v in mg.PIEDRAS[tipo]:
					lista.append(["%s (%s)" % [tipo, v[0]], mg._piedra_gris(Flora.malla(v[0], v[1] * (4.0 if tipo == "chica" else 1.0), 999.0, 0.0), tipo != "escombro")])
			lista.append(["monton de tierra", mg._malla_monton()])
		"lote5":
			for k in mg.ORILLA:
				lista.append([k + (" (x3)" if k == "nenufar" else ""), Flora.malla(mg.ORILLA[k][0], mg.ORILLA[k][1] * (3.0 if k == "nenufar" else 1.0), 999.0, 0.0)])
			lista.append(["charco", mg._malla_charco()])
		"lote6":
			var am = mg.ambiente
			for k in am.MODELOS:
				var m: Array = am.MODELOS[k]
				lista.append([k, am._tenir(Flora.malla(m[0], m[1], 999.0, 0.0), m[2])])
			lista.append(["poste de luz", am.malla_poste()])
			var caja := BoxMesh.new()
			caja.size = Vector3(5.5, 3.5, 4.5)
			lista.append(["casa danada", caja, _poner_casa])
			var mancha := BoxMesh.new()
			mancha.size = Vector3(2.5, 0.01, 2.5)
			lista.append(["mancha de aceite", mancha, _poner_mancha])
		"lote7":
			var caja := BoxMesh.new()
			caja.size = Vector3(8.0, 3.0, 3.0)
			lista.append(["bandera rota en poste", caja, _poner_bandera])
			lista.append(["lona en barricada", caja, _poner_lona])
			lista.append(["trapo en cerca", caja, _poner_trapo])
			lista.append(["tendedero", caja, _poner_tendedero])
			lista.append(["humo (de lejos)", caja, _poner_humo])
		_:
			if mg.has_method("elementos_vitrina"):
				lista = mg.elementos_vitrina(lote)
	return lista


func _armar() -> void:
	await _esperar(2.0)
	mundo = current_scene
	mundo.depuracion.inmortal = true
	mundo.raton_fp.set_process(false)
	mundo.raton_fp.set_process_input(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for clave in load("res://datos/vinetas.gd").VINETAS:
		mundo.vinetas_vistas.append(clave)
	mundo.clima.poner("despejado", 900.0)
	mundo.reloj.minutos = 13 * 60.0
	mundo.reloj.minutos_por_segundo = 0.0
	for e in get_nodes_in_group("enemigos"):
		e.queue_free()
	await _esperar(6.0)
	# Un sitio llano y despejado: al lado del barrio, fuera de la carretera
	var mg: Node = mundo.mundo_grande
	var base: Vector3 = Vector3(mg.barrio.end.x + 12.0, 0, mg.barrio.position.y + 20.0)
	for radio in range(110, 1500, 30):
		var hallado := false
		for a in 24:
			var p: Vector3 = mg.centro + Vector3(cos(a * TAU / 24.0), 0, sin(a * TAU / 24.0)) * radio
			if mg.bioma(p.x, p.z) == "pradera" and not mg.en_carretera(p.x, p.z, 45.0) and not mg._reservado(p.x, p.z, 45.0):
				base = p
				hallado = true
				break
		if hallado:
			break
	if lote == "orilla":
		await _mirar_orilla(mg)
		return
	if lote == "carretera":
		await _mirar_carretera(mg)
		return
	var elementos := _elementos()
	var fila := Node3D.new()
	mundo.add_child(fila)
	# Fuera los árboles de los otros lotes, que tapan la foto
	if lote != "lote3":
		for mmi in mg.find_children("*", "MultiMeshInstance3D", true, false):
			if mmi.name.begins_with("Arbol") or mmi.name.begins_with("@"):
				mmi.visible = false
	# En cuadrícula: columnas de 6 m (o más si hay cosas anchas), filas de 7 m (de atrás hacia delante)
	var paso := 6.0
	for e in elementos:
		paso = maxf(paso, (e[1] as Mesh).get_aabb().size.x * 0.8 + 1.5)
	var columnas := ceili(sqrt(elementos.size() * 1.3))
	var filas := ceili(float(elementos.size()) / columnas)
	for i in elementos.size():
		var malla: Mesh = elementos[i][1]
		var p := base + Vector3((i % columnas) * paso, 0, (filas - 1 - i / columnas) * 7.0)
		p.y = mg.relieve.pisable(p.x, p.z) - 0.04
		var mi := MeshInstance3D.new()
		if elementos[i].size() > 2:
			elementos[i][2].call(fila, p)  # cosas armadas con varias piezas
			mi.visible = false
		mi.mesh = malla
		mi.position = p
		if malla.get_aabb().size.y < 0.05:
			mi.position.y += 0.1  # lo chato (charcos) por encima del pasto
		fila.add_child(mi)
		var letrero := Label3D.new()
		letrero.text = elementos[i][0]
		letrero.font_size = 48
		letrero.pixel_size = 0.02
		letrero.outline_size = 12
		letrero.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		letrero.no_depth_test = true
		letrero.position = p + Vector3(0, minf(malla.get_aabb().end.y, 6.0) + 0.5, 0)
		fila.add_child(letrero)
	for capa in mundo.find_children("*", "CanvasLayer", true, false):
		capa.visible = false
	mundo.jugador.global_position = base + Vector3(-30, 0, -30)  # que el jugador no salga en la foto
	var cam := Camera3D.new()
	mundo.add_child(cam)
	var ancho := (columnas - 1) * paso
	var hondo := (filas - 1) * 7.0
	var centro := base + Vector3(ancho / 2.0, mg.relieve.pisable(base.x, base.z) + 1.5, hondo / 2.0)
	cam.fov = 50.0
	cam.attributes = CameraAttributesPractical.new()  # sin desenfoque
	cam.global_position = centro + Vector3(0, ancho * 0.28 + 4.0, -(ancho * 0.55 + hondo * 0.5 + 3.0))
	cam.look_at(centro, Vector3.UP)
	cam.current = true
	await _esperar(3.0)
	await process_frame
	_guardar()


func _guardar() -> void:
	var ruta := ProjectSettings.globalize_path("res://_capturas_mundo/vitrina_%s%s.png" % [lote, sufijo])
	root.get_texture().get_image().save_png(ruta)
	print("vitrina: ", ruta)
	quit()


## Busca la orilla de lago más cercana al barrio y la mira desde arriba, de costado.
func _mirar_orilla(mg: Node) -> void:
	var punto := Vector3.ZERO
	for radio in range(130, 2000, 8):
		for a in 72:
			var p: Vector3 = mg.centro + Vector3(cos(a * TAU / 72.0), 0, sin(a * TAU / 72.0)) * radio
			if mg.bioma(p.x, p.z) == "lago":
				punto = p
				break
		if punto != Vector3.ZERO:
			break
	mundo.jugador.global_position = punto + Vector3(0, 0, 40)
	await _esperar(5.0)
	for mmi in mg.find_children("*", "MultiMeshInstance3D", true, false):
		if mmi.name.begins_with("Arbol") or mmi.name.begins_with("@"):
			mmi.visible = false
	for capa in mundo.find_children("*", "CanvasLayer", true, false):
		capa.visible = false
	var hacia: Vector3 = (punto - mg.centro).normalized()
	var cam := Camera3D.new()
	mundo.add_child(cam)
	cam.fov = 55.0
	cam.attributes = CameraAttributesPractical.new()
	cam.global_position = punto - hacia * 16.0 + Vector3(0, 9.0, 0) + hacia.cross(Vector3.UP) * 6.0
	cam.look_at(punto + hacia * 6.0, Vector3.UP)
	cam.current = true
	await _esperar(3.0)
	await process_frame
	_guardar()


## Mira una carretera a 260 m del barrio, desde la banquina, a lo largo.
func _mirar_carretera(mg: Node) -> void:
	var cz: float = mg.carreteras_x[0]
	var x: float = mg.barrio.end.x + 260.0
	var punto := Vector3(x, mg.relieve.pisable(x, cz), cz)
	mundo.jugador.global_position = punto + Vector3(0, 0, 30)
	await _esperar(5.0)
	for capa in mundo.find_children("*", "CanvasLayer", true, false):
		capa.visible = false
	var cam := Camera3D.new()
	mundo.add_child(cam)
	cam.fov = 60.0
	cam.attributes = CameraAttributesPractical.new()
	cam.global_position = punto + Vector3(-6, 5.5, 9)
	cam.look_at(punto + Vector3(45, 1.0, -2), Vector3.UP)
	cam.current = true
	await _esperar(3.0)
	await process_frame
	_guardar()


func _poner_casa(padre: Node3D, p: Vector3) -> void:
	mundo.mundo_grande.ambiente.casa(padre, p, PI, 7)


func _poner_mancha(padre: Node3D, p: Vector3) -> void:
	var dc := Decal.new()
	dc.texture_albedo = mundo.mundo_grande.ambiente.textura_mancha()
	dc.modulate = Color(0.05, 0.045, 0.04, 0.85)
	dc.size = Vector3(2.5, 1.2, 2.5)
	padre.add_child(dc)
	dc.global_position = p


# ---- lote 7: telas al viento (con las mismas funciones que usa ambiente.gd) y una columna de humo

func _telas(padre: Node3D, d: Dictionary) -> void:
	var am = mundo.mundo_grande.ambiente
	if not d["postes"].is_empty():
		padre.add_child(load("res://scripts/3d/flora.gd").copias(am.malla_poste(), d["postes"], true, 260.0))
	if not d["cables"].is_empty():
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = d["cables"]
		var malla := ArrayMesh.new()
		malla.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arr)
		var mi := MeshInstance3D.new()
		mi.mesh = malla
		padre.add_child(mi)
	padre.add_child(am._crear_telas(d["telas"]))


func _vacio() -> Dictionary:
	return {"postes": [], "cables": PackedVector3Array(), "telas": []}


func _poner_bandera(padre: Node3D, p: Vector3) -> void:
	var am = mundo.mundo_grande.ambiente
	var d := _vacio()
	var t := Transform3D(Basis(Vector3.UP, PI * 0.9), p)
	d["postes"].append(t.scaled_local(Vector3(1, 0.55, 1)))
	am._tela(d, t * Transform3D(Basis().scaled(Vector3(1.0, 0.65, 1)), Vector3(0.1, 3.4, 0)), 0, 1.0)
	_telas(padre, d)


func _poner_lona(padre: Node3D, p: Vector3) -> void:
	var am = mundo.mundo_grande.ambiente
	var base := Transform3D(Basis(Vector3.UP, PI), p)
	var bar := MeshInstance3D.new()
	var m: Array = am.MODELOS["barricada"]
	bar.mesh = load("res://scripts/3d/flora.gd").malla(m[0], m[1], 999.0, 0.0)
	bar.transform = base
	padre.add_child(bar)
	var d := _vacio()
	am._tela(d, base * Transform3D(Basis().scaled(Vector3(2.2, 1.3, 1)), Vector3(-1.3, 1.9, 0.66)), 1, 0.0)
	_telas(padre, d)


func _poner_trapo(padre: Node3D, p: Vector3) -> void:
	var am = mundo.mundo_grande.ambiente
	var t := Transform3D(Basis(Vector3.UP, PI), p)
	var cerca := MeshInstance3D.new()
	var m: Array = am.MODELOS["cerca"]
	cerca.mesh = load("res://scripts/3d/flora.gd").malla(m[0], m[1], 999.0, 0.0)
	cerca.transform = t
	padre.add_child(cerca)
	var d := _vacio()
	am._tela(d, t * Transform3D(Basis(Vector3.UP, 0.1).scaled(Vector3(0.65, 0.6, 1)), Vector3(-0.5, 1.05, 0.09)), 2, 0.0)
	_telas(padre, d)


func _poner_tendedero(padre: Node3D, p: Vector3) -> void:
	var am = mundo.mundo_grande.ambiente
	var d := _vacio()
	am._tendedero(d, Transform3D(Basis(Vector3.UP, PI / 2.0), p + Vector3(-2.5, 0, -3.6)), 5)
	_telas(padre, d)


func _poner_humo(padre: Node3D, p: Vector3) -> void:
	var h: GPUParticles3D = mundo.aire.humos[0].duplicate()
	h.visible = true
	h.emitting = true
	padre.add_child(h)
	h.global_position = p
	h.restart()
