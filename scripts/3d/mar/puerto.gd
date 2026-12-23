extends Node3D
## EL PUERTO: donde la carretera del norte llega al mar. El agua queda hacia -Z.
## Losa de hormigón con su muro, muelle de madera, grúa que gira, contenedores, galpón, espigón con
## faro, barco varado y cosas que registrar.

const Piezas = preload("res://scripts/3d/mar/piezas_mar.gd")
const Lampara = preload("res://scripts/3d/mar/lampara.gd")
const Caja = preload("res://scripts/3d/mar/caja_mar.gd")
const Muelles = preload("res://scripts/3d/mar/muelles_rio.gd")
const Grua = preload("res://scripts/3d/mar/grua.gd")
const Faro = preload("res://scripts/3d/mar/faro.gd")

var costa: RefCounted
var x := 0.0  # la carretera
var b := 0.0  # la orilla
var y := 1.0
var relieve: RefCounted  # el del mundo grande: la entrada baja pegada al campo


func levantar() -> void:
	x = costa.par(costa.cx)
	b = costa.par(costa.z_costa)
	_suelo()
	_muelle()
	_edificios()
	_cosas()
	_barco()
	_plaza()


func p(dx: float, dz: float, alto := -1.0) -> Vector3:
	return Vector3(x + dx, y if alto < 0.0 else alto, b + dz)


func _suelo() -> void:
	Muelles.losas(self, Rect2(x - 42, b - 14, 126, 40), y)
	# El borde de tierra: arena y grava que se suben a las losas, y la bajada desde la carretera
	var manto := Manto.de(self)
	var losa := Rect2(x - 42, b - 14, 126, 40)
	manto.orla(Manto.TIERRA, losa.grow(0.4), 2.2, "s")
	manto.orla(Manto.TIERRA, Rect2(x - 42.2, b + 9, 126.4, 17), 1.5, "oe")
	var eje: float = costa.cx - x
	var entrada := Manto.de(self)
	entrada.minimo = y + 0.034
	entrada.losa = losa.grow(1.0)
	entrada.linea(Manto.TIERRA, [Vector2(x + eje, b + 46), Vector2(x + eje + 0.8, b + 36), Vector2(x + eje, b + 25)], 6.0)
	entrada.linea(Manto.ASFALTO, [Vector2(x + eje, b + 54), Vector2(x + eje + 0.5, b + 36), Vector2(x + eje - 0.6, b + 19)], 3.4)
	entrada.tender(self, 0.02, relieve)
	for dx: float in [-31.0, -9.0, 22.0, 51.0, 74.0]:
		manto.linea(Manto.TIERRA, [Vector2(x + dx, b + 27), Vector2(x + dx + 2.0, b + 22.5)], 2.6)
	# Manchas de tierra y arena que se juntan en el patio: que no sea una sola textura repetida
	for m: Array in [[-34, 8, 3.0], [-22, 17, 2.2], [-12, -3, 2.6], [-4, 12, 1.8], [10, 3, 3.2], [33, 14, 3.4], [45, 1, 2.4], [58, 18, 2.8], [66, 6, 2.0], [78, -4, 2.6]]:
		manto.linea(Manto.TIERRA, [Vector2(x + m[0], b + m[1]), Vector2(x + m[0] + m[2] * 1.6, b + m[1] + m[2] * 0.7)], m[2])
	manto.minimo = y + 0.03
	manto.losa = losa.grow(1.0)
	manto.tender(self, 0.015, relieve)
	var muros := []
	for i in 32:
		muros.append(Piezas.t(p(-42 + 126.0 * (i + 0.5) / 32.0, -14), PI, Vector3(126.0 / 32.0 / 4.0, 1, 1)))
	for i in 5:
		muros.append(Piezas.t(p(84, -12 + i * 4), PI / 2.0))
		muros.append(Piezas.t(p(-42, -12 + i * 4), -PI / 2.0))
	Piezas.copias(self, "muro", muros)
	var bajo := Vector3(0, -3.4 - 0.05, 0)  # (el tope, un pelo por debajo de la losa)
	Piezas.choque(self, p(21, -13.5) + bajo, Vector3(126, 6, 1))
	Piezas.choque(self, p(83.5, -4) + bajo, Vector3(1, 6, 20))
	Piezas.choque(self, p(-41.5, -4) + bajo, Vector3(1, 6, 20))
	var bolardos := []
	for i in 15:
		if absf(-36.0 + i * 8.0 - 28.0) > 3.0:
			bolardos.append(Piezas.t(p(-36 + i * 8, -13.2)))
	for i in 6:
		bolardos.append(Piezas.t(p(26.4 + 3.2 * (i % 2), -22 - i * 8)))
	Piezas.copias(self, "bolardo", bolardos, 150.0)
	for dx: float in [-30.0, 6.0, 60.0]:
		Muelles.escalera(self, p(dx, -14), Vector2(0, -1))


func _muelle() -> void:
	var lista := []
	for i in 12:
		lista.append(Piezas.t(p(28, -16 - i * 4)))
	for i in 6:
		if i != 3:
			lista.append(Piezas.t(p(18 + i * 4, -64), PI / 2.0))
	Piezas.copias(self, "muelle", lista)
	Muelles.muro(self, Rect2(x + 26, b - 62, 4, 48), y)
	Muelles.muro(self, Rect2(x + 16, b - 66, 24, 4), y)
	Muelles.escalera(self, p(26, -40), Vector2(-1, 0))
	Muelles.escalera(self, p(18, -62), Vector2(0, 1))


func _edificios() -> void:
	var g := Grua.new()
	g.position = p(-20, -8)
	add_child(g)
	# Galpón de 18 x 12, con los portones abiertos mirando al mar y a la carretera
	Piezas.poner(self, "galpon", p(50, 14))
	for s: float in [-1.0, 1.0]:
		Piezas.choque(self, p(50 + 8.85 * s, 14, y + 2.6), Vector3(0.3, 5.2, 12))
		for q: float in [-1.0, 1.0]:
			Piezas.choque(self, p(50 + 5.75 * q, 14 + 5.85 * s, y + 2.6), Vector3(6.5, 5.2, 0.3))
	# Contenedores: dos filas, algunos apilados; el ocre está abierto
	var pilas := [["rojo", -27, 10, 0.03, 0], ["verde", -27.2, 10.2, -0.04, 1], ["verde", -19.6, 10.1, 0.0, 0],
		["rojo", -27, 17, 0.0, 0], ["ocre", -18.8, 17.3, 0.06, 0], ["rojo", -34.5, 13.5, PI / 2.0, 0], ["verde", 66, 18, 0.1, 0]]
	for c in pilas:
		var pos := p(c[1], c[2], y + 2.6 * c[4])
		Piezas.poner(self, "contenedor_" + c[0], pos, c[3])
		if c[0] != "ocre":
			Piezas.choque(self, pos + Vector3(0, 1.3, 0), Vector3(6.06, 2.6, 2.44), c[3])
		else:
			var t := Transform3D(Basis(Vector3.UP, c[3]), pos)
			Piezas.choque(self, t * Vector3(0, 1.3, 1.17), Vector3(6.06, 2.6, 0.1), c[3])
			Piezas.choque(self, t * Vector3(0, 1.3, -1.17), Vector3(6.06, 2.6, 0.1), c[3])
			Piezas.choque(self, t * Vector3(-2.98, 1.3, 0), Vector3(0.1, 2.6, 2.44), c[3])
			Caja.poner(self, "cajas_pila", t * Vector3(-1.9, 0.05, 0), PI / 2.0, [["l", 1.0, 2, 3]])
	var f := Faro.new()
	f.position = Vector3(costa.espigon[-1].x, costa.tablero(costa.espigon[-1].x, costa.espigon[-1].y), costa.espigon[-1].y)
	if f.position.y < 0.0:
		f.position.y = 1.15
	add_child(f)
	Piezas.poner(self, "arco_puerto", p(0, 27, 0.0 if costa.tablero(x, b + 27) < 0.0 else y))
	for s: float in [-1.0, 1.0]:
		Piezas.choque(self, p(5.8 * s, 27, 2.5), Vector3(0.6, 5, 0.6))


func _cosas() -> void:
	for c in [["caja_pescado", 24.6, -12.2, 0.2], ["caja_pescado", 31.4, -11.5, 1.4], ["redes", 34.5, -9.0, 0.5],
			["cajas_pila", 44.0, 12.0, 0.0], ["cajas_pila", 56.5, 16.5, PI / 2.0], ["nasa", 38.6, -62.8, 0.1],
			["caja_pescado", 17.2, -65.0, 0.6], ["nasa", 12.0, -11.8, 2.0], ["redes", 47.5, 17.5, 1.0]]:
		Caja.poner(self, c[0], p(c[1], c[2]), c[3])
	Piezas.poner(self, "tendal_redes", p(13, 6), 0.1, 160.0)
	Piezas.choque(self, p(13, 6, y + 1), Vector3(5, 2, 0.4), 0.1)
	Piezas.poner(self, "redes", p(9.0, 9.5), 2.2, 90.0)
	Piezas.copias(self, "nasa", [Piezas.t(p(12.4, -12.7), 0.4), Piezas.t(p(37.7, -63.4), 1.2), Piezas.t(p(38.4, -62.8, y + 0.5), 0.9)], 90.0)
	Piezas.copias(self, "caja_pescado", [Piezas.t(p(24.5, -11.4), 0.1), Piezas.t(p(24.6, -12.2, y + 0.42), 0.5), Piezas.t(p(43.6, 9.5), 1.2)], 90.0)


## El carguero que encalló en la playa, al oeste del puerto.
func _al_suelo(q: Vector3) -> Vector3:
	return Vector3(q.x, MundoVivo.altura(q), q.z)


func _barco() -> void:
	var pos := Vector3(x - 96, 0.0, b - 4)
	var n := Piezas.poner(self, "barco_varado", pos, 0.5, 420.0)
	n.rotation = Vector3(0.03, 0.5, 0.12)
	Piezas.choque(self, pos + Vector3(0, 2, 0), Vector3(6.6, 8, 33), 0.5)
	var t := Transform3D(Basis(Vector3.UP, 0.5), pos)
	Lampara.farola(self, _al_suelo(t * Vector3(8.0, 0, 3.0)), 0.9, true)
	Lampara.farola(self, _al_suelo(p(-80, 7)), -0.6)  # alumbra la popa y el nombre
	for q in [["cajas_pila", Vector3(5.6, 0, 9), 0.7, [["k", 0.5, 1, 1], ["l", 1.0, 1, 3]]], ["redes", Vector3(-5.4, 0, 12), 0.2, []]]:
		var lugar: Vector3 = t * q[1]
		lugar.y = MundoVivo.altura(lugar)
		Caja.poner(self, q[0], lugar, q[2], q[3])


## Lo que llena la losa: monumento, caseta del práctico, farolas, bidones, palés y una carretilla.
func _plaza() -> void:
	Piezas.poner(self, "monumento", p(0, 9), 0.0, 320.0)
	Piezas.choque(self, p(0, 9, y + 0.45), Vector3(4.6, 0.9, 4.6))
	Piezas.choque(self, p(0, 9, y + 2.0), Vector3(2.2, 4.0, 2.2))
	var c := p(19, -6.5)
	Piezas.poner(self, "caseta", c)
	for z: float in [-1.3, 1.3]:
		Piezas.choque(self, c + Vector3(0, 1.4, z), Vector3(3.1, 2.8, 0.14))
	Piezas.choque(self, c + Vector3(-1.5, 1.4, 0), Vector3(0.14, 2.8, 2.7))
	Piezas.choque(self, c + Vector3(1.5, 1.4, -0.85), Vector3(0.14, 2.8, 0.85))
	Piezas.choque(self, c + Vector3(1.5, 1.4, 0.95), Vector3(0.14, 2.8, 0.7))
	Piezas.choque(self, c + Vector3(-0.95, 0.45, 0), Vector3(0.7, 0.9, 1.7))
	Caja.poner(self, "cajas_pila", c + Vector3(0.1, 0.19, -0.9), 0.1)
	var postes := []
	for q in [[-6, -11.5], [64, -11.5], [-12, 20], [38, 20]]:  # estas ya no encienden
		postes.append(Piezas.t(p(q[0], q[1]), 0.35))
		Piezas.choque(self, p(q[0], q[1], y + 1.5), Vector3(0.45, 3, 0.45))
	Piezas.copias(self, "farola", postes)
	for q in [[-36, -11.5], [38, -11.5], [12, 20], [76, 16], [8, -11.5]]:
		Lampara.farola(self, p(q[0], q[1]), 0.0, q[0] == 38)
	# En el muelle: a media altura y en la punta
	Lampara.farola(self, p(26.4, -28), PI / 2.0)
	Lampara.farola(self, p(28, -65.4), 0.0, true)
	Lampara.poner(self, c + Vector3(0.2, 2.3, 0.2), 2.2, 6.0)  # la caseta del práctico
	Lampara.poner(self, p(50, 14, y + 4.4), 4.5, 15.0, true)  # el galpón
	Piezas.copias(self, "bidones", [Piezas.t(p(-39, 4), 0.6), Piezas.t(p(39.5, 9.5), 2.4), Piezas.t(p(70, -8), 4.0), Piezas.t(p(-12, 13), 1.2)], 140.0)
	Piezas.copias(self, "pales", [Piezas.t(p(-9, -9), 0.3), Piezas.t(p(-10.6, -8.4), 1.0), Piezas.t(p(38, 14), 0.1), Piezas.t(p(62, 9), 1.4)], 140.0)
	for q in [[-39, 4], [39.5, 9.5], [70, -8], [-12, 13], [-9, -9], [-10.6, -8.4], [38, 14], [62, 9]]:
		Piezas.choque(self, p(q[0], q[1], y + 0.4), Vector3(1.2, 0.8, 1.2))
	Piezas.poner(self, "carretilla", p(56, 3), -0.7, 160.0)
	Piezas.choque(self, p(56, 3, y + 0.9), Vector3(1.2, 1.8, 2.4), -0.7)
