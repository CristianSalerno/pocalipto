class_name VaporCafe
extends CPUParticles3D
## El vapor del café (DE-01): lo usan el vaso de la mano y los que están sobre una mesa.
## Usa la malla y el material del vaho del frío, que son los mismos para todos.

const LEJOS := 12.0  # más allá no se ve: ni se calcula

static var brillo := 1.0  # la luz que hay (la pone scripts/modulos/vicios.gd): de noche el vapor no brilla
static var _curva: Curve
static var _tinte: Gradient

@export var solo := true  # sobre una mesa: echa vapor por su cuenta si hay alguien cerca
var _espera := 0.0


func _init() -> void:
	emitting = false
	amount = 9
	lifetime = 1.5
	local_coords = false
	direction = Vector3.UP
	spread = 7.0
	gravity = Vector3(0.015, 0.03, 0)
	initial_velocity_min = 0.06
	initial_velocity_max = 0.1
	emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	emission_sphere_radius = 0.014
	angle_max = 360.0
	scale_amount_min = 0.3
	scale_amount_max = 0.5
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _curva == null:
		_curva = Curve.new()
		_curva.add_point(Vector2(0, 0.25))
		_curva.add_point(Vector2(1, 1))
		_tinte = Gradient.new()
		_tinte.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
		_tinte.colors = PackedColorArray([Color(0.86, 0.85, 0.82, 0.0), Color(0.86, 0.85, 0.82, 0.3), Color(0.86, 0.85, 0.82, 0.0)])
	scale_amount_curve = _curva
	color_ramp = _tinte


func _ready() -> void:
	mesh = Vaho._malla
	_espera = randf() * 0.5
	set_process(solo)


func _process(delta: float) -> void:
	_espera -= delta
	if _espera > 0.0:
		return
	_espera = 0.5
	var c := get_viewport().get_camera_3d()
	emitting = c != null and mesh != null and is_visible_in_tree() and c.global_position.distance_to(global_position) < LEJOS
	color = Color(brillo, brillo, brillo)
