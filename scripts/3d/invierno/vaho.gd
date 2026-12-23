class_name Vaho
extends Node3D
## VAHO Y HUMO DE BOCA (MS-06 y MS-08): bocanadas blandas que salen de la boca, suben y se deshacen.
## Hay unas pocas y se reparten: soplar(...) coge la que lleve más tiempo libre.
## Lo usan el frío (respirar), el cigarrillo (humo de la calada) y el vodka (eructo).

const CUANTAS := 10

var _lista: Array[CPUParticles3D] = []
var _i := 0
static var _malla: QuadMesh


func _ready() -> void:
	if _malla == null:
		_malla = QuadMesh.new()
		_malla.size = Vector2(0.16, 0.16)
		var m := ShaderMaterial.new()
		m.shader = preload("res://assets/shaders/humo.gdshader")
		m.set_shader_parameter("mancha", _mancha())
		_malla.material = m
	var crece := Curve.new()
	crece.max_value = 1.0
	crece.add_point(Vector2(0, 0.18))
	crece.add_point(Vector2(0.35, 0.62))
	crece.add_point(Vector2(1, 1))
	var tono := Gradient.new()
	# Los puntos, todos de una vez: con set_color y add_point mezclados quedaba uno negro y el humo salía negro.
	tono.offsets = PackedFloat32Array([0.0, 0.12, 0.5, 1.0])
	tono.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
	for i in CUANTAS:
		var p := CPUParticles3D.new()
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 0.55
		p.amount = 9
		p.local_coords = false
		p.mesh = _malla
		p.spread = 13.0
		p.gravity = Vector3(0, 0.16, 0)
		p.damping_min = 0.55
		p.damping_max = 0.9
		p.angle_max = 360.0
		p.angular_velocity_min = -25.0
		p.angular_velocity_max = 25.0
		p.scale_amount_curve = crece
		p.color_ramp = tono
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		_lista.append(p)


## Una mancha redonda y borrosa con grumos (hecha aquí, sin archivos).
static func _mancha() -> ImageTexture:
	var ruido := FastNoiseLite.new()
	ruido.seed = 7
	ruido.frequency = 0.045
	var img := Image.create(64, 64, true, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var d := Vector2(x - 31.5, y - 31.5).length() / 31.5
			var a := pow(clampf(1.0 - d, 0.0, 1.0), 1.5) * clampf(0.72 + ruido.get_noise_2d(x, y) * 1.1, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## cuanto: 1 = bocanada de frío normal; 2 = calada entera. dura: segundos hasta deshacerse.
func soplar(boca: Vector3, hacia: Vector3, cuanto := 1.0, dura := 1.5, color := Color(0.9, 0.93, 0.97), lleva := Vector3.ZERO) -> void:
	_i = (_i + 1) % CUANTAS
	var p := _lista[_i]
	p.emitting = false
	p.global_position = boca
	p.direction = (hacia * 0.55 * cuanto + Vector3(0, 0.05, 0) + lleva).normalized()
	var v := 0.5 * sqrt(cuanto) + lleva.length()
	p.initial_velocity_min = v * 0.65
	p.initial_velocity_max = v * 1.15
	p.lifetime = dura
	p.scale_amount_min = 1.1 * sqrt(cuanto)
	p.scale_amount_max = 2.1 * sqrt(cuanto)
	var b := brillo()
	p.color = Color(color.r * b, color.g * b, color.b * b, clampf(0.23 * cuanto, 0.05, 0.55) * color.a)
	p.gravity = Vector3(0, 0.16, 0)
	if lleva.y < -1.0:  # no es humo: cae
		p.gravity = Vector3(0, -7.0, 0)
		p.scale_amount_min = 0.35
		p.scale_amount_max = 0.8
		p.color.a = 0.95
	p.restart()


## Cuánta luz recibe el humo aquí (de noche casi nada, para que no brille solo).
func brillo() -> float:
	var m = get_parent().get("mundo")
	var r = m.get("reloj") if m else null
	return lerpf(0.09, 0.8, clampf(r.luz_del_dia(), 0.0, 1.0)) if r else 0.6
