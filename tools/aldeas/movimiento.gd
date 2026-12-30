extends SceneTree
## LA ROPA EN MOVIMIENTO de la gente de una aldea (paso obligatorio de ALDEAS.md antes de enseñar fotos).
## Usa a la persona de verdad (su guion, sus animaciones y lo que lleva), no una postura inventada.
##   tools/capturas_luz/godot_quieto.sh --path . -s res://tools/aldeas/movimiento.gd -- <aldea> [nombre ...] [solo=caminar,correr]
## Quedan en _capturas_personajes/mov_<nombre>_<hoja>.png: cada columna es un momento y cada fila una vista
## (frente, un costado, espalda, el otro costado). Hojas: caminar, correr, gestos, pelea, suelo.
## Mirar en cada una: tela sobre brazos, manos o cuello; piel o ropa de abajo que asoma; piernas que atraviesan
## faldones; pelo y barba contra la ropa; prendas rígidas, estiradas o separadas del cuerpo.

const LADO := 480
const VISTAS := [0.0, 1.35, PI, -1.35]
## hoja -> momentos: [qué hace, velocidad, fotogramas hasta la foto (desde el momento anterior)]
const HOJAS := {
	"caminar": [["andar", 1.4, 70], ["andar", 1.4, 12], ["andar", 1.4, 12], ["andar", 1.4, 12]],
	"correr": [["andar", 4.5, 70], ["andar", 4.5, 6], ["andar", 4.5, 6], ["andar", 4.5, 6]],
	"gestos": [["quieto", 0.0, 90], ["hablar", 0.0, 60], ["hablar", 0.0, 50], ["saludo", 0.0, 20], ["susto", 0.0, 20], ["alegria", 0.0, 20]],
	"pelea": [["golpe", 0.0, 5], ["golpe_sigue", 0.0, 6], ["golpe_sigue", 0.0, 6], ["herido", 0.0, 6], ["herido_sigue", 0.0, 6], ["empujar", 0.0, 40]],
	"suelo": [["agachado", 0.0, 70], ["dormir", 0.0, 4], ["morir", 0.0, 12], ["morir_sigue", 0.0, 18], ["morir_sigue", 0.0, 90]],
}

var carpeta := ProjectSettings.globalize_path("res://_capturas_personajes/")
var camara := Camera3D.new()
var escena := Node3D.new()


func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	_todo.call_deferred()


func _todo() -> void:
	var Aldeas: GDScript = load("res://datos/aldeas.gd")
	DirAccess.make_dir_recursive_absolute(carpeta)
	_escenario()
	var aldea := ""
	var nombres: Array[String] = []
	var solo := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("solo="):
			solo = a.trim_prefix("solo=").split(",")
		elif aldea == "":
			aldea = a
		else:
			nombres.append(a.to_lower())
	var hechas := 0
	for p in Aldeas.gente():
		var clave: String = String(p["nombre"]).split(" ")[0].to_lower()
		if p["aldea"] != aldea or not (nombres.is_empty() or clave in nombres):
			continue
		for hoja: String in HOJAS:
			if solo.is_empty() or hoja in solo:
				await _hoja(p, clave, hoja)
				hechas += 1
	print("HOJAS LISTAS: ", hechas)
	quit(0 if hechas > 0 else 1)


func _escenario() -> void:
	root.add_child(escena)
	current_scene = escena
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.64, 0.68)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	escena.add_child(we)
	for l in [[Vector3(-38, 145, 0), 1.1], [Vector3(-20, -60, 0), 0.4]]:
		var s := DirectionalLight3D.new()
		s.rotation_degrees = l[0]
		s.light_energy = l[1]
		escena.add_child(s)
	var suelo := StaticBody3D.new()
	suelo.collision_layer = 1
	var forma := CollisionShape3D.new()
	forma.shape = WorldBoundaryShape3D.new()
	suelo.add_child(forma)
	var malla := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(200, 200)
	malla.mesh = plano
	var ms := StandardMaterial3D.new()
	ms.albedo_color = Color(0.45, 0.45, 0.43)
	malla.material_override = ms
	suelo.add_child(malla)
	escena.add_child(suelo)
	escena.add_child(camara)
	camara.current = true
	for n in root.find_children("*", "CanvasLayer", true, false):
		n.visible = false
	root.msaa_3d = Viewport.MSAA_4X


func _hoja(p: Dictionary, clave: String, hoja: String) -> void:
	var s: CharacterBody3D = load(p["guion"]).new()
	s.nombre = p["nombre"]
	s.ropa = p["ropa"]
	s.pantalon = p["pantalon"]
	s.sin_gafas = not p["gafas"]
	s.frases = p["frases"]
	escena.add_child(s)
	s.set_physics_process(false)
	s.mirando = 0.0
	s.modelo.rotation.y = 0.0
	var momentos: Array = HOJAS[hoja]
	var foto := Image.create_empty(LADO * momentos.size(), LADO * VISTAS.size(), false, Image.FORMAT_RGB8)
	for c in momentos.size():
		await _hacer(s, momentos[c][0], momentos[c][1], momentos[c][2])
		var tumbado: bool = momentos[c][0] in ["dormir", "morir", "morir_sigue"]
		s.process_mode = Node.PROCESS_MODE_DISABLED  # (congelado mientras se le dan las vueltas)
		paused = true
		for f in VISTAS.size():
			var centro: Vector3 = _centro(s) if tumbado else s.global_position + Vector3.UP * 0.98 * s.modelo.scale.y
			var giro: float = VISTAS[f]
			var desde := Vector3(sin(giro) * 5.0, 3.6 if tumbado else 0.35, -cos(giro) * 5.0)
			camara.fov = 24.0 * s.modelo.scale.y
			camara.look_at_from_position(centro + desde, centro)
			for i in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			var alto := img.get_height()
			img = img.get_region(Rect2i((img.get_width() - alto) / 2, 0, alto, alto))
			img.resize(LADO, LADO, Image.INTERPOLATE_LANCZOS)
			foto.blit_rect(img, Rect2i(0, 0, LADO, LADO), Vector2i(c * LADO, f * LADO))
		paused = false
		s.process_mode = Node.PROCESS_MODE_INHERIT
	foto.save_png(carpeta + "mov_%s_%s.png" % [clave, hoja])
	s.queue_free()
	await process_frame


## Dónde está el cuerpo (el que cae se va de su sitio).
func _centro(s: Node3D) -> Vector3:
	var n: Node3D = s.rig["pecho"]
	var c: Node3D = s.rig["cadera"]
	return (n.global_position + c.global_position) * 0.5


func _hacer(s: CharacterBody3D, que: String, velocidad: float, cuantos: int) -> void:
	match que:
		"golpe":
			s._golpe = 0.35
		"herido":
			load("res://scripts/3d/personajes/gestos_accion.gd").golpeado(s.rig)
		"hablar":
			s.estado = "hablando"
		"agachado":
			s.estado = "construyendo"
		"dormir":
			s.estado = "dormir"
			load("res://scripts/3d/personajes/gestos_accion.gd").cortar(s.rig)
			s._postura_dormido()
		"morir":
			s.modelo.rotation = Vector3.ZERO
			s.modelo.position = Vector3.ZERO
			s.estado = "pasear"
			for i in 20:
				s._animar(0.0)
				await physics_frame
			s.Gestos.mostrar(s._lleva, false)  # (al caer lo suelta: aldeano_3d.gd)
			load("res://scripts/3d/caido.gd").poner(s, s.modelo, s.rig, hash(s.nombre), false).caer(1.0)
	for i in cuantos:
		if que in ["dormir", "morir", "morir_sigue"]:
			await physics_frame
			continue
		match que:   # (los gestos se renuevan para que no se acaben antes de la foto)
			"saludo", "susto", "alegria":
				s.estado = "pasear"
				s._saludo = 1.0 if que == "saludo" else 0.0
				s._susto = 1.0 if que == "susto" else 0.0
				s._alegria = 1.0 if que == "alegria" else 0.0
			"empujar":
				s._t_empuja = 0.3
		s.velocity = Vector3(0, 0, -velocidad)
		s.global_position += s.velocity / Engine.physics_ticks_per_second
		s._animar(velocidad)
		await physics_frame
