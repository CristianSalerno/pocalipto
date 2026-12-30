extends RefCounted
## MATERIALES DE LAS CASAS: uno solo de cada, compartido por todos los edificios (y por las piezas de Blender,
## que solo traen el nombre). El color de la pintura va en los vértices, así un mismo material sirve para todos.

## nombre: [metros que cubre la textura, archivo de color, archivo de relieve, rugosidad, metal, fuerza del relieve]
const C := "res://assets/casas/texturas/"
const T := "res://assets/texturas/"
const E := "res://assets/energia/texturas/"
const DATOS := {
	"tabla": [2.0, C + "tabla.jpg", C + "tabla_relieve.jpg", 0.85, 0.0, 1.0],
	"tronco": [2.0, C + "tronco.jpg", C + "tronco_relieve.jpg", 0.9, 0.0, 1.0],
	"panel": [3.0, C + "panel.jpg", C + "panel_relieve.jpg", 0.95, 0.0, 1.0],
	"revoque": [4.0, C + "revoque.jpg", C + "revoque_relieve.jpg", 0.92, 0.0, 1.0],
	"pizarra": [2.0, C + "pizarra.jpg", C + "pizarra_relieve.jpg", 0.95, 0.0, 1.0],
	"chapa_techo": [2.0, C + "chapa_techo.jpg", C + "chapa_techo_relieve.jpg", 0.6, 0.15, 1.0],
	"papel_flor": [1.2, C + "papel_flor.jpg", C + "papel_flor_relieve.jpg", 0.95, 0.0, 0.7],
	"papel_rayas": [1.2, C + "papel_rayas.jpg", C + "papel_rayas_relieve.jpg", 0.95, 0.0, 0.7],
	"papel_rombo": [1.2, C + "papel_rombo.jpg", C + "papel_rombo_relieve.jpg", 0.95, 0.0, 0.7],
	"azulejo": [1.05, C + "azulejo.jpg", C + "azulejo_relieve.jpg", 0.35, 0.0, 0.8],
	"linoleo": [2.0, C + "linoleo.jpg", C + "linoleo_relieve.jpg", 0.6, 0.0, 0.8],
	"parque": [1.6, C + "parque.jpg", C + "parque_relieve.jpg", 0.55, 0.0, 0.8],
	"baldosa": [2.0, C + "baldosa.jpg", C + "baldosa_relieve.jpg", 0.92, 0.0, 1.0],
	"ladrillo": [2.0, T + "ladrillo.png", T + "ladrillo_relieve.png", 0.95, 0.0, 1.0],
	"yeso": [2.5, T + "yeso.png", T + "yeso_relieve.png", 0.95, 0.0, 0.6],
	"madera_suelo": [2.0, T + "madera_suelo.png", T + "madera_suelo_relieve.png", 0.75, 0.0, 0.8],
	"madera": [1.2, E + "madera.jpg", E + "madera_relieve.jpg", 0.85, 0.0, 0.8],
	"hormigon": [4.0, E + "hormigon.jpg", E + "hormigon_relieve.jpg", 0.95, 0.0, 0.9],
	"tierra": [2.0, T + "tierra.png", T + "tierra_relieve.png", 1.0, 0.0, 0.8],
	"asfalto": [4.0, T + "asfalto.png", T + "asfalto_relieve.png", 0.97, 0.0, 0.9],
	"metal": [0.9, E + "metal.jpg", "", 0.5, 0.45, 0.0],
	"oxido": [1.2, E + "oxido.jpg", E + "oxido_relieve.jpg", 0.9, 0.2, 0.8],
	"pintura": [1.5, C + "pintura.jpg", C + "pintura_relieve.jpg", 0.6, 0.0, 0.7],
	"pintura_roja": [1.5, C + "pintura_roja.jpg", C + "pintura_roja_relieve.jpg", 0.55, 0.0, 0.7],
	"brea": [1.0, "", "", 0.95, 0.0, 0.0],
	"liso": [1.0, "", "", 0.85, 0.0, 0.0],
	"neon": [1.0, "", "", 0.5, 0.0, 0.0],
	"vitral": [1.0, "", "", 0.15, 0.1, 0.0],
	"bronce": [1.2, E + "hormigon.jpg", E + "hormigon_relieve.jpg", 0.5, 0.25, 0.4],
}

static var _mats := {}
static var _mallas := {}
static var _ventana_lejos: ShaderMaterial
static var _neon: ShaderMaterial
static var _vidrio: StandardMaterial3D
static var _vidrio_roto: StandardMaterial3D

## Ventanas vistas de lejos: oscuras de día; de noche, algunas con luz (color.a = 1).
const SHADER_VENTANA := """
shader_type spatial;
global uniform float noche;
varying vec3 tinte;
varying float luz;
void vertex() { tinte = COLOR.rgb; luz = COLOR.a; }
void fragment() {
	ALBEDO = tinte * 0.09;
	ROUGHNESS = 0.18;
	SPECULAR = 0.6;
	float cruz = step(0.03, abs(UV.x - 0.5)) * step(0.02, abs(UV.y - 0.42));
	ALBEDO = mix(vec3(0.42, 0.38, 0.30) * 0.7, ALBEDO, cruz);
	EMISSION = vec3(1.0, 0.62, 0.26) * 1.5 * luz * smoothstep(0.35, 0.8, noche) * (0.35 + 0.65 * UV.y) * cruz;
}
"""


## Tubos de neón y pilotos: de día, apagados y sucios; de noche se encienden con su color (y alguno parpadea).
const SHADER_NEON := """
shader_type spatial;
global uniform float noche;
varying vec3 tinte;
varying float fase;
void vertex() {
	tinte = COLOR.rgb;
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	fase = fract(sin(dot(o.xz, vec2(12.9898, 78.233))) * 43758.5453);
}
void fragment() {
	float falla = step(0.72, fase) * step(0.93, fract(sin(floor(TIME * 9.0) + fase * 91.0) * 437.58));
	ALBEDO = tinte * 0.45 + 0.05;
	ROUGHNESS = 0.4;
	EMISSION = tinte * 2.6 * smoothstep(0.35, 0.8, noche) * (1.0 - falla * 0.85);
}
"""


static func neon() -> ShaderMaterial:
	if _neon == null:
		var s := Shader.new()
		s.code = SHADER_NEON
		_neon = ShaderMaterial.new()
		_neon.resource_name = "neon"
		_neon.shader = s
	return _neon


static func metros(nombre: String) -> float:
	return DATOS[nombre][0] if DATOS.has(nombre) else 1.0


static func mat(nombre: String) -> Material:
	if _mats.has(nombre):
		return _mats[nombre]
	if nombre == "vidrio":
		return vidrio()
	if nombre == "vidrio_roto":
		return vidrio_roto()
	if nombre == "neon":
		return neon()
	if nombre == "ventana_lejos":
		return ventana_lejos()
	var d: Array = DATOS.get(nombre, DATOS["liso"])
	var m := StandardMaterial3D.new()
	m.resource_name = nombre
	m.vertex_color_use_as_albedo = true
	m.roughness = d[3]
	m.metallic = d[4]
	m.metallic_specular = 0.35
	if d[1] != "":
		m.albedo_texture = load(d[1])
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if d[2] != "":
		m.normal_enabled = true
		m.normal_texture = load(d[2])
		m.normal_scale = d[5]
	if nombre == "brea":
		m.albedo_color = Color(0.13, 0.125, 0.12)
	if nombre == "bronce":
		m.albedo_color = Color(1.5, 1.4, 1.15)
	if nombre == "lampara":
		m.albedo_color = Color(0.9, 0.85, 0.7)
	if nombre == "vitral":  # vidrio de color: deja pasar la luz
		m.albedo_color = Color(1.25, 1.25, 1.25, 0.82)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if nombre == "hierba":
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats[nombre] = m
	return m


static func ventana_lejos() -> ShaderMaterial:
	if _ventana_lejos == null:
		var s := Shader.new()
		s.code = SHADER_VENTANA
		_ventana_lejos = ShaderMaterial.new()
		_ventana_lejos.shader = s
	return _ventana_lejos


static func vidrio() -> StandardMaterial3D:
	if _vidrio == null:
		_vidrio = StandardMaterial3D.new()
		_vidrio.albedo_color = Color(0.62, 0.74, 0.78, 0.24)
		_vidrio.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_vidrio.roughness = 0.08
		_vidrio.metallic = 0.3
	return _vidrio


## Cristal partido: se ve más que el entero (los cantos brillan). También las grietas y los añicos.
static func vidrio_roto() -> StandardMaterial3D:
	if _vidrio_roto == null:
		_vidrio_roto = StandardMaterial3D.new()
		_vidrio_roto.resource_name = "vidrio_roto"
		_vidrio_roto.albedo_color = Color(0.8, 0.9, 0.92, 0.55)
		_vidrio_roto.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_vidrio_roto.roughness = 0.12
		_vidrio_roto.metallic = 0.25
		_vidrio_roto.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _vidrio_roto


## Malla de una pieza de Blender (assets/casas/<nombre>.glb) con los materiales de arriba. null si no está.
static func pieza(nombre: String) -> Mesh:
	if _mallas.has(nombre):
		return _mallas[nombre]
	if nombre == "alamo":  # (no sale de Blender: es un árbol del bosque con otra silueta)
		_mallas[nombre] = load("res://scripts/3d/pueblos/alamo.gd").malla()
		return _mallas[nombre]
	var ruta := "res://assets/casas/%s.glb" % nombre
	if not ResourceLoader.exists(ruta):
		ruta = "res://assets/pueblos/%s.glb" % nombre
	var malla: Mesh = null
	if ResourceLoader.exists(ruta):
		var escena: Node = (load(ruta) as PackedScene).instantiate()
		for mi in escena.find_children("*", "MeshInstance3D", true, false):
			malla = vestir((mi as MeshInstance3D).mesh)
			break
		escena.free()
	_mallas[nombre] = malla
	return malla


static func vestir(malla: Mesh) -> Mesh:
	for i in malla.get_surface_count():
		var m := malla.surface_get_material(i)
		if m != null:
			malla.surface_set_material(i, mat(m.resource_name))
	return malla
