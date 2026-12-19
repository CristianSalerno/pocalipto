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
	# La hoja: un rombo doblado por el medio, de 7 cm
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in [Vector3(0, 0, -0.05), Vector3(0.03, 0.008, 0), Vector3(0, 0, 0.05), Vector3(0, 0, -0.05), Vector3(0, 0, 0.05), Vector3(-0.03, 0.008, 0)]:
		st.set_normal(Vector3.UP)
		st.add_vertex(v)
	var hoja := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.9
	mat.backlight_enabled = true
	mat.backlight = Color(0.3, 0.25, 0.1)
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
