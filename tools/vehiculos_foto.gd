extends SceneTree
## Foto de cerca de vehículos de verdad (con física, luces y ruedas), VR-01. Uso:
## tools/capturas_luz/godot_quieto.sh --path . -s res://tools/vehiculos_foto.gd -- carpeta toma:clave toma:clave…
## tomas: dia · rueda · cola (noche, frenando y con giro) · noche (de frente, luces) · rapida (rueda girando)

var mundo: Node3D
var cam: Camera3D
var sol: DirectionalLight3D
var amb: Environment


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	root.size = Vector2i(1280, 720)
	mundo = Node3D.new()
	root.add_child(mundo)
	await process_frame
	var we := WorldEnvironment.new()
	amb = Environment.new()
	we.environment = amb
	amb.background_mode = Environment.BG_SKY
	amb.sky = Sky.new()
	amb.sky.sky_material = ProceduralSkyMaterial.new()
	amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	amb.ssao_enabled = true
	amb.glow_enabled = true
	mundo.add_child(we)
	sol = DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-42, -140, 0)
	sol.shadow_enabled = true
	mundo.add_child(sol)
	var piso := StaticBody3D.new()
	var f := CollisionShape3D.new()
	f.shape = WorldBoundaryShape3D.new()
	piso.add_child(f)
	var m := MeshInstance3D.new()
	m.mesh = PlaneMesh.new()
	m.mesh.size = Vector2(200, 200)
	var mp := StandardMaterial3D.new()
	mp.albedo_color = Color(0.25, 0.24, 0.23)
	m.material_override = mp
	piso.add_child(m)
	mundo.add_child(piso)
	cam = Camera3D.new()
	mundo.add_child(cam)
	cam.current = true
	for t in a.slice(1):
		var p := t.split(":")
		await _toma(p[0], p[1], a[0].path_join("%s_%s.png" % [p[0], p[1]]))
	quit()


func _toma(toma: String, clave: String, salida: String) -> void:
	var v = load("res://scripts/3d/vehiculo_3d.gd").new()
	v.modelo = clave
	mundo.add_child(v)
	v.set_physics_process(false)
	v.conducido = true
	v.motor_encendido = true
	v.salud = v.vida_max
	v.energia = v.energia_max
	for p in v.partes:
		v.partes[p] = true
	var noche := toma == "noche" or toma == "cola"
	sol.light_energy = 0.03 if noche else 1.2
	amb.background_energy_multiplier = 0.03 if noche else 1.0
	amb.ambient_light_sky_contribution = 1.0
	v.factor_luz = 1.0 if noche else 0.0
	v.luces_on = noche
	v._actualizar_estado()
	v.frenando_ahora = toma == "cola"
	v.giro_volante = 0.8 if toma == "cola" else 0.0
	v.velocidad = 5.0 if toma == "cola" else 0.0
	for i in 34:
		v.opticas.paso(1.0 / 60.0)
	if toma == "rapida":
		v.peso.giran[0] = 22.0
		v.peso.giran[1] = 22.0
		v.opticas.paso(0.016)
	var c: AABB = v._caja
	var r = v.dibujo.piezas.get("rueda_di", v.dibujo.piezas.get("rueda_ti"))
	if (toma == "rueda" or toma == "rapida") and r:
		cam.fov = 28
		cam.position = r.global_position + Vector3(-1.9, 0.35, -0.8)
		cam.look_at(r.global_position)
	else:
		cam.fov = 38
		var l := maxf(c.size.z, 2.0)
		var z := 1.0 if toma == "cola" else -1.0
		cam.position = Vector3(-l * 0.62, c.size.y * 0.85, z * l * 1.15)
		cam.look_at(Vector3(0, c.size.y * 0.4, z * l * 0.12))
	for i in 20:
		await process_frame
	root.get_texture().get_image().save_png(salida)
	v.queue_free()
	await process_frame
