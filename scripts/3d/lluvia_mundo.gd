extends Node3D
## LA LLUVIA EN EL MUNDO (interruptor "lluvia_mundo" de scripts/fisica.gd, menú F2). Se suma a mojado_3d.gd:
##   · Charcos: con la lluvia se van llenando los huecos del suelo, las carreteras y las calles (unos dos minutos),
##     con anillos de gotas mientras llueve; después se secan despacio (unos cinco). Los dibuja
##     shaders/lluvia_mundo.gdshaderinc dentro del material de cada suelo: aquí solo se lleva la cuenta.
##   · Gotitas que saltan del suelo alrededor del jugador (se suman a los aros de tormenta_3d.gd).
##   · Hojas, troncos y pasto oscuros y con brillo, y goteo bajo las copas de los árboles cercanos hasta que se secan.
##   · Dice cuánto suenan la lluvia en los charcos, en el agua y el goteo (lo pide scripts/audio/ambiente_vivo.gd).
## Todo se crea al cargar y se reutiliza. Con el interruptor apagado el valor global es 0 y nada cambia.

const SE_MOJA := 1.0 / 18.0
const SE_SECA := 1.0 / 170.0
const SE_LLENA := 1.0 / 110.0
const SE_VACIA := 1.0 / 300.0
const ARBOLES := 5  # copas que gotean a la vez
const COPA := 3.6  # metros desde donde caen las gotas

var mundo: Node3D
var mojado := 0.0  # plantas: 0 secas, 1 empapadas
var charco := 0.0
var _reloj := 0.0
var _saltos: GPUParticles3D
var _goteos: Array[GPUParticles3D] = []
var _turno := 0
var _espera := 0.0
var _espera_gota := 0.0
var _agua_cerca := 0.0
var _puesto := Vector4.ZERO


static func registrar() -> void:
	RenderingServer.global_shader_parameter_add("lluvia_mundo", RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4.ZERO)


static func poner_en(p_mundo: Node3D) -> void:
	var n: Node3D = load("res://scripts/3d/lluvia_mundo.gd").new()
	n.name = "LluviaMundo"
	n.mundo = p_mundo
	p_mundo.add_child(n)


func _ready() -> void:
	RenderingServer.global_shader_parameter_set("lluvia_mundo", Vector4.ZERO)
	_crear_saltos()
	_crear_goteos()


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("lluvia_mundo", Vector4.ZERO)


func _process(delta: float) -> void:
	if mundo == null or mundo.clima == null or mundo.jugador == null:
		return
	var lluvia: float = mundo.clima.valor("lluvia")
	var meta := clampf(lluvia * 1.5, 0.0, 1.0)
	mojado = move_toward(mojado, meta, delta * (SE_MOJA * lerpf(0.4, 1.0, lluvia) if meta > mojado else SE_SECA))
	meta = clampf(lluvia * 1.3, 0.0, 1.0)
	charco = move_toward(charco, meta, delta * (SE_LLENA * lerpf(0.3, 1.0, lluvia) if meta > charco else SE_VACIA))
	_reloj = fmod(_reloj + delta, 3600.0)
	var si := Fisica.on("lluvia_mundo")
	var valor := Vector4(mojado, charco, lluvia, _reloj) if si and mojado + charco > 0.001 else Vector4.ZERO
	if valor != _puesto:
		_puesto = valor
		RenderingServer.global_shader_parameter_set("lluvia_mundo", valor)
	var fuera: bool = si and mundo.jugador.suelo_y > -1.0
	var p: Vector3 = mundo.jugador.global_position
	_saltos.emitting = fuera and lluvia > 0.05
	if _saltos.emitting:
		_saltos.amount_ratio = clampf(lluvia, 0.1, 1.0)
		_saltos.global_position = Vector3(p.x, mundo.jugador.suelo_y + 0.02, p.z)
	_espera -= delta
	if _espera <= 0.0:
		_espera = 0.3
		_mirar_alrededor(p, fuera)
	_gotas_sueltas(p, lluvia, fuera, delta)


## Un árbol por vez: cada goteo se muda, por turno, al árbol más cercano a un punto distinto alrededor del jugador.
func _mirar_alrededor(p: Vector3, fuera: bool) -> void:
	var mg: Node = mundo.mundo_grande
	_turno = (_turno + 1) % ARBOLES
	var g := _goteos[_turno]
	var a := Vector3.INF
	if fuera and mojado > 0.12 and mg:
		var giro := TAU * _turno / ARBOLES
		a = mg.arbol_cerca(p + Vector3(cos(giro), 0.0, sin(giro)) * (0.0 if _turno == 0 else 8.0), 9.0)
	if a != Vector3.INF:
		for otro in _goteos:
			if otro != g and otro.emitting and absf(otro.global_position.x - a.x) + absf(otro.global_position.z - a.z) < 0.5:
				a = Vector3.INF  # (ya gotea)
				break
	g.emitting = a != Vector3.INF
	if g.emitting:
		g.global_position = Vector3(a.x, (a.y if a.y > -50.0 else p.y) + COPA, a.z)
		g.amount_ratio = clampf(mojado, 0.15, 1.0)
	if _turno == 0 and mg:
		var cuantos := 0
		for d: Vector3 in [Vector3.ZERO, Vector3(9, 0, 0), Vector3(-9, 0, 0), Vector3(0, 0, 9), Vector3(0, 0, -9)]:
			if mg.agua_en(p.x + d.x, p.z + d.z).x > 0.0:
				cuantos += 1
		_agua_cerca = minf(cuantos / 3.0, 1.0)


## Después de la lluvia: gotas sueltas que se oyen de a una, de las hojas y en los charcos.
func _gotas_sueltas(p: Vector3, lluvia: float, fuera: bool, delta: float) -> void:
	_espera_gota -= delta
	if _espera_gota > 0.0:
		return
	_espera_gota = randf_range(0.35, 1.3) / maxf(mojado, 0.25)
	if not fuera or lluvia > 0.35 or mojado < 0.1 or not SonidoVivo.on("ambiente") or SonidoVivo.bajo_techo(p):
		return
	var g: GPUParticles3D = _goteos.pick_random()
	if g.emitting:
		var q := g.global_position + Vector3(randf_range(-1.8, 1.8), -COPA, randf_range(-1.8, 1.8))
		SonidoVivo.emitir("lluvia/gota_charco" if charco > 0.25 and randf() < 0.4 else "entorno/gota_hoja", q, &"Ambiente", randf_range(-22.0, -13.0), randf_range(0.85, 1.2), 12.0)
	elif charco > 0.3 and randf() < 0.5:
		SonidoVivo.emitir("lluvia/gota_charco", p + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6)), &"Ambiente", randf_range(-25.0, -17.0), randf_range(0.8, 1.25), 14.0)


## Cuánto suena cada fondo nuevo (0..1). Lo llama ambiente_vivo.gd.
func fondos(hojas: float, lluvia: float) -> Dictionary:
	if not Fisica.on("lluvia_mundo"):
		return {"lluvia_charcos": 0.0, "lluvia_agua": 0.0, "goteo": 0.0}
	return {
		"lluvia_charcos": lluvia * charco * (1.0 - _agua_cerca) * (1.0 - hojas * 0.6) * 0.45,
		"lluvia_agua": lluvia * _agua_cerca * 0.8,
		"goteo": mojado * smoothstep(0.45, 0.05, lluvia) * clampf(hojas + 0.12, 0.0, 1.0) * 0.6,
	}


# ---------------------------------------------------------------- partículas

func _material_gota(claro: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(0.82, 0.88, 0.95, claro)
	mat.roughness = 0.1
	mat.metallic_specular = 1.0
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mat.billboard_keep_scale = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


func _particulas(cuantas: int, vida: float, codigo: String, tam: Vector2, claro: float) -> GPUParticles3D:
	var sombreador := Shader.new()
	sombreador.code = codigo
	var pm := ShaderMaterial.new()
	pm.shader = sombreador
	pm.set_shader_parameter("cobijos", load("res://scripts/3d/cobijos.gd").de(mundo).textura)
	var g := GPUParticles3D.new()
	g.amount = cuantas
	g.lifetime = vida
	g.local_coords = false
	g.process_material = pm
	var q := QuadMesh.new()
	q.size = tam
	q.material = _material_gota(claro)
	g.draw_pass_1 = q
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.emitting = false
	return g


const AZAR := """
float azar(uint n) {
	n = (n << 13u) ^ n;
	n = n * (n * n * 15731u + 789221u) + 1376312589u;
	return float(n & 0x7fffffffu) / float(0x7fffffff);
}
"""


func _crear_saltos() -> void:
	var codigo: String = "shader_type particles;\n" + load("res://scripts/3d/cobijos.gd").CODIGO + AZAR + """
void start() {
	uint s = INDEX * 7919u + NUMBER * 104729u + RANDOM_SEED;
	vec2 d = vec2(azar(s), azar(s + 1u)) * 2.0 - 1.0;
	TRANSFORM = mat4(1.0);
	TRANSFORM[3].xyz = EMISSION_TRANSFORM[3].xyz + vec3(d.x * abs(d.x), 0.0, d.y * abs(d.y)) * 11.0;
	float g = azar(s + 2u) * 6.283;
	VELOCITY = vec3(cos(g) * 0.45, 0.7 + azar(s + 3u) * 0.9, sin(g) * 0.45);
	CUSTOM.x = 0.0;
	if (bajo_techo(TRANSFORM[3].xyz)) ACTIVE = false;
}
void process() {
	CUSTOM.x += DELTA / LIFETIME;
	VELOCITY.y -= 9.8 * DELTA;
	COLOR = vec4(1.0, 1.0, 1.0, 1.0 - CUSTOM.x);
}
"""
	_saltos = _particulas(700 if Ajustes.calidad_alta else 220, 0.26, codigo, Vector2(0.011, 0.022), 0.6)
	_saltos.visibility_aabb = AABB(Vector3(-12, -1, -12), Vector3(24, 3, 24))
	add_child(_saltos)


func _crear_goteos() -> void:
	var codigo: String = "shader_type particles;\n" + load("res://scripts/3d/cobijos.gd").CODIGO + AZAR + """
uniform float copa = 3.6;
void start() {
	uint s = INDEX * 7919u + NUMBER * 104729u + RANDOM_SEED;
	float g = azar(s) * 6.283;
	float r = sqrt(azar(s + 1u)) * 2.3;
	TRANSFORM = mat4(1.0);
	TRANSFORM[3].xyz = EMISSION_TRANSFORM[3].xyz + vec3(cos(g) * r, (azar(s + 2u) - 0.5) * 0.8, sin(g) * r);
	VELOCITY = vec3(0.0);
	CUSTOM = vec4(0.0, TRANSFORM[3].y - EMISSION_TRANSFORM[3].y + copa, 0.0, 0.0);
	if (bajo_techo(TRANSFORM[3].xyz - vec3(0.0, copa, 0.0))) ACTIVE = false;
}
void process() {
	VELOCITY.y -= 9.8 * DELTA;
	CUSTOM.y += VELOCITY.y * DELTA;
	float cae = min(-VELOCITY.y * 0.16, 1.0);
	TRANSFORM[1].xyz = vec3(0.0, 0.25 + cae, 0.0);
	COLOR = vec4(1.0, 1.0, 1.0, step(0.0, CUSTOM.y));
}
"""
	for i in ARBOLES:
		var g := _particulas(26 if Ajustes.calidad_alta else 12, 0.95, codigo, Vector2(0.013, 0.13), 0.55)
		if i > 0:  # (todos comparten material y malla)
			g.process_material = _goteos[0].process_material
			g.draw_pass_1 = _goteos[0].draw_pass_1
		g.visibility_aabb = AABB(Vector3(-3, -5, -3), Vector3(6, 6, 6))
		add_child(g)
		_goteos.append(g)
