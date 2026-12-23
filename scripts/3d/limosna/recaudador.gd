extends RefCounted
## EL RECAUDADOR: el infectado de traje, bombín y maletín que cobra el impuesto a la productividad.
## Es un infectado normal (enemigo_3d.gd) con esta semilla de aspecto, así online todos ven al mismo.
## Lo que hace (cobrar y huir) está en scripts/modulos/limosna.gd.

const SEMILLA := 4242424
const Afiches = preload("res://scripts/3d/propaganda/afiches.gd")
const Maletin = preload("res://scripts/3d/limosna/maletin_mano.gd")

const TRAJE := "res://assets/propaganda/traje_recaudador.res"  # lo hace tools/propaganda/traje.gd

static var _tela: StandardMaterial3D


static func receta() -> Dictionary:
	var r := RecetaPersonaje.inicial()
	r.merge({"cuerpo": "gordo", "cara": "pera", "piel": "#dba178", "pelo": "costados", "color_pelo": "#4a3d33",
		"cejas": "unicejo", "barba": "bigote", "color_barba": "#4a3d33", "lentes": "redondos", "color_lentes": "#1a1a1c",
		"sombrero": "", "torso": "camisa", "color_torso": "#2b2d36", "color2_torso": "#33353f", "color3_torso": "#1c1d22",
		"dibujo_torso": "rayas_v", "estampa": "", "piernas": "jean", "color_piernas": "#26272e", "color2_piernas": "#4b4b52",
		"dibujo_piernas": "rayas_v", "pies": "botas", "color_pies": "#171614", "espalda": "", "nariz": "papa",
		"menton": "hundido", "cachetes": "inflados", "forma_ojos": "juntos", "marca": "nariz_roja"}, true)
	return Zombificar.receta(RecetaPersonaje.para_armar(r), SEMILLA, 1.0, 0.0, 0.35)


static func construir(raiz: Node3D) -> Dictionary:
	var r := receta()
	var rig := PersonajeBarato.construir(raiz, r)
	OjosBrillantes.poner(rig, 1)
	_vestir(rig)
	return rig


static func _vestir(rig: Dictionary) -> void:
	var p: PersonajeBarato = rig["personaje"]
	if _tela == null:
		_tela = StandardMaterial3D.new()
		_tela.vertex_color_use_as_albedo = true
		_tela.roughness = 0.9
		_tela.cull_mode = BaseMaterial3D.CULL_DISABLED
	var traje := MeshInstance3D.new()
	traje.name = "Traje"
	traje.mesh = load(TRAJE)
	traje.material_override = _tela
	traje.skin = p.malla.skin
	p.esqueleto.add_child(traje)
	traje.skeleton = NodePath("..")
	var bombin := Afiches.modelo(rig["cabeza"], "bombin", Vector3(0.0, 0.155, -0.025))
	bombin.scale = Vector3.ONE * 0.25
	bombin.rotation = Vector3(0.12, 0, 0.1)  # se le va para un lado
	var m := Node3D.new()
	m.set_script(Maletin)
	m.name = "Maletin"
	m.position = Vector3(0, -0.3, 0)
	rig["codo_der"].add_child(m)
	Afiches.modelo(m, "maletin")
