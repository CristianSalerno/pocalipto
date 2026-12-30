extends Node3D
## MAR (MS-09): el puerto, los puentes y muelles del río, los barcos amarrados, el borde del mundo,
## nadar, pescar y la vida del agua. Dónde está cada cosa lo decide scripts/3d/mar/costa.gd (cuentas);
## las piezas están en scripts/3d/mar/. Se apaga con Fisica "mar" (al empezar la partida).

const Piezas = preload("res://scripts/3d/mar/piezas_mar.gd")
const Puerto = preload("res://scripts/3d/mar/puerto.gd")
const Puentes = preload("res://scripts/3d/mar/puentes_mar.gd")
const Muelles = preload("res://scripts/3d/mar/muelles_rio.gd")
const Borde = preload("res://scripts/3d/mar/borde.gd")
const Vida = preload("res://scripts/3d/mar/vida_mar.gd")
const Lampara = preload("res://scripts/3d/mar/lampara.gd")
const Horizonte = preload("res://scripts/3d/mar/horizonte.gd")
const Nado = preload("res://scripts/3d/mar/nado.gd")
const Pesca = preload("res://scripts/3d/mar/pesca.gd")

var mundo: Node3D
var costa: RefCounted
var puerto: Node3D
var pesca: Node3D
var _grua: Node3D  # (también la usa scripts/red/red_mundo.gd)


func poner_lugares() -> void:
	costa = mundo.mundo_grande.costa if mundo.mundo_grande else null
	MundoVivo.mar = costa
	if costa == null:
		return
	var puentes := Puentes.new()
	add_child(puentes)
	puentes.levantar(costa)
	var rio := Muelles.new()
	rio.costa = costa
	rio.relieve = mundo.mundo_grande.relieve
	add_child(rio)
	rio.levantar()
	puerto = Puerto.new()
	puerto.relieve = mundo.mundo_grande.relieve
	puerto.costa = costa
	add_child(puerto)
	puerto.levantar()
	_grua = puerto.find_children("*", "Node3D", false, false).filter(func(n): return n.has_method("vaciar"))[0]
	_carteles()


func empezar(nueva: bool) -> void:
	if costa == null:
		return
	var nado := Nado.new()
	nado.mundo = mundo
	mundo.jugador.add_child(nado)
	var borde := Borde.new()
	borde.mundo = mundo
	borde.costa = costa
	add_child(borde)
	var vida := Vida.new()
	vida.mundo = mundo
	vida.costa = costa
	vida.posaderos = _posaderos()
	add_child(vida)
	var lejos := Horizonte.new()
	lejos.mundo = mundo
	lejos.costa = costa
	add_child(lejos)
	pesca = Pesca.new()
	pesca.mundo = mundo
	add_child(pesca)
	mundo.luna.rotation_degrees.y = 192.0  # la luna, del lado del mar: su camino se ve en el agua
	_barcos()
	if nueva and mundo.has_method("crear_enemigo"):
		for q in [Vector2(-10, 4), Vector2(28, -30), Vector2(48, 12), Vector2(-24, 20), Vector2(70, 2)]:
			mundo.crear_enemigo(puerto.p(q.x, q.y))
		mundo._crear_objeto("cana", puerto.p(29.2, -57.0), 1)


func guardar() -> Dictionary:
	return {"grua": _grua.usada} if costa else {}


func cargar(d: Dictionary) -> void:
	if costa and d.get("grua", false):
		_grua.vaciar()


func usar_objeto(tipo: String, _datos: Dictionary) -> bool:
	if tipo == "cana":
		if pesca:
			pesca.lanzar()
		else:
			mundo.mostrar_mensaje("There is no sea in this world.", 2.0)
	return false  # la caña no se gasta


## Prado llano junto al mar, lejos del inicio, que nadie más ocupa: ahí irá la central en ruinas (MS-10).
## Mide 260 x 200 m (costa.zona_planta). Vector3.INF si no hay mar.
func sitio_planta() -> Vector3:
	if costa == null:
		return Vector3.INF
	var c: Vector2 = costa.zona_planta.get_center()
	return Vector3(c.x, MundoVivo.altura(Vector3(c.x, 0, c.y)), c.y)


# ---------------------------------------------------------------- lo que hay amarrado

func _barcos() -> void:
	var y: float = mundo.mundo_grande.agua_y()
	var lista := [["lancha_puerto", "lancha", puerto.p(31.45, -36, y), 0.0], ["bote_puerto", "bote", puerto.p(25.05, -50, y), 0.03]]
	for t: Dictionary in costa.tableros:
		var r: Rect2 = t["r"]
		var c := r.get_center()
		match String(t.get("nombre", "")):
			"playa":
				lista.append(["cisne_playa", "cisne", Vector3(r.end.x + 1.5, y, r.position.y + 6.0), 0.2])
			"barrio":
				lista.append(["lancha_barrio", "lancha", Vector3(r.position.x + 1.2, y, r.position.y - 1.55), PI / 2.0])
			"canal_oeste":
				lista.append(["bote_canal_oeste", "bote", Vector3(c.x, y, r.position.y - 1.6), PI / 2.0])
			"canal_este":
				lista.append(["lancha_canal_este", "lancha", Vector3(c.x, y, r.end.y + 1.6), PI / 2.0])
			"ria":
				lista.append(["bote_ria", "bote", Vector3(r.position.x + 3.0, y, r.position.y - 1.6), PI / 2.0])
			"pescadores":
				lista.append(["bote_pescadores", "bote", Vector3(c.x - 3.0, y, r.position.y - 1.6), PI / 2.0])
	for q in lista:
		if mundo.vehiculo_llamado(q[0]) != null:
			continue
		var v: Node3D = mundo._vehiculo_vacio(q[1], hash(q[0]) + mundo.semilla_mapa, q[2], q[3], q[0])
		mundo.add_child(v)
		v.empezar_en_la_calle({"estado": "sano", "salud": 0.95, "faltan": [], "energia": 0.6, "roto": 0.08})
		v.reset_physics_interpolation()
		Red.vehiculo_creado(v)


func _posaderos() -> Array[Vector3]:
	var l: Array[Vector3] = []
	for q in [[-36, -13.2, 1.62], [-12, -13.2, 1.62], [20, -13.2, 1.62], [52, -13.2, 1.62], [76, -13.2, 1.62], [27, -63.5, 1.0], [19, -64.5, 1.0], [38, -65, 1.0],
			[44, 14, 7.95], [48, 14, 7.95], [55, 14, 7.95], [-27, 10, 6.2], [-25, 10.4, 6.2], [-19.6, 10, 3.6], [-27, 17, 3.6], [6, -8, 1.0], [8, -6.5, 1.0], [9, -8.4, 1.0],
			[-60, 8, 0.0], [-64, 10, 0.0], [-70, 6, 0.0], [66, 18, 3.6]]:
		var p: Vector3 = puerto.p(q[0], q[1], q[2])
		if q[2] == 0.0:
			p.y = MundoVivo.altura(p)
		l.append(p)
	return l


func _carteles() -> void:
	# El de la playa, mirando a quien llega por la orilla
	for t: Dictionary in costa.tableros:
		if t.get("nombre", "") == "playa":
			var p := Vector3(t["r"].end.x + 3.0, 0, t["r"].end.y + 2.0)
			p.y = MundoVivo.altura(p)
			Piezas.poner(self, "cartel_playa", p, 0.2, 200.0)
			var f := Vector3(t["r"].position.x - 3.5, 0, t["r"].end.y - 1.0)
			Lampara.farola(self, Vector3(f.x, MundoVivo.altura(f), f.z))
	var q: Vector3 = puerto.p(-8, 24)
	Piezas.poner(self, "cartel_playa", q, 0.35, 200.0)


func _exit_tree() -> void:
	MundoVivo.mar = null
