extends SceneTree
## TIRA DE FOTOS de alguien subiendo a un vehículo y bajando, para ver la animación cuadro a cuadro.
##   QUIETO_MAX=200 tools/capturas_luz/godot_quieto.sh --path . --fixed-fps 60 --resolution 640x480 \
##       -s res://tools/pruebas_fisica/secuencia_subir.gd -- carpeta [modelo] [lado: -1 izquierda, 1 derecha] [fp | lado | frente]
## Con "lado" o "frente", el coche se ve transparente y la cámara va pegada, para ver el cuerpo dentro.
## Deja carpeta/subir_<modelo>.png y bajar_<modelo>.png, y escribe los saltos de la cadera y de la cabeza.
const CADA := 5  # fotogramas entre foto y foto
const COLUMNAS := 6

var a
var m: Node3D


func _initialize() -> void:
	await process_frame
	a = load("res://tools/pruebas_casas/ayuda.gd").new()
	await a.cargar(self)
	m = a.m
	var arg := OS.get_cmdline_user_args()
	var modelo: String = arg[1] if arg.size() > 1 else ""
	var lado := float(arg[2]) if arg.size() > 2 else -1.0
	for e in get_nodes_in_group("enemigos"):
		e.queue_free()
	m.clima.poner("despejado", 600.0)
	var coche: Node3D = null
	for v in get_nodes_in_group("vehiculos"):
		if modelo == "" or v.modelo == modelo:
			coche = v
			break
	if coche == null:
		print("no hay ", modelo, ": ", get_nodes_in_group("vehiculos").map(func(v): return v.modelo))
		quit(1)
		return
	coche.averia = ""
	var fp: bool = arg.size() > 3 and arg[3] == "fp"
	if fp:
		m.primera_persona = true
	var j = m.jugador
	# A un claro del campo, lejos de paredes
	var claro: Vector3 = a.claro()
	j.global_position = claro + Vector3(6, 0, 0)
	await a.cuadros(90)
	for t in get_nodes_in_group("arboles"):
		if t.global_position.distance_to(claro) < 12.0:
			t.queue_free()
	coche.global_position = claro
	coche.rotation = Vector3.ZERO
	coche.velocidad = 0.0
	for capa in root.find_children("*", "CanvasLayer", true, false):
		capa.visible = false
	j.global_position = coche.global_transform * Vector3(lado * (coche.medio_ancho + 1.3), 0, 1.2)
	await a.cuadros(60)
	var c := Camera3D.new()
	if not fp:
		m.add_child(c)
		c.fov = 42.0
		c.global_position = coche.global_transform * Vector3(lado * 4.6, 2.0, -2.6)
		c.look_at(coche.global_transform * Vector3(lado * 0.5, 0.85, 0.0))
		if arg.size() > 3:
			c.fov = 34.0
			var s: Vector3 = coche.sitio(1).origin
			var ojo := Vector3(-3.6, 1.3, s.z) if arg[3] == "lado" else Vector3(s.x - 0.4, 1.4, s.z - 4.2)
			c.global_position = coche.global_transform * ojo
			c.look_at(coche.global_transform * Vector3(s.x - 0.45, 0.85, s.z))
			for g in coche.find_children("*", "GeometryInstance3D", true, false):
				g.transparency = 0.72
			for g in m.find_children("*", "MultiMeshInstance3D", true, false):
				g.visible = false
		c.make_current()
	var nombre: String = coche.modelo + ("_" + arg[3] if arg.size() > 3 else "")
	m.subir_bajar.subir_al_coche(coche)
	await tira(arg[0] + "/subir_" + nombre + ".png", j, coche)
	await a.cuadros(30)
	m.subir_bajar.pedir_bajar(coche)
	await tira(arg[0] + "/bajar_" + nombre + ".png", j, coche)
	print("FIN dentro=", m.coche_actual != null)
	quit()


func tira(archivo: String, j: Node3D, coche: Node3D) -> void:
	var fotos: Array[Image] = []
	var cab: Node3D = j.cabeza
	var antes: Vector3 = coche.to_local(cab.global_position)
	var peor := 0.0
	var n := 0
	var quietos := 0
	while n < 260 and quietos < 20:
		await RenderingServer.frame_post_draw
		if n % CADA == 0:
			var f := root.get_texture().get_image()
			f.resize(320, 240, Image.INTERPOLATE_BILINEAR)
			f.convert(Image.FORMAT_RGB8)
			fotos.append(f)
		var ya: Vector3 = coche.to_local(cab.global_position)
		var salto := ya.distance_to(antes)
		if salto > 0.09:
			print("  salto cabeza %.2f m en el fotograma %d (foto %d)  %s -> %s" % [salto, n, n / CADA, antes, ya])
		peor = maxf(peor, salto)
		antes = ya
		n += 1
		quietos = quietos + 1 if not m.subir_bajar.ocupado else 0
	var filas := ceili(float(fotos.size()) / COLUMNAS)
	var t := Image.create(320 * COLUMNAS, 240 * filas, false, Image.FORMAT_RGB8)
	for i in fotos.size():
		t.blit_rect(fotos[i], Rect2i(0, 0, 320, 240), Vector2i(i % COLUMNAS * 320, i / COLUMNAS * 240))
	t.save_png(archivo)
	print(archivo.get_file(), " fotogramas=", n, " salto mayor de la cabeza=%.3f m" % peor)
