extends RefCounted
## LA OBRA: lee una planta de datos/plantas_casas.gd y calcula TODO lo que se puede compartir entre casas iguales:
## las mallas (paredes por tramos, suelos, escaleras, tejado, versión de lejos), los choques, las ventanas y puertas,
## las habitaciones y por dónde se puede andar. edificio.gd la pone en el mundo. Se hace una vez por modelo.
## Medidas en metros, locales al edificio: x hacia el este, z hacia el sur, (0,0) = esquina noroeste.

const Plantas = preload("res://datos/plantas_casas.gd")
const PlantasTiendas = preload("res://datos/plantas_tiendas.gd")
const PlantasLugares = preload("res://datos/plantas_lugares.gd")
const PlantasAldeas = preload("res://datos/plantas_aldeas.gd")
const Mat = preload("res://scripts/3d/casas/materiales_casa.gd")
const Malla = preload("res://scripts/3d/casas/malla_casa.gd")

const ALTO := 3.0
const GRUESO := 0.24  # paredes de fuera
const Techos = preload("res://datos/techos.gd")
const FINO := 0.16  # paredes de dentro
const ALERO := 0.45
const DIR := {"n": Vector2i(0, -1), "s": Vector2i(0, 1), "e": Vector2i(1, 0), "o": Vector2i(-1, 0)}
const CONTRARIO := {"n": "s", "s": "n", "e": "o", "o": "e"}
const CORTE := Color(0.035, 0.03, 0.026)  # lo que se ve al cortar una pared por arriba

## Cuartos sin paredes ni techo propios. Lo que llevan en el borde de fuera: "almena" (y murete por dentro), "antepecho" o nada.
const AL_AIRE := {"adarve": "almena", "terraza": "antepecho", "losa": "", "anden": "", "paso": "", "ruina": "", "escalon": "", "pabellon": ""}
const MACIZO := "macizo"  # muralla por dentro: ni se ve ni se entra

enum { LIBRE, PARED, PUERTA, HUECO, VENTANA }

var clave := ""
var nombre_planta := ""
var planta: Dictionary
var piel: Dictionary
var azar := RandomNumberGenerator.new()
var ancho := 0
var fondo := 0
var pisos := 1
var tinte := Color.WHITE
var tinte_marco := Color.WHITE
var tinte_techo := Color.WHITE

var paredes: Array = []  # por piso: [{malla, centro, dir "x"/"z", largo, fuera}]
var suelos: Array = []  # por piso: ArrayMesh (suelo, escalera, barandas)
var cielos: Array = []  # por piso: ArrayMesh del techo que se ve desde dentro
var cajas: Array = []  # por piso: [[centro, tamaño]]
var ventanas: Array = []  # [{pos, lado, ancho, bajo, alto, casilla, piso, largo_x}]
var puertas: Array = []  # [{pos, lado, casilla, piso, fuera}]
var portones: Array = []
var cuartos: Array = []  # habitaciones (contrato con el módulo de muebles)
var superficies: Array = []  # [{c: Vector2i, piso, h0, h1, dir}]
var de_casilla := {}  # Vector2i -> [índices de superficies]
var bordes: Array = []  # por piso: {Vector3i(x, y, 0 = norte | 1 = oeste): tipo}
var malla_techo: ArrayMesh
var mallas_extra := {}  # piso -> ArrayMesh (faldones y balcones que se esconden con ese piso)
var malla_porche: ArrayMesh
var malla_lejos: ArrayMesh
var alto_total := 3.0

var _lejos: Malla
var _extra := {}

static var _hechas := {}


## Planta por su nombre: casas o tiendas.
static func plano_de(nombre: String) -> Dictionary:
	if PlantasAldeas.tiene(nombre):
		return PlantasAldeas.dar(nombre)
	if PlantasLugares.tiene(nombre):
		return PlantasLugares.dar(nombre)
	return PlantasTiendas.PLANTAS[nombre] if PlantasTiendas.PLANTAS.has(nombre) else Plantas.PLANTAS[nombre]


static func pedir(nombre: String, semilla: int) -> RefCounted:
	var r := RandomNumberGenerator.new()
	r.seed = semilla
	var pl: Dictionary = plano_de(nombre)
	if Fisica.on("techos"):  # tejados con ático de verdad y huecos para subir (datos/techos.gd)
		pl = Techos.ajustar(nombre, pl)
	var n_piel: String = pl["pieles"][r.randi() % pl["pieles"].size()]
	var p: Dictionary = Plantas.PIELES.get(n_piel, {})
	for otras in [PlantasLugares, PlantasAldeas]:
		p = otras.PIELES.get(n_piel, p)
	p = p.duplicate()
	p["clave"] = n_piel
	var a: int = r.randi() % p["tintes"].size()
	var b: int = r.randi() % p["marco"].size()
	var c: int = r.randi() % p["tinte_techo"].size()
	var k := "%s/%s/%d/%d/%d" % [nombre, n_piel, a, b, c]
	if not _hechas.has(k):
		var o = load("res://scripts/3d/casas/obra_casa.gd").new()
		o.clave = k
		o.planta = pl
		o.nombre_planta = nombre
		o.piel = p
		o.tinte = col(p["tintes"][a])
		o.tinte_marco = col(p["marco"][b])
		o.tinte_techo = col(p["tinte_techo"][c])
		o.azar.seed = hash(k)
		o._hacer()
		_hechas[k] = o
	return _hechas[k]


static func col(hex: String) -> Color:
	return Color(hex).srgb_to_linear()


# ---------------------------------------------------------------- consultas

func letra(p: int, x: int, y: int) -> String:
	if p < 0 or p >= pisos or x < 0 or y < 0 or x >= ancho or y >= fondo:
		return "."
	return planta["pisos"][p]["plano"][y][x]


func tipo_de(p: int, l: String) -> String:
	return "" if l == "." else planta["pisos"][p]["cuartos"][l]


static func clave_borde(x: int, y: int, lado: String) -> Vector3i:
	match lado:
		"n": return Vector3i(x, y, 0)
		"s": return Vector3i(x, y + 1, 0)
		"o": return Vector3i(x, y, 1)
	return Vector3i(x + 1, y, 1)


func borde(p: int, c: Vector2i, lado: String) -> int:
	if p < 0 or p >= bordes.size():
		return LIBRE
	return bordes[p].get(clave_borde(c.x, c.y, lado), LIBRE)


## Altura de una superficie en un punto (local).
func altura_en(s: Dictionary, x: float, z: float) -> float:
	if s["h0"] == s["h1"]:
		return s["h0"]
	var c: Vector2i = s["c"]
	var t := 0.0
	match s["dir"]:
		"n": t = 1.0 - (z - c.y)
		"s": t = z - c.y
		"e": t = x - c.x
		"o": t = 1.0 - (x - c.x)
	return lerpf(s["h0"], s["h1"], clampf(t, 0.0, 1.0))


func altura_borde(s: Dictionary, lado: String) -> float:
	var d := Vector2(DIR[lado]) * 0.5
	return altura_en(s, s["c"].x + 0.5 + d.x, s["c"].y + 0.5 + d.y)


## La superficie que pisa alguien que está a la altura y: la más alta a la que llega; si no, la más baja.
func superficie(x: float, z: float, y: float) -> int:
	var l: Array = de_casilla.get(Vector2i(floori(x), floori(z)), [])
	var mejor := -1
	var h_mejor := -99.0
	var baja := -1
	var h_baja := 99.0
	for i in l:
		var h := altura_en(superficies[i], x, z)
		if h <= y + 1.1 and h > h_mejor:
			h_mejor = h
			mejor = i
		if h < h_baja:
			h_baja = h
			baja = i
	return mejor if mejor >= 0 else baja


## ¿Se pasa andando de la superficie a a la b por ese lado? (sin mirar paredes)
func enlaza(a: Dictionary, b: Dictionary, lado: String) -> bool:
	return absf(altura_borde(a, lado) - altura_borde(b, CONTRARIO[lado])) < 0.35


var _juntas := {}
var _por_juntar := {}  # piso -> Malla con todas sus paredes (se llena al levantar la obra)

## Todas las paredes de un piso en una sola malla (de lejos y en primera persona se dibuja esta).
func junta(p: int) -> ArrayMesh:
	if not _juntas.has(p):
		_juntas[p] = _por_juntar[p].hacer() if _por_juntar.has(p) else ArrayMesh.new()  # (un piso al aire no tiene paredes)
		_por_juntar.erase(p)
	return _juntas[p]


## ¿Esta puerta de dentro da de un portal o pasillo común a una vivienda? (puerta acolchada)
func nombre_cuarto_pasillo(d: Dictionary) -> bool:
	if not planta["nombre"].contains("Khrush"):
		return false
	var c: Vector2i = d["casilla"]
	var o := c - (Vector2i(0, 1) if d["dir"] == "x" else Vector2i(1, 0))
	var t := [tipo_de(d["piso"], letra(d["piso"], c.x, c.y)), tipo_de(d["piso"], letra(d["piso"], o.x, o.y))]
	return "escalera" in t


# ---------------------------------------------------------------- la obra

func _hacer() -> void:
	pisos = planta["pisos"].size()
	fondo = planta["pisos"][0]["plano"].size()
	ancho = planta["pisos"][0]["plano"][0].length()
	alto_total = pisos * ALTO
	_lejos = Malla.new()
	for p in pisos:
		_marcar_bordes(p)
	_calcular_superficies()
	for p in pisos:
		var lista := []
		cajas.append([])
		var suelo := Malla.new()
		for t in _tramos(p):
			_pared(p, t, lista)
		_suelo(p, suelo)
		_esquinas(p, suelo)
		_escaleras(p, suelo)
		_barandas(p, suelo)
		_fijos(p, suelo)
		paredes.append(lista)
		suelos.append(suelo.hacer())
		cielos.append(_cielo(p))
		_habitaciones(p)
	_tejados()
	malla_lejos = _lejos.hacer()
	_lejos = null
	_extra.clear()


func _marcar_bordes(p: int) -> void:
	var b := {}
	for y in fondo + 1:
		for x in ancho + 1:
			if letra(p, x, y) != letra(p, x, y - 1):
				b[Vector3i(x, y, 0)] = PARED
			if letra(p, x, y) != letra(p, x - 1, y):
				b[Vector3i(x, y, 1)] = PARED
	var d: Dictionary = planta["pisos"][p]
	for t in d.get("puertas", []):
		var q: PackedStringArray = t.split(",")
		b[clave_borde(int(q[0]), int(q[1]), q[2])] = PUERTA
	for t in d.get("arcos", []):
		var q: PackedStringArray = t.split(",")
		b[clave_borde(int(q[0]), int(q[1]), q[2])] = HUECO
	for t in d.get("portones", []):
		for i in t[3]:
			var s := Vector2i(t[0] + i, t[1]) if t[2] in ["n", "s"] else Vector2i(t[0], t[1] + i)
			b[clave_borde(s.x, s.y, t[2])] = HUECO
	bordes.append(b)


func _hoyos(p: int) -> Dictionary:
	var r := {}
	for e in planta.get("escaleras", []):
		if e["piso"] == p - 1:
			for t in e["tramos"]:
				for y in t["r"][3]:
					for x in t["r"][2]:
						r[Vector2i(t["r"][0] + x, t["r"][1] + y)] = true
	for h in planta["pisos"][p].get("huecos", []):
		for y in h[3]:
			for x in h[2]:
				r[Vector2i(h[0] + x, h[1] + y)] = true
	return r


func _calcular_superficies() -> void:
	for p in pisos:
		var rampas := {}
		for e in planta.get("escaleras", []):
			if e["piso"] != p:
				continue
			for t in e["tramos"]:
				var r: Array = t["r"]
				var largo: int = r[3] if t["dir"] in ["n", "s"] else r[2]
				for y in r[3]:
					for x in r[2]:
						var j: int = {"n": r[3] - 1 - y, "s": y, "e": x, "o": r[2] - 1 - x}[t["dir"]]
						var c := Vector2i(r[0] + x, r[1] + y)
						rampas[c] = true
						_superficie({"c": c, "piso": p, "dir": t["dir"], "rampa": true,
							"h0": p * ALTO + lerpf(t["de"], t["a"], float(j) / largo),
							"h1": p * ALTO + lerpf(t["de"], t["a"], float(j + 1) / largo)})
		var hoyos := _hoyos(p)
		for y in fondo:
			for x in ancho:
				var c := Vector2i(x, y)
				if letra(p, x, y) != "." and not rampas.has(c) and not hoyos.has(c):
					_superficie({"c": c, "piso": p, "dir": "", "rampa": false, "h0": p * ALTO, "h1": p * ALTO})


func _superficie(s: Dictionary) -> void:
	if not de_casilla.has(s["c"]):
		de_casilla[s["c"]] = []
	de_casilla[s["c"]].append(superficies.size())
	superficies.append(s)


# ---------------------------------------------------------------- paredes

## Bordes seguidos con las mismas dos habitaciones: [{dir, k (línea), u0, u1, a, b}]  a = norte/oeste, b = sur/este
func _tramos(p: int) -> Array:
	var r := []
	for eje in 2:
		var lineas := (fondo if eje == 0 else ancho) + 1
		var largo := ancho if eje == 0 else fondo
		for k in lineas:
			var ini := -1
			var par := ""
			for u in largo + 1:
				var a := "."
				var b := "."
				if u < largo:
					a = letra(p, u, k - 1) if eje == 0 else letra(p, k - 1, u)
					b = letra(p, u, k) if eje == 0 else letra(p, k, u)
				var nuevo := (a + b) if a != b else ""
				if nuevo != par:
					if par != "":
						r.append({"dir": "x" if eje == 0 else "z", "k": k, "u0": ini, "u1": u, "a": par[0], "b": par[1]})
					ini = u
					par = nuevo
	return r


func _hay_pared(p: int, x: int, y: int, eje: int) -> bool:
	return bordes[p].has(Vector3i(x, y, eje))


## La calle, o un cuarto al aire libre (adarve, terraza, andén, ruina...).
func _es_calle(p: int, l: String) -> bool:
	return l == "." or AL_AIRE.has(tipo_de(p, l))


## El borde de una terraza o de la muralla: almenas hacia fuera, murete en los demás lados, y nada donde se cruza ("arcos").
func _borde_al_aire(p: int, t: Dictionary) -> void:
	var dentro: String = t["a"] if t["a"] != "." else t["b"]
	if t["a"] != "." and t["b"] != ".":
		return
	var que: String = AL_AIRE[tipo_de(p, dentro)]
	if que == "" and p + 1 < pisos:  # con casa encima (el paso de la puerta): el canto de la losa, que si no se ve el piso de arriba
		if not _extra.has(p):
			_extra[p] = Malla.new()
		for u in range(t["u0"], t["u1"]):
			var c := Vector2i(u, t["k"]) if t["dir"] == "x" else Vector2i(t["k"], u)
			if letra(p + 1, c.x, c.y) != "." or letra(p + 1, c.x - (0 if t["dir"] == "x" else 1), c.y - (1 if t["dir"] == "x" else 0)) != ".":
				var medida := Vector3(1.0, 0.42, GRUESO + 0.04)
				_extra[p].caja("yeso", _punto(t, u + 0.5, (p + 1) * ALTO - 0.17, 0.0), medida if t["dir"] == "x" else Vector3(medida.z, medida.y, medida.x), tinte_marco)
	if que == "":
		return
	var lado: String = ("s" if t["b"] == "." else "n") if t["dir"] == "x" else ("e" if t["b"] == "." else "o")
	if que == "almena" and not lado in planta.get("almenas", ["s"]):
		que = "antepecho"
	var giro: float = {"s": 0.0, "n": PI, "e": PI / 2, "o": -PI / 2}[lado]
	var u: int = t["u0"]
	while u < t["u1"]:
		var v := u
		while v < t["u1"] and bordes[p][Vector3i(v, t["k"], 0) if t["dir"] == "x" else Vector3i(t["k"], v, 1)] == PARED:
			v += 1
		if v > u:
			var n := maxi(1, roundi((v - u) / 3.0))
			var paso := float(v - u) / n
			if not _extra.has(p):
				_extra[p] = Malla.new()
			for i in n:
				_extra[p].malla(Mat.pieza(que), Transform3D(Basis(Vector3.UP, giro) * Basis.from_scale(Vector3(paso / 3.0, 1, 1)), _punto(t, u + paso * (i + 0.5), p * ALTO, 0.0)), tinte)
			var tam := Vector3(v - u, 1.25, 0.34)
			cajas[p].append([_punto(t, (u + v) / 2.0, p * ALTO + 0.62, 0.0), tam if t["dir"] == "x" else Vector3(tam.z, tam.y, tam.x)])
		u = v + 1


## Piezas grandes que van fijas en el plano ("fijos": [pieza, x, y, z, giro, piso]): se dibujan con el suelo de su piso y chocan.
func _fijos(p: int, m: Malla) -> void:
	for f in planta.get("fijos", []):
		if f[5] != p:
			continue
		var t := Transform3D(Basis(Vector3.UP, deg_to_rad(f[4])), Vector3(f[1], f[2], f[3]))
		m.malla(Mat.pieza(f[0]), t, tinte_marco)
		for c in _choques(f[0]):
			var a := AABB(Vector3(c[0], c[1], c[2]), Vector3(c[3], c[4], c[5]))
			a = t * a
			cajas[p].append([a.get_center(), a.size])


static func _choques(pieza: String) -> Array:
	return PlantasLugares.CHOQUES.get(pieza, PlantasAldeas.CHOQUES.get(pieza, []))


## Sitios que las piezas fijas les quitan a los muebles.
func _tapados(p: int) -> Array:
	var r := []
	for f in planta.get("fijos", []):
		if f[5] == p:
			for c in _choques(f[0]):
				var a: AABB = Transform3D(Basis(Vector3.UP, deg_to_rad(f[4])), Vector3(f[1], f[2], f[3])) * AABB(Vector3(c[0], c[1], c[2]), Vector3(c[3], c[4], c[5]))
				if a.position.y < p * ALTO + 2.0:
					r.append(Rect2(a.position.x, a.position.z, a.size.x, a.size.z).grow(0.1))
	for q in planta.get("libre", []):  # [x, y, ancho, alto, piso]: pasillos que no se amueblan
		if q[4] == p:
			r.append(Rect2(q[0], q[1], q[2], q[3]))
	return r


## Alargue de la punta de una pared en una esquina en L, para que las dos caras de fuera se junten.
func _alargue(p: int, t: Dictionary, u: int, hacia: int) -> float:
	var h: bool = t["dir"] == "x"
	var x: int = u if h else t["k"]
	var y: int = t["k"] if h else u
	var sigue := _hay_pared(p, x if hacia > 0 else x - 1, y, 0) if h else _hay_pared(p, x, y if hacia > 0 else y - 1, 1)
	if sigue:
		return 0.0
	var l1 := _hay_pared(p, x, y, 1) if h else _hay_pared(p, x, y, 0)
	var l2 := _hay_pared(p, x, y - 1, 1) if h else _hay_pared(p, x - 1, y, 0)
	if l1 and l2:
		return 0.0
	var fuera := false
	for q in [[x, y], [x - 1, y], [x, y - 1], [x - 1, y - 1]]:
		if letra(p, q[0], q[1]) == ".":
			fuera = true
	return (GRUESO if fuera else FINO) / 2.0


func _punto(t: Dictionary, u: float, y: float, s: float) -> Vector3:
	return Vector3(u, y, t["k"] + s) if t["dir"] == "x" else Vector3(t["k"] + s, y, u)


func _pared(p: int, t: Dictionary, lista: Array) -> void:
	if _es_calle(p, t["a"]) and _es_calle(p, t["b"]):
		_borde_al_aire(p, t)
		return
	t = t.duplicate()
	for q in ["a", "b"]:  # lo que está al aire libre cuenta como la calle
		if _es_calle(p, t[q]):
			t[q] = "."
	var fuera: bool = t["a"] == "." or t["b"] == "."
	var g := GRUESO if fuera else FINO
	var y0 := p * ALTO
	var huecos := []  # [u0, u1, y0, y1, tipo]
	var u: int = t["u0"]
	while u < t["u1"]:
		var c := Vector3i(u, t["k"], 0) if t["dir"] == "x" else Vector3i(t["k"], u, 1)
		var tipo: int = bordes[p][c]
		if tipo == PUERTA:
			huecos.append([u, u + 1.0, 0.0, 2.4, PUERTA])
		elif tipo == HUECO:
			var v := u
			while v + 1 < t["u1"] and bordes[p][c + (Vector3i(v + 1 - u, 0, 0) if t["dir"] == "x" else Vector3i(0, v + 1 - u, 0))] == HUECO:
				v += 1
			huecos.append([u, v + 1.0, 0.0, 2.4 if v == u else 2.55, HUECO])
			u = v
		u += 1
	if fuera:
		_vidrieras(p, t, huecos)
		_ventanas(p, t, huecos)
	# puertas
	for h in huecos:
		if h[4] == PUERTA:
			var lado: String = ("s" if t["b"] == "." else "n") if t["dir"] == "x" else ("e" if t["b"] == "." else "o")
			var cas := Vector2i(int(h[0]), t["k"]) if t["dir"] == "x" else Vector2i(t["k"], int(h[0]))
			puertas.append({"pos": _punto(t, h[0] + 0.5, y0, 0.0), "dir": t["dir"], "lado": lado, "casilla": cas, "piso": p, "fuera": fuera,
				"bano": "bano" in [tipo_de(p, t["a"]), tipo_de(p, t["b"])]})
		elif h[4] == HUECO and fuera:
			portones.append({"pos": _punto(t, (h[0] + h[1]) / 2.0, y0, 0.0), "dir": t["dir"], "lado": ("s" if t["b"] == "." else "n") if t["dir"] == "x" else ("e" if t["b"] == "." else "o"), "ancho": h[1] - h[0], "piso": p})
	# trozos de menos de 5 m, cortados entre huecos
	var cortes := [float(t["u0"])]
	var largo := float(t["u1"] - t["u0"])
	var n := ceili(largo / 5.0)
	for i in range(1, n):
		var q: float = t["u0"] + largo * i / n
		for h in huecos:
			if q > h[0] - 0.25 and q < h[1] + 0.25:
				q = h[1] + 0.3 if h[1] + 0.3 < t["u1"] - 0.3 else h[0] - 0.3
		if q > cortes[-1] + 0.5:
			cortes.append(q)
	cortes.append(float(t["u1"]))
	for i in cortes.size() - 1:
		var a: float = cortes[i]
		var b: float = cortes[i + 1]
		var m := Malla.new()
		var ea := _alargue(p, t, t["u0"], -1) if i == 0 else 0.0
		var eb := _alargue(p, t, t["u1"], 1) if i == cortes.size() - 2 else 0.0
		var mios := huecos.filter(func(h): return h[1] > a and h[0] < b)
		for s in [-1.0, 1.0]:
			var l: String = t["a"] if s < 0.0 else t["b"]
			_cara_pared(m, p, t, a - ea, b + eb, s, g, l, mios)
			if l == ".":
				_cara_pared(_lejos, p, t, a - ea, b + eb, s, g, l, [])
		# tapa de arriba y puntas (se ven cuando la cámara corta la casa)
		var alto := y0 + ALTO
		m.plana("liso", [_punto(t, a - ea, alto, -g / 2), _punto(t, b + eb, alto, -g / 2), _punto(t, b + eb, alto, g / 2), _punto(t, a - ea, alto, g / 2)], Vector3.UP, [CORTE])
		for e in [[a - ea, -1.0], [b + eb, 1.0]]:
			m.plana("liso", [_punto(t, e[0], y0, -g / 2), _punto(t, e[0], y0, g / 2), _punto(t, e[0], alto, g / 2), _punto(t, e[0], alto, -g / 2)],
				Vector3(e[1], 0, 0) if t["dir"] == "x" else Vector3(0, 0, e[1]), [CORTE * 2.0])
		for h in mios:
			_marco(m, p, t, h, g)
		if fuera and piel["muro"] in ["revoque", "ladrillo"]:
			var s := 1.0 if t["b"] == "." else -1.0
			for q in ([m, _lejos] if p < pisos - 1 else []):
				var tam := Vector3(b + eb - a + ea, 0.16, 0.08)
				q.caja("yeso", _punto(t, (a - ea + b + eb) / 2, alto - 0.02, s * (g / 2 + 0.03)), tam if t["dir"] == "x" else Vector3(tam.z, tam.y, tam.x), tinte_marco)
		if not _por_juntar.has(p):
			_por_juntar[p] = Malla.new()
		_por_juntar[p].sumar(m)
		lista.append({"malla": m.hacer(), "centro": _punto(t, (a + b) / 2, y0, 0.0), "dir": t["dir"], "largo": b - a, "fuera": fuera, "a": a, "b": b, "k": t["k"]})
	_choques_pared(p, t, huecos, g)


## Vidrieras de tienda: donde las pide el plano ("vidrieras": ["x,y,lado"]), de 2,4 m y casi hasta el suelo.
func _vidrieras(p: int, t: Dictionary, huecos: Array) -> void:
	var lado: String = ("s" if t["b"] == "." else "n") if t["dir"] == "x" else ("e" if t["b"] == "." else "o")
	for q in planta["pisos"][p].get("vidrieras", []):
		var d: PackedStringArray = q.split(",")
		var c := clave_borde(int(d[0]), int(d[1]), lado)
		var u: int = c.x if t["dir"] == "x" else c.y
		if d[2] != lado or (c.y if t["dir"] == "x" else c.x) != t["k"] or u < t["u0"] or u >= t["u1"]:
			continue
		var medio := u + 0.5
		huecos.append([medio - 1.2, medio + 1.2, 0.5, 2.4, VENTANA])
		ventanas.append({"pos": _punto(t, medio, p * ALTO, 0.0), "dir": t["dir"], "lado": lado, "ancho": 2.4, "bajo": 0.5, "alto": 2.4,
			"casilla": Vector2i(int(d[0]), int(d[1])), "piso": p, "modelo": "ventana_escaparate"})
		bordes[p][c] = VENTANA
	huecos.sort_custom(func(a, b): return a[0] < b[0])


## Ventanas con ritmo en los trozos libres de una fachada.
func _ventanas(p: int, t: Dictionary, huecos: Array) -> void:
	if planta.get("sin_ventanas", false):
		return
	var dentro: String = t["a"] if t["b"] == "." else t["b"]
	var tipo := tipo_de(p, dentro)
	if planta.has("ciego") and (("s" if t["b"] == "." else "n") if t["dir"] == "x" else ("e" if t["b"] == "." else "o")) in planta["ciego"]:
		return
	if tipo in PlantasLugares.CIEGOS or (tipo in ["deposito", "garaje", "trastienda"] and azar.randf() < 0.35):
		return
	var libres := []
	for u in range(t["u0"], t["u1"]):
		var x: int = u if t["dir"] == "x" else t["k"]
		var y: int = t["k"] if t["dir"] == "x" else u
		var ok := true
		for h in huecos:
			if u + 1 > h[0] and u < h[1]:
				ok = false
		# ni donde hay tejado del piso de abajo ni detrás de una escalera
		var d := Vector2i(x, y - 1 if t["a"] == dentro else y) if t["dir"] == "x" else Vector2i(x - 1 if t["a"] == dentro else x, y)
		var f := Vector2i(x, y if t["a"] == dentro else y - 1) if t["dir"] == "x" else Vector2i(x if t["a"] == dentro else x - 1, y)
		if p > 0 and letra(p - 1, f.x, f.y) != ".":
			ok = false
		for i in de_casilla.get(d, []):
			if superficies[i]["rampa"] and superficies[i]["piso"] in [p, p - 1]:
				ok = false
		if ok:
			libres.append(u)
	var i := 0
	while i < libres.size():
		var j := i
		while j + 1 < libres.size() and libres[j + 1] == libres[j] + 1:
			j += 1
		var u0: float = libres[i]
		var n := j - i + 1
		var sitios := []
		if n <= 3:
			sitios = [n / 2.0]
		elif n == 4:
			sitios = [1.0, 3.0]
		elif n == 5:
			sitios = [1.25, 3.75]
		elif n == 6:
			sitios = [1.5, 4.5]
		else:
			var c := roundi(n / 2.5)
			for k in c:
				sitios.append(n * (k + 0.5) / c)
		var bano := tipo in ["bano", "lavadero"]
		var an := 1.35 if piel["ventana"] == "ventana_panel" else (1.15 if piel["ventana"] == "ventana_moldura" else 1.0)
		if bano:
			an = 0.7
			sitios = [n / 2.0]
		elif n == 1:
			an = 0.8
		var bajo := 1.45 if bano else 0.95
		var alto := 2.2 if bano else 2.3
		if tipo == "establo":
			bajo = 1.45
			an = 0.8
		for s in sitios:
			var c: float = u0 + s
			huecos.append([c - an / 2, c + an / 2, bajo, alto, VENTANA])
			var lado: String = ("s" if t["b"] == "." else "n") if t["dir"] == "x" else ("e" if t["b"] == "." else "o")
			var cu := floori(c - 0.01)
			var dc := {"n": Vector2i(cu, t["k"]), "s": Vector2i(cu, t["k"] - 1), "o": Vector2i(t["k"], cu), "e": Vector2i(t["k"] - 1, cu)}
			ventanas.append({"pos": _punto(t, c, p * ALTO, 0.0), "dir": t["dir"], "lado": lado, "ancho": an, "bajo": bajo, "alto": alto, "casilla": dc[lado], "piso": p,
				"modelo": planta.get("ventana_de", {}).get(tipo, "ventana_bloques" if bano and piel["muro"] == "panel" and Fisica.on("fachadas") else piel["ventana"])})
			if bajo < 1.0:
				bordes[p][clave_borde(dc[lado].x, dc[lado].y, lado)] = VENTANA
		i = j + 1
	huecos.sort_custom(func(a, b): return a[0] < b[0])


## Franjas de una cara de pared: [y0, y1, material, color abajo, color arriba]
func _franjas(p: int, l: String) -> Array:
	if l == ".":
		var b := tinte
		var sucio := b * Color(0.5, 0.46, 0.4)
		if p > 0:
			return [[0.0, 0.5, piel["muro"], b * 0.86, b], [0.5, 2.5, piel["muro"], b, b], [2.5, 3.0, piel["muro"], b, b * 0.72]]
		if piel["muro"] in ["chapa_techo"]:
			return [[0.0, 0.7, piel["muro"], sucio, b], [0.7, 3.0, piel["muro"], b, b * 0.85]]
		return [[0.0, 0.35, "hormigon", Color(0.32, 0.29, 0.25), Color(0.62, 0.6, 0.55)], [0.35, 1.1, piel["muro"], sucio, b],
			[1.1, 2.5, piel["muro"], b, b], [2.5, 3.0, piel["muro"], b, b * 0.72]]
	if tipo_de(p, l) == MACIZO:
		return []
	return _forro(tipo_de(p, l), l)


func _forro(tipo: String, l: String) -> Array:
	if planta.has("forro"):
		return planta["forro"]
	var crema := col("e2d8bf")
	var zocalo := col("6a4a30")
	var arriba := func(m: String, c: Color, desde: float) -> Array: return [desde, 3.0, m, c, c * 0.8]
	if planta.get("pieles", [])[0] == "tronco" and planta["pieles"].size() == 1:
		return [[0.0, 0.8, "tronco", Color(0.55, 0.5, 0.45), Color(0.95, 0.9, 0.82)], arriba.call("tronco", Color(1.0, 0.95, 0.88), 0.8)]
	if piel["muro"] == "chapa_techo":
		return [[0.0, 0.8, "chapa_techo", Color(0.16, 0.14, 0.12), Color(0.34, 0.33, 0.31)], arriba.call("chapa_techo", Color(0.34, 0.33, 0.31), 0.8)]
	var h := absi(hash(clave + l)) % 3
	match tipo:
		"sala", "dormitorio", "dormitorio_ninos", "comedor":
			var papel: String = ["papel_flor", "papel_rayas", "papel_rombo"][h] if tipo != "dormitorio_ninos" else "papel_rayas"
			var c: Color = [Color(1, 1, 1), Color(0.95, 0.9, 0.78), Color(0.82, 0.92, 0.86)][absi(hash(l + clave + "c")) % 3]
			return [[0.0, 0.12, "madera", zocalo * 0.7, zocalo], [0.12, 0.7, papel, c * 0.62, c * 0.92], [0.7, 2.4, papel, c * 0.92, c], [2.4, 3.0, papel, c, c * 0.72]]
		"cocina", "bano", "lavadero":
			var c := col("a9c3c4") if tipo == "cocina" else col("b9cbb8")
			return [[0.0, 1.45, "azulejo", Color(0.66, 0.64, 0.58), Color(0.95, 0.95, 0.92)], [1.45, 1.5, "liso", col("3f5f66"), col("3f5f66")], arriba.call("yeso", c, 1.5)]
		"altillo", "establo", "taller", "deposito":
			if piel["muro"] in ["tabla", "tronco"] and tipo != "taller":
				return [[0.0, 0.7, "tabla", col("5d4630"), col("8c6f50")], arriba.call("tabla", col("94775a"), 0.7)]
			return [[0.0, 0.8, "revoque", Color(0.32, 0.3, 0.27), Color(0.62, 0.6, 0.56)], arriba.call("revoque", Color(0.64, 0.62, 0.58), 0.8)]
		"recibidor", "despacho", "pasillo":
			if piel["muro"] in ["tabla", "tronco", "ladrillo"] or planta["nombre"] == "a two-storey house":
				return [[0.0, 0.9, "tabla", col("6b4a2e"), col("a87f52")], [0.9, 0.97, "madera", zocalo, zocalo], arriba.call("yeso", crema, 0.97)]
	# lo oficial: pintura verde o celeste hasta el pecho, raya roja y cal
	match tipo:  # sitios grandes con su propio aire
		"torre", "campanario", "arsenal", "cuerpo_guardia", "calderas", "tunel":
			return [[0.0, 0.9, "ladrillo", Color(0.34, 0.27, 0.23), Color(0.66, 0.55, 0.48)], arriba.call("ladrillo", Color(0.7, 0.58, 0.5), 0.9)]
		"nave":
			return [[0.0, 1.2, "yeso", col("8a4b34") * 0.6, col("8a4b34")], [1.2, 1.3, "liso", col("c98f2b"), col("c98f2b")], arriba.call("yeso", col("c9b48a"), 1.3)]
		"metro", "vestibulo":
			return [[0.0, 0.5, "liso", col("5a2a24") * 0.7, col("5a2a24")], [0.5, 2.3, "baldosa", col("d8cdb6") * 0.8, col("e6dcc4")], arriba.call("yeso", crema, 2.3)]
		"salon", "sala_comite":
			return [[0.0, 1.0, "madera", col("5a3420") * 0.7, col("7a4a2c")], [1.0, 1.06, "liso", col("c98f2b"), col("c98f2b")], arriba.call("yeso", col("a8503c"), 1.06)]
		"quirofano", "morgue", "piletas", "vapor":
			return [[0.0, 2.2, "azulejo", Color(0.62, 0.66, 0.64), Color(0.92, 0.96, 0.94)], arriba.call("yeso", col("b9cbc4"), 2.2)]
		"celda", "hangar", "mercado", "gimnasio":
			return [[0.0, 1.4, "pintura", col("5f7a63") * 0.45, col("5f7a63") * 0.85], arriba.call("revoque", Color(0.6, 0.58, 0.54), 1.4)]
		"vagon":
			return [[0.0, 0.9, "tabla", col("4f3320"), col("7a5232")], arriba.call("pintura", col("8f9c7c"), 0.9)]
		"cine":
			return [[0.0, 3.0, "pintura", col("4a1f1c") * 0.6, col("6b2a24")]]
	var v := col("5f7a63")
	if tipo in ["consultorio", "farmacia", "frigorifica", "obrador", "cocina_popular"]:
		v = col("8fb0b5")
	elif tipo in ["aula", "tienda", "supermercado", "panaderia", "comedor_popular", "kiosco"]:
		v = [col("7f9a86"), col("a7b08a"), col("8fb0b5")][h]
	return [[0.0, 0.1, "liso", col("4a2f26"), col("4a2f26")], [0.1, 1.45, "pintura", v * 0.6, v], [1.45, 1.49, "liso", col("8c2a20"), col("8c2a20")], arriba.call("yeso", crema, 1.49)]


func _cara_pared(m: Malla, p: int, t: Dictionary, a: float, b: float, s: float, g: float, l: String, huecos: Array) -> void:
	var y0 := p * ALTO
	var n := Vector3(0, 0, s) if t["dir"] == "x" else Vector3(s, 0, 0)
	var us := [a, b]
	for h in huecos:
		for q in [h[0], h[1]]:
			if q > a and q < b and not q in us:
				us.append(q)
	us.sort()
	for f in _franjas(p, l):
		for i in us.size() - 1:
			var medio: float = (us[i] + us[i + 1]) / 2.0
			var trozos := [[f[0], f[1]]]
			for h in huecos:
				if medio > h[0] and medio < h[1]:
					trozos = []
					if h[2] > f[0]:
						trozos.append([f[0], minf(f[1], h[2])])
					if h[3] < f[1]:
						trozos.append([maxf(f[0], h[3]), f[1]])
			for z in trozos:
				if z[1] - z[0] < 0.001:
					continue
				var c0: Color = f[3].lerp(f[4], (z[0] - f[0]) / (f[1] - f[0]))
				var c1: Color = f[3].lerp(f[4], (z[1] - f[0]) / (f[1] - f[0]))
				m.plana(f[2], [_punto(t, us[i], y0 + z[0], s * g / 2), _punto(t, us[i + 1], y0 + z[0], s * g / 2),
					_punto(t, us[i + 1], y0 + z[1], s * g / 2), _punto(t, us[i], y0 + z[1], s * g / 2)], n, [c0, c0, c1, c1])


## Jambas del hueco y marco (tallado, de moldura…) de ventanas y puertas.
func _marco(m: Malla, p: int, t: Dictionary, h: Array, g: float) -> void:
	var y0 := p * ALTO
	var fuera: bool = t["a"] == "." or t["b"] == "."
	var hx: bool = t["dir"] == "x"
	var c := tinte_marco * 0.8 if fuera else col("b9ab8e")
	var nu := Vector3(1, 0, 0) if hx else Vector3(0, 0, 1)
	for q in [[h[0], 1.0], [h[1], -1.0]]:
		m.plana("pintura", [_punto(t, q[0], y0 + h[2], -g / 2), _punto(t, q[0], y0 + h[2], g / 2), _punto(t, q[0], y0 + h[3], g / 2), _punto(t, q[0], y0 + h[3], -g / 2)], nu * q[1], [c * 0.8])
	for q in [[h[3], -1.0], [h[2], 1.0]]:
		if q[0] > 0.01:
			m.plana("pintura", [_punto(t, h[0], y0 + q[0], -g / 2), _punto(t, h[1], y0 + q[0], -g / 2), _punto(t, h[1], y0 + q[0], g / 2), _punto(t, h[0], y0 + q[0], g / 2)], Vector3(0, q[1], 0), [c * 0.8])
	var u: float = (h[0] + h[1]) / 2.0
	var an: float = h[1] - h[0]
	var s := 1.0 if t["b"] == "." else -1.0
	var lados := [s] if fuera else [1.0, -1.0]
	if h[4] == VENTANA:
		var pieza := Mat.pieza(piel["ventana"])  # (el marco lo pone cada ventana, ventana_casa.gd: así cambia al romperse)
		if pieza == null:
			lados = [1.0, -1.0]
		# de lejos: un cristal oscuro (o encendido) con su marco pintado
		var luz := 1.0 if azar.randf() < 0.12 else 0.0
		_cristal_lejos(_lejos, t, u, an, y0 + h[2], y0 + h[3], s, g, luz)
		if pieza != null:
			return
	if h[4] == PUERTA or (h[4] == HUECO and fuera):
		var q := [_punto(t, h[0], y0, s * (g / 2 + 0.02)), _punto(t, h[1], y0, s * (g / 2 + 0.02)), _punto(t, h[1], y0 + h[3], s * (g / 2 + 0.02)), _punto(t, h[0], y0 + h[3], s * (g / 2 + 0.02))]
		if fuera:
			_lejos.plana("tabla", q, Vector3(0, 0, s) if hx else Vector3(s, 0, 0), [col("4a3324")])
	var cm := tinte_marco if fuera else col("c9bda0")
	for lado in ([1.0, -1.0] if h[4] != VENTANA else lados):
		var z: float = lado * (g / 2 + 0.012)
		for e in [-1.0, 1.0]:
			var tam := Vector3(0.09, h[3] - h[2] + 0.09, 0.03)
			m.caja("madera", _punto(t, u + e * (an / 2 + 0.045), y0 + (h[2] + h[3] + 0.09) / 2, z), tam if hx else Vector3(tam.z, tam.y, tam.x), cm)
		var ta := Vector3(an + 0.26, 0.11, 0.045)
		m.caja("madera", _punto(t, u, y0 + h[3] + 0.055, z), ta if hx else Vector3(ta.z, ta.y, ta.x), cm)


func _cristal_lejos(m: Malla, t: Dictionary, u: float, an: float, y0: float, y1: float, s: float, g: float, luz: float) -> void:
	var n := Vector3(0, 0, s) if t["dir"] == "x" else Vector3(s, 0, 0)
	for q in [[0.1, 0.012, "liso", tinte_marco], [0.0, 0.03, "liso", Color(0.012, 0.011, 0.01)] if planta.get("quemada", false) else [0.0, 0.03, "ventana_lejos", Color(1, 1, 1, luz)]]:
		var a: float = an / 2 + q[0]
		var z: float = s * (g / 2 + q[1])
		m.cara(q[2], [_punto(t, u - a, y0 - q[0], z), _punto(t, u + a, y0 - q[0], z), _punto(t, u + a, y1 + q[0], z), _punto(t, u - a, y1 + q[0], z)], n,
			[Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)], [q[3]])


func _choques_pared(p: int, t: Dictionary, huecos: Array, g: float) -> void:
	var y0 := p * ALTO
	var u: float = t["u0"]
	var poner := func(a: float, b: float, ya: float, yb: float) -> void:
		if b - a < 0.02 or yb - ya < 0.02:
			return
		var tam := Vector3(b - a, yb - ya, g)
		cajas[p].append([_punto(t, (a + b) / 2, y0 + (ya + yb) / 2, 0.0), tam if t["dir"] == "x" else Vector3(tam.z, tam.y, tam.x)])
	for h in huecos:
		poner.call(u, h[0], 0.0, ALTO)
		poner.call(h[0], h[1], h[3], ALTO)
		if h[4] == VENTANA and h[2] > 1.0:
			poner.call(h[0], h[1], 0.0, h[2])
		u = h[1]
	poner.call(u, t["u1"], 0.0, ALTO)


## Tablas de esquina, sillares y cabezas de tronco en las esquinas de fuera.
func _esquinas(p: int, m: Malla) -> void:
	var muro: String = piel["muro"]
	if muro in ["panel", "chapa_techo"]:
		return
	for y in fondo + 1:
		for x in ancho + 1:
			var dentro := 0
			var hacia := Vector2.ZERO
			for q in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 0)]:
				if not _es_calle(p, letra(p, x + q.x, y + q.y)):
					dentro += 1
					hacia = Vector2(q) + Vector2(0.5, 0.5)
			if dentro != 1:
				continue
			var c := Vector3(x - hacia.x * GRUESO, 0, y - hacia.y * GRUESO)
			for q: Malla in [m, _lejos]:
				if muro == "tronco":
					for i in 10:
						var yy := p * ALTO + 0.45 + i * 0.27
						var largo := i % 2 == 0
						q.caja("madera", Vector3(c.x - hacia.x * (0.3 if largo else 0.0), yy, c.z - hacia.y * (0.0 if largo else 0.3)), Vector3(0.3 if largo else 0.2, 0.2, 0.2 if largo else 0.3), tinte * col("b08a62"))
				else:
					var s := 0.17 if muro == "tabla" else 0.3
					q.caja("madera" if muro == "tabla" else "yeso", Vector3(c.x + hacia.x * (s - 0.08), p * ALTO + (1.68 if p == 0 else 1.5), c.z + hacia.y * (s - 0.08)), Vector3(s, 2.64 if p == 0 else 3.0, s), tinte_marco)


# ---------------------------------------------------------------- suelos y escaleras

func _suelo_de(tipo: String) -> Array:
	if planta.has("suelo"):
		return planta["suelo"]
	var madera: bool = piel["muro"] in ["tabla", "tronco", "ladrillo", "revoque"]
	match tipo:
		"sala", "comedor", "despacho", "salon", "sala_comite": return ["parque", Color(0.95, 0.9, 0.85)]
		"dormitorio", "dormitorio_ninos", "altillo", "cuartel", "bar", "gimnasio", "vagon", "cine": return ["madera_suelo", Color(0.9, 0.82, 0.74)]
		"cocina", "tienda", "supermercado", "panaderia", "comedor_popular", "kiosco": return ["linoleo", Color(1, 1, 1)]
		"bano", "consultorio", "farmacia", "lavadero", "frigorifica", "obrador", "cocina_popular", "quirofano", "morgue", "piletas", "vapor", "enfermeria": return ["azulejo", Color(0.8, 0.86, 0.84)]
		"establo": return ["tierra", Color(0.85, 0.72, 0.55)]
		"adarve", "losa", "anden", "terraza", "arsenal", "celda", "hangar", "calderas", "tunel", "cuerpo_guardia", "torre", "campanario", "escalon": return ["hormigon", Color(0.62, 0.6, 0.57)]
		"nave", "metro", "vestibulo", "paso", "mercado", "espera": return ["baldosa", Color(0.86, 0.8, 0.72)]
		"ruina": return ["tierra", Color(0.6, 0.55, 0.5)]
		"garaje", "taller", "deposito", "trastienda": return ["hormigon", Color(0.62, 0.6, 0.57)]
		"recibidor", "pasillo": return ["madera_suelo", Color(0.8, 0.68, 0.56)] if madera and piel["clave"] != "oficial" else ["linoleo", Color(0.85, 0.78, 0.66)]
	return ["linoleo" if tipo != "escalera" else "baldosa", Color(0.82, 0.78, 0.7)]


func _suelo(p: int, m: Malla) -> void:
	var y := p * ALTO + 0.02
	for i in superficies.size():
		var s: Dictionary = superficies[i]
		if s["piso"] != p or s["rampa"]:
			continue
		var c: Vector2i = s["c"]
		var d := _suelo_de(tipo_de(p, letra(p, c.x, c.y)))
		if planta.has("damero") and (c.x + c.y) % 2:
			d = [d[0], planta["damero"]]
		var tonos := []
		var pts := []
		for q in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
			var v: Vector2i = c + q
			var toca := _hay_pared(p, v.x, v.y, 0) or _hay_pared(p, v.x - 1, v.y, 0) or _hay_pared(p, v.x, v.y, 1) or _hay_pared(p, v.x, v.y - 1, 1)
			tonos.append(d[1] * (0.6 if toca else 1.0))
			pts.append(Vector3(v.x, y, v.y))
		m.plana(d[0], pts, Vector3.UP, tonos)
	if p == 0:
		return
	# canto del forjado alrededor de los huecos, y su choque
	var hoyos := _hoyos(p)
	var mad := "hormigon" if _de_hormigon(p - 1) else "madera"
	for c: Vector2i in hoyos:
		for l in DIR:
			var v: Vector2i = c + DIR[l]
			if letra(p, v.x, v.y) == "." or hoyos.has(v) or borde(p, c, l) == PARED:
				continue
			var a := Vector3(c.x + 0.5, y, c.y + 0.5) + Vector3(DIR[l].x, 0, DIR[l].y) * 0.5
			var lat := Vector3(DIR[l].y, 0, DIR[l].x) * 0.5
			var abajo := Vector3(0, -0.24, 0)
			m.plana(mad, [a - lat, a + lat, a + lat + abajo, a - lat + abajo], -Vector3(DIR[l].x, 0, DIR[l].y), [col("8a6a48") if mad == "madera" else Color(0.6, 0.58, 0.54)])
	# llegadas: medio metro sin choque para no dar con la cabeza al subir
	var llegadas := {}
	for s in superficies:
		if s["rampa"] and s["piso"] == p - 1 and absf(s["h1"] - p * ALTO) < 0.01:
			llegadas[s["c"] + DIR[s["dir"]]] = s["dir"]
	for y2 in fondo:
		var ini := -1
		for x in ancho + 1:
			var c := Vector2i(x, y2)
			var hay := letra(p, x, y2) != "." and not hoyos.has(c) and not llegadas.has(c)
			if hay and ini < 0:
				ini = x
			elif not hay and ini >= 0:
				cajas[p].append([Vector3((ini + x) / 2.0, p * ALTO - 0.155, y2 + 0.5), Vector3(x - ini, 0.19, 1.0)])
				ini = -1
	for c: Vector2i in llegadas:
		var d: Vector2i = DIR[llegadas[c]]
		cajas[p].append([Vector3(c.x + 0.5 + d.x * 0.25, p * ALTO - 0.155, c.y + 0.5 + d.y * 0.25), Vector3(0.5 if d.x != 0 else 1.0, 0.19, 0.5 if d.y != 0 else 1.0)])


func _de_hormigon(p: int) -> bool:
	for e in planta.get("escaleras", []):
		if e["piso"] == p:
			return e.get("material", "madera") == "hormigon"
	return false


func _escaleras(p: int, m: Malla) -> void:
	for e in planta.get("escaleras", []):
		if e["piso"] != p:
			continue
		var horm: bool = e.get("material", "madera") == "hormigon"
		var mat := "hormigon" if horm else "madera"
		var color := Color(0.72, 0.7, 0.66) if horm else col("9a7048")
		for t in e["tramos"]:
			var r: Array = t["r"]
			var y0 := p * ALTO
			if t["de"] > 0.0 and p == 0:  # lo que se ve por debajo de un tramo que no llega al suelo
				var bs := _suelo_de("escalera")
				m.plana(bs[0], [Vector3(r[0], y0 + 0.015, r[1]), Vector3(r[0] + r[2], y0 + 0.015, r[1]), Vector3(r[0] + r[2], y0 + 0.015, r[1] + r[3]), Vector3(r[0], y0 + 0.015, r[1] + r[3])], Vector3.UP, [bs[1] * 0.55])
			if t["de"] == t["a"]:
				m.caja(mat, Vector3(r[0] + r[2] / 2.0, y0 + t["de"] - 0.1, r[1] + r[3] / 2.0), Vector3(r[2], 0.22, r[3]), color)
				continue
			var hx: bool = t["dir"] in ["e", "o"]
			var largo: float = r[2] if hx else r[3]
			var an: float = (r[3] if hx else r[2]) - 0.02
			var n := roundi((t["a"] - t["de"]) / 0.1875)
			var paso := largo / n
			for i in n:
				var alto: float = t["de"] + (t["a"] - t["de"]) * (i + 1) / n
				var base: float = 0.0 if t["de"] == 0.0 and p == 0 else alto - 0.42
				var av := (i + 0.5) * paso
				var c := Vector3.ZERO
				match t["dir"]:
					"n": c = Vector3(r[0] + r[2] / 2.0, 0, r[1] + r[3] - av)
					"s": c = Vector3(r[0] + r[2] / 2.0, 0, r[1] + av)
					"e": c = Vector3(r[0] + av, 0, r[1] + r[3] / 2.0)
					"o": c = Vector3(r[0] + r[2] - av, 0, r[1] + r[3] / 2.0)
				var tam := Vector3(paso, alto - base, an) if hx else Vector3(an, alto - base, paso)
				m.caja(mat, c + Vector3(0, y0 + (alto + base) / 2 - 0.02, 0), tam, color * (0.8 if i % 2 == 0 else 0.86))
				# huella: tabla que vuela un poco sobre el peldaño (o canto gastado)
				var d := Vector3(DIR[t["dir"]].x, 0, DIR[t["dir"]].y)
				var th := Vector3(paso + 0.04, 0.035, an + 0.02) if hx else Vector3(an + 0.02, 0.035, paso + 0.04)
				m.caja(mat, c - d * 0.02 + Vector3(0, y0 + alto - 0.017, 0), th, color * 1.1)


## Barandas y topes: donde se podría caer (o entrar de lado en la escalera) y no hay pared.
func _barandas(p: int, m: Malla) -> void:
	var horm := _de_hormigon(p) or _de_hormigon(p - 1)
	for s in superficies:
		if s["piso"] != p:
			continue
		for l in DIR:
			var b := borde(p, s["c"], l)
			if b in [PARED, PUERTA, VENTANA]:
				continue
			var v: Vector2i = s["c"] + DIR[l]
			if letra(p, v.x, v.y) == ".":
				continue  # portón a la calle
			if [p, s["c"].x, s["c"].y, l] in planta.get("sin_baranda", []):
				continue  # por aquí sigue la escalera hacia la azotea
			var unido := false
			var rampa_al_lado := false
			for i in de_casilla.get(v, []):
				var o: Dictionary = superficies[i]
				if enlaza(s, o, l):
					unido = true
				if o["rampa"] and o["piso"] == p:
					rampa_al_lado = true
			if unido or (not s["rampa"] and rampa_al_lado):
				continue
			var d := Vector3(DIR[l].x, 0, DIR[l].y)
			var lat := Vector3(absf(d.z), 0, absf(d.x))
			var c := Vector3(s["c"].x + 0.5, 0, s["c"].y + 0.5) + d * 0.46
			var h0 := altura_en(s, c.x - lat.x * 0.499, c.z - lat.z * 0.499)
			var h1 := altura_en(s, c.x + lat.x * 0.499, c.z + lat.z * 0.499)
			var abajo: float = p * ALTO if s["rampa"] and s["h0"] < p * ALTO + 1.45 else minf(h0, h1)
			var arriba := maxf(h0, h1) + 1.0
			cajas[p].append([Vector3(c.x, (abajo + arriba) / 2, c.z), Vector3(0.06, 0, 0.06) + lat * 0.94 + Vector3(0, arriba - abajo, 0)])
			# pasamanos inclinado, barrotes
			var a := Vector3(c.x, h0, c.z) - lat * 0.5
			var z := Vector3(c.x, h1, c.z) + lat * 0.5
			var eje := (z - a).normalized()
			var base := Basis(eje, eje.cross(d).normalized(), d)
			var cp := col("7d3a26") if horm else col("7a5232")
			m.caja("madera", (a + z) / 2 + Vector3(0, 0.95, 0), Vector3(a.distance_to(z) + 0.02, 0.055, 0.075), cp, false, base)
			for i in 5:
				var q := a.lerp(z, (i + 0.5) / 5.0)
				if horm:
					m.caja("metal", q + Vector3(0, 0.47, 0), Vector3(0.022, 0.94, 0.022), col("3f5a48"), true)
				else:
					m.caja("madera", q + Vector3(0, 0.46, 0), Vector3(0.045, 0.92, 0.045), cp * 1.15, true)


func _cielo(p: int) -> ArrayMesh:
	var m := Malla.new()
	var hoyos := _hoyos(p + 1) if p + 1 < pisos else {}
	var y := (p + 1) * ALTO - 0.2
	for z in fondo:
		var ini := -1
		for x in ancho + 1:
			var hay := letra(p, x, z) != "." and not hoyos.has(Vector2i(x, z))
			if hay and _es_calle(p, letra(p, x, z)) and letra(p + 1, x, z) == ".":
				hay = false  # al aire libre
			if hay and tipo_de(p, letra(p, x, z)) == MACIZO:
				hay = false
			if p == pisos - 1 and hay and planta.has("cielo_abierto") and (planta["cielo_abierto"] as Rect2i).has_point(Vector2i(x, z)):
				hay = false  # trampilla o escalera que sigue hacia arriba
			if hay and ini < 0:
				ini = x
			elif not hay and ini >= 0:
				var vigas: bool = piel["muro"] in ["tabla", "tronco"]
				var propio: Array = planta.get("cielo", [])  # [material, color] de una planta que lo elige
				m.plana(propio[0] if propio else ("tabla" if vigas else "yeso"), [Vector3(ini, y, z), Vector3(x, y, z), Vector3(x, y, z + 1), Vector3(ini, y, z + 1)], Vector3.DOWN, [propio[1] if propio else (col("c9b48e") if vigas else col("d8cfb8"))])
				ini = -1
	return m.hacer()


# ---------------------------------------------------------------- habitaciones

func _habitaciones(p: int) -> void:
	var d: Dictionary = planta["pisos"][p]
	for l in d["cuartos"]:
		if d["cuartos"][l] == MACIZO:
			continue
		var x0 := 99
		var y0 := 99
		var x1 := -1
		var y1 := -1
		for y in fondo:
			for x in ancho:
				if letra(p, x, y) == l:
					x0 = mini(x0, x)
					y0 = mini(y0, y)
					x1 = maxi(x1, x + 1)
					y1 = maxi(y1, y + 1)
		var r := Rect2(x0, y0, x1 - x0, y1 - y0)
		var h := {"tipo": d["cuartos"][l], "rect": r.grow(-0.12), "y": p * ALTO + 0.02, "alto": ALTO - 0.22, "piso": p, "puertas": [], "ventanas": [], "huecos": [], "letra": l}
		if planta.has("muebles"):  # (las aldeas eligen los suyos: datos/plantas_aldeas.gd)
			h["muebles"] = planta["muebles"].filter(func(q): return (q[5] if q.size() > 5 else 0) == p)
		for q in puertas:
			if q["piso"] == p:
				_al_cuarto(h["puertas"], r, q["pos"], {"ancho": 1.0})
		for q in ventanas:
			if q["piso"] == p:
				_al_cuarto(h["ventanas"], r, q["pos"], {"ancho": q["ancho"], "alfeizar": q["bajo"]})
		for c in bordes[p]:
			if bordes[p][c] == HUECO:
				var pos := Vector3(c.x + 0.5, p * ALTO, c.y) if c.z == 0 else Vector3(c.x, p * ALTO, c.y + 0.5)
				_al_cuarto(h["puertas"], r, pos, {"ancho": 1.0})
		var tapar := _hoyos(p)
		for s in superficies:
			if s["rampa"] and s["piso"] == p:
				tapar[s["c"]] = true
				if absf(s["h0"] - p * ALTO) < 0.01:
					tapar[s["c"] - DIR[s["dir"]]] = true
			if s["rampa"] and s["piso"] == p - 1 and absf(s["h1"] - p * ALTO) < 0.01:
				tapar[s["c"] + DIR[s["dir"]]] = true
		for c: Vector2i in tapar:
			if letra(p, c.x, c.y) == l:
				h["huecos"].append(Rect2(c.x, c.y, 1, 1))
		for q in _tapados(p):
			if q.intersects(r):
				h["huecos"].append(q)
		# la escalera de la trampilla del techo: su casilla y el sitio de delante, sin muebles
		if p == pisos - 1 and planta.has("cielo_abierto") and planta["cielo_abierto"].size == Vector2i.ONE:
			var c: Vector2i = planta["cielo_abierto"].position
			if letra(p, c.x, c.y) == l:
				h["huecos"].append(Rect2(c.x, c.y, 1.0, 1.6))
				h["trampilla"] = true
		cuartos.append(h)


func _al_cuarto(lista: Array, r: Rect2, pos: Vector3, datos: Dictionary) -> void:
	var lado := ""
	if pos.x > r.position.x and pos.x < r.end.x:
		if is_equal_approx(pos.z, r.position.y):
			lado = "n"
		elif is_equal_approx(pos.z, r.end.y):
			lado = "s"
	if pos.z > r.position.y and pos.z < r.end.y:
		if is_equal_approx(pos.x, r.position.x):
			lado = "o"
		elif is_equal_approx(pos.x, r.end.x):
			lado = "e"
	if lado != "":
		datos["pos"] = Vector2(pos.x, pos.z)
		datos["lado"] = lado
		lista.append(datos)


# ---------------------------------------------------------------- tejados

func _tejados() -> void:
	var techo := Malla.new()
	var porche := Malla.new()
	for t in planta["tejados"]:
		var m := techo
		if t.has("piso"):
			if not _extra.has(t["piso"]):
				_extra[t["piso"]] = Malla.new()
			m = _extra[t["piso"]]
		_tejado(m, t)
		alto_total = maxf(alto_total, t["y"] + t["alto"])
	# pisos de mentira encima (solo fachada)
	for i in planta.get("fachada_mas", 0):
		var p := pisos - 1
		var y: float = (pisos + i) * ALTO
		for t in _tramos(p):
			if t["a"] != "." and t["b"] != ".":
				continue
			var s := 1.0 if t["b"] == "." else -1.0
			var n := Vector3(0, 0, s) if t["dir"] == "x" else Vector3(s, 0, 0)
			var a: float = t["u0"] - _alargue(p, t, t["u0"], -1)
			var b: float = t["u1"] + _alargue(p, t, t["u1"], 1)
			techo.plana(piel["muro"], [_punto(t, a, y, s * GRUESO / 2), _punto(t, b, y, s * GRUESO / 2), _punto(t, b, y + ALTO, s * GRUESO / 2), _punto(t, a, y + ALTO, s * GRUESO / 2)], n, [tinte])
		for v in ventanas:
			if v["piso"] != p:
				continue
			var s := 1.0 if v["lado"] in ["s", "e"] else -1.0
			var t := {"dir": v["dir"], "k": v["pos"].z if v["dir"] == "x" else v["pos"].x}
			var u: float = v["pos"].x if v["dir"] == "x" else v["pos"].z
			_cristal_lejos(techo, t, u, v["ancho"], y + v["bajo"], y + v["alto"], s, GRUESO, 1.0 if azar.randf() < 0.14 else 0.0)
	for z in planta["piezas"]:
		var pieza := Mat.pieza(z[0])
		if pieza == null:
			continue
		var m := techo
		if z[5] == 0:
			m = porche
		elif z[5] < 9:
			if not _extra.has(z[5]):
				_extra[z[5]] = Malla.new()
			m = _extra[z[5]]
		m.malla(pieza, Transform3D(Basis(Vector3.UP, deg_to_rad(z[4])).scaled(Vector3.ONE * (z[6] if z.size() > 6 else 1.0)), Vector3(z[1], z[2], z[3] + (GRUESO / 2 if z[0] in ["porche", "portal", "portico", "balcon_madera", "balcon_cerrado", "balcon_abierto"] else 0.0))), tinte_marco)
	if Fisica.on("fachadas") and planta.get("base", 0.0) > -1.0 and not planta.get("sin_vestir", false):
		_vestir_fachada(techo)
	_hojas_porton(porche)
	malla_techo = techo.hacer()
	malla_porche = porche.hacer() if not porche.vacia() else null
	for p in _extra:
		mallas_extra[p] = _extra[p].hacer()


## Lo que el tiempo (y los vecinos) le hicieron a la fachada: toldos en las vidrieras, hollín sobre los huecos de lo
## quemado, y en los paños libres de abajo hiedra, musgo y pintadas. Va con el techo: de cerca y solo por fuera.
func _vestir_fachada(m: Malla) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(clave + "fachada")
	var ardio: bool = planta.get("quemada", false)
	var ocupado := {}  # borde de abajo -> true: ahí hay puerta, ventana o portón
	var huecos := ventanas.map(func(v): return [v, v["pos"].y + v["alto"]]) + puertas.filter(func(q): return q["fuera"]).map(func(q): return [q, q["pos"].y + 2.1])
	for h in huecos:
		var q: Dictionary = h[0]
		var giro: float = {"s": 0.0, "n": PI, "e": PI / 2, "o": -PI / 2}[q["lado"]]
		var base := Basis(Vector3.UP, giro)
		var sale: Vector3 = base * Vector3(0, 0, GRUESO / 2 + 0.012)
		if q["piso"] == 0:
			for k in ([-1, 0, 1] if q.get("ancho", 1.0) > 1.8 else [0]):
				var lejos: Vector3 = q["pos"] + base * Vector3(k * 0.9, 0, 0)
				ocupado[_celda_fachada(lejos, q["lado"])] = true
		if q.get("modelo", "") == "ventana_escaparate" and not ardio and r.randf() < 0.75:
			m.malla(Mat.pieza("toldo"), Transform3D(base, Vector3(q["pos"].x, h[1] + 0.32, q["pos"].z) + sale), Color.WHITE.lerp(Color(0.62, 0.7, 0.6), r.randf()))
		elif ardio and r.randf() < 0.8:
			m.malla(Mat.pieza("hollin"), Transform3D(base.scaled(Vector3.ONE * r.randf_range(0.9, 1.35)), Vector3(q["pos"].x, h[1] + 0.04, q["pos"].z) + sale))
	for q in portones:
		for k in range(-int(q["ancho"] / 2.0) - 1, int(q["ancho"] / 2.0) + 2):
			ocupado[_celda_fachada(q["pos"] + (Vector3(k, 0, 0) if q["dir"] == "x" else Vector3(0, 0, k)), q["lado"])] = true
	var pintadas := 0
	for lado in ["s", "n", "e", "o"]:
		var giro: float = {"s": 0.0, "n": PI, "e": PI / 2, "o": -PI / 2}[lado]
		var base := Basis(Vector3.UP, giro)
		var paso: Vector2i = {"s": Vector2i(0, 1), "n": Vector2i(0, -1), "e": Vector2i(1, 0), "o": Vector2i(-1, 0)}[lado]
		var largo := ancho if paso.x == 0 else fondo
		var hondo := fondo if paso.x == 0 else ancho
		for k in hondo:
			var u := 0
			while u < largo:
				var n := 0  # casillas seguidas de pared ciega que da a la calle
				while u + n < largo and _pared_ciega(Vector2i(u + n, k) if paso.x == 0 else Vector2i(k, u + n), paso, lado, ocupado):
					n += 1
				if n >= 2:
					var c := u + n / 2.0
					var filo := k + (1.0 if paso.x + paso.y > 0 else 0.0)
					var p := Vector3(c, 0.0, filo) if paso.x == 0 else Vector3(filo, 0.0, c)
					var t := Transform3D(base, p + base * Vector3(0, 0, GRUESO / 2 + 0.012))
					var suerte := r.randf()
					var tablas: bool = piel["muro"] in ["tabla", "tronco", "chapa"]
					if n >= 4 and suerte < 0.42 and pintadas < 2 and not tablas:
						m.malla(Mat.pieza("pintada_%d" % r.randi_range(1, 5)), t)
						pintadas += 1
					elif n >= 3 and suerte < 0.62 and lado != "s":
						m.malla(Mat.pieza("hiedra"), t)
					elif suerte < 0.85:
						m.malla(Mat.pieza("musgo"), t)
				u += maxi(n, 1)


func _celda_fachada(p: Vector3, lado: String) -> Vector3i:
	var c: Vector3 = Vector3(p.x, 0, p.z) + {"s": Vector3(0, 0, -0.3), "n": Vector3(0, 0, 0.3), "e": Vector3(-0.3, 0, 0), "o": Vector3(0.3, 0, 0)}[lado]
	return Vector3i(floori(c.x), floori(c.z), ["s", "n", "e", "o"].find(lado))


func _pared_ciega(c: Vector2i, paso: Vector2i, lado: String, ocupado: Dictionary) -> bool:
	var l := letra(0, c.x, c.y)
	return l != "." and letra(0, c.x + paso.x, c.y + paso.y) == "." and not tipo_de(0, l) in AL_AIRE and not ocupado.has(Vector3i(c.x, c.y, ["s", "n", "e", "o"].find(lado)))


## Portones de garaje y granero: dos hojas abiertas contra la fachada (alguna, a medio cerrar).
func _hojas_porton(m: Malla) -> void:
	var pieza := Mat.pieza("hoja_porton" if piel["muro"] in ["chapa", "chapa_techo"] or planta.get("sin_ventanas", false) else "hoja_granero")
	if pieza == null or planta.has("sin_hojas"):
		return
	var colores := ["5f7a63", "7a3b2a", "8fb0b5", "8a6a3c"]
	for i in portones.size():
		var p: Dictionary = portones[i]
		var giro: float = {"s": 0.0, "n": PI, "e": PI / 2, "o": -PI / 2}[p["lado"]]
		var marco := Transform3D(Basis(Vector3.UP, giro), p["pos"])
		var tinte := col(colores[azar.randi() % 4])
		for lado in [-1.0, 1.0]:
			var abre := deg_to_rad(azar.randf_range(158.0, 173.0))
			var b := Basis(Vector3.UP, -abre) if lado < 0 else Basis(Vector3.UP, abre) * Basis(Vector3.UP, PI)
			var t := Transform3D(b, Vector3(lado * p["ancho"] / 2.0, 0.02, GRUESO / 2 + 0.05)) * Transform3D(Basis.from_scale(Vector3(p["ancho"] / 2.0, 1, 1)), Vector3.ZERO)
			m.malla(pieza, marco * t, tinte)


func _tejado(m: Malla, t: Dictionary) -> void:
	var tipo: String = t["tipo"]
	var r: Array = t["r"]
	var y: float = t["y"]
	var h: float = t["alto"]
	var tx: String = piel["techo"]
	if tipo == "curvo":
		_boveda(m, r, y, h)
		return
	if tipo == "plano":
		_azotea(m, r, y, h, t.get("hoyo", Rect2()))
		return
	# "giro": se dibuja siempre como si la cumbre fuera a lo largo de x y luego se cambian x y z
	var cambia: bool = tipo in ["dos_z", "agua_e", "agua_o"] or (tipo == "cuatro" and r[3] > r[2])
	var a0: float = r[1] if cambia else r[0]
	var a1: float = a0 + (r[3] if cambia else r[2])
	var b0: float = r[0] if cambia else r[1]
	var b1: float = b0 + (r[2] if cambia else r[3])
	var v := func(a: float, yy: float, b: float) -> Vector3: return Vector3(b, yy, a) if cambia else Vector3(a, yy, b)
	var g := GRUESO / 2.0
	var al := ALERO
	var bm := (b0 + b1) / 2.0
	if tipo.begins_with("dos"):
		var pend := h / (bm - b0 + g)
		var baja := y - al * pend
		for s in [-1.0, 1.0]:
			var be: float = (b0 - g - al) if s < 0.0 else (b1 + g + al)
			_faldon(m, v, tx, [[a0 - g - al, y + h, bm], [a1 + g + al, y + h, bm], [a1 + g + al, baja, be], [a0 - g - al, baja, be]], s)
		for s in [-1.0, 1.0]:
			var a: float = a0 - g if s < 0.0 else a1 + g
			var vano: Array = t.get("vanos", {}).get("o" if s < 0.0 else "e", [])
			if vano.is_empty():
				_fronton(m, v, a, s, [[y, b0 - g], [y + h - 0.02, bm], [y, b1 + g]], cambia)
			else:  # frontón con puerta o ventana de ático: [medio ancho, desde, hasta]
				var c: float = vano[0]
				var y0: float = y + vano[1]
				var y1: float = y + vano[2]
				var ch: float = y + (h - 0.02) * (1.0 - c / (bm - b0 + g))  # alto del tejado justo encima del canto
				_fronton(m, v, a, s, [[y, b0 - g], [ch, bm - c], [y, bm - c]], cambia)
				_fronton(m, v, a, s, [[y, bm + c], [ch, bm + c], [y, b1 + g]], cambia)
				_fronton(m, v, a, s, [[y1, bm - c], [ch, bm - c], [y + h - 0.02, bm], [ch, bm + c], [y1, bm + c]], cambia)
				if y0 > y + 0.05:
					_fronton(m, v, a, s, [[y, bm - c], [y0, bm - c], [y0, bm + c], [y, bm + c]], cambia)
			# tablas del borde del frontón
			for q in [-1.0, 1.0]:
				var be: float = (b0 - g - al) if q < 0.0 else (b1 + g + al)
				var p0: Vector3 = v.call(a + s * (al + 0.01), y + h + 0.0, bm)
				var p1: Vector3 = v.call(a + s * (al + 0.01), baja + 0.0, be)
				_tabla(m, p0, p1, v.call(s, 0.0, 0.0), 0.2, 0.035, tinte_marco)
			_adorno(m, v.call(a + s * (al + 0.02), y + h, bm), v.call(s, 0.0, 0.0))
		for s in [-1.0, 1.0]:
			var be: float = (b0 - g - al) if s < 0.0 else (b1 + g + al)
			_tabla(m, v.call(a0 - g - al, baja - 0.02, be), v.call(a1 + g + al, baja - 0.02, be), v.call(0.0, 0.0, s), 0.15, 0.03, tinte_marco)
		_tabla(m, v.call(a0 - g - al, y + h + 0.03, bm), v.call(a1 + g + al, y + h + 0.03, bm), Vector3.UP, 0.3, 0.05, tinte_techo * 0.7, tx)
	elif tipo == "cuatro":
		var medio := (b1 - b0) / 2.0 + g
		var pend := h / medio
		var baja := y - al * pend
		var c0 := a0 - g + medio
		var c1 := a1 + g - medio
		var e0 := a0 - g - al
		var e1 := a1 + g + al
		var f0 := b0 - g - al
		var f1 := b1 + g + al
		_faldon(m, v, tx, [[c0, y + h, bm], [c1, y + h, bm], [e1, baja, f0], [e0, baja, f0]], -1.0)
		_faldon(m, v, tx, [[c0, y + h, bm], [c1, y + h, bm], [e1, baja, f1], [e0, baja, f1]], 1.0)
		var w := func(a: float, yy: float, b: float) -> Vector3: return v.call(b, yy, a)
		_faldon(m, w, tx, [[bm, y + h, c0], [bm, y + h, c0], [f1, baja, e0], [f0, baja, e0]], -1.0)
		_faldon(m, w, tx, [[bm, y + h, c1], [bm, y + h, c1], [f1, baja, e1], [f0, baja, e1]], 1.0)
		for q in [[e0, f0, e1, f0, Vector3(0, 0, -1)], [e0, f1, e1, f1, Vector3(0, 0, 1)], [e0, f0, e0, f1, Vector3(-1, 0, 0)], [e1, f0, e1, f1, Vector3(1, 0, 0)]]:
			_tabla(m, v.call(q[0], baja - 0.02, q[1]), v.call(q[2], baja - 0.02, q[3]), v.call(q[4].x, 0.0, q[4].z), 0.16, 0.03, tinte_marco)
		for q in [[c0, e0, f0], [c0, e0, f1], [c1, e1, f0], [c1, e1, f1], [c0, c1, bm]]:
			var p0: Vector3 = v.call(q[0], y + h + 0.03, bm)
			var p1: Vector3 = v.call(q[1], (baja if q[2] != bm else y + h) + 0.03, q[2])
			_tabla(m, p0, p1, Vector3.UP, 0.2, 0.05, tinte_techo * 0.7, tx)
	else:
		var hacia := 1.0 if tipo in ["agua_s", "agua_e"] else -1.0
		var alta: float = b0 if hacia > 0.0 else b1
		var base: float = b1 if hacia > 0.0 else b0
		var pend := h / absf(base - alta)
		var solo := not t.has("piso")
		var ext := al * 0.5 if solo else 0.0
		_faldon(m, v, tx, [[a0 - g - al * 0.6, y + h + ext * pend, alta - hacia * ext], [a1 + g + al * 0.6, y + h + ext * pend, alta - hacia * ext],
			[a1 + g + al * 0.6, y - al * pend, base + hacia * al], [a0 - g - al * 0.6, y - al * pend, base + hacia * al]], hacia)
		for s in [-1.0, 1.0]:
			_fronton(m, v, a0 - g if s < 0.0 else a1 + g, s, [[y, base], [y, alta], [y + h - 0.02, alta]], cambia)
		if solo:
			m.plana(piel["piso_techo"], [v.call(a0 - g, y, alta - hacia * g), v.call(a1 + g, y, alta - hacia * g), v.call(a1 + g, y + h, alta - hacia * g), v.call(a0 - g, y + h, alta - hacia * g)], v.call(0.0, 0.0, -hacia), [tinte])
		_tabla(m, v.call(a0 - g - al * 0.6, y - al * pend - 0.02, base + hacia * al), v.call(a1 + g + al * 0.6, y - al * pend - 0.02, base + hacia * al), v.call(0.0, 0.0, hacia), 0.14, 0.03, tinte_marco)


## Un plano de tejado con grosor: 4 puntos [a, y, b] (los dos primeros en la cumbre).
func _faldon(m: Malla, v: Callable, tx: String, q: Array, _s: float) -> void:
	var p := []
	for k in q:
		p.append(v.call(k[0], k[1], k[2]))
	var n: Vector3 = (p[2] - p[3]).cross(p[1] - p[3] if p[0] == p[1] else p[0] - p[3]).normalized()
	if n.y < 0.0:
		n = -n
	var lado: Vector3 = (p[2] - p[3]).normalized()
	var cuesta := n.cross(lado).normalized()
	if cuesta.y > 0.0:
		cuesta = -cuesta
	var metros := Mat.metros(tx)
	var pts := []
	var uvs := []
	var ab := []
	for k: Vector3 in (p if p[0] != p[1] else [p[0], p[2], p[3]]):
		pts.append(k + n * 0.1)
		uvs.append(Vector2(k.dot(lado), (k - p[0]).dot(cuesta)) / metros)
		ab.append(k)
	var c := []
	for i in pts.size():
		c.append(tinte_techo * (0.95 if i < pts.size() - 2 else 0.72))
	m.cara(tx, pts, n, uvs, c)
	m.cara("tabla", ab, -n, uvs, [col("6b5540")])
	# cantos
	for i in pts.size():
		var j := (i + 1) % pts.size()
		var fuera: Vector3 = (pts[j] - pts[i]).cross(n).normalized()
		var medio: Vector3 = (pts[i] + pts[j]) / 2.0
		var centro := Vector3.ZERO
		for k in pts:
			centro += k / pts.size()
		if fuera.dot(medio - centro) < 0.0:
			fuera = -fuera
		m.plana("liso", [ab[i], ab[j], pts[j], pts[i]], fuera, [col("4a4038")])


func _fronton(m: Malla, v: Callable, a: float, s: float, pts: Array, _cambia: bool) -> void:
	var p := []
	for q in pts:
		p.append(v.call(a, q[0], q[1]))
	var n: Vector3 = v.call(s, 0.0, 0.0)
	m.plana(piel["piso_techo"], p, n, [tinte * 0.95])
	var d := []
	for q: Vector3 in p:
		d.append(q - n * 0.1)
	m.plana("tabla", d, -n, [col("6b5540")])


## Listón entre dos puntos, plano contra "normal".
func _tabla(m: Malla, a: Vector3, b: Vector3, normal: Vector3, alto: float, grueso: float, color: Color, mat := "madera") -> void:
	var eje := (b - a).normalized()
	var n := (normal - eje * normal.dot(eje)).normalized()
	var z := eje.cross(n).normalized()
	m.caja(mat, (a + b) / 2, Vector3(a.distance_to(b), alto, grueso), color, false, Basis(eje, -z, n) if Basis(eje, -z, n).determinant() > 0.0 else Basis(eje, z, n))


func _adorno(m: Malla, pos: Vector3, hacia: Vector3) -> void:
	if not piel["muro"] in ["tabla", "tronco"]:
		return
	var pieza := Mat.pieza("adorno_fronton")
	if pieza != null:
		m.malla(pieza, Transform3D(Basis(Vector3.UP, atan2(hacia.x, hacia.z)), pos), tinte_marco)


## Techo de medio cañón a lo largo de x (hangar, mercado, vagón), con sus dos frontones.
func _boveda(m: Malla, r: Array, y: float, h: float) -> void:
	var a0: float = r[0] - 0.3
	var a1: float = r[0] + r[2] + 0.3
	var n := 10
	var pts: Array[Vector2] = []  # (z, y)
	for i in n + 1:
		var t := PI * i / n
		pts.append(Vector2(r[1] + r[3] / 2.0 - cos(t) * (r[3] / 2.0 + 0.3), y + sin(t) * h))
	for i in n:
		var p := pts[i]
		var q := pts[i + 1]
		var normal := Vector3(0, q.x - p.x, p.y - q.y).normalized()
		var c := tinte_techo * (0.8 + 0.2 * sin(PI * (i + 0.5) / n))
		for s in [1.0, -1.0]:
			var baja := Vector3.ZERO if s > 0.0 else -normal * 0.06
			m.plana(piel["techo"], [Vector3(a0, p.y, p.x) + baja, Vector3(a1, p.y, p.x) + baja, Vector3(a1, q.y, q.x) + baja, Vector3(a0, q.y, q.x) + baja], normal * s, [c if s > 0.0 else c * 0.55])
	for x in [[r[0] - GRUESO / 2.0, -1.0], [r[0] + r[2] + GRUESO / 2.0, 1.0]]:
		for i in n:
			var p := pts[i]
			var q := pts[i + 1]
			for s in [1.0, -1.0]:
				m.plana(piel["muro"], [Vector3(x[0], y - 0.05, p.x), Vector3(x[0], y - 0.05, q.x), Vector3(x[0], q.y, q.x), Vector3(x[0], p.y, p.x)], Vector3(x[1] * s, 0, 0), [tinte * (1.0 if s > 0.0 else 0.5)])


func _azotea(m: Malla, r: Array, y: float, h: float, hoyo := Rect2()) -> void:
	var g := GRUESO / 2.0
	var x0: float = r[0] - g
	var z0: float = r[1] - g
	var x1: float = r[0] + r[2] + g
	var z1: float = r[1] + r[3] + g
	var trozos := [Rect2(x0, z0, x1 - x0, z1 - z0)]
	if hoyo.size != Vector2.ZERO:  # la brea rodea el agujero
		var a := hoyo.position
		var b := hoyo.end
		trozos = [Rect2(x0, z0, x1 - x0, a.y - z0), Rect2(x0, b.y, x1 - x0, z1 - b.y), Rect2(x0, a.y, a.x - x0, b.y - a.y), Rect2(b.x, a.y, x1 - b.x, b.y - a.y)]
	for q: Rect2 in trozos:
		m.plana("brea", [Vector3(q.position.x, y + 0.08, q.position.y), Vector3(q.end.x, y + 0.08, q.position.y), Vector3(q.end.x, y + 0.08, q.end.y), Vector3(q.position.x, y + 0.08, q.end.y)], Vector3.UP, [Color(1, 1, 1)])
	for q in [[Vector3((x0 + x1) / 2, 0, z0 + g), Vector3(x1 - x0, 0, 2 * g)], [Vector3((x0 + x1) / 2, 0, z1 - g), Vector3(x1 - x0, 0, 2 * g)],
			[Vector3(x0 + g, 0, (z0 + z1) / 2), Vector3(2 * g, 0, z1 - z0)], [Vector3(x1 - g, 0, (z0 + z1) / 2), Vector3(2 * g, 0, z1 - z0)]]:
		m.caja(piel["muro"], q[0] + Vector3(0, y + h / 2, 0), q[1] + Vector3(0, h, 0), tinte * 0.95, true)
		m.caja("hormigon", q[0] + Vector3(0, y + h + 0.03, 0), q[1] + Vector3(0.12, 0.08, 0.12), Color(0.6, 0.58, 0.54))
