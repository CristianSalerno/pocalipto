extends RefCounted
## POR DÓNDE SE ANDA dentro (y alrededor) de un edificio: habitaciones, puertas, ventanas y escaleras.
## Nodos: 0.. = superficies de la obra; FUERA+ = casillas de alrededor; PASO+ = puertas y ventanas.

const FUERA := 10000
const PASO := 20000
const ANILLO := 2

var casa: Node3D
var obra: RefCounted
var red := AStar3D.new()
var pasos := {}  # id -> puerta o ventana
var fuera := {}  # Vector2i -> id
var sucia := false
var con_mueble := {}
var _medios := {}
static var evitar: Array[Vector3] = []  # sitios donde se trabó el que pide el camino (los pone y los quita él)


func preparar(p_casa: Node3D) -> void:
	casa = p_casa
	obra = casa.obra
	for i in obra.superficies.size():
		var s: Dictionary = obra.superficies[i]
		red.add_point(i, Vector3(s["c"].x + 0.5, (s["h0"] + s["h1"]) / 2, s["c"].y + 0.5))
	var n := FUERA
	for z in range(-ANILLO, obra.fondo + ANILLO):
		for x in range(-ANILLO, obra.ancho + ANILLO):
			if obra.letra(0, x, z) == ".":
				fuera[Vector2i(x, z)] = n
				red.add_point(n, Vector3(x + 0.5, 0, z + 0.5), 1.0 if x < 0 or z < 0 or x >= obra.ancho or z >= obra.fondo else 1.2)
				n += 1
	for i in casa.puertas.size():
		_medio(obra.puertas[i], casa.puertas[i], i)
	for i in casa.ventanas.size():
		if obra.ventanas[i]["piso"] == 0 and obra.ventanas[i]["bajo"] < 1.0:
			_medio(obra.ventanas[i], casa.ventanas[i], 500 + i)
	# de casilla a casilla
	for i in obra.superficies.size():
		var s: Dictionary = obra.superficies[i]
		for l in ["s", "e", "n", "o"]:
			var v: Vector2i = s["c"] + Obra_DIR[l]
			var h: float = obra.altura_borde(s, l)
			var p := clampi(floori((h + 0.3) / 3.0), 0, obra.pisos - 1)
			var b: int = obra.borde(p, s["c"], l)
			if s["rampa"] and b == 0:
				b = obra.borde(s["piso"], s["c"], l)
			if b == 1:
				continue
			var otros := []
			for k in obra.de_casilla.get(v, []):
				if obra.enlaza(s, obra.superficies[k], l):
					otros.append(k)
			if fuera.has(v) and h < 0.3:
				otros.append(fuera[v])
			for k in otros:
				if b in [2, 4]:
					var m: int = _medios.get([p, obra.clave_borde(s["c"].x, s["c"].y, l)], -1)
					if m >= 0:
						red.connect_points(i, m)
						red.connect_points(m, k)
				else:
					red.connect_points(i, k)
	for c in fuera:
		for d in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, -1)]:
			if fuera.has(c + d) and (d.x == 0 or d.y == 0 or (fuera.has(c + Vector2i(d.x, 0)) and fuera.has(c + Vector2i(0, d.y)))):
				red.connect_points(fuera[c], fuera[c + d])
	# en diagonal, por el medio de los cuartos
	for i in obra.superficies.size():
		var s: Dictionary = obra.superficies[i]
		if s["rampa"]:
			continue
		for d in [Vector2i(1, 1), Vector2i(-1, 1)]:
			var j := _llana(s["c"] + d, s["piso"])
			var a := _llana(s["c"] + Vector2i(d.x, 0), s["piso"])
			var b := _llana(s["c"] + Vector2i(0, d.y), s["piso"])
			if j >= 0 and a >= 0 and b >= 0 and red.are_points_connected(i, a) and red.are_points_connected(i, b) \
					and red.are_points_connected(a, j) and red.are_points_connected(b, j):
				red.connect_points(i, j)


const Obra_DIR := {"n": Vector2i(0, -1), "s": Vector2i(0, 1), "e": Vector2i(1, 0), "o": Vector2i(-1, 0)}


## La superficie de esa casilla en ese piso; en la planta baja también vale la de la calle (los agujeros en las paredes unen las dos).
func sitio(c: Vector2i, p: int) -> int:
	var i := _llana(c, p)
	return i if i >= 0 or p > 0 else int(fuera.get(c, -1))


func _llana(c: Vector2i, p: int) -> int:
	for i in obra.de_casilla.get(c, []):
		if obra.superficies[i]["piso"] == p and not obra.superficies[i]["rampa"]:
			return i
	return -1


func _medio(d: Dictionary, cosa: Node3D, n: int) -> void:
	var id := PASO + n
	red.add_point(id, d["pos"])
	pasos[id] = cosa
	# la obra guarda la casilla de la pared (puertas) o la de dentro (ventanas)
	var c: Vector2i = d["casilla"]
	var k: Vector3i
	if n >= 500:  # ventana (se mira el número: esto corre en otro hilo y no se tocan nodos)
		k = obra.clave_borde(c.x, c.y, d["lado"])
	else:
		k = Vector3i(c.x, c.y, 0 if d["dir"] == "x" else 1)
	_medios[[d["piso"], k]] = id


func _poner_pesos(romper: bool) -> void:
	for id in pasos:
		var c: Node3D = pasos[id]
		var libre := true
		var peso := 1.0
		if c.has_meta("arrancada"):  # se la llevó una explosión
			pass
		elif c.is_in_group("ventanas"):
			libre = romper and not c.firme()
			peso = 6.0 if c.pasable() else 12.0
		elif not c.abierta:
			libre = romper
			peso = 18.0 * maxf(1.0, c.vida() / 80.0)  # (una de hierro la rodean si pueden)
		red.set_point_disabled(id, not libre)
		red.set_point_weight_scale(id, peso)


func _nodo(l: Vector3) -> int:
	var i: int = obra.superficie(l.x, l.z, l.y)
	if i >= 0:
		return i
	var c := Vector2i(floori(l.x), floori(l.z))
	c = c.clamp(Vector2i(-ANILLO, -ANILLO), Vector2i(obra.ancho + ANILLO - 1, obra.fondo + ANILLO - 1))
	return fuera.get(c, red.get_closest_point(Vector3(l.x, 0, l.z)))


## Camino en el mundo (con y = 0, como los demás caminos del juego). Vacío si no hay.
func camino(desde: Vector3, hasta: Vector3, romper: bool) -> PackedVector3Array:
	_poner_pesos(romper)
	var a := _nodo(casa.a_local(desde))
	var b := _nodo(casa.a_local(hasta))
	var r := PackedVector3Array()
	if a < 0 or b < 0:
		return r
	var pesos := {}
	for q in evitar:
		var l: Vector3 = casa.a_local(q)
		if l.x < -ANILLO or l.z < -ANILLO or l.x > obra.ancho + ANILLO or l.z > obra.fondo + ANILLO:
			continue
		var n := _nodo(l)
		if n >= 0 and n != b and not pesos.has(n):
			pesos[n] = red.get_point_weight_scale(n)
			red.set_point_weight_scale(n, pesos[n] + 25.0)
	var ids := red.get_id_path(a, b)
	for n in pesos:
		red.set_point_weight_scale(n, pesos[n])
	if ids.is_empty():
		return r
	for i in ids.size():
		if i == 0 and ids.size() > 1:
			continue
		var p: Vector3 = casa.transform * red.get_point_position(ids[i])
		r.append(Vector3(p.x, 0, p.z))
	if not r.is_empty():
		r.append(Vector3(hasta.x, 0, hasta.z))
	return r


## Las casillas con un mueble en medio cuestan más: los infectados las rodean.
func mirar_muebles(p := -1, r := Rect2()) -> void:
	var espacio: PhysicsDirectSpaceState3D = casa.get_world_3d().direct_space_state
	var bola := SphereShape3D.new()
	bola.radius = 0.22
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = bola
	q.collision_mask = 1
	for i in obra.superficies.size():
		var s: Dictionary = obra.superficies[i]
		if s["rampa"] or (p >= 0 and (s["piso"] != p or not r.has_point(Vector2(s["c"]) + Vector2(0.5, 0.5)))):
			continue
		red.set_point_weight_scale(i, 14.0 if _estorba(espacio, q, Vector3(s["c"].x + 0.5, s["h0"] + 0.45, s["c"].y + 0.5)) else 1.0)
	if _anillo_mirado:
		return
	_anillo_mirado = true  # (una sola vez: lo de fuera no cambia) vallas, leña, letrinas, porches...
	for c in fuera:
		if _estorba(espacio, q, Vector3(c.x + 0.5, 0.45, c.y + 0.5)):
			red.set_point_weight_scale(fuera[c], 14.0)


var _anillo_mirado := false

func _estorba(espacio: PhysicsDirectSpaceState3D, q: PhysicsShapeQueryParameters3D, l: Vector3) -> bool:
	q.transform = Transform3D(Basis.IDENTITY, casa.transform * l)
	for c in espacio.intersect_shape(q, 4):
		if c["collider"] is StaticBody3D and not c["collider"].is_in_group("puertas"):
			return true
	return false
