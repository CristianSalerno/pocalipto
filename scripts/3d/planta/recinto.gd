extends Node3D
## EL RECINTO DE LA PLANTA: todo lo que se ve y lo que no se atraviesa (sin reglas del juego: eso va en scripts/modulos/planta.gd).
## Medidas en metros desde el centro. El norte es -Z; la cámara mira desde el sur (+Z).
##   Patio con alambrada: x -75..75, z -55..55. Puerta de la calle: al sur, x -6..2.
##   Oficinas (edificio de dos pisos de las casas nuevas): x -62..-42, z 14..26.
##   Sala de turbinas: x -24..20, z -8..12.   Reactor, sin techo: x 20..52, z -20..12.
## Lo que tapa al jugador se vuelve fantasma: cada pared grande es un nodo con su caja, y se esconde la que
## cruza la línea entre la cámara y él.

const Piezas = preload("res://scripts/3d/planta/piezas.gd")
const Malla = preload("res://scripts/3d/casas/malla_casa.gd")
const Mat = preload("res://scripts/3d/casas/materiales_casa.gd")
const CorteCamara = preload("res://scripts/3d/corte_camara.gd")
const Letrero = preload("res://scripts/3d/letrero.gd")

const POZO := Vector3(36, 0, -5)
const FUEGOS := [Vector3(-14.5, 0.05, 36), Vector3(47.5, 0.05, -14.5), Vector3(24.5, 0.05, 27)]
const MANIVELA := Vector3(36.5, 0, 6.0)
const ALTO_NAVE := 11.0
const TAPA_ARRIBA := 7.4
const TAPA_ABAJO := 0.86

const GRIS := Color("b4b0a6")
const OSCURO := Color("6f6b64")
const VERDE := Color("5f7a63")
const CREMA := Color("e6d9b8")
const ROJO := Color("a8261c")
const OCRE := Color("c98f2b")

var mundo: Node3D
var cuerpo: StaticBody3D
var tapables: Array = []  # [nodo, AABB local]
var nave := Rect2(-24, -8, 44, 20)
var reactor := Rect2(20, -20, 32, 32)
var detalle: Node3D  # solo de cerca
var tapa: Node3D
var cadenas: Node3D
var malacate: Node3D
var generador: Node3D
var cuadro: Node3D
var puerta: AnimatableBody3D
var haz: MeshInstance3D
var brasa: OmniLight3D
var oficinas: Node3D  # el edificio de casas.gd, si está
var halo: MeshInstance3D  # resplandor naranja detrás de las siluetas, de noche
var luces_fuego: Array = []
var humo: GPUParticles3D
var escape: GPUParticles3D
var luces_emergencia: Array = []
var luces_blancas: Array = []
var luces_dia: Array = []
var corriente := false
var brillo := 1.0  # 1 = reactor abierto, 0 = tapado
var _mat_piloto: StandardMaterial3D
var _mat_foco: StandardMaterial3D
var _mat_haz: ShaderMaterial
var _mat_brasa: StandardMaterial3D
var _mat_halo: ShaderMaterial
var _mat_baliza: ShaderMaterial
var _r := RandomNumberGenerator.new()
var _t := 0.0
var _cerca := false


func construir(p_mundo: Node3D) -> void:
	mundo = p_mundo
	_r.seed = 86
	cuerpo = StaticBody3D.new()
	cuerpo.name = "Choques"
	add_child(cuerpo)
	detalle = Node3D.new()
	detalle.name = "Detalle"
	add_child(detalle)
	_materiales()
	_suelos()
	_alambrada()
	_grandes()
	_nave()
	_reactor()
	_patio()
	_luces()
	poner_corriente(false)


# ------------------------------------------------------------------ ayudas

static func c(col: Color, k := 1.0) -> Color:
	var l := col.srgb_to_linear()
	return Color(l.r * k, l.g * k, l.b * k)


func choque(centro: Vector3, tam: Vector3, giro := 0.0) -> CollisionShape3D:
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = tam
	f.shape = b
	f.position = centro
	f.rotation.y = deg_to_rad(giro)
	cuerpo.add_child(f)
	return f


func choque_redondo(centro: Vector3, radio: float, alto: float) -> void:
	var f := CollisionShape3D.new()
	var b := CylinderShape3D.new()
	b.radius = radio
	b.height = alto
	f.shape = b
	f.position = centro + Vector3(0, alto / 2.0, 0)
	cuerpo.add_child(f)


func colgar(m: RefCounted, padre: Node3D, nombre: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nombre
	mi.mesh = m.hacer()
	padre.add_child(mi)
	return mi


func _tapable(nodo: Node3D, desde: Vector3, hasta: Vector3) -> void:
	tapables.append([nodo, AABB(desde, hasta - desde).abs()])


func _materiales() -> void:
	_mat_piloto = StandardMaterial3D.new()
	_mat_piloto.albedo_color = Color(0.3, 0.02, 0.02)
	_mat_piloto.emission_enabled = true
	_mat_piloto.emission = Color(1.0, 0.08, 0.04)
	_mat_foco = StandardMaterial3D.new()
	_mat_foco.albedo_color = Color(0.8, 0.78, 0.7)
	_mat_foco.emission_enabled = true
	_mat_foco.emission = Color(1.0, 0.86, 0.62)
	_mat_brasa = StandardMaterial3D.new()
	_mat_brasa.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_brasa.albedo_texture = _mancha(Color(1.0, 0.95, 0.75), Color(1.0, 0.38, 0.08), Color(0.32, 0.04, 0.0))
	var s := Shader.new()
	s.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
global uniform float noche;
uniform float fuerza = 1.0;
varying float alto;
void vertex() { alto = 1.0 - UV.y; }
void fragment() {
	float borde = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 2.2);
	float onda = 0.85 + 0.15 * sin(TIME * 0.7 + alto * 9.0);
	float sube = smoothstep(0.0, 0.03, alto) * pow(1.0 - alto, 1.6);
	ALBEDO = mix(vec3(0.95, 0.55, 0.22), vec3(0.32, 0.85, 0.78), smoothstep(0.0, 0.22, alto)) * borde * onda * sube * fuerza * mix(0.05, 0.42, noche);
}
"""
	_mat_haz = ShaderMaterial.new()
	_mat_haz.shader = s
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
global uniform float noche;
uniform vec3 color : source_color = vec3(1.0, 0.4, 0.12);
uniform float fuerza = 1.0;
uniform float cerca = 0.0;
void vertex() {
	// siempre de cara a la cámara
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	float d = clamp(1.0 - length(UV - 0.5) * 2.0, 0.0, 1.0);
	// de cerca se apaga: solo es para verse desde lejos
	float lejos = mix(1.0, smoothstep(cerca * 0.6, cerca * 1.4, distance(CAMERA_POSITION_WORLD, NODE_POSITION_WORLD)), step(0.1, cerca));
	ALBEDO = color * d * d * fuerza * noche * lejos;
}
"""
	_mat_halo = ShaderMaterial.new()
	_mat_halo.shader = sh
	_mat_halo.set_shader_parameter("cerca", 75.0)
	_mat_baliza = ShaderMaterial.new()
	_mat_baliza.shader = sh
	_mat_baliza.set_shader_parameter("color", Color(1.0, 0.1, 0.05))


## Mancha redonda de tres colores (para lo que arde en el fondo del pozo).
func _mancha(a: Color, b: Color, d: Color) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.28, 0.75, 1.0])
	g.colors = PackedColorArray([a, b, d, Color(0.05, 0.01, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	return t


# ------------------------------------------------------------------ suelos y alambrada

func _losa(m: RefCounted, material: String, r: Rect2, y: float, col: Color) -> void:
	var q := [Vector3(r.position.x, y, r.end.y), Vector3(r.end.x, y, r.end.y), Vector3(r.end.x, y, r.position.y), Vector3(r.position.x, y, r.position.y)]
	m.plana(material, q, Vector3.UP, [col])


func _suelos() -> void:
	var m := Malla.new()
	# El patio y las calles van en un manto: losas que faltan, bordes comidos y tierra entre medio
	Trazado.quietos.append(Rect2(global_position.x - 8.0, global_position.z + 66.0, 16.0, 16.0))
	var manto := Manto.de(self)
	manto.rect(Manto.HORMIGON, Rect2(-71, 26.5, 142, 26), 5.0)
	manto.rect(Manto.HORMIGON, Rect2(-41, 11.5, 111, 18), 4.0)
	manto.rect(Manto.TIERRA, nave.grow(2.2), 3.0)
	manto.rect(Manto.TIERRA, reactor.grow(4.0), 6.0)
	manto.tramo(Manto.ASFALTO, Vector2(-2, 14), Vector2(-2, 73.5), 3.9)
	# Afuera el asfalto se acaba y sigue una huella de tierra que se pierde en el campo
	manto.linea(Manto.TIERRA, PackedVector2Array([Vector2(-2, 68), Vector2(-3, 80), Vector2(-8, 90), Vector2(-17, 97)]), 2.6)
	manto.tramo(Manto.ASFALTO, Vector2(-41, 33), Vector2(41, 33), 3.0)
	manto.parametros = {"comido": 1.0, "tinte_hormigon": Vector3(1.0, 0.97, 0.9)}
	manto.tender(self, 0.035)
	var pintadas := []
	for i in 10:
		pintadas.append([manto.sitio * Vector2(-2, 18.0 + i * 5.0), manto.sitio * Vector2(-2, 20.4 + i * 5.0), 0.2])
	Manto.rayas(self, pintadas, 0.042, CREMA)
	_losa(m, "hormigon", nave, 0.045, c(Color("b0a999")))
	for z in [-7.0, 1.6, 10.8]:  # pasillos marcados en amarillo gastado
		_losa(m, "liso", Rect2(-23, z, 42, 0.14), 0.052, c(OCRE, 0.55))
	_suelo_quemado(m)
	var mi := colgar(m, self, "Suelos")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in mi.mesh.get_surface_count():  # más claros que los de las casas: aquí llenan la pantalla
		var mat: Material = mi.mesh.surface_get_material(i)
		if mat is BaseMaterial3D:
			var claro: BaseMaterial3D = mat.duplicate()
			claro.albedo_color = Color(1.9, 1.85, 1.75)
			mi.set_surface_override_material(i, claro)


## El suelo del reactor en cuadros de un metro, más negro cuanto más cerca del pozo, con lenguas de hollín.
func _suelo_quemado(m: RefCounted) -> void:
	var ruido := FastNoiseLite.new()
	ruido.seed = 7
	ruido.frequency = 0.11
	var limpio := c(Color("a8a094"))
	var hollin := c(Color("241f1b"))
	var tono := func(p: Vector3) -> Color:
		var d := Vector2(p.x - POZO.x, p.z - POZO.z).length() + ruido.get_noise_2d(p.x, p.z) * 9.0
		return hollin.lerp(limpio, smoothstep(6.0, 15.0, d))
	var nx := int(ceilf(reactor.size.x))
	var nz := int(ceilf(reactor.size.y))
	var paso := Vector2(reactor.size.x / nx, reactor.size.y / nz)
	for i in nx:
		for j in nz:
			var o := reactor.position + Vector2(i, j) * paso
			var q := [Vector3(o.x, 0.045, o.y + paso.y), Vector3(o.x + paso.x, 0.045, o.y + paso.y), Vector3(o.x + paso.x, 0.045, o.y), Vector3(o.x, 0.045, o.y)]
			m.plana("hormigon", q, Vector3.UP, q.map(tono))


## Grueso del alambre de espino. Más fino cae entre dos píxeles y se ve como trocitos sueltos en el aire.
const ALAMBRE := 0.05


func _alambrada() -> void:
	var img := Image.create(64, 64, true, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var hilo := mini((x + y) % 32, posmod(x - y, 32)) < 3
			img.set_pixel(x, y, Color(0.62, 0.6, 0.56, 1.0 if hilo else 0.0))
	img.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.albedo_color = Color(0.62, 0.58, 0.52)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.35
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.metallic = 0.3
	mat.roughness = 0.7
	mat.uv1_scale = Vector3(1, 1, 1)
	var red := SurfaceTool.new()
	red.begin(Mesh.PRIMITIVE_TRIANGLES)
	var m := Malla.new()
	# [de, a]; al este hay un hueco: lo abrió la explosión
	for t in [[Vector2(-75, 55), Vector2(-6.4, 55)], [Vector2(2.4, 55), Vector2(75, 55)], [Vector2(75, 55), Vector2(75, 8)],
			[Vector2(75, -6), Vector2(75, -55)], [Vector2(75, -55), Vector2(-75, -55)], [Vector2(-75, -55), Vector2(-75, 55)]]:
		var a: Vector2 = t[0]
		var b: Vector2 = t[1]
		var largo := a.distance_to(b)
		var u := (b - a) / largo
		var nor := Vector3(-u.y, 0, u.x)
		var q := [Vector3(a.x, 0.05, a.y), Vector3(b.x, 0.05, b.y), Vector3(b.x, 2.45, b.y), Vector3(a.x, 2.45, a.y)]
		var uv := [Vector2(0, 2.4), Vector2(largo, 2.4), Vector2(largo, 0), Vector2(0, 0)]
		for i in [0, 1, 2, 0, 2, 3]:
			red.set_normal(nor)
			red.set_uv(uv[i] * 1.6)
			red.add_vertex(q[i])
		var n := int(largo / 4.0)
		for i in n + 1:
			var p := a.lerp(b, float(i) / n)
			var torcido := Basis(Vector3(u.x, 0, u.y), _r.randf_range(-0.05, 0.05))
			m.caja("hormigon", Vector3(p.x, 1.4, p.y), Vector3(0.16, 2.8, 0.16), c(GRIS, _r.randf_range(0.7, 1.0)), true, torcido)
		for k in 3:  # alambre de espino
			var medio := (a + b) / 2.0
			m.caja("oxido", Vector3(medio.x, 2.55 + k * 0.11, medio.y), Vector3(maxf(absf(b.x - a.x), ALAMBRE), ALAMBRE, maxf(absf(b.y - a.y), ALAMBRE)), c(OSCURO))
		choque(Vector3((a.x + b.x) / 2, 1.5, (a.y + b.y) / 2), Vector3(maxf(absf(b.x - a.x), 0.2), 3.0, maxf(absf(b.y - a.y), 0.2)))
	var mi := MeshInstance3D.new()
	mi.name = "Alambrada"
	mi.mesh = red.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 220.0
	detalle.add_child(mi)
	colgar(m, detalle, "Postes")


# ------------------------------------------------------------------ lo que se ve de lejos

func _grandes() -> void:
	var torre := Piezas.poner("torre", self, Vector3(-45, 0, -28), 0)
	_tapable(torre, Vector3(-64, 0, -48), Vector3(-26, 40, -9))
	choque_redondo(Vector3(-45, 0, -28), 19.4, 12.0)
	var chimenea := Piezas.poner("chimenea", self, Vector3(4, 0, -32), 0)
	_tapable(chimenea, Vector3(-1, 0, -37), Vector3(9, 60, -27))
	choque_redondo(Vector3(4, 0, -32), 3.6, 12.0)
	for i in 3:
		var p := Vector3(-16.0 + (i % 2) * 1.5, 0, -46 + i * 9.5)
		var tanque := Piezas.poner("tanque", self, p, i * 70.0)
		_tapable(tanque, p + Vector3(-3.4, 0, -3.4), p + Vector3(3.4, 7, 3.4))
		choque_redondo(p, 3.4, 7.0)
	# pilotos rojos: chimenea y grúa
	var bola := SphereMesh.new()
	bola.radius = 0.35
	bola.height = 0.7
	bola.radial_segments = 10
	bola.rings = 5
	bola.material = _mat_piloto
	for y in [62.5, 42.0, 22.0]:
		for lado in [-1, 1]:
			var b := MeshInstance3D.new()
			b.mesh = bola
			b.position = Vector3(4 + lado * 3.4, y, -30.6)
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(b)
	var brillito := QuadMesh.new()
	brillito.size = Vector2(9, 9)
	brillito.material = _mat_baliza
	for y in [62.5, 42.0, 22.0]:
		_resplandor(brillito, Vector3(4, y, -28.5))
	var grande := QuadMesh.new()
	grande.size = Vector2(120, 84)
	grande.material = _mat_halo
	halo = _resplandor(grande, POZO + Vector3(0, 9, -6))
	# haz pálido que sube del reactor
	var cono := CylinderMesh.new()
	cono.top_radius = 11.0
	cono.bottom_radius = 4.8
	cono.height = 95.0
	cono.radial_segments = 24
	cono.rings = 1
	cono.cap_top = false
	cono.cap_bottom = false
	haz = MeshInstance3D.new()
	haz.name = "Haz"
	haz.mesh = cono
	haz.material_override = _mat_haz
	haz.position = POZO + Vector3(0, 48.0, 0)
	haz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(haz)
	humo = _humareda(POZO + Vector3(0, 9, 0), 34, 15.0, Vector2(9.0, 26.0), 3.6, Color(0.16, 0.15, 0.15, 0.5))
	humo.name = "Humo"


func _resplandor(malla: Mesh, pos: Vector3) -> MeshInstance3D:
	var q := MeshInstance3D.new()
	q.mesh = malla
	q.position = pos
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(q)
	return q


## Focos que siguen ardiendo (dos planos cruzados con llamas, y una luz sin sombra).
func _fuegos() -> void:
	var s := Shader.new()
	s.code = """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
float azar(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1, 0)), f.x), mix(azar(i + vec2(0, 1)), azar(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	float alto = 1.0 - UV.y;
	vec2 p = vec2(UV.x * 5.0, UV.y * 4.0 + TIME * 2.6) + NODE_POSITION_WORLD.xz;
	float n = ruido(p) * 0.65 + ruido(p * 2.3) * 0.35;
	float ancho = 1.0 - abs(UV.x - 0.5) * 2.0;
	float f = ancho * 1.25 * smoothstep(0.0, 0.08, alto) - alto * 0.95 + (n - 0.42) * 0.95;
	f = smoothstep(0.05, 0.55, f);
	ALBEDO = mix(vec3(0.75, 0.07, 0.0), vec3(1.0, 0.5, 0.06), f * f);
	ALPHA = f * 0.85;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = s
	var q := QuadMesh.new()
	q.size = Vector2(1.7, 2.1)
	q.material = mat
	for p in FUEGOS:
		var n := Node3D.new()
		n.name = "Fuego"
		detalle.add_child(n)
		n.position = p
		for i in 3:
			var h := MeshInstance3D.new()
			h.mesh = q
			h.position = Vector3(0, 0.95, 0)
			h.rotation.y = i * PI / 3.0
			h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(h)
		_luz(p + Vector3(0, 1.5, 0), Color(1.0, 0.5, 0.18), 3.0, 13.0, luces_fuego)


## Metros hasta el foco más cercano (para quemar a quien lo pise).
func fuego_a(p: Vector3) -> float:
	var l := to_local(p)
	var m := INF
	for f in FUEGOS:
		m = minf(m, Vector2(l.x - f.x, l.z - f.z).length())
	return m


## Humo barato: pocas partículas enormes y blandas.
func _humareda(pos: Vector3, cuantas: int, vida: float, tam: Vector2, sube: float, col: Color) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = cuantas
	p.lifetime = vida
	p.preprocess = vida
	p.position = pos
	var alcance := sube * vida + tam.y
	p.visibility_aabb = AABB(Vector3(-alcance, -tam.y, -alcance), Vector3(alcance * 2, alcance + tam.y * 2, alcance * 2))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = tam.x * 0.3
	pm.direction = Vector3(0.25, 1, -0.1)
	pm.spread = 9.0
	pm.initial_velocity_min = sube * 0.75
	pm.initial_velocity_max = sube * 1.2
	pm.gravity = Vector3(0.12, 0.0, -0.05)
	pm.angle_min = 0.0
	pm.angle_max = 360.0
	pm.angular_velocity_min = -5.0
	pm.angular_velocity_max = 5.0
	pm.scale_min = 0.8
	pm.scale_max = 1.2
	var crece := Curve.new()
	crece.add_point(Vector2(0, tam.x / tam.y))
	crece.add_point(Vector2(1, 1))
	var ct := CurveTexture.new()
	ct.curve = crece
	pm.scale_curve = ct
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.12, 0.55, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1.5, 1.5, 1.5, 0.55), Color(2, 2, 2, 0)])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(tam.y, tam.y)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = col
	mat.albedo_texture = _nube()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mat.disable_receive_shadows = true
	quad.material = mat
	p.draw_pass_1 = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


static var _textura_nube: Texture2D


static func _nube() -> Texture2D:
	if _textura_nube == null:
		var r := FastNoiseLite.new()
		r.seed = 4
		r.frequency = 0.035
		r.fractal_octaves = 4
		var img := Image.create(96, 96, true, Image.FORMAT_RGBA8)
		for y in 96:
			for x in 96:
				var d := Vector2(x - 48, y - 48).length() / 48.0
				var a := clampf((1.0 - d) * 1.5 + r.get_noise_2d(x, y) * 0.9 - 0.15, 0.0, 1.0)
				var luz := 0.75 + 0.25 * r.get_noise_2d(x + 7, y + 9)
				img.set_pixel(x, y, Color(luz, luz, luz, a * a * smoothstep(1.0, 0.7, d)))
		img.generate_mipmaps()
		_textura_nube = ImageTexture.create_from_image(img)
	return _textura_nube


# ------------------------------------------------------------------ sala de turbinas

## Pared recta de este a oeste (z fijo) con ventanales altos. huecos: [x0, x1, alto]
func _pared_ventanas(z: float, fuera: float, huecos: Array, nombre: String) -> void:
	var m := Malla.new()
	var gris := c(GRIS, 0.95)
	var x := nave.position.x
	var i := 0
	while x < nave.end.x - 0.1:
		var w := 4.0
		# zócalo hasta 3.8 m, partido por el portón
		var a := x
		var b := x + w
		var alto_hueco := 0.0
		for h in huecos:
			if a >= h[0] - 0.01 and b <= h[1] + 0.01:
				alto_hueco = h[2]
		if alto_hueco <= 0.0:
			m.caja("panel", Vector3(x + 2, 1.9, z), Vector3(4, 3.8, 0.4), c(GRIS, _r.randf_range(0.85, 1.0)), true)
			m.caja("pintura", Vector3(x + 2, 0.9, z - fuera * 0.215), Vector3(4, 1.8, 0.03), c(VERDE, 0.85), true)
			m.caja("liso", Vector3(x + 2, 1.83, z - fuera * 0.22), Vector3(4, 0.07, 0.03), c(CREMA, 0.5), true)
		var base := maxf(3.8, alto_hueco)
		m.caja("hormigon", Vector3(x + 0.3, (base + 9.6) / 2.0, z), Vector3(0.6, 9.6 - base, 0.44), gris)
		m.caja("hormigon", Vector3(x + 3.7, (base + 9.6) / 2.0, z), Vector3(0.6, 9.6 - base, 0.44), gris)
		m.caja("hormigon", Vector3(x + 0.0, 5.5, z + fuera * 0.35), Vector3(0.5, 11.0, 0.35), c(GRIS, 0.8), true)
		m.caja("panel", Vector3(x + 2, 10.4, z), Vector3(4, 1.6, 0.4), gris)
		if base > 3.8:
			m.caja("metal", Vector3(x + 2, base + 0.15, z), Vector3(4, 0.3, 0.5), c(OCRE, 0.6))
		# carpintería del ventanal; la explosión se llevó los vidrios del este
		for k in 4:
			m.caja("oxido", Vector3(x + 0.6 + k * 0.933, (base + 9.6) / 2.0, z), Vector3(0.07, 9.6 - base, 0.1), c(Color("6d7a70")))
		var y := base + 1.0
		while y < 9.6:
			m.caja("oxido", Vector3(x + 2, y, z), Vector3(2.8, 0.07, 0.1), c(Color("6d7a70")))
			for k in 3:
				if _r.randf() < 0.62 - 0.05 * i:
					m.caja("vidrio", Vector3(x + 1.067 + k * 0.933, y - 0.5, z), Vector3(0.86, 0.9, 0.02), Color.WHITE)
			y += 1.0
		x += w
		i += 1
	var mi := colgar(m, self, nombre)
	_tapable(mi, Vector3(nave.position.x, 0, z - 0.4), Vector3(nave.end.x, 11.2, z + 0.4))
	# choques: tramos entre huecos
	var ini := nave.position.x
	for h in huecos + [[nave.end.x, nave.end.x, 0.0]]:
		if h[0] > ini:
			choque(Vector3((ini + h[0]) / 2.0, 3.0, z), Vector3(h[0] - ini, 6.0, 0.4))
		ini = h[1]


func _nave() -> void:
	_pared_ventanas(-8, -1, [], "ParedNorte")
	_pared_ventanas(12, 1, [[-16.0, -8.0, 6.0]], "ParedSur")
	# oeste: puerta de 3 m
	var o := Malla.new()
	for t in [[-8.0, 0.0, 0.0, 11.2], [3.0, 12.0, 0.0, 11.2], [0.0, 3.0, 3.5, 11.2]]:
		o.caja("panel", Vector3(-24, (t[2] + t[3]) / 2.0, (t[0] + t[1]) / 2.0), Vector3(0.4, t[3] - t[2], t[1] - t[0]), c(GRIS, 0.92), t[2] == 0.0)
		if t[2] == 0.0:
			o.caja("pintura", Vector3(-23.785, 0.9, (t[0] + t[1]) / 2.0), Vector3(0.03, 1.8, t[1] - t[0]), c(VERDE, 0.85), true)
			choque(Vector3(-24, 3, (t[0] + t[1]) / 2.0), Vector3(0.4, 6, t[1] - t[0]))
	for z in [-0.1, 3.1]:
		o.caja("metal", Vector3(-24, 1.8, z), Vector3(0.56, 3.6, 0.2), c(OCRE, 0.6), true)
	o.caja("metal", Vector3(-24, 3.6, 1.5), Vector3(0.56, 0.25, 3.4), c(OCRE, 0.6))
	_tapable(colgar(o, self, "ParedOeste"), Vector3(-24.4, 0, -8), Vector3(-23.6, 11.2, 12))
	# tejado de chapa con cerchas: al este lo voló la explosión
	var t := Malla.new()
	for i in 11:
		var x := -24.0 + i * 4.0
		var falta := i >= 9 or i == 7
		if not falta:
			t.caja("chapa_techo", Vector3(x + 2, 11.75, 2), Vector3(4.02, 0.12, 20.8), c(Color("77726a"), _r.randf_range(0.8, 1.05)))
			if i % 3 == 1:
				t.caja("vidrio", Vector3(x + 2, 11.84, 2), Vector3(1.8, 0.04, 14), Color.WHITE)
		elif i != 10:
			t.caja("chapa_techo", Vector3(x + 1.2, 11.0, -4.6), Vector3(2.6, 0.08, 5.0), c(Color("5b4a3e")), false, Basis(Vector3(0.6, 0.1, 0.8).normalized(), 0.42))
		if i > 0:
			_cercha(t, x, 0.0 if i < 9 else 0.12 * (i - 8))
	_tapable(colgar(t, self, "Tejado"), Vector3(-24, 9.9, -8.4), Vector3(20, 12.0, 12.4))
	# la pared que da al reactor
	var e := Malla.new()
	for q in [[-8.0, -2.0, 0.0, 11.0], [4.0, 12.0, 0.0, 9.0], [-2.0, 4.0, 5.0, 10.2]]:
		e.caja("hormigon", Vector3(20, (q[2] + q[3]) / 2.0, (q[0] + q[1]) / 2.0), Vector3(0.7, q[3] - q[2], q[1] - q[0]), c(GRIS, 0.8), q[2] == 0.0)
		if q[2] == 0.0:
			choque(Vector3(20, 3, (q[0] + q[1]) / 2.0), Vector3(0.7, 6, q[1] - q[0]))
	for k in 6:  # franjas de peligro en el dintel
		e.caja("liso", Vector3(19.62, 5.35, -1.5 + k), Vector3(0.04, 0.42, 0.5), c(OCRE if k % 2 == 0 else Color("1d1b19"), 0.8))
		e.caja("liso", Vector3(19.62, 5.35, -1.0 + k), Vector3(0.04, 0.42, 0.5), c(Color("1d1b19"), 0.8))
	_tapable(colgar(e, self, "ParedReactor"), Vector3(19.6, 0, -8), Vector3(20.4, 11.0, 12))
	_puerta_pesada()
	# máquinas
	var dentro := Node3D.new()
	dentro.name = "Maquinas"
	detalle.add_child(dentro)
	for z in [-3.4, 7.0]:
		var tu := Piezas.poner("turbina", dentro, Vector3(3.5, 0.04, z), 0 if z < 0 else 180)
		tu.set_meta("turbina", true)
		choque(Vector3(3.5, 1.5, z), Vector3(14.2, 3.0, 3.6))
	generador = Piezas.poner("generador", dentro, Vector3(-17, 0.04, -5.2), 0)
	choque(Vector3(-17, 0.9, -5.2), Vector3(3.8, 1.8, 1.5))
	cuadro = Piezas.poner("cuadro", dentro, Vector3(-21.4, 0.04, -7.4), 0)
	choque(Vector3(-21.4, 1.1, -7.5), Vector3(1.4, 2.2, 0.6))
	escape = _humareda(Vector3(-18, 3.4, -5.3), 10, 2.2, Vector2(0.3, 1.8), 1.5, Color(0.2, 0.2, 0.2, 0.5))
	escape.emitting = false
	# cosas tiradas: tuberías, bidones y cajas
	var m := Malla.new()
	for i in 5:
		m.caja("oxido", Vector3(-9.0 + i * 0.14, 0.13 + 0.2 * (i % 2), 9.6 + i * 0.28), Vector3(5.0, 0.22, 0.22), c(Color("8a5a3c")), false, Basis(Vector3.UP, 0.04 * i))
	for i in 9:  # tubería por la pared norte
		m.caja("pintura", Vector3(-22.0 + i * 4.6, 3.1, -7.45), Vector3(4.4, 0.3, 0.3), c(Color("8fb0b5"), 0.8))
		m.caja("metal", Vector3(-19.8 + i * 4.6, 3.1, -7.45), Vector3(0.12, 0.42, 0.42), c(OSCURO))
	for q in [[-4.5, 10.9, 0.3], [-3.0, 11.0, -0.2], [-3.7, 9.9, 0.7], [12.8, 0.9, 0.2], [14.2, 1.9, 1.0]]:
		m.caja("madera", Vector3(q[0], 0.42, q[1]), Vector3(1.1, 0.76, 0.8), c(Color("a58c66"), 0.9), true, Basis(Vector3.UP, q[2]))
		choque(Vector3(q[0], 0.4, q[1]), Vector3(1.0, 0.8, 0.8), rad_to_deg(q[2]))
	colgar(m, dentro, "Trastos")
	for q in [Vector3(17.2, 0.04, 9.6), Vector3(16.6, 0.04, -6.0)]:
		Piezas.poner("escombro", dentro, q, q.z * 30.0, 0.5)
		choque_redondo(q, 1.3, 1.0)


func _cercha(t: RefCounted, x: float, cae: float) -> void:
	var g := Basis(Vector3.RIGHT, cae)
	var hierro := c(Color("7a5a48"), 0.8)
	t.caja("oxido", Vector3(x, 10.4 - cae * 3, 2), Vector3(0.14, 0.16, 20), hierro, false, g)
	t.caja("oxido", Vector3(x, 11.55, 2), Vector3(0.14, 0.16, 20), hierro)
	for k in 10:
		var z := -7.0 + k * 2.0
		t.caja("oxido", Vector3(x, 10.98, z), Vector3(0.08, 0.08, 2.3), hierro, false, Basis(Vector3.RIGHT, 0.52 if k % 2 == 0 else -0.52))


func _puerta_pesada() -> void:
	puerta = AnimatableBody3D.new()
	puerta.name = "PuertaPesada"
	puerta.position = Vector3(19.45, 0, 1)
	puerta.sync_to_physics = false
	add_child(puerta)
	var m := Malla.new()
	m.caja("metal", Vector3(0, 2.6, 0), Vector3(0.34, 5.1, 6.3), c(Color("8d8a72")))
	for y in [0.25, 1.75, 3.3, 4.9]:
		m.caja("oxido", Vector3(-0.2, y, 0), Vector3(0.12, 0.22, 6.3), c(OSCURO))
	for z in [-3.0, -1.0, 1.0, 3.0]:
		m.caja("oxido", Vector3(-0.2, 2.6, z), Vector3(0.12, 5.1, 0.2), c(OSCURO))
	for k in 9:
		m.caja("liso", Vector3(-0.19, 1.05, -2.8 + k * 0.7), Vector3(0.03, 0.55, 0.26), c(OCRE, 0.75), false, Basis(Vector3.RIGHT, 0.5))
	m.caja("metal", Vector3(-0.28, 1.4, 2.4), Vector3(0.12, 0.7, 0.1), c(ROJO))
	colgar(m, puerta, "Hoja")
	var tre := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.5, 1.5)
	var mt := StandardMaterial3D.new()
	mt.albedo_texture = load("res://assets/texturas/radiactivo.png")
	mt.roughness = 0.7
	q.material = mt
	tre.mesh = q
	tre.position = Vector3(-0.19, 2.55, 0)
	tre.rotation.y = -PI / 2
	puerta.add_child(tre)
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.4, 5.1, 6.3)
	f.shape = b
	f.position.y = 2.55
	puerta.add_child(f)


## Abre la puerta del reactor (o la deja abierta de golpe al cargar la partida).
func abrir_puerta(ya := false) -> void:
	var destino := Vector3(19.45, 0, 7.4)
	if ya:
		puerta.position = destino
		return
	var tw := create_tween()
	tw.tween_property(puerta, "position", destino, 5.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


# ------------------------------------------------------------------ el reactor

## Pared reventada: tramos de alturas distintas con hierros al aire. eje "x" (z fijo) o "z" (x fijo).
func _ruina(eje: String, fijo: float, de: float, a: float, bajo: float, alto: float, semilla: int, nombre: String) -> void:
	var m := Malla.new()
	var ruido := FastNoiseLite.new()
	ruido.seed = semilla
	ruido.frequency = 0.09
	var p := de
	var tope := 0.0
	while p < a - 0.05:
		var w := minf(_r.randf_range(0.9, 1.9), a - p)
		var h := lerpf(bajo, alto, clampf(0.5 + ruido.get_noise_1d(p * 1.7) * 1.3, 0.0, 1.0)) * _r.randf_range(0.93, 1.05)
		tope = maxf(tope, h)
		var medio := p + w / 2.0
		var y := 0.0
		while y < h - 0.05:  # tres tandas: abajo gris, arriba tiznado
			var hh := minf(4.0, h - y)
			var k := lerpf(0.85, 0.32, clampf((y + hh / 2) / alto, 0, 1)) * _r.randf_range(0.92, 1.05)
			var cen := Vector3(medio, y + hh / 2, fijo) if eje == "x" else Vector3(fijo, y + hh / 2, medio)
			m.caja("hormigon", cen, Vector3(w + 0.01, hh, 0.7) if eje == "x" else Vector3(0.7, hh, w + 0.01), c(GRIS, k), y == 0.0)
			y += hh
		for i in 2 + int(w * 1.5):  # hierros
			var s := p + _r.randf() * w
			var cen := Vector3(s, h + 0.4, fijo + _r.randf_range(-0.2, 0.2)) if eje == "x" else Vector3(fijo + _r.randf_range(-0.2, 0.2), h + 0.4, s)
			m.caja("oxido", cen, Vector3(0.045, _r.randf_range(0.9, 2.2), 0.045), c(Color("6a4a38")), false,
				Basis(Vector3(_r.randf_range(-1, 1), 0, _r.randf_range(-1, 1)).normalized(), _r.randf_range(0.0, 0.55)))
		if h > 6.5 and _r.randf() < 0.55:  # resto de una viga de piso
			var cen2 := Vector3(medio, 5.6, fijo) if eje == "x" else Vector3(fijo, 5.6, medio)
			var hacia := 1.0 if (eje == "x" and fijo < -5) or (eje == "z" and fijo < 36) else -1.0
			var largo := _r.randf_range(0.8, 2.6)
			cen2 += (Vector3(0, 0, hacia) if eje == "x" else Vector3(hacia, 0, 0)) * (largo / 2 + 0.3)
			m.caja("hormigon", cen2, Vector3(0.5, 0.45, largo) if eje == "x" else Vector3(largo, 0.45, 0.5), c(OSCURO, 0.8), false, Basis(Vector3.UP, _r.randf_range(-0.08, 0.08)))
		p += w
	var mi := colgar(m, self, nombre)
	if eje == "x":
		_tapable(mi, Vector3(de, 0, fijo - 0.4), Vector3(a, tope + 1, fijo + 0.4))
		choque(Vector3((de + a) / 2, 4, fijo), Vector3(a - de, 8, 0.7))
	else:
		_tapable(mi, Vector3(fijo - 0.4, 0, de), Vector3(fijo + 0.4, tope + 1, a))
		choque(Vector3(fijo, 4, (de + a) / 2), Vector3(0.7, 8, a - de))


func _reactor() -> void:
	_ruina("x", -20, 20, 52, 11.0, 21.0, 3, "RuinaNorte")
	_ruina("z", 20, -20, -8, 9.0, 18.0, 5, "RuinaOeste")
	_ruina("z", 52, -20, 3, 3.5, 15.0, 8, "RuinaEste")
	_ruina("x", 12, 20.4, 43, 2.6, 6.4, 11, "RuinaSur")
	# la esquina que voló: escombros que no se cruzan (los infectados sí trepan)
	var dentro := Node3D.new()
	dentro.name = "Reactor"
	detalle.add_child(dentro)
	for q in [[46.0, 13.0, 10.0, 1.0], [51.0, 11.0, 130.0, 1.15], [53.5, 6.0, 250.0, 0.95], [24.5, -16.5, 60.0, 0.8], [49.0, -17.0, 200.0, 0.9]]:
		Piezas.poner("escombro", dentro, Vector3(q[0], 0, q[1]), q[2], q[3])
		if q[1] < 0:
			choque_redondo(Vector3(q[0], 0, q[1]), 2.6 * q[3], 2.0)
	choque(Vector3(48.5, 2, 12.4), Vector3(12, 4, 0.8))
	choque(Vector3(53, 2, 7.6), Vector3(0.8, 4, 10))
	for q in [[43.5, 8.6, 0.0], [47.2, 4.0, 100.0], [26.0, -11.5, 40.0], [45.5, -13.0, 190.0], [30.0, 9.6, 300.0], [58.0, 17.0, 20.0]]:
		Piezas.poner("grafito", dentro, Vector3(q[0], 0.04, q[1]), q[2])
	Piezas.poner("pozo", self, POZO, 0)
	choque_redondo(POZO, 7.0, 1.6)
	var disco := MeshInstance3D.new()
	var q2 := PlaneMesh.new()
	q2.size = Vector2(11.4, 11.4)
	q2.material = _mat_brasa
	disco.mesh = q2
	disco.name = "Brasa"
	disco.position = POZO + Vector3(0, 0.06, 0)
	disco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(disco)
	var grua := Piezas.poner("grua", self, POZO, 0)
	_tapable(grua, POZO + Vector3(-8.5, 8.6, -2.6), POZO + Vector3(8.5, 11.6, 2.6))
	for x in [-7.9, 7.9]:
		for z in [-2.2, 2.2]:
			choque(POZO + Vector3(x, 1.5, z), Vector3(0.7, 3, 0.7))
	tapa = Piezas.poner("tapa", self, POZO + Vector3(0, TAPA_ARRIBA, 0), 12)
	_tapable(tapa, POZO + Vector3(-5.6, TAPA_ARRIBA, -5.6), POZO + Vector3(5.6, TAPA_ARRIBA + 1.3, 5.6))
	cadenas = Piezas.poner("cadenas", self, POZO, 0)
	malacate = Piezas.poner("malacate", self, MANIVELA, 180)
	choque(MANIVELA + Vector3(0, 0.6, 0), Vector3(1.5, 1.2, 1.0))
	poner_tapa(0.0)


## 0 = colgada, 1 = cerrada. Las cadenas se estiran con ella.
func poner_tapa(p: float) -> void:
	var y := lerpf(TAPA_ARRIBA, TAPA_ABAJO, p)
	tapa.position.y = y
	var arriba := 10.6
	cadenas.position.y = arriba
	cadenas.scale.y = maxf(arriba - y - 1.2, 0.2)
	brillo = 1.0 - smoothstep(0.55, 1.0, p) if p < 1.0 else 0.0


# ------------------------------------------------------------------ patio

func _patio() -> void:
	var g := Piezas.poner("garita", detalle, Vector3(5.2, 0.03, 49.5), 180)
	_tapable(g, Vector3(3.6, 0, 48), Vector3(6.8, 3.2, 51))
	choque(Vector3(5.2, 1.4, 48.25), Vector3(3.0, 2.8, 0.12))
	choque(Vector3(5.2, 1.4, 50.75), Vector3(3.0, 2.8, 0.12))
	choque(Vector3(6.65, 1.4, 49.5), Vector3(0.12, 2.8, 2.5))
	Piezas.poner("barrera", detalle, Vector3(-5.4, 0.03, 54.6), 0)
	Piezas.poner("cartel_planta", self, Vector3(-24, 0, 57.5), 0)
	choque(Vector3(-24, 1.5, 57.5), Vector3(12, 3, 0.4))
	for q in [[-20.0, 41.0, 24.0], [28.0, 40.0, 168.0], [44.0, 25.0, 74.0]]:
		var t := Piezas.poner("camion", detalle, Vector3(q[0], 0.03, q[1]), q[2])
		t.set_meta("camion", true)
		_tapable(t, Vector3(q[0] - 3.4, 0, q[1] - 2.2), Vector3(q[0] + 3.4, 3.0, q[1] + 2.2))
		choque(Vector3(q[0], 1.4, q[1]), Vector3(7.2, 2.8, 2.5), q[2])
	for q in [[60.0, 20.0, 40.0, 0.8], [57.0, 30.0, 170.0, 0.55], [36.0, 17.5, 90.0, 0.5], [64.0, 2.0, 10.0, 0.7]]:
		Piezas.poner("escombro", detalle, Vector3(q[0], 0, q[1]), q[2], q[3])
		choque_redondo(Vector3(q[0], 0, q[1]), 2.7 * q[3], 1.5)
	var m := Malla.new()
	for q in [[-30.0, 47.0], [14.0, 47.0], [-30.0, 24.0], [14.0, 24.0]]:  # farolas de hormigón
		m.caja("hormigon", Vector3(q[0], 3.4, q[1]), Vector3(0.2, 6.8, 0.2), c(GRIS, 0.85), true)
		m.caja("metal", Vector3(q[0] + 0.6, 6.75, q[1]), Vector3(1.3, 0.08, 0.08), c(OSCURO))
		choque(Vector3(q[0], 1.5, q[1]), Vector3(0.25, 3, 0.25))
	# muros de bloques de hormigón y cola de barriles amarillos
	for i in 5:
		m.caja("hormigon", Vector3(10.0 + i * 2.3, 0.45, 54.0), Vector3(2.1, 0.9, 0.6), c(GRIS, _r.randf_range(0.7, 0.95)), true, Basis(Vector3.UP, _r.randf_range(-0.12, 0.12)))
	colgar(m, detalle, "Farolas")
	var foco := BoxMesh.new()
	foco.size = Vector3(0.6, 0.1, 0.26)
	foco.material = _mat_foco
	for q in [[-30.0, 47.0], [14.0, 47.0], [-30.0, 24.0], [14.0, 24.0]]:
		var f := MeshInstance3D.new()
		f.mesh = foco
		f.position = Vector3(q[0] + 1.2, 6.7, q[1])
		detalle.add_child(f)
	letrero(detalle, Vector3(-9.2, 1.5, 55.12), 0, "СТОП", "KEEP OUT.\nNOTHING HAPPENED HERE.", ROJO)
	letrero(detalle, Vector3(12.0, 1.5, 55.12), 0, "ВНИМАНИЕ", "THE WARM SNOW IS NORMAL.\nDO NOT EAT IT.", OCRE)
	letrero(detalle, Vector3(-17.6, 2.3, 12.32), 0, "МАШИННЫЙ ЗАЛ", "TURBINE HALL\nSMILING IS MANDATORY", VERDE)
	letrero(detalle, Vector3(19.2, 2.4, -4.2), -90, "РЕАКТОР", "THERE IS NO REACTOR\nBEHIND THIS DOOR", ROJO)


func letrero(padre: Node3D, pos: Vector3, giro: float, grande: String, chico: String, col: Color) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = deg_to_rad(giro)
	padre.add_child(n)
	var m := Malla.new()
	m.caja("metal", Vector3.ZERO, Vector3(1.9, 1.15, 0.05), c(CREMA, 0.85))
	m.caja("pintura", Vector3(0, 0.34, 0.03), Vector3(1.8, 0.4, 0.02), c(col))
	colgar(m, n, "Chapa")
	for q in [[grande, 0.34, 64, "RussoOne-Regular", CREMA], [chico, -0.16, 34, "ChakraPetch-SemiBold", Color("2a2622")]]:
		var l := Label3D.new()
		l.text = q[0]
		l.font = load("res://assets/fuentes/%s.ttf" % q[3])
		l.font_size = q[2]
		l.pixel_size = 0.0042
		l.outline_size = 0
		l.modulate = q[4]
		l.shaded = true
		l.position = Vector3(0, q[1], 0.045)
		l.visibility_range_end = 60.0
		Letrero.ajustar(l, 1.7)
		n.add_child(l)


# ------------------------------------------------------------------ luces

func _luz(pos: Vector3, col: Color, fuerza: float, alcance: float, lista: Array) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = fuerza
	l.omni_range = alcance
	l.distance_fade_enabled = true
	l.distance_fade_begin = 90.0
	l.distance_fade_length = 30.0
	l.set_meta("fuerza", fuerza)
	detalle.add_child(l)
	lista.append(l)
	return l


func _luces() -> void:
	for x in [-18.0, 14.0]:
		_luz(Vector3(x, 4.5, 1.8), Color(1.0, 0.2, 0.1), 4.5, 21.0, luces_emergencia)
	_luz(Vector3(5.2, 3.6, 51.5), Color(1.0, 0.2, 0.1), 3.0, 13.0, luces_emergencia)
	_fuegos()
	for x in [-17.0, -3.0, 11.0]:
		_luz(Vector3(x, 7.5, 2.0), Color(1.0, 0.88, 0.66), 2.6, 17.0, luces_blancas)
	_luz(Vector3(28, 6.0, 8.0), Color(1.0, 0.85, 0.6), 2.0, 15.0, luces_blancas)
	for q in [[-28.8, 47.0], [15.2, 24.0]]:
		_luz(Vector3(q[0], 6.2, q[1]), Color(1.0, 0.82, 0.55), 2.2, 16.0, luces_blancas)
	# la luz del día que entra por el techo roto (sin sombra); de noche se apaga
	for x in [-16.0, 6.0]:
		_luz(Vector3(x, 8.0, 3.0), Color(0.78, 0.88, 1.0), 1.5, 19.0, luces_dia)
	brasa = OmniLight3D.new()
	brasa.position = POZO + Vector3(0, 4.5, 0)
	brasa.light_color = Color(1.0, 0.5, 0.2)
	brasa.light_energy = 5.0
	brasa.omni_range = 34.0
	brasa.omni_attenuation = 1.2
	detalle.add_child(brasa)


func poner_corriente(si: bool) -> void:
	corriente = si
	for l in luces_emergencia:
		l.visible = not si
	for l in luces_blancas:
		l.visible = si
	_mat_foco.emission_energy_multiplier = 3.0 if si else 0.0
	if escape:
		escape.emitting = si


# ------------------------------------------------------------------ cada fotograma

func en_nave(p: Vector3) -> bool:
	return nave.has_point(Vector2(p.x, p.z))


func en_reactor(p: Vector3) -> bool:
	return reactor.has_point(Vector2(p.x, p.z))


## Bajo techo: la nieve no llega al suelo (lo pregunta scripts/3d/invierno/nevada.gd).
func a_cubierto(p: Vector3) -> bool:
	var l := to_local(p)
	return en_nave(l) or (oficinas != null and oficinas.dentro(p))


## Alrededor del pozo abierto la nieve se derrite: centro x, centro z, radio, borde (radio 0 = nada).
func deshielo() -> Vector4:
	var c := to_global(POZO)
	return Vector4(c.x, c.z, 17.0 * smoothstep(0.0, 0.6, brillo), 6.0)


## Hasta qué altura no nieva ahí (las oficinas tienen dos plantas y la nave es muy alta).
func alto_cobijo(p: Vector3) -> float:
	if en_nave(to_local(p)):
		return 8.0
	return 5.6 if oficinas != null and oficinas.dentro(p) else 2.4


func actualizar(delta: float, d: float) -> void:
	_t += delta
	var cerca := d < (260.0 if not _cerca else 275.0)
	if cerca != _cerca:
		_cerca = cerca
		detalle.visible = cerca
	_mat_piloto.emission_energy_multiplier = 5.0 if fposmod(_t, 2.4) < 1.0 else 0.15
	_mat_baliza.set_shader_parameter("fuerza", 1.6 if fposmod(_t, 2.4) < 1.0 else 0.0)
	_mat_halo.set_shader_parameter("fuerza", brillo * (0.42 + 0.03 * sin(_t * 3.1)))
	halo.visible = brillo > 0.01
	for i in luces_fuego.size():
		luces_fuego[i].light_energy = 3.0 + 0.6 * sin(_t * 11.0 + i * 2.0) + 0.4 * sin(_t * 17.3 + i)
	_mat_haz.set_shader_parameter("fuerza", brillo)
	haz.visible = brillo > 0.01
	humo.emitting = brillo > 0.3
	_mat_brasa.albedo_color = Color.WHITE * (0.12 + brillo * (0.95 + 0.12 * sin(_t * 3.1) + 0.06 * sin(_t * 7.7)))
	brasa.light_energy = brillo * (7.5 + 0.7 * sin(_t * 3.1) + 0.4 * sin(_t * 7.7))
	var claro: float = mundo.reloj.luz_del_dia() * 2.6
	for l in luces_dia:
		l.light_energy = claro
		l.visible = claro > 0.05
	if corriente and cerca:
		var v := Piezas.parte(generador, "Volante")
		if v:
			v.rotation.x += delta * 14.0
	if d > 160.0:
		return
	# lo que tapa al jugador
	var arriba: bool = not mundo.primera_persona
	var suave: bool = mundo.camara_arriba.nueva and mundo.camara_arriba.con_fundido
	var a := to_local(mundo.jugador.global_position + Vector3(0, 0.9, 0))
	var b := to_local(mundo.camara.global_position)
	for q in tapables:
		var tapa_algo := false
		if arriba:
			var caja: AABB = q[1]
			for lado in [0.0, -2.6, 2.6]:
				var l := Vector3(lado, 0, 0)
				if caja.intersects_segment(a + l, b + l) != null:
					tapa_algo = true
					break
		CorteCamara.fundir(q[0], not tapa_algo, delta, suave)
