extends VBoxContainer
## RETRATO DEL PERSONAJE para el inventario: el muñeco en 3D dando vueltas despacio y, debajo,
## cómo está (herido, hambriento, con sed, cansado...).
## Las heridas se ven en el cuerpo: manchas de sangre que crecen cuanto menos salud tienes,
## y si vas muy mal, una venda en el brazo y el muñeco encorvado.

const MODELO := "res://assets/personaje/personaje.glb"
const SANGRE := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
uniform float dano : hint_range(0.0, 1.0) = 0.0;
varying vec3 pos;
float azar(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float ruido(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(azar(i), azar(i + vec3(1,0,0)), f.x), mix(azar(i + vec3(0,1,0)), azar(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(azar(i + vec3(0,0,1)), azar(i + vec3(1,0,1)), f.x), mix(azar(i + vec3(0,1,1)), azar(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void vertex() { pos = VERTEX; }
void fragment() {
	float n = ruido(pos * 13.0) * 0.6 + ruido(pos * 31.0) * 0.4;
	float umbral = 1.0 - dano * 0.42;
	float m = smoothstep(umbral, umbral + 0.06, n);
	ALBEDO = mix(vec3(0.32, 0.02, 0.015), vec3(0.16, 0.01, 0.008), smoothstep(umbral + 0.06, umbral + 0.2, n));
	ROUGHNESS = 0.25;
	ALPHA = m * 0.85;
}
"""

var supervivencia: Node
var visor: SubViewport
var pivote: Node3D
var cuerpo: Node3D
var venda: MeshInstance3D
var pistola_retrato: Node3D
var material_sangre: ShaderMaterial
var estados: VBoxContainer
var _filas := {}


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	var marco := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.07, 0.065, 0.06)
	estilo.border_color = Color(0.45, 0.36, 0.25)
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(8)
	marco.add_theme_stylebox_override("panel", estilo)
	add_child(marco)
	var contenedor := SubViewportContainer.new()
	contenedor.stretch = true
	contenedor.custom_minimum_size = Vector2(230, 330)
	marco.add_child(contenedor)
	visor = SubViewport.new()
	visor.own_world_3d = true  # un mundo aparte: solo el muñeco y sus luces
	visor.transparent_bg = true
	visor.msaa_3d = Viewport.MSAA_4X
	visor.render_target_update_mode = SubViewport.UPDATE_DISABLED
	contenedor.add_child(visor)
	_montar_escena()
	estados = VBoxContainer.new()
	estados.add_theme_constant_override("separation", 2)
	add_child(estados)
	for clave in ["salud", "hambre", "sed", "energia"]:
		var l := Label.new()
		l.add_theme_font_size_override("font_size", 14)
		estados.add_child(l)
		_filas[clave] = l


func _montar_escena() -> void:
	var entorno := Environment.new()
	entorno.background_mode = Environment.BG_CLEAR_COLOR
	entorno.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	entorno.ambient_light_color = Color(0.55, 0.5, 0.45)
	entorno.ambient_light_energy = 0.6
	entorno.tonemap_mode = Environment.TONE_MAPPER_AGX
	var mundo := WorldEnvironment.new()
	mundo.environment = entorno
	visor.add_child(mundo)
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.6, 0.6, 0)
	sol.light_energy = 1.4
	sol.light_color = Color(1.0, 0.92, 0.82)
	visor.add_child(sol)
	var contraluz := DirectionalLight3D.new()
	contraluz.rotation = Vector3(-0.3, PI + 0.8, 0)
	contraluz.light_energy = 0.8
	contraluz.light_color = Color(0.6, 0.75, 1.0)
	visor.add_child(contraluz)
	var camara := Camera3D.new()
	camara.fov = 26.0
	camara.position = Vector3(0, 0.95, 4.9)
	visor.add_child(camara)
	camara.look_at(Vector3(0, 0.86, 0))
	# Suelo: un círculo oscuro debajo de los pies
	var suelo := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = 0.55
	disco.bottom_radius = 0.55
	disco.height = 0.02
	suelo.mesh = disco
	var mat_suelo := StandardMaterial3D.new()
	mat_suelo.albedo_color = Color(0.16, 0.14, 0.12)
	suelo.material_override = mat_suelo
	visor.add_child(suelo)
	pivote = Node3D.new()
	visor.add_child(pivote)
	if not ResourceLoader.exists(MODELO):
		return
	cuerpo = load(MODELO).instantiate()
	pivote.add_child(cuerpo)
	material_sangre = ShaderMaterial.new()
	material_sangre.shader = Shader.new()
	material_sangre.shader.code = SANGRE
	for n in cuerpo.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var nombre := str(mi.name)
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if m and m.resource_name in ["Piel", "Camiseta", "Pantalon"]:
				m = m.duplicate()
				m.vertex_color_use_as_albedo = true
				m.vertex_color_is_srgb = false
				mi.set_surface_override_material(i, m)
			elif m and m.resource_name == "DibujoCamiseta":
				m = m.duplicate()
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				mi.set_surface_override_material(i, m)
			elif m and m.resource_name == "Cristal":
				m = m.duplicate()
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.albedo_color.a = 0.15
				mi.set_surface_override_material(i, m)
		if nombre in ["Piel", "Camiseta", "Pantalon", "Brazo", "BrazoL", "BrazoR"] or nombre.begins_with("Piel") or nombre.begins_with("Camiseta") or nombre.begins_with("Pantalon"):
			mi.material_overlay = material_sangre
	var reproductores := cuerpo.find_children("*", "AnimationPlayer", true, false)
	if not reproductores.is_empty():
		var anim: AnimationPlayer = reproductores[0]
		anim.get_animation("Quieto").loop_mode = Animation.LOOP_LINEAR
		anim.play("Quieto")
	# Venda en el antebrazo izquierdo (solo si vas mal de salud)
	var esqueletos := cuerpo.find_children("*", "Skeleton3D", true, false)
	if not esqueletos.is_empty():
		var esqueleto: Skeleton3D = esqueletos[0]
		var enganche := BoneAttachment3D.new()
		enganche.bone_name = "Antebrazo.L"
		esqueleto.add_child(enganche)
		venda = MeshInstance3D.new()
		var tubo := CylinderMesh.new()
		tubo.top_radius = 0.052
		tubo.bottom_radius = 0.058
		tubo.height = 0.1
		venda.mesh = tubo
		var tela := StandardMaterial3D.new()
		tela.albedo_color = Color(0.9, 0.88, 0.82)
		tela.roughness = 0.95
		venda.material_override = tela
		venda.position = Vector3(0, 0.12, 0)
		enganche.add_child(venda)
		var mancha := MeshInstance3D.new()
		var esfera := SphereMesh.new()
		esfera.radius = 0.02
		esfera.height = 0.03
		mancha.mesh = esfera
		var roja := StandardMaterial3D.new()
		roja.albedo_color = Color(0.5, 0.04, 0.03)
		mancha.material_override = roja
		mancha.position = Vector3(0.05, 0.01, 0)
		venda.add_child(mancha)
		var enganche_mano := BoneAttachment3D.new()
		enganche_mano.bone_name = "Mano.R"
		esqueleto.add_child(enganche_mano)
		pistola_retrato = Node3D.new()
		pistola_retrato.position = Vector3(0.0, 0.09, 0.03)
		pistola_retrato.rotation = Vector3(PI / 2, 0, 0)
		enganche_mano.add_child(pistola_retrato)
		var negro := StandardMaterial3D.new()
		negro.albedo_color = Color(0.07, 0.07, 0.08)
		for p in [[Vector3(0.035, 0.05, 0.2), Vector3(0, 0.03, -0.06)], [Vector3(0.03, 0.12, 0.05), Vector3(0, -0.035, 0.01)]]:
			var mi := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = p[0]
			mi.mesh = b
			mi.material_override = negro
			mi.position = p[1]
			pistola_retrato.add_child(mi)


## Al abrir el inventario: pone las heridas y los textos según cómo estás.
func mostrar(abierta: bool, lleva_pistola := false) -> void:
	visor.render_target_update_mode = SubViewport.UPDATE_ALWAYS if abierta else SubViewport.UPDATE_DISABLED
	if not abierta or supervivencia == null:
		return
	var salud: float = supervivencia.salud
	var dano := clampf(1.0 - salud / 100.0, 0.0, 1.0)
	if material_sangre:
		material_sangre.set_shader_parameter("dano", dano)
	if venda:
		venda.visible = salud < 45.0
	if pistola_retrato:
		pistola_retrato.visible = lleva_pistola
	if cuerpo:
		cuerpo.rotation.x = 0.12 if salud < 25.0 or supervivencia.energia < 15.0 else 0.0  # encorvado
	_fila("salud", "♥ Salud", salud, ["Sin un rasguño", "Unos rasguños", "Herido", "Herido grave", "A punto de morir"], Color(0.95, 0.35, 0.3))
	_fila("hambre", "▣ Hambre", supervivencia.hambre, ["Lleno", "Bien", "Con hambre", "Hambriento", "Muerto de hambre"], Color(0.95, 0.65, 0.3))
	_fila("sed", "● Sed", supervivencia.sed, ["Bien hidratado", "Bien", "Con sed", "Mucha sed", "Deshidratado"], Color(0.4, 0.7, 1.0))
	_fila("energia", "ϟ Energía", supervivencia.energia, ["Descansado", "Bien", "Cansado", "Agotado", "Sin fuerzas"], Color(0.95, 0.85, 0.35))


func _fila(clave: String, titulo: String, valor: float, textos: Array, color: Color) -> void:
	var nivel := 0
	if valor < 90.0:
		nivel = 1
	if valor < 60.0:
		nivel = 2
	if valor < 35.0:
		nivel = 3
	if valor < 15.0:
		nivel = 4
	var l: Label = _filas[clave]
	l.text = "%s: %s (%d)" % [titulo, textos[nivel], roundi(valor)]
	l.add_theme_color_override("font_color", color if nivel < 3 else Color(1, 0.3, 0.25))


func _process(delta: float) -> void:
	if pivote and visor.render_target_update_mode == SubViewport.UPDATE_ALWAYS:
		pivote.rotation.y += delta * 0.6
