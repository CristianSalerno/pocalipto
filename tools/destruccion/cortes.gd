extends SceneTree
## El cortador, sin mundo: áreas, choques y que lo cortado y el canto casen. Sale con 1 si algo falla.
const Hoyo = preload("res://scripts/3d/destruccion/hoyo.gd")
const Cortador = preload("res://scripts/3d/destruccion/cortador.gd")
const Malla = preload("res://scripts/3d/casas/malla_casa.gd")
var fallos := 0


func _initialize() -> void:
	for pared in Hoyo.PAREDES:
		for semilla in 6:
			var h = Hoyo.de({"p": Vector3(0.3, 1.2, 0), "n": Vector3.BACK, "r": 1.2, "s": semilla, "m": pared, "y0": 0.0, "y1": 2.8, "f": 0.3})
			var m = Malla.new()
			m.caja("revoque", Vector3(0, 1.5, 0), Vector3(6, 3, 0.24), Color.WHITE)
			var malla = m.hacer(true)
			var datos = malla.get_meta(&"copia")
			var antes := area(datos, "revoque")
			var a_plano := Transform3D(h.marco, h.p).affine_inverse()
			var pelar = Malla.new()
			var r = Cortador.cortar(datos, a_plano, h, pelar)
			var esperado := antes - 2.0 * poligono(h.contorno)
			mirar("área %s %d" % [pared, semilla], absf(area(r, "revoque") - esperado) < 0.02)
			var borde = Malla.new()
			Cortador.canto(borde, h, [[a_plano * Vector3(-3, 0, -0.12), a_plano * Vector3(3, 3, 0.12)]], Transform3D(h.marco, h.p))
			mirar("canto %s %d" % [pared, semilla], absf(area_capas(borde) - largo(h.contorno) * 0.24) < 0.01)
			mirar("pelado %s %d" % [pared, semilla], area_capas(pelar) > 0.3)
			var otra = Cortador.cortar(r, a_plano, h)
			mirar("cortar dos veces no cambia %s" % pared, otra == null or absf(area(otra, "revoque") - area(r, "revoque")) < 0.01)
			var cajas: Array = Cortador.restar([[a_plano * Vector3(-3, 0, -0.12), a_plano * Vector3(3, 3, 0.12)]], h.bloques())
			var vol := 0.0
			for c in cajas:
				var t: Vector3 = c[1] - c[0]
				vol += t.x * t.y * t.z
			mirar("choque %s %d" % [pared, semilla], absf(vol / 0.24 - (18.0 - poligono(h.contorno))) < 0.35)
			mirar("caras al derecho %s" % pared, al_derecho(r) and capas_al_derecho(borde) and capas_al_derecho(pelar))
	print("FALLOS ", fallos)
	quit(1 if fallos else 0)


func mirar(que: String, bien: bool) -> void:
	if not bien:
		fallos += 1
		print("MAL  ", que)


func area(datos: Array, nombre: String) -> float:
	var a := 0.0
	for s in datos:
		if s[1].resource_name == nombre:
			a += _area(s[0][0], s[0][Mesh.ARRAY_INDEX])
	return a


func area_capas(m) -> float:
	var a := 0.0
	for k in m.capas.values():
		a += _area(k.v, k.i)
	return a


func _area(v, ix) -> float:
	var a := 0.0
	for i in range(0, ix.size(), 3):
		a += (v[ix[i + 1]] - v[ix[i]]).cross(v[ix[i + 2]] - v[ix[i]]).length() * 0.5
	return a


func al_derecho(datos: Array) -> bool:
	return datos.all(func(s): return _bien(s[0][0], s[0][1], s[0][Mesh.ARRAY_INDEX]))


func capas_al_derecho(m) -> bool:
	return m.capas.values().all(func(k): return _bien(k.v, k.n, k.i))


func _bien(v, n, ix) -> bool:
	for i in range(0, ix.size(), 3):
		var c: Vector3 = (v[ix[i + 1]] - v[ix[i]]).cross(v[ix[i + 2]] - v[ix[i]])
		if c.length() > 0.0001 and c.dot(n[ix[i]]) > 0.0:
			return false
	return true


func poligono(c: PackedVector2Array) -> float:
	var a := 0.0
	for i in c.size():
		a += c[i].cross(c[(i + 1) % c.size()])
	return a * 0.5


func largo(c: PackedVector2Array) -> float:
	var a := 0.0
	for i in c.size():
		a += c[i].distance_to(c[(i + 1) % c.size()])
	return a
