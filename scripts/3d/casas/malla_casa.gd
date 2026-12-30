extends RefCounted
## CONSTRUCTOR DE MALLAS: junta caras, cajas y piezas de Blender por material y devuelve UNA malla con una
## superficie por material (fundir = menos cosas que dibujar). Lo usa obra_casa.gd.

const Hilos := preload("res://scripts/hilos.gd")
const Mat = preload("res://scripts/3d/casas/materiales_casa.gd")

class Capa:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedFloat32Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var i := PackedInt32Array()

var capas := {}  # material -> Capa

static var _llave := Mutex.new()


## Los datos de una malla, en memoria: [[puntos, material], ...]. Pedírselos a la malla es leerlos de la
## tarjeta gráfica, y eso la para unos 10 ms (hecho desde un hilo también: el tirón le cae al dibujo).
## Se leen UNA vez, al cargar (Mat.pieza), y quedan guardados en la propia malla: se van con ella.
## El candado NO se tiene mientras se lee: leer espera al hilo principal, y si este quiere el candado se cuelga todo.
static func copia(m: Mesh) -> Array:
	_llave.lock()
	var lista: Array = m.get_meta(&"copia", [])
	_llave.unlock()
	if not lista.is_empty():
		return lista
	var c := []
	for s in m.get_surface_count():
		c.append([m.surface_get_arrays(s), m.surface_get_material(s)])
	_llave.lock()
	lista = m.get_meta(&"copia", [])  # (otro hilo la pudo leer a la vez: vale la primera)
	if lista.is_empty():
		m.set_meta(&"copia", c)
		lista = c
	_llave.unlock()
	return lista


func capa(material: String) -> Capa:
	if not capas.has(material):
		capas[material] = Capa.new()
	return capas[material]


## Cara de 3 o 4 puntos (en orden alrededor) que mira hacia "normal".
func cara(material: String, p: Array, normal: Vector3, uvs: Array, colores: Array) -> void:
	var k := capa(material)
	var base := k.v.size()
	var e1: Vector3 = p[1] - p[0]
	var e2: Vector3 = p[2] - p[0]
	var u1: Vector2 = uvs[1] - uvs[0]
	var u2: Vector2 = uvs[2] - uvs[0]
	var det := u1.x * u2.y - u2.x * u1.y
	var tan := Vector3.RIGHT
	var w := 1.0
	if absf(det) > 0.0000001:
		tan = ((e1 * u2.y - e2 * u1.y) / det).normalized()
		var bit := (e2 * u1.x - e1 * u2.x) / det
		w = 1.0 if normal.cross(tan).dot(-bit) > 0.0 else -1.0
	for j in p.size():
		k.v.append(p[j])
		k.n.append(normal)
		k.c.append(colores[j] if colores.size() > 1 else colores[0])
		k.uv.append(uvs[j])
		k.t.append_array([tan.x, tan.y, tan.z, w])
	var frente := e1.cross(e2).dot(normal) < 0.0
	for j in range(1, p.size() - 1):
		if frente:
			k.i.append_array([base, base + j, base + j + 1])
		else:
			k.i.append_array([base, base + j + 1, base + j])


## Cara plana con la textura a escala del mundo.
func plana(material: String, p: Array, normal: Vector3, colores: Array) -> void:
	var m := Mat.metros(material)
	var uvs := []
	var a := normal.abs()
	for q: Vector3 in p:
		if a.y > 0.8:
			uvs.append(Vector2(q.x, q.z) / m)
		elif a.x > a.z:
			uvs.append(Vector2(q.z, -q.y) / m)
		else:
			uvs.append(Vector2(q.x, -q.y) / m)
	cara(material, p, normal, uvs, colores)


## Caja (sin cara de abajo si suelo = true).
func caja(material: String, centro: Vector3, tam: Vector3, color: Color, suelo := false, giro := Basis.IDENTITY) -> void:
	var h := tam / 2.0
	var m := Mat.metros(material)
	var largo := 0 if tam.x >= tam.y and tam.x >= tam.z else (1 if tam.y >= tam.z else 2)
	for eje in 3:
		var a := (eje + 1) % 3
		var b := (eje + 2) % 3
		for s in [-1.0, 1.0]:
			if suelo and eje == 1 and s < 0.0:
				continue
			var n := Vector3.ZERO
			n[eje] = s
			var pts := []
			var uvs := []
			for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				var p := Vector3.ZERO
				p[eje] = s * h[eje]
				p[a] = q[0] * h[a]
				p[b] = q[1] * h[b]
				pts.append(centro + giro * p)
				var g := p + centro
				# la veta corre a lo largo de la caja
				if material == "madera":
					var otro := a if b == largo else b
					uvs.append(Vector2(g[otro], g[largo] if eje != largo else g[a]) / m)
				elif eje == 1:
					uvs.append(Vector2(g.x, g.z) / m)
				else:
					uvs.append(Vector2(g.z if eje == 0 else g.x, -g.y) / m)
			cara(material, pts, giro * n, uvs, [color])


## Añade una malla ya hecha (pieza de Blender). "tinte" multiplica el color de los materiales de pintura.
func malla(m: Mesh, t: Transform3D, tinte := Color.WHITE) -> void:
	if m == null:
		return
	var bn := t.basis.inverse().transposed()
	var reves := t.basis.determinant() < 0.0
	for s in copia(m):
		var d: Array = s[0]
		var material: Material = s[1]
		var nombre: String = material.resource_name if material != null else "liso"
		if material == Mat.vidrio():
			nombre = "vidrio"
		var k := capa(nombre)
		var base := k.v.size()
		var vs: PackedVector3Array = d[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = d[Mesh.ARRAY_NORMAL]
		var cs: PackedColorArray = d[Mesh.ARRAY_COLOR] if d[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		var us: PackedVector2Array = d[Mesh.ARRAY_TEX_UV] if d[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		var ts: PackedFloat32Array = d[Mesh.ARRAY_TANGENT] if d[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
		var tin := tinte if nombre in ["pintura", "tabla"] else Color.WHITE
		for j in vs.size():
			k.v.append(t * vs[j])
			k.n.append((bn * ns[j]).normalized())
			k.c.append(cs[j] * tin if j < cs.size() else tin)
			k.uv.append(us[j] if j < us.size() else Vector2.ZERO)
			if ts.size() == vs.size() * 4:
				var q := (t.basis * Vector3(ts[j * 4], ts[j * 4 + 1], ts[j * 4 + 2])).normalized()
				k.t.append_array([q.x, q.y, q.z, ts[j * 4 + 3]])
			else:
				k.t.append_array([1.0, 0.0, 0.0, 1.0])
		var ix: PackedInt32Array = d[Mesh.ARRAY_INDEX]
		for j in range(0, ix.size(), 3):
			k.i.append(base + ix[j])
			k.i.append(base + ix[j + (2 if reves else 1)])
			k.i.append(base + ix[j + (1 if reves else 2)])


## Añade otro constructor entero, tal cual (sin leer nada de la tarjeta gráfica: rapidísimo).
func sumar(otro: RefCounted) -> void:
	for nombre in otro.capas:
		var o: Capa = otro.capas[nombre]
		var k := capa(nombre)
		var base := k.v.size()
		k.v.append_array(o.v)
		k.n.append_array(o.n)
		k.t.append_array(o.t)
		k.c.append_array(o.c)
		k.uv.append_array(o.uv)
		var ini := k.i.size()
		k.i.append_array(o.i)
		if base > 0:
			for j in range(ini, k.i.size()):
				k.i[j] += base


func vacia() -> bool:
	return capas.is_empty()


## con_copia: guarda también los datos en memoria (para mallas que luego se meten dentro de otra).
func hacer(con_copia := false) -> ArrayMesh:
	var m := ArrayMesh.new()
	var datos := []
	for nombre in capas:
		var k: Capa = capas[nombre]
		if k.v.is_empty():
			continue
		var d := []
		d.resize(Mesh.ARRAY_MAX)
		d[Mesh.ARRAY_VERTEX] = k.v
		d[Mesh.ARRAY_NORMAL] = k.n
		d[Mesh.ARRAY_TANGENT] = k.t
		d[Mesh.ARRAY_COLOR] = k.c
		d[Mesh.ARRAY_TEX_UV] = k.uv
		d[Mesh.ARRAY_INDEX] = k.i
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)
		m.surface_set_material(m.get_surface_count() - 1, Mat.mat(nombre))
		datos.append([d, Mat.mat(nombre)])
	if con_copia:
		m.set_meta(&"copia", datos)
	if m.get_surface_count() > 1:
		_preparar_sombra(m)
	return m


# ---------------------------------------------------------------- la sombra, en una pieza (interruptor "sombra_unida")

## Para la sombra da igual el material: la malla entera se dibuja de una vez en lugar de una vez por
## material. Se deja en el meta "sombra" de la malla; la usa edificio.gd (_dibujo).
func _preparar_sombra(m: ArrayMesh) -> void:
	var listas := [[], []]  # normales / de dos caras
	for nombre in capas:
		if nombre in ["vidrio", "vidrio_roto"] or capas[nombre].v.is_empty():
			continue  # el cristal no hace sombra
		listas[1 if nombre == "hierba" else 0].append([capas[nombre].v, capas[nombre].i])
	var s := ArrayMesh.new()
	m.set_meta("sombra", s)
	if OS.get_thread_caller_id() != OS.get_main_thread_id():
		_poner_sombra(s, _unir(listas))
		return
	# En mitad de la partida, en otro hilo: juntar los números de un piso entero sería un tirón
	var tarea := [-1]
	tarea[0] = WorkerThreadPool.add_task(_unir_aparte.bind(s, listas, tarea), false, "sombra de casa")


static func _unir_aparte(s: ArrayMesh, listas: Array, tarea: Array) -> void:
	_sombra_lista.call_deferred(s, _unir(listas), tarea)


static func _sombra_lista(s: ArrayMesh, unidas: Array, tarea: Array) -> void:
	Hilos.esperar(tarea[0])
	_poner_sombra(s, unidas)


static func _unir(listas: Array) -> Array:
	var r := []
	for l: Array in listas:
		var v := PackedVector3Array()
		var i := PackedInt32Array()
		for par: Array in l:
			var base := v.size()
			var ini := i.size()
			v.append_array(par[0])
			i.append_array(par[1])
			if base > 0:
				for j in range(ini, i.size()):
					i[j] += base
		r.append([v, i])
	return r


static func _poner_sombra(s: ArrayMesh, unidas: Array) -> void:
	for k in 2:
		if unidas[k][0].is_empty():
			continue
		var d := []
		d.resize(Mesh.ARRAY_MAX)
		d[Mesh.ARRAY_VERTEX] = unidas[k][0]
		d[Mesh.ARRAY_INDEX] = unidas[k][1]
		s.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)
		s.surface_set_material(s.get_surface_count() - 1, Mat.mat("hierba" if k == 1 else "liso"))
