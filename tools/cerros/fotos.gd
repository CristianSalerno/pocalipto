extends SceneTree
## FOTOS DE LOS CERROS, todas en una sola carga del juego:
##   tools/capturas_luz/godot_quieto.sh --path . --fixed-fps 30 --resolution 1280x720 -s res://tools/cerros/fotos.gd -- CARPETA CERRO [noche] foto foto...
## Fotos con cámara suelta: lejos, letras, cima, calle, boca, via, sala, santuario. Con la cámara del juego: a_pie, a_calle, a_cima, a_mina, a_sala

const DEJAR := 26  # fotogramas en cada sitio antes de la foto
var n := 0
var k := 0
var t := 0
var lista: Array = []
var carpeta := ""
var cual := 0
var hora := 12.0
var m: Node = null
var cam: Camera3D
var sitio := Vector3.ZERO
var ocupado := false


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	carpeta = a[0]
	cual = int(a[1])
	lista = Array(a.slice(2))
	if "noche" in lista:
		lista.erase("noche")
		hora = 23.0
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.calidad_alta = true
	ajustes.hora_inicio = int(hora)
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _process(_d: float) -> bool:
	m = current_scene
	if m == null or m.get("jugador") == null:
		return false
	n += 1
	if n == 2:
		m.reloj.minutos_por_segundo = 0.0
		m.reloj.minutos = hora * 60.0
		m.clima.poner("despejado", 300)
		m.vinetas_vistas.append_array(["fabrica", "zona_vertedero", "zona_cisterna", "zona_crater", "lugar_gasolinera", "lugar_granja", "lugar_pueblo"])
		cam = Camera3D.new()
		cam.fov = 60
		cam.far = 900
		m.add_child(cam)
	if n < 3 or ocupado:
		return false
	for g in ["enemigos", "supervivientes"]:
		for x in get_nodes_in_group(g):
			x.queue_free()
	m.hud.visible = false
	if m.get("tutorial") and m.tutorial:
		m.tutorial.visible = false
	var cs = m.modulo("cerros")
	var c = cs.lista[cual]
	if k >= lista.size():
		quit()
		return false
	t += 1
	if t == 1:
		_poner(c, lista[k])
	m.jugador.global_position = sitio
	m.jugador.velocity = Vector3.ZERO
	if not cam.current:
		m._colocar_camara(10.0)
	if t == 2:
		m.mundo_grande.crear_todo_ya()
	var lista_ya: bool = cs._nodos[cual].mina != null and root.get_node("Reparto").get("pendientes") in [0, null]
	if t >= (150 if k == 0 else (110 if lista[k] == "boca" else DEJAR)) and (lista_ya or t > 600):
		ocupado = true
		RenderingServer.frame_post_draw.connect(_guardar, CONNECT_ONE_SHOT)
	return false


func _guardar() -> void:
	DirAccess.make_dir_recursive_absolute(carpeta)
	var r := "%s/c%d_%s%s.png" % [carpeta, cual, lista[k], "_noche" if hora > 20 else ""]
	root.get_texture().get_image().save_png(r)
	print("foto ", r, " con ", t, " fotogramas; draw calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	k += 1
	t = 0
	ocupado = false


func _w(c, p: Vector2, h: float) -> Vector3:
	var w: Vector2 = c.a_mundo(p)
	return Vector3(w.x, h, w.y)


func _suelo(c, p: Vector2) -> float:
	var w: Vector2 = c.a_mundo(p)
	return root.get_node("MundoVivo").altura(Vector3(w.x, 500, w.y))


func _cueva(c, q: Vector2, h: float) -> Vector3:
	var w: Vector2 = c.de_cueva(q)
	return Vector3(w.x, c.piso_cueva(q) + h, w.y)


func _poner(c, que: String) -> void:
	var suelta := not que.begins_with("a_")
	cam.current = suelta
	m.modulo("cerros")._nodos[cual].ver_lejos = suelta
	if not suelta:
		m.camara.current = true
	m.zoom = 1.0
	var ojo := Vector3.ZERO
	var mira := Vector3.ZERO
	var R: float = c.radio
	var medio: int = c.camino.size() / 2
	match que:
		"lejos":
			ojo = _w(c, Vector2(R * 0.5, R + 70), 24)
			mira = _w(c, Vector2.ZERO, c.alto * 0.55)
			sitio = _w(c, Vector2(R * 0.5, R + 60), 0)
		"silueta":
			ojo = _w(c, Vector2(60, R + 380), 14)
			mira = _w(c, Vector2.ZERO, c.alto * 0.6)
			sitio = _w(c, Vector2(60, R + 370), 0)
		"letras":
			ojo = _w(c, Vector2(18, R * 0.72), _suelo(c, Vector2(18, R * 0.72)) + 5)
			mira = _w(c, Vector2(0, 10), c.alto + 4)
			sitio = _w(c, Vector2(40, R * 0.72), 0)
		"cima":
			ojo = _w(c, Vector2(40, 52), c.alto + 24)
			mira = _w(c, Vector2(0, -4), c.alto + 5)
			sitio = _w(c, Vector2(4, 4), c.alto)
		"detras":
			ojo = _w(c, Vector2(-34, -44), c.alto + 18)
			mira = _w(c, Vector2(0, 0), c.alto + 5)
			sitio = _w(c, Vector2(4, 4), c.alto)
		"calle":
			ojo = _w(c, Vector2(R * 0.35, R * 0.98), c.alto * 0.9)
			mira = _w(c, Vector2(0, R * 0.35), c.alto * 0.45)
			sitio = _w(c, c.camino[medio], _suelo(c, c.camino[medio]))
		"boca":
			ojo = _cueva(c, Vector2(-17, 6), 4.5)
			mira = _cueva(c, Vector2(0, 0), 3.5)
			sitio = _cueva(c, Vector2(-12, 5), 0)
		"via":
			ojo = _cueva(c, c.pasillos[1][0].lerp(c.pasillos[1][1], 0.3), 1.8)
			mira = _cueva(c, c.pasillos[1][1], 1.3)
			sitio = ojo - Vector3(0, 1.8, 0)
		"sala":
			var s: Vector2 = c.salas[2][0]
			var h: Vector2 = (c.pasillos[7][0] - s).normalized()
			ojo = _cueva(c, s + h * 9.0, 2.4)
			mira = _cueva(c, s - h * 6.0, 2.4)
			sitio = _cueva(c, s + h * 10.0, 0)
		"santuario":
			var s: Vector2 = c.salas[-1][0]
			var h: Vector2 = (c.pasillos[-1][0] - s).normalized()
			ojo = _cueva(c, s + h * 5.5, 2.2)
			mira = _cueva(c, s - h * 2.0, 1.6)
			sitio = _cueva(c, s + h * 6.0, 0)
		"a_pie":
			sitio = Vector3(c.pie.x, 0, c.pie.y)
		"a_calle":
			sitio = _w(c, c.camino[medio], 0)
		"a_llano":
			sitio = _w(c, c.llanos[1].p, 0)
		"a_cima":
			sitio = _w(c, Vector2(6, 6), 0)
		"a_boca":
			sitio = _cueva(c, Vector2(-5, 0), 0)
		"a_mina":
			sitio = _cueva(c, c.pasillos[1][1], 0)
		"a_sala":
			sitio = _cueva(c, c.salas[2][0] + Vector2(3, 0), 0)
	if que in ["a_pie", "a_calle", "a_llano", "a_cima"]:
		sitio.y = root.get_node("MundoVivo").altura(Vector3(sitio.x, 500, sitio.z))
	if suelta:
		cam.look_at_from_position(ojo, mira)
