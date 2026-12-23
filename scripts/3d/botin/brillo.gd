extends RefCounted
## La señal discreta de que algo todavía tiene botín: un destello chico y tibio que late despacio y solo se ve de
## cerca. Una malla y un material para todos (no se crea nada por cada cuerpo).

const LEJOS := 13.0

static var _malla: QuadMesh


static func poner(padre: Node3D, pos: Vector3) -> MeshInstance3D:
	if _malla == null:
		_malla = QuadMesh.new()
		_malla.size = Vector2(0.3, 0.3)
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/brillo_botin.gdshader")
		_malla.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = _malla
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = LEJOS
	mi.visibility_range_end_margin = 3.0
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	padre.add_child(mi)
	return mi
