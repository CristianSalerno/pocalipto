extends SceneTree
## Fotos de las calles y montañas nuevas (CA-01), todas en una sola corrida:
##   QUIETO_MAX=170 tools/capturas_luz/godot_quieto.sh --path . -s res://tools/caminos/fotos.gd -- CARPETA [cuáles,separadas,por,comas]
## HORA=22 las saca de noche. Con "_lejos" al final del nombre, la cámara va suelta y no la del juego.

const ESPERA := 16

var carpeta := "."
var pedidas: PackedStringArray = []
var lista := []  # [nombre, dónde (Vector2), hacia dónde mira la vía (Vector2)]
var camara: Camera3D
var n := 0
var turno := -1
var desde := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		carpeta = args[0]
	if args.size() > 1:
		pedidas = args[1].split(",")
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	_empezar.call_deferred()


## En diferido: Ajustes lee su archivo al arrancar, después de _initialize, y pisaría estos valores.
func _empezar() -> void:
	var a := root.get_node("Ajustes")
	a.mapa_aleatorio = OS.has_environment("POCALIPTO_SEMILLA")
	a.intro = false
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _process(_d: float) -> bool:
	var m = current_scene
	if m == null or m.get("jugador") == null:
		return false
	if m.precalentando():
		return false
	n += 1
	if n == 2:
		_preparar(m)
	if n < 40:  # (que se vaya el fundido de la pantalla de carga)
		return false
	m.hud.visible = false
	if turno < 0 or n - desde > ESPERA:
		if turno >= 0:
			root.get_texture().get_image().save_png(carpeta.path_join(lista[turno][0] + ".png"))
			print("foto ", lista[turno][0], " en ", lista[turno][1].round(), " ms ", Time.get_ticks_msec())
		turno += 1
		desde = n
		if turno >= lista.size():
			return true
		_ir(m, lista[turno])
	if camara.current:
		_encuadrar(m, lista[turno])
	return false


func _preparar(m: Node) -> void:
	m.reloj.minutos_por_segundo = 0.0
	m.reloj.minutos = float(OS.get_environment("HORA") if OS.has_environment("HORA") else "13") * 60.0
	m.clima.poner("despejado", 300)
	m.clima.fijo = true
	for grupo in ["supervivientes", "enemigos"]:
		for x in get_nodes_in_group(grupo):
			x.queue_free()
	for x in ["fabrica", "zona_vertedero", "zona_cisterna", "zona_crater", "lugar_gasolinera", "lugar_granja", "lugar_pueblo"]:
		m.vinetas_vistas.append(x)
	camara = Camera3D.new()
	camara.far = 1200.0
	root.add_child(camara)
	_elegir(m.mundo_grande)
	print("LISTA ", lista.map(func(l): return [l[0], l[1].round()]))


func _elegir(mg: Node) -> void:
	var red: RedCaminos = mg.red
	var mejor := {}
	for v in red.vias:
		var pts: PackedVector2Array = v.pts
		for i in range(2, pts.size() - 3):
			var p := pts[i]
			if p.length() > 3500.0:
				continue
			var u := (pts[i + 1] - p).normalized()
			var lado := Vector2(-u.y, u.x) * 14.0
			var a: float = mg.relieve.natural(p.x + lado.x, p.y + lado.y) - v.h[i]
			var b: float = mg.relieve.natural(p.x - lado.x, p.y - lado.y) - v.h[i]
			var curva := absf((p - pts[i - 2]).angle_to(pts[i + 2] - p))
			var notas := {}
			if v.tun[i]:
				if not v.tun[i - 1]:
					notas["boca"] = 1000.0 - p.length() * 0.01
				if v.tun[i - 1] and v.tun[i + 1] and v.tun[i - 2]:
					notas["dentro"] = v.n[i] - v.h[i]
			elif v.nivel <= 2:
				if a * b < 0.0:
					notas["risco"] = minf(absf(a), absf(b))
				notas["curva"] = curva * 10.0 + v.h[i] * 0.05
			elif v.nivel == 3:
				notas["tierra"] = curva * 4.0 + minf(v.h[i], 30.0) * 0.3
			else:
				notas["sendero"] = minf(v.h[i], 40.0) - curva * 4.0
			for k in notas:
				if not mejor.has(k) or notas[k] > mejor[k][0]:
					mejor[k] = [notas[k], p, u]
	for c in red.cruces:
		if c.nivel <= 3:
			var nota: float = -c.pos.length() - (0.0 if c.nivel <= 2 else 9000.0)
			if not mejor.has("cruce") or nota > mejor["cruce"][0]:
				mejor["cruce"] = [nota, c.pos, Vector2(0, 1)]
	for i in mg.pueblos.size():
		mejor["pueblo%d" % i] = [0, mg.pueblos[i].r.get_center(), Vector2(0, -1)]
	for que: String in ["parada", "puesto_verdura", "tienda", "bicis"]:  # la más cercana de cada una (ML-01)
		if not (pedidas.has(que) or pedidas.has(que + "_lejos")):
			continue
		for x in range(-24, 24):
			for y in range(-24, 24):
				var d: Dictionary = mg.ambiente.calcular(Vector2i(x, y))
				for t in d["pueblos"].get(que, []) + d.get(que, []):
					var o: Vector3 = t.origin if t is Transform3D else t[0]
					var hacia := Vector2(-t.basis.x.x, -t.basis.x.z) if t is Transform3D else Vector2(0, -1)
					if maxf(absf(o.x), absf(o.z)) > 150.0 and (not mejor.has(que) or o.length() < mejor[que][1].length()):
						mejor[que] = [0, Vector2(o.x, o.z), hacia]
	for q in mg.red_malla.semaforos:
		if not mejor.has("semaforo") or q[0].length() < mejor["semaforo"][1].length():
			mejor["semaforo"] = [0, q[0], Vector2(0, -1)]
	for c in mg.relieve.cerros:  # el cerro de un legendario: tiene que seguir en pie entre las calles nuevas
		var q: Vector2 = c["c"]
		print("CERRO ", q.round(), " alto ", mg.relieve.natural(q.x, q.y), " base ", c["base"], " vía a menos de 90 m: ", red.distancias(q.x + 90.0, q.y))
		if not mejor.has("cerro") or q.length() < mejor["cerro"][1].length():
			mejor["cerro"] = [0, q, Vector2(0, -1)]
	if mejor.has("dentro"):  # pegado a la pared de delante, donde la ladera más estorba a la cámara
		var u: Vector2 = mejor["dentro"][2]
		var sur := Vector2(-u.y, u.x) * (1.0 if u.x > 0.0 else -1.0)
		mejor["dentro_sur"] = [0, mejor["dentro"][1] + sur * 4.0, u]
	if mejor.has("boca"):  # el portal desde afuera, con el monte cerrado encima
		mejor["portal"] = [0, mejor["boca"][1] - mejor["boca"][2] * 14.0, mejor["boca"][2]]
	for k: String in mejor:
		for cola: String in ["", "_lejos"]:
			if pedidas.is_empty() or pedidas.has(k + cola):
				lista.append([k + cola, mejor[k][1], mejor[k][2]])


func _ir(m: Node, l: Array) -> void:
	var mg = m.mundo_grande
	m.jugador.global_position = Vector3(l[1].x, 0.0, l[1].y)
	m.jugador.global_position.y = mg.relieve.pisable(l[1].x, l[1].y)
	m.jugador.mirando = 0.0
	m.zoom = 1.6
	mg.crear_todo_ya()
	if l[0].ends_with("_lejos"):
		camara.make_current()
	else:
		m.camara.make_current()


func _encuadrar(m: Node, l: Array) -> void:
	var p: Vector3 = m.jugador.global_position
	var u := Vector3(l[2].x, 0, l[2].y)
	var lejos: float = 9.0 if l[0].begins_with("dentro") else 34.0
	var alto: float = 2.6 if l[0].begins_with("dentro") else 17.0
	if l[0].begins_with("pueblo"):  # el pueblo entero, desde el aire
		camara.look_at_from_position(p + Vector3(0, 105, 75), p + Vector3(0, 0, 6))
		return
	if l[0].begins_with("cerro"):
		camara.look_at_from_position(p + Vector3(60, 25, 190), p - Vector3(0, 18, 0))
		return
	var ojo := p - u * lejos + u.cross(Vector3.UP) * (0.0 if l[0].begins_with("dentro") else 14.0)
	ojo.y = maxf(p.y, 0.0 if lejos < 10.0 else m.mundo_grande.relieve.altura(ojo.x, ojo.z)) + alto
	camara.look_at_from_position(ojo, p + Vector3.UP * 1.5)
