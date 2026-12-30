extends SceneTree
## Busca dónde están las lámparas de cada vehículo (mirando el dibujo .glb) y escribe datos/opticas.gd. Se corre
## a mano cuando cambia un modelo: así el juego no tiene que recorrer miles de puntos al cargar. Uso:
## godot --headless --path . -s res://tools/vehiculos_opticas.gd

const TIPOS := {14: "faros", 15: "rojas", 16: "giros", 17: "blancas"}  # número de material → nombre


func _initialize() -> void:
	var D = load("res://datos/vehiculos.gd")
	var txt := "extends RefCounted\n## Dónde están las lámparas de cada vehículo: [x, y, z, medio ancho, medio alto]. LO ESCRIBE\n## tools/vehiculos_opticas.gd: no tocar a mano.\n\nconst LISTA := {\n"
	for clave in D.LISTA:
		var raiz: Node = load(D.CARPETA + clave + ".glb").instantiate()
		var puntos := {}
		_juntar(raiz, Transform3D.IDENTITY, puntos)
		raiz.free()
		txt += "\t\"%s\": {" % clave
		for t in TIPOS:
			var grupos := _agrupar(puntos.get(t, PackedVector3Array()))
			var l: Array = []
			for g: AABB in grupos:
				var c := g.get_center()
				l.append("[%.3f, %.3f, %.3f, %.3f, %.3f]" % [c.x, c.y, c.z, g.size.x * 0.5, g.size.y * 0.5])
			txt += "\"%s\": [%s], " % [TIPOS[t], ", ".join(l)]
		txt = txt.trim_suffix(", ") + "},\n"
		print(clave)
	txt += "}\n\n\nstatic func de(clave: String) -> Dictionary:\n\treturn LISTA.get(clave, {\"faros\": [], \"rojas\": [], \"giros\": [], \"blancas\": []})\n"
	var f := FileAccess.open("res://datos/opticas.gd", FileAccess.WRITE)
	f.store_string(txt)
	f.close()
	quit()


func _juntar(n: Node, donde: Transform3D, puntos: Dictionary) -> void:
	for h in n.get_children():
		if not h is Node3D:
			continue
		var t: Transform3D = donde * h.transform
		if h is MeshInstance3D:
			for s in h.mesh.get_surface_count():
				var m = h.mesh.surface_get_material(s)
				if m and String(m.resource_name).ends_with("vidrio"):
					continue
				var a: Array = h.mesh.surface_get_arrays(s)
				var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var uv = a[Mesh.ARRAY_TEX_UV]
				if uv == null:
					continue
				for i in v.size():
					var id := int(uv[i].x * 64.0)
					if TIPOS.has(id):
						if not puntos.has(id):
							puntos[id] = PackedVector3Array()
						puntos[id].append(t * v[i])
		_juntar(h, t, puntos)


## Junta en una misma lámpara los puntos que están a menos de 3 cm de la caja de los otros.
func _agrupar(p: PackedVector3Array) -> Array:
	var cajas: Array = []
	for q in p:
		var nueva := AABB(q, Vector3.ZERO)
		var i := cajas.size() - 1
		while i >= 0:
			if cajas[i].grow(0.03).intersects(nueva.grow(0.001)) or cajas[i].grow(0.03).has_point(q):
				nueva = nueva.merge(cajas[i])
				cajas.remove_at(i)
			i -= 1
		cajas.append(nueva)
	# las que casi se tocan son la misma lámpara; las muy chicas son ranuras o letras, y no brillan
	var cambio := true
	while cambio:
		cambio = false
		for i in cajas.size():
			for j in range(cajas.size() - 1, i, -1):
				if cajas[i].grow(0.04).intersects(cajas[j]):
					cajas[i] = cajas[i].merge(cajas[j])
					cajas.remove_at(j)
					cambio = true
	cajas = cajas.filter(func(c: AABB) -> bool: return maxf(c.size.x, c.size.z) > 0.02 and c.size.y > 0.02)
	cajas.sort_custom(func(a: AABB, b: AABB) -> bool: return a.size.length() > b.size.length())
	return cajas.slice(0, 8)
