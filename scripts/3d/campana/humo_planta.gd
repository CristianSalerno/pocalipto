extends MeshInstance3D
## El humo de la planta en el horizonte: la pista de adónde hay que ir. Es un solo cartel que se pone
## siempre entre la cámara y la planta, del tamaño que se vería de verdad. De cerca desaparece (allí está el humo de la planta).

const ANCHO := 300.0  # metros, puesto en la planta
const ALTO := 330.0
const CERCA := 260.0
const LEJOS := 420.0

var mundo: Node3D
var modulo: Node3D
var _mat: ShaderMaterial


func _ready() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(ANCHO, ALTO)
	q.center_offset = Vector3(ANCHO * 0.1, ALTO * 0.5, 0)
	mesh = q
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://scripts/3d/campana/humo_planta.gdshader")
	_mat.render_priority = -10
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 200.0


func _process(_delta: float) -> void:
	var cam: Camera3D = mundo.camara
	if cam == null or mundo.entorno == null:
		return
	var planta: Vector3 = modulo.donde_planta()
	var plano := Vector2(planta.x - cam.global_position.x, planta.z - cam.global_position.z)
	var lejos := plano.length()
	var fuerza := smoothstep(CERCA, LEJOS, lejos)
	visible = fuerza > 0.01 and mundo.jugador.suelo_y > -1.0
	if not visible:
		return
	var d := minf(lejos * 0.9, cam.far * 0.85)
	var s := d / lejos
	# Muy lejos se vería como un hilo: nunca más pequeño que a 700 metros
	var grande := maxf(1.0, lejos / 700.0)
	global_position = Vector3(cam.global_position.x + plano.x * s, cam.global_position.y * (1.0 - s) - 4.0 * s, cam.global_position.z + plano.y * s)
	rotation = Vector3(0, atan2(-plano.x, -plano.y), 0)
	scale = Vector3.ONE * s * grande
	var cielo: Color = mundo.entorno.background_color
	var dia := smoothstep(0.03, 0.35, cielo.get_luminance())
	var c: Color = cielo.lerp(Color(0.2, 0.18, 0.17), lerpf(0.35, 0.62, dia))
	_mat.set_shader_parameter("color_humo", c)
	_mat.set_shader_parameter("brasa", 1.0 - dia)
	_mat.set_shader_parameter("fuerza", fuerza)
