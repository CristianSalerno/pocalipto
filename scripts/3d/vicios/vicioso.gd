class_name Vicioso
extends RefCounted
## POSTURAS DE LOS VICIOS (MS-08): fumar, beber, la sentadilla de barrio, tiritar, vomitar y caer redondo.
## Vale para cualquier muñeco (tú, otro jugador, un superviviente): se llama a posar(...) justo después de su
## animación normal y mezcla encima la postura. Las cosas (cigarrillo, botella, mechero) van en la mano de verdad:
## el brazo se dobla hasta que la boquilla o el cuello de la botella tocan los labios.
## Quién hace qué y cuándo lo decide scripts/modulos/vicios.gd.

const CIGARRO := preload("res://assets/vicios/cigarrillo.glb")
const BOTELLA := preload("res://assets/vicios/botella.glb")
const VASO := preload("res://assets/vicios/vaso_cafe.glb")
const MECHERO := preload("res://assets/vicios/encendedor.glb")
const BRASA_EN := Vector3(0, 0, -0.09)  # la punta encendida, vista desde la boquilla
const AGARRE := 0.044  # de la boquilla a los dedos
const T_ENCENDER := 2.75
const T_CALADA := 2.5
const CUELLO := Vector3(0, 0.286, 0)  # la boca de la botella
const ESCALA_VASO := 1.35  # como en el mundo: las manos son grandes y si no, el puño lo tapa
const BORDE := Vector2(0.046, 0.137)  # radio y altura del borde del vaso (el lado que toca los labios se busca)
const GIRO_VASO := -1.9  # el asa sale de la palma, hacia el lado del pulgar
const LABIOS := Vector3(0.012, 0.03, -0.135)  # en coordenadas de la cabeza
# Hacia dónde mira la brasa y hacia dónde apuntan los dedos, y por dónde cae el codo (X derecha, -Z delante)
const BOCA_BRASA := Vector3(-0.22, -0.12, -1.0)
const BOCA_DEDOS := Vector3(0.75, 0.75, 0.0)
const BOCA_CODO := Vector3(-0.9, -1.0, -0.1)
const PECHO_EN := Vector3(-0.02, -0.12, -0.34)  # desde el hombro
const PECHO_BRASA := Vector3(-0.75, 0.25, -0.65)
const PECHO_DEDOS := Vector3(0.35, 0.9, -0.2)
const PECHO_CODO := Vector3(-0.5, -1.0, 0.3)
const DOBLA := 0.95  # lo más que se dobla la muñeca
const LICOR_LLENO := 1.0
const HUMO := Color(0.78, 0.78, 0.76)

# Lo que se pide (lo pone el módulo)
var cuclillas := false
var fuma := false  # lleva un cigarrillo (en la mano o en los labios)
var brasa := 0.0  # 0 apagado · 0.35 encendido · 1 calada
var calada := 0.0  # 0..1: la mano en los labios
var porte := 0.0  # 0..1: quieto, con el cigarrillo a la altura del pecho; 0 = el brazo cuelga
var exhala := 0.0  # 0..1: la cabeza un poco atrás al echar el humo
var en_labios := false  # lo sujeta con la boca (tiene las manos ocupadas)
var trago := 0.0  # 0..1: la botella en los labios
var saca := 0.0  # 0..1: la botella en la mano
var nivel := 1.0  # licor (o café) que queda
var cafe := false  # lo que tiene en la mano es el vaso de café, no la botella
var empina := 0.0  # 0..1: cabeza atrás
var enciende := 0.0  # 0..1: el mechero junto a la punta
var llama := false
var derecha_libre := true
var izquierda_libre := true
var arcada := 0.0
var caido := 0.0
var tirita := 0.0  # frío (0..1)
var ebrio := 0.0
var es_jugador := false
var capa := 1

var k_cuclillas := 0.0
var cigarro: Node3D
var botella: Node3D
var vaso: Node3D
var mechero: Node3D
var _rig := {}
var _cadera: Node3D
var _halo: MeshInstance3D
var _luz: OmniLight3D
var _fuego: MeshInstance3D
var _licor: Node3D
var _cafe: Node3D
var quemado := 0.0  # 0 recién encendido · 1 colilla
var _mat_brasa: ShaderMaterial
var _mat_halo: StandardMaterial3D
var _brazo_izq: Node3D
var _mano_izq := Transform3D.IDENTITY  # la muñeca vista desde el codo
var _mano_der := Transform3D.IDENTITY
var _giro := {"izq": -0.6, "der": 0.6}
var _reloj := 0.0
var _torcido := 0.0
var _doblada := false
var _lado_vaso := Vector2(-0.93, 0.36)


# ---------------------------------------------------------------- manos

## Manos nuevas para el cigarrillo y la botella, mezcladas de las que ya hay (no cambia ninguna).
static func preparar_mano(b: Node3D) -> void:
	if b == null or b.tiene_pose("cigarro"):
		return
	var abierta: Dictionary = b._poses["abierta"]
	var puno: Dictionary = b._poses["puno"]
	var cig := {}
	var bot := {}
	var vas := {}  # la del vaso: la de la botella, más abierta
	for h: String in puno:
		var a: Quaternion = abierta.get(h, puno[h])
		var k := 0.0
		var kb := 0.0
		if h.begins_with("Pulgar"):
			k = 0.45
			kb = 0.35
		elif h.begins_with("Indice"):
			k = 0.2 if h.ends_with("1") else 0.26
			kb = 0.6
		elif h.begins_with("Medio"):
			k = 0.17 if h.ends_with("1") else 0.24
			kb = 0.6
		elif h.begins_with("Anular"):
			k = 0.42
			kb = 0.62
		elif h.begins_with("Menique"):
			k = 0.5
			kb = 0.64
		cig[h] = a.slerp(puno[h], k)
		bot[h] = a.slerp(puno[h], kb)
		vas[h] = a.slerp(puno[h], kb * (0.62 if h.begins_with("Anular") else 0.8))
	b.agregar_pose("cigarro", cig, "puno")
	b.agregar_pose("botella", bot, "puno")
	b.agregar_pose("vaso", vas, "puno")
	# el pulgar rodea el vaso por fuera (si no, se mete dentro del cristal)
	var en_vaso := vaso_en_mano(botella_en_mano(b)).basis
	for paso in [["Pulgar0", Vector3(-0.011, 0.012, 0.036)], ["Pulgar1", Vector3(0.006, 0.004, 0.041)], ["Pulgar2", Vector3(0.6, 0.0, 0.8)]]:
		_enderezar(b, vas, paso[0], en_vaso * (paso[1] as Vector3))
	b.agregar_pose("vaso", vas, "puno")


## Gira un hueso de la pose para que su falange mire hacia "hacia" (visto desde la muñeca).
static func _enderezar(b: Node3D, pose: Dictionary, hueso: String, hacia: Vector3) -> void:
	var e: Skeleton3D = b.esqueleto
	var i: int = b._indice[hueso]
	var padre := Quaternion.IDENTITY
	var j := e.get_bone_parent(i)
	while j >= 0 and j != b._indice["Muneca"]:
		padre = (pose.get(e.get_bone_name(j), e.get_bone_rest(j).basis.get_rotation_quaternion()) as Quaternion) * padre
		j = e.get_bone_parent(j)
	var hijos := e.get_bone_children(i)
	var largo := e.get_bone_rest(hijos[0]).origin.normalized() if hijos.size() > 0 else Vector3.UP
	var q: Quaternion = padre * (pose[hueso] as Quaternion)
	pose[hueso] = (padre.inverse() * Quaternion((q * largo).normalized(), hacia.normalized()) * q).normalized()


## Dónde va el cigarrillo visto desde la muñeca: entre las últimas falanges del índice y el medio, la brasa hacia
## el dorso. Lejos de los nudillos: así la mano queda al lado de la boca y no encima de la cara.
static func cigarro_en_mano(b: Node3D) -> Transform3D:
	var p := Vector3.ZERO
	for h in ["Indice3", "Medio3"]:
		p += _hueso(b, "cigarro", h) * 0.5
	return Transform3D(Basis.IDENTITY, p + Vector3(0, 0, AGARRE))


## La botella en el puño: de pie cuando el pulgar mira arriba.
static func botella_en_mano(b: Node3D) -> Transform3D:
	var nudillo := (_hueso(b, "botella", "Medio1") + _hueso(b, "botella", "Anular1")) * 0.5
	var s := -1.0 if b.lado == "Izq" else 1.0  # hacia dónde cae el pulgar
	var y := Vector3(s, 0, 0)
	var centro := nudillo + Vector3(0, -0.012, 0.047)
	return Transform3D(Basis(y.cross(Vector3.BACK), y, Vector3.BACK), centro - y * 0.115)


## El vaso de café: como la botella, pero agarrado abajo y más separado de la palma (es más ancho).
static func vaso_en_mano(botella_en: Transform3D) -> Transform3D:
	return botella_en.translated_local(Vector3(0, 0.081, 0.02))


## El café se queda a nivel aunque el vaso se incline: se tumba la pieza al revés que el vaso.
static func nivelar(liquido: Node3D, p_vaso: Node3D, lleno: float) -> void:
	if liquido == null or not p_vaso.is_inside_tree():
		return
	var u := p_vaso.global_basis.orthonormalized().inverse() * Vector3.UP
	var caida := Vector2(u.x, u.z) / maxf(u.y, 0.3)
	caida = caida.limit_length(0.4)
	liquido.visible = lleno > 0.03
	liquido.basis = Basis(Vector3(1, -caida.x, 0), Vector3(0, maxf(lleno, 0.03), 0), Vector3(0, -caida.y, 1))


static func _hueso(b: Node3D, pose: String, hueso: String) -> Vector3:
	var t := Transform3D.IDENTITY
	var i: int = b._indice[hueso]
	while i >= 0 and i != b._indice["Muneca"]:
		var r: Transform3D = b.esqueleto.get_bone_rest(i)
		var q = b._poses[pose].get(b.esqueleto.get_bone_name(i))
		t = Transform3D(Basis(q) if q != null else r.basis, r.origin) * t
		i = b.esqueleto.get_bone_parent(i)
	return t.origin


static func _muneca(b: Node3D, pose: String) -> Transform3D:
	var e: Skeleton3D = b.esqueleto
	var q: Quaternion = b._poses[pose]["Muneca"]
	return b.transform * b._nodo_glb.transform * e.transform * e.get_bone_rest(b._indice["Antebrazo"]) \
		* Transform3D(Basis(q), e.get_bone_rest(b._indice["Muneca"]).origin)


## Una cosa de la mano con su capa (las luces y sombras del muñeco no cambian).
static func pieza(escena: PackedScene, p_capa: int, sombra: bool) -> Node3D:
	var n: Node3D = escena.instantiate()
	for m in n.find_children("*", "MeshInstance3D", true, false):
		m.layers = p_capa
		if not sombra:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## La brasa: material propio (sube con la calada) y un resplandor que se ve de lejos.
## "de_lejos" es para el cuerpo entero: resplandor más grande y por delante de los dedos, que tapan la punta.
static func vestir_brasa(cig: Node3D, p_capa: int, de_lejos := false) -> Array:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/brasa.gdshader")
	var m := cig.find_child("Brasa", true, false) as MeshInstance3D
	if m:
		m.material_override = mat
	var halo := MeshInstance3D.new()
	halo.name = "Halo"
	var q := QuadMesh.new()
	q.size = Vector2.ONE * (0.1 if de_lejos else 0.05)
	q.center_offset.z = 0.03 if de_lejos else 0.0  # hacia la cámara
	halo.mesh = q
	var mh := StandardMaterial3D.new()
	mh.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mh.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mh.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mh.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mh.albedo_texture = _resplandor()
	mh.albedo_color = Color(1.0, 0.12, 0.01, 0.0)
	halo.material_override = mh
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.layers = p_capa
	halo.position = BRASA_EN
	cig.add_child(halo)
	return [mat, mh, halo]


## El cigarrillo se acorta al fumarlo: "q" 0 entero · 1 colilla. El filtro no cambia.
static func quemar(cig: Node3D, q: float) -> void:
	var largo := 1.0 - 0.62 * clampf(q, 0.0, 1.0)
	if absf(cig.get_meta("largo", 1.0) - largo) < 0.002:
		return
	cig.set_meta("largo", largo)
	var papel := cig.find_child("Papel", true, false) as Node3D
	var ascua := cig.find_child("Brasa", true, false) as Node3D
	var halo := cig.find_child("Halo", true, false) as Node3D
	if papel:
		papel.scale.z = largo
	if ascua:
		ascua.position.z = punta_en(cig).z + 0.002
	if halo:
		halo.position = punta_en(cig)


## La punta encendida, vista desde la boquilla (se acerca a los dedos según se quema).
static func punta_en(cig: Node3D) -> Vector3:
	return Vector3(0, 0, -0.036 - 0.054 * float(cig.get_meta("largo", 1.0)))


static var _tex: GradientTexture2D
static func _resplandor() -> Texture2D:
	if _tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.add_point(0.25, Color(1, 1, 1, 0.28))
		g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
		_tex = GradientTexture2D.new()
		_tex.gradient = g
		_tex.width = 64
		_tex.height = 64
		_tex.fill = GradientTexture2D.FILL_RADIAL
		_tex.fill_from = Vector2(0.5, 0.5)
		_tex.fill_to = Vector2(0.5, 0.0)
	return _tex


## La llama del mechero: una gota con el pie azul (llama_mechero.gdshader). Su origen es el pie.
static func crear_llama(p_capa: int) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.015, 0.034)
	q.center_offset = Vector3(0, 0.017, 0)
	m.mesh = q
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/llama_mechero.gdshader")
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.layers = p_capa
	m.position = Vector3(-0.002, 0.056, 0)
	return m


# ---------------------------------------------------------------- montar

## Las cosas cuelgan del codo (no de la malla), así van clavadas a la mano sin retraso.
func _montar(rig: Dictionary) -> void:
	_rig = rig
	_cadera = rig["cadera"]
	var p = rig.get("personaje")
	_brazo_izq = p.get("brazo_izq") if p is Node else null
	var der = p.get("brazo_der") if p is Node else null
	if _brazo_izq and _brazo_izq.has_method("agregar_pose"):
		preparar_mano(_brazo_izq)
		_mano_izq = _muneca(_brazo_izq, "cigarro")
	else:
		_brazo_izq = null
		_mano_izq = _muneca_simple(rig, "izq")
	if der and der.has_method("agregar_pose"):
		preparar_mano(der)
		_mano_der = _muneca(der, "puno")
	else:
		_mano_der = _muneca_simple(rig, "der")
	cigarro = pieza(CIGARRO, capa, false)
	var b := vestir_brasa(cigarro, capa, true)
	_mat_brasa = b[0]
	_mat_halo = b[1]
	_halo = b[2]
	botella = pieza(BOTELLA, capa, true)
	_licor = botella.find_child("Licor", true, false)
	_quitar_tapon(botella)
	vaso = pieza(VASO, capa, true)
	_cafe = vaso.find_child("Cafe", true, false)
	mechero = pieza(MECHERO, capa, false)
	_fuego = crear_llama(capa)
	mechero.add_child(_fuego)
	rig["codo_izq"].add_child(cigarro)
	rig["codo_izq"].add_child(botella)
	rig["codo_izq"].add_child(vaso)
	rig["codo_der"].add_child(mechero)
	if es_jugador:
		_luz = OmniLight3D.new()
		_luz.light_color = Color(1.0, 0.5, 0.2)
		_luz.omni_range = 1.1
		_luz.light_energy = 0.0
		_luz.shadow_enabled = false
		cigarro.add_child(_luz)
		_luz.position = BRASA_EN + Vector3(0, 0.02, -0.03)
	for n in [cigarro, botella, vaso, mechero]:
		n.visible = false


static func _quitar_tapon(b: Node3D) -> void:
	var t := b.find_child("Tapon", true, false)
	if t:
		t.visible = false


## Dónde queda la mano, vista desde el codo. Los muñecos sencillos no la tienen aparte.
static func _mano_en(rig: Dictionary, lado: String) -> Vector3:
	var m: Variant = rig.get("mano_" + lado)
	return (m as Node3D).position if is_instance_valid(m) else Vector3(0, -0.26, 0)


## Muñecos de lejos, sin dedos: la muñeca, a ojo.
static func _muneca_simple(rig: Dictionary, lado: String) -> Transform3D:
	var s := 1.0 if lado == "izq" else -1.0  # hacia dónde mira la palma
	var y := Vector3.DOWN
	var z := Vector3(s, 0, 0)
	return Transform3D(Basis(y.cross(z), y, z), _mano_en(rig, lado) + Vector3(0, 0.05, 0))


func ocupado() -> bool:
	return cuclillas or k_cuclillas > 0.0 or fuma or saca > 0.0 or arcada > 0.0 or caido > 0.0 or enciende > 0.0 \
		or tirita > 0.02 or ebrio > 0.05


func brasa_global() -> Vector3:
	return cigarro.global_transform * punta_en(cigarro) if cigarro and cigarro.is_inside_tree() else Vector3.ZERO


## Con unas copas no se anda derecho: el rumbo se va para un lado y para el otro.
func torcer(direccion: Vector3, delta: float) -> Vector3:
	if ebrio < 0.2 or direccion == Vector3.ZERO:
		return direccion
	_torcido += delta
	var a := (sin(_torcido * 0.83) * 0.6 + sin(_torcido * 1.71 + 1.3) * 0.4) * smoothstep(0.2, 1.1, ebrio) * 0.75
	return direccion.rotated(Vector3.UP, a)


# ---------------------------------------------------------------- postura

func posar(rig: Dictionary, delta: float) -> void:
	if not ocupado():
		if cigarro and is_instance_valid(cigarro):
			cigarro.visible = false
			botella.visible = false
			vaso.visible = false
			mechero.visible = false
		_soltar_muneca()
		return
	if _cadera != rig["cadera"] or not is_instance_valid(cigarro):
		_montar(rig)
	_reloj += delta
	k_cuclillas = move_toward(k_cuclillas, 1.0 if cuclillas or caido > 0.0 else 0.0, delta * 2.6)
	var kc := smoothstep(0.0, 1.0, k_cuclillas)
	if not es_jugador and (kc > 0.0 or saca > 0.0 or calada > 0.0):
		for n in ["muslo_izq", "muslo_der", "rodilla_izq", "rodilla_der", "hombro_izq", "codo_izq", "codo_der"]:
			rig[n].rotation.y = 0.0
			rig[n].rotation.z = 0.0
		rig["cadera"].position.z = 0.0
	if kc > 0.0:
		_en_cuclillas(rig, kc)
	if tirita > 0.02:
		_tiritar(rig)
	if ebrio > 0.25 and kc < 0.5:
		var b := smoothstep(0.25, 1.2, ebrio)
		rig["tronco"].rotation.z += sin(_reloj * 1.3) * 0.11 * b
		rig["tronco"].rotation.x += sin(_reloj * 0.9 + 1.0) * 0.07 * b
		rig["cabeza"].rotation.z += sin(_reloj * 1.1 + 2.0) * 0.16 * b
	if arcada > 0.0:
		_vomitar(rig, smoothstep(0.0, 1.0, arcada))
	if caido > 0.0:
		var c := smoothstep(0.0, 1.0, caido)
		rig["tronco"].rotation.x = lerpf(rig["tronco"].rotation.x, -1.0, c)
		rig["cabeza"].rotation.x = lerpf(rig["cabeza"].rotation.x, -0.85, c)
		rig["cabeza"].rotation.z = lerpf(rig["cabeza"].rotation.z, 0.35, c)
	if exhala > 0.0:
		rig["cabeza"].rotation.x += 0.2 * exhala
	if not fuma or en_labios or not izquierda_libre:
		_soltar_muneca()
	_cosas(rig)


## La sentadilla: los talones en el suelo, el culo casi también y los antebrazos en las rodillas.
func _en_cuclillas(rig: Dictionary, k: float) -> void:
	var base := (rig["cadera"] as Node3D).get_parent() as Node3D
	var tibia: float = rig.get("pantorrilla", 0.45)
	if tibia < 0.2:
		tibia = 0.45
	var muslo: float = absf(rig["rodilla_izq"].position.y)
	var baja := muslo * 0.52
	var atras := sqrt(maxf(muslo * muslo - baja * baja, 0.01)) * 0.9
	var pies_z := -0.17
	var cad: Node3D = rig["cadera"]
	# la articulación del muslo va algo por debajo del centro de la cadera
	var alto_cad: float = tibia + 0.02 - baja - rig["muslo_izq"].position.y
	cad.position = cad.position.lerp(Vector3(0, alto_cad, pies_z - 0.05 + atras), k)
	cad.rotation.x = lerp_angle(cad.rotation.x, 0.0, k)
	var pecho := sin(_reloj * 1.7) * 0.015
	rig["tronco"].rotation = rig["tronco"].rotation.lerp(Vector3(-0.62 + pecho, 0, 0), k)
	rig["cabeza"].rotation.x = lerp_angle(rig["cabeza"].rotation.x, 0.5 + pecho, k)
	var g := base.global_transform
	for l in [["izq", -1.0], ["der", 1.0]]:
		var s: float = l[1]
		_miembro(rig["muslo_" + l[0]], rig["rodilla_" + l[0]], Vector3(0, -tibia, -0.04), 0.0,
			g * Vector3(0.17 * s, 0.0, pies_z - 0.04), Vector3(0.42 * s, 0.35, -1.0), -1.0, k)
	for l in [["izq", -1.0], ["der", 1.0]]:
		var s: float = l[1]
		var rodilla: Vector3 = g.affine_inverse() * (rig["rodilla_" + l[0]] as Node3D).global_position
		# la mano cuelga por delante de la rodilla; el antebrazo queda apoyado encima
		var mano := Vector3(rodilla.x * 0.55, rodilla.y + 0.015, rodilla.z - 0.19)
		var ocupada: bool = (l[0] == "der" and not derecha_libre) or (l[0] == "izq" and not izquierda_libre)
		if not ocupada:
			_miembro(rig["hombro_" + l[0]], rig["codo_" + l[0]], _mano_en(rig, l[0]), 0.0, g * mano, Vector3(1.3 * s, -0.5, 0.1), 1.0, k)


func _tiritar(rig: Dictionary) -> void:
	var a := sin(_reloj * 47.0) * sin(_reloj * 5.1 + sin(_reloj * 1.9) * 2.0) * tirita
	rig["pecho"].rotation.z = a * 0.03
	rig["cabeza"].rotation.y += a * 0.045
	rig["tronco"].rotation.x -= 0.14 * tirita
	for l in [["izq", -1.0], ["der", 1.0]]:
		if (l[0] == "der" and not derecha_libre) or (l[0] == "izq" and not izquierda_libre):
			continue
		rig["hombro_" + l[0]].rotation.z += a * 0.04 * l[1]
		if k_cuclillas <= 0.0 and tirita > 0.4:  # se abraza
			var base := (rig["pecho"] as Node3D).global_transform
			_miembro(rig["hombro_" + l[0]], rig["codo_" + l[0]], _mano_en(rig, l[0]), 0.9 * l[1],
				base * Vector3(-0.13 * l[1], 0.1 + a * 0.01 + (0.05 if l[0] == "izq" else 0.0), -0.24), Vector3(l[1], -0.9, 0.2), 1.0, smoothstep(0.4, 0.7, tirita) * 0.85)


func _vomitar(rig: Dictionary, k: float) -> void:
	var golpe := maxf(0.0, sin(_reloj * 7.0)) * 0.12
	rig["tronco"].rotation.x = lerpf(rig["tronco"].rotation.x, -1.05 - golpe, k)
	rig["cabeza"].rotation.x = lerpf(rig["cabeza"].rotation.x, -0.25 - golpe, k)
	if k_cuclillas > 0.3:
		return
	for l in [["izq", -1.0], ["der", 1.0]]:
		var rodilla := rig["rodilla_" + l[0]] as Node3D
		_miembro(rig["hombro_" + l[0]], rig["codo_" + l[0]], _mano_en(rig, l[0]), 0.0,
			rodilla.global_transform * Vector3(0, 0.1, -0.1), Vector3(l[1], -0.2, 0.3), 1.0, k)


## Cigarrillo, botella y mechero: dónde va cada uno y qué hace el brazo.
func _cosas(rig: Dictionary) -> void:
	var codo: Node3D = rig["codo_izq"]
	var cab: Node3D = rig["cabeza"]
	var bebe := saca > 0.0 and izquierda_libre
	botella.visible = bebe and saca > 0.35 and not cafe
	vaso.visible = bebe and saca > 0.35 and cafe
	cigarro.visible = fuma and not (bebe and trago > 0.1)
	mechero.visible = enciende > 0.45 and derecha_libre
	_fuego.visible = llama
	if empina > 0.0:
		var atras := 0.45 if cafe else 1.0  # un sorbo, no un trago
		cab.rotation.x += 0.42 * empina * atras
		rig["pecho"].rotation.x = 0.1 * empina * atras
	var labios: Vector3 = cab.global_transform * LABIOS
	var ojos := cab.global_transform.basis.orthonormalized()
	if bebe:
		if _brazo_izq:
			_mano_izq = _muneca(_brazo_izq, "vaso" if cafe else "botella")
		var en_mano := _mano_izq * (botella_en_mano(_brazo_izq) if _brazo_izq else _botella_simple())
		if cafe:
			en_mano = vaso_en_mano(en_mano)
			vaso.transform = en_mano * Transform3D(Basis(Vector3.UP, GIRO_VASO).scaled(Vector3.ONE * ESCALA_VASO), Vector3.ZERO)
		else:
			botella.transform = en_mano
			if _licor:
				_licor.scale.y = maxf(nivel, 0.02)
		var pecho: Transform3D = (rig["pecho"] as Node3D).global_transform
		var reposo := pecho * (Vector3(-0.12, 0.05, -0.30) if cafe else Vector3(-0.16, 0.02, -0.30))
		var k := smoothstep(0.0, 1.0, saca)
		# de pie delante del pecho → en los labios, con el culo de la botella hacia arriba
		_apuntar(rig, "izq", en_mano * Vector3(0, 0.06 if cafe else 0.12, 0), en_mano.basis.y, reposo, Vector3.UP, k)
		if cafe:
			if trago > 0.0:
				var inclina := 0.25 + 0.5 * empina
				# el lado del borde que mira a la cara, según como esté girado el vaso ahora
				var cara := (codo.global_transform.basis * en_mano.basis).inverse() * ojos.z
				var lado := Vector2(cara.x, cara.z)
				if lado.length() > 0.001:
					_lado_vaso = _lado_vaso.lerp(lado.normalized(), 0.4).normalized()
				var borde := Vector3(_lado_vaso.x * BORDE.x, BORDE.y, _lado_vaso.y * BORDE.x)
				_apuntar(rig, "izq", en_mano * borde, en_mano.basis.y, labios, ojos * Vector3(0, cos(inclina), sin(inclina)), smoothstep(0.0, 1.0, trago))
			nivelar(_cafe, vaso, nivel)
		elif trago > 0.0:
			var eje := (ojos * Vector3(0.12, -0.28 - 0.5 * empina, 1.0)).normalized()
			_apuntar(rig, "izq", en_mano * CUELLO, en_mano.basis.y, labios, eje, smoothstep(0.0, 1.0, trago))
	elif fuma:
		var mano := izquierda_libre and not en_labios
		if mano:
			if cigarro.get_parent() != codo:
				cigarro.reparent(codo, false)
			if _brazo_izq:
				_mano_con_cigarro(rig, labios, ojos)
			else:
				var en_mano := _mano_izq * Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 0.03))
				cigarro.transform = en_mano
				if calada > 0.0:
					_apuntar(rig, "izq", en_mano.origin, -en_mano.basis.z, labios, ojos * Vector3(-0.12, -0.15, -1.0), smoothstep(0.0, 1.0, calada))
		else:
			if cigarro.get_parent() != cab:
				cigarro.reparent(cab, false)
			cigarro.transform = Transform3D(Basis(Vector3.UP, 0.28) * Basis(Vector3.RIGHT, -0.22 + sin(_reloj * 2.3) * 0.03), LABIOS)
	if enciende > 0.0 and derecha_libre:
		var b: Transform3D = _mano_der * Transform3D(Basis(Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)), Vector3(0.05, 0.065, 0.035))
		mechero.transform = b
		var punta: Vector3 = brasa_global() if fuma else labios
		_apuntar(rig, "der", b * Vector3(-0.002, 0.078, 0), b.basis.y, punta + Vector3(0, 0.002, 0), Vector3.UP, smoothstep(0.0, 1.0, enciende))
	quemar(cigarro, quemado)
	pintar_brasa(_mat_brasa, _mat_halo, _halo, brasa)
	if _luz:
		_luz.position = punta_en(cigarro) + Vector3(0, 0.02, -0.04)
		_luz.light_energy = (0.045 + randf() * 0.012) if llama else 0.012 * brasa


## La mano con el cigarrillo. Se decide dónde va el cigarrillo (en los labios, o delante del pecho si estás quieto),
## y de ahí salen la muñeca, el codo y el hombro: por eso la boquilla cae siempre en los labios.
func _mano_con_cigarro(rig: Dictionary, labios: Vector3, ojos: Basis) -> void:
	var raiz: Node3D = rig["hombro_izq"]
	var medio: Node3D = rig["codo_izq"]
	var b := _brazo_izq
	var en_mano := cigarro_en_mano(b)
	var natural := _muneca(b, "cigarro")  # la muñeca sin doblar, vista desde el codo
	var esc := natural.basis.get_scale().x
	var q_natural := natural.basis.orthonormalized().get_rotation_quaternion()
	var k_boca := smoothstep(0.0, 1.0, calada)
	var k := lerpf(smoothstep(0.0, 1.0, porte) * (1.0 - k_cuclillas), 1.0, k_boca)
	var doblez := Quaternion.IDENTITY
	if k > 0.001:
		var cuerpo := (raiz.get_parent() as Node3D).global_transform.orthonormalized()
		var vaiven := Vector3(sin(_reloj * 0.9) * 0.006, sin(_reloj * 1.7) * 0.005, 0)
		var pecho := Transform3D(cuerpo.basis * Basis.looking_at(PECHO_BRASA, PECHO_DEDOS), cuerpo * (raiz.position + PECHO_EN + vaiven))
		var boca := Transform3D(ojos * Basis.looking_at(BOCA_BRASA, BOCA_DEDOS), labios)
		var meta := pecho.interpolate_with(boca, k_boca)
		var q_meta := (meta.basis * en_mano.basis.inverse()).orthonormalized().get_rotation_quaternion()
		var polo := PECHO_CODO.lerp(BOCA_CODO, k_boca)
		var q0 := raiz.quaternion.normalized()
		var m0 := medio.quaternion.normalized()
		var q_mano := q_meta
		var tuerce := 0.0
		for i in 4:  # si la muñeca no da para tanto, se corre el brazo: la boquilla no se mueve del sitio
			var en_muneca := meta.origin - Basis(q_mano) * (en_mano.origin * esc * medio.global_basis.get_scale().x)
			raiz.quaternion = q0
			medio.quaternion = m0
			_miembro(raiz, medio, natural.origin, tuerce, en_muneca, polo, 1.0, 1.0)
			var q_codo := medio.global_basis.orthonormalized().get_rotation_quaternion() * Quaternion(Vector3.UP, -tuerce)
			var d := (q_codo.inverse() * q_meta * q_natural.inverse()).normalized()
			if d.w < 0.0:
				d = -d
			var gira := Quaternion(0, d.y, 0, d.w).normalized() if absf(d.y) + absf(d.w) > 0.001 else Quaternion.IDENTITY
			tuerce = clampf(2.0 * atan2(gira.y, gira.w), -2.0, 2.0)
			doblez = (Quaternion(Vector3.UP, tuerce).inverse() * d).normalized()
			if doblez.get_angle() > DOBLA:
				doblez = Quaternion.IDENTITY.slerp(doblez, DOBLA / doblez.get_angle())
			q_mano = q_codo * Quaternion(Vector3.UP, tuerce) * doblez * q_natural
		var en_muneca_fin := meta.origin - Basis(q_mano) * (en_mano.origin * esc * medio.global_basis.get_scale().x)
		raiz.quaternion = q0
		medio.quaternion = m0
		_miembro(raiz, medio, natural.origin, tuerce, en_muneca_fin, polo, 1.0, k)
		doblez = Quaternion.IDENTITY.slerp(doblez, k)
	_doblar_muneca(doblez)
	_mano_izq = Transform3D(Basis(doblez) * natural.basis, natural.origin)
	cigarro.transform = _mano_izq * en_mano


## Dobla la muñeca del muñeco ("doblez" visto desde el codo) encima de la que trae la pose.
func _doblar_muneca(doblez: Quaternion) -> void:
	var b := _brazo_izq
	if b == null:
		return
	var e: Skeleton3D = b.esqueleto
	var i: int = b._indice["Muneca"]
	var q_pose: Quaternion = b._poses["cigarro"]["Muneca"]
	var p: Quaternion = (b.transform * b._nodo_glb.transform * e.transform * e.get_bone_rest(b._indice["Antebrazo"])).basis.orthonormalized().get_rotation_quaternion()
	b._giro_muneca = ((p * q_pose).inverse() * doblez * p * q_pose).normalized()
	e.set_bone_pose_rotation(i, (q_pose * b._giro_muneca).normalized())
	_doblada = true


func _soltar_muneca() -> void:
	if _doblada and is_instance_valid(_brazo_izq):
		_brazo_izq.soltar_muneca()
	_doblada = false


# ---------------------------------------------------------------- los gestos, según el reloj

## Encender: la mano lleva el cigarrillo a los labios y lo sujeta mientras la otra acerca el mechero.
static func gesto_encender(v: Vicioso, t: float) -> void:
	v.calada = smoothstep(0.0, 0.6, t) * (1.0 - smoothstep(2.05, 2.7, t))
	v.enciende = smoothstep(0.4, 0.95, t) * (1.0 - smoothstep(1.75, 2.3, t))
	v.llama = t > 1.0 and t < 1.85
	v.brasa = smoothstep(1.2, 1.6, t) * lerpf(1.0, 0.4, smoothstep(1.95, 2.6, t))
	v.exhala = smoothstep(2.1, 2.45, t) * (1.0 - smoothstep(2.5, T_ENCENDER, t))


## Una calada: sube, tira, baja y echa el humo con la cabeza un poco atrás.
static func gesto_calada(v: Vicioso, t: float) -> void:
	v.calada = smoothstep(0.0, 0.6, t) * (1.0 - smoothstep(1.4, 2.05, t))
	v.brasa = lerpf(0.35, 1.0, smoothstep(0.6, 0.95, t) * (1.0 - smoothstep(1.3, 2.0, t)))
	v.exhala = smoothstep(1.55, 1.9, t) * (1.0 - smoothstep(2.1, T_CALADA, t))


static func pintar_brasa(mat: ShaderMaterial, mh: StandardMaterial3D, halo: Node3D, b: float) -> void:
	mat.set_shader_parameter("fuerza", b)
	mh.albedo_color.a = clampf(b * 0.3 + b * b * 0.45, 0.0, 0.75)
	halo.visible = b > 0.05


static func _botella_simple() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, Vector3.LEFT, Vector3.BACK), Vector3(0.115, 0.07, 0.045))


## Lleva el punto "local" (visto desde el codo) a "meta", girando el antebrazo sobre sí mismo hasta que el eje
## de la cosa mire hacia "eje_meta". Busca el giro poco a poco: cada fotograma prueba a los dos lados.
func _apuntar(rig: Dictionary, lado: String, local: Vector3, eje: Vector3, meta: Vector3, eje_meta: Vector3, k: float) -> void:
	var raiz: Node3D = rig["hombro_" + lado]
	var medio: Node3D = rig["codo_" + lado]
	var s := -1.0 if lado == "izq" else 1.0
	var polo := Vector3(0.75 * s, -1.0, 0.25)
	var q0 := raiz.quaternion
	var b0 := medio.quaternion
	var mejor := -INF
	var giro: float = _giro[lado]
	for paso in [0.0, 0.12, -0.12, 0.45, -0.45]:
		var g := clampf(float(_giro[lado]) + paso, -2.3, 2.3)
		raiz.quaternion = q0
		medio.quaternion = b0
		_miembro(raiz, medio, local, g, meta, polo, 1.0, 1.0)
		var nota: float = (medio.global_transform.basis * eje).normalized().dot(eje_meta.normalized()) - absf(g) * 0.03
		if nota > mejor + 0.002:
			mejor = nota
			giro = g
	_giro[lado] = giro
	raiz.quaternion = q0
	medio.quaternion = b0
	_miembro(raiz, medio, local, giro, meta, polo, 1.0, k)


## Dos huesos hasta un punto (la misma cuenta que jugador_3d._ik_miembro, con giro del antebrazo).
static func _miembro(raiz: Node3D, medio: Node3D, punta: Vector3, tuerce: float, objetivo: Vector3, polo: Vector3, signo: float, k: float) -> void:
	var padre := raiz.get_parent() as Node3D
	var obj := padre.global_transform.affine_inverse() * objetivo
	var u := medio.position * raiz.scale
	var f := Basis(Vector3.UP, tuerce) * (punta * medio.scale)
	var v := obj - raiz.position
	var d := v.length()
	var lo := 0.05
	var hi := 2.6
	var ang := lo
	if d <= (u + Basis(Vector3.RIGHT, signo * hi) * f).length():
		ang = hi
	elif d < (u + Basis(Vector3.RIGHT, signo * lo) * f).length():
		for i in 14:
			ang = (lo + hi) * 0.5
			if (u + Basis(Vector3.RIGHT, signo * ang) * f).length() > d:
				lo = ang
			else:
				hi = ang
	var w: Vector3 = u + Basis(Vector3.RIGHT, signo * ang) * f
	var a1 := w.normalized()
	var b1 := (u - a1 * u.dot(a1)).normalized()
	var a2 := v.normalized()
	var b2 := (polo - a2 * polo.dot(a2)).normalized()
	var q := (Basis(a2, b2, a2.cross(b2)) * Basis(a1, b1, a1.cross(b1)).transposed()).get_rotation_quaternion()
	var esc_r := raiz.scale
	var esc_m := medio.scale
	raiz.quaternion = raiz.quaternion.normalized().slerp(q.normalized(), k)
	medio.quaternion = medio.quaternion.normalized().slerp((Basis(Vector3.RIGHT, signo * ang) * Basis(Vector3.UP, tuerce)).get_rotation_quaternion(), k)
	raiz.scale = esc_r
	medio.scale = esc_m
