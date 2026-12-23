extends OmniLight3D
## Bombilla del puerto, del malecón y de los puentes: de noche alumbra y se le ve el resplandor.
## Lejos se apaga sola. "falla": parpadea, como casi todo lo que mantiene el Estado.

const COLOR := Color(1.0, 0.72, 0.4)

static var _halo: StandardMaterial3D
static var _malla_halo: QuadMesh

var energia := 7.0
var falla := false
var _t := 0.0


## Pone una luz en "pos" y un resplandor en cada bombilla (a "bombillas" de la luz).
static func poner(padre: Node3D, pos: Vector3, energia_ := 7.0, rango := 18.0, falla_ := false, bombillas: Array = [Vector3.ZERO], tam := 1.0) -> OmniLight3D:
	var l: OmniLight3D = (load("res://scripts/3d/mar/lampara.gd") as GDScript).new()
	l.energia = energia_
	l.falla = falla_
	l.omni_range = rango
	l.omni_attenuation = 1.1
	l.light_color = COLOR
	l.shadow_enabled = false
	l.distance_fade_enabled = true
	l.distance_fade_begin = 90.0
	l.distance_fade_length = 30.0
	l.position = pos
	l.visible = false
	if _halo == null:
		_crear_halo()
	for b: Vector3 in bombillas:
		var m := MeshInstance3D.new()
		m.mesh = _malla_halo
		m.material_override = _halo
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position = b
		m.scale = Vector3.ONE * tam
		m.visibility_range_end = 380.0
		l.add_child(m)
	padre.add_child(l)
	return l


## La farola entera (dos brazos a lo largo de su X), con su choque y su luz.
static func farola(padre: Node3D, pos: Vector3, giro := 0.0, falla_ := false) -> void:
	var Piezas: GDScript = load("res://scripts/3d/mar/piezas_mar.gd")
	Piezas.poner(padre, "farola", pos, giro, 240.0)
	Piezas.choque(padre, pos + Vector3(0, 1.5, 0), Vector3(0.45, 3, 0.45))
	var brazo := Vector3(1.1, 0.45, 0).rotated(Vector3.UP, giro)
	poner(padre, pos + Vector3(0, 5.0, 0), 15.0, 22.0, falla_, [brazo, Vector3(-brazo.x, brazo.y, -brazo.z)])


static func _crear_halo() -> void:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.07, 0.2, 0.5, 1.0])
	g.colors = PackedColorArray([Color(1, 0.95, 0.8), Color(1, 0.8, 0.5, 0.75), Color(1, 0.65, 0.3, 0.2), Color(1, 0.6, 0.25, 0.05), Color(1, 0.6, 0.25, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	_halo = StandardMaterial3D.new()
	_halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_halo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_halo.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_halo.billboard_keep_scale = true
	_halo.disable_fog = true
	_halo.albedo_texture = tex
	_malla_halo = QuadMesh.new()
	_malla_halo.size = Vector2(3.4, 3.4)


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = randf_range(0.05, 0.16) if falla else 0.3
	var noche := clampf(1.0 - SonidoVivo.luz() * 1.5, 0.0, 1.0)
	visible = noche > 0.05 and not (falla and randf() < 0.12)
	light_energy = energia * noche * (randf_range(0.55, 1.0) if falla else 1.0)
