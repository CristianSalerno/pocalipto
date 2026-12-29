extends RefCounted
## PLANO DE LOS TECHOS DE UNA CASA: lo que se pisa por encima y por fuera, lo que choca, las escaleras, las
## entradas de arriba y los puntos por donde pasan los infectados. Se calcula una vez por casa igual y se
## comparte (como obra_casa.gd). Todo en coordenadas de la casa (x ancho, z fondo, 0 = suelo de abajo).
##
##   sups     {r: Rect2, planos: [[a, gx, gz]…], zona, (hoyo: número de paso)}   altura = el menor de los planos
##   choques  zona -> [[Transform3D, tamaño]…]          mallas  zona -> ArrayMesh
##   escalas  las que se trepan: {pie, cima, salida, n (hacia fuera), tipo, paso}
##   pasos    trampillas, puertas y ventanas de arriba: {tipo, t: Transform3D, hacia, zona}
##   nodos    puntos para los infectados: {p, suelo}   tramos  [[a, b, paso o -1]…]
## Zonas: "fuera" (escaleras), "techo", "atico", "caseton" y "hueco0", "hueco1"… (escalera de los pisos cerrados)

const Datos = preload("res://datos/techos.gd")
const Malla = preload("res://scripts/3d/casas/malla_casa.gd")
const Mat = preload("res://scripts/3d/casas/materiales_casa.gd")
const GIROS := {"s": 0.0, "n": PI, "e": PI / 2, "o": -PI / 2}
const PARED := 0.14
const ALERO := 0.45
const ALTO_PASO := 0.55  # lo que se sube de un paso
const HOYO := 0.9

static var _hechos := {}

var obra: RefCounted
var sups: Array = []
var choques := {}
var mallas := {}
var escalas: Array = []
var pasos: Array = []
var nodos: Array = []
var tramos: Array = []
var ocupa: Array[Rect2] = []  # lo que ocupan las escaleras fuera de la casa (para no pisar a la vecina)
var _anillo: Array = []  # nodos que rodean la caseta en la azotea
var atico := {}  # {r: Rect2 por donde se anda, y, bm, alto, pend, largo: [x0, x1]}
var azotea := {}  # {r: Rect2, y, pretil}
var caseton := Rect2()
var zona_total: Rect2
var y_max := 0.0
var _m := {}


static func clave_de(p_obra: RefCounted, v: Dictionary) -> String:
	return "%s|%s" % [p_obra.clave, v]


static func pedir(p_obra: RefCounted, v: Dictionary) -> RefCounted:
	var k := clave_de(p_obra, v)
	if not _hechos.has(k):
		_hechos[k] = calcular(p_obra, v)
	return _hechos[k]


## Lo mismo sin apuntarlo en la lista (se puede llamar desde otro hilo).
static func calcular(p_obra: RefCounted, v: Dictionary) -> RefCounted:
	var o = load("res://scripts/3d/techos/plan_techo.gd").new()
	o.obra = p_obra
	o._hacer(v)
	return o


# ---------------------------------------------------------------- consultas

## Lo más alto que se pisa en ese punto llegando desde la altura y (-INF si aquí no hay nada).
## abiertas: pasos del suelo (trampillas) abiertos: por ahí se cae.
func altura(x: float, z: float, y: float, abiertas: Dictionary) -> float:
	var mejor := -INF
	var q := Vector2(x, z)
	for s in sups:
		if not s["r"].has_point(q):
			continue
		var h := INF
		for p in s["planos"]:
			h = minf(h, p[0] + p[1] * x + p[2] * z)
		if h <= y + ALTO_PASO and h > mejor:
			if s.has("hoyos"):
				var cae := false
				for i in s["hoyos"]:
					if abiertas.has(i) and pasos[i]["hoyo"].has_point(q):
						cae = true
				if cae:
					continue
			mejor = h
	return mejor


## La superficie que se pisa (o {}): para la pendiente, el sonido y saber si estás arriba.
func superficie(x: float, z: float, y: float) -> Dictionary:
	var mejor := {}
	var alta := -INF
	var q := Vector2(x, z)
	for s in sups:
		if s["r"].has_point(q):
			var h := INF
			for p in s["planos"]:
				h = minf(h, p[0] + p[1] * x + p[2] * z)
			if h <= y + ALTO_PASO and h > alta:
				alta = h
				mejor = s
	return mejor


## Hacia abajo de la cuesta (x, z) con su pendiente; cero si es llano.
static func cuesta(s: Dictionary, x: float, z: float) -> Vector2:
	var h := INF
	var g := Vector2.ZERO
	for p in s["planos"]:
		var y: float = p[0] + p[1] * x + p[2] * z
		if y < h:
			h = y
			g = -Vector2(p[1], p[2])
	return g


# ---------------------------------------------------------------- piezas sueltas

func malla(zona: String) -> Malla:
	if not _m.has(zona):
		_m[zona] = Malla.new()
	return _m[zona]


## Marco pegado a una pared: +z hacia fuera, +x a lo largo (al revés si esp).
static func marco(punto: Vector3, lado: String, esp := false) -> Transform3D:
	var b := Basis(Vector3.UP, GIROS[lado])
	if esp:
		b = b * Basis.from_scale(Vector3(-1, 1, 1))
	return Transform3D(b, punto)


func _poner(zona: String, pieza: String, t: Transform3D, tinte := Color.WHITE) -> void:
	malla(zona).malla(Mat.pieza(pieza), t, tinte)


## Trozo que se pisa: rectángulo del marco (u0,v0)-(u1,v1) que va de la altura ya (en u0) a yb (en u1).
func _pisar(zona: String, t: Transform3D, u0: float, v0: float, u1: float, v1: float, ya: float, yb: float, mat := "metal") -> void:
	var a := t * Vector3(u0, 0, v0)
	var b := t * Vector3(u1, 0, v1)
	var r := Rect2(Vector2(minf(a.x, b.x), minf(a.z, b.z)), Vector2(absf(a.x - b.x), absf(a.z - b.z)))
	var g: Vector3 = t.basis.x.normalized() * ((yb - ya) / (u1 - u0))
	sups.append({"r": r, "planos": [[t.origin.y + ya - g.x * a.x - g.z * a.z, g.x, g.z]], "zona": zona, "mat": mat})


func _llano(zona: String, r: Rect2, y: float, mat: String) -> Dictionary:
	var s := {"r": r, "planos": [[y, 0.0, 0.0]], "zona": zona, "mat": mat}
	sups.append(s)
	return s


func _choque(zona: String, t: Transform3D, tam: Vector3) -> void:
	if not choques.has(zona):
		choques[zona] = []
	choques[zona].append([t, tam])


func _caja(zona: String, centro: Vector3, tam: Vector3) -> void:
	_choque(zona, Transform3D(Basis.IDENTITY, centro), tam)


## Caja en un marco (sin inclinar).
func _caja_en(zona: String, t: Transform3D, centro: Vector3, tam: Vector3) -> void:
	var b := t.basis
	if b.determinant() < 0.0:
		b = b * Basis.from_scale(Vector3(-1, 1, 1))
	_choque(zona, Transform3D(b, t * centro), tam)


## Barandilla que solo choca, entre dos puntos (puede ir inclinada).
func _tope(zona: String, a: Vector3, b: Vector3, alto := 1.25, bajo := 0.1) -> void:
	var plano := Vector3(b.x - a.x, 0, b.z - a.z)
	var eje := plano.normalized()
	var base := Basis(eje, Vector3.UP, eje.cross(Vector3.UP))
	# en cuesta: trozos de pie, en escalera (uno solo inclinado asomaría por encima del rellano y no dejaría dar la vuelta)
	var n := 1 if absf(b.y - a.y) < 0.2 else 4
	for i in n:
		var p := a.lerp(b, float(i) / n)
		var q := a.lerp(b, float(i + 1) / n)
		var y0 := minf(p.y, q.y) - bajo
		var y1 := maxf(p.y, q.y) + alto
		_choque(zona, Transform3D(base, Vector3((p.x + q.x) / 2, (y0 + y1) / 2, (p.z + q.z) / 2)), Vector3(plano.length() / n, y1 - y0, 0.06))


## Barandilla que se ve y choca.
func _baranda(zona: String, a: Vector3, b: Vector3, mat := "oxido", color := Color(0.5, 0.42, 0.38)) -> void:
	_tope(zona, a, b)
	var m := malla(zona)
	var eje := (b - a).normalized()
	var lat := eje.cross(Vector3.UP).normalized()
	var base := Basis(eje, lat.cross(eje).normalized(), lat)
	for h in [0.55, 1.05]:
		m.caja(mat, (a + b) / 2 + Vector3(0, h, 0), Vector3(a.distance_to(b), 0.045, 0.045), color, false, base)
	var n := maxi(1, ceili(a.distance_to(b) / 1.1))
	for i in n + 1:
		m.caja(mat, a.lerp(b, float(i) / n) + Vector3(0, 0.52, 0), Vector3(0.045, 1.04, 0.045), color, true)


## Lo macizo debajo de un tramo de escalones (para no atravesarlo andando por el suelo).
func _bajo_tramo(t: Transform3D, u0: float, v0: float, u1: float, v1: float, sube: float) -> void:
	var n := 5
	for i in n:
		var a := lerpf(u0, u1, float(i) / n)
		var b := lerpf(u0, u1, float(i + 1) / n)
		var h := sube * i / n - 0.35
		if h > 0.1 and h < 2.0:
			_caja_en("fuera", t, Vector3((a + b) / 2, h / 2, (v0 + v1) / 2), Vector3(absf(b - a), h, absf(v1 - v0)))


func _nodo(p: Vector3, suelo := false) -> int:
	nodos.append({"p": p, "suelo": suelo})
	return nodos.size() - 1


func _unir(lista: Array, paso := -1) -> void:
	for i in lista.size() - 1:
		tramos.append([lista[i], lista[i + 1], paso])


func _ocupar(t: Transform3D, u0: float, v0: float, u1: float, v1: float) -> void:
	var a := t * Vector3(u0, 0, v0)
	var b := t * Vector3(u1, 0, v1)
	ocupa.append(Rect2(Vector2(minf(a.x, b.x), minf(a.z, b.z)), Vector2(absf(a.x - b.x), absf(a.z - b.z))))


# ---------------------------------------------------------------- la casa entera

func _hacer(v: Dictionary) -> void:
	var d: Dictionary = Datos.CASAS[obra.nombre_planta]
	var tejados: Array = obra.planta["tejados"]
	if d.has("azotea"):
		_azotea(tejados[d["azotea"]], d)
	if d.has("suave"):
		_suave(tejados[d["suave"]])
	for a in d.get("atico", []):
		_atico(tejados[a["t"]], a)
		# las tejas de encima también son macizas (empinadas: te resbalas hasta el alero). Sin el vuelo de los
		# lados, que ahí están las escaleras de fuera.
		_suave(tejados[a["t"]])
		var rt: Array = tejados[a["t"]]["r"]
		var tejas: Dictionary = sups[-1]
		tejas["r"] = Rect2(rt[0], tejas["r"].position.y, rt[2], tejas["r"].size.y)
	match v["sub"]:
		"incendio": _incendio(v)
		"gato": _gato(v)
		"madera": _madera(v)
		"mano": _mano(v)
		_: _pretiles()
	zona_total = Rect2(0, 0, obra.ancho, obra.fondo).grow(ALERO + 0.2)
	for r in ocupa:
		zona_total = zona_total.merge(r)
	for s in sups:
		zona_total = zona_total.merge(s["r"])
		for p in s["planos"]:
			y_max = maxf(y_max, p[0] + p[1] * s["r"].get_center().x + p[2] * s["r"].get_center().y)
	for z in _m:
		if not _m[z].vacia():
			mallas[z] = _m[z].hacer()
	_m.clear()


# ---------------------------------------------------------------- azoteas

func _azotea(t: Dictionary, d: Dictionary) -> void:
	var r := Rect2(t["r"][0], t["r"][1], t["r"][2], t["r"][3])
	var y: float = t["y"] + 0.08
	azotea = {"r": r.grow(-0.12), "y": y, "pretil": t["alto"], "tope": t["y"] + t["alto"] + 0.07}
	if d.has("bloque"):
		_bloque(y)
	else:
		var s := _llano("techo", r.grow(0.12), y, "piedra")
		if d.has("salida"):
			_salida(Vector2(d["salida"][0] + 0.5, d["salida"][1] + 0.5), y, t["y"] - 3.0, s)
	# losa y pretiles (lo que choca)
	for q in _alrededor(r.grow(0.12), _hueco_losa()):
		_caja("techo", Vector3(q.get_center().x, y - 0.2, q.get_center().y), Vector3(q.size.x, 0.3, q.size.y))


## Los cuatro rectángulos que rodean un hueco (o el entero si no hay).
static func _alrededor(r: Rect2, h: Rect2) -> Array[Rect2]:
	if h.size == Vector2.ZERO:
		return [r]
	var l: Array[Rect2] = []
	for q in [Rect2(r.position, Vector2(r.size.x, h.position.y - r.position.y)), Rect2(r.position.x, h.end.y, r.size.x, r.end.y - h.end.y),
			Rect2(r.position.x, h.position.y, h.position.x - r.position.x, h.size.y), Rect2(h.end.x, h.position.y, r.end.x - h.end.x, h.size.y)]:
		if q.size.x > 0.01 and q.size.y > 0.01:
			l.append(q)
	return l


func _hueco_losa() -> Rect2:
	if caseton.size != Vector2.ZERO:
		return caseton
	for p in pasos:
		if p["tipo"] == "trampilla":
			return p["hoyo"]
	return Rect2()


## Pretiles que chocan, con el paso libre donde cruza una escalera (lado, u0, u1 en metros del lado; -1 = ninguno).
func _pretiles(lado := "", c0 := 0.0, c1 := 0.0) -> void:
	if azotea.is_empty():
		return
	var y: float = azotea["y"]
	var alto: float = azotea["pretil"] + 0.35  # un poco más que el muro: no se pasa sin querer
	for l in ["n", "s", "o", "e"]:
		var largo: float = obra.ancho if l in ["n", "s"] else obra.fondo
		var trozos := [[-0.12, largo + 0.12]]
		if l == lado:
			trozos = [[-0.12, c0], [c1, largo + 0.12]]
		for t in trozos:
			if t[1] - t[0] < 0.05:
				continue
			var c: float = (t[0] + t[1]) / 2
			var k: float = 0.0 if l in ["n", "o"] else float(obra.fondo if l == "s" else obra.ancho)
			var x : bool = l in ["n", "s"]
			_caja("techo", Vector3(c if x else k, y + alto / 2, k if x else c), Vector3(t[1] - t[0] if x else 0.26, alto, 0.26 if x else t[1] - t[0]))


## Trampilla de chapa en la azotea con escalera de hierro por dentro.
func _salida(c: Vector2, y: float, suelo: float, s: Dictionary) -> void:
	var i := _trampilla(c, y, suelo, "trampilla_metal", "techo", s)
	_poner("techo", "brocal", Transform3D(Basis.IDENTITY, Vector3(c.x, y, c.y)))
	pasos[i]["t"].origin.y += 0.26
	_llano("techo", Rect2(c - Vector2(0.62, 0.62), Vector2(1.24, 1.24)), y + 0.27, "metal")["hoyos"] = [i]
	var a := _nodo(escalas[-1]["salida"])
	nodos[a]["fin"] = true


## Trampilla en un suelo: la hoja, su hueco y la escala de debajo (plegable: baja cuando se abre).
func _trampilla(c: Vector2, y: float, suelo: float, hoja: String, zona: String, s: Dictionary) -> int:
	var i := pasos.size()
	var ancho := 1.0 if hoja == "trampilla_metal" else 0.92
	pasos.append({"tipo": "trampilla", "hoja": hoja, "zona": zona, "suelo": suelo, "y": y, "c": c,
		"t": Transform3D(Basis(Vector3.UP, PI / 2), Vector3(c.x - ancho / 2, y, c.y)),
		"hoyo": Rect2(c - Vector2.ONE * (HOYO / 2 - 0.05), Vector2.ONE * (HOYO - 0.1))})
	s["hoyos"] = [i]
	var sal := Vector3(c.x, y, c.y - 0.95)
	if zona == "techo" and sal.z < 0.55:  # pegada al muro: se sale de lado, no por encima del pretil
		sal = Vector3(c.x + (0.98 if c.x < obra.ancho / 2 else -0.98), y, maxf(c.y, 0.62))
	escalas.append({"pie": Vector3(c.x, suelo, c.y + 0.35), "cima": Vector3(c.x, y, c.y - 0.35), "salida": sal,
		"n": Vector3(0, 0, 1), "tipo": "madera" if zona == "atico" else "metal", "paso": i, "dentro": true})
	# el marco del agujero (el grueso del techo)
	var m := malla(zona)
	var mat := "madera" if zona == "atico" else "hormigon"
	var alto := y - (suelo + 2.78)
	for q in [[Vector3(0, 0, -1), 0.0], [Vector3(0, 0, 1), 0.0], [Vector3(1, 0, 0), PI / 2], [Vector3(-1, 0, 0), PI / 2]]:
		m.caja(mat, Vector3(c.x, y - alto / 2, c.y) + q[0] * (HOYO / 2 + 0.03), Vector3(1.02, alto + 0.02, 0.06), Color(0.62, 0.55, 0.45), false, Basis(Vector3.UP, q[1]))
	return i


# ---------------------------------------------------------------- el bloque: escalera hasta arriba y casetón

## Los pisos 3 a 5 están clausurados, pero su escalera se sube: huecos con puertas tapiadas y casetón en la azotea.
func _bloque(y: float) -> void:
	caseton = Rect2(5.88, 2.88, 3.24, 5.8)
	for q in _alrededor(Rect2(-0.12, -0.12, obra.ancho + 0.24, obra.fondo + 0.24), caseton):
		_llano("techo", q, y, "piedra")
	var hierro := Color(0.2, 0.32, 0.26)
	var ult := _nodo(Vector3(7.5, 3.0, 8.4), true)
	var n: int = obra.planta.get("fachada_mas", 3) + 1  # (el de nueve pisos sube más)
	for i in n:
		var b := 3.0 + i * 3.0
		var z := "hueco%d" % i
		var m := malla(z)
		var ida := marco(Vector3(6.5, b, 7.0), "e")  # +x del marco = hacia el norte
		var vuelta := marco(Vector3(8.5, b + 1.5, 4.0), "o")
		for t: Transform3D in [ida, vuelta]:
			_pisar(z, t, 0.0, -0.5, 3.0, 0.5, 0.0, 1.5, "piedra")
			for k in 9:  # escalones
				m.caja("hormigon", t * Vector3((k + 0.5) / 3.0, (k + 1) / 6.0 - 0.1, 0), Vector3(1.0, 0.2, 0.36), Color(0.72, 0.7, 0.66), true)
			var eje := Vector3(3.0, 1.5, 0).normalized()
			m.caja("hormigon", t * Vector3(1.55, 0.62, 0), Vector3(3.3, 0.14, 1.0), Color(0.6, 0.58, 0.55), false, t.basis * Basis(eje, Vector3(-eje.y, eje.x, 0), Vector3(0, 0, 1)))
		_llano(z, Rect2(6, 3, 3, 1), b + 1.5, "piedra")
		m.caja("hormigon", Vector3(7.5, b + 1.41, 3.5), Vector3(3.0, 0.18, 1.0), Color(0.68, 0.66, 0.62), true)
		_llano(z, Rect2(6, 7, 3, 3 if i < n - 1 else 1.68), b + 3.0, "piedra")
		var fin := 10.0 if i < n - 1 else 8.68
		m.caja("hormigon", Vector3(7.5, b + 2.91, (7.0 + fin) / 2), Vector3(3.0, 0.18, fin - 7.0), Color(0.68, 0.66, 0.62), true)
		var mad := Color(0.45, 0.2, 0.13)
		for q in [[Vector3(7.02, b, 7.0), Vector3(7.02, b + 1.5, 4.0)], [Vector3(7.98, b + 1.5, 4.0), Vector3(7.98, b + 3.0, 7.0)]]:
			_baranda(z, q[0], q[1], "metal", hierro)
		_baranda(z, Vector3(7.0, b + 1.5, 4.02), Vector3(8.0, b + 1.5, 4.02), "metal", hierro)
		_baranda(z, Vector3(7.0, b + 3.0, 6.98), Vector3(8.0, b + 3.0, 6.98), "metal", hierro)
		if i == n - 1:  # arriba del todo ya no sigue: se cierra el hueco de la izquierda
			_baranda(z, Vector3(6.0, b + 3.0, 6.98), Vector3(7.0, b + 3.0, 6.98), "metal", hierro)
		if i > 0:
			_paredes_hueco(m, b, mad, i)
			_caja(z, Vector3(5.95, b + 1.5, 6.5), Vector3(0.1, 3.0, 7.0))
			_caja(z, Vector3(9.05, b + 1.5, 6.5), Vector3(0.1, 3.0, 7.0))
			_caja(z, Vector3(7.5, b + 1.5, 2.95), Vector3(3.0, 3.0, 0.1))
			_caja(z, Vector3(7.5, b + 1.5, 10.0), Vector3(3.0, 3.0, 0.1))
		var a1 := _nodo(Vector3(6.5, b + 1.5, 3.5))
		var a2 := _nodo(Vector3(8.5, b + 1.5, 3.5))
		var a3 := _nodo(Vector3(8.5, b + 3.0, 7.4))
		var a0 := _nodo(Vector3(6.5, b, 7.35))
		_unir([ult, a0, a1, a2, a3])
		ult = a3
	_caseton(y)
	var p := _nodo(Vector3(7.5, y, 8.1))
	var f := _nodo(Vector3(7.5, y, 9.25))
	_unir([ult, p])
	_unir([p, f], 0)
	var e := []
	for q in [Vector2(5.2, 9.25), Vector2(5.2, 2.2), Vector2(9.8, 2.2), Vector2(9.8, 9.25)]:
		e.append(_nodo(Vector3(q.x, y, q.y)))
	_unir([f, e[0], e[1], e[2], e[3], f])
	_anillo = e + [f]


## Paredes por dentro (de una sola cara: desde fuera no estorban a la cámara), puertas clausuradas y cartel.
func _paredes_hueco(m: Malla, b: float, mad: Color, i: int) -> void:
	var zoc := Color(0.33, 0.42, 0.38)
	var cal := Color(0.8, 0.77, 0.68)
	for q in [[Vector3(6.02, 0, 10), Vector3(6.02, 0, 3), Vector3(1, 0, 0)], [Vector3(8.98, 0, 3), Vector3(8.98, 0, 10), Vector3(-1, 0, 0)],
			[Vector3(6, 0, 3.02), Vector3(9, 0, 3.02), Vector3(0, 0, 1)], [Vector3(9, 0, 9.88), Vector3(6, 0, 9.88), Vector3(0, 0, -1)]]:
		for h in [[0.0, 1.4, zoc], [1.4, 3.0, cal]]:
			var y0: float = b + h[0]
			var y1: float = b + h[1]
			m.plana("yeso", [q[0] + Vector3(0, y0, 0), q[1] + Vector3(0, y0, 0), q[1] + Vector3(0, y1, 0), q[0] + Vector3(0, y1, 0)], q[2], [h[2]])
	var hoja := Mat.pieza("puerta_dermatina")
	for lado in [-1.0, 1.0]:  # puertas de los vecinos, tapiadas
		var t := Transform3D(Basis(Vector3.UP, PI / 2 if lado < 0 else -PI / 2), Vector3(7.5 + lado * 1.46, b, 8.6 - lado * 0.5))
		if hoja != null:
			m.malla(hoja, t, Color(0.42, 0.2, 0.14) if i % 2 == 0 else Color(0.25, 0.3, 0.24))
		for k in 3:
			m.caja("madera", t * Vector3(0.5, 0.6 + k * 0.55, 0.09), Vector3(1.25, 0.15, 0.03), Color(0.75, 0.62, 0.45), false, t.basis * Basis(Vector3(0, 0, 1), [0.12, -0.2, 0.07][(k + i) % 3]))
	m.caja("pintura", Vector3(7.5, b + 1.75, 9.84), Vector3(1.15, 0.62, 0.03), Color(0.85, 0.79, 0.62), false)
	m.caja("madera", Vector3(7.5, b + 2.85, 6.5), Vector3(0.3, 0.05, 0.3), mad)


## La caseta de la azotea: paredes de ladrillo enlucido, tejadillo de chapa y puerta de hierro al sur.
func _caseton(y: float) -> void:
	var m := malla("caseton")
	var alto := 2.45
	var col: Color = obra.tinte * 0.92
	var x0 := caseton.position.x
	var z0 := caseton.position.y
	var x1 := caseton.end.x
	var z1 := caseton.end.y
	var g := 0.16
	var cal := Color(0.74, 0.72, 0.64)
	var p0 := 7.05  # hueco de la puerta
	var p1 := 7.95
	var trozos := [[Vector3((x0 + x1) / 2, 0, z0 + g / 2), Vector3(x1 - x0, alto, g)],
		[Vector3(x0 + g / 2, 0, (z0 + z1) / 2), Vector3(g, alto, z1 - z0)], [Vector3(x1 - g / 2, 0, (z0 + z1) / 2), Vector3(g, alto, z1 - z0)],
		[Vector3((x0 + p0) / 2, 0, z1 - g / 2), Vector3(p0 - x0, alto, g)], [Vector3((x1 + p1) / 2, 0, z1 - g / 2), Vector3(x1 - p1, alto, g)]]
	for t in trozos:
		m.caja(obra.piel["muro"], t[0] + Vector3(0, y + alto / 2 - 0.05, 0), t[1], col, true)
		_caja("caseton", t[0] + Vector3(0, y + alto / 2, 0), t[1])
		var dentro := Vector3(7.5, t[0].y, 5.8)
		var n := Vector3(signf(dentro.x - t[0].x), 0, 0) if t[1].x < 0.2 else Vector3(0, 0, signf(dentro.z - t[0].z))
		m.caja("yeso", t[0] + Vector3(0, y + alto / 2 - 0.05, 0) + n * (g / 2 + 0.006), Vector3(t[1].x if n.x == 0 else 0.01, alto - 0.02, t[1].z if n.z == 0 else 0.01), cal, true)
	m.caja(obra.piel["muro"], Vector3((p0 + p1) / 2, y + (1.92 + alto) / 2, z1 - g / 2), Vector3(p1 - p0, alto - 1.92, g), col, true)
	var b := Basis(Vector3(1, 0, 0), deg_to_rad(4.0))
	m.caja("hormigon", Vector3(7.5, y + alto + 0.02, (z0 + z1) / 2), Vector3(x1 - x0 + 0.5, 0.12, z1 - z0 + 0.5), Color(0.58, 0.56, 0.52), true, b)
	m.caja("chapa_techo", Vector3(7.5, y + alto + 0.1, (z0 + z1) / 2), Vector3(x1 - x0 + 0.6, 0.04, z1 - z0 + 0.6), Color(0.5, 0.36, 0.3), true, b)
	_llano("caseton", Rect2(6, 8.0, 3, 0.8), y, "piedra")
	_poner("caseton", "marco_atico", Transform3D(Basis.from_scale(Vector3(1, 1, 1)), Vector3(7.5, y, z1)), Color(0.4, 0.42, 0.4))
	pasos.append({"tipo": "puerta", "hoja": "puerta_atico", "zona": "caseton", "suelo": y, "y": y, "c": Vector2(7.5, z1), "metal": true,
		"t": Transform3D(Basis.IDENTITY, Vector3(7.07, y + 0.02, z1 - 0.05)), "n": Vector3(0, 0, 1)})


# ---------------------------------------------------------------- tejados por los que se anda

func _suave(t: Dictionary) -> void:
	var r: Array = t["r"]
	var g := 0.12
	var h: float = t["alto"]
	var y: float = t["y"]
	var tipo: String = t["tipo"]
	var todo := Rect2(r[0], r[1], r[2], r[3]).grow(g + ALERO)
	var planos := []
	# cada faldón: desde su borde (pared) hacia dentro sube con su pendiente
	var faldon := func(gx: float, gz: float, borde: float) -> void:
		var pend := Vector2(gx, gz).length()
		planos.append([y - borde + 0.1 * sqrt(1.0 + pend * pend), gx, gz])
	var x0: float = r[0] - g
	var x1: float = r[0] + r[2] + g
	var z0: float = r[1] - g
	var z1: float = r[1] + r[3] + g
	if tipo in ["dos_x", "cuatro"] or (tipo == "cuatro"):
		var p := h / ((minf(z1 - z0, x1 - x0) if tipo == "cuatro" else z1 - z0) / 2)
		faldon.call(0.0, p, p * z0)
		faldon.call(0.0, -p, -p * z1)
	if tipo in ["dos_z", "cuatro"]:
		var p := h / ((minf(z1 - z0, x1 - x0) if tipo == "cuatro" else x1 - x0) / 2)
		faldon.call(p, 0.0, p * x0)
		faldon.call(-p, 0.0, -p * x1)
	if tipo == "agua_n":  # sube hacia el sur
		var p := h / float(r[3])
		faldon.call(0.0, p, p * r[1])
	sups.append({"r": todo, "planos": planos, "zona": "techo", "mat": "tejado"})


# ---------------------------------------------------------------- áticos

func _atico(t: Dictionary, a: Dictionary) -> void:
	var r: Array = t["r"]
	var y: float = t["y"] + 0.04
	var h: float = t["alto"]
	var g := 0.12
	var bm: float = r[1] + r[3] / 2.0
	var pend : float = h / (r[3] / 2.0 + g)
	var medio: float = (h - 1.5) / pend  # hasta donde se cabe (casi) de pie
	var x0: float = r[0] - g
	var x1: float = r[0] + r[2] + g
	var banda := Rect2(x0 + 0.05, bm - medio, x1 - x0 - 0.1, medio * 2)
	atico = {"r": banda, "y": y, "bm": bm, "alto": h, "pend": pend, "x0": x0, "x1": x1, "puerta": a["puerta"], "ventana": a["ventana"]}
	var s := _llano("atico", Rect2(x0, bm - medio - 0.2, x1 - x0, medio * 2 + 0.4), y, "madera")
	var m := malla("atico")
	# suelo de tablas de punta a punta, con el hueco de la trampilla
	var c := Vector2(a["trampilla"][0] + 0.5, a["trampilla"][1] + 0.5)
	var hoyo := Rect2(c - Vector2.ONE * HOYO / 2, Vector2.ONE * HOYO)
	var bajo: float = (h - 0.12) / pend
	for q in _alrededor(Rect2(x0 + 0.1, bm - bajo, x1 - x0 - 0.2, bajo * 2), hoyo):
		m.plana("madera_suelo", [Vector3(q.position.x, y, q.position.y), Vector3(q.end.x, y, q.position.y), Vector3(q.end.x, y, q.end.y), Vector3(q.position.x, y, q.end.y)], Vector3.UP, [Color(0.55, 0.47, 0.38)])
	for q in _alrededor(Rect2(x0, bm - medio - 0.3, x1 - x0, medio * 2 + 0.6), hoyo):
		_caja("atico", Vector3(q.get_center().x, y - 0.14, q.get_center().y), Vector3(q.size.x, 0.2, q.size.y))
	# el faldón no deja arrimarse más (sin asomar por encima de las tejas: al resbalar por fuera frenaría en seco)
	var murete := maxf(0.5, 1.45 - 0.52 * pend)
	for l in [-1.0, 1.0]:
		_caja("atico", Vector3((x0 + x1) / 2, y + murete / 2, bm + l * (medio + 0.42)), Vector3(x1 - x0, murete, 0.2))
	var i := _trampilla(c, y, y - 3.04, "trampilla_madera", "atico", s)
	# frontones: chocan, menos en los huecos
	for q in [["o", x0], ["e", x1]]:
		var d := 0.0
		if a["puerta"] == q[0]:
			d = 0.45
		elif a["ventana"] == q[0]:
			d = 0.4
		if d == 0.0:
			_caja("atico", Vector3(q[1], y + 1.2, bm), Vector3(0.2, 2.4, medio * 2 + 0.6))
			continue
		for l in [-1.0, 1.0]:
			_caja("atico", Vector3(q[1], y + 1.2, bm + l * (medio + 0.3 + d) / 2), Vector3(0.2, 2.4, medio + 0.3 - d))
		var t_paso := marco(Vector3(q[1], y, bm), q[0])
		if a["puerta"] == q[0]:
			_poner("marcos", "marco_atico", t_paso, obra.tinte_marco)
			pasos.append({"tipo": "puerta", "hoja": "puerta_atico", "zona": "techo", "suelo": y, "y": y, "c": Vector2(q[1], bm),
				"t": t_paso * Transform3D(Basis.IDENTITY, Vector3(-0.43, 0.02, 0.0)), "n": t_paso.basis.z})
			var u := _nodo(Vector3(q[1], y, bm) - t_paso.basis.z * 0.7)
			nodos[u]["puerta"] = pasos.size() - 1
		else:
			_poner("marcos", "marco_ventana_atico", t_paso * Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0)), obra.tinte_marco)
			pasos.append({"tipo": "ventana", "hoja": "hoja_ventana_atico", "zona": "techo", "suelo": y, "y": y + 0.5, "c": Vector2(q[1], bm),
				"t": t_paso * Transform3D(Basis.IDENTITY, Vector3(-0.41, 0.52, 0.0)), "n": t_paso.basis.z})
	_vigas(m, x0, x1, bm, y, h, pend, c.x)
	atico["trampilla"] = i
	# los infectados: por el medio, rodeando la trampilla
	var ns := []
	for x in [x0 + 0.9, c.x - 0.9, c.x + 0.9, x1 - 0.9]:
		ns.append(_nodo(Vector3(clampf(x, x0 + 0.7, x1 - 0.7), y, bm + (-0.45 if absf(c.y - bm) < 0.3 else 0.0))))
	_unir(ns)
	atico["nodos"] = ns


## Tirantes, pendolones y cabios: lo que se ve al mirar arriba (lo de encima se esconde con el tejado).
func _vigas(m: Malla, x0: float, x1: float, bm: float, y: float, h: float, pend: float, xt: float) -> void:
	var v := malla("vigas")
	var col := Color(0.46, 0.36, 0.26)
	var n := maxi(2, roundi((x1 - x0) / 1.1))
	for i in n + 1:
		var x := lerpf(x0 + 0.2, x1 - 0.2, float(i) / n)
		for l in [-1.0, 1.0]:
			var a := Vector3(x, y - 0.04 + h - 0.09, bm)
			var b := Vector3(x, y + 0.02, bm + l * (h - 0.12) / pend)
			var eje := (b - a).normalized()
			v.caja("madera", (a + b) / 2, Vector3(a.distance_to(b), 0.13, 0.08), col, false, Basis(eje, Vector3(1, 0, 0).cross(eje), Vector3(1, 0, 0)))
	v.caja("madera", Vector3((x0 + x1) / 2, y + h - 0.2, bm), Vector3(x1 - x0 - 0.2, 0.16, 0.1), col)
	var tir := maxi(1, floori((x1 - x0) / 3.2))
	for i in tir:
		var x := lerpf(x0, x1, (i + 1.0) / (tir + 1))
		if absf(x - xt) < 0.7:
			x += 1.0
		var alto := 2.02  # tirante por encima de la cabeza
		if h > alto + 0.35:
			v.caja("madera", Vector3(x, y + alto, bm), Vector3(0.1, 0.14, (h - alto) / pend * 2), col * 1.1)
			v.caja("madera", Vector3(x, y + (alto + h) / 2, bm), Vector3(0.1, h - alto, 0.1), col)
	# zócalo de tablas donde el techo toca el suelo
	for l in [-1.0, 1.0]:
		m.caja("tabla", Vector3((x0 + x1) / 2, y + 0.2, bm + l * (h - 0.42) / pend), Vector3(x1 - x0 - 0.22, 0.4, 0.03), Color(0.4, 0.32, 0.24))


# ---------------------------------------------------------------- escaleras por fuera

## Zigzag de hierro: tramos de 3 m por dos carriles y un rellano en cada punta.
func _incendio(v: Dictionary) -> void:
	var lado: String = v.get("lado", "")
	var esp: bool = v.get("esp", false)
	var alto: float = azotea["y"] - 0.08
	var n := roundi(alto / 3.0)
	var largo: float = obra.ancho if lado in ["n", "s"] else obra.fondo
	var k := largo / 2 - 2.9  # empieza aquí (centrada)
	var pie := _punto_pared(lado, k if not esp else largo - k)
	var t := marco(pie, lado, esp if lado in ["s", "o"] else not esp)
	_ocupar(t, -0.6, 0.0, 6.4, 2.6)
	var nodo_ant := _nodo(t * Vector3(0.45, 0, 0.5), true)
	for i in n:
		var b := i * 3.0
		var ida := i % 2 == 0
		var falta: bool = i == 0 and v.get("rota", false)
		var v0 := 1.0 if (i % 2) == ((n - 1) % 2) else 0.0  # el último tramo va por el carril de fuera: el de la pared es para el paso del pretil
		var u0 := 1.1 if ida else 4.7
		var u1 := 4.7 if ida else 1.1
		var rell := Transform3D(Basis.IDENTITY if ida else Basis.from_scale(Vector3(-1, 1, 1)), Vector3(4.7 if ida else 1.1, b + 3.0, 0))
		var tr := Transform3D(Basis.IDENTITY if ida else Basis.from_scale(Vector3(-1, 1, 1)), Vector3(u0, b, v0))
		if not falta:
			_poner("fuera", "incendio_tramo", t * tr)
			_pisar("fuera", t, minf(u0, u1), v0, maxf(u0, u1), v0 + 0.95, b if ida else b + 3.0, b + 3.0 if ida else b)
			for w in ([0.96] if v0 < 0.5 else [0.96, 1.9]):
				_tope("fuera", t * Vector3(u0, b, w), t * Vector3(u1, b + 3.0, w))
			if i == 0:
				_bajo_tramo(t, 1.1, v0, 4.7, v0 + 0.9, 3.0)
		else:  # el tramo caído, tirado al lado
			var caido := Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3(0, 0, 1), -atan2(3.0, 3.6)), Vector3(0.9, 0.12, 2.3))
			_poner("fuera", "incendio_tramo", t * caido)
			_choque("fuera", t * Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.9, 0.2, 2.3) + Basis(Vector3.UP, 0.5) * Vector3(2.35, 0, 0.45)) if not t.basis.determinant() < 0.0 else Transform3D(Basis(Vector3.UP, GIROS[lado] - 0.5), t * (Vector3(0.9, 0.2, 2.3) + Basis(Vector3.UP, 0.5) * Vector3(2.35, 0, 0.45))), Vector3(4.6, 0.4, 0.9))
		_poner("fuera", "incendio_rellano", t * rell)
		var ru0 := 4.7 if ida else 0.0
		_pisar("fuera", t, ru0 - (0.1 if ida else 0.0), 0.0, ru0 + 1.1 + (0.0 if ida else 0.1), 1.9, b + 3.0, b + 3.0)
		var ext := 5.8 if ida else 0.0
		_tope("fuera", t * Vector3(ext, b + 3.0, 0), t * Vector3(ext, b + 3.0, 1.9))
		_tope("fuera", t * Vector3(ru0, b + 3.0, 1.9), t * Vector3(ru0 + 1.1, b + 3.0, 1.9))
		if i == n - 1:  # arriba: el otro carril se cierra
			var uu := 4.68 if ida else 1.12
			_baranda("fuera", t * Vector3(uu, b + 3.0, 0.02), t * Vector3(uu, b + 3.0, 0.92))
		var a := _nodo(t * Vector3(u0 + (-0.45 if ida else 0.45), b, v0 + 0.47))
		var c := _nodo(t * Vector3(u1 + (0.45 if ida else -0.45), b + 3.0, v0 + 0.47))
		_unir([nodo_ant, a])
		if not falta:
			_unir([a, c])
		nodo_ant = c
	# pared de los pisos de arriba (la casa solo choca donde tiene interior)
	for q in range(obra.pisos, n):
		_caja_en("fuera", marco(_punto_pared(lado, largo / 2), lado), Vector3(0, q * 3.0 + 1.5, -0.12), Vector3(largo, 3.0, 0.2))
	# por encima del pretil
	var par := n % 2 == 1
	var cu := 5.25 if par else 0.55
	_paso_pretil(t, cu, alto)
	var fin := _nodo(t * Vector3(cu, azotea["y"], -1.5))
	nodos[fin]["fin"] = true
	var caja := AABB(Vector3(caseton.position.x, -1, caseton.position.y), Vector3(caseton.size.x, 99, caseton.size.y)).grow(0.25)
	for q in _anillo:  # la vuelta alrededor de la caseta de la escalera
		if caja.intersects_segment(nodos[fin]["p"], nodos[q]["p"]) == null:
			_unir([fin, q])
	_unir([nodo_ant, _nodo(t * Vector3(cu, alto, 1.4)), fin])
	var p := t * Vector3(cu, 0, 0)
	var u := p.x if lado in ["n", "s"] else p.z
	_pretiles(lado, u - 0.46, u + 0.46)


func _paso_pretil(t: Transform3D, cu: float, alto: float) -> void:
	_poner("techo", "incendio_paso", t * Transform3D(Basis.IDENTITY, Vector3(cu, alto + 0.02, 0)))
	var q := t * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(cu, 0, 0))  # su +x va hacia dentro de la azotea
	_pisar("techo", q, -1.0, -0.45, -0.25, 0.45, alto, alto + 0.8)
	_pisar("techo", q, -0.25, -0.45, 0.25, 0.45, alto + 0.8, alto + 0.8)
	_pisar("techo", q, 0.25, -0.45, 1.0, 0.45, alto + 0.8, alto + 0.08)
	for w in [-0.47, 0.47]:
		_tope("techo", q * Vector3(-0.85, alto, w), q * Vector3(0.85, alto, w), 1.8)


func _punto_pared(lado: String, u: float) -> Vector3:
	match lado:
		"n": return Vector3(u, 0, -PARED)
		"s": return Vector3(u, 0, obra.fondo + PARED)
		"o": return Vector3(-PARED, 0, u)
	return Vector3(obra.ancho + PARED, 0, u)


## Sitio de esa pared sin puertas ni ventanas (para una escalera de mano o de gato). -1 si no hay.
func libre(lado: String, ancho := 0.55) -> float:
	var largo: float = obra.ancho if lado in ["n", "s"] else obra.fondo
	var mal := []
	for q in obra.ventanas + obra.puertas:
		if q["lado"] == lado and (not q.has("fuera") or q["fuera"]):
			mal.append([q["pos"].x if lado in ["n", "s"] else q["pos"].z, float(q.get("ancho", 1.0)) / 2])
	for q in obra.portones:
		if q["lado"] == lado:
			mal.append([q["pos"].x if lado in ["n", "s"] else q["pos"].z, float(q["ancho"])])
	var mejor := -1.0
	var hueco := 0.0
	var u := 0.8
	while u <= largo - 0.8:
		var d := minf(u + 0.2, largo - u + 0.2)
		for q in mal:
			d = minf(d, absf(u - q[0]) - q[1])
		if d > hueco:
			hueco = d
			mejor = u
		u += 0.1
	return mejor if hueco >= ancho else -1.0


## Escalera de hierro fija a la pared, hasta la azotea; con aros a partir de los dos metros y medio.
func _gato(v: Dictionary) -> void:
	var lado: String = v.get("lado", "")
	var u := libre(lado)
	var t := marco(_punto_pared(lado, u), lado)
	var y: float = azotea["y"]
	var y_cima := y + maxf(0.0, float(azotea["pretil"]) - 0.75)
	var n := floori((y - 0.1) / 1.2)
	for i in n:
		var b := y - (i + 1) * 1.2
		_poner("fuera", "gato_aros" if b > 2.3 else "gato_tramo", t * Transform3D(Basis.IDENTITY, Vector3(0, b, 0)))
	_poner("fuera", "gato_cima", t * Transform3D(Basis.IDENTITY, Vector3(0, y_cima, 0)))
	_ocupar(t, -0.5, 0, 0.5, 1.2)
	escalas.append({"pie": t * Vector3(0, 0, 0.22), "cima": t * Vector3(0, y_cima + 0.75, 0.22), "salida": t * Vector3(0, y, -1.05), "sobre": t * Vector3(0, y_cima + 0.82, -0.2),
		"n": t.basis.z, "tipo": "metal", "paso": -1, "dentro": false})
	_nodo(t * Vector3(0, 0, 0.9), true)
	nodos[-1]["pie"] = true
	_pretiles()


## Escalera de madera de un piso, pegada al frontón, hasta la puerta del ático.
func _madera(v: Dictionary) -> void:
	var lado: String = atico["puerta"]
	var esp: bool = v.get("esp", false)
	var y: float = atico["y"]
	var c := Vector3(atico["x0"] - 0.02 if lado == "o" else atico["x1"] + 0.02, 0, atico["bm"])
	var t := marco(c, lado, esp)
	_ocupar(t, -4.6, 0, 0.8, 1.3)
	_poner("fuera", "madera_tramo", t * Transform3D(Basis.IDENTITY, Vector3(-4.0, 0, 0)))
	_poner("fuera", "madera_rellano", t * Transform3D(Basis.IDENTITY, Vector3(-0.6, y, 0)))
	_pisar("fuera", t, -4.0, 0.0, -0.6, 1.0, 0.0, y, "madera")
	_pisar("fuera", t, -0.62, -0.2, 0.6, 1.1, y, y, "madera")
	_bajo_tramo(t, -4.0, 0.05, -0.6, 1.0, y)
	_tope("fuera", t * Vector3(-4.0, 0, 1.04), t * Vector3(-0.6, y, 1.04))
	_tope("fuera", t * Vector3(-0.6, y, 1.12), t * Vector3(0.62, y, 1.12))
	_tope("fuera", t * Vector3(0.62, y, 0), t * Vector3(0.62, y, 1.12))
	for p in [Vector3(0.55, 1.5, 1.0), Vector3(-0.55, 1.5, 1.0)]:
		_caja_en("fuera", t, p, Vector3(0.12, 2.6, 0.12))
	# el frontón por encima de la pared: mientras se sube no se atraviesa
	for l in [[-1.6, -0.45], [0.45, 0.8]]:
		_caja_en("fuera", t, Vector3((l[0] + l[1]) / 2, y + 0.9, -0.12), Vector3(l[1] - l[0], 1.8, 0.2))
	for q in nodos.size():
		if nodos[q].has("puerta"):
			var a := _nodo(t * Vector3(-4.5, 0, 0.5), true)
			var b := _nodo(t * Vector3(-0.7, y, 0.52))
			var d := _nodo(t * Vector3(0, y, 0.55))
			_unir([a, b, d])
			_unir([d, q], nodos[q]["puerta"])
			_unir([q, atico["nodos"][0 if lado == "o" else 3]])
			break


## Escalera de mano apoyada: a la puerta del ático, o al alero de un tejado bajo.
func _mano(v: Dictionary) -> void:
	var lado: String = v.get("lado", "")
	var sube: float
	var t: Transform3D
	var salida: Vector3
	var paso := -1
	var sobre := Vector3.INF
	if not atico.is_empty():
		var vent: bool = v.get("vent", false) and atico["ventana"] != ""
		lado = atico["ventana" if vent else "puerta"]
		t = marco(Vector3(atico["x0"] if lado == "o" else atico["x1"], 0, atico["bm"]), lado)
		sube = atico["y"]
		salida = t * Vector3(0, sube, -0.75)
		for i in pasos.size():
			if pasos[i]["tipo"] == ("ventana" if vent else "puerta"):
				paso = i
		if vent:  # se entra por encima del alféizar
			sube += 0.5
			sobre = t * Vector3(0, sube + 0.05, -0.05)
	elif not azotea.is_empty():
		t = marco(_punto_pared(lado, libre(lado)), lado)
		sube = azotea["tope"]
		salida = t * Vector3(0, azotea["y"], -0.8)
		sobre = t * Vector3(0, sube + 0.05, -0.1)
		_pretiles()
	else:
		var u := libre(lado, 0.3)
		t = marco(_punto_pared(lado, u) , lado) * Transform3D(Basis.IDENTITY, Vector3(0, 0, ALERO + 0.06))
		var borde := t * Vector3(0, 0, -0.12)
		sube = altura(borde.x, borde.z, 99.0, {})
		var d := t * Vector3(0, 0, -0.95)
		salida = Vector3(d.x, altura(d.x, d.z, 99.0, {}), d.z)
	var larga := sube > 4.0
	var largo := 6.85 if larga else 4.15
	var a := deg_to_rad(15.0)
	var pie_z := sube * tan(a) + 0.07
	var b := Basis(Vector3(1, 0, 0), -a)
	_poner("fuera", "mano_larga" if larga else "mano_corta", t * Transform3D(b, Vector3(0, 0, pie_z)))
	_ocupar(t, -0.5, 0, 0.5, pie_z + 0.8)
	var e := {"pie": t * Vector3(0, 0, pie_z), "cima": t * Vector3(0, sube + 0.1, pie_z - (sube + 0.1) * tan(a)), "salida": salida,
		"n": t.basis.z, "tipo": "madera", "paso": paso, "dentro": false}
	if sobre != Vector3.INF:
		e["sobre"] = sobre
	assert(largo > sube)
	escalas.append(e)
	_nodo(t * Vector3(0, 0, pie_z + 0.7), true)
	nodos[-1]["pie"] = true
