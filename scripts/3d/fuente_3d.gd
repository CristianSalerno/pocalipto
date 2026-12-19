extends Node3D
## FUENTE DE LA PLAZA ('Q' en el mapa: el centro; las casillas de alrededor son 'q').
## Un estanque redondo de piedra con dos escalinatas para meterse, y en medio un pedestal con
## dos platos de los que cae el agua en cortina; arriba, un chorro.
## El fondo baja hacia el centro: en el borde el agua te llega a las rodillas (0,6 m) y junto al
## pedestal, al pecho (1,2 m). Desde ~2 m del centro el agua ya moja la mochila.
## Los infectados no pueden entrar (un choque invisible en la capa de la orilla), así que
## dentro estás a salvo... si no te quedas pegado al borde, porque desde fuera te alcanzan.
##
##   vista de arriba:      escalinata (norte)
##                     ____/  \____
##                   /   ~ ~ ~ ~   \      borde de piedra (0,45 m de alto)
##                  |  ~  (  O  ) ~ |     pedestal con platos
##                   \____ ~ ~ ____/
##                        \  /
##                    escalinata (sur)

const R_EXT := 4.0  # radio de fuera del borde de piedra
const R_INT := 3.55  # radio de dentro (donde empieza el agua)
const R_ESCALERA := 4.5  # hasta dónde llega la escalinata (corta la acera)
const R_PEDESTAL := 0.75
const ALTO_BORDE := 0.45
const SUELO := 0.06  # altura de la acera
const AGUA_Y := -0.02  # altura del agua
const FONDO_BORDE := -0.62  # fondo junto al borde (0,6 m de agua)
const FONDO_CENTRO := -1.22  # fondo junto al pedestal (1,2 m de agua)
const MEDIO_HUECO := 0.19  # media anchura de cada escalinata (radianes): ~1,4 m
const LADO_PLAZA := 4.5  # media anchura del cuadrado que ocupa la fuente (9 × 9 casillas)
const SEGMENTOS := 72
const Atrezo = preload("res://scripts/3d/atrezo.gd")

var agua: Node  # scripts/3d/agua.gd
var mat_acera: Material
var _orilla: StaticBody3D
var _t_onda := 0.0
var _hojas: Array = []  # [nodo, fase, radio, ángulo]
var _sonido: AudioStreamPlayer3D
var _mat_piedra: StandardMaterial3D
var _mat_musgo: StandardMaterial3D


func configurar(p_agua: Node, p_mat_acera: Material) -> void:
	agua = p_agua
	mat_acera = p_mat_acera


func _ready() -> void:
	add_to_group("fuentes")
	_mat_piedra = Atrezo.mat("hormigon", Color(0.86, 0.83, 0.76), 0.55, true).duplicate()
	_mat_piedra.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_musgo = Atrezo.mat("hormigon", Color(0.42, 0.5, 0.4), 0.7, true).duplicate()
	_mat_musgo.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_musgo.roughness = 0.55  # húmeda: brilla un poco
	_construir_suelo_y_borde()
	_construir_fondo()
	_construir_escalinatas()
	_construir_pedestal()
	_construir_agua()
	_construir_hojas()
	_construir_choques()
	_construir_sonido()
	if agua:
		agua.fuentes.append(self)
	Fisica.cambiada.connect(func(clave, _v): if clave == "agua": _actualizar_orilla())


# ---------------------------------------------------------------- cuánta agua hay

func _en_hueco(angulo: float) -> bool:
	# Escalinatas en el norte (-Z) y en el sur (+Z) de la fuente (en sus coordenadas)
	var a := wrapf(angulo, -PI, PI)
	return absf(absf(a) - PI / 2.0) < MEDIO_HUECO


func _angulo(local: Vector3) -> float:
	return atan2(local.z, local.x)


func fondo_en(r: float, hueco: bool) -> float:
	if r <= R_INT:
		return lerpf(FONDO_CENTRO, FONDO_BORDE, smoothstep(1.0, R_INT, r))
	if hueco and r <= R_ESCALERA:
		return lerpf(FONDO_BORDE, SUELO, (r - R_INT) / (R_ESCALERA - R_INT))
	return 0.0


## Vector2(profundidad, altura del fondo) en el punto p (del mundo). Fuera del agua: (0, 0).
func agua_en(p: Vector3) -> Vector2:
	var local := to_local(p)
	var r := Vector2(local.x, local.z).length()
	if r > R_ESCALERA:
		return Vector2.ZERO
	var hueco := _en_hueco(_angulo(local))
	if r > R_INT and not hueco:
		return Vector2.ZERO
	var fondo := fondo_en(r, hueco)
	var hondo := AGUA_Y - fondo
	if hondo <= 0.0:
		return Vector2.ZERO
	return Vector2(hondo, fondo)


# ---------------------------------------------------------------- piezas

## Un cuadrilátero (a, b, c, d en orden) con su normal mirando hacia "hacia".
func _cuad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, hacia: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.length() < 0.00001:
		n = (c - a).cross(d - a)
	n = n.normalized()
	if n.dot(hacia) < 0.0:
		n = -n
	for v in [a, b, c, a, c, d]:
		st.set_normal(n)
		st.add_vertex(v)


func _malla(st: SurfaceTool, mat: Material, sombra := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _punto(r: float, a: float, y: float) -> Vector3:
	return Vector3(cos(a) * r, y, sin(a) * r)


## La acera alrededor (el cuadrado de 9 × 9 menos el círculo) y el borde de piedra.
func _construir_suelo_y_borde() -> void:
	var acera := SurfaceTool.new()
	acera.begin(Mesh.PRIMITIVE_TRIANGLES)
	var borde := SurfaceTool.new()
	borde.begin(Mesh.PRIMITIVE_TRIANGLES)
	var musgo := SurfaceTool.new()
	musgo.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tope := SUELO + ALTO_BORDE
	for i in SEGMENTOS:
		var a0 := TAU * i / SEGMENTOS
		var a1 := TAU * (i + 1) / SEGMENTOS
		var am := (a0 + a1) / 2.0
		var hueco := _en_hueco(am)
		var dentro := R_ESCALERA if hueco else R_EXT
		# Acera: del círculo al borde del cuadrado
		var c0 := LADO_PLAZA / maxf(absf(cos(a0)), absf(sin(a0)))
		var c1 := LADO_PLAZA / maxf(absf(cos(a1)), absf(sin(a1)))
		_cuad(acera, _punto(dentro, a0, SUELO), _punto(c0, a0, SUELO), _punto(c1, a1, SUELO), _punto(dentro, a1, SUELO), Vector3.UP)
		if hueco:
			continue
		# Borde de piedra: arriba (con un bisel), pared de fuera y pared de dentro
		var bisel := 0.05
		_cuad(borde, _punto(R_INT + bisel, a0, tope), _punto(R_EXT - bisel, a0, tope), _punto(R_EXT - bisel, a1, tope), _punto(R_INT + bisel, a1, tope), Vector3.UP)
		_cuad(borde, _punto(R_EXT - bisel, a0, tope), _punto(R_EXT, a0, tope - bisel), _punto(R_EXT, a1, tope - bisel), _punto(R_EXT - bisel, a1, tope), Vector3(cos(am), 1, sin(am)))
		_cuad(borde, _punto(R_INT, a0, tope - bisel), _punto(R_INT + bisel, a0, tope), _punto(R_INT + bisel, a1, tope), _punto(R_INT, a1, tope - bisel), Vector3(-cos(am), 1, -sin(am)))
		_cuad(borde, _punto(R_EXT, a0, SUELO), _punto(R_EXT, a0, tope - bisel), _punto(R_EXT, a1, tope - bisel), _punto(R_EXT, a1, SUELO), Vector3(cos(am), 0, sin(am)))
		_cuad(borde, _punto(R_INT, a0, AGUA_Y + 0.12), _punto(R_INT, a0, tope - bisel), _punto(R_INT, a1, tope - bisel), _punto(R_INT, a1, AGUA_Y + 0.12), Vector3(-cos(am), 0, -sin(am)))
		# Debajo del agua (y justo encima), la pared tiene verdín
		_cuad(musgo, _punto(R_INT, a0, FONDO_BORDE), _punto(R_INT, a0, AGUA_Y + 0.12), _punto(R_INT, a1, AGUA_Y + 0.12), _punto(R_INT, a1, FONDO_BORDE), Vector3(-cos(am), 0, -sin(am)))
		# Tapas al lado de cada escalinata
		for lado in [[a0, _en_hueco(a0 - TAU / SEGMENTOS / 2.0), -1.0], [a1, _en_hueco(a1 + TAU / SEGMENTOS / 2.0), 1.0]]:
			if lado[1]:
				var a: float = lado[0]
				var hacia: Vector3 = Vector3(-sin(a), 0, cos(a)) * float(lado[2])
				_cuad(borde, _punto(R_INT, a, FONDO_BORDE), _punto(R_EXT, a, FONDO_BORDE), _punto(R_EXT, a, tope), _punto(R_INT, a, tope), hacia)
	_malla(acera, mat_acera if mat_acera else _mat_piedra, false)
	_malla(borde, _mat_piedra)
	_malla(musgo, _mat_musgo, false)


## El fondo del estanque: baja hacia el pedestal.
func _construir_fondo() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var anillos := 10
	for i in SEGMENTOS:
		var a0 := TAU * i / SEGMENTOS
		var a1 := TAU * (i + 1) / SEGMENTOS
		for j in anillos:
			var r0 := lerpf(R_PEDESTAL - 0.05, R_INT, float(j) / anillos)
			var r1 := lerpf(R_PEDESTAL - 0.05, R_INT, float(j + 1) / anillos)
			_cuad(st, _punto(r0, a0, fondo_en(r0, false)), _punto(r1, a0, fondo_en(r1, false)), _punto(r1, a1, fondo_en(r1, false)), _punto(r0, a1, fondo_en(r0, false)), Vector3.UP)
	_malla(st, _mat_musgo, false)


## Escalinatas para meterse: escalones de piedra que bajan al agua.
func _construir_escalinatas() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var escalones := 4
	for centro in [PI / 2.0, -PI / 2.0]:
		var a0: float = centro - MEDIO_HUECO
		var a1: float = centro + MEDIO_HUECO
		for k in escalones:
			var r_fuera := lerpf(R_ESCALERA, R_INT, float(k) / escalones)
			var r_dentro := lerpf(R_ESCALERA, R_INT, float(k + 1) / escalones)
			var y := lerpf(SUELO, FONDO_BORDE, float(k + 1) / (escalones + 0.5))
			var y_antes := SUELO if k == 0 else lerpf(SUELO, FONDO_BORDE, float(k) / (escalones + 0.5))
			var hacia_dentro := Vector3(-cos(centro), 0, -sin(centro))
			# Pisada y tabica
			_cuad(st, _punto(r_dentro, a0, y), _punto(r_fuera, a0, y), _punto(r_fuera, a1, y), _punto(r_dentro, a1, y), Vector3.UP)
			_cuad(st, _punto(r_fuera, a0, y), _punto(r_fuera, a0, y_antes), _punto(r_fuera, a1, y_antes), _punto(r_fuera, a1, y), hacia_dentro)
			# Laterales (para que no se vea el hueco)
			for a in [a0, a1]:
				var lado := Vector3(-sin(a), 0, cos(a)) * (1.0 if a == a0 else -1.0)
				_cuad(st, _punto(r_dentro, a, FONDO_BORDE - 0.05), _punto(r_fuera, a, FONDO_BORDE - 0.05), _punto(r_fuera, a, SUELO), _punto(r_dentro, a, SUELO), lado)
	_malla(st, _mat_musgo, false)


## Pedestal en el centro, con dos platos de los que cae el agua.
func _construir_pedestal() -> void:
	# Columna baja (desde el fondo)
	var base := CylinderMesh.new()
	base.top_radius = R_PEDESTAL * 0.9
	base.bottom_radius = R_PEDESTAL
	base.height = 0.6 - FONDO_CENTRO
	var mi := MeshInstance3D.new()
	mi.mesh = base
	mi.material_override = _mat_piedra
	mi.position.y = (0.6 + FONDO_CENTRO) / 2.0
	add_child(mi)
	_plato(1.6, 0.6, 0.32, 0.86)  # plato grande
	var columna := CylinderMesh.new()
	columna.top_radius = 0.16
	columna.bottom_radius = 0.24
	columna.height = 0.9
	mi = MeshInstance3D.new()
	mi.mesh = columna
	mi.material_override = _mat_piedra
	mi.position.y = 0.86 + 0.45
	add_child(mi)
	_plato(0.8, 1.72, 0.2, 1.88)  # plato pequeño
	var bola := SphereMesh.new()
	bola.radius = 0.13
	bola.height = 0.3
	mi = MeshInstance3D.new()
	mi.mesh = bola
	mi.material_override = _mat_piedra
	mi.position.y = 2.0
	add_child(mi)
	# Cortinas de agua que caen de cada plato
	_cortina(1.6, 0.84, AGUA_Y, 1.68)
	_cortina(0.8, 1.86, 0.8, 0.86)
	# Chorro de arriba y salpicaduras donde cae la cortina
	add_child(_chorro())
	add_child(_espuma_caida(1.66, AGUA_Y))
	add_child(_espuma_caida(0.84, 0.8))


func _plato(radio: float, y_base: float, alto: float, y_agua: float) -> void:
	var cuenco := CylinderMesh.new()
	cuenco.top_radius = radio
	cuenco.bottom_radius = radio * 0.35
	cuenco.height = alto
	var mi := MeshInstance3D.new()
	mi.mesh = cuenco
	mi.material_override = _mat_piedra
	mi.position.y = y_agua - 0.14 - alto / 2.0  # el agua del plato tiene 14 cm
	add_child(mi)
	var labio := TorusMesh.new()
	labio.inner_radius = radio - 0.05
	labio.outer_radius = radio + 0.04
	labio.rings = 48
	mi = MeshInstance3D.new()
	mi.mesh = labio
	mi.material_override = _mat_piedra
	mi.position.y = y_agua + 0.01
	add_child(mi)
	_disco_agua(radio - 0.02, y_agua - 0.005, 0.3, 0.15)


func _disco_agua(radio: float, y: float, absorcion: float, espuma := 0.8) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 64
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		for v in [Vector3(0, y, 0), _punto(radio, a0, y), _punto(radio, a1, y)]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if agua:
		mi.material_override = agua.material
		mi.set_instance_shader_parameter("color_claro", Color(0.42, 0.62, 0.55))
		mi.set_instance_shader_parameter("color_hondo", Color(0.04, 0.16, 0.16))
		mi.set_instance_shader_parameter("absorcion", absorcion)
		mi.set_instance_shader_parameter("espuma", espuma)
	add_child(mi)
	return mi


func _construir_agua() -> void:
	_disco_agua(R_ESCALERA, AGUA_Y, 0.95)


## Agua que cae del borde de un plato: un tubo sin tapas con rayas que bajan.
func _cortina(radio: float, y_arriba: float, y_abajo: float, radio_abajo: float) -> void:
	var tubo := CylinderMesh.new()
	tubo.top_radius = radio + 0.02
	tubo.bottom_radius = radio_abajo
	tubo.height = y_arriba - y_abajo
	tubo.cap_top = false
	tubo.cap_bottom = false
	tubo.radial_segments = 48
	tubo.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = tubo
	mi.position.y = (y_arriba + y_abajo) / 2.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = _material_cortina()
	add_child(mi)


static var _mat_cortina: ShaderMaterial


func _material_cortina() -> ShaderMaterial:
	if _mat_cortina:
		return _mat_cortina
	var s := Shader.new()
	s.code = """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, specular_schlick_ggx;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
void fragment() {
	// Hilos de agua: el ruido se estira mucho hacia abajo y baja deprisa
	float s1 = texture(ruido, vec2(UV.x * 26.0, UV.y * 0.28 - TIME * 0.9)).r;
	float s2 = texture(ruido, vec2(UV.x * 61.0 + 0.37, UV.y * 0.45 - TIME * 1.45)).r;
	float hilos = smoothstep(0.45, 0.8, s1 * 0.6 + s2 * 0.55);
	float fres = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0);
	float arriba = smoothstep(0.0, 0.05, UV.y);  // nace en el borde del plato
	float abajo = 1.0 - smoothstep(0.75, 1.0, UV.y) * 0.6;  // abajo se rompe en espuma
	ALBEDO = vec3(0.86, 0.93, 0.96);
	ALPHA = clamp(0.04 + hilos * 0.5 + fres * 0.35, 0.0, 0.8) * arriba * abajo;
	ROUGHNESS = 0.05;
	SPECULAR = 0.8;
	EMISSION = vec3(0.05, 0.07, 0.08) * hilos;
}
"""
	_mat_cortina = ShaderMaterial.new()
	_mat_cortina.shader = s
	var ruido := FastNoiseLite.new()
	ruido.frequency = 0.05
	var tex := NoiseTexture2D.new()
	tex.seamless = true
	tex.width = 256
	tex.height = 256
	tex.noise = ruido
	tex.generate_mipmaps = true
	_mat_cortina.set_shader_parameter("ruido", tex)
	return _mat_cortina


func _material_gota(color: Color, tam: Vector2) -> QuadMesh:
	var malla := QuadMesh.new()
	malla.size = tam
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = color
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.roughness = 0.1
	m.vertex_color_use_as_albedo = true
	malla.material = m
	return malla


## El chorro que sale de la bola de arriba y cae en el plato pequeño.
func _chorro() -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.amount = 140
	g.lifetime = 0.75
	g.position.y = 2.08
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 14.0
	pm.initial_velocity_min = 1.6
	pm.initial_velocity_max = 2.2
	pm.gravity = Vector3(0, -9.8, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	var rampa := Gradient.new()
	rampa.set_color(0, Color(1, 1, 1, 0.8))
	rampa.set_color(1, Color(1, 1, 1, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = rampa
	pm.color_ramp = gt
	g.process_material = pm
	g.draw_pass_1 = _material_gota(Color(0.85, 0.93, 1.0, 0.7), Vector2(0.03, 0.09))
	g.visibility_aabb = AABB(Vector3(-1.5, -1.5, -1.5), Vector3(3, 3, 3))
	return g


## Salpicaduras y bruma donde cae una cortina.
func _espuma_caida(radio: float, y: float) -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.amount = int(60 * radio)
	g.lifetime = 0.6
	g.position.y = y + 0.02
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_radius = radio
	pm.emission_ring_inner_radius = radio - 0.06
	pm.emission_ring_height = 0.02
	pm.direction = Vector3.UP
	pm.spread = 50.0
	pm.initial_velocity_min = 0.4
	pm.initial_velocity_max = 1.2
	pm.gravity = Vector3(0, -6.0, 0)
	pm.scale_min = 0.8
	pm.scale_max = 2.2
	var rampa := Gradient.new()
	rampa.set_color(0, Color(1, 1, 1, 0.55))
	rampa.set_color(1, Color(1, 1, 1, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = rampa
	pm.color_ramp = gt
	g.process_material = pm
	g.draw_pass_1 = _material_gota(Color(0.9, 0.95, 1.0, 0.5), Vector2(0.06, 0.06))
	g.visibility_aabb = AABB(Vector3(-2.5, -1, -2.5), Vector3(5, 2.5, 5))
	return g


## Unas hojas secas que flotan y giran despacio (está todo abandonado).
func _construir_hojas() -> void:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = int(global_position.x * 31 + global_position.z * 17)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.27, 0.2, 0.11)
	mat.roughness = 0.6
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 9:
		var hoja := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.06, 0.11) * rnd.randf_range(0.8, 1.3)
		q.orientation = PlaneMesh.FACE_Y
		hoja.mesh = q
		hoja.material_override = mat
		hoja.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(hoja)
		_hojas.append([hoja, rnd.randf() * TAU, rnd.randf_range(1.9, 3.3), rnd.randf() * TAU])


func _construir_choques() -> void:
	# Borde de piedra y pedestal: no los atraviesa nadie
	var piedra := StaticBody3D.new()
	piedra.collision_layer = 1
	add_child(piedra)
	var pasos := 36
	for i in pasos:
		var a := TAU * (i + 0.5) / pasos
		if _en_hueco(a) or _en_hueco(a - TAU / pasos * 0.5) or _en_hueco(a + TAU / pasos * 0.5):
			continue
		var forma := CollisionShape3D.new()
		var caja := BoxShape3D.new()
		caja.size = Vector3(R_EXT - R_INT, 1.2, TAU * R_EXT / pasos + 0.05)
		forma.shape = caja
		forma.position = _punto((R_EXT + R_INT) / 2.0, a, 0.6)
		forma.rotation.y = -a
		piedra.add_child(forma)
	var pie := CollisionShape3D.new()
	var cil := CylinderShape3D.new()
	cil.radius = R_PEDESTAL + 0.05
	cil.height = 2.5
	pie.shape = cil
	pie.position.y = 1.25
	piedra.add_child(pie)
	# La orilla: solo para los infectados (y los vehículos)
	_orilla = StaticBody3D.new()
	add_child(_orilla)
	var forma := CollisionShape3D.new()
	var dentro := CylinderShape3D.new()
	dentro.radius = R_ESCALERA
	dentro.height = 2.0
	forma.shape = dentro
	forma.position.y = 1.0
	_orilla.add_child(forma)
	_actualizar_orilla()


func _actualizar_orilla() -> void:
	if _orilla == null:
		return
	# Con el agua nueva apagada, nadie entra (como los lagos de antes)
	_orilla.collision_layer = agua.CAPA_ORILLA if (agua and agua.activa()) else (1 | 64)


func _construir_sonido() -> void:
	_sonido = AudioStreamPlayer3D.new()
	var ruta := "res://assets/audio/sfx/agua_fuente.wav"
	if ResourceLoader.exists(ruta):
		_sonido.stream = load(ruta)  # se repite solo (loop_mode en agua_fuente.wav.import)
	_sonido.unit_size = 4.0
	_sonido.max_distance = 32.0
	_sonido.volume_db = -4.0
	_sonido.position.y = 0.8
	add_child(_sonido)


func _process(delta: float) -> void:
	if _sonido.stream and not _sonido.playing and Fisica.on("sonido"):
		_sonido.play(randf() * 2.0)
	elif _sonido.playing and not Fisica.on("sonido"):
		_sonido.stop()
	var cerca := true
	var cam := get_viewport().get_camera_3d()
	if cam:
		cerca = cam.global_position.distance_to(global_position) < 45.0
	if not cerca:
		return
	# Anillos donde cae el agua de la cortina grande
	_t_onda -= delta
	if _t_onda <= 0.0 and agua:
		_t_onda = 0.33
		var a := randf() * TAU
		agua.onda(to_global(_punto(1.68 + randf() * 0.1, a, 0)), 0.45)
	# Las hojas flotan, giran y se mecen
	var t := Time.get_ticks_msec() / 1000.0
	for h in _hojas:
		var hoja: MeshInstance3D = h[0]
		h[3] += delta * 0.03 / h[2]
		hoja.position = _punto(h[2] + sin(t * 0.2 + h[1]) * 0.15, h[3], AGUA_Y + 0.006 + sin(t * 1.3 + h[1]) * 0.004)
		hoja.rotation = Vector3(sin(t + h[1]) * 0.05, h[1] + t * 0.05, 0)
