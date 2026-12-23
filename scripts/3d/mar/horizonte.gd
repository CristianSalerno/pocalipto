extends MeshInstance3D
## El mar hasta el horizonte: un plano que sigue al jugador, por fuera de las parcelas dibujadas.

const LARGO := 2600.0

var mundo: Node3D
var costa: RefCounted
var _mat := ShaderMaterial.new()


func _ready() -> void:
	name = "MarLejos"
	_mat.shader = load("res://shaders/mar_lejos.gdshader")
	var q := PlaneMesh.new()
	q.size = Vector2(LARGO * 2.0, LARGO)
	mesh = q
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(_d: float) -> void:
	var p: Vector3 = mundo.jugador.global_position
	visible = p.z < costa.z_costa + 700.0
	if not visible:
		return
	# (un poco por debajo del agua de verdad, para que en el borde no se peleen)
	global_position = Vector3(p.x, mundo.mundo_grande.agua_y() - 0.25, costa.z_costa - 105.0 - LARGO / 2.0)
	var agua: Node = mundo.jugador.agua_comp.agua
	if agua == null:
		return
	var m: ShaderMaterial = agua.material
	for u in ["normal_a", "t", "luz_ambiente"]:
		_mat.set_shader_parameter(u, m.get_shader_parameter(u))
	_mat.set_shader_parameter("jugador", Vector2(p.x, p.z))
