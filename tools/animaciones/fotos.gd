extends "res://tools/personajes/vitrina.gd"
## Tiras de fotos de los clips: una fila por clip y cuerpo, seis momentos por fila.
##   tools/capturas_luz/godot_quieto.sh --path . -s res://tools/animaciones/fotos.gd -- <carpeta> <foto>:<clip>[+opción]*,<clip>... ...
## opciones: sup (de la cintura para arriba), esp (espejo), miem (miembros), lado (de perfil)

const COLUMNAS := 6
var _gestos: GDScript


func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	_todo.call_deferred()


func _todo() -> void:
	_gestos = load("res://scripts/3d/personajes/gestos_clip.gd")
	var args := OS.get_cmdline_user_args()
	carpeta = args[0].trim_suffix("/") + "/"
	_escena()
	root.size = Vector2i(1500, 1400)
	camara.projection = Camera3D.PROJECTION_ORTHOGONAL
	camara.size = 9.2
	for g in args.slice(1):
		await _tira(g.get_slice(":", 0), g.get_slice(":", 1).split(","))
	print("TIRAS LISTAS")
	quit()


func _escena() -> void:
	DirAccess.make_dir_recursive_absolute(carpeta)
	root.add_child(mundo)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.64, 0.68)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	mundo.add_child(we)
	var s := DirectionalLight3D.new()
	s.rotation_degrees = Vector3(-38, 145, 0)
	mundo.add_child(s)
	mundo.add_child(camara)
	for n in root.find_children("*", "CanvasLayer", true, false):
		n.visible = false
	root.msaa_3d = Viewport.MSAA_4X
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.4, 0.42, 0.38)
	for f in 4:
		var suelo := MeshInstance3D.new()
		var caja := BoxMesh.new()
		caja.size = Vector3(12, 0.03, 1.6)
		suelo.mesh = caja
		suelo.material_override = m
		suelo.position = Vector3(0, -f * 2.25 - 0.015, 0)
		mundo.add_child(suelo)


func _tira(foto: String, clips: PackedStringArray) -> void:
	var fila := 0
	for c in clips:
		var partes := c.split("+")
		for cuerpo in ["flaco", "gordo"]:
			for i in COLUMNAS:
				var rig := _poner({"cuerpo": cuerpo}, (2.5 - i) * 1.6, -1.35 if "lado" in partes else -0.75)
				rig.raiz.position.y = -fila * 2.25
				var g: RefCounted = _gestos.new(rig)
				var parte := 1 if "sup" in partes else (2 if "miem" in partes else 0)
				g.tocar(partes[0], {"parte": parte, "espejo": "esp" in partes})
				g.poner(g.dura(partes[0]) * i / (COLUMNAS - 1.0), 1.0)
			fila += 1
	await _frames(6)
	await _foto(foto, Vector3(0, -2.4, -12), Vector3(0, -2.6, 0), 40)
	for r in rigs:
		r.raiz.free()
	rigs.clear()


func _foto(nombre: String, desde: Vector3, mira: Vector3, _fov: float) -> void:
	camara.position = desde
	camara.look_at(mira)
	await _frames(4)
	root.get_texture().get_image().save_jpg(carpeta + nombre + ".jpg", 0.88)
