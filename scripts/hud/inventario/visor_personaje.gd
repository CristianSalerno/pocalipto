extends TextureRect
## EL PERSONAJE EN VIVO del inventario: el mismo muñeco que se ve en el mundo, con su ropa y sus armas, respirando.
## Se gira arrastrando (o Z / C, o la palanca derecha), la rueda acerca. Tiene su propio mundo 3D y solo se dibuja con
## la ventana abierta. El muñeco se rehace cuando cambia la receta (Ajustes.personaje), no cada vez que se abre.

const Encuadre := preload("res://scripts/menus/encuadre_personaje.gd")
const ModeloArma := preload("res://scripts/3d/armas/modelo_arma.gd")
const Armas := preload("res://datos/armas.gd")
const Maniqui := preload("res://scripts/hud/inventario/maniqui.gd")
const LEJOS := 2.12
const CERCA := 0.62

var ventana: CanvasLayer  # para soltarle cosas encima
var giro := 0.22
var alto := LEJOS
var mirando := 0.0  # sube o baja la cámara cuando está cerca

var _alto := LEJOS
var _giro := 0.22
var _vista: SubViewport
var _camara: Camera3D
var _raiz: Node3D
var _rig := {}
var _cadera_y := 0.0
var _huella := 0
var _t := 0.0
var _armas := {}     # clave -> modelo (se crean una vez)
var _mano := ""
var _espalda := []
var _girando := false


func _init() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_MOVE


func _ready() -> void:
	_vista = SubViewport.new()
	_vista.own_world_3d = true
	_vista.transparent_bg = true
	_vista.msaa_3d = Viewport.MSAA_4X
	_vista.size = Vector2i(64, 64)
	_vista.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vista)
	texture = _vista.get_texture()
	_camara = Camera3D.new()
	_camara.fov = Encuadre.FOV
	_camara.near = 0.02
	_vista.add_child(_camara)
	for l in [[Vector3(-0.62, 0.6, 0), Color(1, 0.94, 0.84), 1.35], [Vector3(-0.2, -1.0, 0), Color(0.66, 0.76, 1), 0.45],
			[Vector3(-0.45, PI - 0.7, 0), Color(1, 0.45, 0.25), 1.7], [Vector3(-0.5, PI + 0.8, 0), Color(0.55, 0.7, 1), 0.8]]:
		var luz := DirectionalLight3D.new()
		luz.rotation = l[0]
		luz.light_color = l[1]
		luz.light_energy = l[2]
		luz.shadow_enabled = l[2] == 1.35
		luz.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		luz.directional_shadow_max_distance = 9.0
		_vista.add_child(luz)
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.74, 0.68, 0.63)
	e.ambient_light_energy = 0.5
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 1.6
	var amb := WorldEnvironment.new()
	amb.environment = e
	_vista.add_child(amb)
	for d in [[0.52, 0.05, Color(0.2, 0.15, 0.115), -0.025], [0.58, 0.05, Color(0.42, 0.09, 0.06), -0.075]]:   # la tarima
		var disco := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = d[0]
		c.bottom_radius = d[0] + 0.015
		c.height = d[1]
		c.radial_segments = 64
		var m := StandardMaterial3D.new()
		m.albedo_color = d[2]
		m.roughness = 0.85
		c.material = m
		disco.mesh = c
		disco.position.y = d[3]
		_vista.add_child(disco)
	_raiz = Node3D.new()
	_raiz.set_script(Maniqui)
	_vista.add_child(_raiz)
	resized.connect(_medir)
	set_process(false)
	_raiz.process_mode = Node.PROCESS_MODE_DISABLED
	rehacer()


func mostrar(si: bool) -> void:
	set_process(si)
	_raiz.process_mode = Node.PROCESS_MODE_INHERIT if si else Node.PROCESS_MODE_DISABLED
	_vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS if si else SubViewport.UPDATE_DISABLED
	if si:
		_medir()
		rehacer()
		giro = 0.22
		_giro = -0.5   # al abrir, se da vuelta hacia ti
		alto = LEJOS
		mirando = 0.0
		_animar(0.0)


func _medir() -> void:
	var s: Vector2 = size * get_viewport().get_screen_transform().get_scale()
	_vista.size = Vector2i(clampi(int(s.x), 64, 2400), clampi(int(s.y), 64, 2400))


## Rehace el muñeco si la ropa o la cara cambiaron.
func rehacer() -> void:
	var huella := hash(Ajustes.personaje)
	if huella == _huella and not _rig.is_empty():
		return
	_huella = huella
	for clave in _armas:
		var n: Node3D = _armas[clave]
		if n.get_parent():
			n.get_parent().remove_child(n)
	for h in _raiz.get_children():
		_raiz.remove_child(h)
		h.queue_free()
	_rig = Personajes.jugador(_raiz, Ajustes.personaje, 1)
	_cadera_y = _rig["cadera"].position.y
	if not _rig.has("mano_izq"):   # el armazón solo trae el enganche de la derecha
		var mano: Node3D = _rig["mano_der"].duplicate()
		_rig["codo_izq"].add_child(mano)
		mano.position.x = -mano.position.x
		_rig["mano_izq"] = mano
	_poner_modelos()


## Qué lleva en la mano y qué cuelga a la espalda (claves de datos/armas.gd; "p" es la pala).
func armas(en_mano: String, a_la_espalda: Array) -> void:
	if en_mano == _mano and a_la_espalda == _espalda:
		return
	_mano = en_mano
	_espalda = a_la_espalda.duplicate()
	_poner_modelos()


func _modelo(clave: String) -> Node3D:
	if not _armas.has(clave):
		var n: Node3D
		if ResourceLoader.exists("res://assets/armas/%s.glb" % clave):
			n = ModeloArma.crear(clave, 1, true)
		elif clave == "p" and ResourceLoader.exists("res://assets/armas/zapador.glb"):
			n = ModeloArma.crear("zapador", 1, true)
		else:
			n = Node3D.new()
		_armas[clave] = n
	return _armas[clave]


func _poner_modelos() -> void:
	for clave in _armas:
		var n: Node3D = _armas[clave]
		if n.get_parent():
			n.get_parent().remove_child(n)
	_raiz.pose_arma = ""
	_raiz.pose_izq = ""
	var hd: Node = Personajes.con_manos(_raiz)
	if _mano != "":
		var fuego := Armas.es_fuego(_mano)
		_raiz.pose_arma = "pistola" if fuego else "pala"
		if _larga():
			_raiz.pose_izq = "apoyo" if fuego else "pala"
		var brazo: Node3D = hd.get("brazo_der") if hd else null
		var de: Node3D = brazo.agarre("pistola") if brazo and brazo.agarre("pistola") else _rig["mano_der"]
		de.add_child(_modelo(_mano))
	var i := 0
	for clave in _espalda:   # cruzadas a la espalda, asomando por los hombros
		var n := _modelo(clave)
		(_rig["pecho"] as Node3D).add_child(n)
		var lado := 1.0 if i == 0 else -1.0
		var va := Vector3(0.42 * lado, 0.9, 0.05).normalized()
		var x := Vector3(0, 0, 1)
		var z := -va
		n.basis = Basis(x, z.cross(x).normalized(), z).orthonormalized()
		n.position = Vector3(-0.08 * lado, 0.02, 0.27 + 0.05 * i)
		i += 1


func _larga() -> bool:
	return _mano != "" and _mano != "p" and Armas.dos_manos(_mano)


func _process(delta: float) -> void:
	_t += delta
	var palanca := Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
	if absf(palanca) > 0.25:
		giro += palanca * delta * 3.0
	var tecla := float(Input.is_physical_key_pressed(KEY_C)) - float(Input.is_physical_key_pressed(KEY_Z))
	giro += tecla * delta * 2.6
	var lupa := Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	if absf(lupa) > 0.35:
		alto = clampf(alto + lupa * delta * 1.6, CERCA, LEJOS)
	_animar(1.0 - exp(-delta * 11.0))


func _animar(k: float) -> void:
	_giro = lerpf(_giro, giro, k)
	_alto = lerpf(_alto, alto, k)
	if _rig.is_empty():
		return
	var respira := sin(_t * 1.7)
	var bal := sin(_t * 0.55)
	_rig["tronco"].rotation = Vector3(0.015 - respira * 0.008, bal * 0.03, -bal * 0.02)
	_rig["pecho"].rotation = Vector3(-0.012 + respira * 0.018, 0, -bal * 0.01)
	_rig["cabeza"].rotation = Vector3(0.02 - respira * 0.006, sin(_t * 0.31) * 0.1, bal * 0.02)
	_rig["hombro_izq"].rotation = Vector3(-0.05 + respira * 0.02, 0, -0.10 - respira * 0.012)
	_rig["hombro_der"].rotation = Vector3(-0.05 + respira * 0.02, 0, 0.10 + respira * 0.012)
	_rig["codo_izq"].rotation = Vector3(0.16 + bal * 0.03, 0, 0)
	_rig["codo_der"].rotation = Vector3(0.16 - bal * 0.03, 0, 0)
	_rig["cadera"].position = Vector3(bal * 0.012, _cadera_y - 0.004 + respira * 0.002, 0)
	_rig["cadera"].rotation.z = bal * 0.015
	for m in ["muslo_izq", "muslo_der"]:
		if _rig.has(m):
			_rig[m].rotation.z = -bal * 0.029
	_raiz.rotation.y = PI + _giro
	_sostener(respira)
	# cuanto más cerca, más arriba mira (a la cara); arrastrando en vertical se recorre el resto
	var cerca := inverse_lerp(LEJOS, CERCA, _alto)
	var y := lerpf(0.93, 1.52, cerca) + mirando * cerca
	_camara.position = Vector3(0, y + 0.1, Encuadre.distancia(_alto))
	_camara.look_at(Vector3(0, y, 0))


## El arma en las manos: las largas cruzadas delante del cuerpo; las cortas, colgando junto a la pierna.
func _sostener(respira: float) -> void:
	if _mano == "" or not _armas.has(_mano):
		return
	var arma: Node3D = _armas[_mano]
	var base := _raiz.global_basis.orthonormalized()
	if _larga():
		var palma := Vector3(0.2, 0.98 + respira * 0.004, -0.46)
		var b := Basis.from_euler(Vector3(0.42, 0.95, 0.0) if Armas.es_fuego(_mano) else Vector3(0.1, 0.2, 0.75))
		_alcanzar(_rig["hombro_der"], _rig["codo_der"], _rig["mano_der"], palma)
		arma.global_basis = base * b
		var izq := arma.find_child("mano_izq", true, false) as Node3D
		var apoyo := arma.global_transform.affine_inverse() * izq.global_position if izq else Vector3(0, -0.15, 0)
		_alcanzar(_rig["hombro_izq"], _rig["codo_izq"], _rig["mano_izq"], palma + b * apoyo)
	elif Armas.es_fuego(_mano):
		# la corta, en alto junto al pecho, para que se vea
		_alcanzar(_rig["hombro_der"], _rig["codo_der"], _rig["mano_der"], Vector3(0.27, 1.12 + respira * 0.004, -0.42))
		arma.global_basis = base * Basis.from_euler(Vector3(0.85, 0.9, 0))
	else:
		_rig["hombro_der"].rotation = Vector3(0.12 + respira * 0.02, 0, 0.2)
		_rig["codo_der"].rotation = Vector3(0.62, 0, 0)
		arma.global_basis = base * Basis.from_euler(Vector3(-0.5, 0, -0.25))


## Dos huesos: lleva la mano a un punto del espacio del muñeco (como arsenal.gd).
func _alcanzar(hombro: Node3D, codo: Node3D, mano: Node3D, punto: Vector3) -> void:
	var padre := hombro.get_parent() as Node3D
	var meta: Vector3 = padre.global_transform.affine_inverse() * (_raiz.global_transform * punto) - hombro.position
	var a := codo.position.length()
	var b := mano.position.length()
	var largo := clampf(meta.length(), 0.12, a + b - 0.005)
	var dobla := PI - acos(clampf((a * a + b * b - largo * largo) / (2.0 * a * b), -1.0, 1.0))
	codo.rotation = Vector3(dobla, 0, 0)
	var va := (codo.position + Basis(Vector3.RIGHT, dobla) * mano.position).normalized()
	var previo := Basis.from_euler(Vector3(0.2, 0, 0))
	hombro.basis = Basis(Quaternion((previo * va).normalized(), meta.normalized())) * previo


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			_girando = e.pressed
			if e.double_click:
				giro = 0.22
				alto = LEJOS
				mirando = 0.0
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			alto = clampf(alto * (0.86 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.16), CERCA, LEJOS)
		accept_event()
	elif e is InputEventMouseMotion and _girando:
		giro += e.relative.x * 0.01
		mirando = clampf(mirando + e.relative.y * 0.003, -1.3, 0.15)


func _can_drop_data(_p: Vector2, d: Variant) -> bool:
	return ventana.vale_en_personaje(d)


func _drop_data(_p: Vector2, d: Variant) -> void:
	ventana.soltar_en_personaje(d)


func _exit_tree() -> void:
	for clave in _armas:   # las que no están colgadas no se liberan solas
		if _armas[clave].get_parent() == null:
			_armas[clave].queue_free()
