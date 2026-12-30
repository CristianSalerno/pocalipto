extends Node3D
## Lo que toca el agua fuera del puerto: los malecones de hormigón del río (junto al barrio), los
## embarcaderos de madera y el de la playa. Las medidas salen de costa.tableros.

const Piezas = preload("res://scripts/3d/mar/piezas_mar.gd")
const Lampara = preload("res://scripts/3d/mar/lampara.gd")
const Caja = preload("res://scripts/3d/mar/caja_mar.gd")
const Escalera = preload("res://scripts/3d/mar/escalera_agua.gd")

var costa: RefCounted
var relieve: RefCounted


func levantar() -> void:
	for t: Dictionary in costa.tableros:
		var r: Rect2 = t["r"]
		match String(t.get("nombre", "")):
			"malecon": _malecon(r, t["y"])
			"malecon_oeste": _malecon(r, t["y"], false)
			"playa": _madera(r, t["y"])
			"barrio", "pescadores", "canal_oeste", "canal_este", "isla", "ria": _madera(r, t["y"])
	_calles_ciudad()
	_isla()


## Las calles de la ciudad partida, que van a dar a las dos puntas del puente volado.
func _calles_ciudad() -> void:
	if costa.calles_ciudad.is_empty():
		return
	var m := Manto.de(self)
	for calle: PackedVector2Array in costa.calles_ciudad:
		m.linea(Manto.ASFALTO, calle, 3.2)
	m.tender(self, 0.02, relieve)


## La isla de la laguna: el monumento al que solo se llega por agua.
func _isla() -> void:
	if costa.canal == null or costa.lagunas.is_empty():
		return
	var c: Vector2 = costa.lagunas[0].isla
	var y: float = relieve.altura(c.x, c.y)
	Piezas.poner(self, "monumento", Vector3(c.x, y, c.y), 0.0, 320.0)
	Piezas.choque(self, Vector3(c.x, y + 0.45, c.y), Vector3(4.6, 0.9, 4.6))
	Piezas.choque(self, Vector3(c.x, y + 2.0, c.y), Vector3(2.2, 4.0, 2.2))
	for q: Array in [["bidones", -6.0, 3.5], ["redes", 5.5, 5.0], ["cajas_pila", 5.0, -5.5]]:
		var p := c + Vector2(q[1], q[2])
		Piezas.poner(self, q[0], Vector3(p.x, relieve.altura(p.x, p.y), p.y), q[1], 150.0)
	Lampara.farola(self, Vector3(c.x - 4.0, relieve.altura(c.x - 4.0, c.y - 4.0), c.y - 4.0), PI / 4.0, true)


## Embarcadero de tablas sobre pilotes, a lo largo del lado más largo.
func _madera(r: Rect2, y: float) -> void:
	var en_x := r.size.x > r.size.y
	var largo := maxf(r.size.x, r.size.y)
	var medio := r.get_center()
	var n := roundi(largo / 2.0)
	var lista := []
	for i in n:
		var d := -largo / 2.0 + 2.0 * (i + 0.5)
		lista.append(Piezas.t(Vector3(medio.x + (d if en_x else 0.0), y, medio.y + (0.0 if en_x else d)), PI / 2.0 if en_x else 0.0))
	Piezas.copias(self, "embarcadero", lista, 180.0)
	muro(self, r, y)
	# La escalera, en la punta que da al agua (la que tiene más fondo)
	var a := Vector2(r.position.x, medio.y) if en_x else Vector2(medio.x, r.position.y)
	var b := Vector2(r.end.x, medio.y) if en_x else Vector2(medio.x, r.end.y)
	var punta := a if costa.agua(a.x, a.y) > costa.agua(b.x, b.y) else b
	var hacia := (punta - medio).normalized()
	escalera(self, Vector3(punta.x, y, punta.y), hacia)
	Caja.poner(self, "nasa", Vector3(punta.x, y, punta.y) - Vector3(hacia.x, 0, hacia.y) * 4.6 + Vector3(hacia.y, 0, hacia.x) * 0.55, 0.3)


## Lo que no deja pasar por debajo de un tablero: barcos y nadadores chocan; quien va encima, no.
static func muro(padre: Node3D, r: Rect2, y: float) -> void:
	var c := r.get_center()
	Piezas.choque(padre, Vector3(c.x, y - 0.95, c.y), Vector3(r.size.x, 1.4, r.size.y))


static func escalera(padre: Node3D, borde: Vector3, hacia: Vector2) -> void:
	var e := Escalera.new()
	padre.add_child(e)
	e.position = borde - Vector3(0, 0.8, 0)  # (a media altura: se usa desde el agua)
	e.rotation.y = atan2(hacia.x, hacia.y)
	e.arriba = borde - Vector3(hacia.x, 0, hacia.y) * 0.9
	Piezas.poner(e, "escalera", Vector3(0, 0.8, 0), 0.0, 90.0)


## Orilla de hormigón: losas encima, muro mirando al agua (al oeste, o al este si "al_oeste" es false) y en las dos puntas.
func _malecon(r: Rect2, y: float, al_oeste := true) -> void:
	var borde := r.position.x if al_oeste else r.end.x  # donde empieza el agua
	var s := 1.0 if al_oeste else -1.0  # hacia tierra
	losas(self, r, y)
	# Del lado de tierra el hormigón se pierde bajo la grava y el pasto
	var manto := Manto.de(self)
	manto.orla(Manto.TIERRA, r.grow(0.3), 1.4, "e" if al_oeste else "o")
	for i in roundi(r.size.y / 9.0):
		var c := Vector2(borde + s * (3.0 + fmod(i * 3.7, 5.0)), r.position.y + 4.0 + i * 9.0)
		manto.linea(Manto.TIERRA, [c, c + Vector2(1.2, 2.4)], 1.2 + fmod(i * 0.7, 1.1))
	manto.minimo = y + 0.03
	manto.losa = r.grow(1.0)
	manto.tender(self, 0.015, relieve)
	var muros := []
	var n := ceili(r.size.y / 4.0)
	var ancho := r.size.y / n
	for i in n:
		muros.append(Piezas.t(Vector3(borde, y, r.position.y + ancho * (i + 0.5)), -PI / 2.0 * s, Vector3(ancho / 4.0, 1, 1)))
	Piezas.copias(self, "muro", muros, 220.0)
	Piezas.choque(self, Vector3(borde + 0.5 * s, y - 3.4, r.get_center().y), Vector3(1.0, 6.0, r.size.y))
	var bolardos := []
	for i in roundi(r.size.y / 6.0):
		bolardos.append(Piezas.t(Vector3(borde + 0.7 * s, y, r.position.y + 3.0 + i * 6.0)))
	Piezas.copias(self, "bolardo", bolardos, 120.0)
	var luces := maxi(roundi(r.size.y / 20.0), 1)
	for i in luces:
		Lampara.farola(self, Vector3(borde + 1.6 * s, y, r.position.y + r.size.y * (i + 0.5) / luces), 0.0 if al_oeste else PI, i % 3 == 1)
	escalera(self, Vector3(borde, y, r.position.y + r.size.y * 0.3), Vector2(-s, 0))
	Caja.poner(self, "caja_pescado", Vector3(borde + 2.2 * s, y, r.end.y - 2.0), 0.4)


static func losas(padre: Node3D, r: Rect2, y: float) -> void:
	var lista := []
	var nx := roundi(r.size.x / 4.0)
	var nz := roundi(r.size.y / 4.0)
	var e := Vector3(r.size.x / nx / 3.97, 1, r.size.y / nz / 3.97)
	for i in nx:
		for j in nz:
			var p := Vector3(r.position.x + r.size.x * (i + 0.5) / nx, y, r.position.y + r.size.y * (j + 0.5) / nz)
			# Cada losa girada a su manera: si no, el mismo dibujo se repite en todo el patio
			var cuarto := absi(hash(Vector2i(i * 7 + 3, j * 13 + 5))) % 4
			lista.append(Piezas.t(p, PI / 2.0 * cuarto, e if cuarto % 2 == 0 else Vector3(e.z, 1, e.x)))
	Piezas.copias(padre, "losa", lista, 260.0, false)
