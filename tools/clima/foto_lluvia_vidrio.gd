extends SceneTree
## Foto de la lluvia en los vidrios y de los limpiaparabrisas, en un escenario chico (sin la partida). Uso:
##   tools/capturas_luz/godot_quieto.sh --path . --fixed-fps 30 -s res://tools/clima/foto_lluvia_vidrio.gd -- \
##       salida.png modelo vista hora [segundos] [m/s] [vuelta 0..1]
## vista: dentro · frente · lado · cerca   hora: dia · noche   vuelta: por dónde va la escobilla en la foto (-1 = donde caiga)

const FALSO := "extends Node3D
var dibujo
var modelo := ''
var mundo
var velocidad := 0.0
var conduzco := true
var conducido := true
var explotado := false
var alto_choque := 1.4
var anda := true
func motor_andando(): return anda
func le_falta(_q): return false
func get_rid(): return RID()
"

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var modelo: String = a[1]
	var vista: String = a[2]
	var noche: bool = a[3] == "noche"
	var segundos := float(a[4]) if a.size() > 4 else 14.0
	var anda := float(a[5]) if a.size() > 5 else 0.0
	var vuelta := float(a[6]) if a.size() > 6 else -1.0
	get_root().size = Vector2i(1280, 720)
	var w := Node3D.new()
	get_root().add_child(w)
	await process_frame
	var env := WorldEnvironment.new()
	var e := Environment.new()
	env.environment = e
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	var cielo := ProceduralSkyMaterial.new()
	e.sky.sky_material = cielo
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.ssao_enabled = true
	e.glow_enabled = true
	cielo.sky_top_color = Color(0.36, 0.41, 0.47) if not noche else Color(0.01, 0.013, 0.02)
	cielo.sky_horizon_color = Color(0.62, 0.66, 0.70) if not noche else Color(0.02, 0.024, 0.035)
	cielo.ground_horizon_color = cielo.sky_horizon_color
	cielo.ground_bottom_color = cielo.sky_top_color * 0.5
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-48, 40, 0)
	sol.light_energy = 0.7 if not noche else 0.02
	sol.shadow_enabled = true
	w.add_child(env)
	w.add_child(sol)
	_caja(w, Vector3(0, -0.05, 0), Vector3(300, 0.1, 300), Color(0.23, 0.27, 0.16))
	_caja(w, Vector3(1, -0.03, -60), Vector3(8, 0.1, 160), Color(0.12, 0.12, 0.13))
	for i in 14:
		_caja(w, Vector3(1, 0.03, -4 - i * 7.0), Vector3(0.18, 0.02, 3), Color(0.85, 0.8, 0.6))
	for i in 9:
		var z := -14.0 - i * 9.0
		_caja(w, Vector3(-9 - (i % 3) * 3, 2.0, z), Vector3(5, 4.0 + i % 2 * 2, 5), [Color(0.6, 0.25, 0.18), Color(0.75, 0.7, 0.55), Color(0.25, 0.4, 0.5)][i % 3])
		_caja(w, Vector3(8 + (i % 2) * 2, 2.5, z), Vector3(0.4, 5, 0.4), Color(0.2, 0.14, 0.09))
		_caja(w, Vector3(8 + (i % 2) * 2, 5.5, z), Vector3(3, 3, 3), Color(0.12, 0.28, 0.1))
		if noche:
			var l := OmniLight3D.new()
			l.position = Vector3(-5.2, 4.2, z)
			l.light_color = Color(1.0, 0.72, 0.4)
			l.light_energy = 5.0
			l.omni_range = 14.0
			w.add_child(l)
			_caja(w, l.position, Vector3(0.35, 0.25, 0.35), Color(1, 0.75, 0.45), 12.0)
	if noche:  # un auto que viene de frente y uno que va adelante
		for x in [-1.7, -0.5]:
			_caja(w, Vector3(x, 0.8, -26), Vector3(0.24, 0.24, 0.1), Color(1, 0.96, 0.85), 30.0)
		for x in [2.2, 3.5]:
			_caja(w, Vector3(x, 0.9, -17), Vector3(0.3, 0.16, 0.1), Color(1, 0.06, 0.03), 9.0)
	var v := Node3D.new()
	var g := GDScript.new()
	g.source_code = FALSO
	g.reload()
	v.set_script(g)
	w.add_child(v)
	var m = load("res://scripts/3d/vehiculos/modelo_vehiculo.gd").new()
	v.add_child(m)
	m.armar(modelo, 5)
	m.desgaste(0.05, 0.1)
	v.dibujo = m
	v.modelo = modelo
	v.velocidad = anda
	load("res://scripts/3d/vehiculos/lluvia_vidrio.gd").poner_en(v)
	var ll = m.get_node_or_null("LluviaVidrio")
	print(modelo, " lluvia: ", ll != null, " brazos: ", ll._brazos.size() if ll else 0)
	var cam := Camera3D.new()
	w.add_child(cam)
	var pb: MeshInstance3D = m.pieza("vidrio_parabrisas")
	var c: Vector3 = pb.global_transform * pb.get_aabb().get_center() if pb else Vector3(0, 1, 0)
	if vista == "dentro":
		m.poner("dentro", 1.0)
		m.poner("tablero", 1.0)
		cam.position = m.marca("asiento_1") + Vector3(0, 0.62, -0.10)
		cam.rotation_degrees = Vector3(-6, 0, 0)
		cam.fov = 72
		cam.near = 0.03
	elif vista == "lado":
		cam.position = Vector3(m.caja.end.x + 1.6, c.y + 0.35, 0.9)
		cam.fov = 45
		cam.look_at(Vector3(0, c.y - 0.05, 0.2))
	else:
		var d := 3.6 if vista == "frente" else 1.5
		cam.position = c + Vector3(-0.55 * d, 0.45 * d, -0.9 * d)
		cam.fov = 38
		cam.look_at(c)
	cam.current = true
	if noche and vista != "dentro":
		var f := OmniLight3D.new()
		f.position = c + Vector3(1.5, 1.8, -2.0)
		f.light_color = Color(1, 0.8, 0.55)
		w.add_child(f)
	if ll:
		ll.set_process(false)
		ll._cerca = true
		for i in int(segundos * 30.0):
			ll.paso(1.0 / 30.0, 0.9)
		var tope := 200
		while vuelta >= 0.0 and tope > 0 and absf(ll._vuelta / TAU - vuelta) > 0.025:
			ll.paso(1.0 / 60.0, 0.9)
			tope -= 1
	for i in 25:
		await process_frame
	await RenderingServer.frame_post_draw
	get_root().get_texture().get_image().save_png(a[0])
	quit()


func _caja(w: Node3D, p: Vector3, t: Vector3, c: Color, brilla := 0.0) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = BoxMesh.new()
	mi.mesh.size = t
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	if brilla > 0.0:
		mat.emission_enabled = true
		mat.emission = c
		mat.emission_energy_multiplier = brilla
	mi.material_override = mat
	mi.position = p
	w.add_child(mi)
