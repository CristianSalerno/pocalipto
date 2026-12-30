extends RefCounted
## CORTADOR: quita de una malla, de sus choques y de lo que haga falta la forma de un agujero (hoyo.gd), y pone
## el canto de la rotura (ladrillo, hormigón o madera a la vista) y el revoque saltado de alrededor.
## No toca nunca los datos que recibe (las casas iguales comparten mallas): devuelve otros nuevos.
## Solo hace cuentas con listas de números, sin tocar nodos: corre en otro hilo.

const Mat = preload("res://scripts/3d/casas/materiales_casa.gd")
const Malla = preload("res://scripts/3d/casas/malla_casa.gd")

## Lo que recubre una pared: alrededor del agujero salta y se ve lo de debajo.
const RECUBRE := ["revoque", "panel", "azulejo", "pintura", "pintura_roja", "liso"]
## tipo de pared: [canto, lo que asoma bajo el recubrimiento]
const DEBAJO := {
	"ladrillo": ["ladrillo", "ladrillo"],
	"hormigon": ["hormigon", "hormigon"],
	"madera": ["madera", "madera"],
	"tronco": ["madera", "madera"],
	"chapa": ["oxido", "oxido"],
}


class Salida:
	var d := []  # listas de la malla que se corta
	var tiene := []
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedFloat32Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var i := PackedInt32Array()

	func empezar(datos: Array) -> void:
		d = datos
		v = datos[Mesh.ARRAY_VERTEX].duplicate()
		for k in [Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
			tiene.append(datos[k] != null and datos[k].size() > 0)
		if tiene[0]: n = datos[Mesh.ARRAY_NORMAL].duplicate()
		if tiene[1]: t = datos[Mesh.ARRAY_TANGENT].duplicate()
		if tiene[2]: c = datos[Mesh.ARRAY_COLOR].duplicate()
		if tiene[3]: uv = datos[Mesh.ARRAY_TEX_UV].duplicate()
		if tiene[4]: uv2 = datos[Mesh.ARRAY_TEX_UV2].duplicate()

	## Un punto nuevo dentro del triángulo a, b, e (q = cuánto de cada uno).
	func punto(a: int, b: int, e: int, q: Vector3) -> int:
		v.append(v[a] * q.x + v[b] * q.y + v[e] * q.z)
		if tiene[0]: n.append((n[a] * q.x + n[b] * q.y + n[e] * q.z).normalized())
		if tiene[1]:
			for k in 3:
				t.append(t[a * 4 + k] * q.x + t[b * 4 + k] * q.y + t[e * 4 + k] * q.z)
			t.append(t[a * 4 + 3])
		if tiene[2]: c.append(c[a] * q.x + c[b] * q.y + c[e] * q.z)
		if tiene[3]: uv.append(uv[a] * q.x + uv[b] * q.y + uv[e] * q.z)
		if tiene[4]: uv2.append(uv2[a] * q.x + uv2[b] * q.y + uv2[e] * q.z)
		return v.size() - 1

	func listas() -> Array:
		# solo los puntos que se usan
		var nuevo := PackedInt32Array()
		nuevo.resize(v.size())
		nuevo.fill(-1)
		var r := []
		r.resize(Mesh.ARRAY_MAX)
		var v2 := PackedVector3Array()
		var n2 := PackedVector3Array()
		var t2 := PackedFloat32Array()
		var c2 := PackedColorArray()
		var u2 := PackedVector2Array()
		var w2 := PackedVector2Array()
		var i2 := PackedInt32Array()
		i2.resize(i.size())
		for k in i.size():
			var a := i[k]
			if nuevo[a] < 0:
				nuevo[a] = v2.size()
				v2.append(v[a])
				if tiene[0]: n2.append(n[a])
				if tiene[1]:
					for j in 4: t2.append(t[a * 4 + j])
				if tiene[2]: c2.append(c[a])
				if tiene[3]: u2.append(uv[a])
				if tiene[4]: w2.append(uv2[a])
			i2[k] = nuevo[a]
		r[Mesh.ARRAY_VERTEX] = v2
		if tiene[0]: r[Mesh.ARRAY_NORMAL] = n2
		if tiene[1]: r[Mesh.ARRAY_TANGENT] = t2
		if tiene[2]: r[Mesh.ARRAY_COLOR] = c2
		if tiene[3]: r[Mesh.ARRAY_TEX_UV] = u2
		if tiene[4]: r[Mesh.ARRAY_TEX_UV2] = w2
		r[Mesh.ARRAY_INDEX] = i2
		return r


## Corta los datos de una malla ([[listas, material], ...]). "a_plano" lleva de la malla al plano del agujero.
## "pelar" = constructor (malla_casa) donde dejar el revoque saltado, en el espacio de la malla (o null).
## Devuelve null si el agujero no la toca.
static func cortar(datos: Array, a_plano: Transform3D, h: RefCounted, pelar: RefCounted = null) -> Variant:
	var r := []
	var tocada := false
	for s in datos:
		var material: Material = s[1]
		var nombre: String = material.resource_name if material != null else ""
		var con_borde: bool = pelar != null and h.borde.size() == 2 and (nombre in RECUBRE or nombre.begins_with("papel"))
		var nueva: Variant = _superficie(s[0], a_plano, h, pelar if con_borde else null)
		if nueva == null:
			r.append(s)
			continue
		tocada = true
		if (nueva as Array)[Mesh.ARRAY_INDEX].size() > 0:
			r.append([nueva, material])
	return r if tocada else null


## Lo dibujado en un constructor (malla_casa), como datos de malla.
static func listas(m: RefCounted) -> Array:
	var r := []
	for nombre: String in m.capas:
		var k = m.capas[nombre]
		if k.i.is_empty():
			continue
		var d := []
		d.resize(Mesh.ARRAY_MAX)
		d[Mesh.ARRAY_VERTEX] = k.v
		d[Mesh.ARRAY_NORMAL] = k.n
		d[Mesh.ARRAY_TANGENT] = k.t
		d[Mesh.ARRAY_COLOR] = k.c
		d[Mesh.ARRAY_TEX_UV] = k.uv
		d[Mesh.ARRAY_INDEX] = k.i
		r.append([d, Mat.mat(nombre)])
	return r


## Junta las superficies del mismo material (cada una se dibuja aparte: menos es más rápido).
static func juntar(datos: Array) -> Array:
	var r := []
	var sitio := {}
	for s: Array in datos:
		var clave := [s[1]]
		for k in Mesh.ARRAY_MAX:
			clave.append(s[0][k] != null and s[0][k].size() > 0)
		if not clave[1 + Mesh.ARRAY_INDEX]:
			r.append(s)
			continue
		if not sitio.has(clave):
			sitio[clave] = r.size()
			r.append(s)
			continue
		var a: Array = r[sitio[clave]][0].duplicate()  # (las listas se copian al cambiarlas)
		var base: int = a[Mesh.ARRAY_VERTEX].size()
		for k in Mesh.ARRAY_MAX:
			if clave[1 + k] and k != Mesh.ARRAY_INDEX:
				var l: Variant = a[k].duplicate()
				l.append_array(s[0][k])
				a[k] = l
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX].duplicate()
		for i: int in s[0][Mesh.ARRAY_INDEX]:
			ix.append(i + base)
		a[Mesh.ARRAY_INDEX] = ix
		r[sitio[clave]] = [a, s[1]]
	return r


static func _superficie(d: Array, a_plano: Transform3D, h: RefCounted, pelar: RefCounted) -> Variant:
	var vs: PackedVector3Array = d[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = d[Mesh.ARRAY_INDEX] if d[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	if ix.is_empty():
		ix = PackedInt32Array(range(vs.size()))
	var c: Rect2 = h.caja
	var f: float = h.fondo
	var g := c
	if pelar != null:
		for q in h.borde[1]:
			g = g.expand(q)
	var q := a_plano * vs  # todos los puntos, vistos desde el agujero
	var s: Salida = null
	var x0 := g.position.x
	var x1 := g.end.x
	var y0 := g.position.y
	var y1 := g.end.y
	var fuera := PackedInt32Array()
	for k in range(0, ix.size(), 3):
		var ia := ix[k]
		var ib := ix[k + 1]
		var ie := ix[k + 2]
		var a := q[ia]
		var b := q[ib]
		var e := q[ie]
		if (a.x <= x0 and b.x <= x0 and e.x <= x0) or (a.x >= x1 and b.x >= x1 and e.x >= x1) \
				or (a.y <= y0 and b.y <= y0 and e.y <= y0) or (a.y >= y1 and b.y >= y1 and e.y >= y1) \
				or (a.z <= -f and b.z <= -f and e.z <= -f) or (a.z >= f and b.z >= f and e.z >= f):
			fuera.append(ia)
			fuera.append(ib)
			fuera.append(ie)
			continue
		if s == null:
			s = Salida.new()
			s.empezar(d)
		_triangulo(s, ia, ib, ie, a, b, e, h, a_plano, pelar)
	if s == null:
		return null
	fuera.append_array(s.i)
	s.i = fuera
	return s.listas()


static func _triangulo(s: Salida, ia: int, ib: int, ie: int, a: Vector3, b: Vector3, e: Vector3, h: RefCounted, a_plano: Transform3D, pelar: RefCounted) -> void:
	var p := PackedVector3Array([a, b, e])
	var w := PackedVector3Array([Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)])
	var quedan := []
	var resto := [p, w]
	var c: Rect2 = h.caja
	for corte: Array in [[Vector3(0, 0, 1), h.fondo], [Vector3(0, 0, -1), h.fondo], [Vector3(0, 1, 0), c.end.y],
			[Vector3(0, -1, 0), -c.position.y], [Vector3(1, 0, 0), c.end.x], [Vector3(-1, 0, 0), -c.position.x]]:
		resto = _partir(resto, corte[0], corte[1], quedan)
		if resto.is_empty():
			break
	if not resto.is_empty():
		for t: Array in h.tajadas:
			var arriba := []
			var fila := _partir(resto, Vector3(0, 1, 0), t[1], arriba)
			if not fila.is_empty():
				var alto: float = t[1] - t[0]
				# lados: x = izquierda + (y - v0) * pendiente
				var pi: float = (t[3] - t[2]) / alto
				var pd: float = (t[5] - t[4]) / alto
				fila = _partir(fila, Vector3(-1, pi, 0), -(t[2] - t[0] * pi), quedan)
				if not fila.is_empty():
					_partir(fila, Vector3(1, -pd, 0), t[4] - t[0] * pd, quedan)
			if arriba.is_empty():
				resto = []
				break
			resto = arriba[0]
	for trozo: Array in quedan:
		var l := PackedInt32Array()
		for q: Vector3 in trozo[1]:
			if q.x > 0.99999: l.append(ia)
			elif q.y > 0.99999: l.append(ib)
			elif q.z > 0.99999: l.append(ie)
			else: l.append(s.punto(ia, ib, ie, q))
		for k in range(1, l.size() - 1):
			s.i.append(l[0])
			s.i.append(l[k])
			s.i.append(l[k + 1])
	if pelar == null or not s.tiene[0]:
		return
	var n := (a_plano.basis * s.n[ia]).normalized()
	if absf(n.z) < 0.9:
		return
	for trozo: Array in quedan:
		_pelar(trozo[0], signf(n.z), h, a_plano, pelar)


## Parte un polígono (puntos y pesos) por el plano n·x = d. Lo de fuera va a "quedan"; devuelve lo de dentro.
static func _partir(pol: Array, n: Vector3, d: float, quedan: Array) -> Array:
	var p: PackedVector3Array = pol[0]
	var w: PackedVector3Array = pol[1]
	var lados := PackedFloat32Array()
	var hay_dentro := false
	var hay_fuera := false
	for q in p:
		var k := n.dot(q) - d
		if absf(k) < 0.0002:
			k = 0.0
		lados.append(k)
		if k < 0.0: hay_dentro = true
		elif k > 0.0: hay_fuera = true
	if not hay_fuera:
		if hay_dentro:
			return pol
		# justo en el plano del corte: es de fuera (una cara pegada al agujero no se toca)
		quedan.append(pol)
		return []
	if not hay_dentro:
		quedan.append(pol)
		return []
	var dp := PackedVector3Array()
	var dw := PackedVector3Array()
	var fp := PackedVector3Array()
	var fw := PackedVector3Array()
	for i in p.size():
		var j := (i + 1) % p.size()
		var a := lados[i]
		var b := lados[j]
		if a <= 0.0:
			dp.append(p[i]); dw.append(w[i])
		if a >= 0.0:
			fp.append(p[i]); fw.append(w[i])
		if (a < 0.0 and b > 0.0) or (a > 0.0 and b < 0.0):
			var t := a / (a - b)
			var q := p[i].lerp(p[j], t)
			var r := w[i].lerp(w[j], t)
			dp.append(q); dw.append(r)
			fp.append(q); fw.append(r)
	if fp.size() >= 3:
		quedan.append([fp, fw])
	return [dp, dw] if dp.size() >= 3 else []


## El revoque que saltó: encima de lo que queda de la cara, un pelo por delante, se pinta lo de debajo.
static func _pelar(p: PackedVector3Array, lado: float, h: RefCounted, a_plano: Transform3D, pelar: RefCounted) -> void:
	var pl := PackedVector2Array()
	var z := 0.0
	for q in p:
		pl.append(Vector2(q.x, q.y))
		z += q.z / p.size()
	var vuelta := a_plano.affine_inverse()
	var capas := [[h.borde[1], "yeso", 0.004, Color(0.62, 0.59, 0.55)], [h.borde[0], DEBAJO[h.pared][1], 0.008, Color(0.72, 0.68, 0.66)]]
	for c: Array in capas:
		for parte: PackedVector2Array in Geometry2D.intersect_polygons(pl, c[0]):
			var tri := Geometry2D.triangulate_polygon(parte)
			if tri.is_empty():
				continue
			_plano(pelar, c[1], parte, tri, z + lado * c[2] * (1.0 + 0.14 * (h.capa % 6)), lado, vuelta, c[3])


## Un trozo plano paralelo a la pared, en el constructor "m". Las letras de la textura van en metros.
static func _plano(m: RefCounted, material: String, pts: PackedVector2Array, tri: PackedInt32Array, z: float, lado: float, vuelta: Transform3D, color: Color) -> void:
	var k = m.capa(material)
	var base: int = k.v.size()
	var n := (vuelta.basis * Vector3(0, 0, lado)).normalized()
	var u := (vuelta.basis * Vector3(1, 0, 0)).normalized()
	var metros := Mat.metros(material)
	for q in pts:
		k.v.append(vuelta * Vector3(q.x, q.y, z))
		k.n.append(n)
		k.t.append_array([u.x, u.y, u.z, lado])
		k.c.append(color)
		k.uv.append(Vector2(q.x, -q.y) / metros)
	for j in range(0, tri.size(), 3):
		var a := pts[tri[j]]
		var b := pts[tri[j + 1]]
		var c := pts[tri[j + 2]]
		var giro := (b - a).cross(c - a) * lado  # > 0 = contrario al reloj visto de frente (Godot dibuja al revés)
		k.i.append(base + tri[j])
		k.i.append(base + tri[j + (2 if giro > 0.0 else 1)])
		k.i.append(base + tri[j + (1 if giro > 0.0 else 2)])


## EL CANTO: el grueso de la pared a la vista. "cajas" = los trozos macizos de pared que tocaba el agujero,
## ya en su plano: [[mínimo, máximo]]. "vuelta" lleva del plano a donde se va a dibujar.
static func canto(m: RefCounted, h: RefCounted, cajas: Array, vuelta: Transform3D) -> void:
	var material: String = DEBAJO[h.pared][0]
	var rnd := RandomNumberGenerator.new()
	rnd.seed = h.semilla + 7
	var metros := Mat.metros(material)
	var c: PackedVector2Array = h.contorno
	var tonos := []
	for i in c.size():
		tonos.append(rnd.randf_range(0.55, 0.95))
	for caja: Array in cajas:
		var a: Vector3 = caja[0]
		var b: Vector3 = caja[1]
		var z0 := maxf(a.z, -h.fondo)
		var z1 := minf(b.z, h.fondo)
		if z1 - z0 < 0.02:
			continue
		var largo := 0.0
		for i in c.size():
			var p := c[i]
			var q := c[(i + 1) % c.size()]
			var tr := _recortar(p, q, Rect2(a.x, a.y, b.x - a.x, b.y - a.y))
			if tr.size() == 2 and tr[0].distance_to(tr[1]) > 0.004:
				var dir := (tr[1] - tr[0]).normalized()
				var nor := Vector2(-dir.y, dir.x)
				var tono: float = tonos[i]
				var col := Color(tono, tono * 0.97, tono * 0.94)
				var pts := [Vector3(tr[0].x, tr[0].y, z0), Vector3(tr[1].x, tr[1].y, z0), Vector3(tr[1].x, tr[1].y, z1), Vector3(tr[0].x, tr[0].y, z1)]
				var l0 := largo
				var l1 := largo + tr[0].distance_to(tr[1])
				var uvs := [Vector2(z0, -l0), Vector2(z0, -l1), Vector2(z1, -l1), Vector2(z1, -l0)]
				if absf(dir.x) > absf(dir.y):  # de plano (la cama de un ladrillo)
					uvs = [Vector2(tr[0].x, z0), Vector2(tr[1].x, z0), Vector2(tr[1].x, z1), Vector2(tr[0].x, z1)]
				var mundo_pts := []
				var letras := []
				for k in 4:
					mundo_pts.append(vuelta * pts[k])
					letras.append(uvs[k] / metros)
				m.cara(material, mundo_pts, (vuelta.basis * Vector3(nor.x, nor.y, 0)).normalized(), letras, [col])
				largo = l1
		# donde una pared que venía de lado queda cortada
		var rect := PackedVector2Array([Vector2(a.x, a.y), Vector2(b.x, a.y), Vector2(b.x, b.y), Vector2(a.x, b.y)])
		for lado: float in [1.0, -1.0]:
			if (lado > 0.0 and b.z > h.fondo + 0.01 and a.z < h.fondo) or (lado < 0.0 and a.z < -h.fondo - 0.01 and b.z > -h.fondo):
				for parte: PackedVector2Array in Geometry2D.intersect_polygons(rect, c):
					var tri := Geometry2D.triangulate_polygon(parte)
					if not tri.is_empty():
						_plano(m, material, parte, tri, lado * h.fondo, -lado, vuelta, Color(0.75, 0.72, 0.7))


## El trozo de p→q que cae dentro del rectángulo (vacío si nada). Pegado al borde de fuera no cuenta.
static func _recortar(p: Vector2, q: Vector2, r: Rect2) -> PackedVector2Array:
	var t0 := 0.0
	var t1 := 1.0
	var d := q - p
	for k in [[-d.x, p.x - r.position.x], [d.x, r.end.x - p.x], [-d.y, p.y - r.position.y], [d.y, r.end.y - p.y]]:
		if absf(k[0]) < 0.000001:
			if k[1] < 0.003:
				return PackedVector2Array()
			continue
		var t: float = k[1] / k[0]
		if k[0] < 0.0:
			t0 = maxf(t0, t)
		else:
			t1 = minf(t1, t)
	if t0 >= t1:
		return PackedVector2Array()
	return PackedVector2Array([p + d * t0, p + d * t1])


# ---------------------------------------------------------------- choques

## [mínimo, máximo] de una caja vista en el plano del agujero; vacío si no está a escuadra con él.
static func a_escuadra(t: Transform3D, tam: Vector3) -> Array:
	for k in 3:
		var e: Vector3 = t.basis[k].normalized().abs()
		if maxf(e.x, maxf(e.y, e.z)) < 0.9995:
			return []
	var m := (t.basis.x.abs() * tam.x + t.basis.y.abs() * tam.y + t.basis.z.abs() * tam.z) * 0.5
	return [t.origin - m, t.origin + m]


## Quita los bloques del agujero a unas cajas [[mín, máx]]. Devuelve las que quedan (las astillas se tiran).
static func restar(cajas: Array, bloques: Array) -> Array:
	var l := cajas
	for b: Array in bloques:
		var nuevas := []
		for c: Array in l:
			_restar_una(c[0], c[1], b[0], b[1], nuevas)
		l = nuevas
	return l


static func _restar_una(a: Vector3, b: Vector3, p: Vector3, q: Vector3, salida: Array) -> void:
	for k in 3:
		if p[k] >= b[k] - 0.001 or q[k] <= a[k] + 0.001:
			salida.append([a, b])
			return
	for k: int in [2, 1, 0]:
		if p[k] > a[k]:
			var t := b
			t[k] = p[k]
			_guardar(a, t, salida)
			a[k] = p[k]
		if q[k] < b[k]:
			var t := a
			t[k] = q[k]
			_guardar(t, b, salida)
			b[k] = q[k]


static func _guardar(a: Vector3, b: Vector3, salida: Array) -> void:
	var t := b - a
	if minf(t.x, minf(t.y, t.z)) >= 0.05:
		salida.append([a, b])


## Las caras de un choque de malla, sin las del agujero.
static func cortar_caras(caras: PackedVector3Array, a_plano: Transform3D, h: RefCounted) -> PackedVector3Array:
	var d := []
	d.resize(Mesh.ARRAY_MAX)
	d[Mesh.ARRAY_VERTEX] = caras
	var r: Variant = _superficie(d, a_plano, h, null)
	if r == null:
		return caras
	var n := PackedVector3Array()
	for i: int in r[Mesh.ARRAY_INDEX]:
		n.append(r[Mesh.ARRAY_VERTEX][i])
	return n
