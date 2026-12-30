extends Node3D
## PATIO DE PRUEBAS DE LOS VEHÍCULOS (menú principal > "Vehicle yard", o tools/patio_vehiculos.sh).
## Una explanada de asfalto con todos los vehículos, sin infectados, sin hambre y sin horas:
##   1. Dos filas con todos los de tierra, sanos y llenos.
##   2. Una fila de averiados: a cada uno le falta algo. Los repuestos están en el suelo, enfrente.
##   3. Surtidores, barriles y cargadores que nunca se acaban, con uno seco y dos descargados al lado.
##   4. Los barcos, en el lago más cercano (se va y se vuelve con un poste), con un tráiler con la lancha
##      arriba y una camioneta enganchada, listos para tirarla al agua.
## No es una partida: no se guarda, y morir aquí no borra la partida guardada.
## Para cambiar qué hay o dónde está, basta con tocar las listas de aquí abajo.

const DATOS = preload("res://datos/vehiculos.gd")
const Atrezo = preload("res://scripts/3d/atrezo.gd")
const Poste = preload("res://scripts/3d/poste_patio.gd")

const SEMILLA := 1234
const ANCHO := 120
const ALTO := 100
const INICIO := Vector2i(60, 36)
const BARCOS := ["bote", "lancha", "cisne"]
const FILAS := [12.0, 26.0]  # z de las dos filas de vehículos sanos
const HUECO := 2.6  # metros libres entre vehículo y vehículo (que quepan las puertas abiertas)
const HORA_DIA := 10.0
const HORA_NOCHE := 23.0

## Los averiados: [modelo, x, z, estado, lo que pone el cartel]
const AVERIADOS := [
	["lata", 14.0, 48.0, {"faltan": ["bateria"]}, "no battery"],
	["patrullero", 22.0, 48.0, {"faltan": ["rueda"]}, "missing a wheel"],
	["camioneta", 30.0, 48.0, {"faltan": ["motor"]}, "missing an engine part"],
	["rural", 38.0, 48.0, {"faltan": ["radiador"]}, "no radiator"],
	["tractor", 46.0, 48.0, {"faltan": ["bateria", "motor"]}, "no battery, no engine part"],
	["lata_cargada", 54.0, 48.0, {"estado": "golpeado", "salud": 0.35, "roto": 0.9}, "badly crashed: scrap will do"],
	["ambulancia", 62.0, 48.0, {"estado": "golpeado", "salud": 0.6, "roto": 0.5, "energia": 0.1}, "crashed, almost out of fuel"],
	["hatch", 24.0, 67.5, {"energia": 0.0}, "empty tank: use the pump"],
	["electrico", 64.0, 65.5, {"energia": 0.0}, "flat battery: plug it in"],
	["suv", 74.0, 65.5, {"energia": 0.05}, "almost flat: plug it in"],
	["lata_familiar", 96.0, 50.0, {"estado": "ardiendo", "salud": 0.0, "energia": 0.0, "roto": 1.0}, "on fire"],
	["bus", 108.0, 50.0, {"estado": "explotado", "salud": 0.0, "energia": 0.0, "roto": 1.0}, "blown up"],
]
## Lo que hay en el suelo, delante de los averiados: [letra del objeto, x, cantidad]
const REPUESTOS := [["y", 14.0, 2], ["y", 16.0, 2], ["w", 22.0, 2], ["w", 24.0, 2], ["z", 30.0, 2], ["z", 32.0, 2],
	["d", 38.0, 2], ["y", 44.0, 1], ["z", 46.0, 1], ["h", 52.0, 6], ["h", 54.0, 6], ["n", 60.0, 2], ["n", 62.0, 2], ["o", 64.0, 2], ["q", 68.0, 2],
	["soga", 58.0, 1], ["soga", 72.0, 1]]
const Z_REPUESTOS := 42.5
const SURTIDORES := [Vector3(20, 0, 64), Vector3(28, 0, 64)]
const BARRILES := [Vector3(12, 0, 63), Vector3(13.2, 0, 63.4)]
const CARGADORES := [Vector3(64, 1, 62.2), Vector3(74, 1, 62.2), Vector3(84, 1, 62.2)]
const MOLINO := Vector3(94, 0, 62)
const HELIPUERTO := Vector3(60, 0, 82)  # apartado de las filas: las palas miden casi 8 m

var mundo: Node
var lago := Vector3.INF  # la orilla donde están los barcos
var de_noche := false
var colocando := false
var _carteles: Node3D
var _espera := 0.0


## El mapa: nada más que suelo ("~" no dibuja nada) y el sitio donde empiezas ("P").
static func mapa() -> Array:
	var filas := []
	for y in ALTO:
		var fila := "~".repeat(ANCHO)
		if y == INICIO.y:
			fila = fila.substr(0, INICIO.x) + "P" + fila.substr(INICIO.x + 1)
		filas.append(fila)
	return filas


func montar(p_mundo: Node) -> void:
	mundo = p_mundo
	mundo.depuracion.inmortal = true  # sin daño, hambre, sed ni cansancio
	mundo.clima.poner("despejado", 1.0e9)
	mundo.clima.fijo = true
	_parar_reloj()
	# El asfalto, y la salida hacia la carretera del sur
	var manto := Manto.new()
	manto.rect(Manto.ASFALTO, Rect2(4, 4, 112, 92), 6.0)
	manto.tramo(Manto.ASFALTO, Vector2(60, 92), Vector2(60, 105), 4.0)
	manto.tender(mundo, 0.012)
	_poner_pared_cargadores()
	mundo.energia_mundo.poner_patio(SURTIDORES, CARGADORES, MOLINO)
	_poner_barriles()
	lago = _buscar_lago()
	_poste(Vector3(56, 0, 33), "Restore all vehicles", "back in place, as new", Color(0.2, 0.55, 0.3), restaurar)
	_poste(Vector3(60, 0, 33), "Day / night", "time stands still here", Color(0.25, 0.3, 0.6), cambiar_hora)
	if lago != Vector3.INF:
		_poste(Vector3(64, 0, 33), "Go to the lake", "boats", Color(0.2, 0.5, 0.65), ir_al_lago)
	_letrero("SPARE PARTS", Vector3(40, 1.6, Z_REPUESTOS - 1.5), 150)
	_letrero("FUEL", Vector3(24, 3.2, 63), 150)
	_letrero("CHARGING", Vector3(74, 2.6, 62), 150)
	for lista in _todos():
		_poner(lista)
	_armar_tren()
	_poner_repuestos()


# ---------------------------------------------------------------- vehículos

## Todo lo que hay que aparcar: [nombre, modelo, posición, giro, estado, cartel]
func _todos() -> Array:
	var lista := []
	var tierra: Array = DATOS.LISTA.keys().filter(func(k: String) -> bool: return not k in BARCOS and k != "helicoptero")
	var mitad := ceili(tierra.size() / 2.0)
	for f in 2:
		var fila: Array = tierra.slice(0, mitad) if f == 0 else tierra.slice(mitad)
		for i in fila.size():
			lista.append(["patio_" + fila[i], fila[i], Vector3(INF, 0, FILAS[f]), PI, {}, ""])
	lista.append(["patio_helicoptero", "helicoptero", HELIPUERTO, PI, {}, ""])
	for i in AVERIADOS.size():
		var a: Array = AVERIADOS[i]
		lista.append(["patio_averiado_%d" % i, a[0], Vector3(a[1], 0, a[2]), PI, a[3], a[4]])
	if lago != Vector3.INF:
		var puestos := _orillas(lago)
		for i in mini(BARCOS.size(), puestos.size()):
			lista.append(["patio_" + BARCOS[i], BARCOS[i], puestos[i][0], puestos[i][1], {}, ""])
		lista.append_array(_tren_de_lancha(puestos))
	return lista


## Camioneta, tráiler y lancha arriba, en seco y de cola al lago (al lado de donde te deja el poste).
func _tren_de_lancha(puestos: Array) -> Array:
	var mg: Node = mundo.mundo_grande
	for p: Array in puestos:
		for i in 15:
			var de_lado := Vector3(roundi(i / 2.0) * (7.0 if i % 2 else -7.0), 0, 0).rotated(Vector3.UP, p[1])
			var s: Array = mg.sitio_de_trailer(p[0].x + de_lado.x, p[0].z + de_lado.z)
			if s.is_empty() or not mg.bajada_libre(s, puestos.map(func(o: Array) -> Vector3: return o[0])):
				continue
			var delante := Vector3(0, 0, -6.1).rotated(Vector3.UP, s[1])
			return [["patio_tren_trailer", "trailer", s[0], s[1], {}, "launch me"], ["patio_tren_lancha", "lancha", s[0], s[1], {}, ""],
				["patio_tren_auto", "camioneta", s[0] + delante, s[1], {}, ""]]
	return []


## Los engancha entre ellos (cuando ya están los tres).
func _armar_tren() -> void:
	var t := mundo.get_node_or_null("patio_tren_trailer")
	var b := mundo.get_node_or_null("patio_tren_lancha")
	var a := mundo.get_node_or_null("patio_tren_auto")
	if t == null or b == null or a == null:
		return
	b.poner_extra("sobre", String(t.name))
	t.poner_extra("carga", String(b.name))
	a.poner_extra("remolque", String(t.name))
	t.poner_extra("tira", String(a.name))


var _x := {}  # por dónde va cada fila (se reparte según lo ancho que es cada vehículo)

func _poner(d: Array) -> void:
	var pos: Vector3 = d[2]
	var estado := {"estado": "sano", "salud": 1.0, "faltan": [], "energia": 1.0, "roto": 0.0}
	estado.merge(d[4], true)
	var en_fila := is_inf(pos.x)
	var coche: Node3D = mundo._vehiculo_vacio(d[1], 1, Vector3(0, pos.y, pos.z) if en_fila else pos, d[3], d[0])
	mundo.add_child(coche)
	if en_fila:  # el ancho se sabe cuando ya tiene el modelo puesto
		var x: float = _x.get(pos.z, 10.0) + coche.medio_ancho
		_x[pos.z] = x + coche.medio_ancho + HUECO
		pos.x = x
		coche.position = pos
	coche.empezar_en_la_calle(estado)
	coche.reset_physics_interpolation()
	coche.set_meta("patio", true)
	var delante := Vector3(0, 0, -(coche.medio_largo + 0.7)).rotated(Vector3.UP, d[3])
	var texto: String = DATOS.de(d[1]).nombre
	_letrero(texto + ("\n" + d[5] if d[5] != "" else ""), Vector3(pos.x, 0.9, pos.z) + delante, 72, Color(1, 0.75, 0.4) if d[5] != "" else Color.WHITE, true)


## Todo otra vez en su sitio y como al principio (de uno en uno, para que no dé un tirón).
func restaurar() -> void:
	if colocando:
		return
	colocando = true
	mundo.mostrar_mensaje("Parking all the vehicles again...", 2.0)
	if mundo.coche_actual:
		mundo.bajar_del_coche(true)
	for e in get_tree().get_nodes_in_group("enchufes"):
		if is_instance_valid(e.vehiculo):
			e._soltar()
	for v in get_tree().get_nodes_in_group("vehiculos"):
		if v.has_meta("patio"):
			v.remove_from_group("vehiculos")
			v.name = "viejo_%d" % v.get_instance_id()
			v.queue_free()
	for cosa in get_tree().get_nodes_in_group("interactuables"):
		if cosa.get("tipo") != null and cosa.get("cantidad") != null and absf(cosa.global_position.z - Z_REPUESTOS) < 1.0:
			cosa.queue_free()
	if _carteles:
		_carteles.queue_free()
		_carteles = null
	_x.clear()
	await get_tree().process_frame
	for d in _todos():
		_poner(d)
		await get_tree().process_frame
	_armar_tren()
	_poner_repuestos()
	_poner_barriles()
	colocando = false
	mundo.mostrar_mensaje("All vehicles are back", 2.0)


func _poner_repuestos() -> void:
	for r in REPUESTOS:
		mundo._crear_objeto(r[0], Vector3(r[1], 0.05, Z_REPUESTOS), r[2])


func _poner_barriles() -> void:
	for i in BARRILES.size():
		var clave := "patio_barril_%d" % i
		var b: Variant = mundo.energia_mundo.nodos.get(clave)
		if not is_instance_valid(b) or b.is_queued_for_deletion():
			mundo.energia_mundo._barril(BARRILES[i], clave, 50.0, 60.0)


# ---------------------------------------------------------------- lago

## La orilla navegable más cercana al patio (Vector3.INF si no hay ninguna).
func _buscar_lago() -> Vector3:
	var centro := Vector2(ANCHO / 2.0, ALTO / 2.0)
	for radio in range(90, 900, 12):
		var pasos := int(TAU * radio / 12.0)
		for i in pasos:
			var p := centro + Vector2.from_angle(TAU * i / pasos) * radio
			if _vale_para_barco(p) and _orillas(Vector3(p.x, 0, p.y)).size() >= BARCOS.size():
				return Vector3(p.x, 0, p.y)
	return Vector3.INF


func _vale_para_barco(p: Vector2) -> bool:
	var hondo: float = mundo.mundo_grande.agua_en(p.x, p.y).x
	return hondo > 0.45 and hondo < 1.6


## Sitios para los barcos alrededor de "cerca", separados entre sí: [posición, giro]
func _orillas(cerca: Vector3) -> Array:
	var mg: Node = mundo.mundo_grande
	var sitios := []
	for radio in range(0, 40, 3):
		for i in maxi(1, radio * 2):
			var p := Vector2(cerca.x, cerca.z) + Vector2.from_angle(TAU * i / maxi(1, radio * 2)) * radio
			if not _vale_para_barco(p) or sitios.any(func(s: Array) -> bool: return Vector2(s[0].x, s[0].z).distance_to(p) < 8.0):
				continue
			# La proa hacia lo hondo
			var hacia := Vector2(mg.agua_en(p.x + 3, p.y).x - mg.agua_en(p.x - 3, p.y).x, mg.agua_en(p.x, p.y + 3).x - mg.agua_en(p.x, p.y - 3).x)
			sitios.append([Vector3(p.x, mg.agua_y(), p.y), atan2(-hacia.x, -hacia.y) if hacia.length() > 0.02 else 0.0])
			if sitios.size() >= BARCOS.size():
				return sitios
	return sitios


## Tierra firme al lado del primer barco (y ahí se planta el poste para volver).
func _tierra() -> Vector3:
	for radio in range(3, 40, 1):
		for i in 24:
			var p := Vector2(lago.x, lago.z) + Vector2.from_angle(TAU * i / 24.0) * radio
			if mundo.mundo_grande.agua_en(p.x, p.y).x <= 0.0 and mundo.mundo_grande.bioma(p.x, p.y) != "lago":
				return Vector3(p.x, 0, p.y)
	return lago


func ir_al_lago() -> void:
	var tierra := _tierra()
	if not has_node("Vuelta"):
		var fuera := (tierra - lago).normalized()
		_poste(tierra + fuera * 1.5, "Back to the yard", "", Color(0.6, 0.45, 0.2), volver).name = "Vuelta"
	mundo.depuracion.teletransportar(tierra, "Lake")


func volver() -> void:
	mundo.depuracion.teletransportar(Vector3(INICIO.x + 0.5, 0, INICIO.y + 0.5), "Vehicle yard")


# ---------------------------------------------------------------- hora y mantenimiento

func cambiar_hora() -> void:
	de_noche = not de_noche
	_parar_reloj()
	mundo.mostrar_mensaje("Night" if de_noche else "Day", 1.5)


func _parar_reloj() -> void:
	mundo.reloj.minutos = (HORA_NOCHE if de_noche else HORA_DIA) * 60.0


func _process(delta: float) -> void:
	_espera -= delta
	if _espera > 0.0 or mundo == null:
		return
	_espera = 0.5
	_parar_reloj()
	mundo.energia_mundo.rellenar_patio(SURTIDORES.size())
	for e in get_tree().get_nodes_in_group("enemigos"):  # (por si alguno se cuela)
		if not e.is_queued_for_deletion():
			e.queue_free()


# ---------------------------------------------------------------- piezas

func _poste(pos: Vector3, texto: String, detalle: String, color: Color, accion: Callable) -> Node3D:
	var p := Node3D.new()
	p.set_script(Poste)
	p.position = pos
	add_child(p)
	p.preparar(texto, detalle, color, accion)
	var l := _letrero(texto, Vector3(0, 1.9, 0), 64)
	l.reparent(p, false)
	return p


func _poner_pared_cargadores() -> void:
	var pared := StaticBody3D.new()
	pared.position = Vector3(74, 0.9, 62)
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	forma.shape.size = Vector3(26, 1.8, 0.25)
	pared.add_child(forma)
	add_child(pared)
	Atrezo.caja(pared, Vector3(26, 1.8, 0.25), Vector3.ZERO, mundo.mat_ladrillo)


func _letrero(texto: String, pos: Vector3, tam: int, color := Color.WHITE, de_vehiculo := false) -> Label3D:
	var l := Label3D.new()
	l.text = texto
	l.font_size = tam
	l.outline_size = 18
	l.modulate = color
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = pos
	if de_vehiculo:
		if _carteles == null:
			_carteles = Node3D.new()
			add_child(_carteles)
		_carteles.add_child(l)
	else:
		add_child(l)
	return l
