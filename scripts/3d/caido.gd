extends Node3D
## EL CUERPO DE UNO QUE CAE. Lo cuelga enemigo_3d.gd al morir (y superviviente_3d.gd, y botin.gd al cargar).
##  - LA CAÍDA: primero ceden las rodillas, después el cuerpo se vence como un palo (cada vez más rápido) hacia donde lo
##    empujó el golpe, y al dar en el suelo los brazos y la cabeza llegan un poco más tarde. No rebota.
##  - DESMEMBRAR: con el cuerpo en el suelo, las balas y las armas de mano le arrancan cabeza, brazos y piernas.
##    No se crea ninguna malla: en el cuerpo se encoge ese hueso, y el trozo es la misma malla con todo lo demás
##    encogido. Solo con los personajes nuevos (rig["personaje"]) y con "cortable".
## En compañía: el lado de la caída lo dice el anfitrión (red.gd) y los cortes viajan por red_botin.gd.

const EfectosFisica = preload("res://scripts/3d/efectos_fisica.gd")
const GRUPO := "caidos"
const AGUANTA := 60.0  # daño que aguanta cada parte antes de soltarse (pistola 55, hacha 88)
const MAX_TROZOS := 18  # en todo el mundo
const G := 9.8
const DE_ESPALDAS := 0.02  # a qué altura queda el eje del cuerpo tumbado: la espalda está casi en él…
const DE_BRUCES := 0.09  # …y el pecho, más adelante
## hueso: [hasta dónde llega (otro hueso, o "" = sale solo), radio para acertarle, radio del corte]
const PARTES := {"Cabeza": ["", 0.17, 0.07], "HombroIzq": ["CodoIzq", 0.1, 0.075], "HombroDer": ["CodoDer", 0.1, 0.075],
	"CodoIzq": ["", 0.1, 0.05], "CodoDer": ["", 0.1, 0.05], "MusloIzq": ["RodillaIzq", 0.13, 0.095],
	"MusloDer": ["RodillaDer", 0.13, 0.095], "RodillaIzq": ["", 0.11, 0.06], "RodillaDer": ["", 0.11, 0.06]}
const PUNTAS := {"Cabeza": Vector3(0, 0.2, 0), "CodoIzq": Vector3(0, -0.34, 0), "CodoDer": Vector3(0, -0.34, 0),
	"RodillaIzq": Vector3(0, -0.45, 0), "RodillaDer": Vector3(0, -0.45, 0)}
const VALORES := ["colores_cuerpo", "colores_a", "colores_b", "colores_c", "colores_d", "infeccion", "mirada", "dibujos",
	"tatuaje", "tatuaje_matriz"]  # los de cada personaje (barato_comun.gdshaderinc)

static var _esfera: SphereMesh
static var _disco: PlaneMesh
static var trozos: Array = []  # los de todos, del más viejo al más nuevo

var modelo: Node3D
var rig: Dictionary
var lado := 1.0  # 1 = cae de espaldas · -1 = de bruces
var cortable := false
var red_id := 0
var ficha := {}  # la del cuerpo en botin.gd: ahí se apuntan los cortes para guardarlos
var cortes: Array = []
var _quitados := {}  # huesos que ya no están (los cortados y lo que colgaba de ellos)
var _danos := {}
var _mios: Array = []  # sus trozos: {"nodo", "vel", "giro", "eje", "alto", "meta"}

var _cae := false
var _t := 0.0
var _tras := -1.0  # segundos desde que dio en el suelo
var _a := 0.0  # cuánto se ha vencido (radianes)
var _v := 0.0
var _final := PI / 2.0
var _yaw := 0.0
var _escala := Vector3.ONE
var _base0: Quaternion
var _pos0 := Vector3.ZERO
var _cadera_y := 0.95
var _cadera0 := 0.95
var _giros0 := {}
var _azar := RandomNumberGenerator.new()
var _r: Array = []  # lo que hace distinta cada caída (0..1)


static func poner(quien: Node3D, p_modelo: Node3D, p_rig: Dictionary, semilla: int, p_cortable: bool) -> Node3D:
	var c: Node3D = load("res://scripts/3d/caido.gd").new()
	c.name = "Caido"
	c.modelo = p_modelo
	c.rig = p_rig
	c._azar.seed = hash(semilla)
	for i in 10:
		c._r.append(c._azar.randf())
	c.cortable = p_cortable and p_rig.has("personaje")
	quien.add_child(c)
	c.set_process(false)
	if c.cortable:
		c.add_to_group(GRUPO)
	return c


# ---------------------------------------------------------------- la caída

## Hacia qué lado cae según de dónde vino el golpe (Vector3.INF = nadie le pegó).
func lado_de(desde: Vector3) -> float:
	if _r[0] < 0.22 or not desde.is_finite():
		return -1.0 if _r[1] < 0.6 else 1.0  # se desploma sobre las rodillas
	var delante := Vector3(-sin(modelo.rotation.y), 0, -cos(modelo.rotation.y))
	return -1.0 if (modelo.global_position - desde).dot(delante) > 0.0 else 1.0


func caer(p_lado: float) -> void:
	lado = p_lado
	_preparar()
	_v = 0.35 + 0.6 * _r[2]
	_cae = true
	set_process(true)


## Ya tumbado, sin verlo caer (al cargar la partida).
func tumbar(yaw: float, p_lado: float) -> void:
	lado = p_lado
	modelo.rotation = Vector3(0, yaw, 0)
	_preparar()
	_a = _final
	_t = 9.0
	_tras = 9.0
	_posar()


func _preparar() -> void:
	_yaw = modelo.rotation.y
	_escala = modelo.scale
	_base0 = modelo.quaternion
	_pos0 = modelo.position
	if rig.has("cadera"):
		_cadera0 = rig["cadera"].position.y
		_cadera_y = rig.get("altura_cadera", 0.95)
	for k in ["tronco", "cabeza", "hombro_izq", "hombro_der", "codo_izq", "codo_der", "muslo_izq", "muslo_der", "rodilla_izq", "rodilla_der"]:
		if is_instance_valid(rig.get(k)):
			_giros0[k] = rig[k].quaternion
	# Tumbado sobre la cuesta, no clavado en ella
	var pie := modelo.global_position
	var hacia := Vector3(sin(_yaw), 0, cos(_yaw)) * lado * 1.6
	_final = PI / 2.0 - clampf(atan2(MundoVivo.altura(pie + hacia) - MundoVivo.altura(pie), 1.6), -0.35, 0.35)


func _caer(delta: float) -> void:
	_t += delta
	if _tras >= 0.0:
		_tras += delta
	if _t > 0.12:
		_v += G * sin(minf(_a, PI / 2.0) + 0.14) * delta if _a < _final or _v < 0.0 else 0.0
		_a += _v * delta
	if _a >= _final:
		_a = _final
		if _tras < 0.0:
			_tras = 0.0
			_v *= -0.12  # el cuerpo es blando: apenas se levanta
			var pecho: Vector3 = modelo.global_transform * Vector3(0, 1.2, 0)
			var ef := EfectosFisica.de(self)
			if ef:
				ef.sonar("cuerpo_golpe", pecho, 0.55, randf_range(0.8, 0.95))
				ef.polvo(pecho, 0.35)
		else:
			_v = 0.0
	_posar()
	if _tras > 0.9:
		_cae = false


## Pone el cuerpo según lo vencido que está (_a) y el tiempo que lleva.
func _posar() -> void:
	var ya := smoothstep(0.0, 0.28, _t)  # desde la postura en la que estaba
	var cede := smoothstep(0.0, 0.4, _t)  # las rodillas
	var w := smoothstep(0.5, 1.0, _a / _final)  # hacia la postura tumbada
	var tumbado := Quaternion(Vector3.UP, _yaw) * Quaternion(Vector3.RIGHT, _a * lado) * Quaternion(Vector3.UP, (_r[3] - 0.5) * 0.36 * w)
	modelo.transform = Transform3D(Basis(_base0.slerp(tumbado, ya)) * Basis.from_scale(_escala),
			_pos0.lerp(Vector3(0, (DE_ESPALDAS if lado > 0.0 else DE_BRUCES) * sin(_a), 0), ya))
	if not rig.has("cadera"):
		return
	var flojo := 0.0 if _tras < 0.0 else 0.28 * exp(-6.0 * _tras) * sin(13.0 * _tras)  # llegan tarde y se asientan
	var de_pie := cede * (1.0 - w)
	rig["cadera"].position.y = lerpf(_cadera0, _cadera_y, ya) - de_pie * (0.42 if lado > 0.0 else _cadera_y * 0.46)
	var p := {}  # articulación: [cediendo, tumbado]
	if lado > 0.0:
		var dobla: float = 0.75 * _r[4]
		p = {"tronco": [Vector3(-0.35, 0, 0), Vector3.ZERO], "cabeza": [Vector3(-0.55, 0, 0), Vector3(0.05, (_r[5] - 0.5) * 1.7, 0)],
			"muslo_izq": [Vector3(0.98, 0, -0.05), Vector3(0.05, 0, -0.08 - 0.15 * _r[6])], "rodilla_izq": [Vector3(-1.85, 0, 0), Vector3(-0.1, 0, 0)],
			"muslo_der": [Vector3(0.85, 0, 0.05), Vector3(dobla * 0.55, 0, 0.1 + 0.2 * _r[7])], "rodilla_der": [Vector3(-1.7, 0, 0), Vector3(-dobla * 1.25, 0, 0)],
			"hombro_izq": [Vector3(0.9, 0, -0.2), Vector3(-0.1, 0, -0.35 - 0.9 * _r[8])], "hombro_der": [Vector3(0.7, 0, 0.25), Vector3(-0.1, 0, 0.3 + 0.9 * _r[9])],
			"codo_izq": [Vector3(0.5, 0, 0), Vector3(0.12, 0, 0)], "codo_der": [Vector3(0.6, 0, 0), Vector3(0.35 * _r[6], 0, 0)]}
	else:
		var shin := -maxf(PI / 2.0 - _a, 0.0)  # de rodillas: la pierna sigue apoyada mientras el cuerpo se vence
		var arriba: float = 3.0 + 0.2 * _r[8]
		p = {"tronco": [Vector3(-0.3, 0, 0), Vector3(0.03, 0, 0)], "cabeza": [Vector3(-0.6, 0, 0), Vector3(0.12, 0.95 if _r[5] < 0.5 else -0.95, 0)],
			"muslo_izq": [Vector3(0.1, 0, -0.06), Vector3(0.0, 0, -0.1 - 0.12 * _r[6])], "rodilla_izq": [Vector3(shin, 0, 0), Vector3(-0.06, 0, 0)],
			"muslo_der": [Vector3(0.0, 0, 0.06), Vector3(0.0, 0, 0.1 + 0.2 * _r[7])], "rodilla_der": [Vector3(shin, 0, 0), Vector3(-0.3 * _r[4], 0, 0)],
			"hombro_izq": [Vector3(0.7, 0, -0.15), Vector3(arriba, 0, -0.4)], "hombro_der": [Vector3(0.5, 0, 0.2), Vector3(-0.05, 0, 0.25 + 0.5 * _r[9])],
			"codo_izq": [Vector3(0.5, 0, 0), Vector3(0.08, 0, 0)], "codo_der": [Vector3(0.6, 0, 0), Vector3(0.02, 0, 0)]}
	for k in p:
		if not _giros0.has(k) or not is_instance_valid(rig[k]):
			continue
		var g: Vector3 = (p[k][0] as Vector3).lerp(p[k][1], w)
		if k.begins_with("hombro") or k == "cabeza":
			g.x += flojo * lado
		var n: Node3D = rig[k]
		var esc := n.scale
		n.quaternion = (_giros0[k] as Quaternion).slerp(Quaternion.from_euler(g), ya)
		n.scale = esc


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if _cae:
		_caer(delta)
	var quietos := true
	for x in _mios:
		if is_instance_valid(x["nodo"]) and not x["quieto"]:
			_mover_trozo(x, delta)
			quietos = false
	if not _cae and quietos:
		set_process(false)


# ---------------------------------------------------------------- darle en el suelo

func _nodo(hueso: String) -> Node3D:
	return rig[ArmazonPersonaje.CLAVES[hueso]]


## Los trozos de cuerpo a los que se les puede dar: [hueso ("" = el tronco), punta, punta, radio].
func _tramos() -> Array:
	var l := [["", rig["cadera"].global_position, rig["cabeza"].global_position, 0.2]]
	for h in PARTES:
		if _quitados.has(h):
			continue
		var n := _nodo(h)
		var hasta: String = PARTES[h][0]
		l.append([h, n.global_position, _nodo(hasta).global_position if hasta != "" else n.global_transform * (PUNTAS[h] as Vector3), PARTES[h][1]])
	return l


## Dónde le da una bala: {} o {"d", "punto", "hueso"}.
func toca(desde: Vector3, dir: Vector3, hasta: float) -> Dictionary:
	var pie := modelo.global_position - desde
	var cerca := clampf(pie.dot(dir), 0.0, hasta)
	if (desde + dir * cerca).distance_squared_to(modelo.global_position) > 9.0:
		return {}
	var mejor := {}
	var nota := 1.15
	for s in _tramos():
		var pares := Geometry3D.get_closest_points_between_segments(desde, desde + dir * (hasta + 0.25), s[1], s[2])
		var n: float = pares[0].distance_to(pares[1]) / float(s[3])
		if n < nota:
			nota = n
			mejor = {"d": desde.distance_to(pares[0]), "punto": pares[1], "hueso": s[0]}
	return mejor


## Un golpe de arma de mano hacia el suelo: le da a la parte más cercana. true si alcanzó a alguno.
static func golpear_cerca(arbol: SceneTree, desde: Vector3, delante: Vector3, alcance: float, dano: float) -> bool:
	var punto := desde + delante * minf(alcance * 0.6, 1.0) + Vector3(0, 0.15, 0)
	var quien: Node3D = null
	var hueso := ""
	var mejor := 0.75
	for c in arbol.get_nodes_in_group(GRUPO):
		if c.modelo.global_position.distance_squared_to(desde) > 12.0:
			continue
		for s in c._tramos():
			var d: float = Geometry3D.get_closest_point_to_segment(punto, s[1], s[2]).distance_to(punto) + (0.12 if s[0] == "" else 0.0)
			if d < mejor:
				mejor = d
				quien = c
				hueso = s[0]
	if quien == null:
		return false
	quien.golpe(hueso, dano, delante)
	return true


func golpe(hueso: String, dano: float, hacia: Vector3) -> void:
	var donde: Vector3 = (_nodo(hueso) if hueso != "" else rig["tronco"]).global_position
	var ef := EfectosFisica.de(self)
	if ef:
		ef.sangre(donde, hacia + Vector3.UP * 0.6, 0.6)
	if hueso == "" or _quitados.has(hueso):
		return
	_danos[hueso] = float(_danos.get(hueso, 0.0)) + dano
	if _danos[hueso] >= AGUANTA:
		cortar(hueso, hacia)
		Red.extra.botin.cortado(self, hueso, hacia)


## Le arranca esa parte (y lo que cuelga de ella). quieto = sin que salte (al cargar la partida).
func cortar(hueso: String, hacia: Vector3, quieto := false) -> void:
	if not cortable or not PARTES.has(hueso) or _quitados.has(hueso):
		return
	var cadena := [hueso]
	for h in ArmazonPersonaje.HUESOS:
		if ArmazonPersonaje.PADRES[h] in cadena and not _quitados.has(h):
			cadena.append(h)
	var n := _nodo(hueso)
	var p: PersonajeBarato = rig["personaje"]
	var marco := n.global_transform
	var trozo := Node3D.new()
	add_child(trozo)
	trozo.global_transform = Transform3D(Basis(), marco.origin)
	var dentro := Node3D.new()
	trozo.add_child(dentro)
	dentro.global_transform = marco
	# El esqueleto del trozo: sus huesos donde estaban y los demás encogidos en el corte
	var esq := Skeleton3D.new()
	for h in ArmazonPersonaje.HUESOS:
		var i := esq.add_bone(h)
		esq.set_bone_rest(i, Transform3D(Basis(), p.cuerpo.art[h]))
		esq.set_bone_pose(i, marco.affine_inverse() * _nodo(h).global_transform if h in cadena else Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO))
	dentro.add_child(esq)
	for m in p.esqueleto.get_children():
		if m is MeshInstance3D and (m == p.malla or (hueso == "Cabeza" and m.name != "Espalda")):
			_copia(m, esq)
	# Lo que llevaba colgado ahí (ojos, brotes, vendas) se va con el trozo
	for h in cadena:
		_quitados[h] = true
		var sitio := Node3D.new()
		dentro.add_child(sitio)
		sitio.global_transform = _nodo(h).global_transform
		for hijo in _nodo(h).get_children():
			if hijo is Node3D and not hijo in rig.values() or hijo is GeometryInstance3D:
				hijo.reparent(sitio, false)
	var radio: float = PARTES[hueso][2]
	_tapa(dentro, Vector3.ZERO, radio)
	_tapa(n.get_parent(), n.position, radio)
	n.scale = Vector3.ONE * 0.001
	cortes.append(hueso)
	ficha["cortes"] = cortes
	var punta: Vector3 = PUNTAS.get(hueso, Vector3(0, -0.4, 0))
	var x := {"nodo": trozo, "quieto": false, "eje": punta.normalized(), "dentro": dentro, "alto": 0.12 if hueso == "Cabeza" else 0.075,
		"vel": Vector3(hacia.x, 0, hacia.z).limit_length(1.0) * randf_range(0.9, 1.9) + Vector3(randf_range(-0.5, 0.5), randf_range(1.6, 2.6), randf_range(-0.5, 0.5)),
		"giro": Vector3(randf_range(-6, 6), randf_range(-5, 5), randf_range(-6, 6)), "redondo": hueso == "Cabeza", "toco": false}
	var vh := Vector3(x["vel"].x, 0, x["vel"].z)
	var rayo := PhysicsRayQueryParameters3D.create(marco.origin + Vector3(0, 0.15, 0), marco.origin + Vector3(0, 0.15, 0) + vh, 1)
	if not get_world_3d().direct_space_state.intersect_ray(rayo).is_empty():
		x["vel"] = Vector3(0, x["vel"].y, 0)  # contra una pared: cae ahí mismo
	_mios.append(x)
	trozos.append(trozo)
	trozos = trozos.filter(func(q): return is_instance_valid(q))
	while trozos.size() > MAX_TROZOS:
		trozos.pop_front().queue_free()
	_charco(marco.origin, radio)
	if quieto:
		x["vel"] = Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6))
	else:
		var ef := EfectosFisica.de(self)
		if ef:
			ef.sangre(marco.origin, hacia + Vector3.UP, 1.0)
			ef.sonar("cuerpo_golpe", marco.origin, 0.5, randf_range(1.25, 1.45))
	set_process(true)


func _copia(m: MeshInstance3D, esq: Skeleton3D) -> void:
	var c := MeshInstance3D.new()
	c.mesh = m.mesh
	c.skin = m.skin
	c.layers = m.layers
	for i in m.get_surface_override_material_count():
		c.set_surface_override_material(i, m.get_surface_override_material(i))
	esq.add_child(c)
	c.skeleton = NodePath("..")
	for v in VALORES:
		var valor = m.get_instance_shader_parameter(v)
		if valor != null:
			c.set_instance_shader_parameter(v, valor)


func _mover_trozo(x: Dictionary, delta: float) -> void:
	var n: Node3D = x["nodo"]
	var v: Vector3 = x["vel"]
	v.y -= 14.0 * delta
	n.global_position += v * delta
	var suelo: float = MundoVivo.altura(n.global_position) + x["alto"]
	if n.global_position.y <= suelo:
		n.global_position.y = suelo
		x["toco"] = true
		v.y = -v.y * 0.25 if v.y < -1.6 else 0.0
	if not x["toco"]:
		var g: Vector3 = x["giro"]
		n.global_basis = Basis(g.normalized(), g.length() * delta) * n.global_basis
	else:
		var antes := Vector3(v.x, 0, v.z)
		var h := antes.move_toward(Vector3.ZERO, (2.2 if x["redondo"] else 6.0) * delta)
		v = Vector3(h.x, v.y, h.z)
		if x["redondo"]:  # la cabeza rueda
			if h.length() > 0.02:
				n.global_basis = Basis(Vector3.UP.cross(h).normalized(), h.length() * delta / 0.12) * n.global_basis
		else:  # brazos y piernas se acuestan
			var eje: Vector3 = ((x["dentro"] as Node3D).global_basis * (x["eje"] as Vector3)).normalized()
			var plano := Vector3(eje.x, 0, eje.z)
			plano = plano.normalized() if plano.length() > 0.05 else Vector3.RIGHT
			var falta := eje.angle_to(plano)
			if falta > 0.01:
				n.global_basis = Basis(eje.cross(plano).normalized(), minf(falta, 7.0 * delta)) * n.global_basis
			elif h.length() < 0.02 and v.y == 0.0:
				x["quieto"] = true
		if x["redondo"] and h.length() < 0.02 and v.y == 0.0:
			x["quieto"] = true
	x["vel"] = v


static func _carne() -> StandardMaterial3D:
	if _esfera == null:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.16, 0.012, 0.012)
		m.roughness = 0.8
		_esfera = SphereMesh.new()
		_esfera.radius = 1.0
		_esfera.height = 2.0
		_esfera.radial_segments = 12
		_esfera.rings = 6
		_esfera.material = m
	return _esfera.material


func _tapa(padre: Node3D, donde: Vector3, radio: float) -> void:
	_carne()
	var m := MeshInstance3D.new()
	m.mesh = _esfera
	m.layers = rig["personaje"].malla.layers
	m.scale = Vector3(radio * 0.8, radio * 0.35, radio * 0.8)
	m.position = donde
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(m)


static func _preparar_disco() -> void:
	if _disco != null:
		return
	var t := GradientTexture2D.new()
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.98, 0.5)
	t.width = 64
	t.height = 64
	t.gradient = Gradient.new()
	t.gradient.offsets = PackedFloat32Array([0.0, 0.72, 1.0])
	t.gradient.colors = PackedColorArray([Color(0.2, 0.012, 0.012, 0.92), Color(0.2, 0.012, 0.012, 0.85), Color(0.2, 0.012, 0.012, 0.0)])
	var m := StandardMaterial3D.new()
	m.albedo_texture = t
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.2
	_disco = PlaneMesh.new()
	_disco.size = Vector2.ONE
	_disco.material = m


## (al cargar el mundo) Las mallas y materiales compartidos, para no crearlos en mitad de una pelea.
static func precargar() -> void:
	_carne()
	_preparar_disco()


func _charco(donde: Vector3, radio: float) -> void:
	_preparar_disco()
	var m := MeshInstance3D.new()
	m.mesh = _disco
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	var n: Vector3 = MundoVivo.normal(donde)
	var giro := Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, randf() * TAU)
	m.global_transform = Transform3D(giro, Vector3(donde.x, MundoVivo.altura(donde), donde.z) + n * 0.035)
	var ancho := radio * randf_range(6.5, 9.0)
	m.scale = Vector3.ONE * 0.1
	m.create_tween().tween_property(m, "scale", Vector3(ancho, 1.0, ancho * 0.8), 2.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
