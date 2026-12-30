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

const Ondas = preload("res://scripts/3d/agua_ondas.gd")
const OlasBlender = preload("res://scripts/3d/mar/olas_blender.gd")
const SHADER_ANTES := preload("res://shaders/agua.gdshader")
const SHADER_BLENDER := preload("res://shaders/agua_blender.gdshader")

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
var _vivas: Ondas  # las ondas que se mueven de verdad, cerca del jugador (null si no se puede)
var _blender := false  # con el agua nueva puesta
var _perfiles := {}  # modelo de barco → {z0, z1, mangas}


func _ready() -> void:
	add_to_group("agua")
	process_mode = Node.PROCESS_MODE_PAUSABLE
	for i in 16:
		_ondas.append(Vector4.ZERO)
	material = ShaderMaterial.new()
	OlasBlender.vestir(material)
	material.shader = SHADER_ANTES
	material.set_shader_parameter("normal_a", _textura_normal(7, 0.018, 6.0))
	material.set_shader_parameter("normal_b", _textura_normal(19, 0.045, 3.0))
	material.set_shader_parameter("ruido_espuma", _textura_ruido(31))
	material.set_shader_parameter("causticas", _textura_causticas())
	if Ondas.se_puede():
		_vivas = Ondas.new()
		add_child(_vivas)
		material.set_shader_parameter("ondas_vivas", _vivas.textura)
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
			if r.x > 0.0 or r.y != 0.0:  # (piscina vacía o helada: sin agua, pero pisas más abajo o más arriba)
				return r
	if mundo_grande and is_instance_valid(mundo_grande):
		if mundo_grande.costa and p.y > 0.6:
			return Vector2.ZERO  # encima de un puente o de un muelle
		return mundo_grande.agua_en(p.x, p.z)
	return Vector2.ZERO


func profundidad(p: Vector3) -> float:
	return en(p).x


# ---------------------------------------------------------------- ondas y salpicaduras

## Un anillo que se abre en el agua desde p.
func onda(p: Vector3, fuerza := 1.0) -> void:
	_ondas[_siguiente_onda] = Vector4(p.x, p.z, t, fuerza)
	_siguiente_onda = (_siguiente_onda + 1) % _ondas.size()
	if _vivas and _blender:
		_vivas.gota(p, fuerza)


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
	_nueva(delta)
	_cascos()


## El agua de Blender (interruptor "agua_blender"): se cambia el shader sin tocar nada más.
func _nueva(delta: float) -> void:
	var si := Fisica.on("agua_blender")
	if si != _blender:
		_blender = si
		material.shader = SHADER_BLENDER if si else SHADER_ANTES
	if not si or mundo == null:
		return
	var sol: DirectionalLight3D = mundo.get("sol")
	if sol:
		material.set_shader_parameter("dir_sol", sol.global_basis.z)
	var lluvia := 0.0
	if mundo.get("clima"):
		lluvia = clampf(mundo.clima.valor("lluvia"), 0.0, 1.0)
	material.set_shader_parameter("lluvia", lluvia)
	var j: Node3D = mundo.get("jugador")
	if _vivas == null or j == null:
		return
	var centro := j.global_position
	for i in 2:
		var e := _estelas[i]
		if e.z > 0.0:
			_vivas.cuerpo("pies%d" % i, e.x, e.y, e.w, 0.03 + 0.09 * e.z)
	for b: Node3D in get_tree().get_nodes_in_group("barcos"):
		var o := b.global_position
		if o.distance_squared_to(centro) > 150.0 or not _perfiles.has(b.modelo):
			continue
		var p: Dictionary = _perfiles[b.modelo]
		var manga: float = Array(p.mangas).max()
		for k in 3:  # proa, medio y popa
			var q := b.global_transform * Vector3(0, 0, lerpf(p.z0, p.z1, 0.2 + 0.3 * k))
			_vivas.cuerpo("%d_%d" % [b.get_instance_id(), k], q.x, q.z, maxf(manga, 0.4), 0.11)
	_vivas.avanzar(delta, centro, lluvia)
	material.set_shader_parameter("zona_ondas", _vivas.zona)


## Le dice al agua dónde están los (hasta 4) barcos más cercanos, para que no se vea dentro de ellos.
func _cascos() -> void:
	var cam := get_viewport().get_camera_3d()
	var barcos := get_tree().get_nodes_in_group("barcos")
	if cam == null or barcos.is_empty():
		material.set_shader_parameter("cuantos_cascos", 0)
		return
	# Con la pantalla de carga delante, los perfiles de todos los modelos: sacar uno cuesta 30-45 ms
	# y a mitad de partida (al acercarse al primer barco de cada modelo) era un tirón
	if mundo and mundo.has_method("precalentando") and mundo.precalentando():
		for b in barcos:
			if b.dibujo != null and not _perfiles.has(b.modelo):
				_perfiles[b.modelo] = _perfil(b.dibujo)
	var ojo := cam.global_position
	barcos = barcos.filter(func(b: Node3D) -> bool: return b.global_position.distance_squared_to(ojo) < 10000.0)
	barcos.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_squared_to(ojo) < b.global_position.distance_squared_to(ojo))
	var donde: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
	var largo: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
	var mangas := PackedFloat32Array()
	mangas.resize(64)
	var n := mini(barcos.size(), 4)
	for i in n:
		var b: Node3D = barcos[i]
		if not _perfiles.has(b.modelo):
			_perfiles[b.modelo] = _perfil(b.dibujo)
		var p: Dictionary = _perfiles[b.modelo]
		var tr: Transform3D = b.get_global_transform_interpolated()
		var g := tr.basis.get_euler().y
		donde[i] = Vector4(tr.origin.x, tr.origin.z, sin(g), cos(g))
		largo[i] = Vector4(p.z0, p.z1, 0, 0)
		for k in 16:
			mangas[i * 16 + k] = p.mangas[k]
	material.set_shader_parameter("cuantos_cascos", n)
	material.set_shader_parameter("cascos", donde)
	material.set_shader_parameter("cascos_z", largo)
	material.set_shader_parameter("mangas", mangas)


## El contorno del casco a la altura del agua: corta la malla del barco con un plano y apunta el
## medio ancho en 16 cortes a lo largo. Se calcula una vez por modelo.
func _perfil(dibujo: Node3D) -> Dictionary:
	const ALTO := 0.04
	var tramos: Array[PackedVector2Array] = []
	var z0 := INF
	var z1 := -INF
	for nombre in dibujo.piezas:
		var pieza: MeshInstance3D = dibujo.piezas[nombre]
		var tr: Transform3D = dibujo.global_transform.affine_inverse() * pieza.global_transform
		var v := pieza.mesh.get_faces()
		for i in range(0, v.size(), 3):
			var t3 := [tr * v[i], tr * v[i + 1], tr * v[i + 2]]
			var corte := PackedVector2Array()
			for k in 3:
				var a: Vector3 = t3[k]
				var b: Vector3 = t3[(k + 1) % 3]
				if (a.y < ALTO) != (b.y < ALTO):
					var q := a.lerp(b, (ALTO - a.y) / (b.y - a.y))
					corte.append(Vector2(absf(q.x), q.z))
			if corte.size() == 2:
				tramos.append(corte)
				z0 = minf(z0, minf(corte[0].y, corte[1].y))
				z1 = maxf(z1, maxf(corte[0].y, corte[1].y))
	var mangas := PackedFloat32Array()
	mangas.resize(16)
	if tramos.is_empty():
		return {"z0": 0.0, "z1": 1.0, "mangas": mangas}
	for c in tramos:
		for paso in 9:
			var q := c[0].lerp(c[1], paso / 8.0)
			var k := (q.y - z0) / maxf(z1 - z0, 0.01) * 15.0
			for j: int in [int(k), mini(int(k) + 1, 15)]:
				if absf(k - j) < 0.55:
					mangas[j] = maxf(mangas[j], q.x)
	for j in 16:
		mangas[j] = maxf(mangas[j] - 0.025, 0.0)  # un pelo hacia adentro, tapado por el borde
	return {"z0": z0, "z1": z1, "mangas": mangas}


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
