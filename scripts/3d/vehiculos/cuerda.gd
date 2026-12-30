extends MultiMeshInstance3D
## La cuerda de remolque que se ve: doce tramos que cuelgan entre dos puntos y se tensan cuando tiran.
## No calcula fuerzas (eso es remolque_vehiculo.gd), solo se dibuja. Malla y material son los mismos para todas.

const Remolque := preload("res://scripts/3d/vehiculos/remolque_vehiculo.gd")
const TRAMOS := 12

static var _tramo: Mesh
static var _metal: StandardMaterial3D

var a: Node3D
var b: Node3D
var lado_a := 1.0
var lado_b := 1.0  # 0 = la punta va en la mano de una persona


func _init() -> void:
	top_level = true
	if _tramo == null:
		var m := StandardMaterial3D.new()
		m.albedo_texture = _trenza()
		m.uv1_scale = Vector3(1.0, 5.0, 1.0)
		m.roughness = 0.95
		var c := CylinderMesh.new()
		c.top_radius = 0.026
		c.bottom_radius = 0.026
		c.height = 1.0
		c.radial_segments = 6
		c.rings = 1
		c.cap_top = false
		c.cap_bottom = false
		c.material = m
		_tramo = c
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = _tramo
	multimesh.instance_count = TRAMOS
	custom_aabb = AABB(Vector3(-9, -4, -9), Vector3(18, 8, 18))
	visibility_range_end = 90.0


## Rayas en diagonal que se repiten: de cerca parece soga trenzada.
static func _trenza() -> ImageTexture:
	var im := Image.create(16, 16, false, Image.FORMAT_RGB8)
	for y in 16:
		for x in 16:
			var k := 0.5 + 0.5 * sin((x + y) * TAU / 8.0)
			im.set_pixel(x, y, Color("6d5a38").lerp(Color("c9b07a"), k))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


func unir(a_: Node3D, la: float, b_: Node3D, lb: float) -> void:
	a = a_
	b = b_
	lado_a = la
	lado_b = lb


func _punto(v: Node3D, lado: float) -> Vector3:
	if lado == 0.0:  # la mano derecha
		var mira: float = v.get("mirando") if v.get("mirando") != null else v.rotation.y
		return v.global_position + Basis(Vector3.UP, mira) * Vector3(0.3, 0.85, -0.12)
	return v.dibujo.global_transform * Remolque.gancho_local(v, lado)


func _process(_delta: float) -> void:
	visible = is_instance_valid(a) and is_instance_valid(b)
	if not visible:
		return
	var p := _punto(a, lado_a)
	var q := _punto(b, lado_b)
	var recta := p.distance_to(q)
	var sobra := maxf(Remolque.LARGO - recta, 0.0)
	var cuelga := sqrt(0.375 * maxf(recta, 0.4) * sobra)
	var medio := (p + q) * 0.5
	global_transform = Transform3D(Basis.IDENTITY, medio)
	var antes := p
	for i in TRAMOS:
		var k := float(i + 1) / TRAMOS
		var s := p.lerp(q, k)
		if sobra > 0.05 and i < TRAMOS - 1:
			s.y = maxf(s.y - cuelga * 4.0 * k * (1.0 - k), MundoVivo.altura(s) + 0.03)
			s += Vector3(q.z - p.z, 0.0, p.x - q.x).normalized() * sin(k * TAU) * minf(sobra, 2.0) * 0.14  # floja, serpentea
		var d := s - antes
		var l := maxf(d.length(), 0.001)
		var y := d / l
		var x := (Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP).cross(y).normalized()
		multimesh.set_instance_transform(i, Transform3D(Basis(x, d * 1.03, x.cross(y)), (s + antes) * 0.5 - medio))
		antes = s


static func _hierro() -> StandardMaterial3D:
	if _metal == null:
		_metal = StandardMaterial3D.new()
		_metal.albedo_color = Color("3b3d40")
		_metal.metallic = 0.7
		_metal.roughness = 0.45
	return _metal


static func _juntar(partes: Array) -> Mesh:
	var st := SurfaceTool.new()
	for p in partes:
		st.append_from(p[0], 0, p[1])
	st.set_material(_hierro())
	return st.commit()


## La bola de enganche: el hierro sale de abajo del paragolpes y dobla hacia arriba.
static func bola() -> Mesh:
	var brazo := BoxMesh.new()
	brazo.size = Vector3(0.06, 0.03, 0.34)
	var cuello := CylinderMesh.new()
	cuello.top_radius = 0.016
	cuello.bottom_radius = 0.024
	cuello.height = 0.08
	cuello.radial_segments = 8
	var esfera := SphereMesh.new()
	esfera.radius = 0.036
	esfera.height = 0.072
	esfera.radial_segments = 12
	esfera.rings = 6
	var placa := BoxMesh.new()
	placa.size = Vector3(0.24, 0.09, 0.02)
	return _juntar([[brazo, Transform3D(Basis.IDENTITY, Vector3(0, -0.1, -0.09))], [cuello, Transform3D(Basis.IDENTITY, Vector3(0, -0.05, 0.05))],
		[esfera, Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0.05))], [placa, Transform3D(Basis.IDENTITY, Vector3(0, -0.1, -0.03))]])


## La argolla de remolque de adelante.
static func argolla() -> Mesh:
	var aro := TorusMesh.new()
	aro.inner_radius = 0.026
	aro.outer_radius = 0.048
	aro.rings = 14
	aro.ring_segments = 6
	var pata := CylinderMesh.new()
	pata.top_radius = 0.013
	pata.bottom_radius = 0.013
	pata.height = 0.2
	pata.radial_segments = 6
	return _juntar([[aro, Transform3D(Basis(Vector3.RIGHT, 0.0), Vector3(0, 0, -0.05))], [pata, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, 0.09))]])
