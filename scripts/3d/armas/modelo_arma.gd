## Los modelos de las armas de época (assets/armas/*.glb, hechos en _referencias/blender/armas/).
## Todas comparten dos materiales (uno opaco y uno de vidrio), creados una sola vez.
## Medidas: el origen es el centro de la palma, el mango va hacia arriba (+Y) y el cañón hacia -Z.
## Como escena suelta (assets/armas/suelo/*.tscn) es el arma tirada en el suelo.
extends Node3D

@export var clave := ""

## La pistola de verdad es chica y nuestras manos son de caricatura: se agranda alrededor de la palma para que la
## llene. [escala (a lo ancho menos, para que el mango no asome entre los dedos), corrimiento en metros]
const AGRANDA := {"pistola": [Vector3(1.16, 1.3, 1.3), Vector3(0, -0.012, 0)]}

static var _opaco: ShaderMaterial
static var _vidrio: StandardMaterial3D
static var _escenas := {}

## Cómo queda tirada en el suelo: de costado, a la altura de su medio grosor
const ALTO_SUELO := {"balas_pistola": 0.0, "cartuchos": 0.0, "balas_fusil": 0.0, "botella": 0.045, "tambor": 0.05, "balalaika": 0.06,
	"rodillo": 0.033, "cabilla": 0.06, "sopapa": 0.074, "sarten": 0.03, "senal": 0.03, "tabla": 0.03,
	"cohete": 0.0, "granada": 0.04, "dinamita": 0.03, "carga": 0.0, "lanzacohetes": 0.06, "maza": 0.05}
## Las chatas: se apoyan de plano, no de canto
const DE_PLANO := ["balalaika", "sarten", "senal", "tabla"]


func _ready() -> void:
	if clave == "":
		return
	var m := crear(clave, 1, true, true)
	add_child(m)
	if ALTO_SUELO.get(clave, 1.0) > 0.0:
		var es_golpe: bool = m.find_child("boca", true, false) == null
		m.rotation = Vector3(-PI / 2, 0, 0) if es_golpe and clave in DE_PLANO else Vector3(0, 0, PI / 2)
		m.position.y = ALTO_SUELO.get(clave, 0.025)


static func materiales() -> Array:
	if _opaco == null:
		_opaco = ShaderMaterial.new()
		_opaco.shader = load("res://assets/shaders/arma_sovietica.gdshader")
		_vidrio = StandardMaterial3D.new()
		_vidrio.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_vidrio.albedo_color = Color(0.62, 0.8, 0.68, 0.34)
		_vidrio.roughness = 0.06
		_vidrio.metallic_specular = 0.8
		_vidrio.cull_mode = BaseMaterial3D.CULL_DISABLED
	return [_opaco, _vidrio]


## lejos: el modelo liviano (el del suelo y el que llevan los demás), si esa arma lo tiene
static func crear(cual: String, capa := 1, sombra := true, lejos := false) -> Node3D:
	var modelo := cual
	if lejos and Ajustes.con_ahorro("armas_lejos") and ResourceLoader.exists("res://assets/armas/%s_lejos.glb" % cual):
		modelo = cual + "_lejos"
	if not _escenas.has(modelo):
		var ruta := "res://assets/armas/%s.glb" % modelo
		if cual == "pistola" and not ResourceLoader.exists(ruta):
			ruta = "res://assets/armas/comisaria.glb"   # (mientras no esté la suya)
		_escenas[modelo] = load(ruta)
	var n: Node3D = (_escenas[modelo] as PackedScene).instantiate()
	if AGRANDA.has(cual):
		var cambio := Transform3D(Basis.from_scale(AGRANDA[cual][0]), AGRANDA[cual][1])
		for hijo in n.get_children():   # por dentro: así las piezas y las marcas (boca, miras) crecen con ella
			if hijo is Node3D:
				hijo.transform = cambio * (hijo as Node3D).transform
	var mats := materiales()
	for hijo in n.find_children("*", "MeshInstance3D", true, false):
		var mi := hijo as MeshInstance3D
		mi.layers = capa
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s)
			if m and m.resource_name.begins_with("pbr_"):   # hecha con sus texturas horneadas
				var suyo := "res://assets/armas/materiales/%s.tres" % m.resource_name.trim_prefix("pbr_")
				if ResourceLoader.exists(suyo):
					mi.set_surface_override_material(s, load(suyo))
					continue
			if m is BaseMaterial3D and ((m as BaseMaterial3D).albedo_texture or (m as BaseMaterial3D).normal_texture):
				continue   # las armas nuevas traen sus propias texturas
			mi.set_surface_override_material(s, mats[1] if m and m.resource_name.contains("vidrio") else mats[0])
	return n
