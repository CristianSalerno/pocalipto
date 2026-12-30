extends SceneTree
## ÓRDENES DE DIBUJO, CONTADAS (MS-25 y MS-16). No mide fps: cuenta, con el juego en pausa y la misma
## semilla, cuántas órdenes van al dibujo visible, a la sombra del sol o la luna y a la interfaz, y a
## quién pertenecen (esconde cada grupo y mira cuánto baja). Sirve aunque la máquina esté ocupada.
##   POCALIPTO_SEMILLA=4242 APAGAR=... tools/capturas_luz/godot_quieto.sh --path . \
##     -s res://tools/rendimiento/ordenes.gd -- noche salida.json casa,calle
## PAR=clave,... : en cada sitio, con el juego quieto, apaga y prende esa mejora, cuenta las dos veces y (con
## FOTOS) saca la foto de cada una y otra repetida (_ctrl) para saber cuánto cambia la imagen sola.
## Variables: DETALLE=1 (reparte por grupos) · FOTOS=carpeta (una foto de cada sitio) · HUD=0 (sin interfaz)

const SITIOS := {
	"casa": [Vector3.ZERO, 1.0],
	"calle": [Vector3(-10, 0, 8), 1.6],
	"otra_casa": [Vector3(14, 0, -10), 1.0],
	"cerca": [Vector3(0, 0, 6), 0.55],
	"bicis": [Vector3.ZERO, 1.0],  # junto al sitio con más bicis del barrio
	"koljos": [Vector3.ZERO, 1.0],
}

var hora := "noche"
var salida := "ordenes.json"
var sitios: PackedStringArray = ["casa", "calle", "otra_casa", "bicis"]
var mundo: Node = null
var datos := {}
var _empezado := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		hora = args[0]
	if args.size() > 1:
		salida = args[1]
	if args.size() > 2:
		sitios = args[2].split(",")
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.pantalla_completa = false
	ajustes.calidad_alta = not OS.get_environment("CALIDAD") in ["baja", "muy_baja"]
	ajustes.muy_baja = OS.get_environment("CALIDAD") == "muy_baja"  # CALIDAD=baja mide el modo para PC lentas
	ajustes.semilla_pruebas = int(OS.get_environment("POCALIPTO_SEMILLA")) if OS.get_environment("POCALIPTO_SEMILLA") != "" else 4242
	ajustes.hora_inicio = 23 if hora == "noche" else 13
	for clave in OS.get_environment("APAGAR").split(",", false):
		if not ajustes.ahorro.has(clave):
			push_error("APAGAR: no existe " + clave)
		ajustes.ahorro[clave] = false
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _process(_delta: float) -> bool:
	mundo = current_scene
	if _empezado or mundo == null or mundo.get("jugador") == null:
		return false
	if mundo.has_method("precalentando") and mundo.precalentando():
		return false
	_empezado = true
	_todo()
	return false


func _todo() -> void:
	var m = mundo
	m.reloj.minutos_por_segundo = 0.0
	m.reloj.minutos = (23.0 if hora == "noche" else 13.0) * 60.0
	m.clima.poner("despejado", 300)
	for e in get_nodes_in_group("enemigos"):
		e.queue_free()
	var j: Node3D = m.jugador
	j.collision_mask = 0
	j.collision_layer = 0
	var con_hud := OS.get_environment("HUD") != "0"
	for s in sitios:
		paused = false
		var p: Vector3 = m.refugio + SITIOS[s][0]
		if s == "bicis":
			p = _mejor_bicis()
		elif s == "koljos":
			p = _koljos()
		p.y = root.get_node("MundoVivo").altura(p)
		j.global_position = p
		m.zoom = SITIOS[s][1]
		await create_timer(12.0 if s == "koljos" else 6.0).timeout
		if s == "koljos":
			seed(7)
		for e in get_nodes_in_group("enemigos"):
			e.queue_free()
		for c in root.find_children("*", "CanvasLayer", true, false):
			if not con_hud and c != m.get("depuracion"):
				c.visible = false
		await create_timer(0.5).timeout
		var proceso := 0.0
		var fisica := 0.0
		for i in 60:
			await process_frame
			proceso += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0 / 60.0
			fisica += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0 / 60.0
		paused = true
		var base := await _contar()
		base["proceso_ms"] = snappedf(proceso, 0.01)
		base["fisica_ms"] = snappedf(fisica, 0.01)
		base["nodos"] = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		base["bicis_a_40m"] = get_nodes_in_group("bicis").filter(func(b): return b.global_position.distance_to(p) < 40.0).size()
		base["animales_a_60m"] = get_nodes_in_group("animales").filter(func(b): return b.global_position.distance_to(p) < 60.0).size()
		base["sitio"] = str(p)
		var fotos := OS.get_environment("FOTOS")
		if fotos != "":
			DirAccess.make_dir_recursive_absolute(fotos)
			root.get_texture().get_image().save_png("%s/%s_%s.png" % [fotos, s, hora])
		if OS.get_environment("DETALLE") != "":
			base["detalle"] = await _detalle(base, p)
		for clave in OS.get_environment("PAR").split(",", false):
			base["par_" + clave] = await _par(clave, s)
		datos[s] = base
		print("ORDENES ", s, " ", hora, " ", JSON.stringify(base, "  "))
	var f := FileAccess.open(salida, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(datos, "  "))
	quit()


func _par(clave: String, sitio: String) -> Dictionary:
	var ajustes = root.get_node("Ajustes")
	var fotos := OS.get_environment("FOTOS")
	var vivos: Array = []
	for n in root.find_children("*", "Node", true, false):
		if n.get_script() and n.get_script().resource_path.get_file() in ["sombra_junta.gd", "minimapa_papel.gd", "cinturon.gd", "bici_junta.gd", "reparto.gd"]:
			vivos.append([n, n.process_mode])
			n.process_mode = Node.PROCESS_MODE_ALWAYS
	var r := {}
	for paso in [["no", false], ["si", true], ["ctrl", true]]:
		for c in clave.split("+"):  # ("a+b+c": varias a la vez)
			ajustes.ahorro[c] = paso[1]
		var hasta := Time.get_ticks_msec() + (1000 if paso[0] == "ctrl" else 4000)
		while Time.get_ticks_msec() < hasta:
			await process_frame
		if paso[0] != "ctrl":
			r[paso[0]] = await _contar()
		if fotos != "":
			root.get_texture().get_image().save_png("%s/%s_%s_%s_%s.png" % [fotos, clave, sitio, hora, paso[0]])
	for v in vivos:
		if is_instance_valid(v[0]):
			v[0].process_mode = v[1]
	return r


func _contar() -> Dictionary:
	for i in 4:
		await process_frame
	var vp := root.get_viewport_rid()
	var r := {}
	var tipos := {"visible": RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, "sombra": RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, "interfaz": RenderingServer.VIEWPORT_RENDER_INFO_TYPE_CANVAS}
	for t in tipos:
		r[t] = RenderingServer.viewport_get_render_info(vp, tipos[t], RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
	r["triangulos_sombra"] = RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
	r["total"] = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	return r


## Cuánto baja al esconder cada grupo: [visible, sombra, interfaz, piezas]
func _detalle(base: Dictionary, cerca: Vector3) -> Array:
	var grupos := {}
	for g in root.find_children("*", "GeometryInstance3D", true, false):
		if not g.is_visible_in_tree() or (g.global_position.distance_to(cerca) > 120.0 and not g is MultiMeshInstance3D):
			continue
		var clave: String = _duenno(g)
		if not grupos.has(clave):
			grupos[clave] = []
		grupos[clave].append(g)
	for c in root.find_children("*", "CanvasItem", true, false):
		if c.is_visible_in_tree() and c.get_viewport() == root:
			var n: Node = c
			while n and n.get_script() == null:
				n = n.get_parent()
			var clave: String = "UI " + ((n.get_script().resource_path.get_file() + ":" + str(n.name)) if n else "?")
			if not grupos.has(clave):
				grupos[clave] = []
			grupos[clave].append(c)
	var lista := []
	for clave in grupos:
		var antes := []
		for g in grupos[clave]:
			antes.append(g.visible)
			# (transparente y no escondido: esconder un padre escondería también a los hijos de otros)
			if g is CanvasItem:
				RenderingServer.canvas_item_set_visible(g.get_canvas_item(), false)
			else:
				RenderingServer.instance_set_visible(g.get_instance(), false)
		var r := await _contar()
		for g in grupos[clave]:
			if g is CanvasItem:
				RenderingServer.canvas_item_set_visible(g.get_canvas_item(), true)
			else:
				RenderingServer.instance_set_visible(g.get_instance(), true)
		var d := [base["visible"] - r["visible"], base["sombra"] - r["sombra"], base["interfaz"] - r["interfaz"], grupos[clave].size(), clave]
		if d[0] + d[1] + d[2] > 3:
			lista.append(d)
	lista.sort_custom(func(a, b): return a[0] + a[1] + a[2] > b[0] + b[1] + b[2])
	return lista.map(func(d): return "vis %d · sombra %d · ui %d · piezas %d · %s" % d)


func _duenno(g: Node) -> String:
	var n: Node = g
	while n and n.get_script() == null:
		n = n.get_parent()
	if n == mundo:
		var hijo: Node = g
		while hijo.get_parent() != mundo and hijo.get_parent() != null:
			hijo = hijo.get_parent()
		return "mundo/" + str(hijo.name).rstrip("0123456789").get_slice("@", 1 if str(hijo.name).begins_with("@") else 0) + " " + g.get_class()
	return (n.get_script().resource_path.get_file() if n else "?") + " " + g.get_class()


func _mejor_bicis() -> Vector3:
	var mejor: Vector3 = mundo.refugio
	var mejor_n := -1
	for b in get_nodes_in_group("bicis"):
		if b.global_position.distance_to(mundo.refugio) > 90.0:
			continue
		var n := 0
		for c in get_nodes_in_group("bicis"):
			if c.global_position.distance_to(b.global_position) < 15.0:
				n += 1
		if n > mejor_n:
			mejor_n = n
			mejor = b.global_position + Vector3(1.5, 0, 1.5)
	return mejor


func _koljos() -> Vector3:
	for n in root.find_children("*", "Node3D", true, false):
		if n.get_script() and n.get_script().resource_path.ends_with("koljos.gd"):
			return n.global_position + Vector3(0, 0, 14)
	var an = mundo.modulos.lista.get("animales") if mundo.modulos.get("lista") is Dictionary else null
	print("koljos: no hay nodo, módulo: ", an)
	return mundo.refugio
