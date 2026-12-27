extends SceneTree
## Foto de un arma DENTRO de Godot (el GLB con su material), sin cargar la partida.
## ... -s res://_referencias/blender/armas_aaa/ver_en_godot.gd -- <glb> <material> <salida.jpg> <dia|noche> <fp|mira|cerca|lado> [nodo:dx,dy,dz,gx,gy,gz | nodo:no ...]
## Movimientos en mm y grados, ejes de Godot: los mismos de datos/armas_animacion.gd.

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var mundo := Node3D.new()
	root.add_child(mundo)
	root.size = Vector2i(1920, 1080)
	root.msaa_3d = Viewport.MSAA_4X
	var noche := a[3] == "noche"
	var amb := Environment.new()
	amb.background_mode = Environment.BG_SKY
	amb.sky = Sky.new()
	var cielo := ProceduralSkyMaterial.new()
	if noche:
		cielo.sky_top_color = Color(0.01, 0.013, 0.025); cielo.sky_horizon_color = Color(0.03, 0.035, 0.05)
		cielo.ground_bottom_color = Color(0.006, 0.006, 0.006); cielo.ground_horizon_color = Color(0.02, 0.022, 0.026)
	else:
		cielo.sky_top_color = Color(0.32, 0.45, 0.66); cielo.sky_horizon_color = Color(0.72, 0.74, 0.74)
		cielo.ground_bottom_color = Color(0.12, 0.11, 0.09); cielo.ground_horizon_color = Color(0.42, 0.40, 0.36)
	amb.sky.sky_material = cielo
	amb.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	amb.tonemap_mode = Environment.TONE_MAPPER_AGX
	amb.ssao_enabled = true
	amb.ssao_radius = 0.05
	var we := WorldEnvironment.new()
	we.environment = amb
	mundo.add_child(we)
	var luz: Light3D
	if noche:
		luz = SpotLight3D.new()
		luz.light_energy = 1.6; luz.spot_range = 12.0; luz.spot_angle = 38.0; luz.light_color = Color(1, 0.95, 0.85)
		luz.position = Vector3(-0.22, 0.16, 0.25)
		luz.rotation_degrees = Vector3(-6, -8, 0)
	else:
		luz = DirectionalLight3D.new()
		luz.light_energy = 1.25; luz.light_color = Color(1, 0.95, 0.86)
		luz.rotation_degrees = Vector3(-48, 38, 0)
	luz.shadow_enabled = true
	mundo.add_child(luz)
	var arma: Node3D = (load("res://assets/armas/%s.glb" % a[0]) as PackedScene).instantiate()
	var mat: Material = load("res://assets/armas/materiales/%s.tres" % a[1])
	for m in arma.find_children("*", "MeshInstance3D", true, false):
		for i in (m as MeshInstance3D).mesh.get_surface_count():
			(m as MeshInstance3D).set_surface_override_material(i, mat)
	mundo.add_child(arma)
	for q in a.slice(5):
		var p := q.split(":")
		var n := arma.find_child(p[0], true, false) as Node3D
		if p[1] == "no":
			n.visible = false
			continue
		var v := p[1].split_floats(",")
		n.transform = n.transform * Transform3D(Basis.from_euler(Vector3(deg_to_rad(v[3]), deg_to_rad(v[4]), deg_to_rad(v[5]))), Vector3(v[0], v[1], v[2]) / 1000.0)
	var cam := Camera3D.new()
	cam.near = 0.01
	mundo.add_child(cam)
	match a[4]:
		"fp":
			cam.fov = 62
			arma.position = Vector3(0.12, -0.165, -0.31)
			arma.rotation_degrees = Vector3(3, 3, -2)
		"mira":
			cam.fov = 45
			var at := arma.find_child("mira_atras", true, false) as Node3D
			arma.position = -at.position + Vector3(0, 0, -0.30)
		"cerca":
			cam.fov = 40
			arma.position = Vector3(0.02, -0.06, -0.26)
			arma.rotation_degrees = Vector3(22, 60, 0)
		"lado":
			cam.fov = 40
			arma.position = Vector3(-0.17, -0.04, -1.35)
			arma.rotation_degrees = Vector3(12, -78, 0)
	cam.make_current()
	for i in 24: await process_frame
	root.get_texture().get_image().save_jpg(a[2], 0.93)
	quit()
