extends SceneTree
## FOTOS DE LOS CARTELES EN LA PARTIDA: carga el mundo de verdad y retrata cada cartel en su sitio.
## Uso: godot --path . --fixed-fps 60 -s tools/letras/fotos_partida.gd -- carpeta [CLAVE,CLAVE...]
## (Mientras carga no se dibuja nada: así tarda mucho menos.)

var mundo: Node
var cam: Camera3D


func _initialize() -> void:
	RenderingServer.render_loop_enabled = false
	var aj: Node = root.get_node("Ajustes")
	aj.mapa_aleatorio = OS.has_environment("POCALIPTO_SEMILLA")  # con POCALIPTO_SEMILLA y POCALIPTO_ALDEA se elige el mapa
	aj.intro = false
	aj.hora_inicio = 13
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	_todo.call_deferred()


func espera(n: int) -> void:
	for i in n:
		await process_frame


func _todo() -> void:
	var a := OS.get_cmdline_user_args()
	while mundo == null or mundo.get("jugador") == null or mundo.get("arsenal") == null:
		await espera(5)
		mundo = current_scene
	await espera(90)
	root.size = Vector2i(1280, 720)
	print("CARGADO a los %d s" % (Time.get_ticks_msec() / 1000))
	var hay := {}
	for m: Node in mundo.find_children("Rotulo*", "MeshInstance3D", true, false):
		if m.has_meta("rotulo"):
			var k: String = m.get_meta("rotulo")
			if not hay.has(k):
				hay[k] = []
			hay[k].append(m)
	print("CARTELES en el mundo: ", hay.keys().size(), " distintos: ", ", ".join(hay.keys().map(func(k): return "%s ×%d" % [k.replace("\n", " "), hay[k].size()])))
	mundo.hud.visible = false
	cam = Camera3D.new()
	cam.fov = 45
	mundo.add_child(cam)
	var quiero: PackedStringArray = a[1].split(",") if a.size() > 1 else PackedStringArray(hay.keys())
	print("FOTOS")
	for k in quiero:
		if not hay.has(k):
			print("FALTA ", k)
			continue
		var m: MeshInstance3D = hay[k][0]
		var ancho: float = m.mesh.get_aabb().size.x
		var frente := m.global_basis.z.normalized()
		cam.global_position = m.global_position + frente * (ancho * 1.1 + 4.0) + Vector3(0, 0.3, 0) + m.global_basis.x.normalized() * ancho * 0.35
		cam.look_at(m.global_position - Vector3(0, 0.5, 0))
		mundo.jugador.global_position = cam.global_position - frente * 1.0 + m.global_basis.x.normalized() * 6.0  # lo de lejos se esconde: hay que ir
		cam.make_current()
		await espera(80)
		cam.make_current()
		RenderingServer.render_loop_enabled = true
		await espera(3)
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image()
		im.save_jpg("%s/%s.jpg" % [a[0], k.validate_filename().replace("\n", " ")], 0.88)
		RenderingServer.render_loop_enabled = false
	print("FIN")
	quit()
