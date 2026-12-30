extends Node3D
## LO QUE HACEN LOS LEGENDARIOS. Cada ordenador ve el efecto; el daño a los infectados, el clima y las zonas los
## decide quien manda (partida sola o anfitrión). El daño al jugador lo calcula cada uno para el suyo.
## Los materiales se crean una sola vez, al cargar.

const Zona = preload("res://scripts/3d/legendarios/zona_suelta.gd")
const TESLA_SEG := 40.0
const TESLA_RADIO := 9.0
const BAILE_SEG := 30.0
const BAILE_RADIO := 25.0
const BOMBA_RADIO := 60.0

var modulo: Node3D
var mundo: Node3D
var _rayo_mat := StandardMaterial3D.new()
var _bola_mat := StandardMaterial3D.new()
var _haz_mat := StandardMaterial3D.new()
var _humo_mat := StandardMaterial3D.new()
var _brasa_mat := StandardMaterial3D.new()
var _bola := SphereMesh.new()
var _tubo := CylinderMesh.new()
var _teslas := []  # {pos, resta, espera, malla, luz}
var _bailan := {}  # enemigo -> {resta, y, giro, fase, salud}


func configurar(el_modulo: Node3D) -> void:
	modulo = el_modulo
	mundo = modulo.mundo
	for m in [_rayo_mat, _bola_mat, _haz_mat]:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.disable_fog = true
	_rayo_mat.albedo_color = Color(0.65, 0.85, 1.0)
	_rayo_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_bola_mat.albedo_color = Color(1.0, 0.45, 0.2)
	_haz_mat.albedo_color = Color(1.0, 0.15, 0.1, 0.75)
	_haz_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_humo_mat.albedo_color = Color(0.3, 0.25, 0.22)
	_humo_mat.roughness = 1.0
	_humo_mat.emission_enabled = true
	_humo_mat.emission = Color(1.0, 0.35, 0.1)
	_humo_mat.emission_energy_multiplier = 0.06
	_brasa_mat.albedo_color = Color(0.5, 0.2, 0.08)
	_brasa_mat.emission_enabled = true
	_brasa_mat.emission = Color(1.0, 0.38, 0.08)
	_brasa_mat.emission_energy_multiplier = 1.2
	_bola.radius = 1.0
	_bola.height = 2.0
	_bola.radial_segments = 20
	_bola.rings = 10
	_tubo.top_radius = 1.0
	_tubo.bottom_radius = 1.0
	_tubo.height = 1.0
	_tubo.radial_segments = 10


func _manda() -> bool:
	return not Red.es_cliente()


func _malla(m: Mesh, mat: Material, pos: Vector3, escala: Vector3) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	n.global_position = pos
	n.scale = escala
	return n


func _sonar(nombre: String, pos: Vector3, vol := 1.0, tono := 1.0) -> void:
	mundo.efectos.sonar(nombre, pos, vol, tono)


func _distancia(p: Vector3) -> float:
	return mundo.jugador.global_position.distance_to(p)


func _infectados(pos: Vector3, radio: float) -> Array:
	return get_tree().get_nodes_in_group("enemigos").filter(func(e: Node3D) -> bool:
		return not e.get("muriendo") and e.global_position.distance_to(pos) < radio)


func hacer(nombre: String, pos: Vector3, datos: Dictionary) -> void:
	match nombre:
		"clima": _clima(pos, String(datos.get("clima", "despejado")))
		"tesla": _tesla(pos)
		"orbital": _orbital(pos)
		"baile": _baile(pos)
		"despierta": _despierta(int(datos.get("id", 0)))
		"te": _te(pos)
		"fuga": _zona(pos, "fuga", 8.0, 1.6, 60.0)
		"bomba": _bomba(pos)
		"humo": _humo(pos)


func _zona(pos: Vector3, tipo: String, radio: float, fuerza: float, seg := INF) -> Node3D:
	var z: Node3D = Zona.new()
	z.clase = tipo
	z.radio = radio
	z.fuerza = fuerza
	z.resta = seg
	add_child(z)
	z.global_position = pos
	return z


func _humo(pos: Vector3) -> void:
	for i in 3:
		mundo.efectos.polvo(pos + Vector3(0, 0.3 + i * 0.4, 0), 1.0, Color(0.12, 0.11, 0.1))
	mundo.efectos.chispas(pos + Vector3.UP * 0.5, Vector3.UP, 1.0)
	_sonar("mueble_resorte", pos, 1.0, 0.6)
	_sonar("golpe_seco", pos, 1.0, 0.8)


# ---------------------------------------------------------------- clima

func _clima(pos: Vector3, cual: String) -> void:
	_sonar("motor_explosion", pos, 1.0, 1.4)
	var b := _malla(_bola, _bola_mat, pos + Vector3.UP * 1.5, Vector3.ONE * 0.25)
	var t := b.create_tween()
	t.tween_property(b, "global_position:y", pos.y + 90.0, 2.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(func() -> void:
		mundo.efectos.sonar("motor_explosion", mundo.jugador.global_position + Vector3.UP * 12, 0.9, 0.5)
		mundo.camara_arriba.sacudir(0.4))
	t.tween_property(b, "scale", Vector3.ONE * 26.0, 0.35).set_ease(Tween.EASE_OUT)
	t.tween_property(b, "scale", Vector3.ONE * 0.01, 0.6)
	t.tween_callback(func() -> void:
		if _manda():
			mundo.clima.poner(cual, 360.0))
	t.tween_callback(b.queue_free)


# ---------------------------------------------------------------- bobina

func _tesla(pos: Vector3) -> void:
	var malla := _malla(ImmediateMesh.new(), _rayo_mat, pos + Vector3.UP * 0.9, Vector3.ONE)
	var luz := OmniLight3D.new()
	luz.light_color = Color(0.6, 0.8, 1.0)
	luz.omni_range = 14.0
	malla.add_child(luz)
	_teslas.append({"pos": pos, "resta": TESLA_SEG, "espera": 0.0, "dibujo": 0.0, "malla": malla, "luz": luz})


func _rayo(m: ImmediateMesh, hasta: Vector3) -> void:
	var antes := Vector3.ZERO
	var lado := hasta.cross(Vector3.UP).normalized() * 0.025
	for i in range(1, 8):
		var k := i / 7.0
		var p := hasta * k
		if i < 7:
			p += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.32
		for v in [antes - lado, antes + lado, p + lado, antes - lado, p + lado, p - lado]:
			m.surface_add_vertex(v)
		antes = p


func _seguir_teslas(delta: float) -> void:
	for b in _teslas.duplicate():
		b["resta"] -= delta
		b["espera"] -= delta
		b["dibujo"] -= delta
		if b["resta"] <= 0.0:
			b["malla"].queue_free()
			_teslas.erase(b)
			continue
		var golpea: bool = b["espera"] <= 0.0
		if b["dibujo"] > 0.0 and not golpea:
			continue
		b["dibujo"] = 0.06
		var cerca := _infectados(b["pos"], TESLA_RADIO)
		if golpea:
			b["espera"] = 0.5
			if not cerca.is_empty() or randf() < 0.3:
				_sonar("luz_chispazo_%d" % randi_range(1, 3), b["pos"] + Vector3.UP, 1.0, randf_range(0.8, 1.2))
			if _manda():
				for e in cerca:
					e.recibir_golpe(18.0, b["pos"])
		b["luz"].light_energy = randf_range(1.0, 4.0)
		var m: ImmediateMesh = b["malla"].mesh
		m.clear_surfaces()
		m.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for e in cerca.slice(0, 8):
			_rayo(m, e.global_position + Vector3.UP * 1.1 - b["malla"].global_position)
		for i in 2:
			var a := randf() * TAU
			_rayo(m, Vector3(cos(a), randf_range(-0.4, 0.6), sin(a)) * randf_range(0.7, 1.6))
		m.surface_end()


# ---------------------------------------------------------------- satélite

func _orbital(pos: Vector3) -> void:
	var haz := _malla(_tubo, _haz_mat, pos + Vector3.UP * 150.0, Vector3(0.05, 300.0, 0.05))
	var t := haz.create_tween()
	for i in 20:
		t.tween_callback(_sonar.bind("mueble_tecla", pos + Vector3.UP, 1.0, 1.0 + i * 0.05))
		t.tween_interval(1.0)
	t.tween_property(haz, "scale", Vector3(2.2, 300.0, 2.2), 0.15)
	for i in 5:
		t.tween_callback(_estalla.bind(pos, i))
		t.tween_interval(0.22)
	t.tween_property(haz, "scale", Vector3(0.01, 300.0, 0.01), 0.3)
	t.tween_callback(haz.queue_free)


func _estalla(pos: Vector3, i: int) -> void:
	var a := i * 2.4
	var p := pos + (Vector3(cos(a), 0, sin(a)) * 6.0 if i > 0 else Vector3.ZERO)
	p.y = MundoVivo.altura(p + Vector3.UP * 0.5)
	mundo.energia_mundo.explotar(p, _manda())
	if i == 0:
		mundo.camara_arriba.sacudir(clampf(1.0 - _distancia(pos) / 120.0, 0.0, 1.0))
		if _manda():
			for e in _infectados(pos, 14.0):
				e.recibir_golpe(400.0, pos)
			mundo.energia_mundo.ruido(pos, 120.0)


# ---------------------------------------------------------------- baile

func _baile(pos: Vector3) -> void:
	_sonar("balalaika_4", pos, 1.0, 1.0)
	for e in _infectados(pos, BAILE_RADIO):
		if _bailan.has(e) or e.get("modelo") == null:
			continue
		_bailan[e] = {"resta": BAILE_SEG, "y": e.modelo.position.y, "giro": e.modelo.rotation.y, "fase": randf() * 0.4, "salud": e.salud}
		if _manda():
			e.velocity = Vector3.ZERO
			e.set_physics_process(false)
	var t := create_tween()
	for i in int(BAILE_SEG / 2.0):
		t.tween_callback(func() -> void: _sonar("balalaika_%d" % (i % 4 + 1), pos + Vector3.UP, 0.8, 1.0))
		t.tween_interval(2.0)


## (invitado) El anfitrión avisa de que un golpe lo despertó: aquí el muñeco no sabe cuánta salud le queda.
func _despierta(id: int) -> void:
	var e = Red.zombis.get(id)
	if is_instance_valid(e) and _bailan.has(e):
		_bailan[e]["resta"] = 0.0


func _seguir_baile(delta: float) -> void:
	for e in _bailan.keys():
		if not is_instance_valid(e):
			_bailan.erase(e)
			continue
		var b: Dictionary = _bailan[e]
		b["resta"] -= delta
		b["fase"] += delta
		if b["resta"] <= 0.0 or e.muriendo or e.salud < b["salud"]:
			e.modelo.position.y = b["y"]
			e.modelo.rotation.y = b["giro"]
			if _manda():
				e.set_physics_process(true)
				if b["resta"] > 0.0 and not e.muriendo:
					modulo._avisar("despierta", e.global_position, {"id": e.red_id})
			_bailan.erase(e)
			continue
		e.modelo.position.y = b["y"] + absf(sin(b["fase"] * TAU)) * 0.28
		e.modelo.rotation.y = b["giro"] + (floorf(b["fase"] * 2.0) * PI * 0.5) + sin(b["fase"] * TAU) * 0.3


# ---------------------------------------------------------------- té

func _te(pos: Vector3) -> void:
	_sonar("tienda_beber", pos, 1.0, 0.8)
	if _distancia(pos) > 6.0 or mundo.supervivencia.esta_muerto:
		return
	var s: Node = mundo.supervivencia
	for barra in ["salud", "hambre", "sed", "energia"]:
		s.sumar(barra, s.MAXIMO)
	s.radiacion = 0.0
	mundo.mostrar_mensaje("Radioactive, but fair. You feel brand new.", 4.0)


# ---------------------------------------------------------------- la valija

func _bomba(pos: Vector3) -> void:
	var t := create_tween()
	for i in 12:
		t.tween_callback(func() -> void:
			_sonar("sirena", pos + Vector3.UP * 3, 1.0, 1.0)
			if _distancia(pos) < 250.0:
				mundo.mostrar_mensaje("LITTLE COMRADE: %d seconds. You are %d m away. Run to %d." % [60 - i * 5, _distancia(pos), int(BOMBA_RADIO) + 20], 4.0))
		t.tween_interval(5.0)
	t.tween_callback(_hongo.bind(pos))


func _hongo(pos: Vector3) -> void:
	var d := _distancia(pos)
	if d < 600.0:
		var capa := CanvasLayer.new()
		capa.layer = 90
		var blanco := ColorRect.new()
		blanco.color = Color(1, 0.97, 0.9)
		blanco.set_anchors_preset(Control.PRESET_FULL_RECT)
		blanco.mouse_filter = Control.MOUSE_FILTER_IGNORE
		capa.add_child(blanco)
		add_child(capa)
		var tb := capa.create_tween()
		tb.tween_property(blanco, "modulate:a", 0.0, 3.0).set_ease(Tween.EASE_IN)
		tb.tween_callback(capa.queue_free)
		mundo.camara_arriba.sacudir(1.0)
		mundo.efectos.sonar("motor_explosion", mundo.jugador.global_position + Vector3.UP * 2, 1.0, 0.35)
	mundo.energia_mundo.explotar(pos, _manda())
	# El tallo son bolas apiladas y la copa dos anillos y una cúpula: así se ve humo y no un paraguas.
	for i in 9:
		var k := i / 8.0
		var lado := Vector3(sin(i * 2.4), 0, cos(i * 2.4)) * 1.6
		var g := 5.2 + 4.5 * pow(1.0 - k, 3.0) + 1.5 * k
		_bola_hongo(pos, lado + Vector3.UP * (2.0 + 52.0 * k), Vector3(g, g * 1.15, g), _humo_mat)
	for i in 11:
		var a := i * TAU / 11.0
		_bola_hongo(pos, Vector3(cos(a) * 17.0, 56.0 + sin(i * 2.7) * 1.6, sin(a) * 17.0), Vector3.ONE * (8.0 + sin(i * 4.1) * 1.4), _humo_mat)
	for i in 7:
		var a := i * TAU / 7.0 + 0.3
		_bola_hongo(pos, Vector3(cos(a) * 9.5, 65.0 + sin(i * 3.3) * 1.4, sin(a) * 9.5), Vector3.ONE * (8.5 + sin(i * 2.2)), _humo_mat)
	_bola_hongo(pos, Vector3.UP * 71.0, Vector3(9, 8, 9), _humo_mat)
	_bola_hongo(pos, Vector3.UP * 54.0, Vector3(14, 6, 14), _brasa_mat)
	if d < BOMBA_RADIO:
		# (se hace desde los pies: la valija no perdona a quien se quedó en un pozo)
		mundo.jugador_herido(200.0 if d < BOMBA_RADIO * 0.7 else 70.0, mundo.jugador.global_position, "explosion")
	if _manda():
		for e in _infectados(pos, BOMBA_RADIO):
			e.recibir_golpe(5000.0, pos)
		mundo.energia_mundo.ruido(pos, 300.0)
	modulo.apuntar_hongo(pos)


func _bola_hongo(pos: Vector3, sitio: Vector3, talla: Vector3, mat: Material) -> void:
	var b := _malla(_bola, mat, pos + Vector3.UP * 2, Vector3.ONE * 2)
	var t := b.create_tween().set_parallel()
	t.tween_property(b, "global_position", pos + sitio, 5.0).set_ease(Tween.EASE_OUT)
	t.tween_property(b, "scale", talla, 5.0).set_ease(Tween.EASE_OUT)
	t.chain().tween_interval(14.0)
	t.chain().tween_property(b, "scale", Vector3.ONE * 0.1, 8.0)
	t.chain().tween_callback(b.queue_free)


func poner_hongo(pos: Vector3) -> void:
	_zona(pos, "hongo", 45.0, 3.0)


func _process(delta: float) -> void:
	if not _teslas.is_empty():
		_seguir_teslas(delta)
	if not _bailan.is_empty():
		_seguir_baile(delta)
