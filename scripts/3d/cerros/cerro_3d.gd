extends Node3D
## LO QUE SE VE de un cerro (la ladera la dibuja el propio campo). La raíz está en el centro del cerro y
## girada para que +Z mire a la carretera: un punto local (u, v) del cerro es Vector3(-u, altura, v).
## La cima y las casetas se crean al cargar; la calle y la mina, cuando el jugador se acerca (en otro hilo).

const Atrezo = preload("res://scripts/3d/atrezo.gd")
const Obra = preload("res://scripts/3d/cerros/obra.gd")
const Piezas = preload("res://scripts/3d/cerros/piezas_cerro.gd")
const Camino = preload("res://scripts/3d/cerros/camino_cerro.gd")
const Mina = preload("res://scripts/3d/cerros/mina.gd")
const Hilos = preload("res://scripts/hilos.gd")
const ANTES := 340.0  # metros más allá del pie a los que se prepara la calle y la mina

var mundo: Node3D
var cerro: RefCounted
var y0 := 0.0  # suelo de la cima
var fuera: Node3D  # todo menos la mina (se esconde al entrar en ella)
var mina: Node3D
var casetas: Array = []
var focos: Array = []
var ver_lejos := false  # (solo para las fotos de prueba)
var _tarea := -1
var _datos := {}
var _tarea_lejos := -1
var _lejos: Array = []
var _malla_lejos := []
var _obras := []
var _mat_lejos: ShaderMaterial
var _techo_escondido := -1
var _t := 0.0


func construir(p_mundo: Node3D, p_cerro: RefCounted) -> void:
	mundo = p_mundo
	cerro = p_cerro
	transform = Transform3D(Basis(Vector3(-cerro.lado.x, 0, -cerro.lado.y), Vector3.UP, Vector3(cerro.frente.x, 0, cerro.frente.y)), Vector3(cerro.centro.x, 0, cerro.centro.y))
	fuera = Node3D.new()
	fuera.name = "Fuera"
	add_child(fuera)
	y0 = _suelo(Vector2.ZERO)
	_cima()
	_subida()
	_tarea_lejos = WorkerThreadPool.add_task(_calcular_lejos)


func _suelo(p: Vector2) -> float:
	var m: Vector2 = cerro.a_mundo(p)
	return mundo.mundo_grande.relieve.pisable(m.x, m.y)


static func en(p: Vector2, h: float) -> Vector3:
	return Vector3(-p.x, h, p.y)


# ---------------------------------------------------------------- la cima

func _cima() -> void:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = hash("cima_%d" % cerro.semilla)
	# Por dónde entra la calle: el último cruce con la línea de las letras
	var hueco := 0.0
	for i in range(cerro.camino.size() - 1, 0, -1):
		if cerro.camino[i].y < 24.0 and cerro.camino[i - 1].y >= 24.0:
			hueco = -cerro.camino[i].x
			break
	var s := signf(hueco)  # (en la raíz: a qué lado queda la calle)
	var letras := Obra.new()
	Piezas.cartel_del_pueblo(letras, cerro.nombre, y0, 24.0, hueco, rnd)
	letras.terminar(fuera)
	_obras.append(letras)
	var o := Obra.new()
	var centro := Vector3(-s * 3.0, y0, -13.0)
	match cerro.tipo:
		"radio":
			Piezas.torre_radio(o, centro, 42.0 * rnd.randf_range(0.9, 1.15))
		"observatorio":
			Piezas.observatorio(o, centro)
			Piezas.torre_radio(o, Vector3(s * 14.0, y0, -22.0), 20.0)
		"monumento":
			Piezas.monumento(o, centro)
			Piezas.torre_radio(o, Vector3(s * 15.0, y0, -22.0), 18.0)
	Piezas.pararrayos(o, Vector3(-s * 25.0, y0, -20.0), 14.0)
	Piezas.pararrayos(o, Vector3(s * 26.0, y0, -13.0), 12.0)
	Piezas.pararrayos(o, Vector3(-s * 30.0, y0, 12.0), 15.0)
	Piezas.tanque_agua(o, Vector3(-s * 22.0, y0, -8.0))
	Piezas.bandera(o, Vector3(-s * 6.0, y0, 14.0), 11.0)
	Piezas.valla(o, fuera, rnd.randi() % 12, 5.0, 2.6, Vector3(s * 28.0, y0, 2.0), s * 0.75, 1.0)
	Piezas.valla(o, fuera, rnd.randi() % 12, 5.0, 2.6, Vector3(-s * 28.5, y0, 3.0), -s * 0.75, 2.0)
	Piezas.barandilla(o, Vector3(-9, y0, -33.0), Vector3(9, y0, -33.0))
	for x in [-1.0, 1.0]:
		var b := Vector3(-s * 6.0 + x * 3.0, y0, 11.0)
		o.caja(Piezas.m("madera"), Vector3(2.0, 0.1, 0.5), b + Vector3(0, 0.5, 0), Vector3.ZERO, true)
		o.caja(Piezas.m("hormigon_osc"), Vector3(1.5, 0.5, 0.35), b + Vector3(0, 0.2, 0))
	o.terminar(fuera)
	_obras.append(o)
	var d := Obra.new()
	casetas.append(Piezas.caseta(d, fuera, Transform3D(Basis(Vector3.UP, s * 0.5), Vector3(-s * 14.0, y0 + 0.06, 6.0)), 5.2, 4.4, "yeso", "MINISTRY OF VIEWS", cerro.semilla))
	# Generador
	var g := Vector3(-s * 13.0, y0, -1.5)
	d.caja(Piezas.m("verde"), Vector3(2.4, 1.4, 1.2), g + Vector3(0, 0.8, 0), Vector3.ZERO, true)
	d.caja(Piezas.m("negro"), Vector3(0.8, 0.8, 0.05), g + Vector3(0.5, 0.85, 0.62))
	d.tubo(Piezas.m("oxido"), 0.08, 0.08, 1.0, g + Vector3(-0.8, 1.9, 0), Vector3.ZERO, 8)
	d.terminar(fuera, 260.0)
	Atrezo.barril(fuera, g + Vector3(2.2, 0, 0.2), cerro.semilla)
	# De noche, dos focos les dan a las letras
	for x in [-15.0, 15.0]:
		var f := SpotLight3D.new()
		f.position = Vector3(x, y0 + 0.6, 33.0)
		f.spot_range = 30.0
		f.spot_angle = 48.0
		f.light_color = Color(1.0, 0.9, 0.72)
		f.light_energy = 9.0
		f.visible = false
		fuera.add_child(f)
		f.basis = Basis.looking_at(Vector3(0, 8.4, -9.0))
		focos.append(f)


# ---------------------------------------------------------------- subiendo

func _subida() -> void:
	var o := Obra.new()
	var orden := [0, 1, 2, 3, 4, 5, 6]
	var rnd := RandomNumberGenerator.new()
	rnd.seed = hash("subida_%d" % cerro.semilla)
	for i in range(6, 0, -1):
		var j := rnd.randi() % (i + 1)
		var x: int = orden[i]
		orden[i] = orden[j]
		orden[j] = x
	var n := 0
	for ll in cerro.llanos:
		var h := _suelo(ll["p"])
		var mira := en(ll["mira"], 0.0)
		var t := Transform3D(Basis(Vector3.UP, atan2(mira.x, mira.z)), en(ll["p"], h))
		o.base = t
		var sitio := Node3D.new()
		sitio.transform = t
		fuera.add_child(sitio)
		match orden[n % 7]:
			0: Piezas.garita(o)
			1: Piezas.quiosco(o)
			2: casetas.append(Piezas.parada(o, fuera, t))
			3:
				Piezas.tanque_agua(o, Vector3(0, 0, -1), 5.0, 2.0)
				Atrezo.cajas(sitio, Vector3(3.4, 0, 0.5), cerro.semilla + n)
			4: Piezas.mirador(o, sitio, rnd.randi() % 12)
			5: Piezas.altar(o, sitio, rnd.randi() % 24)
			6:
				o.base = Transform3D.IDENTITY
				casetas.append(Piezas.caseta(o, fuera, t * Transform3D(Basis.IDENTITY, Vector3(0, 0.06, -0.6)), 4.8, 4.2, "madera", "ROOM FOR 11 FAMILIES", cerro.semilla + n))
		n += 1
	# Abajo, junto a la carretera: el letrero de la subida
	o.base = Transform3D(Basis.IDENTITY, en(Vector2(8.5, cerro.radio + 5.0), _suelo(Vector2(8.5, cerro.radio + 5.0))))
	for x in [-1.5, 1.5]:
		o.viga(Piezas.m("acero"), Vector3(x, -0.5, 0), Vector3(x, 3.4, 0), 0.12, true)
	o.caja(Piezas.m("rojo"), Vector3(4.2, 1.9, 0.1), Vector3(0, 2.6, 0.1))
	Piezas.rotulo(o, Piezas.m("blanco"), cerro.nombre, 0.6, Vector3(0, 3.0, 0.17), 0.0, 3.8)
	Piezas.rotulo(o, Piezas.m("blanco"), "SCENIC ROUTE · %d m UP" % roundi(cerro.alto), 0.28, Vector3(0, 2.4, 0.17), 0.0, 3.8)
	Piezas.rotulo(o, Piezas.m("oro"), "ELEVATOR: COMING IN 1975", 0.22, Vector3(0, 1.98, 0.17), 0.0, 3.8)
	Piezas.rotulo(o, Piezas.m("blanco"), cerro.nombre, 0.6, Vector3(0, 2.7, 0.03), PI, 3.8)
	o.terminar(fuera, 420.0)


# ---------------------------------------------------------------- casetas

func _en_local(p: Vector3) -> Vector3:
	return transform.affine_inverse() * p


## ¿Está este punto dentro de una caseta? (y = INF: da igual la altura)
func en_caseta(p: Vector3, solo_cerradas := false) -> bool:
	var i := _cual_caseta(p)
	return i >= 0 and not (solo_cerradas and casetas[i].has("abierta"))


func _cual_caseta(p: Vector3) -> int:
	var igual := p.y == INF
	var q := _en_local(Vector3(p.x, 0.0 if igual else p.y, p.z))
	for i in casetas.size():
		var c: Dictionary = casetas[i]
		var l: Vector3 = c["t"].affine_inverse() * q
		if absf(l.x) < c["x"] and absf(l.z) < c["z"] and (igual or absf(l.y) < 3.0):
			return i
	return -1


func techo_caseta(p: Vector3) -> float:
	var i := _cual_caseta(Vector3(p.x, INF, p.z))
	return casetas[i]["t"].origin.y + casetas[i]["alto"] if i >= 0 else -INF


# ---------------------------------------------------------------- cada poco

func mirar(j: Vector3, en_mina: bool) -> void:
	var d := Vector2(j.x - cerro.centro.x, j.z - cerro.centro.y).length()
	var arriba: bool = en_mina and not mundo.primera_persona and d < cerro.radio
	fuera.visible = not arriba
	if mina:
		mina.desde_arriba(arriba)
	if _tarea == -1 and _datos.is_empty() and mina == null and d < cerro.radio + ANTES:
		_tarea = WorkerThreadPool.add_task(_calcular, true, "cerro")  # (con prisa: si no, espera detrás de todas las parcelas)
	elif _tarea != -1 and WorkerThreadPool.is_task_completed(_tarea):
		WorkerThreadPool.wait_for_task_completion(_tarea)
		_tarea = -1
		Reparto.encargar(_montar_camino)
		Reparto.encargar(_montar_mina)
	if _tarea_lejos != -1 and WorkerThreadPool.is_task_completed(_tarea_lejos):
		WorkerThreadPool.wait_for_task_completion(_tarea_lejos)
		_tarea_lejos = -1
		_montar_lejos()
	var cual := -1 if mundo.primera_persona else _cual_caseta(j)
	if cual != _techo_escondido:
		if _techo_escondido >= 0:
			casetas[_techo_escondido]["techo"].visible = true
		if cual >= 0:
			casetas[cual]["techo"].visible = false
		_techo_escondido = cual
	var noche: bool = mundo.reloj.luz_del_dia() < 0.35 and d < 420.0
	for f in focos:
		f.visible = noche


func _process(_delta: float) -> void:
	var noche: float = 1.0 - mundo.reloj.luz_del_dia()
	var latido := smoothstep(0.2, 0.9, 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.0026))
	if cerro.numero == 0:  # (las pinturas son las mismas para todos: basta con que las mueva uno)
		Piezas.de_noche(noche, latido)
	if _mat_lejos and mundo.entorno:
		var ver: bool = mundo.primera_persona or ver_lejos
		for n in _lejos:
			n.visible = ver
		if ver:
			_mat_lejos.set_shader_parameter("noche", noche)
			_mat_lejos.set_shader_parameter("latido", latido)
			_mat_lejos.set_shader_parameter("fondo", mundo.entorno.background_color)
			_mat_lejos.set_shader_parameter("niebla", mundo.entorno.fog_density)


func _calcular() -> void:
	if Hilos.cerrando:
		return
	var d := {"camino": Camino.calcular(cerro, mundo.mundo_grande.relieve)}
	if not Hilos.cerrando:
		d["mina"] = Mina.calcular(cerro)
	_datos = d


func _montar_camino() -> void:
	if _datos.has("camino"):
		Camino.montar(fuera, _datos["camino"], Camino.material(mundo.mundo_grande._mat_carretera))


func _montar_mina() -> void:
	if _datos.has("mina"):
		mina = Node3D.new()
		mina.set_script(Mina)
		mina.name = "Mina"
		add_child(mina)
		mina.montar(mundo, cerro, _datos["mina"])


func poner_objetos() -> void:
	for c in casetas:
		if c.has("abierta"):
			continue
		var t: Transform3D = transform * c["t"]
		for x in [["l", 2, Vector3(1.2, 0.3, 0.3)], ["a", 1, Vector3(-0.6, 0.3, 0.9)], ["v", 1, Vector3(0.9, 0.3, 1.1)]]:
			mundo._crear_objeto(x[0], t * x[2], x[1])
	var alto := transform * Vector3(0, y0 + 0.1, -30.0)
	mundo._crear_objeto("k", alto, 1)
	mundo._crear_objeto("q", alto + Vector3(1.0, 0, 0), 1)
	Mina.poner_objetos(mundo, cerro)


# ---------------------------------------------------------------- de lejos (solo en primera persona)

func _calcular_lejos() -> void:
	var paso := 9.0
	var n := int(cerro.radio * 2.0 / paso) + 1
	var alturas := PackedFloat32Array()
	for j in n + 1:
		if Hilos.cerrando:
			return
		for i in n + 1:
			var m: Vector2 = cerro.a_mundo(Vector2(-(i - n * 0.5) * paso, (j - n * 0.5) * paso))
			alturas.append(cerro.altura(m.x, m.y))
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var ind := PackedInt32Array()
	for j in n + 1:
		for i in n + 1:
			var k := j * (n + 1) + i
			v.append(Vector3((i - n * 0.5) * paso, alturas[k] - 0.5, (j - n * 0.5) * paso))
			var dx := alturas[j * (n + 1) + mini(i + 1, n)] - alturas[j * (n + 1) + maxi(i - 1, 0)]
			var dz := alturas[mini(j + 1, n) * (n + 1) + i] - alturas[maxi(j - 1, 0) * (n + 1) + i]
			nn.append(Vector3(-dx, paso * 2.0, -dz).normalized())
			if i < n and j < n:
				ind.append_array([k, k + 1, k + n + 1, k + 1, k + n + 2, k + n + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_INDEX] = ind
	_malla_lejos = arr


func _montar_lejos() -> void:
	if _malla_lejos.is_empty():
		return
	_mat_lejos = ShaderMaterial.new()
	_mat_lejos.shader = load("res://shaders/cerro_lejos.gdshader")
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _malla_lejos)
	_poner_lejos(m, Color(0.3, 0.33, 0.24))
	for o in _obras:
		for x in o.sacar_mallas():
			var c := Color(0.5, 0.5, 0.5)
			if x[0] == Piezas.m("blanco"):
				c = Color(0.95, 0.94, 0.9)
			elif x[0] == Piezas.letrero():
				c = Color(1.0, 0.86, 0.62, 0.6)  # (alfa 0.6 = letras: de noche brillan)
			elif x[0] == Piezas.m("rojo") or x[0] == Piezas.m("bandera"):
				c = Color(0.7, 0.12, 0.08)
			elif x[0] == Piezas.baliza():
				c = Color(1.0, 0.1, 0.05, 0.0)  # (alfa 0 = baliza: brilla más)
			_poner_lejos(x[1], c)
	_obras.clear()


func _poner_lejos(m: Mesh, c: Color) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = _mat_lejos
	mi.set_instance_shader_parameter("tinte", c)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.extra_cull_margin = 16000.0  # (está más allá de lo que llega la cámara)
	mi.visible = false
	add_child(mi)
	_lejos.append(mi)


func _exit_tree() -> void:
	Hilos.cerrando = true
	for t in [_tarea, _tarea_lejos]:
		if t != -1:
			Hilos.esperar(t)
	_tarea = -1
	_tarea_lejos = -1
