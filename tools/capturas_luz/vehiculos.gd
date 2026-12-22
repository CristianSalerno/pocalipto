extends SceneTree
## Foto de los vehículos en Godot, en fila, sanos y rotos. Uso:
## tools/capturas_luz/godot_quieto.sh --path . -s res://tools/capturas_luz/vehiculos.gd -- salida.png modo clave clave…
## modo: "sano", "roto", "quemado" · "dentro" (una sola clave, vista del que maneja)

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var salida: String = a[0]
	var modo: String = a[1]
	var claves := a.slice(2)
	get_root().size = Vector2i(1500, 900)
	var w := Node3D.new()
	get_root().add_child(w)
	await process_frame
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_SKY
	env.environment.sky = Sky.new()
	env.environment.sky.sky_material = ProceduralSkyMaterial.new()
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment.ssao_enabled = true
	w.add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-48, -140, 0)
	sol.shadow_enabled = true
	sol.light_energy = 1.3
	w.add_child(sol)
	var piso := MeshInstance3D.new()
	piso.mesh = PlaneMesh.new()
	piso.mesh.size = Vector2(300, 300)
	var mp := StandardMaterial3D.new()
	mp.albedo_color = Color(0.3, 0.29, 0.27)
	piso.material_override = mp
	w.add_child(piso)
	var Modelo = load("res://scripts/3d/vehiculos/modelo_vehiculo.gd")
	var x := 0.0
	var centro := 0.0
	var alto := 1.0
	var ultimo
	var azar := RandomNumberGenerator.new()
	for i in claves.size():
		var m = Modelo.new()
		w.add_child(m)
		m.armar(claves[i], 5 + i * 13)
		x += m.caja.size.x * 0.5 + 0.6
		m.position.x = x
		x += m.caja.size.x * 0.5 + 0.6
		alto = maxf(alto, m.caja.size.y)
		azar.seed = i + 3
		ultimo = m
		print(claves[i], " ", m.caja.size, " piezas ", m.piezas.size(), " asientos ", m.asientos())
		if modo == "sano":
			m.desgaste(0.12, 0.25)
		elif modo == "roto" or modo == "quemado":
			m.desgaste(0.75, 0.7)
			m.abollar(Vector3(-0.5, 0.6, m.caja.position.z), 0.28)
			m.abollar(Vector3(m.caja.end.x, 0.6, 0.6), 0.16)
			for v in m.vidrios():
				if azar.randf() < 0.5:
					m.quitar(v)
				else:
					m.rajar(v, 0.8)
			m.quitar("lente_di")
			m.quitar("paragolpes_del")
			m.abrir("capo", 0.35)
			m.abrir("puerta_1d", 0.6)
			if modo == "quemado":
				m.quemar(azar)
	centro = x * 0.5
	var cam := Camera3D.new()
	w.add_child(cam)
	if modo == "dentro":
		ultimo.desgaste(0.3, 0.4)
		ultimo.poner("dentro", 1.0)
		ultimo.poner("tablero", 1.0)
		cam.position = ultimo.position + ultimo.marca("asiento_1") + Vector3(0, 0.62, -0.16)
		cam.rotation_degrees = Vector3(-14, 0, 0)
		cam.fov = 75
		cam.near = 0.03
	else:
		cam.fov = 32
		var d := maxf(x, 4.0) * 1.05 + 3.0
		cam.position = Vector3(centro - d * 0.42, alto * 0.9 + d * 0.22, -d * 0.95)
		cam.look_at(Vector3(centro, alto * 0.35, 0))
	cam.current = true
	for i in 25:
		await process_frame
	get_root().get_texture().get_image().save_png(salida)
	quit()
