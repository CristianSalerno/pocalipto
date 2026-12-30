extends RefCounted
## Rompe TODO lo que no es un edificio del módulo casas: garages, fábrica, gasolineras, muros del barrio, planta,
## puerto, aldeas... No sabe nada de ellos: mira los choques en forma de caja y las mallas que hay donde pega.
## Lo que se guarda y se manda por la red es solo la lista de golpes. Como esos lugares aparecen y desaparecen
## según dónde esté el jugador, cada golpe se vuelve a aplicar cuando su pared vuelve a existir (repasar()).

const Hoyo = preload("res://scripts/3d/destruccion/hoyo.gd")
const Cortador = preload("res://scripts/3d/destruccion/cortador.gd")
const Malla = preload("res://scripts/3d/casas/malla_casa.gd")
const Hilos = preload("res://scripts/hilos.gd")
const RoturaCasa = preload("res://scripts/3d/destruccion/rotura_casa.gd")
const Ruina = preload("res://scripts/3d/destruccion/ruina.gd")

const MAX_GOLPES := 1600
const MASCARA := 1 | 4 | 16
const NO_GRUPOS := ["construcciones", "vehiculos", "puertas", "ventanas", "arboles", "bicis", "jugador", "enemigos",
	"rivales", "animales", "supervivientes", "barriles_nafta", "destruccion", "sueltos_mueble"]
const NO_NOMBRES := ["mueble", "armario", "arbol", "roca", "piedra", "agua", "terreno", "bunker", "muebles", "cama", "coche"]
const DE_CHAPA := ["reja", "chapa", "porton", "contenedor", "tanque", "farola", "poste", "senal", "tacho", "tambor", "barril",
	"silo", "torre", "grua", "metal", "vagon", "surtidor", "heladera", "baranda", "garita", "bolardo", "cartel"]
const DE_MADERA := ["madera", "cerca", "valla", "tabla", "cajon", "banco", "muelle", "galpon", "granero", "cobertizo", "koljos", "choza", "lado_b"]
const DE_LADRILLO := ["barrio", "garage", "aldea", "ladrillo", "lugar_3d"]
const GARAGE := {"casa": "ladrillo", "coop": "ladrillo", "chapa": "chapa", "galpon": "madera"}  # de qué es cada clase (datos/pueblos.gd)
const LEJOS := 130.0

var mundo: Node3D
var golpes: Array = []
var hoyos: Array = []
var edificios: Array = []  # [{"cajas", "t", "tam", "m", "id", "caido", "cae"}]
var _ids := {}
var _por_cortar: Array = []  # índices de golpes con mallas pendientes
var _cantos := {}  # id -> MeshInstance3D
var _turno := 0
var _espera := 0.0
var _ruinas := {}  # id del edificio -> Ruina
var _piezas := {}  # id del edificio que cruje -> las paredes que se están armando para la caída
var _casillas: Array[AABB] = []  # huecos recién abiertos: falta avisar a los caminos de los infectados
var _cuerpo := PhysicsShapeQueryParameters3D.new()


func _init(m: Node3D) -> void:
	mundo = m
	var c := CapsuleShape3D.new()
	c.radius = 0.3
	c.height = 1.5
	_cuerpo.shape = c
	_cuerpo.collision_mask = MASCARA


# ---------------------------------------------------------------- qué se puede romper

static func id_de(g: Dictionary) -> int:
	var p: Vector3 = g["p"]
	return hash("%d %d %d %d" % [roundi(p.x * 50), roundi(p.y * 50), roundi(p.z * 50), int(g["s"])])


func _nombre(n: Node) -> String:
	var s := str(n.name).to_lower()
	var g: Script = n.get_script()
	return s if g == null else s + " " + g.resource_path.get_file().to_lower()


## ¿Es algo fijo del mundo que esta parte puede romper? (se anota en el nodo: se pregunta muchas veces)
func vale(n: Node) -> bool:
	if n.has_meta(&"des_vale"):
		return n.get_meta(&"des_vale")
	var r := _vale(n)
	n.set_meta(&"des_vale", r)
	return r


func _vale(cosa: Node) -> bool:
	var n := cosa
	while n != null and n != mundo:
		if n is RigidBody3D or n is CharacterBody3D or n is Skeleton3D or n is AnimatableBody3D or n is Camera3D:
			return false
		if n is Node3D and "rotura" in n and "obra" in n:
			return false
		for g in NO_GRUPOS:
			if n.is_in_group(g):
				return false
		if n == mundo.construccion or n == mundo.jugador:
			return false
		var nombre := _nombre(n)
		for x in NO_NOMBRES:
			if nombre.contains(x):
				return false
		n = n.get_parent()
	return n == mundo


func material(cosa: Node) -> String:
	var n := cosa
	for vuelta in 5:
		if n == null or n == mundo:
			break
		var nombre := _nombre(n)
		if nombre.begins_with("garage_") and GARAGE.has(n.get("clase")):
			return GARAGE[n.get("clase")]
		for x in DE_CHAPA:
			if nombre.contains(x):
				return "chapa"
		for x in DE_MADERA:
			if nombre.contains(x):
				return "madera"
		for x in DE_LADRILLO:
			if nombre.contains(x):
				return "ladrillo"
		n = n.get_parent()
	return "hormigon"


## La caja de un choque: [Transform3D en el mundo, tamaño], o [] si no es una caja.
static func caja_de(f: CollisionShape3D) -> Array:
	var s := f.shape
	if s is BoxShape3D:
		var esc := f.global_basis.get_scale()
		return [Transform3D(f.global_basis.orthonormalized(), f.global_position), s.size * esc]
	if s is ConcavePolygonShape3D:
		if not s.has_meta(&"des_caja"):
			var r := AABB()
			var caras: PackedVector3Array = s.get_faces()
			var es := caras.size() == 36
			if es:
				r = AABB(caras[0], Vector3.ZERO)
				for q in caras:
					r = r.expand(q)
				for q in caras:
					for e in 3:
						if minf(absf(q[e] - r.position[e]), absf(q[e] - r.end[e])) > 0.01:
							es = false
			s.set_meta(&"des_caja", r if es else false)
		var c: Variant = s.get_meta(&"des_caja")
		if c is AABB:
			var esc := f.global_basis.get_scale()
			return [Transform3D(f.global_basis.orthonormalized(), f.global_transform * c.get_center()), c.size * esc]
	return []


## Las cajas que tenía el cuerpo antes de que lo rompieran: [[Transform3D, tamaño]...]
func enteras(cuerpo: Node) -> Array:
	var l: Array = []
	if cuerpo.has_meta(&"des_enteras"):
		l = cuerpo.get_meta(&"des_enteras")
		if cuerpo.get_meta(&"des_hijos", 0) == cuerpo.get_child_count():
			return l
	for f in cuerpo.get_children():
		if f is CollisionShape3D and f.shape != null and not f.disabled and not f.has_meta(&"des_resto") and not f.has_meta(&"des_visto"):
			var c := caja_de(f)
			if c.is_empty() or c[1][c[1].max_axis_index()] > 60.0:
				continue
			l.append(c)
			f.set_meta(&"des_visto", true)
	cuerpo.set_meta(&"des_enteras", l)
	cuerpo.set_meta(&"des_hijos", cuerpo.get_child_count())
	return l


## Los cuerpos que tocan esa caja. Se pregunta dos veces, la segunda corrida a un lado: las paredes hechas de
## triángulos (gasolineras) no aparecen cuando el centro de la pregunta cae justo adentro de la pared.
func cuerpos_en(a: AABB, mascara := MASCARA) -> Array:
	var r := {}
	var e := mundo.get_world_3d().direct_space_state
	for corrida in [Vector3.ZERO, Vector3(1.3, 0, 1.3)]:
		var q := PhysicsShapeQueryParameters3D.new()
		var b := BoxShape3D.new()
		b.size = a.size + corrida
		q.shape = b
		q.transform = Transform3D(Basis.IDENTITY, a.get_center() + corrida * 0.5)
		q.collision_mask = mascara
		for x in todos(e, q):
			r[x] = true
	return r.keys()


## Todos los cuerpos que toca una pregunta. Una malla de triángulos contesta una vez por triángulo y llena el cupo ella
## sola, tapando a las demás: mientras vuelva lleno, se pregunta otra vez sin los cuerpos que ya aparecieron.
static func todos(e: PhysicsDirectSpaceState3D, q: PhysicsShapeQueryParameters3D) -> Array:
	var r := {}
	var vistos: Array[RID] = []
	for vuelta in 24:
		q.exclude = vistos
		var l := e.intersect_shape(q, 256)
		for x in l:
			if x["collider"] is Node:
				r[x["collider"]] = true
			if not vistos.has(x["rid"]):
				vistos.append(x["rid"])
		if l.size() < 256:
			break
	return r.keys()


static func _caja_mundo(c: Array) -> AABB:
	return c[0] * AABB(-c[1] * 0.5, c[1])


## El suelo donde se pisa junto a la pared (lo más alto de los dos lados por debajo de "y").
func _suelo(p: Vector3, n: Vector3, y: float, lado: float) -> float:
	var r := -INF
	var bajo := INF
	var e := mundo.get_world_3d().direct_space_state
	for k in [1.0, -1.0]:
		var d: Vector3 = p + n * (lado * k)
		var q := PhysicsRayQueryParameters3D.create(Vector3(d.x, y, d.z), Vector3(d.x, y - 12.0, d.z), 1)
		var x := e.intersect_ray(q)
		var saltados: Array[RID] = []
		while not x.is_empty() and not x["collider"] is StaticBody3D and saltados.size() < 8:
			saltados.append(x["rid"])  # (el auto que está chocando, un cajón suelto, alguien: no son el piso)
			q.exclude = saltados
			x = e.intersect_ray(q)
		if not x.is_empty() and x["normal"].y > 0.6:
			r = maxf(r, x["position"].y)
			bajo = minf(bajo, x["position"].y)
	if r - bajo > 0.6:  # (de un lado hay un mueble o un cajón, no el piso)
		r = bajo
	return r if r > -INF else MundoVivo.altura(p)


# ---------------------------------------------------------------- calcular los golpes

func calcular(punto: Vector3, radio: float, semilla: int) -> Array:
	var l: Array = []
	if golpes.size() >= MAX_GOLPES or mundo.construccion.bajo_tierra():
		return l
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla ^ 0x5a17
	for cuerpo in cuerpos_en(AABB(punto, Vector3.ZERO).grow(radio * 1.15), 1 | 4):
		if not cuerpo is StaticBody3D or not vale(cuerpo):
			continue
		var m := material(cuerpo)
		var fuerza: float = radio * RoturaCasa.FACTOR[m]
		for c: Array in enteras(cuerpo):
			if _caja_mundo(c).grow(fuerza).has_point(punto):
				var g := _golpe(punto, fuerza, c, m)
				if not g.is_empty():
					l.append(g)
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["r"] > b["r"])
	var quedan: Array = []
	for g: Dictionary in l:
		if quedan.size() >= 6:
			break
		var repe := false
		for x: Dictionary in quedan + golpes:
			if absf(x["n"].dot(g["n"])) < 0.98 or x.has("caja") or x.has("valle"):
				continue
			var d: Vector3 = g["p"] - x["p"]
			var hondo := absf(d.dot(g["n"]))
			if hondo < maxf(x["f"], g["f"]) and (d - g["n"] * d.dot(g["n"])).length() < 0.2 * g["r"] and x["r"] > g["r"] * 0.9:
				if hondo + g["f"] - 0.2 > x["f"]:  # dos cosas pegadas (un mueble contra la pared): un solo agujero que pase las dos
					if not quedan.has(x):
						continue
					var v := d.dot(x["n"])
					var desde := minf(-x["f"], v - g["f"])
					var hasta := maxf(x["f"], v + g["f"])
					x["p"] += x["n"] * (desde + hasta) / 2.0
					x["f"] = (hasta - desde) / 2.0
				repe = true
				break
		if not repe:
			g["s"] = azar.randi() & 0xffffff
			quedan.append(g)
	return quedan


func _golpe(punto: Vector3, fuerza: float, c: Array, m: String) -> Dictionary:
	var b: Basis = c[0].basis
	var arriba := -1
	for i in 3:
		if absf(b[i].y) > 0.9:
			arriba = i
	if arriba < 0:
		return {}
	var i1 := (arriba + 1) % 3
	var i2 := (arriba + 2) % 3
	var tam: Vector3 = c[1]
	var alto: float = tam[arriba]
	var fino := i1 if tam[i1] < tam[i2] else i2
	var largo := i2 if fino == i1 else i1
	var d: Vector3 = punto - c[0].origin
	var y0: float = c[0].origin.y - alto / 2.0
	var y1: float = y0 + alto
	if alto < 0.7:  # techo plano o marquesina
		if tam[fino] < 1.0 or y0 - MundoVivo.altura(punto) < 1.8:
			return {}
		if absf(d.dot(b[i1])) > tam[i1] / 2.0 or absf(d.dot(b[i2])) > tam[i2] / 2.0:
			return {}
		var hd := maxf(0.0, absf(d.y) - alto / 2.0)
		if hd > fuerza * 0.6:
			return {}
		return {"p": Vector3(punto.x, c[0].origin.y, punto.z), "n": Vector3.UP, "e": b[largo], "r": sqrt(fuerza * fuerza - hd * hd) * 0.85,
			"s": 0, "m": m, "f": alto / 2.0 + 0.3}
	if alto < 1.0 or tam[largo] < 0.7:
		return {}
	var n: Vector3 = b[fino]
	var grueso: float = tam[fino]
	var macizo := grueso > 0.7
	if macizo:  # un bloque: se le abre un cráter en la cara que mira a la explosión
		if alto < 1.8:
			return {}
		var a1 := absf(d.dot(b[i1])) - tam[i1] / 2.0
		var a2 := absf(d.dot(b[i2])) - tam[i2] / 2.0
		var cara := i1 if a1 > a2 else i2
		n = b[cara]
		largo = i2 if cara == i1 else i1
		grueso = tam[cara]
	n = Vector3(n.x, 0, n.z).normalized()
	if n.dot(d) < 0.0:
		n = -n
	var hd := maxf(0.0, d.dot(n) - grueso / 2.0)
	var medio2 := fuerza * fuerza - hd * hd
	if medio2 < 0.12:
		return {}
	var medio := sqrt(medio2)
	var fuera := maxf(0.0, absf(d.dot(b[largo])) - tam[largo] / 2.0)
	if fuera > medio * 0.6 or punto.y > y1 + medio * 0.5 or punto.y < y0 - medio * 0.5:
		return {}
	var p := punto - n * d.dot(n)
	var f := grueso / 2.0 + 0.22
	if macizo:
		p += n * (grueso / 2.0)
		f = 0.55
	var suelo := _suelo(p, n, minf(punto.y + 0.3, y1 - 0.1), grueso / 2.0 + 0.45)
	p.y = clampf(punto.y, y0, y1)
	if p.y < suelo + 2.6:  # a la altura de una persona: el agujero llega al suelo, para poder pasar
		p.y = clampf(p.y, suelo + minf(medio * 0.8, 1.05), suelo + 2.3)
	return {"p": p, "n": n, "r": medio, "s": 0, "m": m, "y0": suelo, "f": f}


# ---------------------------------------------------------------- aplicarlos

func agregar(g: Dictionary) -> int:
	var id := id_de(g)
	if _ids.has(id):
		return -1
	_ids[id] = golpes.size()
	golpes.append(g)
	var h: RefCounted = Hoyo.de(g)
	h.capa = golpes.size() % 4
	hoyos.append(h)
	return golpes.size() - 1


## Golpes nuevos: el choque cambia ya; las mallas, en otro hilo.
func golpear(l: Array, de_golpe := true) -> void:
	for g: Dictionary in l:
		var i := agregar(g)
		if i >= 0:
			_abrir(i, de_golpe)


## Lo que le falta a un cuarto que no es de una casa (garage, quiosco…): [centro en el cuarto, radio], radio negativo = todo.
func rotos_en(cuarto: Node3D) -> Array:
	var l := []
	var r: Rect2 = cuarto.hab["rect"]
	var inv := cuarto.global_transform.affine_inverse()
	var medio: Vector3 = cuarto.global_transform * (cuarto.centro as Vector3)
	for i in golpes.size():
		var g: Dictionary = golpes[i]
		if g.has("valle") or medio.distance_to(g["p"]) > 60.0:
			continue
		if g.has("caja"):
			var a: AABB = hoyos[i].aabb()
			if a.has_point(Vector3(medio.x, a.get_center().y, medio.z)) and medio.y < a.end.y:
				return [[Vector3.ZERO, -1.0]]
			continue
		var c: Vector3 = inv * (g["p"] as Vector3)
		if r.grow(g["r"]).has_point(Vector2(c.x, c.z)):
			l.append([c, g["r"] * 1.15])
	return l


func _marca(n: Node, id: int) -> bool:
	var m: Dictionary = n.get_meta(&"hoyos_g", {})
	if m.has(id) and (not n is CollisionObject3D or m[id] >= n.get_child_count()):
		return false
	m[id] = n.get_child_count()
	n.set_meta(&"hoyos_g", m)
	return true


func _abrir(i: int, de_golpe: bool) -> void:
	var h: RefCounted = hoyos[i]
	var id := id_de(golpes[i])
	var a: AABB = h.aabb()
	for c in cuerpos_en(a):
		var puerta := _puerta(c)
		if puerta:
			_soltar_puerta(puerta, h, de_golpe)
			continue
		if not c is StaticBody3D or not vale(c) or not _marca(c, id):
			continue
		enteras(c)
		_cortar_choque(c, h, a)
		c.set_meta(&"des_hijos", c.get_child_count())
		_marca(c, id)
		if not a in _casillas:
			_casillas.append(a)
	if golpes[i].has("caja"):
		_apagar_luces(h, a)
	if not _por_cortar.has(i):
		_por_cortar.append(i)


func _puerta(c: Node) -> Node3D:
	var n := c
	for k in 4:
		if n == null or n == mundo:
			return null
		if n.is_in_group("puertas") or n.is_in_group("ventanas"):
			var e := n.get_parent()
			while e != null and e != mundo:
				if "rotura" in e and "obra" in e:
					return null  # (las de las casas las lleva rotura_casa.gd)
				e = e.get_parent()
			return n as Node3D
		n = n.get_parent()
	return null


func _soltar_puerta(x: Node3D, h: RefCounted, de_golpe: bool) -> void:
	if x.has_meta(&"arrancada") or x.is_queued_for_deletion():
		return
	if h.dentro(h.a_plano(x.global_position + Vector3(0, 0.9, 0)), 0.35):
		if x.has_method("romper") and de_golpe:
			if x.is_in_group("ventanas"):
				x.romper(true)
			else:
				x.romper()
		if is_instance_valid(x) and not x.is_queued_for_deletion():
			RoturaCasa.arrancar(x)
	elif de_golpe and x.has_method("recibir_dano") and h.aabb().grow(0.6).has_point(x.global_position + Vector3(0, 0.9, 0)):
		x.recibir_dano(60.0)


func _apagar_luces(h: RefCounted, a: AABB) -> void:
	for l in mundo.get_tree().get_nodes_in_group("luces") + mundo.find_children("*", "Light3D", true, false):
		if l is Node3D and a.has_point(l.global_position) and vale(l) and h.dentro(h.a_plano(l.global_position)):
			l.visible = false


func _cortar_choque(cuerpo: Node3D, h: RefCounted, a: AABB) -> void:
	var plano := Transform3D(h.marco, h.p)
	var inv := plano.affine_inverse()
	var bloques: Array = h.bloques()
	_partir_grandes(cuerpo)
	for f in cuerpo.get_children():
		if not f is CollisionShape3D or f.shape == null or f.disabled:
			continue
		var c := caja_de(f)
		if c.is_empty():
			if f.shape is ConcavePolygonShape3D:
				var caras: PackedVector3Array = f.shape.get_faces()
				if not (f.global_transform * _caja_de_puntos(caras)).intersects(a):
					continue
				var nuevas := Cortador.cortar_caras(caras, inv * f.global_transform, h)
				if nuevas.size() != caras.size() or nuevas != caras:
					var s := ConcavePolygonShape3D.new()
					s.backface_collision = f.shape.backface_collision
					s.set_faces(nuevas)
					f.shape = s
			continue
		if c[1][c[1].max_axis_index()] > 60.0 or not _caja_mundo(c).intersects(a):
			continue
		var e := Cortador.a_escuadra(inv * (c[0] as Transform3D), c[1])
		if e.is_empty():  # girada respecto al agujero: un poste entero, o nada
			if h.caja.has_area():  # (el tajo del derrumbe: se queda lo de abajo)
				if not h.dentro(h.a_plano(Vector3(c[0].origin.x, h.p.y, c[0].origin.z)), 0.0):
					continue
				var corte: float = h.p.y - h.fondo
				var pie: float = c[0].origin.y - c[1].y / 2.0
				if absf(c[0].basis.y.y) > 0.99 and pie < corte - 0.05:
					_resto(cuerpo, Transform3D(c[0].basis, Vector3(c[0].origin.x, (pie + corte) / 2.0, c[0].origin.z)), Vector3(c[1].x, corte - pie, c[1].z))
				elif c[0].origin.y < corte:
					continue
				_apagar(cuerpo, f)
				continue
			if minf(c[1].x, c[1].z) < 0.8 and maxf(c[1].x, c[1].z) < 1.2 and h.dentro(h.a_plano(c[0].origin), 0.1):
				f.disabled = true
			continue
		var quedan := Cortador.restar([e], bloques)
		if quedan.size() == 1 and quedan[0][0].is_equal_approx(e[0]) and quedan[0][1].is_equal_approx(e[1]):
			continue
		for x: Array in quedan:
			_resto(cuerpo, plano * Transform3D(Basis.IDENTITY, (x[0] + x[1]) * 0.5), x[1] - x[0])
		_apagar(cuerpo, f)


static func _caja_de_puntos(l: PackedVector3Array) -> AABB:
	if l.is_empty():
		return AABB(Vector3(0, -9999, 0), Vector3.ZERO)
	var a := AABB(l[0], Vector3.ZERO)
	for p in l:
		a = a.expand(p)
	return a


## Hay choques de malla con el edificio entero (gasolineras: 13.000 triángulos). La primera vez que los golpean se
## parten en trozos de 4 m, y después cada agujero solo rehace los trozos que toca.
func _partir_grandes(cuerpo: Node3D) -> void:
	for f in cuerpo.get_children():
		if not f is CollisionShape3D or f.disabled or not f.shape is ConcavePolygonShape3D:
			continue
		var caras: PackedVector3Array = f.shape.get_faces()
		if caras.size() < 3000 or f.has_meta(&"des_trozo"):
			continue
		var celdas := {}
		for i in range(0, caras.size() - 2, 3):
			var m: Vector3 = (caras[i] + caras[i + 1] + caras[i + 2]) / 12.0
			var k := Vector2i(floori(m.x), floori(m.z))
			if not celdas.has(k):
				celdas[k] = []
			celdas[k].append_array([caras[i], caras[i + 1], caras[i + 2]])
		for k in celdas:
			var s := ConcavePolygonShape3D.new()
			s.backface_collision = f.shape.backface_collision
			s.set_faces(PackedVector3Array(celdas[k]))
			var n := CollisionShape3D.new()
			n.shape = s
			n.transform = f.transform
			n.set_meta(&"des_trozo", true)
			n.set_meta(&"des_visto", true)
			cuerpo.add_child(n)
		f.disabled = true


func _resto(cuerpo: Node3D, t: Transform3D, tam: Vector3) -> void:
	var n := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = tam
	n.shape = b
	n.set_meta(&"des_resto", true)
	cuerpo.add_child(n)
	n.global_transform = t


func _apagar(cuerpo: Node3D, f: CollisionShape3D) -> void:
	if f.has_meta(&"des_resto"):
		cuerpo.remove_child(f)
		f.queue_free()
	else:
		f.disabled = true


# ---------------------------------------------------------------- mallas

func _mallas_en(a: AABB) -> Array:
	var l: Array = []
	for id in RenderingServer.instances_cull_aabb(a, mundo.get_world_3d().scenario):
		var n := instance_from_id(id)
		if n is MeshInstance3D or n is MultiMeshInstance3D:
			l.append(n)
	if l.is_empty() and DisplayServer.get_name() == "headless":
		for n in mundo.find_children("*", "MeshInstance3D", true, false):
			if n.mesh != null and (n.global_transform * n.mesh.get_aabb()).intersects(a):
				l.append(n)
	return l


func _vale_malla(n: Node3D) -> bool:
	if str(n.name) == "Sombra" or not n.is_visible_in_tree():
		return false
	if n is MeshInstance3D:
		if n.mesh == null or n.mesh is ImmediateMesh or n.skin != null:
			return false
		var t: Vector3 = (n.global_transform * n.mesh.get_aabb()).size
		if t.x > 45.0 and t.z > 45.0 and t.y < 40.0 and not n.has_meta(&"des_grande"):
			return false
	return vale(n)


## Saca del montón (MultiMesh) las piezas que toca el agujero y las vuelve nodos sueltos, para poder cortarlas.
func _sacar(n: MultiMeshInstance3D, a: AABB) -> Array:
	var l: Array = []
	var mm := n.multimesh
	if mm == null or mm.mesh == null or not str(n.name).begins_with("P_"):
		return l
	for x in ["arbol", "pino", "abedul", "arbusto", "pasto", "flor", "mata"]:
		if str(n.name).contains(x):
			return l
	var caja := mm.mesh.get_aabb()
	for i in mm.instance_count:
		var t := n.global_transform * mm.get_instance_transform(i)
		if absf(t.basis.determinant()) < 0.0001 or not (t * caja).intersects(a):
			continue
		var s := MeshInstance3D.new()
		s.mesh = mm.mesh
		s.material_override = n.material_override
		s.cast_shadow = n.cast_shadow
		s.visibility_range_end = n.visibility_range_end
		s.visibility_range_end_margin = n.visibility_range_end_margin
		n.get_parent().add_child(s)
		s.global_transform = t
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.00001), Vector3(0, -500, 0)))
		l.append(s)
	return l


func hay_pendientes() -> bool:
	return not _por_cortar.is_empty()


func preparar() -> Array:
	var por := {}
	var cantos: Array = []
	for i: int in _por_cortar:
		var id := id_de(golpes[i])
		var a: AABB = hoyos[i].aabb()
		var cuales: Array = []
		for n in _mallas_en(a):
			if n is MultiMeshInstance3D:
				if vale(n):
					cuales.append_array(_sacar(n, a))
			else:
				cuales.append(n)
		for n: MeshInstance3D in cuales:
			if not _vale_malla(n) or not _marca(n, id):
				continue
			if not por.has(n):
				var mats: Array = []
				for s in n.mesh.get_surface_count():
					mats.append(n.get_active_material(s) if n.material_override == null else n.mesh.surface_get_material(s))
				por[n] = {"nodo": n, "t": n.global_transform, "malla": n.mesh, "mats": mats, "propio": n.material_override != null, "hoyos": [], "tipos": []}
			por[n]["hoyos"].append(hoyos[i])
			por[n]["tipos"].append(golpes[i].has("caja"))
		if not golpes[i].has("caja") and not is_instance_valid(_cantos.get(id)):
			var c := _tarea_canto(i, id, a)
			if not c.is_empty():
				cantos.append(c)
	_por_cortar.clear()
	return por.values() + cantos


func _tarea_canto(i: int, id: int, a: AABB) -> Dictionary:
	var h: RefCounted = hoyos[i]
	var inv := Transform3D(h.marco, h.p).affine_inverse()
	var macizos: Array = []
	var padre: Node3D = null
	for c in cuerpos_en(a.grow(0.6), 1 | 4):
		if not c is StaticBody3D or not vale(c):
			continue
		for x: Array in enteras(c):
			if x[1].y < 0.7 and golpes[i]["n"].y < 0.5 or not _caja_mundo(x).intersects(a):
				continue
			var e := Cortador.a_escuadra(inv * (x[0] as Transform3D), x[1])
			if not e.is_empty():
				macizos.append(e)
				if padre == null:
					padre = c.get_parent() as Node3D
	if macizos.is_empty() or padre == null:
		return {}
	var otros: Array = []
	for k in hoyos.size():
		if k != i and hoyos[k].aabb().intersects(a):
			otros.append(hoyos[k])
	return {"canto": id, "h": h, "macizos": macizos, "padre": padre, "otros": otros}


static func trabajar(tareas: Array) -> void:
	for t: Dictionary in tareas:
		if t.has("canto"):
			_hacer_canto(t)
		else:
			_cortar(t)


static func _cortar(t: Dictionary) -> void:
	var copia: Array = Malla.copia(t["malla"])
	var datos: Array = []
	for s in copia.size():
		datos.append([copia[s][0], t["mats"][s] if s < t["mats"].size() else copia[s][1]])
	var tocada := false
	var de_malla: Transform3D = t["t"]
	for i in t["hoyos"].size():
		var h: RefCounted = t["hoyos"][i]
		var pelar: RefCounted = null if t["tipos"][i] or t["propio"] else Malla.new()
		var r: Variant = Cortador.cortar(datos, Transform3D(h.marco, h.p).affine_inverse() * de_malla, h, pelar)
		if r == null:
			continue
		tocada = true
		datos = r
		if pelar != null:
			datos.append_array(Cortador.listas(pelar))
	if tocada:
		RoturaCasa.hacer_malla(t, datos)


static func _hacer_canto(t: Dictionary) -> void:
	var h: RefCounted = t["h"]
	var plano := Transform3D(h.marco, h.p)
	var m := Malla.new()
	Cortador.canto(m, h, t["macizos"], Transform3D.IDENTITY)
	var datos := Cortador.listas(m)
	for o: RefCounted in t["otros"]:
		var c: Variant = Cortador.cortar(datos, Transform3D(o.marco, o.p).affine_inverse() * plano, o)
		if c != null:
			datos = c
	if not datos.is_empty():
		RoturaCasa.hacer_malla(t, datos)


func poner(tareas: Array) -> void:
	for t: Dictionary in tareas:
		if not t.has("nueva"):
			continue
		if t.has("canto"):
			if not is_instance_valid(t["padre"]) or not t["padre"].is_inside_tree():
				continue
			var n := MeshInstance3D.new()
			n.name = "Canto"
			n.mesh = t["nueva"]
			n.visibility_range_end = 160.0
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var marcas := {t["canto"]: 0}
			for o: RefCounted in t["otros"]:
				marcas[id_de({"p": o.p, "s": o.semilla})] = 0
			n.set_meta(&"hoyos_g", marcas)
			t["padre"].add_child(n)
			n.global_transform = Transform3D(t["h"].marco, t["h"].p)
			_cantos[t["canto"]] = n
			continue
		var n: Variant = t["nodo"]
		if not is_instance_valid(n) or n.mesh != t["malla"]:
			continue
		n.mesh = t["nueva"]
		for s in n.get_surface_override_material_count():
			n.set_surface_override_material(s, null)
		if n.has_node("Sombra"):
			n.get_node("Sombra").mesh = t["nueva"].get_meta("sombra")


## De a un golpe cada tanto: si su pared volvió a aparecer (el jugador se fue y volvió), se le abre otra vez.
func repasar(delta: float) -> void:
	_espera -= delta
	if _espera > 0.0 or golpes.is_empty():
		return
	_espera = 0.1
	for k in mini(4, _casillas.size()):
		_liberar(_casillas.pop_front())
	var ojo: Vector3 = mundo.jugador.global_position
	for vuelta in mini(golpes.size(), 60):
		_turno = (_turno + 1) % golpes.size()
		if ojo.distance_to(golpes[_turno]["p"]) < LEJOS:
			if _falta(_turno):
				_abrir(_turno, false)
			break
	for r: Dictionary in edificios:
		if r["caido"]:
			var cerca: bool = ojo.distance_to(r["t"].origin) < LEJOS + 40.0
			if cerca and not is_instance_valid(_ruinas.get(r["id"])):
				_ruina(r)
				return


## Los caminos de los infectados van por una rejilla que nace con las paredes puestas: donde ahora hay un hueco y
## cabe alguien de pie, la casilla queda libre y pueden entrar por ahí.
func _liberar(a: AABB) -> void:
	var espacio := mundo.get_world_3d().direct_space_state
	for x in range(floori(a.position.x), floori(a.end.x) + 1):
		for z in range(floori(a.position.z), floori(a.end.z) + 1):
			var c := Vector2i(x, z)
			if not mundo.rejilla.is_in_boundsv(c) or not mundo.rejilla.is_point_solid(c):
				continue
			var p := Vector3(x + 0.5, a.get_center().y, z + 0.5)
			p.y = MundoVivo.altura(p)
			if a.position.y > p.y + 0.6 or a.end.y < p.y + 1.5:
				continue  # (un agujero en lo alto o en el techo)
			_cuerpo.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 1.0, 0))
			var estorba := espacio.intersect_shape(_cuerpo, 6).any(func(q): return q["collider"] is StaticBody3D)
			if not estorba:
				mundo.rejilla.set_point_solid(c, false)
				mundo.rejilla_romper.set_point_solid(c, false)


func _falta(i: int) -> bool:
	var id := id_de(golpes[i])
	for c in cuerpos_en(hoyos[i].aabb(), 1 | 4):
		if c is StaticBody3D and vale(c):
			var m: Dictionary = c.get_meta(&"hoyos_g", {})
			if not m.has(id) or m[id] < c.get_child_count() and c.get_meta(&"des_hijos", 0) < c.get_child_count():
				return true
	return false


# ---------------------------------------------------------------- venirse abajo

## El edificio al que pertenece un golpe (lo arma la primera vez, siguiendo las paredes que se tocan).
func edificio_del(g: Dictionary) -> Dictionary:
	if g.has("caja") or g.has("valle"):
		return {}
	for r: Dictionary in edificios:
		if (r["t"] * AABB(Vector3.ZERO, r["tam"])).grow(1.0).has_point(g["p"]):
			for c: Array in r["cajas"]:
				if AABB(-c[1] * 0.5, c[1]).grow(1.0).has_point(c[0].affine_inverse() * g["p"]):
					return r
	var r := _armar(g)
	for x: Dictionary in edificios:
		if not r.is_empty() and x["id"] == r["id"]:
			return x
	if not r.is_empty():
		edificios.append(r)
	return r


func _armar(g: Dictionary) -> Dictionary:
	var cajas: Array = []
	var vistas := {}
	var frente: Array = [AABB(g["p"], Vector3.ZERO).grow(0.4)]
	var todo := AABB(g["p"], Vector3.ZERO)
	var base: float = g.get("y0", MundoVivo.altura(g["p"]))
	var demas := false
	while not frente.is_empty() and not demas:
		var a: AABB = frente.pop_back()
		# (se busca más ancho: en el centro del golpe ya no queda choque, está el agujero)
		for c in cuerpos_en(a.grow(1.6) if cajas.is_empty() else a, 1 | 4):
			if not c is StaticBody3D or not vale(c):
				continue
			for x: Array in enteras(c):
				var m := _caja_mundo(x)
				if vistas.has(x[0]) or not m.intersects(a) or m.end.y < base + 1.7:
					continue
				vistas[x[0]] = true
				cajas.append(x)
				todo = todo.merge(m)
				frente.append(m.grow(0.25))
				if cajas.size() > 160 or maxf(todo.size.x, todo.size.z) > 48.0:
					demas = true
					break
			if demas:
				break
	if cajas.is_empty():
		return {}
	# el rectángulo del edificio, girado como la pared del golpe
	var n: Vector3 = g["n"] if absf(g["n"].y) < 0.5 else Vector3(g["e"].x, 0, g["e"].z).normalized()
	var giro := Basis(Vector3.UP.cross(n).normalized(), Vector3.UP, n)
	var caja := AABB()
	for k in cajas.size():
		var c: Array = cajas[k]
		var l: AABB = Transform3D(giro.inverse() * c[0].basis, giro.inverse() * c[0].origin) * AABB(-c[1] * 0.5, c[1])
		caja = l if k == 0 else caja.merge(l)
	caja = AABB(Vector3(caja.position.x, base, caja.position.z), Vector3(caja.size.x, caja.end.y - base, caja.size.z))
	var hay: bool = cajas.size() >= 3 and not demas and minf(caja.size.x, caja.size.z) > 1.6 and caja.size.y > 1.9
	return {"t": Transform3D(giro, giro * caja.position), "tam": caja.size, "cajas": cajas, "m": g["m"],
		"id": hash(Vector3i((giro * caja.get_center()).round())) & 0xffffff, "caido": false, "cae": hay}


## [metros de pared que faltan, metros que había]
func perdida(r: Dictionary) -> Array:
	var zona: AABB = (r["t"] * AABB(Vector3.ZERO, r["tam"])).grow(0.5)
	var cerca: Array = []
	for i in golpes.size():
		if not golpes[i].has("caja") and zona.intersects(hoyos[i].aabb()):
			cerca.append(hoyos[i])
	var faltan := 0
	var total := 0
	var base: float = r["t"].origin.y
	for c: Array in r["cajas"]:
		var b: Basis = c[0].basis
		if absf(b.y.y) < 0.9 or c[1].y < 1.0 or maxf(c[1].x, c[1].z) < 0.7:
			continue
		var en_x: bool = c[1].x >= c[1].z
		var largo: float = c[1].x if en_x else c[1].z
		var nu := maxi(1, roundi(largo / 0.4))
		for i in nu:
			var u := ((i + 0.5) / nu - 0.5) * largo
			var q: Vector3 = c[0] * (Vector3(u, 0, 0) if en_x else Vector3(0, 0, u))
			for k in 5:
				q.y = base + 0.3 + k * 0.5
				if absf(q.y - c[0].origin.y) > c[1].y / 2.0:
					continue
				total += 1
				for h: RefCounted in cerca:
					if h.dentro(h.a_plano(q)):
						faltan += 1
						break
	return [faltan, total]


## Los golpes del derrumbe: un tajo parejo arriba y muñones dentados abajo. (Los calcula quien lo decide y los manda.)
func golpes_derrumbe(r: Dictionary, semilla: int) -> Array:
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	var t: Transform3D = r["t"]
	var tam: Vector3 = r["tam"]
	var suelo := t.origin.y
	var corte := minf(1.9, tam.y * 0.6)
	var alto := tam.y + 3.0
	var l: Array = [{"p": t * Vector3(tam.x / 2.0, (corte + alto) / 2.0, tam.z / 2.0), "n": Vector3.UP, "e": t.basis * Vector3(0, 0, -1), "r": 1.0,
		"s": azar.randi() & 0xffffff, "m": r["m"], "f": (alto - corte) / 2.0, "caja": [tam.x / 2.0 + 0.9, tam.z / 2.0 + 0.9]}]
	for c: Array in r["cajas"]:
		var x: Vector3 = c[1]
		var largo := maxf(x.x, x.z)
		if absf(c[0].basis.y.y) < 0.9 or x.y < 1.0 or largo < 0.5 or l.size() > 90 or c[0].origin.y - x.y / 2.0 > suelo + corte - 0.1:
			continue
		var en_x := x.x >= x.z
		var trozos := maxi(1, roundi(largo / azar.randf_range(3.0, 5.0)))
		for k in trozos:
			var u := ((k + 0.5) / trozos - 0.5) * largo
			var p: Vector3 = c[0] * (Vector3(u, 0, 0) if en_x else Vector3(0, 0, u))
			p.y = suelo + 1.0
			var n: Vector3 = c[0].basis * (Vector3(0, 0, 1) if en_x else Vector3(1, 0, 0))
			l.append({"p": p, "n": Vector3(n.x, 0, n.z).normalized(), "r": 1.0, "s": azar.randi() & 0xffffff, "m": r["m"],
				"f": minf(x.x, x.z) / 2.0 + 0.2, "valle": [largo / trozos / 2.0 + 0.03, suelo + azar.randf_range(0.12, 0.7), suelo + corte + 0.05]})
	return l


## ¿Es una pieza plana de arriba (un techo)? Esas caen enteras.
static func _es_losa(n: MeshInstance3D, a: AABB, base: float) -> bool:
	var m: AABB = n.global_transform * n.mesh.get_aabb()
	return m.size.y < 1.6 and m.size.x * m.size.z > 1.2 and m.position.y > base + 1.6 and a.encloses(m)


## Lo que se ve caer: las paredes enteras y las piezas planas de arriba. Se llama ANTES de cortar nada.
func piezas_que_caen(r: Dictionary, ruina: Node3D) -> void:
	var a: AABB = (r["t"] * AABB(Vector3.ZERO, r["tam"])).grow(0.4)
	var base: float = r["t"].origin.y
	var cuantas := 0
	for n in _mallas_en(a):
		if cuantas >= 14 or not n is MeshInstance3D or not _vale_malla(n) or n.name == &"Canto":
			continue
		if _es_losa(n, a, base):
			ruina.pieza(n.mesh, n.material_override if n.material_override else n.get_active_material(0) if n.mesh.get_surface_count() == 1 else null, n.global_transform, false)
			cuantas += 1
	_piezas_pared(r, ruina)


## Las paredes que se vuelcan. Se hacen con los triángulos de verdad del edificio (su pintura, sus ventanas y los
## agujeros que ya tenía); si no se encuentra ninguno, con cajas lisas del material.
func _piezas_pared(r: Dictionary, ruina: Node3D) -> void:
	if not _piezas.has(r["id"]):
		preparar_piezas(r)
	var d: Dictionary = _piezas[r["id"]]
	_piezas.erase(r["id"])
	Hilos.esperar(d["tarea"])
	var hechas: Array = d["hechas"]
	if not hechas.is_empty():
		for x: Array in hechas:
			ruina.pieza(x[1], null, x[0], true)
		return
	var piel: String = {"ladrillo": "ladrillo", "madera": "tabla", "tronco": "tronco", "chapa": "chapa_techo"}.get(r["m"], "hormigon")
	for c: Array in d["cajas"]:
		var b := Malla.new()
		b.caja(piel, Vector3.ZERO, c[1], Color.WHITE)
		ruina.pieza(b.hacer(), null, c[0], true)


## Empieza a armar en otro hilo las paredes que van a caer. Se llama cuando el edificio cruje: sobra un segundo.
func preparar_piezas(r: Dictionary) -> void:
	if _piezas.has(r["id"]):
		return
	var a: AABB = (r["t"] * AABB(Vector3.ZERO, r["tam"])).grow(0.4)
	var cajas: Array = []
	for c: Array in r["cajas"]:
		if c[1].y >= 1.2 and maxf(c[1].x, c[1].z) >= 1.0 and minf(c[1].x, c[1].z) <= 0.8 and cajas.size() < 24:
			cajas.append(c)
	var mallas: Array = []  # [malla, dónde, materiales]
	for n in _mallas_en(a):
		if n is MultiMeshInstance3D:
			var mm: MultiMesh = n.multimesh
			if not vale(n) or not n.is_visible_in_tree() or mm == null or mm.mesh == null or not str(n.name).begins_with("P_"):
				continue
			var caja := mm.mesh.get_aabb()
			for i in mm.instance_count:
				var t: Transform3D = n.global_transform * mm.get_instance_transform(i)
				if absf(t.basis.determinant()) > 0.0001 and (t * caja).intersects(a):
					mallas.append([mm.mesh, t, _materiales(mm.mesh, n.material_override)])
		elif n is MeshInstance3D and n.name != &"Canto" and _vale_malla(n) and not _es_losa(n, a, r["t"].origin.y):
			var mats := _materiales(n.mesh, n.material_override)
			if n.material_override == null:
				for s in mats.size():
					mats[s] = n.get_active_material(s)
			mallas.append([n.mesh, n.global_transform, mats])
	var d := {"cajas": cajas, "mallas": mallas, "hechas": [], "piso": r["t"].origin.y + 0.06}
	d["tarea"] = WorkerThreadPool.add_task(_repartir_paredes.bind(d))
	_piezas[r["id"]] = d


static func _materiales(m: Mesh, encima: Material) -> Array:
	var l: Array = []
	for s in m.get_surface_count():
		l.append(encima if encima else m.surface_get_material(s))
	return l


## (en otro hilo) Cada triángulo va a la pared en la que está su centro.
static func _repartir_paredes(d: Dictionary) -> void:
	var cajas: Array = d["cajas"]
	var datos: Array = []  # por pared: superficies ya en el sitio de la pared
	for c in cajas:
		datos.append([])
	for x: Array in d["mallas"]:
		var copia: Array = Malla.copia(x[0])
		var t: Transform3D = x[1]
		var cerca: Array = []  # [cuál, de la malla a la pared, medio tamaño]
		var caja: AABB = t * (x[0] as Mesh).get_aabb()
		for k in cajas.size():
			if _caja_mundo(cajas[k]).grow(0.3).intersects(caja):
				var medio: Vector3 = cajas[k][1] * 0.5
				var en_x := medio.x >= medio.z
				cerca.append([k, (cajas[k][0] as Transform3D).affine_inverse() * t, medio + Vector3(0.1 if en_x else 0.3, 0.15, 0.3 if en_x else 0.1)])
		if cerca.is_empty():
			continue
		for s in copia.size():
			var listas: Array = copia[s][0]
			var v: PackedVector3Array = listas[Mesh.ARRAY_VERTEX]
			var ix := PackedInt32Array()
			if listas[Mesh.ARRAY_INDEX] != null and listas[Mesh.ARRAY_INDEX].size() > 0:
				ix = listas[Mesh.ARRAY_INDEX]
			else:
				ix = PackedInt32Array(range(v.size()))
			var suyos := {}
			for i in range(0, ix.size() - 2, 3):
				var m := (v[ix[i]] + v[ix[i + 1]] + v[ix[i + 2]]) / 3.0
				if (t * m).y < d["piso"]:
					continue
				for w: Array in cerca:
					var p: Vector3 = ((w[1] as Transform3D) * m).abs()
					var medio: Vector3 = w[2]
					if p.x <= medio.x and p.y <= medio.y and p.z <= medio.z:
						if not suyos.has(w[0]):
							suyos[w[0]] = [[], w[1]]
						suyos[w[0]][0].append_array([ix[i], ix[i + 1], ix[i + 2]])
						break
			for k: int in suyos:
				var sal := Cortador.Salida.new()
				sal.empezar(listas)
				sal.i = PackedInt32Array(suyos[k][0])
				datos[k].append([_mover(sal.listas(), suyos[k][1]), x[2][s] if s < x[2].size() else copia[s][1]])
	for k in cajas.size():
		if not datos[k].is_empty():
			var t := {}
			RoturaCasa.hacer_malla(t, datos[k])
			d["hechas"].append([cajas[k][0], t["nueva"]])


static func _mover(listas: Array, t: Transform3D) -> Array:
	listas[Mesh.ARRAY_VERTEX] = t * (listas[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var giro := t.basis.orthonormalized()
	if listas[Mesh.ARRAY_NORMAL] != null:
		listas[Mesh.ARRAY_NORMAL] = Transform3D(giro, Vector3.ZERO) * (listas[Mesh.ARRAY_NORMAL] as PackedVector3Array)
	if listas[Mesh.ARRAY_TANGENT] != null:
		var l: PackedFloat32Array = listas[Mesh.ARRAY_TANGENT]
		for i in range(0, l.size() - 3, 4):
			var q := giro * Vector3(l[i], l[i + 1], l[i + 2])
			l[i] = q.x
			l[i + 1] = q.y
			l[i + 2] = q.z
		listas[Mesh.ARRAY_TANGENT] = l
	return listas


func _ruina(r: Dictionary) -> Node3D:
	var n := Ruina.new()
	n.name = "Ruina_%d" % r["id"]
	mundo.modulo("destruccion").add_child(n)
	n.preparar(r)
	_ruinas[r["id"]] = n
	var ef: Node3D = mundo.modulo("destruccion").efectos
	if ef:
		ef.asentar(n, false)
	return n


## Se viene abajo. d: {"edificio", "golpes", "semilla"}
func derrumbar(d: Dictionary, efectos: Node3D) -> Node3D:
	var r: Dictionary = d["edificio"]
	var mio := {}
	for x in edificios:
		if x["id"] == r["id"]:
			mio = x
	if mio.is_empty():
		mio = r.duplicate()
		edificios.append(mio)
	if mio["caido"]:
		return null
	mio["caido"] = true
	var n := Ruina.new()
	n.name = "Ruina_%d" % r["id"]
	mundo.modulo("destruccion").add_child(n)
	n.preparar(mio)
	_ruinas[r["id"]] = n
	if efectos:
		piezas_que_caen(mio, n)
		efectos.derrumbe(n, 0, d["semilla"])
		n.quitar_piezas()
	golpear(d["golpes"])
	if efectos:
		efectos.asentar(n, true)
	return n


# ---------------------------------------------------------------- guardar

func guardar() -> Dictionary:
	return {"golpes": golpes, "edificios": edificios}


func cargar(d: Dictionary) -> void:
	for g: Dictionary in d.get("golpes", []):
		agregar(g)
	edificios = d.get("edificios", [])
