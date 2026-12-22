class_name PersonajeDetalle
extends Node3D
## Un personaje en buena calidad: cuerpo, cabeza con su cara, brazos con dedos y todas las piezas.
## Se usa para el propio jugador, el retrato, "Crear personaje" y los que se ven de cerca.
##   var rig := PersonajeDetalle.construir(raiz, receta, capa)   # receta: datos/personajes/receta.gd

const BrazoGuido := preload("res://scripts/3d/brazo_guido.gd")
const AgarreCelular := preload("res://scripts/celular/agarre_celular.gd")
const PIEL_BASE := Color("#dba178")
const TEXTURAS := "res://assets/personajes/texturas/"
## Cada cara se pintó sobre un cuerpo: su textura de cabeza es la de ese cuerpo
const CARA_DE := {"comun": "neutro", "redonda": "gordo", "huesuda": "flaco", "pera": "gorda", "caballo": "flaca", "frentudo": "enano"}
const CARA_NORMAL := {"neutro": "comun", "gordo": "redonda", "flaco": "huesuda", "gorda": "pera", "flaca": "caballo", "enano": "frentudo"}

static var _sombreador_piel: Shader = preload("res://scripts/3d/personajes/piel.gdshader")
static var _sombreador_ojos: Shader = preload("res://scripts/3d/personajes/ojos.gdshader")

var cuerpo: CuerpoPersonaje
var esqueleto: Skeleton3D
var brazo_izq: Node3D
var brazo_der: Node3D
var _nodos: Array[Node3D] = []
var _piel: Skin
var _capa := 1
var _dueno: Node = null
var _dueno_buscado := false


static func construir(raiz: Node3D, receta: Dictionary, capa := 1) -> Dictionary:
	var p := PersonajeDetalle.new()
	p.name = "Personaje"
	p.cuerpo = load("res://assets/personajes/cuerpos/%s.res" % receta.get("cuerpo", "neutro"))
	var rig := ArmazonPersonaje.articulaciones(raiz, p.cuerpo.art, p.cuerpo.escala_brazo)
	raiz.add_child(p)
	p._montar(rig, receta, capa)
	rig["personaje"] = p
	return rig


func _montar(rig: Dictionary, receta: Dictionary, capa: int) -> void:
	_capa = capa
	esqueleto = ArmazonPersonaje.esqueleto(cuerpo.art)
	add_child(esqueleto)
	for h in ArmazonPersonaje.HUESOS:
		_nodos.append(rig[ArmazonPersonaje.CLAVES[h]])
	_piel = esqueleto.create_skin_from_rest_transforms()
	var cara: String = receta.get("cara", CARA_NORMAL[cuerpo.nombre])
	var color: Color = receta.get("piel", PIEL_BASE)
	colgar(cuerpo.malla(), "Cuerpo").material_override = material_piel(cuerpo.nombre + "_cuerpo", color)
	var cabeza := colgar(cuerpo.cabeza.malla(cara), "Cabeza")
	cabeza.set_surface_override_material(0, material_piel(CARA_DE[cara] + "_cabeza", color))
	cabeza.set_surface_override_material(1, material_ojos(receta.get("ojos", Color(0.30, 0.19, 0.10))))
	var mano := material_piel(cuerpo.nombre + "_cuerpo", color)
	mano.set_shader_parameter("con_mano", true)
	for lado in ["Izq", "Der"]:
		var enganche := BoneAttachment3D.new()
		enganche.name = "Brazo" + lado
		esqueleto.add_child(enganche)
		enganche.bone_name = "Codo" + lado
		var b: Node3D = BrazoGuido.crear(lado, capa, {"piel": color})
		b.malla.mesh = cuerpo.brazo_izq if lado == "Izq" else cuerpo.brazo_der
		b._vestir({"piel": color})
		b.malla.set_surface_override_material(0, mano)
		var codo := ArmazonPersonaje.CODO_BRAZO * (Vector3(-1, 1, 1) if lado == "Izq" else Vector3.ONE)
		b.transform = Transform3D(Basis.from_scale(Vector3.ONE * cuerpo.escala_brazo), -codo * cuerpo.escala_brazo)
		enganche.add_child(b)
		AgarreCelular.preparar(b)
		if lado == "Izq":
			brazo_izq = b
		else:
			brazo_der = b
	ArmazonPersonaje.copiar(esqueleto, _nodos)


## Agrega una malla con los huesos del personaje.
func colgar(malla: Mesh, nombre: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = nombre
	m.mesh = malla
	m.skin = _piel
	m.layers = _capa
	esqueleto.add_child(m)
	m.skeleton = NodePath("..")
	return m


static func material_piel(textura: String, color: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _sombreador_piel
	for t in [["color_piel", "_color"], ["normal_piel", "_normal"], ["orm", "_orm"]]:
		m.set_shader_parameter(t[0], load(TEXTURAS + textura + t[1] + ".webp"))
	# en lineal: el producto se hace dentro del sombreador con colores ya convertidos
	var a := color.srgb_to_linear()
	var b := PIEL_BASE.srgb_to_linear()
	m.set_shader_parameter("tinte", Vector3(a.r / b.r, a.g / b.g, a.b / b.b))
	return m


static func material_ojos(color: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _sombreador_ojos
	m.set_shader_parameter("iris", color)
	return m


func _process(_delta: float) -> void:
	ArmazonPersonaje.copiar(esqueleto, _nodos)
	_poses_de_mano()


## Las manos cambian de pose según lo que lleva el dueño.
func _poses_de_mano() -> void:
	if not _dueno_buscado:
		_dueno_buscado = true
		var p := get_parent()
		while p != null and not ("lleva_pistola" in p):
			p = p.get_parent()
		_dueno = p
	if _dueno == null:
		return
	var der := "relajada"
	if _dueno.get("tiempo_golpe") and float(_dueno.get("tiempo_golpe")) > 0.0 and not _dueno.get("lleva_pala"):
		der = "puno"
	elif _dueno.get("celular_t") and float(_dueno.get("celular_t")) > 0.3:
		der = AgarreCelular.POSE
	elif _dueno.get("lleva_pistola"):
		der = "pistola"
	elif _dueno.get("lleva_pala"):
		der = "pala_t"
	brazo_der.poner_pose(der)
	brazo_izq.poner_pose("relajada")
