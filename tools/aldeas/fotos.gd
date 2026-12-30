extends SceneTree
## FOTOS de la gente de una aldea, tal como se ve en la partida (muñeco barato, con lo que lleva en la mano y su postura).
##   tools/capturas_luz/godot_quieto.sh --path . -s res://tools/aldeas/fotos.gd -- [nombre nombre ...]
##   … -- detalle [nombre ...]   primeros planos de hombro, axila y codo: quieto, andando y usando lo que lleva
## Quedan en _capturas_personajes/aldea_<nombre>_{frente,lado,espalda,cara}.png (el perro: duke) y aldea_todos.png

const RUTA_GESTOS := "res://scripts/3d/aldea_gestos.gd"
var carpeta := ProjectSettings.globalize_path("res://_capturas_personajes/")
var camara := Camera3D.new()
var mundo := Node3D.new()


func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	_armar.call_deferred()


func _armar() -> void:
	# (con load y no preload: los guiones usan los autoloads, que aquí aparecen después)
	var Personajes: GDScript = load("res://scripts/3d/personajes/personajes.gd")
	var Aldeas: GDScript = load("res://datos/aldeas.gd")
	DirAccess.make_dir_recursive_absolute(carpeta)
	root.add_child(mundo)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.64, 0.68)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	mundo.add_child(we)
	for l in [[Vector3(-38, 145, 0), 1.25, Color(1, 0.95, 0.88), true], [Vector3(-20, -60, 0), 0.35, Color(0.75, 0.85, 1), false]]:
		var s := DirectionalLight3D.new()
		s.rotation_degrees = l[0]
		s.light_energy = l[1]
		s.light_color = l[2]
		s.shadow_enabled = l[3]
		s.directional_shadow_max_distance = 12.0
		mundo.add_child(s)
	var suelo := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(60, 60)
	suelo.mesh = plano
	var ms := StandardMaterial3D.new()
	ms.albedo_color = Color(0.45, 0.45, 0.43)
	suelo.material_override = ms
	mundo.add_child(suelo)
	mundo.add_child(camara)
	for n in root.find_children("*", "CanvasLayer", true, false):
		n.visible = false
	root.msaa_3d = Viewport.MSAA_4X
	var pedidos := OS.get_cmdline_user_args()
	var detalle := "detalle" in pedidos
	pedidos.erase("detalle")
	var gestos: GDScript = load(RUTA_GESTOS) if ResourceLoader.exists(RUTA_GESTOS) else null
	var gente: Array = []
	for p in Aldeas.gente():
		if not pedidos.is_empty() and not String(p["nombre"]).split(" ")[0].to_lower() in pedidos:
			continue
		var raiz := Node3D.new()
		mundo.add_child(raiz)
		var modelo := Node3D.new()
		raiz.add_child(modelo)
		modelo.scale = Vector3.ONE * float(p.get("escala", 1.0))
		var rig: Dictionary = Personajes.superviviente(modelo, p["receta"], 2)
		raiz.visible = false
		var lleva: Dictionary = gestos.equipar(modelo, rig, p) if gestos else {}
		gente.append({"p": p, "raiz": raiz, "modelo": modelo, "rig": rig, "lleva": lleva})
	for g in gente:
		g.raiz.visible = true
		var clave: String = String(g.p["nombre"]).split(" ")[0].to_lower()
		if detalle:
			await _detalle(gestos, g, clave)
			g.raiz.visible = false
			continue
		for i in 8:
			if gestos:
				_posar(gestos, g)
			await physics_frame
		for v in [["frente", 0.3], ["lado", -1.4], ["espalda", PI - 0.5], ["cara", 0.35]]:
			g.raiz.rotation.y = v[1]
			for i in 2:
				if gestos:
					_posar(gestos, g)
				await physics_frame
			var a: float = 1.62 * g.modelo.scale.y
			if v[0] == "cara":
				await _foto("aldea_%s_cara" % clave, Vector3(0, a + 0.05, -5.0), Vector3(0, a - 0.05, 0), 9.5)
			else:
				await _foto("aldea_%s_%s" % [clave, v[0]], Vector3(0, 1.35, -6.4), Vector3(0, 1.0, 0), 22.5)
		g.raiz.visible = false
	if gente.size() > 1 and not detalle:
		for i in gente.size():
			var g: Dictionary = gente[i]
			g.raiz.visible = true
			g.raiz.position.x = ((gente.size() - 1) * 0.5 - i) * 1.15
			g.raiz.rotation.y = 0.15
		for i in 4:
			for g in gente:
				if gestos:
					_posar(gestos, g)
			await physics_frame
		await _foto("aldea_todos", Vector3(0, 1.5, -12.5), Vector3(0, 0.98, 0), 24)
	if pedidos.is_empty() or "duke" in pedidos:
		for g in gente:
			g.raiz.visible = false
		var perro: Node3D = load("res://scripts/3d/animales/modelo_animal.gd").new()
		mundo.add_child(perro)
		perro.preparar("perro_duke", 0, false, 1)
		perro.poner("sentado", 0.0)
		for i in 20:
			await physics_frame
		for v in [["frente", PI + 0.45], ["lado", PI / 2.0], ["espalda", -0.5]]:
			perro.rotation.y = v[1]
			await _foto("aldea_duke_" + v[0], Vector3(0, 0.75, -3.2), Vector3(0, 0.42, 0), 20)
	print("FOTOS LISTAS")
	quit()


## Una hoja por postura con seis vistas: aldea_det_<nombre>_<postura>.png
func _detalle(gestos: GDScript, g: Dictionary, clave: String) -> void:
	for postura: String in ["quieto", "andando", "usando"]:
		var hoja := Image.create_empty(1920, 1280, false, Image.FORMAT_RGB8)
		var vistas := [0.0, 0.8, 1.5, PI, -0.8, -1.5]
		for i in vistas.size():
			g.raiz.rotation.y = vistas[i]
			for j in 14:
				_posar(gestos, g, postura)
				await physics_frame
			var alto: float = 1.17 * g.modelo.scale.y
			camara.fov = 13.0 * g.modelo.scale.y
			camara.look_at_from_position(Vector3(0, alto + 0.25, -5.0), Vector3(0, alto, 0))
			for j in 3:
				await process_frame
			var f := root.get_texture().get_image()
			f.convert(Image.FORMAT_RGB8)
			var lado := f.get_height()
			f = f.get_region(Rect2i((f.get_width() - lado) / 2, 0, lado, lado))
			f.resize(640, 640, Image.INTERPOLATE_LANCZOS)
			hoja.blit_rect(f, Rect2i(0, 0, 640, 640), Vector2i(i % 3 * 640, i / 3 * 640))
		hoja.save_png(carpeta + "aldea_det_%s_%s.png" % [clave, postura])


func _posar(gestos: GDScript, g: Dictionary, postura := "quieto") -> void:
	if postura != "quieto":
		gestos.antes(g.rig, g.lleva)
		var paso := 0.42 if postura == "andando" else 0.0
		for l in ["izq", "der"]:
			var s := 1.0 if l == "izq" else -1.0
			g.rig["muslo_" + l].rotation.x = s * paso
			g.rig["hombro_" + l].rotation = Vector3(-s * paso * 0.8, 0, 0)
			g.rig["codo_" + l].rotation = Vector3(0.4, 0, 0)
		if postura == "usando" and not g.lleva.has("arma"):   # el puñetazo
			g.rig["hombro_der"].rotation.x = 1.9
		gestos.posar(g.modelo, g.rig, g.lleva, 0.6, 1.0 if postura == "usando" else 0.0)
		return
	if g.lleva["pose"] == "cruzados":  # (en la partida lo pide scripts/3d/aldeano_3d.gd)
		gestos.antes(g.rig, g.lleva)
		gestos.cruzar(g.modelo, g.rig, g.lleva, 0.6, 1.0)
	gestos.posar(g.modelo, g.rig, g.lleva, 0.6)


func _foto(nombre: String, desde: Vector3, mira: Vector3, fov: float) -> void:
	camara.fov = fov
	camara.look_at_from_position(desde, mira)
	for i in 4:
		await process_frame
	root.get_texture().get_image().save_png(carpeta + nombre + ".png")
