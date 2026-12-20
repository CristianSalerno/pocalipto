extends SceneTree
## VITRINA: pone en fila, en un claro del campo, todos los elementos nuevos de un lote (cada variante
## con su nombre encima) y saca una foto con una cámara propia. Necesita ventana (godot_quieto.sh).
##   tools/mundo_vivo/godot_quieto.sh --path . -s res://tools/mundo_vivo/vitrina.gd -- LOTE
## LOTE: lote2 (plantas), lote3 (árboles)... La foto sale en _capturas_mundo/vitrina_LOTE.png

var mundo: Node
var lote := "lote3"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 1:
		lote = args[0]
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
		mi.mesh = malla
		mi.position = p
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
	var ruta := ProjectSettings.globalize_path("res://_capturas_mundo/vitrina_%s.png" % lote)
	root.get_texture().get_image().save_png(ruta)
	print("vitrina: ", ruta)
	quit()
