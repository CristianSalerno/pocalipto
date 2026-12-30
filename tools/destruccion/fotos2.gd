extends SceneTree
## Más fotos de la destrucción (ventana invisible, sin foco ni ratón, nunca primera persona):
##   QUIETO_MAX=170 tools/capturas_luz/godot_quieto.sh --path . --fixed-fps 30 -s res://tools/destruccion/fotos2.gd -- CARPETA garage|fabrica|gasolinera|lugar|puerto|aldea|choque|armas [hora]
const Suelta := preload("res://tools/destruccion/suelta.gd")
var carpeta := "/tmp"
var cual := ""
var hora := 13.0
var a: RefCounted
var m: Node
var cam: Camera3D


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	carpeta = args[0]
	cual = args[1]
	if args.size() > 2:
		hora = float(args[2])
	if cual == "aldea":
		OS.set_environment("POCALIPTO_ALDEA", "todas")
	DirAccess.make_dir_recursive_absolute(carpeta)
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	_todo.call_deferred()


func _duenos(n: Node) -> String:
	var s := ""
	while n != null and n != root:
		s += str(n.name).to_lower() + " " + n.scene_file_path.to_lower() + " "
		if n.get_script():
			s += n.get_script().resource_path.to_lower() + " "
		n = n.get_parent()
	return s


func _foto(nombre: String) -> void:
	for x in root.find_children("*", "CanvasLayer", true, false):
		x.visible = false
	for x in get_nodes_in_group("arboles"):
		if x.global_position.distance_to(cam.global_position) < 22.0:
			x.visible = false
	cam.make_current()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [carpeta, cual, nombre])
	print("foto ", nombre)


func _cuadros(n: int) -> void:
	for i in n:
		await process_frame


func _mirar(desde: Vector3, a_donde: Vector3) -> void:
	cam.global_position = desde
	cam.look_at(a_donde)


## Cuántos metros libres hay desde la pared hacia ese lado (sin chocar con nada).
func _libre(p: Vector3, hacia: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(p + hacia * 0.6, p + hacia * 12.0, 5)
	var r: Dictionary = m.get_world_3d().direct_space_state.intersect_ray(q)
	return 12.0 if r.is_empty() else p.distance_to(r["position"])


func _todo() -> void:
	await process_frame
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.calidad_alta = true
	ajustes.hora_inicio = int(hora)
	a = load("res://tools/pruebas_casas/ayuda.gd").new()
	await a.cargar(self)
	m = a.m
	m.reloj.minutos_por_segundo = 0.0
	m.reloj.minutos = hora * 60.0
	m.clima.poner("despejado", 300)
	m.clima.fijo = true
	for g in ["enemigos", "supervivientes"]:
		for x in get_nodes_in_group(g):
			x.queue_free()
	cam = Camera3D.new()
	cam.fov = 58
	m.add_child(cam)
	var des: Node3D = m.modulo("destruccion")
	if cual == "armas":
		await _armas()
	else:
		var tipo := "garage" if cual == "choque" else cual
		var w := _pared(des, tipo)
		if w.is_empty():
			print("sin pared")
		else:
			await _romper(des, w)
	OS.kill(OS.get_process_id())


func _pared(des: Node3D, tipo: String) -> Array:
	var mejor: Array = []
	var nota := 0.0
	for b in m.find_children("*", "StaticBody3D", true, false):
		if not des.suelta.vale(b) or not _duenos(b).contains(Suelta.GUION[tipo]):
			continue
		for c: Array in des.suelta.enteras(b):
			var t: Vector3 = c[1]
			if t.y < 1.9 or minf(t.x, t.z) > 0.7 or maxf(t.x, t.z) < 2.5 or absf(c[0].basis.y.y) < 0.9:
				continue
			var n: Vector3 = (c[0].basis.z if t.x >= t.z else c[0].basis.x).normalized()
			var p: Vector3 = c[0].origin
			p.y += 1.4 - t.y / 2.0
			for s in [1.0, -1.0]:
				# el lado de afuera: mucho lugar delante y nada de techo encima
				var techo: Dictionary = m.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + n * s * 3.0, p + n * s * 3.0 + Vector3.UP * 12.0, 5))
				var x := _libre(p, n * s) + minf(maxf(t.x, t.z), 8.0) - (20.0 if not techo.is_empty() else 0.0)
				# (las casas de al lado todavía no están montadas: se miran por su planta)
				if a.casas.edificios.any(func(e): return range(2, 15).any(func(k): return AABB(Vector3(-2, -5, -2), Vector3(e.obra.ancho + 4, 20, e.obra.fondo + 4)).has_point(e.global_transform.affine_inverse() * (p + n * s * k + (n * s).cross(Vector3.UP) * (k * 0.5))))):
					continue
				if x > nota:
					nota = x
					mejor = [p, n * s, c, b]
	return mejor


func _romper(des: Node3D, w: Array) -> void:
	var c: Vector3 = w[0]
	var n: Vector3 = w[1]
	var lado := n.cross(Vector3.UP)
	var j: Node3D = m.jugador
	var pos := c + n * 11.0 - lado * 5.0
	pos.y = a.suelo(pos) + 0.1
	j.global_position = pos
	_mirar(c + n * 9.0 + lado * 5.0 + Vector3(0, 1.8, 0), c + Vector3(0, 0.3, 0))
	await _cuadros(260)
	print("pared ", c, " de ", des.material_pared(w[3], c), " en ", m.get_path_to(w[3]))
	if cual == "choque":
		var au: Node3D = m.crear_coche(c + n * 6.0, 0.0, Vector2i.ZERO, true, "rojo", "sedan", {"estado": "sano", "salud": 1.0, "faltan": [], "energia": 0.5, "roto": 0.0})
		var p := c + n * 6.0
		p.y = a.suelo(p) + 0.15
		au.global_transform = Transform3D(Basis.looking_at(-n, Vector3.UP), p)
		await _cuadros(20)
		await _foto("0_antes")
		au.conducido = true
		au.gas = 0.4
		var antes: int = des.suelta.golpes.size()
		var desde := -1
		for i in 160:
			if des.suelta.golpes.size() == antes:
				au.vel = -n * 14.0
			elif desde < 0:
				desde = i
			await physics_frame
			if desde >= 0 and i - desde in [2, 8, 20, 50, 100]:
				await _foto("1_choque_%03d" % (i - desde))
		print("golpes ", des.suelta.golpes.size() - antes)
		return
	await _foto("0_antes")
	var dd: Dictionary = des.explotar(c + n * 0.2, "cohete")
	var ed: Dictionary = {} if dd["sueltos"].is_empty() else des.suelta.edificio_del(dd["sueltos"][0])
	var van := 0
	for k in [2, 8, 30, 240]:
		await _cuadros(k - van)
		van = k + 1
		await _foto("1_cohete_%03d" % k)
	_mirar(c + n * 3.2 + lado * 1.2 + Vector3(0, 0.6, 0), c + Vector3(0, -0.2, 0))
	await _cuadros(4)
	await _foto("1_de_cerca")
	if ed.get("cae", false):
		var medio: Vector3 = ed["t"] * Vector3(ed["tam"].x / 2, 1.5, ed["tam"].z / 2)
		var r: float = maxf(ed["tam"].x, ed["tam"].z)
		_mirar(medio + n * (r * 0.8 + 11.0) + lado * (r * 0.4 + 5.0) + Vector3(0, 6.0, 0), medio)
		await _cuadros(20)
		des.derrumbar({"edificio": ed, "semilla": 77, "golpes": des.suelta.golpes_derrumbe(ed, 77)})
		van = 0
		for k in [12, 30, 70, 330]:
			await _cuadros(k - van)
			van = k + 1
			await _foto("2_derrumbe_%03d" % k)


func _armas() -> void:
	var j: Node3D = m.jugador
	# al descampado
	for r in [30, 45, 60, 80, 100]:
		var p: Vector3 = j.global_position + Vector3(0, 0, r)
		p.y = a.suelo(p) + 0.1
		if range(8).all(func(k): return _libre(p + Vector3.UP * 0.9, Vector3.RIGHT.rotated(Vector3.UP, k * TAU / 8)) > 5.0):
			j.global_position = p
			break
	await _cuadros(200)
	m.depuracion._kit_demolicion()
	print("kit: ", m.arsenal.en_mano, " cohetes ", m.mochila.cantidad("Rocket"))
	for clave in ["lanzacohetes", "dinamita", "granada", "carga", "maza", "hacha"]:
		m.mochila.contenido[m.arsenal._nombre_objeto(clave)] = 2
		m.arsenal.equipar(clave, true)
		await _cuadros(25)
		var frente := -Vector3(sin(j.mirando), 0, cos(j.mirando))
		_mirar(j.global_position + frente * 1.9 + frente.cross(Vector3.UP) * 1.1 + Vector3(0, 1.5, 0), j.global_position + Vector3(0, 1.0, 0))
		cam.fov = 50
		await _cuadros(3)
		await _foto(clave)
		_mirar(j.global_position - frente * 2.0 - frente.cross(Vector3.UP) * 1.2 + Vector3(0, 1.7, 0), j.global_position + Vector3(0, 1.0, 0))
		await _cuadros(3)
		await _foto(clave + "_atras")
