extends SceneTree
## VITRINA PARA MIRAR: cuatro personajes al azar, como salen en el juego. Se abre con tools/personajes/mirar.sh
##   arrastrar = girar | rueda = acercar y alejar | botón derecho = mover la cámara | 1 a 4 = mirar a uno | 0 = todos
## Con "foto <modo> ..." saca fotos en _capturas_personajes/mirar_*.png y se cierra (para revisar sin abrir la ventana).

const SEPARACION := 1.35
var nodo: Node3D          # (atiende el ratón y los fotogramas)
var mundo := Node3D.new()
var camara := Camera3D.new()
var entorno := Environment.new()
var sol := DirectionalLight3D.new()
var relleno := DirectionalLight3D.new()
var gente: Array = []     # {raiz, rig, marcha, zancada}
var semilla := 1
var viendo := 0           # 0 infectados, 1 personas sanas, 2 todos tatuados
var de_noche := false
var andar := 1            # 0 quietos, 1 pasean, 2 persiguen
var giro := 0.0
var alto := 0.08
var lejos := 5.4
var centro := Vector3(0, 0.95, 0)
var _meta_lejos := 5.4
var _meta_centro := Vector3(0, 0.95, 0)
var _botones := {}


func _initialize() -> void:
	if "foto" in OS.get_cmdline_user_args():
		root.set_flag(Window.FLAG_NO_FOCUS, true)
	_armar.call_deferred()


func _armar() -> void:
	root.title = "Vitrina de personajes"
	for n in root.find_children("*", "CanvasLayer", true, false):
		n.visible = false
	root.add_child(mundo)
	entorno.background_mode = Environment.BG_COLOR
	entorno.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	entorno.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	entorno.ssao_enabled = true
	entorno.glow_enabled = true
	entorno.glow_intensity = 0.3
	entorno.glow_hdr_threshold = 1.6
	entorno.glow_bloom = 0.0
	var we := WorldEnvironment.new()
	we.environment = entorno
	mundo.add_child(we)
	sol.rotation_degrees = Vector3(-38, 145, 0)
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 14.0
	relleno.rotation_degrees = Vector3(-20, -60, 0)
	mundo.add_child(sol)
	mundo.add_child(relleno)
	var suelo := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(300, 300)
	suelo.mesh = plano
	var ms := StandardMaterial3D.new()
	ms.albedo_color = Color(0.36, 0.36, 0.34)
	ms.roughness = 0.95
	suelo.material_override = ms
	mundo.add_child(suelo)
	mundo.add_child(camara)
	camara.fov = 32
	camara.current = true
	root.msaa_3d = Viewport.MSAA_4X
	var codigo := GDScript.new()
	codigo.source_code = "extends Control\nvar v\nfunc _gui_input(e): v.raton(e)\nfunc _unhandled_key_input(e): v.tecla(e)\nfunc _process(d): v.paso(d)\n"
	codigo.reload()
	var c := Control.new()
	c.set_script(codigo)
	c.set("v", self)
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(c)
	_panel(c)
	semilla = randi() % 100000
	var args := OS.get_cmdline_user_args()
	if "foto" in args:
		await _fotos(args)
		return
	_poner()
	_luz()


func _panel(c: Control) -> void:
	var fila := HBoxContainer.new()
	fila.position = Vector2(16, 14)
	fila.add_theme_constant_override("separation", 10)
	c.add_child(fila)
	for b in [["otros", _otros], ["quien", _quien], ["luz", _cambiar_luz], ["andar", _cambiar_andar]]:
		var boton := Button.new()
		boton.focus_mode = Control.FOCUS_NONE
		boton.pressed.connect(b[1])
		boton.add_theme_font_size_override("font_size", 17)
		fila.add_child(boton)
		_botones[b[0]] = boton
	var ayuda := Label.new()
	ayuda.text = "Arrastrar: girar   ·   Rueda: acercar   ·   Botón derecho: mover   ·   1-4: mirar a uno   ·   0: todos"
	ayuda.add_theme_font_size_override("font_size", 14)
	ayuda.modulate.a = 0.75
	ayuda.position = Vector2(18, 56)
	c.add_child(ayuda)
	_textos()


func _textos() -> void:
	_botones["otros"].text = "Otros al azar"
	_botones["quien"].text = "Viendo: " + ["infectados (2 comunes, 2 radiactivos)", "personas sanas", "todos tatuados"][viendo]
	_botones["luz"].text = "Luz: " + ("noche" if de_noche else "día")
	_botones["andar"].text = "Movimiento: " + ["quietos", "pasean", "persiguen"][andar]


func _otros() -> void:
	semilla = randi() % 100000
	_poner()


func _quien() -> void:
	viendo = (viendo + 1) % 3
	_poner()


func _cambiar_luz() -> void:
	de_noche = not de_noche
	_luz()


func _cambiar_andar() -> void:
	andar = (andar + 1) % 3
	_textos()


func _luz() -> void:
	RenderingServer.global_shader_parameter_set("noche", 1.0 if de_noche else 0.0)
	entorno.background_color = Color(0.008, 0.011, 0.018) if de_noche else Color(0.62, 0.64, 0.68)
	entorno.ambient_light_color = Color(0.35, 0.45, 0.7) if de_noche else Color(0.75, 0.78, 0.85)
	entorno.ambient_light_energy = 0.05 if de_noche else 0.5
	sol.light_energy = 0.07 if de_noche else 1.25
	sol.light_color = Color(0.6, 0.72, 1.0) if de_noche else Color(1, 0.95, 0.88)
	relleno.light_energy = 0.0 if de_noche else 0.35
	_textos()


func _poner() -> void:
	for g in gente:
		g.raiz.queue_free()
	gente.clear()
	var personajes: GDScript = load("res://scripts/3d/personajes/personajes.gd")
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla
	for i in 4:
		var raiz := Node3D.new()
		raiz.position.x = (1.5 - i) * SEPARACION
		mundo.add_child(raiz)
		var s := rng.randi() & 0x7fffffff
		var radiactivo := i >= 2
		var rig: Dictionary
		var marcha = null
		if viendo == 0:
			rig = personajes.infectado(raiz, s, radiactivo)
			marcha = load("res://scripts/3d/personajes/marcha_infectado.gd").new(s)
			if radiactivo:   # como en enemigo_3d.gd: más grande, con brotes y un brazo enorme
				raiz.scale = Vector3(1.32, 1.3, 1.32)
				rig["hombro_der"].scale = Vector3(1.6, 1.15, 1.6)
				var brotes: GDScript = load("res://scripts/3d/personajes/brotes.gd")
				brotes.poner(rig, brotes.tipo_de(rig))
		else:
			rng.seed = s
			var receta: Dictionary = load("res://datos/personajes/receta.gd").azar(rng)
			if viendo == 2:
				var catalogo: GDScript = load("res://datos/personajes/catalogo.gd")
				receta["torso"] = "musculosa"
				receta["piernas"] = "short"
				receta["pies"] = "zapatillas"
				receta["tatuaje"] = catalogo.tatuajes()[1 + (semilla + i) % (catalogo.tatuajes().size() - 1)]
				receta["lugar_tatuaje"] = catalogo.OPCIONES["lugar_tatuaje"][(semilla * 3 + i) % 8][0]
			rig = personajes.superviviente(raiz, receta, 1)
			rng.seed = semilla + i + 1
		var z: RefCounted = load("res://scripts/3d/zancada.gd").new()
		z.medir(rig)
		z.ciclo = rng.randf()
		if marcha:
			z.arrastra = marcha.lado
			z.renguea = marcha.renguea
		gente.append({"raiz": raiz, "rig": rig, "marcha": marcha, "zancada": z})
	_textos()


func paso(delta: float) -> void:
	lejos = lerpf(lejos, _meta_lejos, 1.0 - exp(-10.0 * delta))
	centro = centro.lerp(_meta_centro, 1.0 - exp(-10.0 * delta))
	camara.position = centro + Vector3(-sin(giro) * cos(alto), sin(alto), -cos(giro) * cos(alto)) * lejos
	camara.position.y = maxf(camara.position.y, 0.08)
	camara.look_at(centro)
	var rapidez: float = [0.0, 0.9, 1.9][andar]
	for g in gente:
		if not g.marcha and andar == 0:
			continue
		var forma := "zombi" if g.marcha else "andar"
		g.zancada.animar(delta, rapidez * delta, rapidez, rapidez / 2.0, forma if rapidez > 0.1 else "parado", g.raiz)
		if g.marcha:
			g.marcha.aplicar(delta, g.rig, TAU * g.zancada.ciclo, clampf(rapidez, 0.0, 1.0), andar == 2)
		else:
			for i in 2:
				g.rig[["hombro_izq", "hombro_der"][i]].rotation.x = -cos(TAU * g.zancada.ciclo + PI * i) * 0.35 * g.zancada.amplitud


func raton(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		if e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			giro -= e.relative.x * 0.008
			alto = clampf(alto + e.relative.y * 0.006, -0.2, 1.4)
		elif e.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE):
			_meta_centro += (camara.basis.y * e.relative.y - camara.basis.x * e.relative.x) * lejos * 0.0009
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_meta_lejos = maxf(_meta_lejos * 0.92, 0.6)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_meta_lejos = minf(_meta_lejos * 1.08, 90.0)
	elif e is InputEventPanGesture:   # dos dedos en el trackpad
		_meta_lejos = clampf(_meta_lejos * (1.0 + e.delta.y * 0.03), 0.6, 90.0)
	elif e is InputEventMagnifyGesture:
		_meta_lejos = clampf(_meta_lejos / e.factor, 0.6, 90.0)


func tecla(e: InputEvent) -> void:
	if not e.pressed or e.echo:
		return
	var n: int = e.keycode - KEY_0
	if n == 0:
		mirar_a(-1)
	elif n >= 1 and n <= gente.size():
		mirar_a(n - 1)


func mirar_a(i: int) -> void:
	if i < 0:
		_meta_centro = Vector3(0, 0.95, 0)
		_meta_lejos = 5.4
	else:
		_meta_centro = gente[i].rig["cabeza"].global_position + Vector3(0, -0.05, 0)
		_meta_lejos = 1.6


func _fotos(args: PackedStringArray) -> void:
	semilla = int(args[1]) if args.size() > 1 else 5
	viendo = 2 if "tatuados" in args else (1 if "sanos" in args else 0)
	_poner()
	andar = 0
	_luz()
	await _foto("dia", 40)
	if viendo == 2:
		for i in 4:
			var lugar: String = gente[i].rig["personaje"].receta["lugar_tatuaje"]
			var hueso: String = {"antebrazo_izq": "codo_izq", "antebrazo_der": "codo_der", "hombro_izq": "hombro_izq", "hombro_der": "hombro_der",
				"pierna_izq": "rodilla_izq", "pierna_der": "rodilla_der"}.get(lugar, "cabeza")
			_meta_centro = gente[i].rig[hueso].global_position + Vector3(0, 0.05 if hueso == "cabeza" else -0.12, 0)
			_meta_lejos = 1.0
			giro = {"_izq": 1.1, "_der": -1.1}.get(lugar.right(4), -0.6 if lugar == "cachete" else 0.0)
			await _foto("tatuaje%d" % (i + 1), 50)
		quit()
		return
	for i in gente.size():
		mirar_a(i)
		await _foto("cara%d" % (i + 1), 50)
	giro = 0.0
	mirar_a(-1)
	andar = 1
	await _foto("pasean", 70)
	andar = 2
	giro = -0.9
	await _foto("persiguen", 60)
	giro = PI
	await _foto("espalda", 40)
	if viendo == 1:
		quit()
		return
	giro = 0.0
	de_noche = true
	_luz()
	await _foto("noche", 40)
	_meta_lejos = 35.0
	await _foto("noche_lejos", 90)
	quit()


func _foto(nombre: String, cuadros: int) -> void:
	for i in cuadros:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://_capturas_personajes/mirar_%s.png" % nombre))
