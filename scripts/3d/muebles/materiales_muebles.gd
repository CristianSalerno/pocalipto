class_name MaterialesMuebles
extends RefCounted
# Los pocos materiales que comparten TODOS los muebles soviéticos (módulo "muebles"). Los modelos solo traen el nombre;
# la sombra de los rincones, la mugre y el color de cada mueble vienen pintados en sus vértices.

const ENERGIA := "res://assets/energia/texturas/"
const PROPIAS := "res://assets/muebles/texturas/"
# nombre: [color, orm, relieve, metal (multiplica), rugosidad, tinte]
const LISTA := {
	"madera": [ENERGIA + "madera.jpg", ENERGIA + "madera_orm.jpg", ENERGIA + "madera_relieve.jpg", 0.0, 1.0, Color(1.55, 1.45, 1.3)],
	"chapa": [PROPIAS + "chapa.jpg", PROPIAS + "chapa_orm.jpg", "", 0.0, 1.0, Color(1.0, 1.0, 1.0)],
	"pintura": [PROPIAS + "esmalte.jpg", ENERGIA + "pintura_orm.jpg", ENERGIA + "pintura_relieve.jpg", 0.2, 0.75, Color(1.15, 1.15, 1.15)],
	"metal": [ENERGIA + "metal.jpg", ENERGIA + "metal_orm.jpg", "", 0.55, 0.8, Color(1.35, 1.35, 1.35)],
	"oxido": [ENERGIA + "oxido.jpg", ENERGIA + "oxido_orm.jpg", ENERGIA + "oxido_relieve.jpg", 0.4, 1.0, Color(1.2, 1.2, 1.2)],
	"tela": [PROPIAS + "tela.jpg", "", PROPIAS + "tela_relieve.jpg", 0.0, 0.95, Color(1.2, 1.2, 1.2)],
	"plastico": [ENERGIA + "plastico.jpg", "", "", 0.0, 0.5, Color(1.15, 1.15, 1.15)],
	"azulejo": [ENERGIA + "azulejo.jpg", ENERGIA + "azulejo_orm.jpg", "", 0.0, 1.0, Color.WHITE],
	"impresos": [PROPIAS + "impresos.jpg", "", "", 0.0, 0.8, Color.WHITE],
	"loza": ["", "", "", 0.0, 0.32, Color.WHITE],
	"goma": ["", "", "", 0.0, 0.85, Color.WHITE],
	"hoja": ["", "", "", 0.0, 0.7, Color.WHITE],
	"luz": ["", "", "", 0.0, 0.5, Color.WHITE],
	"vidrio": ["", "", "", 0.0, 0.08, Color(0.75, 0.86, 0.82, 0.22)],
}

static var _hechos := {}


static func dar(nombre: String) -> StandardMaterial3D:
	if _hechos.has(nombre):
		return _hechos[nombre]
	var d: Array = LISTA.get(nombre, LISTA["loza"])
	var m := StandardMaterial3D.new()
	m.resource_name = "mueble_" + nombre
	m.vertex_color_use_as_albedo = true
	m.albedo_color = d[5]
	if d[0] != "":
		m.albedo_texture = load(d[0])
	if d[1] != "":
		var orm: Texture2D = load(d[1])
		m.roughness_texture = orm
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.metallic_texture = orm
		m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	if d[2] != "":
		m.normal_enabled = true
		m.normal_texture = load(d[2])
		m.normal_scale = 0.5
	m.metallic = d[3]
	m.roughness = d[4]
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	match nombre:
		"vidrio":
			m.vertex_color_use_as_albedo = false
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.metallic_specular = 0.8
		"hoja":
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.backlight_enabled = true
			m.backlight = Color(0.12, 0.16, 0.05)
	_hechos[nombre] = m
	return m


# Lo mismo pero encendido (pantallas, bombitas, diales). fuerza: brillo propio.
static func encendido(nombre: String, color: Color, fuerza: float) -> StandardMaterial3D:
	var k := "%s|%s|%.2f" % [nombre, color.to_html(), fuerza]
	if _hechos.has(k):
		return _hechos[k]
	var m: StandardMaterial3D = dar(nombre).duplicate()
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = fuerza
	if m.albedo_texture:
		m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		m.emission_texture = m.albedo_texture
	_hechos[k] = m
	return m
