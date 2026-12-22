class_name EfectosVehiculo
extends Node3D
## Lo que sale de un vehículo cuando le va mal: pedazos volando, vidrios, humo y fuego.
## Hay uno solo para todo el mundo. Los materiales y las mallas se crean una vez y se comparten.

const PEDAZOS_MAX := 14
const PEDAZO_DURA := 40.0
const LLUVIAS := 5  # cuántas roturas de vidrio a la vez

var _pedazos: Array[Dictionary] = []
var _lluvias: Array[CPUParticles3D] = []
var _turno := 0

static var _mat_humo: StandardMaterial3D
static var _mat_fuego: StandardMaterial3D
static var _mat_trizas: StandardMaterial3D
static var _malla_humo: QuadMesh
static var _malla_fuego: QuadMesh
static var _malla_triza: PrismMesh


static func de(nodo: Node) -> EfectosVehiculo:
	if not nodo.is_inside_tree():
		return null
	var ya := nodo.get_tree().get_first_node_in_group("efectos_vehiculo")
	if ya and not ya.is_queued_for_deletion():
		return ya
	var nuevo := EfectosVehiculo.new()
	nuevo.name = "EfectosVehiculo"
	nodo.get_parent().add_child(nuevo)
	return nuevo


func _init() -> void:
	add_to_group("efectos_vehiculo")
	_materiales()
	for i in LLUVIAS:
		var p := CPUParticles3D.new()
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 0.95
		p.amount = 34
		p.lifetime = 1.1
		p.mesh = _malla_triza
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(0.35, 0.2, 0.35)
		p.direction = Vector3.UP
		p.spread = 75.0
		p.initial_velocity_min = 1.0
		p.initial_velocity_max = 3.6
		p.angular_velocity_min = -500.0
		p.angular_velocity_max = 500.0
		p.angle_max = 360.0
		p.scale_amount_min = 0.4
		p.scale_amount_max = 1.4
		p.gravity = Vector3(0, -9.8, 0)
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		_lluvias.append(p)


static func _redondel(centro: Color, medio: Color) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([centro, medio, Color(medio.r, medio.g, medio.b, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	return t


static func _materiales() -> void:
	if _mat_humo:
		return
	_mat_humo = StandardMaterial3D.new()
	_mat_humo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_humo.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_mat_humo.vertex_color_use_as_albedo = true
	_mat_humo.albedo_texture = _redondel(Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.3))
	_mat_humo.roughness = 1.0
	_mat_humo.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_fuego = _mat_humo.duplicate()
	_mat_fuego.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_fuego.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mat_fuego.albedo_texture = _redondel(Color(1.0, 0.85, 0.5, 1.0), Color(1.0, 0.42, 0.1, 0.5))
	_mat_trizas = StandardMaterial3D.new()
	_mat_trizas.albedo_color = Color(0.72, 0.86, 0.85, 0.75)
	_mat_trizas.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_trizas.roughness = 0.08
	_mat_trizas.metallic_specular = 0.9
	_mat_trizas.cull_mode = BaseMaterial3D.CULL_DISABLED
	_malla_humo = QuadMesh.new()
	_malla_humo.material = _mat_humo
	_malla_fuego = QuadMesh.new()
	_malla_fuego.material = _mat_fuego
	_malla_triza = PrismMesh.new()
	_malla_triza.size = Vector3(0.045, 0.05, 0.005)
	_malla_triza.material = _mat_trizas


## Se rompe un vidrio.
func vidrio(punto: Vector3, empuje := Vector3.ZERO) -> void:
	var p := _lluvias[_turno % LLUVIAS]
	_turno += 1
	p.global_position = punto
	p.direction = (Vector3.UP * 1.5 + empuje.limit_length(4.0)).normalized()
	p.restart()


## Una pieza se suelta y sale volando (rebota, rueda un poco y se queda tirada un rato).
func pedazo(malla: MeshInstance3D, donde: Transform3D, empuje: Vector3) -> void:
	add_child(malla)
	malla.global_transform = donde
	malla.visibility_range_end = 90.0
	var caja := malla.get_aabb()
	var suelo := 0.0
	if MundoVivo.has_method("altura"):
		suelo = MundoVivo.altura(donde.origin)
	_pedazos.append({
		"nodo": malla, "vel": empuje + Vector3(randf_range(-1, 1), randf_range(1.5, 3.2), randf_range(-1, 1)),
		"giro": Vector3(randf_range(-6, 6), randf_range(-4, 4), randf_range(-6, 6)),
		"centro": caja.get_center(), "grosor": maxf(caja.size[caja.size.min_axis_index()] * 0.5, 0.03),
		"suelo": suelo, "quieto": false, "edad": 0.0})
	while _pedazos.size() > PEDAZOS_MAX:
		var viejo: Dictionary = _pedazos.pop_front()
		viejo.nodo.queue_free()


func _process(delta: float) -> void:
	for i in range(_pedazos.size() - 1, -1, -1):
		var p := _pedazos[i]
		p.edad += delta
		var n: MeshInstance3D = p.nodo
		if p.edad > PEDAZO_DURA:
			n.queue_free()
			_pedazos.remove_at(i)
			continue
		if p.quieto:
			continue
		p.vel.y -= 9.8 * delta
		var centro: Vector3 = n.global_transform * p.centro
		var nuevo: Vector3 = centro + p.vel * delta
		var piso: float = p.suelo + p.grosor
		if nuevo.y < piso:
			nuevo.y = piso
			if absf(p.vel.y) < 1.2:
				p.vel = p.vel.lerp(Vector3.ZERO, 1.0 - exp(-7.0 * delta))
				p.vel.y = 0.0
				p.giro = p.giro.lerp(Vector3.ZERO, 1.0 - exp(-14.0 * delta))
				if p.vel.length() < 0.15:
					p.quieto = true
			else:
				p.vel = Vector3(p.vel.x * 0.6, -p.vel.y * 0.32, p.vel.z * 0.6)
				p.giro *= 0.55
		var b := n.global_transform.basis
		if p.giro.length() > 0.01:
			b = Basis(p.giro.normalized(), p.giro.length() * delta) * b
		n.global_transform = Transform3D(b, nuevo - b * p.centro)


## Humo o fuego pegado a un vehículo. `clase`: "blanco", "negro" o "fuego".
static func columna(padre: Node3D, donde: Vector3, clase: String) -> Node3D:
	_materiales()
	var raiz := Node3D.new()
	raiz.position = donde
	padre.add_child(raiz)
	if clase == "fuego":
		var f := _emisor(_malla_fuego, 26, 0.75, Vector3(0.45, 0.1, 0.45), 1.3, 2.6)
		f.scale_amount_min = 0.45
		f.scale_amount_max = 1.0
		f.color_ramp = _rampa([Color(1, 0.9, 0.6, 0.0), Color(1, 0.75, 0.35, 0.95), Color(0.9, 0.2, 0.05, 0.0)])
		raiz.add_child(f)
		var luz := OmniLight3D.new()
		luz.name = "Luz"
		luz.light_color = Color(1.0, 0.5, 0.18)
		luz.omni_range = 9.0
		luz.light_energy = 2.6
		luz.shadow_enabled = false
		luz.distance_fade_enabled = true
		luz.distance_fade_begin = 45.0
		luz.distance_fade_length = 15.0
		luz.position.y = 0.7
		raiz.add_child(luz)
	var h := _emisor(_malla_humo, 22 if clase != "blanco" else 14, 2.6 if clase != "blanco" else 1.7, Vector3(0.2, 0.05, 0.2), 1.0, 2.2)
	h.scale_amount_min = 0.7
	h.scale_amount_max = 1.5
	h.angle_max = 360.0
	var c := Color(0.85, 0.86, 0.88, 0.45) if clase == "blanco" else Color(0.05, 0.05, 0.055, 0.8)
	h.color_ramp = _rampa([Color(c, 0.0), c, Color(c, 0.0)])
	if clase == "fuego":
		h.position.y = 0.8
	raiz.add_child(h)
	return raiz


static func _emisor(malla: Mesh, cuantas: int, dura: float, caja: Vector3, v1: float, v2: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = malla
	p.amount = cuantas
	p.lifetime = dura
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = caja
	p.direction = Vector3.UP
	p.spread = 14.0
	p.gravity = Vector3(0.25, 0.4, 0.1)
	p.initial_velocity_min = v1
	p.initial_velocity_max = v2
	p.scale_amount_curve = _crece()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_range_end = 110.0
	return p


static var _curva_crece: Curve
static func _crece() -> Curve:
	if _curva_crece == null:
		_curva_crece = Curve.new()
		_curva_crece.add_point(Vector2(0, 0.35))
		_curva_crece.add_point(Vector2(1, 1.0))
	return _curva_crece


static func _rampa(colores: Array) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	g.colors = PackedColorArray(colores)
	return g


## Deja de salir: lo que ya está en el aire se va solo.
static func parar(columna_: Node3D) -> void:
	if columna_ == null:
		return
	for h in columna_.get_children():
		if h is CPUParticles3D:
			h.emitting = false
		else:
			h.visible = false
	columna_.get_tree().create_timer(3.0).timeout.connect(columna_.queue_free)
