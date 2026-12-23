extends Node3D
## Barrita de vida que flota encima de una valla, un muro, una barricada o una puerta
## cuando los infectados la han golpeado. Verde = entera, roja = a punto de romperse.
## Siempre mira hacia la cámara (que está siempre en el mismo ángulo).

const ANCHO := 0.8
const ALTO := 0.12

var fondo: MeshInstance3D
var relleno: MeshInstance3D
var mat_relleno: StandardMaterial3D


func _ready() -> void:
	top_level = true  # no gira con la pieza
	rotation.x = -atan2(10.5, 8.5)  # inclinada hacia la cámara
	visible = false


# Las dos láminas se crean al primer golpe: hay cientos de puertas y ventanas que nadie toca nunca.
func _armar() -> void:
	fondo = _quad(Vector2(ANCHO + 0.04, ALTO + 0.04), Color(0.05, 0.05, 0.05, 0.75), 0)
	mat_relleno = fondo.material_override.duplicate()
	relleno = _quad(Vector2(ANCHO, ALTO), Color.GREEN, 1)
	relleno.material_override = mat_relleno
	relleno.position.z = 0.002


func _quad(tam: Vector2, c: Color, prioridad: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = tam
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.no_depth_test = true
	m.render_priority = 10 + prioridad
	m.albedo_color = c
	m.disable_fog = true
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## fraccion: 1 = entera (la barra se esconde), 0 = rota.
func poner(fraccion: float, sobre: Vector3) -> void:
	fraccion = clampf(fraccion, 0.0, 1.0)
	global_position = sobre
	visible = fraccion < 0.999 and fraccion > 0.0
	if fondo == null:
		if not visible:
			return
		_armar()
	relleno.scale.x = maxf(fraccion, 0.001)
	relleno.position.x = -(1.0 - fraccion) * ANCHO / 2.0
	mat_relleno.albedo_color = Color(1.6, 0.3, 0.2).lerp(Color(0.5, 1.5, 0.4), fraccion)  # más de 1 = más brillante
