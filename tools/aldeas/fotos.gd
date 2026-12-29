extends SceneTree
## FOTOS de la gente de una aldea, tal como se ve en la partida (muñeco barato, con lo que lleva en la mano y su postura).
##   tools/capturas_luz/godot_quieto.sh --path . -s res://tools/aldeas/fotos.gd -- [nombre nombre ...]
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
	if gente.size() > 1:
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


func _posar(gestos: GDScript, g: Dictionary) -> void:
	if g.lleva["pose"] == "cruzados":  # (en la partida lo pide scripts/3d/aldeano_3d.gd)
		var accion: GDScript = load("res://scripts/3d/personajes/gestos_accion.gd")
		accion.antes(g.rig)
		accion._seguido(g.rig, "Idle_FoldArms_Loop", {"entra": 0.05, "parte": load("res://scripts/3d/personajes/gestos_clip.gd").SUPERIOR}, 0.05, 0.25)
	gestos.posar(g.modelo, g.rig, g.lleva, 0.6)


func _foto(nombre: String, desde: Vector3, mira: Vector3, fov: float) -> void:
	camara.fov = fov
	camara.look_at_from_position(desde, mira)
	for i in 4:
		await process_frame
	root.get_texture().get_image().save_png(carpeta + nombre + ".png")
