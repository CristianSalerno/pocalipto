## Lo que se ve y se oye al disparar: fogonazo (que alumbra de verdad), humo, estela, casquillo que
## rebota, agujero o polvo donde pega la bala, y los sonidos. Todo se crea UNA vez al cargar y se
## reutiliza: un tiro no crea ni materiales ni nodos (ver PLAN_RENDIMIENTO.md).
class_name EfectosDisparo
extends Node3D

const EfectosFisica = preload("res://scripts/3d/efectos_fisica.gd")

const CASQUILLOS := 16
const AGUJEROS := 64
const LLAMAS := 3
const VIDA_CASQUILLO := 9.0

var _luz: OmniLight3D
var _luz_queda := 0.0
var _luz_fuerza := 0.0
var _llama: Node3D
var _llama_mallas: Array[MeshInstance3D] = []
var _llama_materiales: Array[StandardMaterial3D] = []
var _llama_queda := 0.0
var _boca_viva := Callable()  # dónde está ahora la punta del arma: el fogonazo va pegado a ella
var _cuadro_tiro := 0  # para que el fogonazo se vea siempre, aunque el juego vaya lento
var _humos: Array[GPUParticles3D] = []
var _siguiente_humo := 0
var _estelas: Array[Dictionary] = []
var _siguiente_estela := 0
var _agujeros: Array[MeshInstance3D] = []
var _siguiente_agujero := 0
var _pegado: Array[Dictionary] = []  # de qué cuelga cada agujero (vacío: del suelo, que no se mueve)
var _casquillos: Array[Dictionary] = []
var _siguiente_casquillo := 0
var _voces: Array[AudioStreamPlayer3D] = []
var _siguiente_voz := 0
var _sonidos := {}
var clave := "pistola"  # el arma del tiro que viene (lo pone disparos.gd)


func _ready() -> void:
	name = "EfectosDisparo"
	_crear_luz_y_llama()
	_crear_humos()
	_crear_estelas()
	_crear_agujeros()
	_crear_casquillos()
	for i in 20:
		var v := AudioStreamPlayer3D.new()
		v.unit_size = 14.0
		v.max_distance = 160.0
		v.attenuation_filter_cutoff_hz = 12000.0
		add_child(v)
		_voces.append(v)
	for arma in Armas.ARMAS.values():
		for s in arma["sonidos"].values():
			if s is Array:
				for i in int(s[1]):
					_cargar("%s_%d" % [s[0], i + 1])
			else:
				_cargar(String(s))


func _cargar(nombre: String) -> void:
	var ruta := "res://assets/audio/sfx/%s.wav" % nombre
	if ResourceLoader.exists(ruta):
		_sonidos[nombre] = load(ruta)


# ------------------------------------------------------------------ lo que se llama desde fuera
## `dir` = hacia dónde mira el cañón. `fin` = dónde acaba la bala.
## `boca_viva` = función que da la punta del cañón mientras dura el fogonazo (vacía: se queda quieto).
func tiro(arma: Dictionary, boca: Vector3, dir: Vector3, fin: Vector3, tono := 1.0, boca_viva := Callable()) -> void:
	_boca_viva = boca_viva
	_cuadro_tiro = Engine.get_process_frames()
	_luz.global_position = boca + dir * 0.12 + Vector3(0, 0.05, 0)
	_luz.omni_range = float(arma["luz_radio"])
	_luz_fuerza = float(arma["luz"]) * randf_range(0.8, 1.15)
	_luz.light_energy = _luz_fuerza
	_luz.visible = true
	_luz_queda = 0.07
	# La llama no es igual en dos tiros
	_llama_queda = 0.045
	var mat := _llama_materiales[randi() % _llama_materiales.size()]
	var tam := float(arma["llama"]) * randf_range(0.7, 1.25)
	for m in _llama_mallas:
		m.material_override = mat
	_llama.global_transform = Transform3D(_mirando(dir).rotated(dir, randf() * TAU).scaled(Vector3.ONE * tam), boca)
	_llama.visible = true
	_soplar_humo(boca, dir)
	_lanzar_estela(boca, fin)
	sonar_tiro(arma, boca, tono)


func _soplar_humo(boca: Vector3, dir: Vector3) -> void:
	var h := _humos[_siguiente_humo]
	_siguiente_humo = (_siguiente_humo + 1) % _humos.size()
	h.global_position = boca + dir * 0.05
	(h.process_material as ParticleProcessMaterial).direction = (dir + Vector3.UP * 0.25).normalized()
	h.restart()


func _lanzar_estela(boca: Vector3, fin: Vector3) -> void:
	var largo := boca.distance_to(fin)
	if largo > 2.5:
		var e := _estelas[_siguiente_estela]
		_siguiente_estela = (_siguiente_estela + 1) % _estelas.size()
		e.desde = boca
		e.dir = (fin - boca) / largo
		e.largo = largo
		e.va = 1.2
		e.nodo.visible = true
		_poner_estela(e)


## EL SONIDO DEL TIRO: el único sitio donde se pide. `clave` (abajo) dice de qué arma es.
func sonar_tiro(arma: Dictionary, boca: Vector3, tono := 1.0) -> void:
	var s: Array = arma["sonidos"]["tiro"]
	sonar("%s_%d" % [s[0], randi() % int(s[1]) + 1], boca, 6.0, tono * randf_range(0.97, 1.03))


## Suelta el casquillo por la derecha del arma. `empuje` = la velocidad de quien dispara.
func casquillo(arma: Dictionary, donde: Vector3, dir: Vector3, suelo: float, empuje := Vector3.ZERO) -> void:
	var c := _casquillos[_siguiente_casquillo]
	_siguiente_casquillo = (_siguiente_casquillo + 1) % CASQUILLOS
	var der := dir.cross(Vector3.UP).normalized()
	c.vel = empuje + der * randf_range(1.5, 2.3) + Vector3.UP * randf_range(1.5, 2.2) - dir * randf_range(0.1, 0.7)
	c.giro = Vector3(randf_range(-28, 28), randf_range(-28, 28), randf_range(-28, 28))
	c.suelo = suelo + 0.005
	c.vida = VIDA_CASQUILLO
	c.botes = 0
	c.sonidos = arma["sonidos"]["casquillo"]
	c.nodo.global_transform = Transform3D(_mirando(dir).scaled(Vector3.ONE * float(arma["casquillo"]) / 0.019), donde)
	c.nodo.visible = true


## La bala pega en algo duro: deja un agujero (si es algo quieto), polvo y alguna chispa.
## `cuerpo` y `forma` = en qué pegó: si es una puerta, el agujero se abre con ella, y si se rompe, se va.
func impacto(punto: Vector3, normal: Vector3, quieto: bool, metal: bool, cuerpo: CollisionObject3D = null, forma := -1) -> void:
	var fisica = EfectosFisica.de(self)
	if fisica:
		if metal:
			fisica.chispas(punto, normal, 0.35)
		else:
			fisica.polvo(punto, 0.3)
	if quieto:
		_poner_agujero(punto, normal, cuerpo, forma)


func _poner_agujero(punto: Vector3, normal: Vector3, cuerpo: CollisionObject3D, forma: int) -> MeshInstance3D:
	var a := _agujeros[_siguiente_agujero]
	var n := _siguiente_agujero
	_siguiente_agujero = (_siguiente_agujero + 1) % AGUJEROS
	a.global_transform = Transform3D(_mirando(normal).rotated(normal, randf() * TAU).scaled(Vector3.ONE * randf_range(0.8, 1.2)),
			punto + normal * 0.006)
	a.visible = true
	_pegado[n] = {}
	if cuerpo:
		var de: Node3D = cuerpo
		var hoja := cuerpo.get("bisagra") as Node3D  # una puerta: lo que gira es la hoja, no el choque
		if hoja:
			de = hoja
		elif forma >= 0 and forma < _formas(cuerpo):
			var f := cuerpo.shape_owner_get_owner(cuerpo.shape_find_owner(forma)) as Node3D
			if f:
				de = f
		_pegado[n] = {"cuerpo": cuerpo, "de": de, "donde": de.global_transform, "se_ve": cuerpo.is_visible_in_tree(),
				"rel": de.global_transform.affine_inverse() * a.global_transform}
	return a


func _formas(cuerpo: CollisionObject3D) -> int:
	var n := 0
	for d in cuerpo.get_shape_owners():
		n += cuerpo.shape_owner_get_shape_count(d)
	return n


## El agujero va con lo que tiene detrás; si eso se rompe, se quita o se esconde, el agujero también
## (antes quedaba flotando en el aire).
func _cuidar_agujero(i: int) -> void:
	var p := _pegado[i]
	if p.is_empty():
		return
	var sigue: bool = is_instance_valid(p.cuerpo) and is_instance_valid(p.de) and p.de.is_inside_tree() \
			and not p.cuerpo.is_queued_for_deletion() and p.cuerpo.collision_layer != 0 \
			and (p.cuerpo.is_visible_in_tree() or not p.se_ve) \
			and not (p.de is CollisionShape3D and p.de.disabled)
	if not sigue:
		_agujeros[i].visible = false
		_pegado[i] = {}
	elif p.de.global_transform != p.donde:
		p.donde = p.de.global_transform
		_agujeros[i].global_transform = p.donde * p.rel


func sonar(nombre: String, punto: Vector3, db := 0.0, tono := 1.0) -> void:
	if not Fisica.on("sonido") or not _sonidos.has(nombre):
		return
	var v := _voces[_siguiente_voz]
	_siguiente_voz = (_siguiente_voz + 1) % _voces.size()
	v.stream = _sonidos[nombre]
	v.global_position = punto
	v.volume_db = db
	v.pitch_scale = tono
	v.play()


# ------------------------------------------------------------------ cada fotograma
func _process(delta: float) -> void:
	var recien := Engine.get_process_frames() - _cuadro_tiro < 2
	if recien:
		delta = minf(delta, 0.01)
	if _llama_queda > 0.0 and _boca_viva.is_valid():
		var ahora: Vector3 = _boca_viva.call()
		_luz.global_position += ahora - _llama.global_position
		_llama.global_position = ahora
	if _luz_queda > 0.0:
		_luz_queda -= delta
		_luz.light_energy = _luz_fuerza * clampf(_luz_queda / 0.05, 0.0, 1.0)
		if _luz_queda <= 0.0:
			_luz.visible = false
	if _llama_queda > 0.0:
		_llama_queda -= delta
		if _llama_queda <= 0.0:
			_llama.visible = false
	for e in _estelas:
		if e.nodo.visible:
			e.va += delta * 260.0
			if e.va >= e.largo:
				e.nodo.visible = false
			else:
				_poner_estela(e)
	for i in AGUJEROS:
		if _agujeros[i].visible:
			_cuidar_agujero(i)
	for c in _casquillos:
		if c.vida > 0.0:
			_mover_casquillo(c, minf(delta, 0.05))


func _poner_estela(e: Dictionary) -> void:
	var cola: float = maxf(0.6, e.va - 3.5)
	var punta: float = minf(e.largo, e.va + 0.6)
	e.nodo.global_transform = Transform3D(_mirando(e.dir) * Basis.from_scale(Vector3(1, 1, punta - cola)),
			e.desde + e.dir * (cola + punta) * 0.5)


func _mover_casquillo(c: Dictionary, delta: float) -> void:
	c.vida -= delta
	var n: MeshInstance3D = c.nodo
	if c.vida <= 0.0:
		n.visible = false
		return
	if c.botes >= 4:
		return  # ya está quieto en el suelo
	c.vel.y -= 9.8 * delta
	n.global_position += c.vel * delta
	var g: Vector3 = c.giro
	if g.length() > 0.1:
		n.global_basis = Basis(g.normalized(), g.length() * delta) * n.global_basis
	if n.global_position.y <= c.suelo and c.vel.y < 0.0:
		n.global_position.y = c.suelo
		c.botes += 1
		if c.botes <= 2:
			sonar("%s_%d" % [c.sonidos[0], randi() % int(c.sonidos[1]) + 1], n.global_position,
					-9.0 - 7.0 * (c.botes - 1), randf_range(0.93, 1.08))
		c.vel = Vector3(c.vel.x * 0.5, -c.vel.y * 0.36, c.vel.z * 0.5)
		c.giro *= 0.55
		if c.botes >= 4:  # queda tumbado
			var eje := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1.01)).normalized()
			n.global_basis = _mirando(eje).scaled(n.global_basis.get_scale())


## Una base con -Z hacia `dir`.
static func _mirando(dir: Vector3) -> Basis:
	return Basis.looking_at(dir, Vector3.RIGHT if absf(dir.y) > 0.98 else Vector3.UP)


# ------------------------------------------------------------------ crear las piezas (al cargar)
func _malla(malla: Mesh, material: Material, padre: Node3D) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malla
	m.material_override = material
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(m)
	return m


func _luminoso(textura: Texture2D, color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_texture = textura
	m.albedo_color = color
	m.disable_receive_shadows = true
	return m


func _crear_luz_y_llama() -> void:
	_luz = OmniLight3D.new()
	_luz.light_color = Color(1.0, 0.74, 0.4)
	_luz.omni_attenuation = 1.3
	_luz.visible = false
	add_child(_luz)
	_llama = Node3D.new()
	_llama.visible = false
	add_child(_llama)
	for i in LLAMAS:
		_llama_materiales.append(_luminoso(_dibujo_llama(i + 5), Color(2.6, 1.9, 1.1)))
	# De frente, una estrella; de lado, dos lenguas cruzadas que salen del cañón
	var frente := QuadMesh.new()
	frente.size = Vector2(1.0, 1.0)
	_malla(frente, _llama_materiales[0], _llama).position.z = -0.08
	for i in 2:
		var lengua := QuadMesh.new()
		lengua.size = Vector2(0.55, 1.5)
		var m := _malla(lengua, _llama_materiales[0], _llama)
		m.basis = Basis(Vector3.FORWARD, PI / 2 * i) * Basis(Vector3.RIGHT, -PI / 2)
		m.position.z = -0.45
	for m in _llama.get_children():
		_llama_mallas.append(m)


## Estrella irregular: blanca en el centro, naranja en las puntas.
static func _dibujo_llama(semilla: int) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla
	var puntas: Array[Vector2] = []  # ángulo, largo
	var n := rng.randi_range(5, 7)
	for i in n:
		puntas.append(Vector2(TAU * (i + rng.randf_range(-0.3, 0.3)) / n, rng.randf_range(0.45, 0.98)))
	var img := Image.create(96, 96, true, Image.FORMAT_RGBA8)
	for y in 96:
		for x in 96:
			var p := Vector2(x - 47.5, y - 47.5) / 47.5
			var r := p.length()
			var fuerza := exp(-r * r * 16.0) * 1.1
			for punta in puntas:
				var lejos := absf(angle_difference(p.angle(), punta.x)) * r
				var ancho := 0.13 * maxf(0.0, 1.0 - r / punta.y)
				if ancho > 0.0:
					fuerza += exp(-pow(lejos / ancho, 2.0) * 1.6) * (1.0 - r / punta.y) * 0.9
			fuerza = clampf(fuerza, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, lerpf(0.45, 1.0, fuerza), lerpf(0.1, 0.85, fuerza * fuerza), fuerza))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Mancha redonda y suave (humo).
static func _dibujo_suave() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.02)
	return t


func _crear_humos() -> void:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _dibujo_suave()
	mat.albedo_color = Color(0.75, 0.74, 0.72)
	mat.roughness = 1.0
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	mat.backlight_enabled = true   # el humo deja pasar la luz: si no, tapa el fogonazo como una mancha oscura
	mat.backlight = Color(1, 1, 1)
	var cuadro := QuadMesh.new()
	cuadro.size = Vector2(0.16, 0.16)
	cuadro.material = mat
	var crece := Curve.new()
	crece.add_point(Vector2(0, 0.25))
	crece.add_point(Vector2(1, 1.0))
	var tam := CurveTexture.new()
	tam.curve = crece
	var apaga := Gradient.new()
	apaga.set_color(0, Color(1, 1, 1, 0.22))
	apaga.set_color(1, Color(1, 1, 1, 0.0))
	var color := GradientTexture1D.new()
	color.gradient = apaga
	for i in 4:
		var p := GPUParticles3D.new()
		p.amount = 7
		p.lifetime = 0.7
		p.one_shot = true
		p.explosiveness = 0.92
		p.emitting = false
		p.draw_pass_1 = cuadro
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.visibility_aabb = AABB(Vector3.ONE * -2, Vector3.ONE * 4)
		var pm := ParticleProcessMaterial.new()
		pm.spread = 16.0
		pm.initial_velocity_min = 0.4
		pm.initial_velocity_max = 1.7
		pm.damping_min = 2.0
		pm.damping_max = 3.0
		pm.gravity = Vector3(0, 0.35, 0)
		pm.scale_min = 0.7
		pm.scale_max = 1.3
		pm.scale_curve = tam
		pm.color_ramp = color
		p.process_material = pm
		add_child(p)
		_humos.append(p)


func _crear_estelas() -> void:
	var caja := BoxMesh.new()
	caja.size = Vector3(0.009, 0.009, 1.0)
	var mat := _luminoso(null, Color(1.0, 0.82, 0.5, 0.3))
	for i in 4:
		var n := _malla(caja, mat, self)
		n.visible = false
		_estelas.append({"nodo": n, "desde": Vector3.ZERO, "dir": Vector3.FORWARD, "largo": 0.0, "va": 0.0})


func _crear_agujeros() -> void:
	var img := Image.create(32, 32, true, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var r := Vector2(x - 15.5, y - 15.5).length() / 15.5
			var hondo := 1.0 - smoothstep(0.22, 0.34, r)
			var borde := (1.0 - smoothstep(0.4, 1.0, r)) * 0.45
			img.set_pixel(x, y, Color(0.03, 0.03, 0.03).lerp(Color(0.34, 0.32, 0.29), 1.0 - hondo) * Color(1, 1, 1, 0)
					+ Color(0, 0, 0, maxf(hondo, borde)))
	img.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var cuadro := QuadMesh.new()
	cuadro.size = Vector2(0.05, 0.05)
	for i in AGUJEROS:
		var n := _malla(cuadro, mat, self)
		n.visible = false
		n.visibility_range_end = 25.0
		_agujeros.append(n)
		_pegado.append({})


func _crear_casquillos() -> void:
	var tubo := CylinderMesh.new()
	tubo.top_radius = 0.0049
	tubo.bottom_radius = 0.0052
	tubo.height = 0.019
	tubo.radial_segments = 10
	tubo.rings = 0
	# Tumbado a lo largo de Z
	var malla := ArrayMesh.new()
	var st := SurfaceTool.new()
	st.append_from(tubo, 0, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO))
	st.commit(malla)
	var laton := StandardMaterial3D.new()
	laton.albedo_color = Color(0.86, 0.63, 0.27)
	laton.metallic = 0.75
	laton.roughness = 0.3
	for i in CASQUILLOS:
		var n := _malla(malla, laton, self)
		n.visible = false
		n.visibility_range_end = 20.0
		_casquillos.append({"nodo": n, "vel": Vector3.ZERO, "giro": Vector3.ZERO, "suelo": 0.0, "vida": 0.0, "botes": 0, "sonidos": ["casquillo", 4]})
