extends GPUParticles3D
## HOJAS QUE CAEN (lote 3, interruptor "hojas" en F2): en el bosque, alrededor del jugador, caen
## hojas despacio, girando y llevadas por el viento global. Fuera del bosque se van apagando.
## Una sola caja de partículas que sigue al jugador: no gasta casi nada.

var mg: Node  # mundo_grande.gd
var _proceso := ParticleProcessMaterial.new()
var _reloj := 0.0


func configurar(p_mg: Node) -> void:
	mg = p_mg
	name = "HojasCaen"
	amount = 90
	lifetime = 9.0
	preprocess = 9.0
	visibility_aabb = AABB(Vector3(-20, -14, -20), Vector3(40, 26, 40))
	_proceso.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	_proceso.emission_box_extents = Vector3(16, 1.5, 16)
	_proceso.direction = Vector3(0, -1, 0)
	_proceso.spread = 25.0
	_proceso.initial_velocity_min = 0.2
	_proceso.initial_velocity_max = 0.6
	_proceso.gravity = Vector3(0, -0.55, 0)
	_proceso.damping_min = 0.3
	_proceso.damping_max = 0.6
	_proceso.angular_velocity_min = -160.0
	_proceso.angular_velocity_max = 160.0
	_proceso.angle_min = 0.0
	_proceso.angle_max = 360.0
	_proceso.turbulence_enabled = true
	_proceso.turbulence_noise_strength = 1.4
	_proceso.turbulence_noise_scale = 3.0
	_proceso.turbulence_influence_min = 0.05
	_proceso.turbulence_influence_max = 0.15
	_proceso.scale_min = 0.6
	_proceso.scale_max = 1.3
	var colores := Gradient.new()
	colores.set_color(0, Color(0.55, 0.45, 0.16))
	colores.set_color(1, Color(0.42, 0.24, 0.1))
	colores.add_point(0.5, Color(0.35, 0.38, 0.13))
	var tex := GradientTexture1D.new()
	tex.gradient = colores
	_proceso.color_initial_ramp = tex
	process_material = _proceso
	# La hoja: silueta de abedul (rabo, panza ancha, borde con dientes y punta), doblada por el nervio.
	# Antes era un rombo liso y, al pasar cerca de la cámara, parecía un cartón.
	var medio := [Vector2(0.0, 0.066), Vector2(0.002, 0.034), Vector2(0.019, 0.031), Vector2(0.027, 0.02), Vector2(0.026, 0.013),
		Vector2(0.03, 0.008), Vector2(0.024, -0.004), Vector2(0.024, -0.009), Vector2(0.015, -0.022), Vector2(0.014, -0.027), Vector2(0.0, -0.05)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for lado in [1.0, -1.0]:
		for i in medio.size() - 1:
			var a: Vector2 = medio[i]
			var b: Vector2 = medio[i + 1]
			var puntos := [Vector3(0, 0, a.y), Vector3(a.x * lado, a.x * 0.35, a.y), Vector3(b.x * lado, b.x * 0.35, b.y),
				Vector3(0, 0, a.y), Vector3(b.x * lado, b.x * 0.35, b.y), Vector3(0, 0, b.y)]
			for p: Vector3 in puntos:
				var tono := 0.62 if p.x == 0.0 else 1.0  # el nervio, más oscuro
				st.set_color(Color(tono, tono, tono))
				st.set_normal(Vector3(-0.33 * lado, 0.94, 0))
				st.add_vertex(p)
	var hoja := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.9
	mat.backlight_enabled = true
	mat.backlight = Color(0.3, 0.25, 0.1)
	# La que pasa pegada a la cámara se deshace en vez de cruzar media pantalla
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_OBJECT_DITHER
	mat.distance_fade_min_distance = 0.9
	mat.distance_fade_max_distance = 2.4
	hoja.surface_set_material(0, mat)
	draw_pass_1 = hoja
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	emitting = false
	MundoVivo.cambiada.connect(func(clave: String, _v: bool): if clave == "hojas": _revisar())


func _process(delta: float) -> void:
	var jugador: Node3D = mg.mundo.jugador
	if jugador == null:
		return
	var p := jugador.global_position
	global_position = Vector3(p.x, p.y + 9.0, p.z)
	# El viento empuja las hojas hacia donde sopla
	var v: Vector2 = MundoVivo.viento_direccion * (0.4 + MundoVivo.viento_fuerza * 2.0)
	_proceso.gravity = Vector3(v.x, -0.55, v.y)
	_reloj -= delta
	if _reloj <= 0.0:
		_reloj = 1.0
		_revisar()


## ¿Hay bosque alrededor? Cuánto (0 a 1) dice cuántas hojas caen.
func _revisar() -> void:
	var jugador: Node3D = mg.mundo.jugador
	if jugador == null or not MundoVivo.on("hojas") or jugador.global_position.y < -1.0:
		emitting = false
		return
	var p := jugador.global_position
	var bosque := 0
	for d in [Vector2.ZERO, Vector2(14, 0), Vector2(-14, 0), Vector2(0, 14), Vector2(0, -14)]:
		if mg.bioma(p.x + d.x, p.z + d.y) == "bosque":
			bosque += 1
	amount_ratio = bosque / 5.0
	emitting = bosque > 0
