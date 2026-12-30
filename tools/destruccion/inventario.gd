extends SceneTree
## Cuenta de qué están hechos los edificios que NO son del módulo casas (cuerpos, formas y grosor de sus paredes).
func _initialize() -> void:
	await process_frame
	var a = load("res://tools/pruebas_casas/ayuda.gd").new()
	await a.cargar(self)
	var fam := {}
	var pila: Array = [a.m]
	while not pila.is_empty():
		var n: Node = pila.pop_back()
		if n is Node3D and "rotura" in n and "obra" in n:
			continue
		for h in n.get_children():
			pila.append(h)
		if not n is StaticBody3D:
			continue
		var quien := ""
		var x: Node = n
		while x and x != a.m:
			if x.get_script():
				quien = String(x.get_script().resource_path).get_file()
				break
			x = x.get_parent()
		if quien == "":
			x = n
			while x.get_parent() != a.m and x.get_parent():
				x = x.get_parent()
			quien = "(mundo)" + String(x.name).rstrip("0123456789@")
		if not fam.has(quien):
			fam[quien] = {"cuerpos": 0, "pared": 0, "bloque": 0, "bajo": 0, "malla": 0, "otra": 0, "mallas": 0, "girada": 0, "capa": {}, "ej": ""}
		var f: Dictionary = fam[quien]
		f["cuerpos"] += 1
		f["capa"][n.collision_layer] = true
		for c in n.get_children():
			if c is MeshInstance3D:
				f["mallas"] += 1
			if not c is CollisionShape3D:
				continue
			if c.shape is BoxShape3D:
				var t: Vector3 = c.shape.size * c.global_basis.get_scale()
				var h := minf(t.x, t.z)
				if t.y < 1.5:
					f["bajo"] += 1
				elif h <= 0.65 and maxf(t.x, t.z) > 0.7:
					f["pared"] += 1
					if f["ej"] == "":
						f["ej"] = "%s %s" % [n.global_position.round(), t.snapped(Vector3.ONE * 0.01)]
					var e: Vector3 = c.global_basis.x.normalized().abs()
					if maxf(e.x, e.z) < 0.9995:
						f["girada"] += 1
				else:
					f["bloque"] += 1
					if quien in ["barrio_casas.gd", "mundo_grande.gd", "(mundo)StaticBody3D", "lugar_3d.gd", "puerto.gd", "fabrica_3d.gd", "recinto.gd"] and f["bloque"] % 23 == 1:
						print("BLO %s %s %s en %s" % [quien, t.snapped(Vector3.ONE * 0.1), c.global_position.round(), a.m.get_path_to(n)])
			elif c.shape is ConcavePolygonShape3D:
				f["malla"] += 1
				if f["malla"] % 14 == 1:
					var caras: PackedVector3Array = c.shape.get_faces()
					var ab := AABB(caras[0], Vector3.ZERO)
					for q in caras: ab = ab.expand(q)
					print("MAL_ %s %s %s caras %d en %s" % [quien, ab.size.snapped(Vector3.ONE * 0.1), n.global_position.round(), caras.size() / 3, a.m.get_path_to(n)])
			else:
				f["otra"] += 1
	var l := fam.keys()
	l.sort_custom(func(p, q): return fam[p]["pared"] > fam[q]["pared"])
	for k in l:
		var f: Dictionary = fam[k]
		if f["pared"] + f["bloque"] + f["malla"] > 0:
			print("INV %-26s cuerpos %4d pared %4d gir %4d bloque %4d bajo %4d malla %3d otra %3d mallas %5d capas %s ej %s" % [k, f["cuerpos"], f["pared"], f["girada"], f["bloque"], f["bajo"], f["malla"], f["otra"], f["mallas"], f["capa"].keys(), f["ej"]])
	OS.kill(OS.get_process_id())
