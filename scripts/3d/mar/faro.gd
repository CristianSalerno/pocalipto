extends Node3D
## El faro del espigón: de noche la luz da vueltas y el haz se ve en el aire; con niebla o de noche
## toca la bocina de tanto en tanto.

const Piezas = preload("res://scripts/3d/mar/piezas_mar.gd")
const Lampara = preload("res://scripts/3d/mar/lampara.gd")
const VUELTA := 9.0  # segundos por vuelta
const ALTO := 15.9

var _cabeza: Node3D
var _foco: SpotLight3D
var _haz: Array[MeshInstance3D] = []
var _mat: ShaderMaterial
var _bocina := 40.0


func _ready() -> void:
	var m := Piezas.modelo("faro")
	add_child(m)
	for c in m.find_children("*", "StaticBody3D", true, false):
		c.queue_free()
	Piezas.choque(self, Vector3(0, 2.5, 0), Vector3(4, 5, 4))
	_cabeza = Node3D.new()
	_cabeza.position.y = ALTO
	add_child(_cabeza)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/haz_faro.gdshader")
	for s in 2:
		var h := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.7
		c.bottom_radius = 7.5
		c.height = 110.0
		c.radial_segments = 20
		c.rings = 1
		c.cap_top = false
		c.cap_bottom = false
		h.mesh = c
		h.material_override = _mat
		h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		h.basis = Basis(Vector3.RIGHT, PI / 2.0 + PI * s)  # la punta fina en la linterna
		h.position = h.basis * Vector3(0, -55.6, 0)
		_cabeza.add_child(h)
		_haz.append(h)
	Lampara.poner(self, Vector3(0, ALTO, 0), 6.0, 24.0, false, [Vector3.ZERO], 3.2)  # la linterna, que se vea de lejos
	Lampara.poner(self, Vector3(2.6, 3.4, 2.6), 5.0, 14.0, true, [Vector3.ZERO], 0.6)  # la de la puerta
	_foco = SpotLight3D.new()
	_foco.spot_range = 130.0
	_foco.spot_angle = 9.0
	_foco.light_color = Color(1.0, 0.9, 0.68)
	_foco.light_energy = 26.0
	_foco.spot_attenuation = 0.6
	_foco.rotation.x = -0.12
	_foco.shadow_enabled = false
	_cabeza.add_child(_foco)


func _process(delta: float) -> void:
	var cabeza: Vector3 = SonidoVivo.cabeza()
	var d := cabeza.distance_to(global_position)
	var noche: float = 1.0 - clampf(SonidoVivo.luz() * 1.6, 0.0, 1.0)
	var on := d < 420.0 and noche > 0.05
	_cabeza.visible = on
	if on:
		_cabeza.rotation.y = fmod(Time.get_ticks_msec() / 1000.0 / VUELTA, 1.0) * TAU
		_foco.light_energy = 26.0 * noche
		_mat.set_shader_parameter("fuerza", noche)
	_bocina -= delta
	if _bocina <= 0.0:
		_bocina = randf_range(55.0, 110.0)
		if d < 380.0 and noche > 0.3:
			SonidoVivo.emitir("mar/bocina_faro", global_position + Vector3(0, 12, 0), &"Radio", 0.0, 1.0, 160.0)
