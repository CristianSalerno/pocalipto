class_name HumoCigarro
extends Node3D
## EL HUMO DEL CIGARRILLO (CI-01). Dos cosas:
##   - el hilo que sube de la brasa: dos cintas finas que suben rectas y después se enroscan;
##   - el humo que se echa por la boca: un chorro que sale un rato, se abre y se deshilacha.
## Mallas y materiales se crean al cargar; en la partida no se crea nada.

const PUNTOS := 34  # por cinta
const CADA := 0.065  # segundos entre punto y punto
const VIDA := PUNTOS * CADA
const CHORROS := 3
const DURA_CHORRO := 0.95
const VIDA_CHORRO := 3.0

var punta: Variant = null  # la brasa, en el mundo (null: no sale hilo)
var fuerza := 0.35  # lo encendida que está
var brillo := 0.8  # cuánta luz hay (lo pone vicios.gd)
var _cintas := [[], []]  # cada punto: [sitio, edad, fuerza, cuánto se ve]
var _malla := ImmediateMesh.new()
var _hilo: MeshInstance3D
var _espera := 0.0
var _antes := Vector3.ZERO  # dónde estaba la brasa
var _quieta := 0.0  # 1 con la mano quieta, 0 si se mueve rápido
var _reloj := 0.0
var _chorros: Array[CPUParticles3D] = []
var _siguiente := 0
var _sopla := []  # chorros en marcha: [emisor, Callable que da [boca, hacia], segundos que quedan]


func _ready() -> void:
	_hilo = MeshInstance3D.new()
	_hilo.mesh = _malla
	_hilo.top_level = true
	_hilo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mh := ShaderMaterial.new()
	mh.shader = preload("res://assets/shaders/hilo_humo.gdshader")
	_hilo.material_override = mh
	add_child(_hilo)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.2, 0.2)
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/shaders/humo_cigarro.gdshader")
	m.set_shader_parameter("jiron", _jiron())
	quad.material = m
	var crece := Curve.new()
	crece.add_point(Vector2(0, 0.1))
	crece.add_point(Vector2(0.3, 0.5))
	crece.add_point(Vector2(1, 1))
	var tono := Gradient.new()
	tono.offsets = PackedFloat32Array([0.0, 0.05, 0.4, 1.0])
	tono.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0)])
	for i in CHORROS:
		var p := CPUParticles3D.new()
		p.emitting = false
		p.one_shot = true
		p.amount = 34
		p.lifetime = VIDA_CHORRO
		p.explosiveness = 1.0 - DURA_CHORRO / VIDA_CHORRO
		p.local_coords = false
		p.mesh = quad
		p.spread = 7.0
		p.gravity = Vector3(0, 0.1, 0)
		p.damping_min = 0.75
		p.damping_max = 1.15
		p.angle_max = 360.0
		p.angular_velocity_min = -28.0
		p.angular_velocity_max = 28.0
		p.scale_amount_min = 1.0
		p.scale_amount_max = 2.1
		p.scale_amount_curve = crece
		p.color_ramp = tono
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		_chorros.append(p)


## Lo que se verá al fumar por primera vez, para que se prepare al cargar (precalentar.gd) y no dé un tirón.
func materiales_para_precalentar() -> Array:
	var lista := [_hilo.material_override]
	for cual in ["brasa", "llama_mechero"]:
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/%s.gdshader" % cual)
		lista.append(m)
	return lista


## Una mancha estirada en jirones (ruido torcido con ruido), hecha aquí.
static func _jiron() -> ImageTexture:
	var r := FastNoiseLite.new()
	r.seed = 21
	r.frequency = 0.022
	r.domain_warp_enabled = true
	r.domain_warp_amplitude = 38.0
	r.domain_warp_frequency = 0.018
	var img := Image.create(96, 96, true, Image.FORMAT_RGBA8)
	for y in 96:
		for x in 96:
			var d := Vector2(x - 47.5, y - 47.5).length() / 47.5
			var a := pow(clampf(1.0 - d, 0.0, 1.0), 1.1) * clampf(0.62 + r.get_noise_2d(x, y) * 1.25, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Echa el humo. "boca" devuelve [sitio, dirección] y se vuelve a preguntar mientras sale: así sigue a la cara.
func echar(boca: Callable, cuanto := 1.0, lleva := Vector3.ZERO) -> void:
	_siguiente = (_siguiente + 1) % CHORROS
	var p := _chorros[_siguiente]
	_sopla = _sopla.filter(func(s): return s[0] != p)
	var b: Array = boca.call()
	if b.is_empty():
		return
	p.global_position = b[0]
	var v: Vector3 = (b[1] as Vector3) * 0.95 + Vector3(0, -0.06, 0) + lleva
	p.direction = v.normalized()
	p.initial_velocity_min = v.length() * 0.7
	p.initial_velocity_max = v.length() * 1.15
	p.color = Color(0.86 * brillo, 0.87 * brillo, 0.89 * brillo, 0.3 * cuanto)
	p.restart()
	_sopla.append([p, boca, DURA_CHORRO])


func _process(delta: float) -> void:
	_reloj += delta
	for s in _sopla:
		s[2] -= delta
		var b: Array = s[1].call()
		if not b.is_empty():
			s[0].global_position = b[0]
	_sopla = _sopla.filter(func(s): return s[2] > 0.0)
	# Con la mano en movimiento el humo se deshace en el aire: si no, quedarían rayas rectas
	if punta != null:
		var rapidez: float = (punta as Vector3).distance_to(_antes) / maxf(delta, 0.001)
		_quieta = lerpf(_quieta, 1.0 - smoothstep(0.08, 0.5, rapidez), 1.0 - exp(-delta * 14.0))
		_antes = punta
	_espera -= delta
	var nuevo := false
	if punta != null and _espera <= 0.0:
		_espera = CADA
		nuevo = true
	for i in 2:
		var cinta: Array = _cintas[i]
		for p in cinta:
			p[1] += delta
			var e: float = p[1]
			var s: Vector3 = p[0]
			# recto al salir; después el aire lo enrosca, cada vez más. Las dos cintas van casi juntas y se cruzan.
			var suelto := smoothstep(0.2, 1.5, e)
			var ancho := 0.055 * suelto
			var propio := 0.034 * suelto * (1.0 if i == 0 else -0.6)
			p[0] = s + Vector3(
				(sin(s.y * 19.0 - _reloj * 1.3) + 0.7 * sin(s.y * 43.0 - _reloj * 2.9 + 1.0)) * ancho + sin(s.y * 31.0 + _reloj * 0.8) * propio + 0.012,
				lerpf(0.2, 0.11, minf(e / VIDA, 1.0)),
				(cos(s.y * 23.0 - _reloj * 1.7) + 0.7 * sin(s.y * 37.0 - _reloj * 2.3)) * ancho + cos(s.y * 27.0 + _reloj * 1.1) * propio + 0.004) * delta
		while not cinta.is_empty() and cinta[0][1] > VIDA:
			cinta.pop_front()
		if nuevo:
			cinta.append([punta, 0.0, fuerza, _quieta])
	_dibujar()


func _dibujar() -> void:
	_malla.clear_surfaces()
	if punta == null and _cintas[0].is_empty():
		return
	var c := get_viewport().get_camera_3d()
	if c == null:
		return
	var ojo := c.global_position
	for cinta: Array in _cintas:
		var lista: Array = cinta.duplicate()
		if punta != null:
			lista.append([punta, 0.0, fuerza, _quieta])
		if lista.size() < 3:
			continue
		_malla.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in lista.size():
			var s: Vector3 = lista[i][0]
			var k: float = clampf(lista[i][1] / VIDA, 0.0, 1.0)
			var sigue: Vector3 = lista[mini(i + 1, lista.size() - 1)][0] - lista[maxi(i - 1, 0)][0]
			var lado := sigue.cross(ojo - s)
			lado = lado.normalized() if lado.length_squared() > 1e-10 else Vector3.RIGHT
			var ancho := lerpf(0.0015, 0.021, pow(k, 0.9))
			var a: float = pow(1.0 - k, 1.4) * 0.42 * lerpf(0.75, 1.2, lista[i][2]) * lista[i][3]
			var color := Color(0.8 * brillo, 0.83 * brillo, 0.88 * brillo, a)
			for borde in [0.0, 1.0]:
				_malla.surface_set_color(color)
				_malla.surface_set_uv(Vector2(borde, k))
				_malla.surface_add_vertex(s + lado * ancho * (borde - 0.5) * 2.0)
		_malla.surface_end()
