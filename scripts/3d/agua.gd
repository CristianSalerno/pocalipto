extends Node3D
## AGUA: lo que tienen en común todos los sitios con agua (las fuentes de las plazas y los lagos).
##   - Sabe cuánta agua hay en cada punto: en(p) devuelve la profundidad (metros) y la altura
##     del fondo donde pisas. Lo usan el jugador (para hundirse, ir lento y mojarse) y el resto.
##   - Tiene UN material de agua para todo (shaders/agua.gdshader) y le pasa cada fotograma el
##     reloj, la luz del día y las ondas.
##   - Ondas (anillos) y salpicaduras con gotas y sonido.
## Reglas del agua (pedido de Pablo, 19/12/2026):
##   - Te puedes meter hasta PROFUNDIDAD_MAX (el pecho). Más hondo no pasas.
##   - Los infectados NO entran al agua: dentro estás a salvo (si te alejas de la orilla).
##   - Pero sales mojado (ver jugador_agua.gd), y si el agua te llega a la mochila,
##     se estropea lo que no aguanta el agua.
## Interruptor: Fisica.on("agua"). Apagado, el agua es un muro como antes.

const PROFUNDIDAD_MAX := 1.25  # metros: hasta aquí puedes meterte (te llega al pecho)
const PROFUNDIDAD_MOCHILA := 0.95  # metros: desde aquí el agua moja la mochila
const PROFUNDIDAD_SIN_CORRER := 0.45  # con más agua no se puede correr ni rodar
const CAPA_ORILLA := 64  # capa 7: choques que solo paran a los infectados (y vehículos)
const SONIDOS := "res://assets/audio/sfx/"

var mundo: Node
var mundo_grande: Node  # para los lagos (puede ser null)
var fuentes: Array = []  # nodos fuente_3d.gd
var material: ShaderMaterial
var t := 0.0
var _ondas: Array[Vector4] = []
var _siguiente_onda := 0
var _estelas: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO]
var _gotas: Array[GPUParticles3D] = []
var _siguiente_gota := 0
var _voces: Array[AudioStreamPlayer3D] = []


func _ready() -> void:
	add_to_group("agua")
	process_mode = Node.PROCESS_MODE_PAUSABLE
	for i in 16:
		_ondas.append(Vector4.ZERO)
	material = ShaderMaterial.new()
	material.shader = load("res://shaders/agua.gdshader")
	material.set_shader_parameter("normal_a", _textura_normal(7, 0.018, 6.0))
	material.set_shader_parameter("normal_b", _textura_normal(19, 0.045, 3.0))
	material.set_shader_parameter("ruido_espuma", _textura_ruido(31))
	material.set_shader_parameter("causticas", _textura_causticas())
	material.render_priority = 1  # después del resto de cosas transparentes de suelo
	for i in 6:
		_gotas.append(_crear_gotas())
	for i in 6:
		var v := AudioStreamPlayer3D.new()
		v.unit_size = 5.0
		v.max_distance = 45.0
		add_child(v)
		_voces.append(v)


## El agua de este sitio: el nodo que dibuja el agua de una fuente o de un lago.
static func de(nodo: Node) -> Node:
	return nodo.get_tree().get_first_node_in_group("agua") if nodo.is_inside_tree() else null


func activa() -> bool:
	return Fisica.on("agua")


# ---------------------------------------------------------------- dónde hay agua

## Agua en el punto p: Vector2(profundidad en metros, altura del fondo).
## Sin agua: Vector2(0, 0).
func en(p: Vector3) -> Vector2:
	for f in fuentes:
		if is_instance_valid(f):
			var r: Vector2 = f.agua_en(p)
			if r.x > 0.0:
				return r
	if mundo_grande and is_instance_valid(mundo_grande):
		return mundo_grande.agua_en(p.x, p.z)
	return Vector2.ZERO


func profundidad(p: Vector3) -> float:
	return en(p).x


# ---------------------------------------------------------------- ondas y salpicaduras

## Un anillo que se abre en el agua desde p.
func onda(p: Vector3, fuerza := 1.0) -> void:
	_ondas[_siguiente_onda] = Vector4(p.x, p.z, t, fuerza)
	_siguiente_onda = (_siguiente_onda + 1) % _ondas.size()


## Estela de quien camina dentro del agua (0 = el jugador, 1 = otro). fuerza 0 la quita.
func estela(i: int, p: Vector3, fuerza: float, radio := 0.34) -> void:
	_estelas[i] = Vector4(p.x, p.z, fuerza, radio)


## Gotas que saltan, con su onda y su sonido. fuerza ~0.3 (un paso) a 1.5 (te tiras).
func salpicar(p: Vector3, fuerza := 1.0, superficie_y := 0.0, sonar := true) -> void:
	onda(Vector3(p.x, 0, p.z), clampf(fuerza, 0.2, 1.6))
	var g := _gotas[_siguiente_gota]
	_siguiente_gota = (_siguiente_gota + 1) % _gotas.size()
	g.global_position = Vector3(p.x, superficie_y + 0.03, p.z)
	g.amount_ratio = clampf(0.25 + fuerza * 0.5, 0.2, 1.0)
	var pm: ParticleProcessMaterial = g.process_material
	pm.initial_velocity_min = 0.8 + fuerza * 0.9
	pm.initial_velocity_max = 1.6 + fuerza * 2.2
	g.restart()
	if sonar:
		if fuerza > 0.9:
			_sonar("agua_chapuzon_%d" % (randi() % 2 + 1), p, clampf(fuerza * 0.8, 0.3, 1.0))
		else:
			_sonar("agua_chapoteo_%d" % (randi() % 4 + 1), p, clampf(0.25 + fuerza * 0.7, 0.15, 0.9))


func _sonar(nombre: String, p: Vector3, volumen: float) -> void:
	if not Fisica.on("sonido"):
		return
	var ruta := SONIDOS + nombre + ".wav"
	if not ResourceLoader.exists(ruta):
		return
	var voz: AudioStreamPlayer3D = _voces[0]
	for v in _voces:
		if not v.playing:
			voz = v
			break
	voz.stream = load(ruta)
	voz.global_position = p
	voz.volume_db = linear_to_db(volumen)
	voz.pitch_scale = randf_range(0.9, 1.1)
	voz.play()


func _process(delta: float) -> void:
	t += delta
	var luz := 1.0
	var ambiente := 1.0
	var color_luz := Color(1.0, 0.95, 0.85)
	if mundo:
		if mundo.get("reloj"):
			luz = mundo.reloj.luz_del_dia()
		if mundo.get("clima"):
			luz *= lerpf(0.35, 1.0, mundo.clima.valor("luz"))
		ambiente = lerpf(0.2, 1.0, luz)
		var sol: DirectionalLight3D = mundo.get("sol")
		if sol:
			color_luz = sol.light_color
	material.set_shader_parameter("t", t)
	material.set_shader_parameter("luz_dia", luz)
	material.set_shader_parameter("luz_ambiente", ambiente)
	material.set_shader_parameter("color_luz", color_luz)
	material.set_shader_parameter("ondas", _ondas)
	material.set_shader_parameter("estelas", _estelas)


# ---------------------------------------------------------------- texturas (se fabrican al empezar)

func _textura_normal(semilla: int, frecuencia: float, fuerza: float) -> NoiseTexture2D:
	var ruido := FastNoiseLite.new()
	ruido.seed = semilla
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ruido.frequency = frecuencia
	ruido.fractal_octaves = 4
	var tex := NoiseTexture2D.new()
	tex.width = 512
	tex.height = 512
	tex.seamless = true
	tex.as_normal_map = true
	tex.bump_strength = fuerza
	tex.generate_mipmaps = true
	tex.noise = ruido
	return tex


func _textura_ruido(semilla: int) -> NoiseTexture2D:
	var ruido := FastNoiseLite.new()
	ruido.seed = semilla
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX
	ruido.frequency = 0.03
	ruido.fractal_octaves = 3
	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.generate_mipmaps = true
	tex.noise = ruido
	return tex


## Red de líneas de luz (las cáusticas): ruido "celular" con el borde de cada celda brillante.
func _textura_causticas() -> NoiseTexture2D:
	var ruido := FastNoiseLite.new()
	ruido.seed = 5
	ruido.noise_type = FastNoiseLite.TYPE_CELLULAR
	ruido.frequency = 0.022
	ruido.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN
	ruido.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	ruido.fractal_type = FastNoiseLite.FRACTAL_NONE
	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.invert = true
	tex.generate_mipmaps = true
	tex.noise = ruido
	tex.normalize = true
	return tex


# ---------------------------------------------------------------- gotas

func _crear_gotas() -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.emitting = false
	g.one_shot = true
	g.explosiveness = 0.92
	g.amount = 40
	g.lifetime = 0.9
	g.local_coords = false
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.18
	pm.direction = Vector3.UP
	pm.spread = 38.0
	pm.initial_velocity_min = 1.5
	pm.initial_velocity_max = 3.5
	pm.gravity = Vector3(0, -9.8, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	var curva := Curve.new()
	curva.add_point(Vector2(0, 1))
	curva.add_point(Vector2(1, 0.3))
	var ct := CurveTexture.new()
	ct.curve = curva
	pm.scale_curve = ct
	g.process_material = pm
	var malla := QuadMesh.new()
	malla.size = Vector2(0.035, 0.07)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.85, 0.93, 1.0, 0.75)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.roughness = 0.05
	m.metallic_specular = 1.0
	m.emission_enabled = true
	m.emission = Color(0.15, 0.18, 0.2)
	malla.material = m
	g.draw_pass_1 = malla
	g.visibility_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 4, 6))
	add_child(g)
	return g
