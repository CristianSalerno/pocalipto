extends Node3D
## Lo que se VE y se OYE de la destrucción: fogonazo, bola de fuego, humo, polvo, cascotes que saltan, trozos
## grandes con física, tizne, y la casa que se viene abajo con su montaña de escombros.
## Todo sale de reservas hechas al cargar (nada nuevo en mitad de una explosión) y es solo adorno: por dónde
## se pasa y qué está roto lo decide scripts/modulos/destruccion.gd, igual en todas las máquinas.

const Trozos = preload("res://scripts/3d/destruccion/trozos.gd")
const Malla = preload("res://scripts/3d/casas/malla_casa.gd")
const Mat = preload("res://scripts/3d/casas/materiales_casa.gd")
const Mando = preload("res://scripts/mando.gd")
const BOCANADA := preload("res://shaders/bocanada.gdshader")

const ESTALLIDOS := 5
const NUBES := 6  # polvo de los crujidos
const POLVAREDAS := 10  # la nube de los derrumbes: una por fachada y otra en el medio
const RESCOLDOS := 4
const TIZNES := 24
const GRANDES := 40
const CHICOS := 320  # por forma
const VOCES := 10
const G := 14.0

var mundo: Node3D
var _mat_fuego: ShaderMaterial
var _mat_humo: ShaderMaterial
var _mat_polvo: ShaderMaterial
var _mat_chispa: StandardMaterial3D
var _estallidos: Array = []
var _nubes: Array = []
var _polvaredas: Array = []
var _rescoldos: Array = []
var _tiznes: Array = []
var _grandes: Array = []
var _chicos := {}  # forma -> {mm, sig, vivos: [...]}
var _voces: Array = []
var _sonidos := {}
var _cayendo: Array = []  # trozos de casa que caen
var _i := {"estallido": 0, "nube": 0, "polvareda": 0, "rescoldo": 0, "tizne": 0, "grande": 0, "voz": 0}
var _pendientes: Array = []  # [segundos, función]
var _azar := RandomNumberGenerator.new()


func _ready() -> void:
	_materiales()
	for i in ESTALLIDOS:
		_estallidos.append(_crear_estallido())
	for i in NUBES:
		_nubes.append(_emisor(_mat_polvo, 26, 6.5, 0.9, Vector2(2.5, 5.0), _curva([0.35, 0.8, 1.0]), _tono(0.85)))
	for i in POLVAREDAS:
		_polvaredas.append(_emisor(_mat_polvo, 44, 10.0, 0.86, Vector2(4.0, 7.5), _curva([0.55, 0.95, 1.2, 1.5]), _tono(0.95)))
		_polvaredas[i].visibility_aabb = AABB(Vector3(-32, -8, -32), Vector3(64, 50, 64))
	for i in RESCOLDOS:
		_rescoldos.append(_crear_rescoldo())
	for i in TIZNES:
		var d := Decal.new()
		d.texture_albedo = _tex_tizne(i % 3)
		d.normal_fade = 0.35
		d.upper_fade = 0.6
		d.lower_fade = 0.6
		d.distance_fade_enabled = true
		d.distance_fade_begin = 70.0
		d.distance_fade_length = 20.0
		d.visible = false
		add_child(d)
		_tiznes.append(d)
	for m in Trozos.DE:
		for x in Trozos.DE[m]["chicos"]:
			_crear_chicos(x[0])
		for x in Trozos.DE[m]["grandes"]:
			Trozos.malla(x)
	for i in GRANDES:
		_grandes.append(_crear_grande())
	for i in VOCES:
		var v := AudioStreamPlayer3D.new()
		v.unit_size = 26.0
		v.max_distance = 450.0
		v.attenuation_filter_cutoff_hz = 9000.0
		add_child(v)
		_voces.append(v)
	for n in ["explosion_1", "explosion_2", "explosion_3", "explosion_lejos_1", "explosion_lejos_2", "pared_cae_1", "pared_cae_2", "pared_cae_3",
			"derrumbe_1", "derrumbe_2", "casa_cruje_1", "casa_cruje_2", "maza_1", "maza_2"]:
		var ruta := "res://assets/audio/sfx/%s.wav" % n
		if ResourceLoader.exists(ruta):
			_sonidos[n] = load(ruta)


func materiales_para_precalentar() -> Array:
	return [_mat_fuego, _mat_humo, _mat_polvo, _mat_chispa]


# ---------------------------------------------------------------- reservas

func _materiales() -> void:
	var ruido := FastNoiseLite.new()
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ruido.frequency = 0.013
	ruido.fractal_octaves = 5
	var img := ruido.get_seamless_image(256, 256)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_mat_fuego = _bocanada(tex, 1.0, 0.62, 0.5, 6.0)
	_mat_humo = _bocanada(tex, 0.3, 0.12, 1.2, 3.0)
	_mat_polvo = _bocanada(tex, 0.0, 0.1, 1.5, 0.0)
	_mat_chispa = StandardMaterial3D.new()
	_mat_chispa.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_chispa.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mat_chispa.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_chispa.vertex_color_use_as_albedo = true
	_mat_chispa.albedo_color = Color(4.0, 1.9, 0.6)
	_mat_chispa.cull_mode = BaseMaterial3D.CULL_DISABLED


func _bocanada(tex: Texture2D, calor: float, dura: float, suave: float, brillo: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = BOCANADA
	m.set_shader_parameter("ruido", tex)
	m.set_shader_parameter("calor", calor)
	m.set_shader_parameter("dura_fuego", dura)
	m.set_shader_parameter("suave", suave)
	m.set_shader_parameter("brillo", brillo)
	return m


func _curva(v: Array) -> CurveTexture:
	var c := Curve.new()
	c.max_value = 4.0
	for i in v.size():
		c.add_point(Vector2(float(i) / (v.size() - 1), v[i]))
	var t := CurveTexture.new()
	t.curve = c
	return t


## Opacidad a lo largo de la vida: entra rápido y se va despacio.
func _tono(alfa: float) -> GradientTexture1D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.05, 0.5, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, alfa), Color(1, 1, 1, alfa * 0.7), Color(1, 1, 1, 0)])
	var t := GradientTexture1D.new()
	t.gradient = g
	return t


func _emisor(mat: Material, cuantas: int, vida: float, explosivo: float, tam: Vector2, crece: Texture2D, tono: Texture2D) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = cuantas
	p.lifetime = vida
	p.one_shot = true
	p.explosiveness = explosivo
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-16, -6, -16), Vector3(32, 30, 32))
	p.draw_order = GPUParticles3D.DRAW_ORDER_VIEW_DEPTH
	var q := QuadMesh.new()
	q.material = mat
	p.draw_pass_1 = q
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.4
	m.angle_min = -180.0
	m.angle_max = 180.0
	m.scale_min = tam.x
	m.scale_max = tam.y
	m.scale_curve = crece
	m.color_ramp = tono
	m.gravity = Vector3.ZERO
	p.process_material = m
	add_child(p)
	return p


func _crear_estallido() -> Dictionary:
	var e := {}
	e.fuego = _emisor(_mat_fuego, 26, 1.15, 0.95, Vector2(1.5, 2.8), _curva([0.35, 1.0, 1.35]), _tono(1.0))
	e.humo = _emisor(_mat_humo, 34, 9.0, 0.72, Vector2(2.0, 3.6), _curva([0.3, 1.0, 1.6, 2.1]), _tono(0.92))
	e.polvo = _emisor(_mat_polvo, 36, 6.5, 0.9, Vector2(1.6, 3.0), _curva([0.3, 1.0, 1.5, 1.9]), _tono(0.85))
	e.aro = _emisor(_mat_polvo, 32, 2.8, 1.0, Vector2(1.8, 3.0), _curva([0.4, 1.0, 1.7]), _tono(0.5))
	var a: ParticleProcessMaterial = e.aro.process_material
	a.direction = Vector3(1, 0, 0)
	a.spread = 180.0
	a.flatness = 1.0
	a.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	a.emission_ring_axis = Vector3.UP
	a.emission_ring_radius = 0.7
	a.emission_ring_inner_radius = 0.3
	a.emission_ring_height = 0.1
	a.damping_min = 9.0
	a.damping_max = 13.0
	# chispas: tiritas que miran hacia donde van
	var c := GPUParticles3D.new()
	c.amount = 56
	c.lifetime = 1.3
	c.one_shot = true
	c.explosiveness = 0.97
	c.emitting = false
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.visibility_aabb = AABB(Vector3(-20, -8, -20), Vector3(40, 34, 40))
	c.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	var q := QuadMesh.new()
	q.size = Vector2(0.028, 0.3)
	q.material = _mat_chispa
	c.draw_pass_1 = q
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3.UP
	m.spread = 100.0
	m.initial_velocity_min = 6.0
	m.initial_velocity_max = 19.0
	m.gravity = Vector3(0, -11, 0)
	m.damping_min = 1.0
	m.damping_max = 4.0
	m.scale_min = 0.2
	m.scale_curve = _curva([1.0, 0.7, 0.1])
	m.color_ramp = _tono(1.0)
	c.process_material = m
	add_child(c)
	e.chispas = c
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.62, 0.28)
	l.omni_range = 18.0
	l.omni_attenuation = 1.1
	l.light_energy = 0.0
	l.visible = false
	l.shadow_enabled = false
	add_child(l)
	e.luz = l
	e.edad = 9.0
	e.fuerza = 0.0
	return e


func _crear_rescoldo() -> Dictionary:
	var f := _emisor(_mat_fuego, 12, 0.9, 0.0, Vector2(0.4, 0.8), _curva([0.6, 1.0, 0.7]), _tono(0.95))
	var h := _emisor(_mat_humo, 18, 4.5, 0.0, Vector2(0.9, 1.6), _curva([0.4, 1.2, 2.2]), _tono(0.5))
	for x: GPUParticles3D in [f, h]:
		x.one_shot = false
		var m: ParticleProcessMaterial = x.process_material
		m.direction = Vector3.UP
		m.spread = 12.0
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		m.emission_box_extents = Vector3(0.6, 0.06, 0.3)
	f.process_material.initial_velocity_min = 0.5
	f.process_material.initial_velocity_max = 1.3
	h.process_material.initial_velocity_min = 1.2
	h.process_material.initial_velocity_max = 2.0
	h.process_material.gravity = Vector3(0.25, 0.2, 0.1)
	h.process_material.color = Color(0.16, 0.15, 0.145)
	f.process_material.color = Color(0.12, 0.1, 0.09)
	return {"fuego": f, "humo": h, "queda": 0.0}


func _crear_chicos(forma: String) -> void:
	if _chicos.has(forma):
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Trozos.malla(forma)
	mm.instance_count = CHICOS
	for i in CHICOS:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -80, 0)))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.custom_aabb = AABB(Vector3(-4000, -100, -4000), Vector3(8000, 400, 8000))
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	_chicos[forma] = {"mm": mm, "sig": 0, "vivos": {}, "apoya": Trozos.tam(forma).y * 0.5}


func _crear_grande() -> RigidBody3D:
	var b := RigidBody3D.new()
	b.collision_layer = 0
	b.collision_mask = 1 | 32
	b.mass = 40.0
	b.gravity_scale = 1.35
	b.angular_damp = 0.6
	b.freeze = true
	b.visible = false
	var mi := MeshInstance3D.new()
	mi.name = "Malla"
	b.add_child(mi)
	var f := CollisionShape3D.new()
	f.name = "Forma"
	f.shape = BoxShape3D.new()
	b.add_child(f)
	add_child(b)
	b.position = Vector3(0, -80, 0)
	return b


static var _tiz := {}

## Mancha de tizne con bordes en lenguas.
static func _tex_tizne(cual: int) -> Texture2D:
	if _tiz.has(cual):
		return _tiz[cual]
	var r := FastNoiseLite.new()
	r.seed = 40 + cual
	r.frequency = 0.9
	r.fractal_octaves = 3
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var q := Vector2(x + 0.5, y + 0.5) / n * 2.0 - Vector2.ONE
			var d := q.length()
			var u := q.normalized() if d > 0.001 else Vector2.ZERO
			var rayo := r.get_noise_3d(u.x * 2.2, u.y * 2.2, d * 0.6)
			var fino := r.get_noise_2d(q.x * 5.0, q.y * 5.0)
			var a := clampf((0.95 + rayo * 0.6 - d) * 2.1 + fino * 0.22, 0.0, 1.0) * smoothstep(1.0, 0.8, d)
			img.set_pixel(x, y, Color(0.022, 0.02, 0.018, a * 0.93))
	img.generate_mipmaps()
	_tiz[cual] = ImageTexture.create_from_image(img)
	return _tiz[cual]


func _toma(que: String, lista: Array) -> Variant:
	var x: Variant = lista[_i[que] % lista.size()]
	_i[que] += 1
	return x


# ---------------------------------------------------------------- explosión

func explosion(d: Dictionary, c: Dictionary) -> void:
	var punto: Vector3 = d["punto"]
	var clase: String = d["clase"]
	_azar.seed = d["semilla"]
	var fuego: float = c["fuego"]
	var radio: float = c["radio"] * d.get("factor", 1.0)
	var golpes: Array = []
	for i in d["golpes"]:
		golpes.append_array(d["golpes"][i])
	for g in d.get("sueltos", []):
		golpes.append(g)
	var ver := _se_ve(punto)
	if ver:
		var color := Color(0.6, 0.56, 0.5)
		var normal := Vector3.UP
		if not golpes.is_empty():
			color = Trozos.DE[golpes[0]["m"]]["polvo"]
			normal = golpes[0]["n"]
		if fuego > 0.0 or not golpes.is_empty() or clase == "choque":
			_estalla(punto, radio, fuego, color, normal, not golpes.is_empty())
		var parte := 1.0 / maxf(1.0, golpes.size() * 0.55)
		for g in golpes:
			_soltar_pared(g, punto, c["empuja"], parte)
	if fuego > 0.0:
		_tiznar(punto, golpes, radio)
		if ver and not golpes.is_empty():
			var g0: Dictionary = golpes[0]
			_rescoldo((g0["p"] as Vector3) - Vector3(0, g0["r"] * 0.85, 0), 8.0 * fuego)
	_suena_explosion(punto, clase, not golpes.is_empty())
	_tiembla(punto, c["sacude"], 26.0 if fuego > 0.0 else 12.0)


func _se_ve(punto: Vector3) -> bool:
	var cam := get_viewport().get_camera_3d()
	return cam == null or cam.global_position.distance_to(punto) < 190.0


func _estalla(punto: Vector3, radio: float, fuego: float, color: Color, normal: Vector3, pared: bool) -> void:
	var e: Dictionary = _toma("estallido", _estallidos)
	var k := clampf(radio / 1.45, 0.4, 1.9)
	if fuego > 0.0:
		_lanzar(e.fuego, punto, Vector2(1.5, 2.8) * k, Vector2(2.0, 8.0) * k, 9.0, Color(0.1, 0.09, 0.085), Vector3(0, 1.5, 0), 0.35 * k)
		_lanzar(e.humo, punto + Vector3(0, 0.3, 0), Vector2(1.9, 3.6) * k, Vector2(1.2, 5.0) * k, 2.0, Color(0.17, 0.16, 0.155), Vector3(0.15, 0.95, 0.06), 0.7 * k)
		e.chispas.global_position = punto
		e.chispas.process_material.scale_max = 1.2 * k
		_dispara(e.chispas)
		e.edad = 0.0
		e.fuerza = 16.0 * fuego * k
		e.luz.global_position = punto + Vector3(0, 0.5, 0) + (normal * 0.4 if pared else Vector3.ZERO)
		e.luz.omni_range = 15.0 * k + 4.0
		e.luz.visible = true
		var suelo := _suelo(punto)
		if punto.y - suelo < 2.6:
			e.aro.process_material.color = Color(0.62, 0.57, 0.5)
			e.aro.process_material.initial_velocity_min = 8.0 * k
			e.aro.process_material.initial_velocity_max = 13.0 * k
			e.aro.global_position = Vector3(punto.x, suelo + 0.35, punto.z)
			_dispara(e.aro)
	if pared or fuego <= 0.0:
		_lanzar(e.polvo, punto, Vector2(1.7, 3.4) * k, Vector2(1.0, 5.5) * k, 2.8, color, Vector3(0.1, -0.12, 0.05), 0.55 * k)


func _lanzar(p: GPUParticles3D, punto: Vector3, tam: Vector2, vel: Vector2, frena: float, color: Color, empuje: Vector3, radio: float) -> void:
	var m: ParticleProcessMaterial = p.process_material
	m.direction = Vector3.UP
	m.spread = 130.0
	m.scale_min = tam.x
	m.scale_max = tam.y
	m.initial_velocity_min = vel.x
	m.initial_velocity_max = vel.y
	m.damping_min = frena * 0.7
	m.damping_max = frena * 1.3
	m.color = color
	m.gravity = empuje
	m.emission_sphere_radius = radio
	p.global_position = punto
	_dispara(p)


func _dispara(p: GPUParticles3D) -> void:
	p.restart()
	p.emitting = true


## Cascotes y trozos grandes que saltan de un agujero.
func _soltar_pared(g: Dictionary, desde: Vector3, empuja: float, parte: float) -> void:
	var tipo: Dictionary = Trozos.DE[g["m"]]
	var r: float = g["r"]
	var n: Vector3 = g["n"]
	var centro: Vector3 = g["p"]
	var lado := -signf((desde - centro).dot(n))
	if lado == 0.0:
		lado = 1.0
	var u := n.cross(Vector3.UP)
	u = Vector3.RIGHT if u.length() < 0.1 else u.normalized()
	var v := u.cross(n)
	var cuantos := int(clampf(r * r * 70.0, 10.0, 190.0) * parte)
	for i in cuantos:
		var a := _azar.randf() * TAU
		var q := sqrt(_azar.randf()) * r * 0.95
		var p := centro + (u * cos(a) + v * sin(a)) * q
		var hacia := lado if _azar.randf() < 0.52 else -lado
		# (la mitad se desmorona al pie del agujero; el resto sale despedido)
		var vel := n * hacia * empuja * (_azar.randf_range(0.02, 0.16) if i % 2 == 0 else _azar.randf_range(0.15, 0.85)) + (p - centro) * _azar.randf_range(0.5, 2.6) + Vector3(0, _azar.randf_range(0.0, 3.6), 0)
		vel += Vector3(_azar.randfn(), 0, _azar.randfn()) * 0.6
		_chico(_elige(tipo["chicos"]), p + n * hacia * 0.15, vel)
	var gr: int = roundi(clampf(r * r * 5.0, 1.0, 15.0) * parte)
	if r < 0.55:
		gr = 0
	for i in gr:
		var a := _azar.randf() * TAU
		var q := sqrt(_azar.randf()) * r * 0.7
		var hacia := lado if _azar.randf() < 0.55 else -lado
		var p := centro + (u * cos(a) + v * sin(a)) * q + n * hacia * 0.35
		var vel := n * hacia * empuja * _azar.randf_range(0.15, 0.5) + Vector3(_azar.randfn() * 0.5, _azar.randf_range(0.2, 2.4), _azar.randfn() * 0.5)
		_grande(tipo["grandes"][_azar.randi() % tipo["grandes"].size()], p, vel)


func _elige(l: Array) -> String:
	var x := _azar.randf()
	for e in l:
		x -= e[1]
		if x <= 0.0:
			return e[0]
	return l[0][0]


func _chico(forma: String, p: Vector3, vel: Vector3) -> void:
	var c: Dictionary = _chicos[forma]
	var i: int = c.sig
	c.sig = (i + 1) % CHICOS
	c.vivos[i] = ({  # (si este todavía volaba, se lo queda el nuevo)
		"i": i, "p": p, "v": vel, "eje": Vector3(_azar.randfn(), _azar.randfn(), _azar.randfn() + 0.01).normalized(),
		"gira": _azar.randf_range(4.0, 16.0), "b": Basis(Vector3.UP, _azar.randf() * TAU), "t": _azar.randf_range(0.7, 1.35), "suelo": INF, "botes": 0})


func _grande(forma: String, p: Vector3, vel: Vector3, escala := 1.0) -> RigidBody3D:
	var b: RigidBody3D = _toma("grande", _grandes)
	var t := Trozos.tam(forma) * escala
	(b.get_node("Malla") as MeshInstance3D).mesh = Trozos.malla(forma)
	b.get_node("Malla").scale = Vector3.ONE * escala
	(b.get_node("Forma").shape as BoxShape3D).size = (t * 0.86).max(Vector3.ONE * 0.06)
	b.freeze = false
	b.visible = true
	b.global_transform = Transform3D(Basis.from_euler(Vector3(_azar.randf() * TAU, _azar.randf() * TAU, 0)), p)
	b.reset_physics_interpolation()
	b.linear_velocity = vel
	b.angular_velocity = Vector3(_azar.randfn(), _azar.randfn(), _azar.randfn()) * 3.0
	b.sleeping = false
	return b


func _suelo(p: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.1, 0), p - Vector3(0, 40, 0), 1 | 32)
	var x := get_world_3d().direct_space_state.intersect_ray(q)
	var y: float = x["position"].y if x else p.y - 40.0
	if not mundo.construccion.bajo_tierra():
		y = maxf(y, MundoVivo.altura(p))
	return y


func _tiznar(punto: Vector3, golpes: Array, radio: float) -> void:
	for g in golpes.slice(0, 3):
		var n: Vector3 = g["n"]
		var r: float = g["r"]
		for lado in [1.0, -1.0]:
			_mancha((g["p"] as Vector3) + n * lado * 0.12, n * lado, r * 4.6, 0.5)
	var s := _suelo(punto)
	if punto.y - s < 2.2:
		_mancha(Vector3(punto.x, s, punto.z), Vector3.UP, radio * 3.4, 0.9)


func _mancha(p: Vector3, n: Vector3, ancho: float, hondo: float) -> void:
	var d: Decal = _toma("tizne", _tiznes)
	var x := n.cross(Vector3.UP)
	x = Vector3.RIGHT if x.length() < 0.1 else x.normalized()
	d.global_basis = Basis(x, n, x.cross(n)).rotated(n, _azar.randf() * TAU)
	d.global_position = p
	d.size = Vector3(ancho, hondo, ancho)
	d.visible = true


func _rescoldo(p: Vector3, dura: float) -> void:
	var r: Dictionary = _toma("rescoldo", _rescoldos)
	for x: GPUParticles3D in [r.fuego, r.humo]:
		x.global_position = p
		x.restart()
		x.emitting = true
	r.queda = dura


func _tiembla(punto: Vector3, cuanto: float, alcance: float) -> void:
	if cuanto <= 0.0:
		return
	var f := clampf(1.15 - mundo.jugador.global_position.distance_to(punto) / (alcance * 2.2), 0.0, 1.0)
	if f <= 0.0:
		return
	if Fisica.on("camara"):
		mundo.camara_arriba.sacudir(cuanto * f)
	Mando.vibrar(cuanto * f * 0.6, cuanto * f, 0.35)


# ---------------------------------------------------------------- sonido

func sonar(nombre: String, punto: Vector3, db := 0.0, tono := 1.0) -> void:
	if not Fisica.on("sonido") or not _sonidos.has(nombre):
		return
	var v: AudioStreamPlayer3D = _toma("voz", _voces)
	v.global_position = punto
	v.stream = _sonidos[nombre]
	v.volume_db = db
	v.pitch_scale = tono
	v.play()


## De cerca, el estallido; de lejos llega tarde y sin agudos.
func _suena_explosion(punto: Vector3, clase: String, pared: bool) -> void:
	var cam := get_viewport().get_camera_3d()
	var lejos := cam.global_position.distance_to(punto) if cam else 0.0
	var tono := randf_range(0.93, 1.07)
	if clase in ["cohete", "dinamita", "carga", "granada"]:
		tono *= {"cohete": 1.0, "dinamita": 0.92, "carga": 0.8, "granada": 1.18}[clase]
		if lejos > 85.0:
			luego(lejos / 340.0, sonar.bind("explosion_lejos_%d" % (randi() % 2 + 1), punto, 8.0, tono))
		else:
			luego(lejos / 340.0, sonar.bind("explosion_%d" % (randi() % 3 + 1), punto, 6.0 if clase != "granada" else 2.0, tono))
	elif clase == "mazazo":
		sonar("maza_%d" % (randi() % 2 + 1), punto, -6.0, tono)
	if pared:
		luego(0.12, sonar.bind("pared_cae_%d" % (randi() % 3 + 1), punto, {"mazazo": -9.0, "balazos": -13.0}.get(clase, 0.0), tono))


func luego(segundos: float, que: Callable) -> void:
	_pendientes.append([segundos, que])


# ---------------------------------------------------------------- cada cuadro

func _process(delta: float) -> void:
	for x in _pendientes.duplicate():
		x[0] -= delta
		if x[0] <= 0.0:
			_pendientes.erase(x)
			x[1].call()
	for e in _estallidos:
		if e.edad < 1.2:
			e.edad += delta
			var t: float = e.edad
			e.luz.light_energy = e.fuerza * (exp(-t * 9.0) + 0.28 * exp(-t * 2.6) * (0.8 + 0.2 * sin(t * 60.0)))
			if t >= 1.2:
				e.luz.visible = false
	for r in _rescoldos:
		if r.queda > 0.0:
			r.queda -= delta
			if r.queda <= 0.0:
				r.fuego.emitting = false
				r.humo.emitting = false
	_volar_chicos(minf(delta, 0.05))
	_caer(minf(delta, 0.05))


func _volar_chicos(delta: float) -> void:
	var rayos := 24  # por cuadro
	for forma in _chicos:
		var c: Dictionary = _chicos[forma]
		if c.vivos.is_empty():
			continue
		for x in c.vivos.values():
			x.v.y -= G * delta
			x.p += x.v * delta
			x.b = Basis(x.eje, x.gira * delta) * x.b
			if x.suelo == INF and x.v.y < 1.0 and rayos > 0:
				rayos -= 1
				x.suelo = _suelo(x.p) + c.apoya * x.t
			var quieto := false
			if x.p.y <= x.suelo and x.suelo != INF:
				x.p.y = x.suelo
				x.botes += 1
				if x.botes >= 3 or x.v.length() < 1.6:
					quieto = true
					var e: Vector3 = x.b.get_euler()
					x.b = Basis.from_euler(Vector3(snappedf(e.x, PI) + randf_range(-0.12, 0.12), e.y, snappedf(e.z, PI) + randf_range(-0.12, 0.12)))
				else:
					x.v = Vector3(x.v.x * 0.5, -x.v.y * 0.28, x.v.z * 0.5)
					x.gira *= 0.55
					x.suelo = INF
			c.mm.set_instance_transform(x.i, Transform3D(x.b.orthonormalized().scaled(Vector3.ONE * x.t), x.p))
			if quieto or x.p.y < -60.0:
				c.vivos.erase(x.i)


# ---------------------------------------------------------------- derrumbe

## La casa avisa: cruje, tiembla y le cae polvo.
func crujido(e: Node3D, p: int) -> void:
	var centro: Vector3 = e.global_transform * Vector3(e.obra.ancho / 2.0, p * 3.0 + 2.0, e.obra.fondo / 2.0)
	sonar("casa_cruje_%d" % (randi() % 2 + 1), centro, 4.0, randf_range(0.85, 1.0))
	_tiembla(centro, 0.28, 16.0)
	if not _se_ve(centro):
		return
	_azar.seed = hash(e.indice * 7 + p)
	var tipo: Dictionary = Trozos.DE[e.rotura.material]
	for w in e.obra.paredes[p]:
		if not w["fuera"]:
			continue
		for k in 3:
			var u := _azar.randf_range(w["a"], w["b"])
			var l := Vector3(u, p * 3.0 + _azar.randf_range(1.6, 2.9), w["k"]) if w["dir"] == "x" else Vector3(w["k"], p * 3.0 + _azar.randf_range(1.6, 2.9), u)
			luego(_azar.randf() * 0.9, _chico.bind(_elige(tipo["chicos"]), e.global_transform * l, Vector3(_azar.randfn(), 0.5, _azar.randfn())))
	var n: GPUParticles3D = _toma("nube", _nubes)
	_nube(n, e, p, tipo["polvo"], 0.35, 1.5, Vector2(1.0, 2.0))


func _nube(n: GPUParticles3D, e: Node3D, p: int, color: Color, alfa: float, sale: float, tam: Vector2) -> void:
	var m: ParticleProcessMaterial = n.process_material
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(e.obra.ancho / 2.0, 0.9, e.obra.fondo / 2.0)
	m.direction = Vector3.UP
	m.spread = 180.0
	m.initial_velocity_min = sale * 0.4
	m.initial_velocity_max = sale
	m.damping_min = sale * 0.35
	m.damping_max = sale * 0.6
	m.scale_min = tam.x
	m.scale_max = tam.y
	m.gravity = Vector3(0.15, 0.16, 0.05)
	m.color = Color(color, alfa)
	n.global_transform = Transform3D(e.global_basis.orthonormalized(), e.global_transform * Vector3(e.obra.ancho / 2.0, p * 3.0 + 1.0, e.obra.fondo / 2.0))
	_dispara(n)


## La polvareda: revienta por las cuatro fachadas a ras de suelo, rueda hacia fuera y se hincha; otra sube por el medio.
func _polvareda(e: Node3D, p: int, color: Color) -> void:
	var ancho: float = e.obra.ancho
	var fondo: float = e.obra.fondo
	var alto: float = clampf(e.obra.alto_total - p * 3.0, 3.0, 12.0)
	var grande := clampf(sqrt(ancho * fondo) / 9.0, 0.7, 1.3)
	for k in 5:
		var n: GPUParticles3D = _toma("polvareda", _polvaredas)
		var m: ParticleProcessMaterial = n.process_material
		var fuera: Vector3 = [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD, Vector3.UP][k]
		var sitio := Vector3(ancho / 2.0, p * 3.0 + 1.6, fondo / 2.0)
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		if k < 4:
			sitio += fuera * Vector3(ancho / 2.0 + 0.8, 0, fondo / 2.0 + 0.8)
			m.emission_box_extents = Vector3(0.6, 1.4, fondo / 2.0) if k < 2 else Vector3(ancho / 2.0, 1.4, 0.6)
			m.direction = (fuera + Vector3(0, 0.22, 0)).normalized()
			m.spread = 24.0
			m.initial_velocity_min = 3.0
			m.initial_velocity_max = 11.0
			m.damping_min = 2.6
			m.damping_max = 4.6
		else:
			sitio.y = p * 3.0 + alto * 0.5
			m.emission_box_extents = Vector3(ancho / 2.0, alto * 0.4, fondo / 2.0)
			m.direction = Vector3.UP
			m.spread = 50.0
			m.initial_velocity_min = 0.6
			m.initial_velocity_max = 5.0
			m.damping_min = 1.0
			m.damping_max = 1.8
		m.scale_min = 3.6 * grande
		m.scale_max = 7.0 * grande
		m.angular_velocity_min = -14.0
		m.angular_velocity_max = 14.0
		m.gravity = Vector3(0.22, 0.12, 0.08)
		m.color = Color(color * _azar.randf_range(0.9, 1.05), 0.95)
		n.global_transform = Transform3D(e.global_basis.orthonormalized(), e.global_transform * sitio)
		luego(0.12 if k < 4 else 0.3, _dispara.bind(n))


## Se viene abajo del piso p para arriba. Se llama ANTES de cortar nada: copia lo que se ve y lo hace caer.
func derrumbe(e: Node3D, p: int, semilla: int) -> void:
	_azar.seed = semilla
	var o: RefCounted = e.obra
	var centro: Vector3 = e.global_transform * Vector3(o.ancho / 2.0, p * 3.0 + 1.0, o.fondo / 2.0)
	sonar("derrumbe_%d" % (randi() % 2 + 1), centro, 9.0, randf_range(0.9, 1.05))
	_tiembla(centro, 0.95, 40.0)
	luego(0.8, _tiembla.bind(centro, 0.6, 36.0))
	luego(1.5, _tiembla.bind(centro, 0.4, 30.0))
	if not _se_ve(centro):
		return
	var tipo: Dictionary = Trozos.DE[e.rotura.material]
	var polvo: Color = tipo["polvo"]
	var base: float = e.global_position.y + p * 3.0
	if e.montada:
		for q in range(p, e.pisos.size()):
			for w in e.muros[q]:
				_cae_pared(e, w, q, base)
			for nombre in ["Suelo", "Cielo", "Extra"]:
				if e.pisos[q].has_node(nombre) and not (q == p and nombre in ["Suelo", "Cielo"]):
					_cae_losa(e.pisos[q].get_node(nombre), e, base, q)
		for h in e.techo.find_children("*", "MeshInstance3D", true, false):
			if h.name != "Sombra":
				_cae_losa(h, e, base, e.pisos.size())
	elif e.lejos != null and p == 0:
		_cae_losa(e.lejos, e, base - 1.0, 1)
	_polvareda(e, p, polvo)
	# trozos: saltan de las paredes de fuera mientras cae
	for w in o.paredes[p]:
		var fuera: bool = w["fuera"]
		var largo: float = w["b"] - w["a"]
		for k in ceili(largo * (4.0 if fuera else 1.5)):
			var u := _azar.randf_range(w["a"], w["b"])
			var alto := _azar.randf_range(0.5, minf(o.alto_total - p * 3.0, 6.0))
			var l := Vector3(u, p * 3.0 + alto, w["k"]) if w["dir"] == "x" else Vector3(w["k"], p * 3.0 + alto, u)
			var sale := Vector3(l.x - o.ancho / 2.0, 0, l.z - o.fondo / 2.0).normalized() * _azar.randf_range(-0.6, 3.4)
			luego(_azar.randf_range(0.1, 1.2), _chico.bind(_elige(tipo["chicos"]), e.global_transform * l, e.global_basis * (sale + Vector3(0, _azar.randf_range(0, 2), 0))))
	for k in mini(26, 10 + int(o.ancho * o.fondo / 9.0)):
		var l := Vector3(_azar.randf_range(0.3, o.ancho - 0.3), p * 3.0 + _azar.randf_range(2.4, 4.5), _azar.randf_range(0.3, o.fondo - 0.3))
		var sale := Vector3(l.x - o.ancho / 2.0, 0, l.z - o.fondo / 2.0) * _azar.randf_range(0.1, 0.65)
		var forma: String = tipo["grandes"][_azar.randi() % tipo["grandes"].size()] if _azar.randf() < 0.65 else "viga"
		luego(_azar.randf_range(0.15, 1.0), func() -> void:
			if is_instance_valid(e):
				_grande(forma, e.global_transform * l, e.global_basis * sale, 1.15))


func _copia(n: Node3D) -> MeshInstance3D:
	if not n is MeshInstance3D or n.mesh == null:
		return null
	var c := MeshInstance3D.new()
	c.mesh = n.mesh
	c.material_override = n.material_override
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return c


## Una pared: o se vuelca entera para fuera, o se desmorona hacia abajo ladeándose.
func _cae_pared(e: Node3D, w: Dictionary, q: int, base: float) -> void:
	var c := _copia(w["nodo"])
	if c == null:
		return
	var i: Dictionary = {}
	for x in e.obra.paredes[q]:
		if x["dir"] == w.get("dir", x["dir"]) and (w["nodo"].position - x["centro"]).length() < 0.3:
			i = x
			break
	var t: Transform3D = w["nodo"].global_transform
	var caja: AABB = c.mesh.get_aabb()
	var pie: Vector3 = t * (caja.get_center() - Vector3(0, caja.size.y / 2.0, 0))
	var medio: Vector3 = e.global_transform * Vector3(e.obra.ancho / 2.0, 0, e.obra.fondo / 2.0)
	var en_x := caja.size.x > caja.size.z
	var n: Vector3 = (t.basis * (Vector3(0, 0, 1) if en_x else Vector3(1, 0, 0))).normalized()
	if n.dot(pie - medio) < 0.0:
		n = -n
	var vuelca := _azar.randf() < (0.5 if i.get("fuera", true) else 0.15)
	var hacia := n if vuelca or _azar.randf() < 0.4 else -n
	add_child(c)
	c.global_transform = t
	_cayendo.append({"n": c, "t": t, "pie": pie, "eje": Vector3.UP.cross(hacia).normalized(), "ang": 0.02, "vang": 0.0, "y": 0.0, "vy": 0.0,
		"espera": _azar.randf_range(0.0, 0.55) + (q * 0.05), "vuelca": vuelca, "piso": base, "edad": 0.0, "golpeo": false,
		"tope": 1.45 if vuelca else _azar.randf_range(0.15, 0.55), "alto": pie.y - base, "largo": maxf(caja.size.x, caja.size.z), "hacia": hacia})


## Techos y suelos: caen planos, se ladean y se hunden en la polvareda.
func _cae_losa(n: Node3D, e: Node3D, base: float, q: int) -> void:
	var c := _copia(n)
	if c == null:
		return
	add_child(c)
	c.global_transform = n.global_transform
	var medio: Vector3 = e.global_transform * Vector3(e.obra.ancho / 2.0, 0, e.obra.fondo / 2.0)
	var alto := maxf(0.5, e.global_position.y + q * 3.0 - base)
	_cayendo.append({"n": c, "t": n.global_transform, "pie": Vector3(medio.x, e.global_position.y + q * 3.0, medio.z),
		"eje": Vector3(_azar.randfn(), 0, _azar.randfn() + 0.01).normalized(), "ang": 0.0, "vang": _azar.randf_range(0.02, 0.12), "y": 0.0, "vy": 0.0,
		"espera": _azar.randf_range(0.15, 0.4), "vuelca": false, "piso": base, "edad": 0.0, "golpeo": false, "losa": true,
		"tope": _azar.randf_range(0.08, 0.2), "alto": alto, "largo": 4.0, "hacia": Vector3.ZERO})


func _caer(delta: float) -> void:
	if _cayendo.is_empty():
		return
	var quedan := []
	for x in _cayendo:
		x.edad += delta
		if x.edad < x.espera:
			# tiembla antes de soltarse
			x.n.global_position = x.t.origin + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.012
			quedan.append(x)
			continue
		if x.vuelca:
			x.vang += (sin(x.ang) * 7.5 + 0.25) * delta
			x.ang = minf(x.ang + x.vang * delta, x.tope)
			if x.alto > 0.0:
				x.vy += 9.0 * delta
				x.y = maxf(x.y - x.vy * delta, -x.alto)
			if x.ang >= x.tope and not x.golpeo:
				x.golpeo = true
				x.fin = x.edad
		else:
			x.vang = minf(x.vang + 0.9 * delta, 0.9)
			x.ang = minf(x.ang + x.vang * delta, x.tope)
			x.vy += 8.5 * delta
			x.y -= x.vy * delta
			if x.y < -x.alto - (0.0 if x.has("losa") else 1.6) and not x.golpeo:
				x.golpeo = true
				x.fin = x.edad
		var hunde := 0.0
		if x.golpeo:
			var u: float = x.edad - x.fin
			hunde = u * (0.25 if x.vuelca else 1.6)
			if u > (3.2 if x.vuelca else 1.8):
				x.n.queue_free()
				continue
			if not x.vuelca and not x.has("losa"):
				hunde = 0.0
			elif x.has("losa"):
				x.y = -x.alto
		var giro := Basis(x.eje, x.ang)
		x.n.global_transform = Transform3D(giro * x.t.basis, x.pie + giro * (x.t.origin - x.pie) + Vector3(0, x.y - hunde, 0))
		quedan.append(x)
	_cayendo = quedan


# ---------------------------------------------------------------- la montaña que queda

## Los escombros que se quedan donde estaba la casa. Suben a la vez que cae lo de arriba.
func asentar(e: Node3D, de_golpe: bool) -> void:
	var r: RefCounted = e.rotura
	if r == null or r.caido == r.EN_PIE:
		return
	var viejo: Node3D = e.get_node_or_null("Escombros")
	if viejo != null:
		if viejo.get_meta("piso") == r.caido:
			return
		viejo.name = "Viejos"
		viejo.queue_free()
	var o: RefCounted = e.obra
	var p: int = r.caido
	var azar := RandomNumberGenerator.new()
	azar.seed = hash(e.indice * 31 + p)
	var n := Node3D.new()
	n.name = "Escombros"
	n.set_meta("piso", p)
	e.add_child(n)
	n.position.y = p * 3.0
	var dentro := func(x: float, z: float) -> bool:
		return x > 0.0 and z > 0.0 and x < o.ancho and z < o.fondo and o.letra(p, int(x), int(z)) != "."
	var altura := func(x: float, z: float) -> float:
		return e.rotura.altura(e.global_transform * Vector3(x, p * 3.0 + 0.4, z), Vector3(x, p * 3.0 + 0.4, z)) - e.global_position.y - p * 3.0
	if p == 0:
		var paso := 0.5
		var m := Malla.new()
		var nx := int(o.ancho / paso)
		var nz := int(o.fondo / paso)
		var hs := {}
		for i in nx + 1:
			for j in nz + 1:
				var x: float = clampf(i * paso, 0.05, o.ancho - 0.05)
				var z: float = clampf(j * paso, 0.05, o.fondo - 0.05)
				hs[Vector2i(i, j)] = altura.call(x, z) + azar.randf_range(-0.07, 0.05) if dentro.call(x, z) else -0.1
		var tono: Color = Trozos.DE[r.material]["polvo"]
		for i in nx:
			for j in nz:
				if not dentro.call((i + 0.5) * paso, (j + 0.5) * paso):
					continue
				var q := []
				for c in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					q.append(Vector3((i + c.x) * paso, hs[Vector2i(i, j) + c], (j + c.y) * paso))
				for t in [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]:
					var nor: Vector3 = (t[1] - t[0]).cross(t[2] - t[0]).normalized()
					m.plana("hormigon" if azar.randf() < 0.75 else "tierra", t, nor if nor.y > 0.0 else -nor, [tono * azar.randf_range(0.55, 0.85)])
		var mi := MeshInstance3D.new()
		mi.mesh = m.hacer()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
	var tipo: Dictionary = Trozos.DE[r.material]
	var por := {}
	var area: float = o.ancho * o.fondo
	var denso := 1.0 if p == 0 else 0.5
	for k in int(minf(area * 5.0, 900.0) * denso):
		_repartir(por, _elegir(tipo["chicos"], azar), o, dentro, altura, azar, 1.0, 0.0)
	for k in int(minf(area * 0.55, 90.0) * denso):
		_repartir(por, tipo["grandes"][azar.randi() % tipo["grandes"].size()], o, dentro, altura, azar, 1.2, 0.55)
	for k in int(minf(area * 0.14, 24.0) * denso):  # vigas y chapas del techo
		_repartir(por, ["viga", "tablas_a", "chapa_a", "viga"][azar.randi() % 4], o, dentro, altura, azar, 1.45, 0.6)
	for k in int((o.ancho + o.fondo) * (7.0 if p == 0 else 3.0)):  # lo que rodó hacia fuera
		_repartir_fuera(por, _elegir(tipo["chicos"], azar) if azar.randf() < 0.86 else tipo["grandes"][azar.randi() % tipo["grandes"].size()], e, p, azar)
	for forma in por:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Trozos.malla(forma)
		mm.instance_count = por[forma].size()
		for i in por[forma].size():
			mm.set_instance_transform(i, por[forma][i])
		var x := MultiMeshInstance3D.new()
		x.multimesh = mm
		x.visibility_range_end = 60.0 if Trozos.tam(forma).length() < 0.8 else 170.0
		n.add_child(x)
	if de_golpe:
		n.scale.y = 0.02
		var tw := n.create_tween()
		tw.tween_interval(0.35)
		tw.tween_property(n, "scale:y", 1.0, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _elegir(l: Array, azar: RandomNumberGenerator) -> String:
	var x := azar.randf()
	for e in l:
		x -= e[1]
		if x <= 0.0:
			return e[0]
	return l[0][0]


func _repartir(por: Dictionary, forma: String, o: RefCounted, dentro: Callable, altura: Callable, azar: RandomNumberGenerator, escala: float, ladea: float) -> void:
	var x := azar.randf_range(0.15, o.ancho - 0.15)
	var z := azar.randf_range(0.15, o.fondo - 0.15)
	if not dentro.call(x, z):
		return
	var g := Basis(Vector3.UP, azar.randf() * TAU) * Basis(Vector3.RIGHT, azar.randf_range(-1, 1) * (0.25 + ladea)) * Basis(Vector3.BACK, azar.randf_range(-1, 1) * (0.25 + ladea * 0.5))
	if not por.has(forma):
		por[forma] = []
	por[forma].append(Transform3D(g.scaled(Vector3.ONE * escala * azar.randf_range(0.75, 1.25)), Vector3(x, altura.call(x, z) + 0.02 + ladea * 0.1, z)))


## Alrededor de la casa, cada vez menos cuanto más lejos.
func _repartir_fuera(por: Dictionary, forma: String, e: Node3D, p: int, azar: RandomNumberGenerator) -> void:
	var o: RefCounted = e.obra
	var lejos := 0.2 + pow(azar.randf(), 2.0) * 4.2
	var x := azar.randf_range(-1.5, o.ancho + 1.5)
	var z := azar.randf_range(-1.5, o.fondo + 1.5)
	if azar.randf() * (o.ancho + o.fondo) < o.ancho:
		z = -lejos if azar.randf() < 0.5 else o.fondo + lejos
	else:
		x = -lejos if azar.randf() < 0.5 else o.ancho + lejos
	var suelo: float = MundoVivo.altura(e.global_transform * Vector3(x, 0, z)) - e.global_position.y - p * 3.0
	if absf(suelo + p * 3.0) > 1.5:
		return
	var g := Basis(Vector3.UP, azar.randf() * TAU) * Basis(Vector3.RIGHT, azar.randf_range(-0.4, 0.4)) * Basis(Vector3.BACK, azar.randf_range(-0.4, 0.4))
	if not por.has(forma):
		por[forma] = []
	por[forma].append(Transform3D(g.scaled(Vector3.ONE * azar.randf_range(0.7, 1.2)), Vector3(x, suelo + 0.03, z)))
