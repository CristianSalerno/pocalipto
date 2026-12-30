extends Node3D
## BRAZO DE GUIDO (P3-90): el mismo antebrazo y la misma mano para la tercera y la primera persona.
## Hecho en Blender por código (_referencias/blender/guido_hd/brazos.py) con las medidas del Guido HD:
## brazo gordo, mano regordeta, dedos cortos de salchicha, uñas, reloj (izquierda) y el tatuaje "mamá"
## (izquierda). Tiene esqueleto: muñeca, y cada dedo con sus tres falanges (pulgar oponible).
##
## Poses con nombre (scripts/3d/brazos_guido_datos.gd, calculadas en Blender cerrando los dedos alrededor
## de cada objeto hasta tocarlo):
##   relajada, abierta, puno, senalar, pistola, apoyo (la otra mano sujetando la pistola), linterna,
##   pala (el palo), pala_t (el mango en T, en tercera persona), volante, telefono.
## Cada pose tiene su punto de agarre: agarre("pistola") devuelve un nodo pegado a la mano donde se cuelga
## el objeto (su eje Y va por el mango; en el teléfono, Y = arriba y Z = la pantalla).
##
## Uso:
##   var b = BrazoGuido.crear("Der", capa, aspecto)   # aspecto de datos/personaje.gd (piel y complexión)
##   b.poner_pose("pistola")                         # cambia de pose con una transición corta
##   b.agarre("pistola").add_child(mi_pistola)
##   b.colocar_agarre(transform_del_objeto, codo)    # primera persona: la mano va al objeto y la
##                                                   # muñeca se dobla para que el codo mire hacia "codo"

const ESCENA := preload("res://assets/personaje/brazos_guido/brazos_guido.glb")
const D := preload("res://scripts/3d/brazos_guido_datos.gd")
const TATUAJE := preload("res://assets/personaje/tatuaje_mama.svg")
## Colores del Guido de siempre (como guido_hd.gd): el elegido se aplica en proporción a estos
const BASE_PIEL := Color("#dba178")
const DURACION := 0.14   # segundos que tarda en cambiar de pose
const MUNECA_MAX := 0.9  # cuánto puede doblarse la muñeca para que el codo vaya hacia donde se pide (rad)

var lado := "Der"
var esqueleto: Skeleton3D
var malla: MeshInstance3D
var encima: Array[MeshInstance3D] = []   # guantes y mangas (personajes/ropa_invierno.gd): misma capa y sombra que la piel
var pose := "relajada"
var _nodo_glb: Node3D      # el nodo del esqueleto dentro del glb (con su giro de Y-arriba)
var _indice := {}          # hueso -> índice en el esqueleto
var _objetivo := {}        # hueso -> Quaternion de la pose a la que vamos
var _desde := {}           # hueso -> Quaternion al empezar el cambio
var _t := 1.0              # 0..1 de la transición
var _giro_muneca := Quaternion.IDENTITY   # extra de la muñeca (primera persona: para apuntar el codo)
var doblez_pedido := 0.0   # cuánto hubo que doblar la muñeca en el último colocar (rad, antes del tope)
var _agarres := {}         # pose -> Node3D
var _poses := {}
var _agarres_datos := {}
var _mezclado := []
var _congelado := {}

static var _materiales := {}   # compartidos: "piel:<color>" y "una:<color>" (uno por color de piel)
static var _mat_tatuaje: StandardMaterial3D


## Crea un brazo. lado: "Izq" o "Der". aspecto: el de datos/personaje.gd (usa "piel" y "complexion").
static func crear(p_lado: String, capa: int, aspecto: Dictionary = {}) -> Node3D:
	var b: Node3D = (load("res://scripts/3d/brazo_guido.gd") as GDScript).new()
	b.name = "Brazo" + p_lado + "Guido"
	b._montar(p_lado, capa, aspecto)
	return b


func _montar(p_lado: String, capa: int, aspecto: Dictionary) -> void:
	lado = p_lado
	_poses = D.POSES_IZQ if lado == "Izq" else D.POSES_DER
	_agarres_datos = D.AGARRES_IZQ if lado == "Izq" else D.AGARRES_DER
	var escena: Node = ESCENA.instantiate()
	for hijo in escena.get_children():
		if String(hijo.name).contains(lado):
			_nodo_glb = hijo
	escena.remove_child(_nodo_glb)
	escena.free()
	add_child(_nodo_glb)
	esqueleto = _nodo_glb.find_children("*", "Skeleton3D", true, false)[0]
	malla = esqueleto.find_children("*", "MeshInstance3D", true, false)[0]
	for h in D.HUESOS:
		_indice[h] = esqueleto.find_bone(h)
	malla.layers = capa
	_vestir(aspecto)
	# los puntos de agarre: hijos de un enganche que sigue al hueso de la muñeca
	var enganche := BoneAttachment3D.new()
	enganche.name = "Muneca"
	esqueleto.add_child(enganche)
	enganche.bone_name = "Muneca"
	for nombre in _agarres_datos:
		var n := Node3D.new()
		n.name = "Agarre_" + nombre
		n.transform = _agarres_datos[nombre]
		enganche.add_child(n)
		_agarres[nombre] = n
	poner_pose("relajada", true)


## Color de piel y complexión elegidos. Los materiales se comparten entre todos los brazos del mismo color.
func _vestir(aspecto: Dictionary) -> void:
	var piel: Color = aspecto.get("piel", BASE_PIEL)
	var tinte := Color(piel.r / BASE_PIEL.r, piel.g / BASE_PIEL.g, piel.b / BASE_PIEL.b)
	var m := malla.mesh
	for i in m.get_surface_count():
		var original := m.surface_get_material(i)
		var nombre := String(original.resource_name) if original else ""
		var mat: Material = original
		match nombre:
			"piel_mano_vc", "una":
				var clave := nombre + ":" + piel.to_html()
				if not _materiales.has(clave):
					var nuevo: StandardMaterial3D = original.duplicate()
					nuevo.vertex_color_use_as_albedo = nombre == "piel_mano_vc"   # nudillos, yemas, palma pintados
					nuevo.albedo_color = Color(nuevo.albedo_color.r * tinte.r, nuevo.albedo_color.g * tinte.g,
						nuevo.albedo_color.b * tinte.b)
					_materiales[clave] = nuevo
				mat = _materiales[clave]
			"tatuaje":
				if _mat_tatuaje == null:
					_mat_tatuaje = StandardMaterial3D.new()
					_mat_tatuaje.resource_name = "tatuaje"
					_mat_tatuaje.albedo_texture = TATUAJE
					_mat_tatuaje.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					_mat_tatuaje.alpha_scissor_threshold = 0.5
					_mat_tatuaje.texture_repeat = false   # fuera del dibujo: transparente
					_mat_tatuaje.roughness = 0.65
				mat = _mat_tatuaje
		malla.set_surface_override_material(i, mat)
	var tipo := String(aspecto.get("complexion", "normal"))
	for forma in ["Delgado", "Fuerte"]:
		var i := malla.find_blend_shape_by_name(forma)
		if i >= 0:
			malla.set_blend_shape_value(i, 1.0 if tipo == forma.to_lower() else 0.0)


## Cambia de pose (con una transición corta, o de golpe).
func poner_pose(nombre: String, de_golpe := false) -> void:
	if not _poses.has(nombre):
		push_warning("brazo_guido: no hay pose " + nombre)
		return
	if nombre == pose and not de_golpe:   # ya está en esa pose o yendo a ella (si no, pedirla en cada fotograma la reiniciaba)
		return
	pose = nombre
	_mezclado = []
	var datos: Dictionary = _poses[nombre]
	for h in datos:
		_desde[h] = esqueleto.get_bone_pose_rotation(_indice[h])
		_objetivo[h] = datos[h]
	_t = 0.0
	if de_golpe:
		_t = 1.0
		_aplicar(1.0)
	set_process(true)


## Los dedos entre dos poses (k de 0 a 1), sin transición propia: lo lleva la animación de las armas en cada
## fotograma. `suelta` < 1 = todavía viene de como estaban al llamar a congelar().
func mezclar(a: String, b: String, k: float, suelta := 1.0) -> void:
	var ahora := [a, b, k if a != b else 0.0, suelta]
	if ahora == _mezclado:
		return
	_mezclado = ahora
	pose = b
	_t = 1.0
	var pa: Dictionary = _poses[a]
	var pb: Dictionary = _poses[b]
	for h in pa:
		var q: Quaternion = pa[h]
		if a != b:
			q = q.slerp(pb[h], k)
		if suelta < 1.0 and _congelado.has(h):
			q = (_congelado[h] as Quaternion).slerp(q, suelta)
		_objetivo[h] = q
		if h != "Muneca":   # (la muñeca la pone colocar_muneca)
			esqueleto.set_bone_pose_rotation(_indice[h], q)


func congelar() -> void:
	_congelado = _objetivo.duplicate()


## La pose, tal cual (para hacer otras a partir de ella)
func datos_pose(nombre: String) -> Dictionary:
	return _poses[nombre]


## Dónde está un hueso visto desde la muñeca, con la pose de ahora.
func hueso_en_muneca(hueso: String) -> Transform3D:
	return esqueleto.get_bone_global_pose(_indice["Muneca"]).affine_inverse() * esqueleto.get_bone_global_pose(_indice[hueso])


func agarre_en_muneca(nombre: String) -> Transform3D:
	return _agarres_datos[nombre]


## ¿Tiene esta pose?
func tiene_pose(nombre: String) -> bool:
	return _poses.has(nombre)


## Agrega una pose propia de este brazo (por ejemplo los dedos del celular, scripts/celular/agarre_celular.gd),
## con el mismo punto de agarre que otra pose.
func agregar_pose(nombre: String, datos: Dictionary, agarre_de: String) -> void:
	_poses = _poses.duplicate()
	_poses[nombre] = datos
	_agarres_datos = _agarres_datos.duplicate()
	_agarres_datos[nombre] = _agarres_datos[agarre_de]
	if _agarres.has(agarre_de):
		_agarres[nombre] = _agarres[agarre_de]


## Nodo pegado a la mano donde va el objeto de esa pose (null si no existe).
func agarre(nombre: String) -> Node3D:
	return _agarres.get(nombre)


func _process(delta: float) -> void:
	if _t >= 1.0:
		set_process(false)
		return
	_t = minf(1.0, _t + delta / DURACION)
	_aplicar(ease(_t, -2.0))


func _aplicar(k: float) -> void:
	for h in _objetivo:
		var q: Quaternion = (_desde[h] as Quaternion).slerp(_objetivo[h], k)
		if h == "Muneca":
			q = q * _giro_muneca
		esqueleto.set_bone_pose_rotation(_indice[h], q)


## Primera persona: pone el brazo para que el agarre de la pose actual quede en "objeto" (transform global)
## y dobla la muñeca (hasta MUNECA_MAX) para que el antebrazo vaya hacia "codo" (punto global).
## agarre_de: usar el punto de agarre de otra pose (la mano que suelta el volante abre los dedos en el sitio).
func colocar_agarre(objeto: Transform3D, codo: Vector3, agarre_de := "", tope := MUNECA_MAX) -> void:
	var g: Transform3D = _agarres_datos.get(agarre_de if agarre_de != "" else pose, Transform3D.IDENTITY)
	colocar_muneca(objeto * g.affine_inverse(), codo, tope)


## Hacia dónde sale el antebrazo visto desde la muñeca, si no se dobla de más (con la pose de ahora).
func antebrazo_natural() -> Vector3:
	var i_m: int = _indice["Muneca"]
	var q: Quaternion = _objetivo.get("Muneca", esqueleto.get_bone_rest(i_m).basis.get_rotation_quaternion())
	return (q.inverse() * -esqueleto.get_bone_rest(i_m).origin).normalized()


## Igual, pero diciendo dónde va la muñeca (el hueso Muneca, transform global).
func colocar_muneca(muneca: Transform3D, codo: Vector3, tope := MUNECA_MAX) -> void:
	var i_m: int = _indice["Muneca"]
	var i_a: int = _indice["Antebrazo"]
	var q_pose: Quaternion = (_objetivo.get("Muneca", esqueleto.get_bone_rest(i_m).basis.get_rotation_quaternion()) as Quaternion)
	if _t < 1.0:
		q_pose = (_desde["Muneca"] as Quaternion).slerp(q_pose, ease(_t, -2.0))
	var p: Vector3 = esqueleto.get_bone_rest(i_m).origin   # la muñeca vista desde el codo (en el antebrazo)
	# hacia el codo, visto desde la muñeca: en reposo (sin giro extra) y el que se pide
	var d0: Vector3 = (q_pose.inverse() * (-p)).normalized()
	var deseado: Vector3 = (muneca.affine_inverse() * codo).normalized()
	var giro := Quaternion(deseado, d0) if deseado.dot(d0) > -0.99 else Quaternion.IDENTITY
	var ang := giro.get_angle()
	doblez_pedido = ang
	if ang > tope:
		giro = Quaternion.IDENTITY.slerp(giro, tope / ang)
	_giro_muneca = giro
	esqueleto.set_bone_pose_rotation(i_m, q_pose * giro)
	# dónde queda la muñeca respecto de este nodo, y a mover el nodo para que caiga en su sitio
	var muneca_local: Transform3D = esqueleto.get_bone_rest(i_a) * Transform3D(Basis(q_pose * giro), p)
	var en_nodo: Transform3D = _nodo_glb.transform * esqueleto.transform * muneca_local
	global_transform = muneca * en_nodo.affine_inverse()


## Dónde queda el agarre de una pose visto desde este nodo (con la muñeca de la pose, sin giro extra).
func agarre_en_brazo(nombre: String) -> Transform3D:
	var i_a: int = _indice["Antebrazo"]
	var i_m: int = _indice["Muneca"]
	var q: Quaternion = _poses[nombre]["Muneca"]
	var m := esqueleto.get_bone_rest(i_a) * Transform3D(Basis(q), esqueleto.get_bone_rest(i_m).origin)
	return _nodo_glb.transform * esqueleto.transform * m * (_agarres_datos[nombre] as Transform3D)


## Dónde está el codo visto desde este nodo.
func codo_en_brazo() -> Vector3:
	return _nodo_glb.transform * esqueleto.transform * esqueleto.get_bone_rest(_indice["Antebrazo"]).origin


## Quita el giro extra de la muñeca (vuelve a la de la pose).
func soltar_muneca() -> void:
	_giro_muneca = Quaternion.IDENTITY
	_aplicar(1.0 if _t >= 1.0 else ease(_t, -2.0))


## Dónde está el codo de este brazo (global): el principio del hueso Antebrazo.
func codo_global() -> Vector3:
	return esqueleto.global_transform * esqueleto.get_bone_global_pose(_indice["Antebrazo"]).origin


## Capa de dibujo y sombra (primera persona: capa de los brazos y sin sombra).
func poner_capa(capa: int, sombra := true) -> void:
	for m in encima:
		m.layers = capa
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	malla.layers = capa
	malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
