extends SceneTree
## Fotos de la destrucción (con ventana invisible, sin tocar el foco ni el ratón):
##   QUIETO_MAX=170 tools/capturas_luz/godot_quieto.sh --path . --fixed-fps 30 -s res://tools/destruccion/fotos.gd -- CARPETA [casa 0..4] [arriba|cerca] [hora]
## Saca: antes, el cohete a los 3, 8, 20, 60 cuadros, el agujero limpio, y el derrumbe.

var carpeta := "/tmp"
var cual := 0
var vista := "cerca"
var hora := 13.0
var a: RefCounted
var m: Node
var cam: Camera3D
var _t0 := Time.get_ticks_msec()


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	carpeta = args[0]
	if args.size() > 1:
		cual = int(args[1])
	if args.size() > 2:
		vista = args[2]
	if args.size() > 3:
		hora = float(args[3])
	DirAccess.make_dir_recursive_absolute(carpeta)
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	_todo.call_deferred()


## Fuera carteles y plantas grandes que tapan la cámara.
func _despejar() -> void:
	for x in root.find_children("*", "CanvasLayer", true, false):
		x.visible = false
	var foco: Vector3 = cam.global_position if cam else m.jugador.global_position
	for x in get_nodes_in_group("arboles"):
		if x.global_position.distance_to(foco) < 26.0:
			x.visible = false
	for x in m.find_children("*", "MultiMeshInstance3D", true, false):
		if x.name == "Escombros" or x.get_parent().name == "Escombros" or m.modulo("destruccion").is_ancestor_of(x) or x.multimesh == null or x.multimesh.mesh == null:
			continue
		if x.multimesh.mesh.get_aabb().size.y > 0.7:
			x.visible = false


func _foto(nombre: String) -> void:
	_despejar()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%d_%s_%s.png" % [carpeta, cual, vista, nombre])
	print("foto ", nombre, " a los ", (Time.get_ticks_msec() - _t0) / 1000.0, " s")


func _cuadros(n: int) -> void:
	for i in n:
		await process_frame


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
	var prueba = load("res://tools/destruccion/casa.gd")
	var e: Node3D = prueba.elegir(a, cual)
	await a.montar(e)
	var w: Array = prueba.pared(a, e)
	var c: Vector3 = e.global_transform * w[0]
	var n: Vector3 = e.global_basis * w[1]
	print("casa ", e.nombre, " pared ", c, " hacia ", n)
	var j: Node3D = m.jugador
	var lado := n.cross(Vector3.UP)
	var pos := c + n * 9.0 + lado * 2.0
	pos.y = a.suelo(pos)
	j.global_position = pos
	m.zoom = 0.85
	if vista == "cerca":
		cam = Camera3D.new()
		cam.fov = 58
		m.add_child(cam)
		cam.global_position = c + n * 9.5 + lado * 5.5 + Vector3(0, 2.2, 0)
		cam.look_at(c + Vector3(0, 0.7, 0))
		cam.make_current()
	await _cuadros(260)  # hasta que el terreno esté puesto
	if cam:
		cam.make_current()
	await _foto("0_antes")
	var d: Node = m.modulo("destruccion")
	d.explotar(c + n * 0.15, "cohete")
	var van := 0
	for k in [2, 6, 16, 45, 110, 240]:
		await _cuadros(k - van)
		van = k
		await _foto("1_cohete_%03d" % k)
		van += 1
	if cam:  # de lejos, para ver la casa entera caer
		cam.global_position = c + n * 21.0 + lado * 11.0 + Vector3(0, 7.5, 0)
		cam.look_at(e.global_transform * Vector3(e.obra.ancho / 2.0, 1.6, e.obra.fondo / 2.0))
	else:
		m.zoom = 1.2
	await _cuadros(40)
	d.derrumbar({"indice": e.indice, "piso": 0, "semilla": 77})
	van = 0
	for k in [8, 20, 36, 60, 110, 330]:
		await _cuadros(k - van)
		van = k
		await _foto("2_derrumbe_%03d" % k)
		van += 1
	OS.kill(OS.get_process_id())
