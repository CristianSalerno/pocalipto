extends SceneTree
## ESTUDIO DEL AGUA: solo agua, fondo, luz y ondas vivas, sin cargar el mundo. Para mirar un cambio en segundos.
##   QUIETO_MAX=60 tools/capturas_luz/godot_quieto.sh --path . --fixed-fps 30 -s res://tools/agua/estudio_agua.gd -- <carpeta> [dia,tarde,noche,pileta,pileta_noche,lluvia,rio] [sin_ondas]

class Falso extends Node3D:  # lo justo del mundo para que agua.gd ande solo
	var sol: DirectionalLight3D
	var jugador := Node3D.new()
	var clima: Node
	var reloj: Node


class Clima extends Node:
	var llueve := 0.0
	func valor(q: String) -> float: return llueve if q == "lluvia" else 1.0


class Reloj extends Node:
	var luz := 1.0
	func luz_del_dia() -> float: return luz


const ESPERA := 60
var carpeta := "/tmp/agua"
var sitios: PackedStringArray = ["dia", "tarde", "noche", "pileta", "lluvia"]
var sin_ondas := false
var mundo := Falso.new()
var agua: Node3D
var cam := Camera3D.new()
var env := Environment.new()
var cielo := ProceduralSkyMaterial.new()
var luces := Node3D.new()
var lago: MeshInstance3D
var fondo: MeshInstance3D
var paso := -1
var n := 0


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: carpeta = a[0]
	if a.size() > 1: sitios = a[1].split(",")
	sin_ondas = a.size() > 2
	DirAccess.make_dir_recursive_absolute(carpeta)
	root.set_flag(Window.FLAG_NO_FOCUS, true)


func _armar() -> void:
	root.add_child(mundo)
	mundo.sol = DirectionalLight3D.new()
	mundo.clima = Clima.new()
	mundo.reloj = Reloj.new()
	mundo.sol.shadow_enabled = true
	for x in [mundo.sol, mundo.clima, mundo.reloj, mundo.jugador, cam, luces]: mundo.add_child(x)
	var we := WorldEnvironment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = cielo
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	we.environment = env
	mundo.add_child(we)
	agua = load("res://scripts/3d/agua.gd").new()
	agua.mundo = mundo
	mundo.add_child(agua)
	fondo = MeshInstance3D.new()
	fondo.material_override = StandardMaterial3D.new()
	mundo.add_child(fondo)
	lago = MeshInstance3D.new()
	lago.material_override = agua.material
	mundo.add_child(lago)


## Un suelo o una lámina de agua: alto(x, z) y, para el agua, cuánto es mar.
func _malla(lado: float, casilla: float, alto: Callable, mar: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var k := int(lado / casilla)
	for i in k + 1:
		for j in k + 1:
			var x := (i / float(k) - 0.5) * lado
			var z := (j / float(k) - 0.5) * lado
			st.set_uv(Vector2(mar, clampf(-z, -20.0, 200.0)))
			st.set_color(Color(1, clampf(z / 4.0, 0, 1), 0))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(x, alto.call(x, z), z))
	for i in k:
		for j in k:
			var a := i * (k + 1) + j
			for v in [a, a + k + 1, a + 1, a + 1, a + k + 1, a + k + 2]: st.add_index(v)
	st.generate_normals()
	return st.commit()


func _poner(sitio: String) -> void:
	for x in luces.get_children(): x.queue_free()
	var pileta := sitio.begins_with("pileta")
	var rio := sitio.begins_with("rio")
	var noche := sitio.ends_with("noche")
	var tarde := sitio.ends_with("tarde")
	mundo.clima.llueve = 0.8 if sitio.ends_with("lluvia") else 0.0
	mundo.reloj.luz = 0.0 if noche else (0.45 if tarde else 1.0)
	var m: StandardMaterial3D = fondo.material_override
	m.albedo_color = Color(0.45, 0.66, 0.70) if pileta else (Color(0.24, 0.22, 0.15) if rio else Color(0.55, 0.48, 0.36))
	if pileta:
		fondo.mesh = _malla(16, 0.1, func(x, z): return 0.25 if absf(x) > 4.0 or absf(z) > 3.0 else -1.3 - x * 0.12, 0.0)
		lago.mesh = _malla(16, 1.0, func(_x, _z): return 0.0, 0.0)
	elif rio:
		fondo.mesh = _malla(200, 1.0, func(x, _z): return clampf((absf(x) - 12.0) * 0.45, -3.0, 1.2), 0.0)
		lago.mesh = _malla(200, 2.0, func(_x, _z): return 0.0, 0.0)
	else:
		fondo.mesh = _malla(400, 2.0, func(_x, z): return clampf(z * 0.09, -7.0, 2.0), 0.0)
		lago.mesh = _malla(400, 2.0, func(_x, _z): return 0.0, 1.0)
	for q in [["olas", 0.025 if rio else 0.0], ["color_claro", Color(0.34, 0.45, 0.32) if rio else Color(0.30, 0.52, 0.46)], ["color_hondo", Color(0.03, 0.075, 0.06) if rio else Color(0.025, 0.10, 0.11)], ["absorcion", 1.5 if rio else (0.35 if pileta else 1.1)]]:
		lago.set_instance_shader_parameter(q[0], q[1])
	mundo.sol.light_color = Color(1.0, 0.62, 0.36) if tarde else Color(1.0, 0.95, 0.86)
	mundo.sol.light_energy = 0.0 if noche else (0.9 if tarde else 1.3)
	mundo.sol.rotation_degrees = Vector3(-9 if tarde else -48, 160 if tarde else 25, 0)
	if noche:
		mundo.sol.light_energy = 0.12  # la luna
		mundo.sol.light_color = Color(0.62, 0.74, 1.0)
		mundo.sol.rotation_degrees = Vector3(-35, 180, 0)
		var f := OmniLight3D.new()
		f.light_color = Color(1.0, 0.72, 0.42); f.light_energy = 3.0; f.omni_range = 14.0
		f.position = Vector3(5, 3.2, -5) if not pileta else Vector3(5, 3, -2)
		luces.add_child(f)
	var alto := Color(0.006, 0.01, 0.022) if noche else (Color(0.20, 0.27, 0.42) if tarde else Color(0.28, 0.45, 0.68))
	var bajo := Color(0.012, 0.018, 0.03) if noche else (Color(0.95, 0.56, 0.33) if tarde else Color(0.72, 0.78, 0.80))
	cielo.sky_top_color = alto; cielo.sky_horizon_color = bajo; cielo.ground_horizon_color = bajo; cielo.ground_bottom_color = bajo * 0.4
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	agua.material.set_shader_parameter("luna_agua", 1.0 if noche and not pileta else 0.0)
	agua.material.set_shader_parameter("dir_luna", Vector3(0, sin(0.6), -cos(0.6)))
	var ojo := Vector3(-14, 3.0, -4) if not pileta else Vector3(4.6, 3.2, 5.6)
	var mira := Vector3(6, 0, -34) if not pileta else Vector3(-0.6, -0.4, 0)
	if rio: ojo = Vector3(-15, 5, 14); mira = Vector3(2, 0, -10)
	if noche and not pileta: ojo = Vector3(0, 2.4, -2); mira = Vector3(0, 0.6, -40)
	mundo.jugador.position = Vector3(ojo.x, 0, ojo.z)
	cam.fov = 50; cam.far = 900
	cam.look_at_from_position(ojo, mira)
	print("SITIO ", sitio)


func _process(_d: float) -> bool:
	n += 1
	if n == 2: _armar()
	if n < 4: return false
	if n == 4: _sigue()
	cam.make_current()
	if paso >= sitios.size(): return true
	if sin_ondas: agua.material.set_shader_parameter("zona_ondas", Vector4.ZERO)
	var ang := n * 0.05
	var medio := Vector3(-0.8, 0, 0.3) if sitios[paso].begins_with("pileta") else Vector3(0, 0, 4) if sitios[paso].begins_with("rio") else Vector3(-11, 0, -11)
	agua.estela(1, medio + Vector3(cos(ang), 0, sin(ang)), 0.8, 0.32)
	if n % 14 == 0: agua.onda(medio + Vector3(cos(ang), 0, sin(ang)), 0.5)
	if n > 5 and n % ESPERA == 0:
		RenderingServer.frame_post_draw.connect(_guardar, CONNECT_ONE_SHOT)
	return false


func _guardar() -> void:
	root.get_texture().get_image().save_png("%s/%s.png" % [carpeta, sitios[paso]])
	print("FOTO ", sitios[paso])
	if agua._vivas:
		var im: Image = agua._vivas.textura.get_image()
		var v := Vector3(9, -9, 0)
		for y in range(0, 256, 4):
			for x in range(0, 256, 4):
				var a := im.get_pixel(x, y).r
				v = Vector3(minf(v.x, a), maxf(v.y, a), v.z + a / 4096.0)
		print("ONDAS ", v, " fila ", range(0, 40, 3).map(func(q): return snappedf(im.get_pixel(q, 128).r, 0.0001)))
	_sigue()


func _sigue() -> void:
	paso += 1
	if paso < sitios.size(): _poner(sitios[paso])
