class_name DecoradorMuebles
extends RefCounted
## DECORADOR: decide qué muebles van en una habitación y dónde (solo cuentas: no crea nodos, así puede ir en otro hilo).
## Recibe el diccionario "hab" del contrato y deja la lista en "puestos":
##   {"id", "t": Transform3D (en el espacio del edificio), "chico": bool, "suelto": bool, "abierto": bool, "volcado": bool}
## Reglas: las puertas quedan libres (0,9 m), todo lo que se abre tiene sitio delante, nada alto tapa una ventana y
## siempre se puede ir andando de una puerta a otra y hasta el frente de cada mueble.

const FONDO_PUERTA := 0.95
const CELDA := 0.2
const GIRO := {"n": 0.0, "s": PI, "e": -PI / 2, "o": PI / 2}
const OPUESTO := {"n": "s", "s": "n", "e": "o", "o": "e"}
const HACIA := {"n": Vector2(0, 1), "s": Vector2(0, -1), "e": Vector2(-1, 0), "o": Vector2(1, 0)}  # de la pared al cuarto

var hab: Dictionary
var r := RandomNumberGenerator.new()
var rect: Rect2
var y0 := 0.0
var alto := 2.6
var riqueza := 0.4
var estado := 0.2
var puestos: Array[Dictionary] = []
var _planta: Array = []  # [Rect2, puede pisarse]
var _frentes: Array = []  # Rect2 que deben quedar libres
var _reservas: Array[Rect2] = []  # puertas y huecos
var _metas: Array[Vector2] = []  # puntos a los que hay que poder llegar
var _muro := {"n": [], "s": [], "e": [], "o": []}  # tramos ocupados [a, b, y0, y1]
var _usado := {}  # índice del mueble -> rectángulos ya usados encima
var _infla := 0.42
var _margen := 0.0  # lo que el cuerpo no puede arrimarse a la pared (0 = no se cuenta: así se amuebló siempre)


func planear(p_hab: Dictionary) -> Array[Dictionary]:
	hab = p_hab
	rect = hab["rect"]
	y0 = hab.get("y", 0.0)
	alto = hab.get("alto", 2.6)
	riqueza = hab.get("riqueza", 0.4)
	estado = hab.get("estado", 0.2)
	r.seed = hash("%d_muebles" % int(hab.get("semilla", 0)))
	_infla = 0.42 if minf(rect.size.x, rect.size.y) > 2.4 else 0.3
	for p in hab.get("puertas", []):
		var pos: Vector2 = p["pos"]
		var l := _lado_de(pos)
		var a: float = p.get("ancho", 0.9) / 2.0
		var u := _u(l, pos)
		_muro[l].append([u - a - 0.1, u + a + 0.1, 0.0, 2.2])
		_reservas.append(_banda(l, u - a - 0.06, u + a + 0.06, 0.0, FONDO_PUERTA))
		_metas.append(_punto(l, u, 0.5))
	for v in hab.get("ventanas", []):
		var pos: Vector2 = v["pos"]
		var l := _lado_de(pos)
		var a: float = v.get("ancho", 1.1) / 2.0
		_muro[l].append([_u(l, pos) - a, _u(l, pos) + a, v.get("alfeizar", 0.95), 2.35])
	for h in hab.get("huecos", []):
		_reservas.append(h)
	if hab.has("muebles"):  # ya elegidos uno por uno: [cuál, x, z, giro, cuánto sube]
		for m in hab["muebles"]:
			_anotar(m[0], Vector2(m[1], m[2]), deg_to_rad(m[3]), m[4] if m.size() > 4 else 0.0)
		return puestos
	var f := "_" + String(hab.get("tipo", "deposito"))
	if has_method(f):
		call(f)
	else:
		_deposito()
	_desorden()
	return puestos


# ---------------------------------------------------------------- cuentas de paredes

func _lado_de(p: Vector2) -> String:
	var d := {"n": absf(p.y - rect.position.y), "s": absf(p.y - rect.end.y), "o": absf(p.x - rect.position.x), "e": absf(p.x - rect.end.x)}
	var mejor := "n"
	for l in d:
		if d[l] < d[mejor]:
			mejor = l
	return mejor


func _u(l: String, p: Vector2) -> float:
	return p.x if l in ["n", "s"] else p.y


func _largo(l: String) -> Vector2:
	return Vector2(rect.position.x, rect.end.x) if l in ["n", "s"] else Vector2(rect.position.y, rect.end.y)


func _punto(l: String, u: float, d: float) -> Vector2:
	match l:
		"n": return Vector2(u, rect.position.y + d)
		"s": return Vector2(u, rect.end.y - d)
		"o": return Vector2(rect.position.x + d, u)
	return Vector2(rect.end.x - d, u)


func _banda(l: String, a: float, b: float, d0: float, d1: float) -> Rect2:
	var p := _punto(l, a, d0)
	var q := _punto(l, b, d1)
	return Rect2(p, Vector2.ZERO).expand(q)


## Lo que ocupa en planta un mueble en el origen con ese giro.
static func huella(id: String, giro: float) -> Rect2:
	var m: Array = MueblesMedidas.M[id]
	var a := Vector2(m[1].x, m[1].z)
	var b := a + Vector2(m[2].x, m[2].z)
	var f := Rect2(_rota(a, giro), Vector2.ZERO)
	for q in [Vector2(b.x, a.y), b, Vector2(a.x, b.y)]:
		f = f.expand(_rota(q, giro))
	return f


static func _rota(p: Vector2, g: float) -> Vector2:  # giro alrededor de Y, en (x, z)
	return Vector2(p.x * cos(g) + p.y * sin(g), -p.x * sin(g) + p.y * cos(g))


func _mide(id: String) -> Vector3:
	return MueblesMedidas.M[id][2]


func uno(lista: Array) -> String:
	return lista[r.randi() % lista.size()]


## Elige según lo rico que es el sitio: la lista va de lo más pobre a lo más caro.
func segun(lista: Array) -> String:
	var k := clampf(riqueza + r.randf_range(-0.35, 0.35), 0.0, 0.999)
	return lista[int(k * lista.size())]


func suerte(p: float) -> bool:
	return r.randf() < p


func area() -> float:
	return rect.size.x * rect.size.y


# ---------------------------------------------------------------- poner cosas

func _anotar(id: String, pos: Vector2, giro: float, sube := 0.0, extra := {}) -> int:
	var d := {"id": id, "t": Transform3D(Basis(Vector3.UP, giro), Vector3(pos.x, y0 + sube, pos.y)), "giro": giro, "pos": pos,
		"chico": false, "suelto": false, "abierto": false, "volcado": false}
	d.merge(extra, true)
	puestos.append(d)
	return puestos.size() - 1


## ¿Cabe esta huella? tope: altura del mueble. frente: metros libres que pide delante (hacia "dir").
func _cabe(f: Rect2, tope: float, dir: Vector2, frente: float) -> bool:
	if not rect.grow(0.005).encloses(f):
		return false
	var g := f.grow(-0.01)
	for z in _reservas:
		if z.intersects(g):
			return false
	for p in _planta:
		if p[0].intersects(g):
			return false
	for q in _frentes:
		if q.intersects(g):
			return false
	for l in _muro:  # ventanas: si está pegado a esa pared, no la tapa
		var cerca := _banda(l, _largo(l).x, _largo(l).y, 0.0, 0.3)
		if not cerca.intersects(g):
			continue
		var a := _u(l, g.position)
		var b := _u(l, g.end)
		for m in _muro[l]:
			if m[2] > 0.3 and b > m[0] and a < m[1] and tope > m[2] + 0.05 and m[2] < 2.0 and m[3] > 2.0:
				return false
	if frente > 0.0:
		var ff := _delante(f, dir, frente)
		if not rect.grow(0.02).encloses(ff):
			return false
		for p in _planta:
			if p[0].intersects(ff.grow(-0.02)):
				return false
	return true


func _delante(f: Rect2, dir: Vector2, d: float) -> Rect2:
	var c := f
	if dir.x > 0.5:
		c = Rect2(f.end.x, f.position.y, d, f.size.y)
	elif dir.x < -0.5:
		c = Rect2(f.position.x - d, f.position.y, d, f.size.y)
	elif dir.y > 0.5:
		c = Rect2(f.position.x, f.end.y, f.size.x, d)
	else:
		c = Rect2(f.position.x, f.position.y - d, f.size.x, d)
	return c


## ¿Se sigue pudiendo ir de cada puerta a las demás y a cada frente?
func _hay_paso(nuevo: Rect2, meta: Variant) -> bool:
	var metas: Array[Vector2] = _metas.duplicate()
	if meta != null:
		metas.append(meta)
	if metas.size() < 2:
		return true
	var nx := maxi(1, int(rect.size.x / CELDA))
	var nz := maxi(1, int(rect.size.y / CELDA))
	var paso := Vector2(rect.size.x / nx, rect.size.y / nz)
	var tapa := PackedByteArray()
	tapa.resize(nx * nz)
	var cosas := [nuevo]
	for p in _planta:
		if not p[1]:
			cosas.append(p[0])
	for c in cosas:
		var g: Rect2 = c.grow(_infla)
		var a := ((g.position - rect.position) / paso - Vector2(0.5, 0.5)).ceil()
		var b := ((g.end - rect.position) / paso - Vector2(0.5, 0.5)).floor()
		for i in range(maxi(0, int(a.x)), mini(nx - 1, int(b.x)) + 1):
			for j in range(maxi(0, int(a.y)), mini(nz - 1, int(b.y)) + 1):
				tapa[i + j * nx] = 1
	if _margen > 0.0:
		var libre := rect.grow(-_margen)
		for i in nx * nz:
			if not libre.has_point(rect.position + (Vector2(i % nx, i / nx) + Vector2(0.5, 0.5)) * paso):
				tapa[i] = 1
	var ini := _celda_de(metas[0], paso, nx, nz)
	var cola := PackedInt32Array([_libre(ini, tapa, nx, nz)])
	if cola[0] < 0:
		return false
	tapa[cola[0]] = 2
	var k := 0
	while k < cola.size():
		var c := cola[k]
		k += 1
		var x := c % nx
		var z := c / nx
		if x > 0 and tapa[c - 1] == 0:
			tapa[c - 1] = 2
			cola.append(c - 1)
		if x < nx - 1 and tapa[c + 1] == 0:
			tapa[c + 1] = 2
			cola.append(c + 1)
		if z > 0 and tapa[c - nx] == 0:
			tapa[c - nx] = 2
			cola.append(c - nx)
		if z < nz - 1 and tapa[c + nx] == 0:
			tapa[c + nx] = 2
			cola.append(c + nx)
	for m in metas:
		var c := _celda_de(m, paso, nx, nz)
		var bien := false
		for dx in [0, -1, 1]:
			for dz in [0, -1, 1]:
				var x: int = c % nx + dx
				var z: int = c / nx + dz
				if x >= 0 and z >= 0 and x < nx and z < nz and tapa[x + z * nx] == 2:
					bien = true
		if not bien:
			return false
	return true


func _celda_de(p: Vector2, paso: Vector2, nx: int, nz: int) -> int:
	var c := (p - rect.position) / paso
	return clampi(int(c.x), 0, nx - 1) + clampi(int(c.y), 0, nz - 1) * nx


func _libre(c: int, tapa: PackedByteArray, nx: int, nz: int) -> int:
	for dx in [0, -1, 1, -2, 2]:
		for dz in [0, -1, 1, -2, 2]:
			var x: int = c % nx + dx
			var z: int = c / nx + dz
			if x >= 0 and z >= 0 and x < nx and z < nz and tapa[x + z * nx] == 0:
				return x + z * nx
	return -1


## Contra una pared. op: "lados" (Array), "cerca" (Vector2), "lejos" (Vector2), "frente" (m), "giro" (extra), "centro" (bool), "sube".
## Devuelve el índice en "puestos", o -1 si no cabe.
func pared(id: String, op := {}) -> int:
	var lados: Array = op.get("lados", ["n", "s", "e", "o"])
	var frente: float = op.get("frente", 0.55 if MueblesNuevos.guarda(id) else 0.0)
	var opciones := []
	for l in lados:
		var g: float = GIRO[l] + op.get("giro", 0.0)
		var h := huella(id, g)
		var largo := _largo(l)
		var a: float = largo.x - _u(l, h.position) + 0.02
		var b: float = largo.y - _u(l, h.end) - 0.02
		if b < a:
			continue
		var n := maxi(1, int((b - a) / 0.12))
		for i in n + 1:
			var u: float = lerpf(a, b, float(i) / n)
			var p := Vector2.ZERO
			match l:
				"n": p = Vector2(u, rect.position.y - h.position.y + 0.02)
				"s": p = Vector2(u, rect.end.y - h.end.y - 0.02)
				"o": p = Vector2(rect.position.x - h.position.x + 0.02, u)
				"e": p = Vector2(rect.end.x - h.end.x - 0.02, u)
			var nota := r.randf() * 0.5
			if op.has("cerca"):
				nota -= p.distance_to(op["cerca"]) * 2.0
			elif op.has("lejos"):
				nota += p.distance_to(op["lejos"]) * 1.0
			elif op.get("centro", false):
				nota -= absf(u - (a + b) / 2.0) * 2.0
			else:  # a los rincones, o pegado a otro mueble
				if i == 0 or i == n:
					nota += 0.6
				var lleno := Rect2(h.position + p, h.size).grow(0.06)
				for q in _planta:
					if q[0].intersects(lleno):
						nota += 0.45
						break
			opciones.append([nota, l, p, g, Rect2(h.position + p, h.size)])
	opciones.sort_custom(func(x, y): return x[0] > y[0])
	var tope: float = _mide(id).y + op.get("sube", 0.0)
	var pruebas := 0
	for o in opciones:
		var dir := _rota(Vector2(0, 1), o[3])
		if not _cabe(o[4], tope, dir, frente):
			continue
		pruebas += 1
		if pruebas > 14:
			break
		var meta: Variant = null
		if frente > 0.0:
			meta = _delante(o[4], dir, _infla + 0.12).get_center() + dir * (_infla + 0.12) * 0.5
		if not _hay_paso(o[4], meta):
			continue
		return _fijar(id, o[2], o[3], o[4], tope, meta, dir, frente, op)
	return -1


func _fijar(id: String, p: Vector2, g: float, h: Rect2, tope: float, meta: Variant, dir: Vector2, frente: float, op: Dictionary) -> int:
	_planta.append([h, false])
	if frente > 0.0:
		_frentes.append(_delante(h, dir, frente))
		if meta != null and not _metas.is_empty():
			_metas.append(meta)
	for l in _muro:
		if _banda(l, _largo(l).x, _largo(l).y, 0.0, 0.18).intersects(h):
			_muro[l].append([_u(l, h.position), _u(l, h.end), 0.0, tope])
	var extra: Dictionary = op.get("extra", {}).duplicate()
	extra["planta"] = _planta.size() - 1
	return _anotar(id, p, g, op.get("sube", 0.0), extra)


## En medio del cuarto (o cerca de "punto"). sentarse: hay que poder llegar andando al lado de la silla (+Z).
func centro(id: String, punto: Variant = null, giro: Variant = null, holgura := 0.0, sentarse := false) -> int:
	var c: Vector2 = punto if punto != null else rect.get_center()
	var g0: float = giro if giro != null else (0.0 if rect.size.x >= rect.size.y else PI / 2)
	for k in 26:
		var d := 0.0 if k == 0 else 0.12 * (1 + k / 5)
		var p := c + Vector2.from_angle(k * 2.4) * d
		var g: float = g0 if giro != null or k % 2 == 0 else g0 + PI / 2
		var h := huella(id, g)
		h.position += p
		var meta: Variant = p + _rota(Vector2(0, _mide(id).z / 2.0 + _infla + 0.08), g) if sentarse else null
		if not _cabe(h.grow(holgura), _mide(id).y, Vector2.DOWN, 0.0):
			continue
		_margen = 0.34 if sentarse else 0.0
		var pasa := _hay_paso(h, meta)
		_margen = 0.0
		if not pasa:
			continue
		var i := _fijar(id, p, g, h, _mide(id).y, null, Vector2.DOWN, 0.0, {})
		if meta != null and not _metas.is_empty():
			_metas.append(meta)  # (lo que venga después tampoco la encierra)
		return i
	return -1


## Alfombras y felpudos: no estorban.
func suelo(id: String, p: Vector2, giro := 0.0) -> int:
	var h := huella(id, giro)
	h.position += p
	p += (rect.position - h.position).max(Vector2.ZERO) - (h.end - rect.end).max(Vector2.ZERO)
	h = huella(id, giro)
	h.position += p
	if not rect.grow(0.01).encloses(h):
		return -1
	for z in hab.get("huecos", []):
		if z.intersects(h):
			return -1
	return _anotar(id, p, giro, 0.0, {"piso": true})


## Sillas alrededor de una mesa, mirándola. Cuentan como cosas sueltas (se empujan).
func sillas(mesa: int, ids: Array, cuantas: int) -> Array:
	var hechas := []
	if mesa < 0:
		return hechas
	var m := puestos[mesa]
	var t := _mide(m["id"])
	var sitios := []
	if t.x > 1.05:
		sitios = [[Vector2(-0.3, 1), t.z], [Vector2(0.3, -1), t.z], [Vector2(0.3, 1), t.z], [Vector2(-0.3, -1), t.z], [Vector2(1, 0), t.x], [Vector2(-1, 0), t.x]]
	else:
		sitios = [[Vector2(0, 1), t.z], [Vector2(0, -1), t.z], [Vector2(1, 0), t.x], [Vector2(-1, 0), t.x]]
	for s in sitios:
		if hechas.size() >= cuantas:
			break
		var eje := Vector2(0, signf(s[0].y)) if absf(s[0].y) > 0.5 else Vector2(signf(s[0].x), 0)
		var id := uno(ids)
		var c: Vector2 = eje * (s[1] / 2.0 + 0.16 + r.randf() * 0.12)
		if eje.y != 0.0:
			c.x = s[0].x
		var p: Vector2 = m["pos"] + _rota(c, m["giro"])
		var mira := _rota(-eje, m["giro"])
		var g := atan2(mira.x, mira.y) + r.randf_range(-0.2, 0.2) * (1.0 + estado)
		if _silla_en(id, p, g, m.get("planta", -1)):
			hechas.append(puestos.size() - 1)
	return hechas


## Una silla (o banqueta) en un punto exacto; "salvo": huella que sí puede pisar (la mesa).
func _silla_en(id: String, p: Vector2, g: float, salvo := -1) -> bool:
	var h := huella(id, g)
	h.position += p
	if not rect.grow(-0.02).encloses(h):
		return false
	for z in _reservas:
		if z.intersects(h):
			return false
	for i in _planta.size():
		if i != salvo and _planta[i][0].intersects(h.grow(-0.02)):
			return false
	_planta.append([h, true])  # se puede apartar: no corta el paso
	_anotar(id, p, g, 0.0, {"suelto": true, "silla": true})
	return true


## Encima de un mueble. op: "x","z" (0..1 dentro del rectángulo libre), "giro", "suelto" (por defecto sí).
func sobre(base: int, id: String, op := {}) -> int:
	if base < 0:
		return -1
	var b := puestos[base]
	if not MueblesSuperficies.APOYO.has(b["id"]) or b["volcado"]:
		return -1
	var ap: Array = MueblesSuperficies.APOYO[b["id"]]
	var zona: Rect2 = ap[1].grow(-0.015)
	if y0 + ap[0] + _mide(id).y > y0 + alto:
		return -1
	var usado: Array = _usado.get_or_add(base, [])
	for k in 14:
		var g: float = op.get("giro", 0.0) + (r.randf_range(-0.35, 0.35) if op.get("suelto", true) else 0.0)
		var h := huella(id, g)
		if h.size.x > zona.size.x or h.size.y > zona.size.y:
			return -1
		var fx: float = op["x"] if op.has("x") and k < 3 else r.randf()
		var fz: float = op["z"] if op.has("z") and k < 3 else r.randf()
		var p := zona.position - h.position + Vector2(fx * (zona.size.x - h.size.x), fz * (zona.size.y - h.size.y))
		h.position += p
		if usado.any(func(q): return q.intersects(h.grow(0.01))):
			continue
		usado.append(h)
		var s := _anotar(id, b["pos"] + _rota(p, b["giro"]), b["giro"] + g, ap[0], {"chico": true, "suelto": op.get("suelto", true) and MueblesNuevos.es_suelto(id)})
		return s
	return -1


func varios_sobre(base: int, ids: Array, cuantos: int) -> void:
	var lista := ids.duplicate()
	for i in cuantos:
		if lista.is_empty():
			return
		sobre(base, lista.pop_at(r.randi() % lista.size()))


## Colgado de la pared, con la base a "sube" metros. op: "lados", "cerca".
func colgar(id: String, sube: float, op := {}) -> int:
	var t := _mide(id)
	var bajo: float = sube + MueblesMedidas.M[id][1].y
	if bajo + t.y > alto - 0.03:
		sube = alto - 0.05 - t.y - MueblesMedidas.M[id][1].y
		bajo = sube + MueblesMedidas.M[id][1].y
		if bajo < 0.0:
			return -1
	var mejor := []
	for l in op.get("lados", ["n", "s", "e", "o"]):
		var g: float = GIRO[l]
		var h := huella(id, g)
		var largo := _largo(l)
		var a: float = largo.x - _u(l, h.position) + 0.05
		var b: float = largo.y - _u(l, h.end) - 0.05
		var n := int((b - a) / 0.1)
		if n < 0:
			continue
		for i in n + 1:
			var u := a + (b - a) * (float(i) / maxi(1, n))
			var ua := u + _u(l, h.position)
			var ub := u + _u(l, h.end)
			var mal := false
			for m in _muro[l]:
				if ub + 0.04 > m[0] and ua - 0.04 < m[1] and bajo + t.y > m[2] and bajo < m[3] + 0.03:
					mal = true
					break
			if mal:
				continue
			var p := _punto(l, u, 0.012 + maxf(0.0, -MueblesMedidas.M[id][1].z))  # (el fondo toca la pared, no la atraviesa)
			var nota := r.randf() * 0.8 - absf(u - (a + b) / 2.0) * 0.15
			if op.has("cerca"):
				nota = r.randf() * 0.1 - p.distance_to(op["cerca"])
			if t.z > 0.12:  # sobresale: no encima de un hueco
				var hh := Rect2(h.position + p, h.size)
				if _reservas.any(func(z): return z.intersects(hh)) and bajo < 2.0:
					continue
			if mejor.is_empty() or nota > mejor[0]:
				mejor = [nota, l, p, g, ua, ub]
	if mejor.is_empty() or (op.has("cerca") and -mejor[0] > op.get("maximo", 99.0)):
		return -1
	_muro[mejor[1]].append([mejor[4], mejor[5], bajo, bajo + t.y])
	return _anotar(id, mejor[2], mejor[3], sube, {"colgado": true})


func techo(id: String, p: Variant = null) -> void:
	if hab.get("lampara", false):
		var c: Vector2 = p if p != null else rect.get_center()
		_anotar(id, c, r.randf() * TAU, alto - 0.01, {"colgado": true})


## Cosas por el suelo, pegadas a lo que haya o a las paredes.
func tirado(id: String, tumbado := false) -> int:
	for k in 12:
		var g := r.randf() * TAU
		var h := huella(id, g)
		var p := Vector2(r.randf_range(rect.position.x + 0.15, rect.end.x - 0.15), r.randf_range(rect.position.y + 0.15, rect.end.y - 0.15))
		if k < 8:  # mejor junto a una pared
			var l: String = ["n", "s", "e", "o"][r.randi() % 4]
			p = _punto(l, _u(l, p), 0.1 + maxf(h.size.x, h.size.y) / 2.0 + r.randf() * 0.4)
		h.position += p
		if not rect.encloses(h):
			continue
		if hab.get("huecos", []).any(func(z): return z.intersects(h)) or _planta.any(func(q): return q[0].intersects(h)):
			continue
		if _mide(id).y > 0.12:
			if _reservas.any(func(z): return z.intersects(h)):
				continue
			_planta.append([h, true])
		var i := _anotar(id, p, g, 0.0, {"chico": true, "suelto": MueblesNuevos.es_suelto(id)})
		if tumbado:
			volcar(i)
		return i
	return -1


## Tumba un mueble ya puesto (silla de espaldas, botella acostada, mesa de canto).
func volcar(i: int, eje := Vector3.RIGHT) -> void:
	var d := puestos[i]
	var m: Array = MueblesMedidas.M[d["id"]]
	var b := Basis(Vector3.UP, d["giro"]) * Basis(eje, -PI / 2 if r.randf() < 0.7 else PI / 2)
	var caja := Transform3D(b, Vector3.ZERO) * AABB(m[1], m[2])
	d["t"] = Transform3D(b, Vector3(d["t"].origin.x, y0 - caja.position.y + 0.005, d["t"].origin.z))
	d["volcado"] = true


func ventana_mas(cerca: Vector2) -> Vector2:
	var mejor := cerca
	var d := 99.0
	for v in hab.get("ventanas", []):
		if v["pos"].distance_to(cerca) < d:
			d = v["pos"].distance_to(cerca)
			mejor = v["pos"]
	return mejor


func puerta() -> Vector2:
	return hab["puertas"][0]["pos"] if not hab.get("puertas", []).is_empty() else rect.position


func _lado_puesto(i: int) -> String:
	return _lado_de(puestos[i]["pos"])


## Prueba ideas de una lista hasta que el cuarto quede lleno como pide su tamaño.
func rellenar(ids: Array, meta := 0.24) -> void:
	var lista := ids.duplicate()
	while not lista.is_empty():
		var ocupa := 0.0
		for p in _planta:
			ocupa += p[0].get_area()
		if ocupa / area() > meta:
			return
		pared(lista.pop_front())


func planta_junto_a_ventana() -> void:
	var p := segun(["planta_muerta", "planta_ficus", "planta_ficus"])
	pared(p, {"cerca": ventana_mas(rect.position)})


const CARTELES := ["cartel_cola", "cartel_formulario", "cartel_calla", "cartel_planta", "cartel_papa", "cartel_moneda", "cartel_dientes"]


func adornar(cuantos: int, ids: Array) -> void:
	var lista := ids.duplicate()
	for i in cuantos:
		if lista.is_empty():
			return
		var id: String = lista.pop_at(r.randi() % lista.size())
		colgar(id, 1.72 - _mide(id).y / 2.0)


# ---------------------------------------------------------------- las habitaciones

func _cocina() -> void:
	var ven := ventana_mas(rect.get_center())
	var azul := suerte(0.4)
	var pila := pared("mesada_pileta_celeste" if azul else "mesada_pileta", {"cerca": ven} if not hab.get("ventanas", []).is_empty() else {})
	var lp := _lado_puesto(pila) if pila >= 0 else "n"
	var pp: Vector2 = puestos[pila]["pos"] if pila >= 0 else rect.get_center()
	var coc := pared(segun(["cocina_dos_hornallas", "cocina_gas_ocre", "cocina_gas"]), {"cerca": pp, "frente": 0.55})
	var mes := pared("mesada_celeste" if azul else "mesada", {"cerca": pp})
	pared(segun(["heladera_verde", "heladera", "heladera_crema"]), {"cerca": pp})
	for k in 2 if riqueza > 0.4 else 1:
		colgar(uno(["alacena_celeste", "alacena_vidrio"]) if azul else uno(["alacena", "alacena_vidrio", "alacena_chica"]), 1.42, {"cerca": pp, "lados": [lp] if k == 0 else ["n", "s", "e", "o"]})
	if suerte(0.5):
		colgar("calefon", 1.35, {"cerca": pp, "maximo": 2.0})
	var mesa := -1
	if area() > 7.0:
		mesa = centro(segun(["mesa_hule_azul", "mesa_hule_rojo", "mesa_hule_flores", "mesa_madera"]))
	if mesa < 0:
		mesa = pared(uno(["mesa_plegable", "mesa_hule_azul"]))
	sillas(mesa, [segun(["taburete", "taburete_madera", "silla_cocina", "silla_roja", "silla_tapizada"])], 2 + int(area() / 7.0))
	varios_sobre(mesa, ["plato", "taza", "vaso_podstakan", "frasco_pepinos", "botella_leche", "tetera", "ajedrez", "nota_receta", "diario"], 4)
	varios_sobre(mes, ["tabla_cortar", "picadora", "samovar", "pila_platos", "frasco_remolacha", "olla", "libro_cocina"], 3)
	sobre(pila, uno(["pila_platos", "cacerola", "sarten"]))
	if coc >= 0 and puestos[coc]["id"] == "cocina_dos_hornallas":
		sobre(coc, "cacerola")
	if area() > 9.0:
		rellenar(["estante_conservas", "aparador" if riqueza > 0.35 else "barrica", "barrica"], 0.3)
	tirado("tacho_cocina")
	if suerte(0.6):
		tirado("bolsa_papas")
	if suerte(0.4):
		tirado("balde")
	colgar("radio_punto", 1.5)
	adornar(2, ["calendario", "cartel_papa", "cartel_cola", "reloj_pared"])
	techo("lampara_techo" if riqueza > 0.5 else "bombita_techo")


func _sala() -> void:
	var tele := -1
	var lejos := puerta()
	if suerte(0.55):
		tele = pared("mesa_tele", {"lejos": lejos})
		sobre(tele, uno(["televisor", "televisor_chico"]), {"suelto": false, "x": 0.5, "z": 0.4})
	else:
		tele = pared("televisor_patas", {"lejos": lejos, "frente": 0.6})
	var lt := _lado_puesto(tele) if tele >= 0 else "n"
	var pt: Vector2 = puestos[tele]["pos"] if tele >= 0 else rect.get_center()
	var op: String = OPUESTO[lt]
	var frente_tele := _punto(op, _u(op, pt), 0.45)
	var sofa := -1
	for id in [segun(["sofa_cama", "sofa_verde", "sofa_rojo"]), "sofa_verde", "sillon"]:
		sofa = pared(id, {"lados": [op], "cerca": frente_tele, "frente": 0.4})
		if sofa < 0:
			sofa = pared(id, {"cerca": frente_tele, "frente": 0.4})
		if sofa >= 0:
			break
	if sofa >= 0:
		var ps: Vector2 = puestos[sofa]["pos"]
		var ls := _lado_puesto(sofa)
		var medio := (ps + pt) / 2.0
		suelo(uno(["alfombra_roja", "alfombra_verde", "alfombra_azul"]), medio, puestos[sofa]["giro"])
		var rat := centro("mesa_ratona", ps + HACIA[ls] * 0.98, puestos[sofa]["giro"]) if area() > 13.0 else -1
		varios_sobre(rat, ["ajedrez", "vaso_podstakan", "taza", "diario", "libro_paciencia", "botella_verde", "nota_cola"], 3)
		colgar(uno(["alfombra_pared_roja", "alfombra_pared_verde", "alfombra_pared_azul", "alfombra_pared_osos"]), 1.02, {"lados": [ls], "cerca": ps})
	if rect.size.x * rect.size.y > 14.0:
		pared("mueble_pared" if riqueza > 0.35 and maxf(rect.size.x, rect.size.y) > 4.2 else "mueble_pared_chico")
	elif suerte(0.6):
		pared("mueble_pared_chico")
	pared(uno(["sillon", "sillon_verde", "sillon_rojo", "mecedora"]), {"cerca": pt.lerp(frente_tele, 0.5), "frente": 0.35})
	pared("lampara_pie")
	var ext := pared(segun(["estanteria_baja", "estanteria_baja", "comoda_clara", "piano"]))
	if ext >= 0:
		sobre(ext, uno(["radio_valvulas", "tocadiscos"]), {"suelto": false, "x": 0.25})
		varios_sobre(ext, ["matrioshkas", "planta_cactus", "planta_geranio", "frasco_nada", "libro_manual"], 2)
	rellenar(["estanteria_tomos", "vitrina_cristal" if riqueza > 0.4 else "estanteria", "reloj_pie", "estanteria_angosta", "sillon_verde", "estanteria"], 0.27)
	planta_junto_a_ventana()
	if suerte(0.35):
		tirado(uno(["guitarra", "acordeon"]))
	adornar(3, ["foto_familia", "cuadro_lago", "cuadro_tractor", "retrato_lider", "reloj_pared", "calendario", "diploma"])
	techo("lampara_techo")


func _comedor() -> void:
	var mesa := centro(uno(["mesa_comedor", "mesa_redonda", "mesa_comedor"]))
	if mesa < 0:
		mesa = pared("mesa_hule_rojo")
	if mesa >= 0:
		suelo(uno(["alfombra_roja", "alfombra_verde"]), puestos[mesa]["pos"], puestos[mesa]["giro"])
	sillas(mesa, [segun(["silla_cocina", "silla_roja", "silla_tapizada"])], 6)
	varios_sobre(mesa, ["samovar", "plato", "plato", "taza", "vaso_podstakan", "botella_verde", "frasco_pepinos", "nota_cuota"], 5)
	pared(segun(["aparador", "vitrina_cristal", "mueble_pared_chico"]))
	rellenar(["vitrina_cristal", "reloj_pie", "comoda", "estanteria_baja"], 0.28)
	planta_junto_a_ventana()
	colgar(uno(["alfombra_pared_roja", "alfombra_pared_osos"]), 1.0)
	adornar(3, ["cuadro_lago", "cuadro_tractor", "foto_familia", "cartel_papa", "reloj_pared"])
	techo("lampara_techo")


func _dormitorio() -> void:
	var grande := area() > 10.5 and suerte(0.6)
	var id := segun(["cama_doble_hierro", "cama_doble", "cama_doble"]) if grande else segun(["cama_deshecha", "cama_hierro", "cama_hierro_azul", "cama_madera"])
	var cama := _cama(id)
	if cama < 0:
		cama = _cama(uno(["cama_hierro", "cama_deshecha"]))
	if cama >= 0:
		var pc: Vector2 = puestos[cama]["pos"]
		for k in 2 if grande else 1:
			var m := pared(segun(["mesita_blanca", "mesita"]), {"cerca": pc - _rota(Vector2(0, 0.75), puestos[cama]["giro"]), "frente": 0.0})
			if k == 0:
				sobre(m, uno(["despertador", "lampara_mesa"]))
				sobre(m, uno(["vaso_podstakan", "libro_paciencia", "nota_carta", "botella_clara"]))
			else:
				sobre(m, "lampara_mesa", {"suelto": false})
		colgar(uno(["alfombra_pared_roja", "alfombra_pared_verde", "alfombra_pared_azul", "alfombra_pared_osos"]), 0.98, {"cerca": pc})
		suelo(uno(["alfombra_camino", "alfombra_azul", "alfombra_verde"]), pc + _rota(Vector2(_mide(id).x / 2.0 + 0.5, 0.3), puestos[cama]["giro"]), puestos[cama]["giro"] + PI / 2)
	pared(segun(["ropero_claro", "ropero", "ropero_espejo"]))
	var com := pared(segun(["baul", "comoda", "comoda_clara"]))
	varios_sobre(com, ["matrioshkas", "planta_cactus", "taza", "radio_valvulas", "libro_manual", "frasco_nada"], 2)
	rellenar(["escritorio_chico", "espejo_pie", "estanteria_angosta", "baul"], 0.36)
	if suerte(0.5):
		tirado(uno(["valija", "zapatos", "valija_abierta", "botas"]))
	adornar(2, ["foto_familia", "cuadro_lago", "calendario", "cartel_planta", "retrato_lider"])
	techo("lampara_techo")


## Una cama: de cabecera contra la pared o metida de lado en un rincón.
func _cama(id: String, op := {}) -> int:
	var modos := [{}, {"giro": PI / 2}, {"giro": -PI / 2}]
	if area() < 9.5:
		modos = [modos[1], modos[2], modos[0]]
	for m in modos:
		var o: Dictionary = op.duplicate()
		o.merge(m)
		o["frente"] = 0.0
		if not o.has("cerca"):
			o["lejos"] = puerta()
		var i := pared(id, o)
		if i >= 0:
			return i
	return -1


func _dormitorio_ninos() -> void:
	var cama := _cama("litera" if alto > 2.2 and suerte(0.6) else "cama_madera")
	if area() > 10.0:
		_cama(uno(["cuna", "cama_hierro_azul"]))
	var esc := pared("escritorio_chico", {"cerca": ventana_mas(rect.get_center())})
	if esc >= 0:
		_silla_en("silla_escolar", puestos[esc]["pos"] + _rota(Vector2(0, 0.5), puestos[esc]["giro"]), puestos[esc]["giro"] + PI, puestos[esc]["planta"])
		varios_sobre(esc, ["globo_terraqueo", "libro_manual", "lampara_escritorio", "abaco", "nota_cuota"], 3)
	pared(uno(["ropero_claro", "comoda_clara"]))
	suelo("tapiz_bebe", rect.get_center(), 0.0)
	rellenar(["estanteria_baja", "baul"], 0.33)
	for id in ["oso_peluche", "cubos_juguete", "pelota", "camion_juguete", "tractor_oruga_juguete", "caballito"]:
		if suerte(0.75):
			tirado(id)
	adornar(3, ["cartel_escuela", "cartel_dientes", "cartel_moneda", "foto_familia", "mapa_pared"])
	techo("lampara_techo")
	if cama < 0:
		pared("cuna")


func _bano() -> void:
	var lej := puerta()
	pared(segun(["inodoro_mochila", "inodoro_cadena"]), {"frente": 0.45})
	var lav := pared(segun(["lavabo_pie", "lavabo_pie"]), {"frente": 0.45})
	if area() > 3.2:
		var hecha := -1
		for g in [PI / 2, -PI / 2, 0.0]:
			hecha = pared("banera_patas", {"giro": g, "lejos": lej, "frente": 0.0})
			if hecha >= 0:
				break
		if hecha < 0:
			_ducha()
	else:
		_ducha()
	if lav >= 0:
		var pl: Vector2 = puestos[lav]["pos"]
		colgar(uno(["botiquin", "botiquin_rojo"]), 1.35, {"cerca": pl, "maximo": 1.2})
		colgar("espejo_bano", 1.2, {"cerca": pl, "maximo": 1.5})
	if area() > 4.0:
		pared("lavarropas")
	else:
		colgar(uno(["botiquin", "botiquin_rojo"]), 1.35)
	colgar("toallero", 1.4)
	colgar("diario_bano", 0.75)
	colgar("estante_bano", 1.45)
	tirado("cesto_ropa")
	tirado(uno(["palangana", "balde"]))
	if suerte(0.4):
		tirado("tabla_lavar")
	adornar(1, ["cartel_dientes", "cartel_calla"])
	techo("bombita_techo")


func _ducha() -> void:
	var i := pared("ducha", {"frente": 0.0})
	if i < 0:
		tirado("caldera_lavado")


func _recibidor() -> void:
	var p := puerta()
	colgar("perchero_pared", 0.75, {"cerca": p})
	pared("zapatero", {"cerca": p})
	var m := pared("mesa_telefono", {"cerca": p, "frente": 0.4})
	if m >= 0:
		sobre(m, uno(["telefono_disco", "telefono_rojo", "telefono_verde"]), {"suelto": false})
		colgar("espejo_recibidor", 1.1, {"cerca": puestos[m]["pos"], "maximo": 1.5})
	pared("paraguero", {"cerca": p})
	suelo("felpudo", _punto(_lado_de(p), _u(_lado_de(p), p), 0.4), GIRO[_lado_de(p)])
	colgar("medidor_luz", 1.6)
	for id in ["zapatos", "valenki", "botas"]:
		if suerte(0.7):
			tirado(id)
	if area() > 5.0:
		rellenar(["ropero_claro", "perchero_pie", "taburete"], 0.24)
	if suerte(0.3):
		tirado("trineo")
	adornar(2, ["cartel_calla", "cartel_formulario", "calendario", "retrato_lider"])
	techo("bombita_techo")


func _pasillo() -> void:
	suelo("alfombra_camino", rect.get_center(), 0.0 if rect.size.x > rect.size.y else PI / 2)
	colgar("medidor_luz", 1.6)
	colgar("radiador", 0.0)
	if minf(rect.size.x, rect.size.y) > 1.55:
		pared("zapatero")
		pared(uno(["estanteria_angosta", "mesa_telefono", "baul"]))
	if suerte(0.5):
		tirado(uno(["bici_vieja", "caja_carton", "trineo", "zapatos"]))
	adornar(3, CARTELES + ["foto_familia", "cuadro_lago", "reloj_pared"])
	techo("bombita_techo")


func _escalera() -> void:
	colgar("buzones", 1.0)
	colgar("medidor_luz", 1.6)
	colgar("tablon_anuncios", 1.2)
	adornar(2, CARTELES)
	if suerte(0.5):
		tirado(uno(["caja_carton", "planta_muerta", "trineo"]))


func _despacho() -> void:
	var e := centro("escritorio_oficina", null, null, 0.0, true)
	if e < 0:  # (en uno chico el escritorio al medio lo partía en dos: va contra la pared)
		e = pared("escritorio_chico")
	_puesto(e)
	pared("estanteria_tomos")
	pared("caja_fuerte" if riqueza > 0.45 else "archivador_bajo")
	rellenar(["estanteria_tomos", "archivador_verde", "sillon_rojo", "busto", "reloj_pie", "estanteria"], 0.27)
	if e >= 0:
		varios_sobre(e, ["maquina_escribir", "telefono_rojo", "sellos", "globo_terraqueo", "nota_27b"], 3)
	planta_junto_a_ventana()
	adornar(3, ["retrato_lider", "mapa_pared", "diploma", "reloj_pared", "cartel_formulario"])
	techo("lampara_techo")


## La silla del que trabaja en ese escritorio (los cajones y la silla van a +Z).
func _puesto(e: int, silla := "silla_oficina") -> void:
	if e < 0:
		return
	var t := _mide(puestos[e]["id"])
	var g: float = puestos[e]["giro"]
	_silla_en(silla, puestos[e]["pos"] + _rota(Vector2(0, t.z / 2.0 + 0.24), g), g + PI + r.randf_range(-0.4, 0.4), puestos[e].get("planta", -1))


func _oficina() -> void:
	var n := clampi(int(area() / 7.0), 1, 8)
	var hechos := 0
	var fila := rect.size.x >= rect.size.y
	var cols := maxi(1, int((rect.size.x - 0.6) / 2.3))
	var filas := maxi(1, int((rect.size.y - 0.6) / 2.4))
	for j in filas:
		for i in cols:
			if hechos >= n:
				break
			var p := rect.position + Vector2((i + 0.5) * rect.size.x / cols, (j + 0.5) * rect.size.y / filas)
			var e := centro(uno(["escritorio_oficina", "escritorio_metal", "escritorio_vacio"]), p, 0.0 if fila else PI / 2)
			if e < 0:
				continue
			hechos += 1
			_puesto(e, uno(["silla_oficina", "silla_oficina", "silla_cocina"]))
			varios_sobre(e, ["maquina_escribir", "pila_formularios", "sellos", "pila_chica", "nota_27b", "nota_cuota", "taza", "telefono_disco", "lampara_escritorio", "abaco"], 3)
	if hechos == 0:
		var e := pared("escritorio_chico")
		_puesto(e, "silla_cocina")
		varios_sobre(e, ["maquina_escribir", "sellos", "pila_chica"], 3)
	for i in 2 + int(area() / 9.0):
		pared(uno(["archivador", "archivador_verde", "archivador"]))
	for i in 1 + int(area() / 8.0):
		tirado(uno(["pila_formularios_alta", "pila_formularios", "pila_formularios"]))
	pared("caja_fuerte")
	if area() > 20.0:
		pared("banco_espera")
		pared("perchero_pie")
	planta_junto_a_ventana()
	colgar("tablon_anuncios", 1.1)
	adornar(3, ["retrato_lider", "reloj_pared", "cartel_formulario", "cartel_cola", "mapa_pared", "calendario", "cartel_calla"])
	techo("lampara_techo")


func _aula() -> void:
	var l := "n"  # el pizarrón, en la pared más ancha sin ventanas
	var mejor := -99.0
	for k in ["n", "s", "e", "o"]:
		var v := -float(_muro[k].size()) * 2.0 + (_largo(k).y - _largo(k).x) * 0.2 + r.randf() * 0.3
		if v > mejor:
			mejor = v
			l = k
	var medio := (_largo(l).x + _largo(l).y) / 2.0
	var piz := colgar("pizarron", 0.85, {"lados": [l], "cerca": _punto(l, medio, 0)})
	var u: float = _u(l, puestos[piz]["pos"]) if piz >= 0 else medio
	var g: float = GIRO[l]
	var ma := centro("escritorio_maestro", _punto(l, u + 0.9, 1.35), g)
	if ma >= 0:
		_silla_en("silla_escolar", _punto(l, u + 0.9, 0.72), g, -1)
		varios_sobre(ma, ["globo_terraqueo", "libro_manual", "nota_cuota"], 2)
	# filas de pupitres mirando al pizarrón (el alumno mira a -Z)
	var hondo := rect.size.y if l in ["n", "s"] else rect.size.x
	var d := 2.5
	while d < hondo - 0.75:
		var ancho := _largo(l)
		var n := maxi(1, int((ancho.y - ancho.x - 0.9) / 1.75))
		for i in n:
			var uu := lerpf(ancho.x, ancho.y, (i + 0.5) / n)
			var p := centro("pupitre", _punto(l, uu, d), g)
			if p >= 0 and suerte(0.35):
				tirado(uno(["libro_manual", "nota_cuota", "nota_27b"]))
		d += 1.35
	pared("abaco_pie", {"cerca": _punto(l, _largo(l).x + 0.5, 0.4)})
	for id in ["estanteria_tomos", "potro", "banco_gimnasia", "estanteria", "busto"]:
		if suerte(0.7):
			pared(id)
	colgar("mapa_pared", 1.0)
	adornar(4, ["retrato_lider", "cartel_escuela", "cartel_moneda", "lamina_cuerpo", "reloj_pared", "cartel_papa"])
	techo("lampara_techo")


func _consultorio() -> void:
	var cam := _cama("camilla")
	if cam >= 0:
		pared("suero", {"cerca": puestos[cam]["pos"]})
		pared("biombo", {"cerca": puestos[cam]["pos"]})
	if area() > 13.0 and suerte(0.6):
		centro("sillon_dentista")
	var e := pared("escritorio_chico")
	_puesto(e, "taburete")
	varios_sobre(e, ["nota_muerte", "nota_receta", "telefono_disco", "sellos", "lampara_escritorio", "libro_manual"], 3)
	pared("vitrina_medica")
	pared("balanza_medica")
	pared("lavabo_pie")
	rellenar(["vitrina_medica", "banco_espera", "archivador_verde", "estante_metal"], 0.27)
	colgar("carta_ojos", 1.1)
	colgar(uno(["botiquin", "botiquin_rojo"]), 1.35)
	adornar(3, ["lamina_cuerpo", "cartel_dientes", "cartel_cola", "reloj_pared", "retrato_lider"])
	techo("lampara_techo")


## Filas de góndolas en medio de la tienda: dobles (espalda con espalda), con pasillos de más de un metro.
func _gondolas(ids: Array, l: String, desde: float) -> void:
	var hondo := rect.size.y if l in ["n", "s"] else rect.size.x
	var g: float = GIRO[l]
	var d := desde
	while d < hondo - 1.35:
		var a := _largo(l)
		var n := maxi(1, int((a.y - a.x - 1.8) / 1.45))
		for i in n:
			var u := (a.x + a.y) / 2.0 + (i - (n - 1) / 2.0) * 1.42
			var j := centro(uno(ids), _punto(l, u, d), g)
			if j < 0:
				continue
			# La otra mitad, justo detrás de donde haya quedado la primera
			var id := uno(ids)
			var fondo: float = (_mide(puestos[j]["id"]).z + _mide(id).z) / 2.0 + 0.01
			centro(id, puestos[j]["pos"] - _rota(Vector2(0, fondo), g), g + PI)
		d += 2.35


func _tienda() -> void:
	var lp := _lado_de(puerta())
	var l: String = OPUESTO[lp]
	_mostrador(l, ["mostrador", "mostrador_vidrio"])
	if area() > 26.0:
		_gondolas(["gondola_vacia", "gondola_vacia", "gondola_latas", "gondola_frascos"], l, 3.4)
	for id in ["gondola_vacia", "estante_pan", "heladera_exhibicion_vacia", "gondola_latas"]:
		pared(id)
	pared("cajon_verdura")
	pared("poste_cola", {"cerca": rect.get_center()})
	tirado("cartel_agotado")
	_tienda_paredes()


func _tienda_paredes() -> void:
	adornar(5, ["cartel_cola", "cartel_papa", "cartel_formulario", "cartel_moneda", "reloj_pared", "retrato_lider", "cartel_calla"])
	techo("lampara_techo")


## Mostrador atravesado delante de una pared, con estantes detrás y sitio para el que atiende.
func _mostrador(l: String, ids: Array, tras := ["estante_pan", "gondola_frascos"]) -> int:
	var a := _largo(l)
	var n := maxi(1, int((a.y - a.x - 1.0) / 1.7))
	var primero := -1
	for i in n:
		var u := a.x + 0.86 + i * 1.7
		var m := centro(ids[i % ids.size()], _punto(l, u, 1.55), GIRO[l])
		if m >= 0:
			if primero < 0:
				primero = m
				sobre(m, "registradora", {"suelto": false, "x": 0.2, "giro": PI})
				sobre(m, "abaco", {"x": 0.65})
			else:
				sobre(m, "balanza", {"suelto": false, "x": 0.5, "giro": PI})
				varios_sobre(m, ["nota_cola", "pan", "frasco_nada", "lata_azul"], 2)
	for i in n:
		pared(tras[i % tras.size()], {"lados": [l]})
	return primero


func _supermercado() -> void:
	var lp := _lado_de(puerta())
	var l: String = OPUESTO[lp]
	if area() > 120.0:
		_supermercado_grande(lp, l)
		return
	_mostrador(l, ["mostrador", "mostrador_vidrio"], ["heladera_exhibicion", "estante_pan"])
	_gondolas(["gondola_vacia", "gondola_vacia", "gondola_latas", "gondola_frascos"], l, 3.6)
	for id in ["heladera_exhibicion_vacia", "heladera_exhibicion", "gondola_vacia", "estante_pan", "cajon_verdura", "cajon_verdura"]:
		pared(id)
	pared("carrito", {"cerca": puerta()})
	pared("carrito", {"cerca": puerta()})
	tirado("cartel_agotado")
	tirado("cartel_almuerzo")
	_tienda_paredes()


## Abundancia Nº 4: cajas en fila junto a la salida, pasillos enormes y casi nada en ellos.
func _supermercado_grande(lp: String, l: String) -> void:
	var a := _largo(lp)
	var up := _u(lp, puerta())
	for i in 6:  # cajas a los dos lados de la puerta, de canto a la fachada
		var u := up + (2.7 + (i >> 1) * 2.3) * (1.0 if i % 2 == 0 else -1.0)
		if u > a.x + 1.2 and u < a.y - 1.2:
			centro("caja_super", _punto(lp, u, 2.3), GIRO[lp] + PI / 2)
	centro("piramide_latas", _punto(lp, up + 0.6, 4.1), GIRO[lp] + PI)
	_gondolas(["gondola_vacia", "gondola_vacia", "gondola_vacia", "gondola_latas", "gondola_vacia", "gondola_frascos"], l, 2.6)
	pared("expendedora", {"cerca": puerta()})
	for i in 3:
		pared("carrito", {"cerca": puerta()})
	for id in ["heladera_exhibicion_vacia", "heladera_exhibicion_vacia", "heladera_exhibicion", "estante_pan", "gondola_vacia", "cajon_verdura", "cajon_verdura", "gondola_vacia", "estante_pan", "balanza_medica", "heladera_exhibicion_vacia"]:
		pared(id)
	for id in ["cartel_agotado", "cartel_agotado", "cartel_almuerzo", "carrito", "caja_abierta", "lata_azul", "lata_roja", "caja_carton", "poste_cola"]:
		tirado(id, id == "carrito")
	adornar(9, ["cartel_cola", "cartel_papa", "cartel_formulario", "cartel_moneda", "reloj_pared", "retrato_lider", "cartel_calla", "cartel_planta"])
	for k in [Vector2(0.2, 0.3), Vector2(0.5, 0.3), Vector2(0.8, 0.3), Vector2(0.2, 0.75), Vector2(0.5, 0.75), Vector2(0.8, 0.75)]:
		techo("lampara_techo", rect.position + rect.size * k)


func _panaderia() -> void:
	var l: String = OPUESTO[_lado_de(puerta())]
	_mostrador(l, ["mostrador_vidrio", "mostrador"], ["estante_pan", "estante_pan"])
	for id in ["estante_pan", "gondola_vacia", "banco_espera", "estante_pan", "harina"]:
		pared(id)
	pared("poste_cola", {"cerca": rect.get_center()})
	tirado("cartel_agotado")
	_tienda_paredes()


func _obrador() -> void:
	pared("horno_pan", {"frente": 1.0})
	var m := centro("mesa_madera")
	varios_sobre(m, ["pan", "pan", "olla", "balanza", "nota_cuota"], 4)
	pared("harina")
	pared("mesada_pileta")
	rellenar(["harina", "estante_pan", "mesada", "estante_metal_vacio"], 0.3)
	tirado("balde")
	tirado("cajon_chico")
	adornar(2, ["reloj_pared", "cartel_planta", "calendario"])
	techo("bombita_techo")


func _comedor_popular() -> void:
	var l: String = OPUESTO[_lado_de(puerta())]
	var a := _largo(l)
	for i in 4:  # la línea de bandejas, atravesada delante de la cocina
		centro("linea_bandejas", _punto(l, a.x + 4.2 + i * 1.86, 1.75), GIRO[l])
	for fila in 2:
		for i in int((a.y - a.x - 1.0) / 2.5):
			var m := centro("mesa_formica", _punto(l, a.x + 1.6 + i * 2.5, 3.35 + fila * 1.75), GIRO[l])
			sillas(m, ["silla_cocina", "taburete_madera"], 3)
			varios_sobre(m, ["plato", "vaso_podstakan", "taza", "plato", "pan", "nota_cola"], 2)
	pared("gondola_vacia")
	pared("banco_espera")
	pared("poste_cola")
	tirado("cartel_almuerzo")
	adornar(6, ["cartel_cola", "cartel_papa", "cartel_calla", "reloj_pared", "retrato_lider", "cartel_planta", "cartel_dientes"])
	techo("lampara_techo", rect.position + rect.size * Vector2(0.27, 0.6))
	techo("lampara_techo", rect.position + rect.size * Vector2(0.73, 0.6))


func _cocina_popular() -> void:
	pared("olla_comedor", {"frente": 0.8})
	pared("olla_comedor", {"frente": 0.8})
	pared("cocina_dos_hornallas")
	pared("mesada_pileta")
	var m := centro("mesada")
	varios_sobre(m, ["olla", "plato", "plato", "bolsa_papas"], 3)
	rellenar(["mesada", "estante_metal", "heladera", "cajon_verdura", "harina"], 0.3)
	tirado("balde")
	tirado("bolsa_papas")
	adornar(2, ["reloj_pared", "cartel_papa", "cartel_dientes"])
	techo("bombita_techo")


## Cámara frigorífica: ganchos, cajones y nada colgado que convenga mirar mucho.
func _frigorifica() -> void:
	for k in [0.3, 0.7]:
		if rect.size.x >= rect.size.y:
			centro("ganchos", Vector2(rect.get_center().x, lerpf(rect.position.y, rect.end.y, k)), 0.0)
		else:
			centro("ganchos", Vector2(lerpf(rect.position.x, rect.end.x, k), rect.get_center().y), PI / 2)
	rellenar(["estante_metal", "cajon_verdura", "estante_metal_vacio", "cajon_madera"], 0.24)
	tirado("cajon_chico")
	techo("bombita_techo")


func _trastienda() -> void:
	pared("estante_metal")
	pared("estante_conservas")
	pared("escritorio_chico")
	pared("taquilla")
	rellenar(["cajon_madera", "pila_cajas", "estante_metal_vacio", "harina", "cajon_ayuda", "cajon_verdura", "pila_cajas", "alacena", "barrica"], 0.32)
	for id in ["caja_carton", "caja_abierta", "cajon_chico", "bolsa_papas", "nota_cola"]:
		if suerte(0.6):
			tirado(id)
	adornar(2, ["cartel_calla", "calendario", "cartel_cola"])
	techo("bombita_techo")


func _kiosco() -> void:
	var l: String = OPUESTO[_lado_de(puerta())]
	var a := _largo(l)
	var m := centro("mostrador_vidrio", _punto(l, a.x + 0.9, 1.45), GIRO[l])
	sobre(m, "registradora", {"suelto": false, "x": 0.2, "giro": PI})
	varios_sobre(m, ["lata_roja", "nota_cola"], 2)
	pared("gondola_latas", {"lados": [l]})
	pared("gondola_vacia")
	pared("taburete_madera")
	tirado("caja_carton")
	adornar(3, ["cartel_cola", "cartel_moneda", "retrato_lider", "cartel_calla"])
	techo("bombita_techo")


func _farmacia() -> void:
	var l: String = OPUESTO[_lado_de(puerta())]
	_mostrador(l, ["mostrador_vidrio"], ["vitrina_medica", "gondola_vacia"])
	for id in ["vitrina_medica", "balanza_medica", "banco_espera", "vitrina_medica"]:
		pared(id)
	pared("poste_cola", {"cerca": rect.get_center()})
	colgar("carta_ojos", 1.1)
	colgar("lamina_cuerpo", 1.1)
	tirado("cartel_almuerzo")
	adornar(3, ["cartel_dientes", "cartel_cola", "reloj_pared", "retrato_lider"])
	techo("lampara_techo")


func _bar() -> void:
	var l: String = OPUESTO[_lado_de(puerta())]
	var a := _largo(l)
	var n := maxi(1, int((a.y - a.x - 1.0) / 1.95))
	for i in n:
		var u := a.x + 1.0 + i * 1.95
		var b := centro("barra_bar", _punto(l, u, 1.6), GIRO[l])
		if b >= 0:
			for k in 2:
				var p := _punto(l, u - 0.45 + k * 0.9, 2.2)
				_silla_en("taburete_bar", p, GIRO[l] + PI)
			varios_sobre(b, ["botella_verde", "botella_clara", "vaso_podstakan", "vaso_podstakan", "frasco_pepinos"], 3)
	for i in n:
		pared("estante_bar", {"lados": [l]})
	for i in int(area() / 9.0):
		var m := centro(uno(["mesa_redonda", "mesa_madera", "mesa_hule_rojo"]), Vector2(r.randf_range(rect.position.x + 1, rect.end.x - 1), r.randf_range(rect.position.y + 1, rect.end.y - 1)), null, 0.35)
		sillas(m, ["silla_cocina", "taburete_madera"], 3)
		varios_sobre(m, ["botella_verde", "vaso_podstakan", "plato", "botella_clara", "ajedrez", "nota_cola"], 3)
	pared("piano")
	pared("barrica")
	tirado("acordeon")
	adornar(4, ["cartel_cola", "cartel_calla", "reloj_pared", "cuadro_tractor", "alfombra_pared_osos", "retrato_lider"])
	techo("lampara_techo")


func _cuartel() -> void:
	var n := clampi(int(area() / 5.0), 2, 10)
	for i in n:
		var c := pared(uno(["cama_soldado", "cama_soldado", "litera"]) if alto > 2.2 else "cama_soldado")
		if c >= 0 and suerte(0.6):
			pared("cajon_chico", {"cerca": puestos[c]["pos"] + _rota(Vector2(0, 1.2), puestos[c]["giro"])})
	pared("taquillas")
	pared("taquilla")
	pared("armero")
	if area() > 18.0:
		var m := centro("mesa_mapa")
		varios_sobre(m, ["taza", "nota_cuota", "telefono_verde"], 2)
	pared("cajon_ayuda")
	tirado("botas")
	tirado("balde")
	adornar(3, ["cartel_calla", "mapa_pared", "retrato_lider", "cartel_planta"])
	techo("bombita_techo")


func _taller() -> void:
	var b := pared(uno(["banco_taller", "banco_taller", "banco_carpintero"]), {"cerca": ventana_mas(rect.get_center()), "frente": 0.6})
	if b >= 0:
		colgar("tablero_herramientas", 1.2, {"cerca": puestos[b]["pos"]})
		varios_sobre(b, ["martillo", "llave_inglesa", "serrucho", "lata_azul", "caja_herramientas", "radio_valvulas"], 4)
		sobre(b, "caja_herramientas")
	pared("estante_metal")
	rellenar(["estufa_burzhuika", "barril_200", "estante_metal", "banco_carpintero", "cajon_madera", "barril_azul", "garrafa", "neumaticos"], 0.27)
	for id in ["escalera_mano", "herramientas_jardin"]:
		pared(id)
	pared("taburete_madera")
	for id in ["bidon", "balde", "cajon_chico", "neumatico", "caja_abierta"]:
		if suerte(0.6):
			tirado(id)
	adornar(2, ["cartel_planta", "calendario", "cartel_calla", "reloj_pared"])
	techo("bombita_techo")


func _garaje() -> void:
	# el medio queda libre para el auto si es grande
	var centro_libre := rect.size.x > 3.6 and rect.size.y > 4.8
	if centro_libre:
		_frentes.append(Rect2(rect.get_center() - Vector2(1.0, 2.0), Vector2(2, 4)) if rect.size.y > rect.size.x else Rect2(rect.get_center() - Vector2(2, 1), Vector2(4, 2)))
	var b := pared("banco_taller", {"frente": 0.5})
	if b >= 0:
		colgar("tablero_herramientas", 1.2, {"cerca": puestos[b]["pos"]})
		varios_sobre(b, ["llave_inglesa", "martillo", "lata_roja", "caja_herramientas"], 3)
	pared("estante_metal")
	pared("bici_vieja")
	for id in ["neumaticos", "barril_200", "esquies", "bidon", "bidon_rojo", "escalera_mano", "garrafa", "cajon_madera", "pila_cajas"]:
		if suerte(0.75):
			pared(id)
	for id in ["neumatico", "trineo", "lata_azul"]:
		if suerte(0.6):
			tirado(id)
	adornar(1, ["cartel_planta", "calendario"])
	techo("bombita_techo")


func _deposito() -> void:
	pared("estante_metal")
	pared(uno(["estante_metal_vacio", "estante_conservas", "estante_metal"]))
	rellenar(["cajon_madera", "pila_cajas", "barrica", "cajon_ayuda", "bolsas_cemento", "barril_200", "cajon_chico", "barril_azul", "cajon_madera", "pila_cajas", "esquies"], 0.32)
	for id in ["caja_carton", "caja_abierta", "bidon", "balde", "trineo", "bolsa_papas"]:
		if suerte(0.55):
			tirado(id)
	adornar(1, CARTELES)
	techo("bombita_techo")


func _altillo() -> void:
	rellenar(["baul", "pila_cajas", "caballito", "cajon_madera", "esquies", "cuna", "maniqui", "espejo_pie", "baul", "valija_abierta"], 0.26)
	for id in ["valija", "caja_abierta", "caja_carton", "trineo", "oso_peluche", "guitarra", "libro_paciencia", "nota_carta", "camion_juguete"]:
		if suerte(0.6):
			tirado(id)
	techo("bombita_techo")


func _lavadero() -> void:
	pared("lavarropas")
	pared("mesada_pileta")
	pared("caldera_lavado")
	rellenar(["estante_metal", "cajon_madera", "taburete"], 0.3)
	for id in ["cesto_ropa", "palangana", "balde", "tabla_lavar"]:
		tirado(id)
	colgar("calefon", 1.35)
	colgar("toallero", 1.4)
	adornar(1, CARTELES)
	techo("bombita_techo")


func _establo() -> void:
	pared("pesebre")
	pared("bebedero")
	pared("pesebre")
	for i in 2 + int(area() / 8.0):
		pared("fardo")
	pared("herramientas_jardin")
	rellenar(["cajon_madera", "barrica", "fardo", "lena"], 0.28)
	for id in ["bidon_leche", "balde", "bidon_leche"]:
		tirado(id)
	adornar(1, ["cartel_papa", "cartel_planta"])
	techo("bombita_techo")


# ---------------------------------------------------------------- los lugares nuevos (27/12/2026)

## Al aire libre o macizo: aquí no va nada (lo que haya lo pone el plano).
func _adarve() -> void: pass
func _losa() -> void: _restos_de_obra()
func _anden() -> void: _bancos(3)
func _paso() -> void: pass
func _escalon() -> void: pass
func _pabellon() -> void: pass
func _maquinaria() -> void: rellenar(["cajon_madera", "barril_200"], 0.06)


func _restos_de_obra() -> void:
	for id in ["bolsas_cemento", "barril_200", "cajon_madera", "bolsas_cemento"]:
		if suerte(0.6):
			centro(id, rect.position + Vector2(r.randf_range(1.0, rect.size.x - 1.0), r.randf_range(1.0, rect.size.y - 1.0)))
	for id in ["balde", "caja_herramientas", "tabla_cortar"]:
		if suerte(0.35):
			tirado(id)


func _ruina() -> void:
	for id in ["silla_cocina", "zapatos", "olla", "oso_peluche", "caja_carton"]:
		if suerte(0.5):
			tirado(id, suerte(0.6))


func _terraza() -> void:
	for i in clampi(int(area() / 9.0), 1, 7):
		pared(uno(["mecedora", "silla_roja", "banco_plaza", "planta_muerta"]))


func _bancos(n: int) -> void:
	for i in n:
		pared("banco_espera")


## Sala de espera (estación, hospital): bancos espalda con espalda, ventanilla y un reloj que no apura a nadie.
func _espera() -> void:
	var l: String = OPUESTO[_lado_de(puerta())]
	pared("ventanilla", {"frente": 0.7})
	var filas := maxi(1, int(rect.size.y / 3.0))
	for j in filas:
		for i in maxi(1, int(rect.size.x / 4.4)):
			var p := rect.position + Vector2(2.0 + i * 4.4, (j + 0.5) * rect.size.y / filas)
			var b := centro("banco_espera", p, GIRO[l])
			if b >= 0 and area() > 60.0:
				centro("banco_espera", puestos[b]["pos"] + _rota(Vector2(0, -0.56), GIRO[l]), GIRO[l] + PI)
	pared("expendedora")
	pared("cabina_telefono") if alto > 2.6 and area() > 60.0 else pared("mesa_telefono")
	pared("poste_cola")
	for i in 3:
		tirado(uno(["valija", "valija_abierta", "diario", "zapatos", "oso_peluche"]))
	colgar("tablon_anuncios", 1.1)
	adornar(5, ["retrato_lider", "reloj_pared", "cartel_cola", "cartel_calla", "mapa_pared", "cartel_formulario", "cartel_dientes"])
	techo("lampara_techo", rect.position + rect.size * Vector2(0.27, 0.5))
	techo("lampara_techo", rect.position + rect.size * Vector2(0.73, 0.5))


func _vestibulo() -> void:
	pared("expendedora")
	pared("ventanilla", {"frente": 0.6})
	tirado("diario")
	adornar(3, ["cartel_calla", "cartel_formulario", "retrato_lider", "mapa_pared"])


func _metro() -> void:
	for i in 6:
		pared("banco_espera")
	pared("urna")
	for i in 5:
		tirado(uno(["valija", "diario", "zapatos", "oso_peluche", "botella_clara", "nota_carta"]))
	adornar(8, ["retrato_lider", "cartel_calla", "cartel_cola", "mapa_pared", "cartel_papa", "reloj_pared", "cartel_planta", "cartel_escuela"])


func _tunel() -> void:
	rellenar(["cajon_madera", "barril_200", "bolsas_cemento", "cajon_madera"], 0.05)
	tirado("caja_carton")
	tirado("bidon")


func _gimnasio() -> void:
	pared("perekladina")
	centro("potro", rect.get_center() + Vector2(2, -1))
	for i in 4:
		pared("banco_gimnasia")
	centro("banco_gimnasia", rect.get_center() + Vector2(-2.5, 1.5))
	pared("taquillas")
	pared("piano")
	for id in ["pelota", "pelota", "pelota", "zapatos"]:
		tirado(id)
	adornar(5, ["cartel_escuela", "retrato_lider", "cartel_dientes", "diploma", "reloj_pared", "cartel_papa"])
	techo("lampara_techo")


## Sala de hospital: camas con su suero y su biombo.
func _enfermeria() -> void:
	for i in clampi(int(area() / 6.5), 2, 9):
		var c := _cama(uno(["cama_hierro", "cama_hierro", "camilla", "cama_deshecha"]), {"cerca": Vector2(rect.position.x + (i + 0.5) * rect.size.x / 9.0, rect.position.y if i % 2 == 0 else rect.end.y)})
		if c >= 0:
			pared(uno(["suero", "mesita_blanca", "suero"]), {"cerca": puestos[c]["pos"], "frente": 0.0})
	pared("vitrina_medica")
	pared("biombo")
	pared("lavabo_pie")
	colgar("botiquin", 1.35)
	tirado("palangana")
	adornar(3, ["cartel_dientes", "cartel_calla", "lamina_cuerpo", "reloj_pared", "retrato_lider"])
	techo("lampara_techo")


func _quirofano() -> void:
	for id in ["vitrina_medica", "vitrina_medica", "suero", "lavabo_pie", "camilla", "mesita_blanca", "biombo"]:
		pared(id)
	colgar("botiquin_rojo", 1.35)
	colgar("lamina_cuerpo", 1.0)
	tirado("palangana")
	tirado("nota_muerte")
	techo("lampara_techo")


func _morgue() -> void:
	_cama("camilla")
	_cama("camilla")
	pared("archivador")
	var e := pared("escritorio_metal")
	varios_sobre(e, ["nota_muerte", "nota_cuota", "taza", "sellos"], 3)
	colgar("cartel_calla", 1.4)
	tirado("zapatos")
	techo("bombita_techo")


## Butacas y pantalla las pone el plano: aquí, solo lo que dejó el público.
func _cine() -> void:
	for i in 7:
		tirado(uno(["botella_clara", "diario", "zapatos", "lata_roja", "caja_carton"]))
	pared("piano", {"cerca": rect.position})
	techo("lampara_techo")


func _correo() -> void:
	var l: String = OPUESTO[_lado_de(puerta())]
	var a := _largo(l)
	for i in int((a.y - a.x - 1.4) / 1.7):
		var m := centro("mostrador", _punto(l, a.x + 0.95 + i * 1.7, 1.75), GIRO[l])
		varios_sobre(m, ["nota_carta", "sellos", "balanza", "nota_carta", "pila_chica"], 2)
	pared("cabina_telefono") if alto > 2.6 else pared("mesa_telefono")
	pared("banco_espera")
	pared("buzon_correo", {"cerca": puerta()})
	for i in 9:
		tirado(uno(["nota_carta", "nota_carta", "caja_carton", "caja_abierta", "nota_cuota"]))
	adornar(3, ["retrato_lider", "cartel_formulario", "cartel_cola", "mapa_pared", "reloj_pared"])
	techo("lampara_techo")


func _vestuario() -> void:
	pared("taquillas")
	pared("taquillas")
	pared("taquilla")
	for i in 2:
		pared("banco_gimnasia")
	pared("perchero_pie")
	for id in ["zapatos", "botas", "cesto_ropa", "palangana", "zapatos"]:
		tirado(id)
	colgar("toallero", 1.4)
	adornar(2, ["cartel_dientes", "cartel_calla", "reloj_pared"])
	techo("bombita_techo")


func _piletas() -> void:
	for id in ["banco_gimnasia", "lavabo_pie", "lavabo_pie", "banco_gimnasia"]:
		pared(id)
	for id in ["palangana", "balde", "palangana", "cesto_ropa"]:
		tirado(id)
	colgar("toallero", 1.4)
	adornar(1, ["cartel_dientes", "cartel_calla"])
	techo("bombita_techo")


func _vapor() -> void:
	tirado("balde")
	tirado("palangana")
	pared("lena")
	techo("bombita_techo")


func _calderas() -> void:
	for id in ["caldera_lavado", "barril_200", "lena", "lena", "estante_metal", "banco_taller", "barril_200", "garrafa"]:
		pared(id)
	tirado("balde")
	tirado("herramientas_jardin")
	techo("bombita_techo")


func _nave() -> void:
	for i in 3:
		pared("banco_espera")
	pared("lampara_pie")
	pared("baul")
	tirado("libro_manual")
	tirado("botella_clara")


## Puestos (del plano), con su mercancía pasada y sus carritos.
func _mercado() -> void:
	for id in ["cajon_verdura", "cajon_verdura", "cajon_verdura", "gondola_vacia", "heladera_exhibicion_vacia", "cajon_verdura", "tanque_kvas", "cajon_verdura", "balanza_medica", "cajon_verdura", "gondola_frascos"]:
		pared(id)
	for i in 3:
		pared("carrito")
	for id in ["caja_carton", "caja_abierta", "bolsa_papas", "bolsa_papas", "cartel_agotado", "lata_azul", "caja_abierta"]:
		tirado(id)
	adornar(6, ["cartel_papa", "cartel_cola", "cartel_moneda", "retrato_lider", "reloj_pared", "cartel_calla"])
	techo("lampara_techo")


func _hangar() -> void:
	for id in ["banco_taller", "estante_metal", "neumaticos", "barril_200", "barril_200", "estante_metal", "cajon_ayuda", "neumaticos", "cajon_madera", "garrafa", "taquillas"]:
		pared(id)
	colgar("tablero_herramientas", 1.2)
	tirado("bidon")
	tirado("bidon_rojo")
	tirado("neumatico")
	adornar(2, ["cartel_planta", "cartel_calla", "retrato_lider"])


func _cuerpo_guardia() -> void:
	pared("armero")
	var e := pared("escritorio_metal", {"cerca": puerta()})
	_puesto(e, "silla_oficina")
	varios_sobre(e, ["telefono_rojo", "taza", "nota_27b", "diario"], 3)
	pared("taquilla")
	if area() > 14.0:
		_cama("cama_soldado")
	pared("cajon_ayuda")
	tirado("botas")
	adornar(2, ["mapa_pared", "cartel_calla", "retrato_lider", "reloj_pared"])
	techo("bombita_techo")


func _arsenal() -> void:
	for id in ["armero", "taquillas", "armero", "cajon_ayuda", "cajon_ayuda"]:
		pared(id)
	rellenar(["cajon_madera", "cajon_ayuda", "cajon_madera"], 0.2)
	tirado("cajon_chico")
	adornar(1, ["cartel_calla", "cartel_formulario"])
	techo("bombita_techo")


func _galeria() -> void:
	pared("banco_espera")
	pared("urna")
	tirado("zapatos")
	tirado("diario")
	adornar(4, ["cartel_calla", "cartel_dientes", "retrato_lider", "cartel_formulario", "reloj_pared"])


func _celda() -> void:
	_cama(uno(["cama_soldado", "litera", "cama_deshecha"]) if alto > 2.2 else "cama_soldado")
	pared("inodoro_cadena")
	pared(uno(["lavabo_pared", "taburete_madera"]))
	tirado(uno(["nota_carta", "ajedrez", "libro_paciencia", "zapatos"]))


func _torre() -> void:
	rellenar(["cajon_madera", "barrica", "cajon_ayuda"], 0.09)
	tirado("botella_verde")
	tirado("cajon_chico")


## Arriba del todo de las torres del Kremlin: lo que no quisieron bajar.
func _torre_alta() -> void:
	pared("armero")
	pared("cajon_ayuda")
	pared("baul")
	_cama("cama_soldado")
	tirado("botas")
	tirado("nota_carta")


func _campanario() -> void:
	tirado("balde")
	if suerte(0.5):
		pared("cajon_madera")


func _salon() -> void:
	pared("urna")
	pared("busto")
	for i in 6:
		tirado(uno(["pila_formularios", "nota_27b", "nota_cuota", "diario", "zapatos"]))
	adornar(6, ["retrato_lider", "cartel_formulario", "cartel_calla", "diploma", "cuadro_tractor", "reloj_pared"])
	techo("lampara_techo")


func _sala_comite() -> void:
	for i in 5:
		pared("silla_tapizada")
	pared("busto")
	pared("vitrina_cristal")
	pared("planta_ficus")
	tirado("nota_27b")
	tirado("pila_formularios")
	adornar(4, ["retrato_lider", "mapa_pared", "cuadro_tractor", "reloj_pared", "diploma"])
	techo("lampara_techo")


func _estudio() -> void:
	var e := centro("escritorio_oficina", _punto("n", rect.position.x + 3.3, 1.1), 0.0)
	_puesto(e, "silla_oficina")
	varios_sobre(e, ["radio_valvulas", "nota_cuota", "taza", "libro_manual"], 3)
	pared("tocadiscos") if MueblesMedidas.M["tocadiscos"][2].y > 0.5 else pared("mueble_pared_chico")
	for i in 3:
		colgar(uno(["alfombra_pared_roja", "alfombra_pared_verde", "alfombra_pared_osos"]), 1.0)
	pared("sillon")
	colgar("cartel_calla", 1.5)
	techo("lampara_techo")


## Un vagón: literas y mesitas a un lado, pasillo al otro.
func _vagon() -> void:
	for i in int(rect.size.x / 2.6):
		var u := rect.position.x + 2.6 + i * 2.6
		if u > rect.end.x - 1.6:
			break
		pared("banco_espera" if i % 2 == 0 else "litera" if alto > 2.4 else "cama_soldado", {"lados": ["n"], "cerca": Vector2(u, rect.position.y), "giro": 0.0 if i % 2 == 0 else PI / 2, "frente": 0.0})
	for i in 3:
		tirado(uno(["valija", "valija_abierta", "botella_clara", "diario", "vaso_podstakan", "zapatos"]))
	adornar(2, ["cartel_calla", "mapa_pared", "cartel_dientes"])


# ---------------------------------------------------------------- lo que dejó el fin del mundo

func _desorden() -> void:
	for i in puestos.size():
		var d := puestos[i]
		var id: String = d["id"]
		if d.get("silla", false) and suerte((estado - 0.25) * 0.9):
			volcar(i)
		elif MueblesNuevos.guarda(id) and suerte((estado - 0.3) * 0.8):
			d["abierto"] = true
		elif d["suelto"] and d["chico"] and estado > 0.5 and suerte((estado - 0.5) * 0.9):
			# cayó de la mesa: queda en el suelo, cerca
			var p: Vector2 = d["pos"] + Vector2.from_angle(r.randf() * TAU) * r.randf_range(0.5, 1.0)
			var h := huella(id, d["giro"])
			h.position += p
			if rect.encloses(h) and not _planta.any(func(q): return q[0].intersects(h)) and not hab.get("huecos", []).any(func(z): return z.intersects(h)):
				d["pos"] = p
				d["t"] = Transform3D(d["t"].basis, Vector3(p.x, y0, p.y))
				if _mide(id).y > 0.1:
					volcar(i)
	var n := int(estado * (2.0 + area() / 4.0))
	for i in n:
		tirado(uno(["nota_carta", "nota_27b", "nota_cuota", "nota_cola", "diario", "lata_roja", "lata_azul", "botella_verde", "botella_clara", "taza", "caja_carton", "libro_manual", "frasco_nada"]), suerte(0.5))
	if estado > 0.7 and suerte(0.65) and area() > 7.0:
		_barricada()


## Alguien intentó que no entraran: mesa de canto y cajones contra una ventana (o junto a la puerta, sin cerrarla).
func _barricada() -> void:
	var p := ventana_mas(puerta())
	var l := _lado_de(p)
	var id := uno(["mesa_madera", "mesa_hule_rojo"])
	var alta := _mide(id)
	# de canto: ocupa en planta su ancho por su altura
	var h := _banda(l, _u(l, p) - alta.x / 2.0, _u(l, p) + alta.x / 2.0, 0.02, alta.y + 0.05)
	if _cabe(h, 0.7, HACIA[l], 0.0) and _hay_paso(h, null):
		_planta.append([h, false])
		var i := _anotar(id, _punto(l, _u(l, p), 0.03 + alta.y), GIRO[l])
		var b := Basis(Vector3.UP, GIRO[l]) * Basis(Vector3.RIGHT, -PI / 2)
		var caja := Transform3D(b, Vector3.ZERO) * AABB(MueblesMedidas.M[id][1], alta)
		puestos[i]["t"] = Transform3D(b, Vector3(puestos[i]["pos"].x, y0 - caja.position.y, puestos[i]["pos"].y))
		puestos[i]["volcado"] = true
	for k in 2:
		pared(uno(["cajon_madera", "barril_200", "cajon_madera"]), {"cerca": p, "frente": 0.0})
	tirado("nota_muerte")
