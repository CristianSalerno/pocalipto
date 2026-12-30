extends Node3D
## DÓNDE HAY PISCINAS. Pocas y con motivo: el jefe del partido se hizo cavar una, algún veraneante armó una de lona,
## en el campo hay tanques australianos y el club del microdistrito tenía la suya "para el pueblo".
## Se busca un hueco libre en el terreno después de que los barrios hayan puesto lo suyo.

const Piscina = preload("res://scripts/3d/hogar/piscina.gd")
## [barrio ("" = casa perdida en el campo), edificio, clase, probabilidad, pato]
const DONDE := [
	["dachas", "casa_dos", "cavada", 1.0, true], ["dachas", "dacha_galeria", "lona", 1.0, true],
	["koljos", "casa_campo", "tanque", 1.0, false], ["microdistrito", "cultura", "cavada", 1.0, false],
	["", "casa_campo", "tanque", 0.8, false], ["", "casa_dos", "cavada", 0.8, false], ["", "dacha_galeria", "lona", 0.7, true],
	["dachas", "dacha_altillo", "lona", 1.0, false], ["dachas", "casa_doble", "cavada", 1.0, true], ["dachas", "dacha_torre", "tanque", 1.0, false],
	["koljos", "casa_doble", "lona", 1.0, true], ["", "dacha_altillo", "cavada", 0.7, false], ["", "dacha_torre", "lona", 0.8, true], ["", "cabana", "tanque", 0.6, false],
]
const MEDIDA := {"cavada": Vector2(9.9, 8.0), "lona": Vector2(4.8, 3.6), "tanque": Vector2(6.0, 6.0)}

var mundo: Node3D
var hogar: Node3D
var lista: Array = []


func poner() -> void:
	var casas: Node = mundo.modulo("casas")
	if casas == null or not Fisica.on("agua_casas"):
		return
	var r: RandomNumberGenerator = mundo.modulos.azar(mundo.semilla_mapa, "piscinas")
	for i in DONDE.size():
		var q: Array = DONDE[i]
		var suerte := r.randf()
		var sale: bool = r.randf() < q[3]
		var giro := r.randi() % 2
		if i == 0:
			suerte *= 0.5  # la del jefe siempre tiene agua. Faltaba más
		if not sale:
			continue
		for b in casas.barrios:
			if (q[0] == "" and b.clave != "") or (q[0] != "" and b.clave != q[0]):
				continue
			var e := _edificio(casas, b, q[1])
			if e and _en_el_patio(casas, b, e, q[2], suerte, giro, q[4]):
				break


func _edificio(casas: Node, b: Node3D, nombre: String) -> Node3D:
	for e in casas.edificios:
		if e.nombre == nombre:
			var c: Vector2 = e.rect.get_center() - Vector2(b.position.x, b.position.z)
			var tam: Vector2 = b.plano["tam"] if b.plano.has("tam") else Vector2(20, 20)
			if Rect2(Vector2.ZERO, tam).grow(4).has_point(c):
				return e
	return null


## Busca alrededor del edificio, primero detrás. Las filas de huerta que estorban se quitan.
func _en_el_patio(casas: Node, b: Node3D, e: Node3D, tipo: String, suerte: float, giro: int, pato: bool) -> bool:
	var estorbos := _estorbos(casas, b)
	var atras: Vector3 = -e.global_basis.z.normalized()
	var de_lado := absf(atras.x) > 0.5
	var c: Vector2 = e.rect.get_center()
	var mejor := INF
	var sitio := Vector2.ZERO
	var lado := false
	for vuelta in 2:
		var de := de_lado != (vuelta == 1)
		var m: Vector2 = MEDIDA[tipo]
		if de:
			m = Vector2(m.y, m.x)
		for ix in range(-14, 15):
			for iz in range(-14, 15):
				var p := Vector2(snappedf(c.x, 2.0) + ix * 2.0, snappedf(c.y, 2.0) + iz * 2.0)
				p += Vector2(1, 0) if de else Vector2(0, 1)  # (el hueco del suelo va por casillas de 2 m)
				var z := Rect2(p - m / 2.0, m)
				var d := p - c
				var nota := d.length() - 0.5 * d.normalized().dot(Vector2(atras.x, atras.z)) * 14.0
				if nota < mejor and _libre(z, estorbos):
					mejor = nota
					sitio = p
					lado = de
	if mejor == INF:
		return false
	var m2: Vector2 = MEDIDA[tipo]
	if lado:
		m2 = Vector2(m2.y, m2.x)
	var zona := Rect2(sitio - m2 / 2.0, m2)
	mundo.mundo_grande.reservar(zona.grow(1.0))
	_quitar_huerta(b, zona.grow(0.5))
	var s: Node3D = Piscina.new()
	s.name = "Piscina%d" % lista.size()
	s.mundo = mundo
	s.hogar = hogar
	s.tipo = tipo
	s.suerte = suerte
	s.con_pato = pato
	s.rotation.y = (PI / 2.0 if lado else 0.0) + PI * giro
	s.position = Vector3(sitio.x, 0, sitio.y)
	add_child(s)
	lista.append(s)
	return true


func _estorbos(casas: Node, b: Node3D) -> Array:
	var l: Array = []
	for e in casas.edificios:
		l.append(e.rect.grow(1.3))
	var o := Vector2(b.position.x, b.position.z)
	for q in b._choques + b._choques_valla:
		var t: Transform3D = q[0]
		var c := t.origin
		var x: Vector3 = t.basis.x.normalized() * q[1].x * 0.5
		var z: Vector3 = t.basis.z.normalized() * q[1].z * 0.5
		var m := Vector2(absf(x.x) + absf(z.x), absf(x.z) + absf(z.z))
		l.append(Rect2(o + Vector2(c.x, c.z) - m, m * 2.0).grow(0.35))
	for s in b._tierra:
		l.append(Rect2(s[0], Vector2.ZERO).expand(s[1]).grow(4.0))
	for s in b._sendas:
		l.append(Rect2(s[0], Vector2.ZERO).expand(s[1]).grow(1.0))
	for q in b.plano.get("plazas", []) + b.plano.get("calles", []):
		if q[0] is String:  # calle: [tipo, x1, z1, x2, z2, ancho]
			l.append(Rect2(o + Vector2(q[1], q[2]), Vector2.ZERO).expand(o + Vector2(q[3], q[4])).grow(float(q[5]) / 2.0 + 0.6))
		else:
			l.append(Rect2(o.x + q[0], o.y + q[1], q[2], q[3]))
	for s in lista:
		l.append(Rect2(s.position.x - 5, s.position.z - 5, 10, 10))
	return l


func _libre(z: Rect2, estorbos: Array) -> bool:
	for r in estorbos:
		if r.intersects(z):
			return false
	var pueblos: Node = mundo.modulo("pueblos")  # garages, autos estacionados, puestos de la feria…
	if pueblos and pueblos.ocupado(z.grow(0.5)):
		return false
	var mg: Node3D = mundo.mundo_grande
	for p in [z.position, z.end, z.get_center(), Vector2(z.position.x, z.end.y), Vector2(z.end.x, z.position.y)]:
		if mg.bioma(p.x, p.y) == "lago" or mg.en_carretera(p.x, p.y, 3.0):
			return false
	return true


func _quitar_huerta(b: Node3D, z: Rect2) -> void:
	for pieza in ["huerta", "huerta_seca"]:
		var n: MultiMeshInstance3D = b.get_node_or_null("P_" + pieza)
		if n == null:
			continue
		for i in n.multimesh.instance_count:
			var t := n.multimesh.get_instance_transform(i)
			if z.grow_individual(1.0, 0.3, 1.0, 0.3).has_point(Vector2(b.position.x + t.origin.x, b.position.z + t.origin.z)):
				n.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.0001), Vector3(t.origin.x, -3, t.origin.z)))


## Para los infectados: [freno, altura del muñeco].
func pisar(e: Node3D, delta: float) -> Array:
	for s in lista:
		if absf(s.global_position.x - e.global_position.x) < 6.0 and absf(s.global_position.z - e.global_position.z) < 6.0:
			return s.pisar(e, delta)
	return [1.0, 0.0]
