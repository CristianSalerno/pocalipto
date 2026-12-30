extends SceneTree
## Fotos de "lluvia_mundo" en un escenario chico con los materiales de verdad (campo, carretera, árboles), sin la partida:
##   tools/capturas_luz/godot_quieto.sh --path . --fixed-fps 30 -s res://tools/clima/foto_lluvia_estudio.gd -- carpeta
## Saca: seco, charcos, carretera, arboles, despues (goteo sin lluvia) y noche.

const FALSO := "extends Node3D
class Cielo:
	var cae := 0.0
	func valor(_q): return cae
class Persona extends Node3D:
	var suelo_y := 0.0
class Campo extends Node:
	var arboles := []
	func arbol_cerca(p, r):
		for a in arboles:
			if Vector2(a.x - p.x, a.z - p.z).length() < r: return a
		return Vector3.INF
	func agua_en(_x, _z): return Vector2.ZERO
var clima := Cielo.new()
var jugador := Persona.new()
var mundo_grande := Campo.new()
"
# nombre, llueve, mojado, charco, cámara, hacia, noche
const FOTOS := [
	["seco", 0.0, 0.0, 0.0, Vector3(1.5, 1.7, 7.0), Vector3(1.0, 0.3, 0.0), false],
	["charcos", 0.85, 1.0, 0.95, Vector3(1.5, 1.7, 7.0), Vector3(1.0, 0.3, 0.0), false],
	["carretera", 0.85, 1.0, 0.95, Vector3(9.5, 1.7, 7.0), Vector3(8.5, 0.2, -2.0), false],
	["arboles", 0.85, 1.0, 0.95, Vector3(-3.0, 1.7, 2.5), Vector3(-5.0, 2.2, -5.0), false],
	["despues", 0.0, 0.9, 0.9, Vector3(-3.0, 1.7, 2.5), Vector3(-5.0, 1.6, -5.0), false],
	["noche", 0.85, 1.0, 0.95, Vector3(9.5, 1.7, 7.0), Vector3(8.5, 0.4, -2.0), true],
]

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	get_root().size = Vector2i(1280, 720)
	await process_frame
	var g := GDScript.new()
	g.source_code = FALSO
	g.reload()
	var w := Node3D.new()
	w.set_script(g)
	get_root().add_child(w)
	w.add_child(w.jugador)
	w.add_child(w.mundo_grande)
	var e := Environment.new()
	var cielo := ProceduralSkyMaterial.new()
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	e.sky.sky_material = cielo
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.ssao_enabled = true
	e.ssr_enabled = true
	e.glow_enabled = true
	var env := WorldEnvironment.new()
	env.environment = e
	w.add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-42, 35, 0)
	sol.shadow_enabled = true
	w.add_child(sol)
	var farol := OmniLight3D.new()
	farol.position = Vector3(5.4, 4.2, -5.0)
	farol.light_color = Color(1.0, 0.72, 0.4)
	farol.light_energy = 7.0
	farol.omni_range = 16.0
	w.add_child(farol)
	var bombilla := MeshInstance3D.new()
	bombilla.mesh = SphereMesh.new()
	bombilla.scale = Vector3.ONE * 0.3
	bombilla.position = farol.position
	var mb := StandardMaterial3D.new()
	mb.emission_enabled = true
	mb.emission = Color(1, 0.75, 0.45)
	mb.emission_energy_multiplier = 8.0
	bombilla.material_override = mb
	w.add_child(bombilla)
	# El campo y la carretera, con sus materiales de la partida
	var R = load("res://scripts/3d/relieve.gd")
	var ruido: Texture2D = R.textura_ruido()
	await ruido.changed
	var campo := ShaderMaterial.new()
	campo.shader = load("res://shaders/suelo.gdshader")
	campo.set_shader_parameter("capas_color", load("res://assets/mundo/suelo/suelo_color.jpg"))
	campo.set_shader_parameter("capas_relieve", load("res://assets/mundo/suelo/suelo_relieve.jpg"))
	campo.set_shader_parameter("escalas", PackedFloat32Array([0.42, 0.36, 0.4, 0.38, 0.45, 0.3, 0.36, 0.22]))
	var via := ShaderMaterial.new()
	via.shader = load("res://shaders/carretera.gdshader")
	via.set_shader_parameter("color", load("res://assets/mundo/suelo/asfalto_color.jpg"))
	via.set_shader_parameter("relieve", load("res://assets/mundo/suelo/asfalto_relieve.jpg"))
	via.set_shader_parameter("medio", 3.5)
	for m in [campo, via]:
		m.set_shader_parameter("ruido", ruido)
	w.add_child(_tira(Rect2(-40, -40, 80, 80), 0.0, campo, false))
	w.add_child(_tira(Rect2(4.5, -40, 9, 80), 0.045, via, true))
	var F = load("res://scripts/3d/flora.gd")
	for d in [["pine_4", 8.5, 6.0, -5.5, -5.0], ["tree_4", 8.0, 6.0, -1.0, -8.0], ["birch_tree_1", 6.5, 6.0, -8.5, -2.5], ["tree_3", 8.5, 6.0, 1.5, -13.0], ["pine_1", 7.5, 6.0, -11.0, -10.0],
			["bush_6", 1.2, 3.0, -3.2, -3.0], ["bush_1", 1.4, 3.0, -6.5, -1.5], ["fern_1", 0.85, 1.2, -4.3, -1.6], ["fern_1", 0.7, 1.2, -2.2, -4.0]]:
		var mi := MeshInstance3D.new()
		mi.mesh = F.malla(d[0], d[1], d[2], 0.35)
		mi.position = Vector3(d[3], 0, d[4])
		w.add_child(mi)
		if d[2] > 5.0:
			w.mundo_grande.arboles.append(mi.position)
	var cam := Camera3D.new()
	cam.fov = 60.0
	w.add_child(cam)
	cam.current = true
	load("res://scripts/3d/lluvia_mundo.gd").poner_en(w)
	var ll = w.get_node("LluviaMundo")
	for f in FOTOS:
		if a.size() > 1 and not f[0] in a[1].split(","):
			continue
		var noche: bool = f[6]
		var seco: bool = f[2] < 0.1
		cielo.sky_top_color = Color(0.36, 0.41, 0.47) if not noche else Color(0.01, 0.013, 0.02)
		cielo.sky_horizon_color = Color(0.62, 0.66, 0.70) if not noche else Color(0.02, 0.024, 0.035)
		cielo.ground_horizon_color = cielo.sky_horizon_color
		cielo.ground_bottom_color = cielo.sky_top_color * 0.5
		sol.light_energy = 0.02 if noche else 0.7
		farol.visible = noche
		bombilla.visible = noche
		w.clima.cae = f[1]
		ll.mojado = f[2]
		ll.charco = f[3]
		for m in [campo, via]:
			m.set_shader_parameter("mojado", 0.0 if seco else 0.85)
		cam.position = f[4]
		cam.look_at(f[5])
		w.jugador.position = f[5] * Vector3(1, 0, 1)
		for n in 45:
			await process_frame
			ll.mojado = f[2]
			ll.charco = f[3]
		await RenderingServer.frame_post_draw
		get_root().get_texture().get_image().save_png(a[0].path_join(f[0] + ".png"))
		print("foto ", f[0])
	quit()


func _tira(r: Rect2, y: float, mat: Material, via: bool) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	var pasos := 20
	for j in pasos + 1:
		for i in pasos + 1:
			var x := r.position.x + r.size.x * i / pasos
			var z := r.position.y + r.size.y * j / pasos
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(x - 9.0, z))
			st.set_uv2(Vector2(99, 99))
			if not via:  # pasto seco, tierra y un claro de bosque
				st.set_color(Color(0.5, clampf(0.55 - absf(x - 1.0) * 0.06, 0.0, 1.0), 0.7 if x < -4.0 else 0.0, 0.0))
				st.set_custom(0, Color(0, 0, 0.5, 0))
			st.add_vertex(Vector3(x, y, z))
	for j in pasos:
		for i in pasos:
			var v := j * (pasos + 1) + i
			for k in [v, v + 1, v + pasos + 1, v + 1, v + pasos + 2, v + pasos + 1]:
				st.add_index(k)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	return mi
