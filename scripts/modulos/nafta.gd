extends Node3D
## CHARCOS DE NAFTA (VH-08). Los dejan los vehículos con pérdida (vehiculos/averias_vehiculo.gd) y se prenden
## con cualquier fuego cerca: botellas, disparos, explosiones, fogatas y vehículos ardiendo. El fuego corre
## de charco en charco hasta el vehículo que gotea.
## Los nodos se crean al cargar y se reutilizan. El fuego es el charco de llamas de las botellas incendiarias.
## En línea cada computadora dibuja sus charcos; solo el anfitrión decide si se prenden.

const Averias := preload("res://scripts/3d/vehiculos/averias_vehiculo.gd")
const CUANTOS := 40
const RADIO_MAX := 1.3
const DURA := 900.0        # segundos hasta que se evapora
const CORRE_CADA := 0.22   # segundos que tarda el fuego en saltar al charco de al lado
const MIRA_CADA := 0.5
const LLAMITAS := 16       # fuegos chicos para las gotas del rastro (los charcos grandes usan el de las botellas)
const CHICO := 0.45        # hasta este radio es una gota
const LLAMITA_DURA := 7.0

var mundo: Node3D
var charcos: Array[Dictionary] = []   # {nodo, radio, queda}; queda <= 0 = libre
var _corre: Array[Dictionary] = []    # fuego en camino: {pos, falta}
var _llamitas: Array[Dictionary] = [] # {nodo, queda, toca}
var _mira := 0.0
var _formas: Array[Mesh] = []


func _ready() -> void:
	var escena: Node = (load("res://assets/vehiculos/averias/charco_nafta.glb") as PackedScene).instantiate()
	for mi in escena.find_children("*", "MeshInstance3D", true, false):
		_formas.append(mi.mesh)
	escena.free()
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/charco_nafta.gdshader")
	for i in CUANTOS:
		var m := MeshInstance3D.new()
		m.name = "Charco%d" % i
		m.mesh = _formas[i % _formas.size()]
		m.material_override = material
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visibility_range_end = 60.0
		m.visible = false
		add_child(m)
		charcos.append({"nodo": m, "radio": 0.0, "queda": 0.0})


## (Aquí y no en _ready: hace falta el arsenal, que llega después.)
func empezar(_nueva: bool) -> void:
	# El fuego de siempre, pero que se funde con el suelo en vez de cortarse en una línea recta
	var malla: QuadMesh = null
	for i in LLAMITAS:
		var f: CPUParticles3D = mundo.arsenal.botellas._llama(12, 0.6, Vector3(0.22, 0.03, 0.22), 0.2, 0.48)
		if malla == null:
			malla = f.mesh.duplicate()
			malla.material = malla.material.duplicate()
			malla.material.proximity_fade_enabled = true
			malla.material.proximity_fade_distance = 0.2
		f.mesh = malla
		f.visibility_range_end = 80.0
		add_child(f)
		_llamitas.append({"nodo": f, "queda": 0.0, "toca": 0.0})


func hay() -> int:
	return charcos.filter(func(c): return c["queda"] > 0.0).size()


func _cercano(pos: Vector3, radio: float) -> Dictionary:
	var mejor := {}
	var d_mejor := radio
	for c in charcos:
		if c["queda"] <= 0.0:
			continue
		var d: float = c["nodo"].position.distance_to(pos)
		if d < d_mejor:
			d_mejor = d
			mejor = c
	return mejor


## Un charco nuevo aquí (o más nafta en el que ya hay).
func poner(pos: Vector3, radio: float, queda := DURA) -> void:
	var donde := Vector3(pos.x, MundoVivo.altura(pos), pos.z)
	var c := _cercano(donde, 0.5)
	if c.is_empty():
		c = charcos[0]
		for otro in charcos:
			if otro["queda"] < c["queda"]:
				c = otro
		c["radio"] = 0.0
		var n: Vector3 = MundoVivo.normal(donde)
		var giro := randf() * TAU
		var x := Vector3(cos(giro), 0.0, sin(giro)).slide(n).normalized()
		c["nodo"].transform = Transform3D(Basis(x, n, x.cross(n)).orthonormalized(), donde + n * 0.012)
	c["queda"] = queda
	c["radio"] = clampf(maxf(c["radio"], radio), 0.1, RADIO_MAX)
	_ver(c)


## Sigue goteando en el mismo sitio.
func crecer(pos: Vector3, cuanto: float) -> void:
	var c := _cercano(Vector3(pos.x, MundoVivo.altura(pos), pos.z), CADA_JUNTO)
	if c.is_empty():
		poner(pos, 0.25)
		return
	c["radio"] = minf(RADIO_MAX, c["radio"] + cuanto)
	c["queda"] = DURA
	_ver(c)


const CADA_JUNTO := 1.5


func _ver(c: Dictionary) -> void:
	var n: MeshInstance3D = c["nodo"]
	n.visible = c["queda"] > 0.0
	var seco := clampf(c["queda"] / 60.0, 0.3, 1.0)
	n.scale = Vector3(c["radio"] * seco, 1.0, c["radio"] * seco)


## Las llamas de un charco que se prende: una llamita si es una gota, el fuego entero de las botellas si es grande.
func _llamas(pos: Vector3, radio: float) -> void:
	if radio > CHICO:
		mundo.arsenal.botellas.incendiar(pos)
		return
	var l: Dictionary = _llamitas[0]
	for otra in _llamitas:
		if otra["queda"] < l["queda"]:
			l = otra
	l["queda"] = LLAMITA_DURA
	l["toca"] = 0.0
	l["nodo"].position = pos + Vector3.UP * 0.2  # más abajo el suelo corta las llamas
	l["nodo"].emitting = true


func _arden_llamitas(delta: float) -> void:
	for l in _llamitas:
		if l["queda"] <= 0.0:
			continue
		l["queda"] -= delta
		if l["queda"] <= 0.0:
			l["nodo"].emitting = false
			continue
		l["toca"] -= delta
		if l["toca"] > 0.0:
			continue
		l["toca"] = 0.4
		var pos: Vector3 = l["nodo"].position
		for e in mundo.arsenal.botellas._blancos():
			if e.global_position.distance_to(pos) < 0.8:
				mundo.arsenal.botellas.prender(e)
		if mundo.coche_actual == null and mundo.jugador.global_position.distance_to(pos) < 0.7:
			mundo.jugador_herido(2.5, pos, "fuego")


func _process(delta: float) -> void:
	_arden_llamitas(delta)
	for f in _corre.duplicate():
		f["falta"] -= delta
		if f["falta"] <= 0.0:
			_corre.erase(f)
			prender_cerca(f["pos"], f["radio"])
	_mira -= delta
	if _mira > 0.0:
		return
	_mira = MIRA_CADA
	var alguno := false
	for c in charcos:
		if c["queda"] > 0.0:
			c["queda"] -= MIRA_CADA
			_ver(c)
			alguno = true
	_charcos_de_antes()
	if alguno and not Red.es_cliente():
		_fuego_cerca()


## Los abandonados que pierden ya tienen su charco debajo cuando llegas.
func _charcos_de_antes() -> void:
	for v in get_tree().get_nodes_in_group("vehiculos"):
		if v.extra.get("fuga", false) and not v.explotado and not v.has_meta("charco_puesto") and Fisica.on("fuga") \
				and v.energia > 0.0 and v.global_position.distance_squared_to(mundo.jugador.global_position) < 2000.0:
			v.set_meta("charco_puesto", true)
			poner(Averias.gotera(v), 0.75)


func _fuego_cerca() -> void:
	for grupo in ["fogatas", "fuegos"]:
		for f in get_tree().get_nodes_in_group(grupo):
			if f is Node3D and (f.arde() if f.has_method("arde") else f.get("encendida") == true):
				prender_cerca(f.global_position, 0.8)
	for v in get_tree().get_nodes_in_group("vehiculos"):
		if v.ardiendo:
			prender_cerca(v.global_position, v.medio_largo + 0.3)


## Hay fuego en `pos`: prende los charcos que toque (a `margen` metros de su borde). true = prendió.
func prender_cerca(pos: Vector3, margen: float) -> bool:
	if Red.es_cliente():
		return false
	var prendio := false
	for c in charcos:
		if c["queda"] <= 0.0:
			continue
		var p: Vector3 = c["nodo"].position
		if absf(p.y - pos.y) < 1.6 and Vector2(p.x - pos.x, p.z - pos.z).length() < margen + c["radio"]:
			_prender(c)
			prendio = true
	return prendio


func _prender(c: Dictionary) -> void:
	var pos: Vector3 = c["nodo"].position
	var radio: float = c["radio"]
	c["queda"] = 0.0
	_ver(c)
	_llamas(pos, radio)
	sonar(pos)
	Red.extra.botella_rota(pos)
	_corre.append({"pos": pos, "radio": radio + 1.3, "falta": CORRE_CADA})
	for v in get_tree().get_nodes_in_group("vehiculos"):
		if v.extra.get("fuga", false) and not v.explotado and not v.ardiendo and v.energia > 0.0 \
				and Averias.gotera(v).distance_to(pos) < radio + 0.8:
			v.encender_fuego(true)


func sonar(pos: Vector3) -> void:
	mundo.disparos.efectos.sonar("nafta_prende", pos, 1.6, randf_range(0.93, 1.07))
	if not Red.es_cliente():
		mundo.energia_mundo.ruido(pos, 14.0)


## (Quien se une) el anfitrión dice que hay fuego aquí: si era un charco, se gasta. true = lo era.
func gastar(pos: Vector3) -> bool:
	var c := _cercano(pos, 1.6)
	if c.is_empty():
		return false
	c["queda"] = 0.0
	_ver(c)
	_llamas(pos, c["radio"])
	return true


func guardar() -> Dictionary:
	var lista: Array = []
	for c in charcos:
		if c["queda"] > 0.0:
			lista.append([c["nodo"].position, c["radio"], c["queda"]])
	return {"charcos": lista}


func cargar(d: Dictionary) -> void:
	for f in d.get("charcos", []):
		poner(f[0], f[1], f[2])
