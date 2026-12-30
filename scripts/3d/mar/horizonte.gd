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
	_luna()
	visible = p.z < costa.z_costa + 700.0
	if not visible:
		return
	# (un poco por debajo del agua de verdad, para que en el borde no se peleen)
	global_position = Vector3(p.x, mundo.mundo_grande.agua_y() - 0.25, costa.z_costa - 105.0 - LARGO / 2.0)
	var agua: Node = mundo.jugador.agua_comp.agua
	if agua == null:
		return
	var m: ShaderMaterial = agua.material
	for u in ["normal_a", "t", "luz_ambiente", "luna_agua", "dir_luna", "reflejo", "cenit", "horizonte", "color_nubes", "nubes", "ruido_cielo", "tex_mar", "dat_mar"]:
		_mat.set_shader_parameter(u, m.get_shader_parameter(u))
	_mat.set_shader_parameter("jugador", Vector2(p.x, p.z))
	_mat.set_shader_parameter("de_blender", Fisica.on("agua_blender") and m.get_shader_parameter("tex_mar") != null)


## La luna en toda el agua: mismo rumbo que la del cielo. Con la cámara alta el reflejo caería fuera
## de la pantalla, así que su altura acompaña a la de la mirada (el truco de los charcos).
func _luna() -> void:
	var agua: Node = mundo.jugador.agua_comp.agua
	var cam := get_viewport().get_camera_3d()
	if agua == null or cam == null:
		return
	var real: Vector3 = mundo.luna.global_basis.z
	var rumbo := Vector3(real.x, 0, real.z).normalized()
	var baja := asin(clampf(cam.global_basis.z.y, -1.0, 1.0))  # cuánto mira hacia abajo
	var alto := clampf(baja + 0.12, deg_to_rad(32.0), deg_to_rad(68.0))
	var nubes: float = clampf(mundo.clima.valor("luz") * 1.4, 0.0, 1.0)
	var fuerza: float = clampf(1.0 - SonidoVivo.luz() * 1.6, 0.0, 1.0) * lerpf(0.25, 1.0, nubes)
	agua.material.set_shader_parameter("dir_luna", rumbo * cos(alto) + Vector3.UP * sin(alto))
	agua.material.set_shader_parameter("luna_agua", fuerza)
