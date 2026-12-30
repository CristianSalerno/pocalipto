extends SceneTree
## LETREROS: foto de cada cartel con texto y aviso de los que se salen de su tabla (sin cargar el mundo).
## Uso: godot --path . -s tools/pruebas_casas/letreros.gd -- carpeta

const ANCHO_TABLA := {"portal": 2.98, "portico": 7.6}  # tabla de cada modelo (el porche no tiene: va en la pared)

var fallos := 0
var raiz: Node3D
var cam: Camera3D
var fotos: Array[Image] = []


func _initialize() -> void:
	await process_frame
	raiz = Node3D.new()
	root.add_child(raiz)
	root.size = Vector2i(480, 270)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-35, 25, 0)
	raiz.add_child(sol)
	var w := WorldEnvironment.new()
	w.environment = Environment.new()
	w.environment.background_mode = Environment.BG_COLOR
	w.environment.background_color = Color("#6f7a80")
	w.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	w.environment.ambient_light_color = Color.WHITE
	w.environment.ambient_light_energy = 0.6
	raiz.add_child(w)
	cam = Camera3D.new()
	cam.fov = 30
	raiz.add_child(cam)
	await _edificios()
	await _planta()
	await _aldeas()
	await _campamentos()
	await _sueltos()
	var cols := 4
	var hoja := Image.create(480 * cols, 270 * ceili(fotos.size() / float(cols)), false, Image.FORMAT_RGB8)
	for i in fotos.size():
		hoja.blit_rect(fotos[i], Rect2i(0, 0, 480, 270), Vector2i(i % cols * 480, i / cols * 270))
	hoja.save_png(OS.get_cmdline_user_args()[0] + "/letreros.png")
	print("FIN  %d carteles, %d textos se salen" % [fotos.size(), fallos])
	quit(1 if fallos else 0)


func _edificios() -> void:
	var Mat = load("res://scripts/3d/casas/materiales_casa.gd")
	var Obra = load("res://scripts/3d/casas/obra_casa.gd")
	var vistos := {}
	for ruta in ["casas", "tiendas", "lugares"]:
		var cm: Dictionary = load("res://datos/plantas_%s.gd" % ruta).get_script_constant_map()
		for nom in cm:
			if not cm[nom] is Dictionary:
				continue
			for id in cm[nom]:
				if not cm[nom][id] is Dictionary or not cm[nom][id].has("rotulo") or vistos.has(id):
					continue
				vistos[id] = true
				var e: Node3D = load("res://scripts/3d/casas/edificio.gd").new()
				e.obra = Obra.pedir(id, 1)
				var z: Array = e.obra.planta["piezas"][0]
				e.techo = Node3D.new()
				var pieza := MeshInstance3D.new()
				pieza.mesh = Mat.pieza(z[0])
				pieza.position = Vector3(z[1], z[2], z[3] + Obra.GRUESO / 2)  # igual que obra_casa.gd
				e.techo.add_child(pieza)
				raiz.add_child(e.techo)  # solo el cartel: el edificio no entra al árbol
				e._rotulo()
				var y := 5.6 if z[0] == "portico" else (2.6 if z[0] == "porche" else 2.95)
				await _foto(id, e.techo, Vector3(z[1] - (2.2 if z[0] == "porche" else 0.0), y, z[3] + 1.4), 17.0 if z[0] == "portico" else 7.0, ANCHO_TABLA.get(z[0], 99.0))
				e.techo.free()
				e.free()


func _planta() -> void:
	var R = load("res://scripts/3d/planta/recinto.gd")
	var r = R.new()
	for q in [["СТОП", ""], ["ВНИМАНИЕ", ""], ["МАШИННЫЙ ЗАЛ", ""], ["РЕАКТОР", ""], ["АЭС →", "POWER PLANT NORTHWEST\nROAD CLOSED"]]:
		var n := Node3D.new()
		raiz.add_child(n)
		r.letrero(n, Vector3.ZERO, 0, q[0], q[1])
		await _foto(q[0], n, Vector3.ZERO, 3.2, 1.9)
		n.free()
	r.free()


## Fachadas de Fort Mullet (tablero de Blender + cartel pintado) y Villa Consigna entera, edificio por edificio.
func _aldeas() -> void:
	var Mat = load("res://scripts/3d/casas/materiales_casa.gd")
	var R = load("res://scripts/3d/rotulos.gd")
	for p in R.EN_PIEZA:
		var n := MeshInstance3D.new()
		n.mesh = Mat.pieza(p)
		raiz.add_child(n)
		R.poner(n, R.EN_PIEZA[p][0], R.EN_PIEZA[p][1], 0.0, 0.0, 0.004)
		await _foto(p, n, R.EN_PIEZA[p][1], 4.5 if p == "fm_letrero_rhonda" else 17.0, 99.0)
		n.free()
	for p in ["fm_letrero_radio", "fm_neon_bertha", "fm_neon_low", "fm_neon_queues", "fm_cartel_mullet", "fm_cartel_tostadora", "fm_pasillo_1", "fm_mapa_hilos"]:
		var n := MeshInstance3D.new()
		n.mesh = Mat.pieza(p)
		raiz.add_child(n)
		var a: AABB = n.mesh.get_aabb()
		await _foto(p, n, a.get_center(), maxf(a.size.x, a.size.y * 1.8) * 1.25 + 0.4, 99.0)
		n.free()
	var aldea = load("res://scripts/3d/aldea_3d.gd").new()
	var n := Node3D.new()
	raiz.add_child(n)
	n.add_child(aldea)
	aldea.set_process(false)
	aldea.set_physics_process(false)
	for s in [0.0, 180.0]:
		aldea._cartel(Vector3.ZERO, deg_to_rad(s), "FORT MULLET")
		await _foto("fort", n, Vector3(0, 3.4, 0), 9.0, 4.6)
		for h in aldea.get_children():
			h.free()
	var C = load("res://scripts/3d/aldeas/piezas_consigna.gd")
	for q in [["_porton", 5.0, 17.0, 0.0], ["_porton", 5.0, 17.0, 180.0], ["_cafe", 3.6, 16.0, 0.0], ["_casa", 3.6, 16.0, 0.0], ["_tienda", 3.0, 16.0, 0.0], ["_taller", 3.6, 16.0, 0.0], ["_nodo", 3.4, 16.0, 0.0]]:
		var r := Node3D.new()
		n.add_child(r)
		C.call(q[0], aldea, r)
		r.rotation_degrees.y = q[3]
		await _foto(q[0], r, Vector3(0, q[1], 4.0), q[2], 99.0)
		r.free()
	for t in ["HANDS OFF\nTHE PARTY", "FEWER BULLETS\nMORE GLITTER"]:
		var r := Node3D.new()
		n.add_child(r)
		C._pancarta(aldea, r, t, Color.WHITE)
		await _foto(t, r, Vector3(0, 1.8, 0), 4.0, 99.0)
		r.free()
	n.free()


func _campamentos() -> void:
	for g in load("res://datos/grupos_rivales.gd").get_script_constant_map().values():
		if not g is Array:
			continue
		for d in g:
			if not d is Dictionary or not d.has("panuelo"):
				continue
			var t = load("res://scripts/3d/territorio_3d.gd").new()
			t.datos = d
			raiz.add_child(t)
			t.set_process(false)
			t.set_physics_process(false)
			t._cartel(Vector3.ZERO, PI / 2.0)
			await _foto(d["nombre"], t, Vector3(0, 1.45, 0), 2.6, 1.4)  # lo que mide la tabla
			t.free()


## Piscina y zona radiactiva.
func _sueltos() -> void:
	for s in [0.0, 1.0]:
		var p = load("res://scripts/3d/hogar/piscina.gd").new()
		p.suerte = s
		var n := Node3D.new()
		raiz.add_child(n)
		p._letrero(n)
		var l: Node3D = p.get_child(0)
		p.remove_child(l)
		l.transform = Transform3D(Basis(), Vector3(0, 0, 0.014))
		n.add_child(l)
		var tabla := MeshInstance3D.new()  # misma medida que la del modelo
		tabla.mesh = BoxMesh.new()
		tabla.mesh.size = Vector3(0.98, 0.62, 0.018)
		n.add_child(tabla)
		await _foto("piscina", n, Vector3.ZERO, 2.4, 0.98)
		n.free()
		p.free()
	var z = load("res://scripts/3d/zona_radiactiva.gd").new()
	z._cartel(Vector3.ZERO)
	var c := Node3D.new()
	raiz.add_child(c)
	for h in z.get_children():
		z.remove_child(h)
		c.add_child(h)
	await _foto("radiactiva", c, Vector3(0, 1.1, 0), 4.0, 1.0)
	c.free()
	z.free()


func _foto(nombre: String, de: Node3D, centro: Vector3, lejos: float, ancho: float) -> void:
	cam.position = centro + Vector3(0, 0, lejos)
	for i in 3:
		await process_frame
	for l: Label3D in de.find_children("*", "Label3D", true, false):
		var a := l.get_aabb().size.x
		if a > ancho:
			fallos += 1
			print("SE SALE  %s: «%s» mide %.2f y la tabla %.2f" % [nombre, l.text.replace("\n", " / "), a, ancho])
	for m: MeshInstance3D in de.find_children("Rotulo*", "MeshInstance3D", true, false):
		if m.mesh.get_aabb().size.x > ancho + 0.001:
			fallos += 1
			print("SE SALE  %s: el cartel «%s» mide %.2f y la tabla %.2f" % [nombre, m.get_meta("rotulo"), m.mesh.get_aabb().size.x, ancho])
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.resize(480, 270)
	fotos.append(im)
