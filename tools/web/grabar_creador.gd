extends SceneTree
## VIDEO DEL CREADOR DE PERSONAJE para la página web: abre el editor de verdad y lo usa solo, con un puntero dibujado.
## Se corre con tools/capturas_luz/godot_quieto.sh (ventana invisible: no toma el foco ni el ratón):
##   -- lazo          el lazo corto (cuerpos, RANDOM y deshacer), sin letras
##   -- video         el paso a paso, con letras
##   -- mundo         el personaje del video, ya en la partida
## Los primeros CALENTAR fotogramas se recortan. No guarda nada: ni el personaje, ni los ajustes, ni los nombres usados.

const CALENTAR := 90
const LETRA := "res://assets/fuentes/Pocalipto-Cartilla.ttf"
const VIAJE := 0.42   # lo que tarda el puntero en llegar al botón

var Receta = null   # se carga en marcha: con preload se compilaría antes de que existan los autoloads
var modo := "lazo"
var carpeta := ""
var ojos: Array = []
var n := 0
var cosa = null
var m: Node = null
var j: Node = null
var pasos: Array = []      # [segundo, qué, ...]
var textos: Array = []     # [desde, hasta, grande, chico]
var hechos := 0
var azar := RandomNumberGenerator.new()
var vueltas := 0
var vuelta_t := 0.0
var giro_desde := -1.0
var giro_dura := 0.0
var giro_base := 0.0

var capa: CanvasLayer
var puntero: Polygon2D
var borde: Line2D
var aro: Line2D
var sale := Vector2(560, 560)
var toque := -9.0
var placa: PanelContainer
var grande: Label
var chico: Label


class Ultimo extends Node:
	var dueno
	func _ready() -> void:
		dueno.preparar()
	func _process(d: float) -> void:
		dueno.actuar(d)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	# El AVI sale siempre a 1280x720 (el tamaño del proyecto): para tener 1920x1080 de verdad se guardan los cuadros sueltos
	if args.size() > 2:
		carpeta = args[2]
		DirAccess.make_dir_recursive_absolute(carpeta)
		RenderingServer.frame_post_draw.connect(_guardar_cuadro)
	modo = args[0]
	seed(7)
	Receta = load("res://datos/personajes/receta.gd")
	azar.seed = int(args[1]) if args.size() > 1 else 11
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var u := Ultimo.new()
	u.dueno = self
	u.process_priority = 1000 if modo == "mundo" else -1000
	u.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child.call_deferred(u)


## Después de que Ajustes haya leído lo guardado (si no, lo pisa). Solo en memoria: nunca se llama a guardar()
func preparar() -> void:
	var a = root.get_node("Ajustes")
	a.mapa_aleatorio = false
	a.intro = false
	a.calidad_alta = true
	a.mostrar_fps = false
	a.hora_inicio = 17
	a.personaje = _final() if modo == "mundo" else Receta.inicial()
	if modo == "mundo":
		change_scene_to_file("res://escenas/mundo_3d.tscn")


## El personaje con el que termina el paso a paso (el mismo que sale después en la partida)
func _final() -> Dictionary:
	var r: Dictionary = Receta.inicial()
	for p in _guion_video():
		if p[1] == "op":
			if p[2] == "cuerpo" and r["cara"] == Receta.CARA_DE.get(r["cuerpo"]):
				r["cara"] = Receta.CARA_DE[p[3]]
			if p[2] == "color_pelo" and r["color_barba"] == r["color_pelo"]:
				r["color_barba"] = _valor(p)
			r[p[2]] = _valor(p)
	return r


func _guardar_cuadro() -> void:
	if n == CALENTAR:
		print("CUADRO de ", root.get_texture().get_size(), " ventana ", root.size)
	if n < CALENTAR:
		return
	var foto := root.get_texture().get_image()
	foto.save_jpg("%s/%05d.jpg" % [carpeta, n - CALENTAR], 0.94)


func actuar(d: float) -> void:
	n += 1
	var a = root.get_node("Ajustes")
	if a.get("_texto_fps"):
		a._texto_fps.visible = false
	if root.has_node("VersionVisible"):
		root.get_node("VersionVisible").visible = false
	var t := float(n - CALENTAR) / 30.0
	if modo == "mundo":
		_mundo(t)
		return
	if n == 2:
		cosa = Control.new()
		cosa.set_script(load("res://scripts/menus/editor_personaje.gd"))
		root.add_child(cosa)
		cosa._guardados.fill(null)   # nada de lo que haya guardado quien usa la compu
		for i in cosa.HUECOS:
			cosa._pintar_hueco(i)
		pasos = _guion_lazo() if modo == "lazo" else _guion_video()
		textos = [] if modo == "lazo" else _textos()
		_montar_capa()
	if n < 4:
		return
	_girar_ruleta(d)
	_dar_vuelta(t)
	while hechos < pasos.size() and t >= pasos[hechos][0]:
		var b := _blanco(pasos[hechos])
		if b:
			sale = b.get_global_rect().get_center() + Vector2(6, 8)
			toque = t
		_hacer(pasos[hechos], t)
		hechos += 1
	_mover_puntero(t)
	_poner_texto(t)


# ---------------------------------------------------------------- los guiones

func _guion_lazo() -> Array:
	return [
		[0.9, "op", "cuerpo", "flaco"], [1.9, "op", "cuerpo", "enano"], [2.9, "op", "cuerpo", "gorda"],
		[3.9, "op", "cuerpo", "flaca"], [4.9, "op", "cuerpo", "neutro"],
		[5.9, "azar"], [8.1, "deshacer"], [9.0, "op", "cuerpo", "gordo"], [9.5, "descanso"],
	]


func _guion_video() -> Array:
	return [
		# cuerpo y piel
		[3.2, "op", "cuerpo", "flaco"], [4.3, "op", "cuerpo", "enano"], [5.4, "op", "cuerpo", "gorda"],
		[6.5, "op", "cuerpo", "flaca"], [7.6, "op", "cuerpo", "neutro"], [8.7, "op", "cuerpo", "gordo"],
		[12.2, "fila", "piel"], [12.9, "op", "piel", "@5"], [13.6, "op", "piel", "@1"], [14.3, "op", "piel", "@3"],
		# cara
		[15.7, "pestana", 1], [16.6, "op", "cara", "caballo"], [17.5, "op", "cara", "frentudo"], [18.4, "op", "cara", "redonda"],
		[19.5, "pestana", 2], [20.4, "op", "nariz", "larga"], [21.2, "op", "nariz", "papa"],
		[22.0, "fila", "orejas"], [22.8, "op", "orejas", "voladoras"],
		# pelo y barba
		[24.2, "pestana", 3], [25.0, "op", "pelo", ""], [25.9, "op", "pelo", "melena"], [26.8, "op", "pelo", "costados"],
		[27.6, "fila", "color_pelo"], [28.3, "op", "color_pelo", "#a3342a"],
		[29.0, "fila", "barba"], [29.8, "op", "barba", "chiva"], [30.7, "op", "barba", "barba"], [31.6, "op", "barba", "bigote"],
		# tatuaje (antes del abrigo, que lo tapa)
		[33.6, "pestana", 5], [34.5, "op", "tatuaje", "no_regerts"], [36.1, "op", "tatuaje", "sopa"],
		[37.3, "fila", "lugar_tatuaje"], [38.1, "op", "lugar_tatuaje", "cachete"], [39.0, "op", "lugar_tatuaje", "frente"],
		# ropa y abrigo
		[40.6, "pestana", 4], [41.5, "op", "torso", "musculosa"], [42.4, "op", "torso", "deportiva"],
		[43.3, "op", "torso", "piel"], [44.4, "op", "torso", "telogreika"],
		[45.6, "fila", "piernas"], [46.3, "op", "piernas", "acolchado"], [47.2, "fila", "pies"], [47.9, "op", "pies", "valenki"],
		[49.0, "pestana", 6], [49.8, "op", "sombrero", "ushanka"], [50.6, "entero"], [50.9, "vuelta", 2.4],
		# el azar, deshacer y a trabajar
		[54.3, "azar"], [56.9, "azar"], [59.3, "deshacer"], [60.0, "deshacer"], [61.6, "empezar"],
	]


func _textos() -> Array:
	return [
		[0.4, 2.9, "THE STATE ISSUES YOU A BODY", "You may choose which one"],
		[3.1, 8.5, "SIX BODIES", "All property of the people"],
		[8.9, 11.9, "EVERY PERK HAS A PRICE", "Hits hurt less. Running is a rumor."],
		[12.3, 15.4, "SKIN CHANGES NO STATS", "All citizens are equal"],
		[15.9, 19.3, "PICK A FACE", "Six available. None of them rested."],
		[19.7, 23.9, "ADJUST THE DETAILS", "Potato noses are not rationed"],
		[24.4, 28.8, "HAIR FOR EVERYONE", "Including the bald option"],
		[29.2, 33.3, "A MUSTACHE SAVES SOUP FOR LATER", "Less hunger. More whistling."],
		[33.8, 40.3, "NINE TATTOOS, ZERO BENEFITS", "Yes, the forehead is allowed"],
		[40.8, 45.3, "COATS FOR THE WHOLE COLLECTIVE", "Warm and quilted. Built like a mattress."],
		[45.6, 48.8, "QUILTED PANTS, FELT BOOTS", "Fashion was abolished"],
		[49.2, 53.5, "FUR HAT, APPROVED BY THE COMMITTEE", "Warmer. Also easier to spot."],
		[54.0, 59.0, "NO OPINION? PRESS RANDOM", "The committee will decide for you"],
		[59.2, 61.2, "UNDO THE COMMITTEE", "Quietly"],
		[61.4, 63.5, "START", "Your shift began yesterday"],
	]


# ---------------------------------------------------------------- lo que se toca

func _fila(clave: String) -> int:
	for i in cosa.filas_ui.size():
		if cosa.filas_ui[i]["clave"] == clave:
			return i
	return -1


func _valor(p: Array) -> String:
	var v := String(p[3])
	if v.begins_with("@"):
		return load("res://datos/personajes/catalogo.gd").paleta(p[2])[int(v.trim_prefix("@"))]
	return v


func _boton_con(texto: String) -> Button:
	for b in cosa.find_children("*", "Button", true, false):
		if b.text == texto:
			return b
	return null


## El botón de verdad de cada paso
func _blanco(p: Array) -> Control:
	match p[1]:
		"pestana": return cosa._botones_pestana[p[2]]
		"azar": return _boton_con("RANDOM!")
		"empezar": return _boton_con("START")
		"deshacer", "entero": return cosa._barra[p[1]]
		"fila":
			var i := _fila(p[2])
			return cosa.filas_ui[i]["panel"] if i >= 0 else null
		"op":
			var i := _fila(p[2])
			if i < 0:
				return null
			for c in cosa.filas_ui[i]["casillas"]:
				if c["valor"] == _valor(p):
					return c["boton"]
			for c in cosa.filas_ui[i]["muestras"]:
				if c[1] == _valor(p):
					return c[0]
	return null


func _hacer(p: Array, t: float) -> void:
	match p[1]:
		"fila": cosa._marcar(_fila(p[2]))
		"vuelta":
			giro_desde = t
			giro_dura = p[2]
			giro_base = cosa.giro
		"azar":
			cosa._recordar()
			vueltas = 5
			vuelta_t = 0.0
		"empezar": cosa._sonar(0.6)
		"descanso": pass
		_:
			var b := _blanco(p) as Button
			if b:
				b.pressed.emit()
			else:
				print("SIN BOTON: ", p)


## Lo mismo que hace RANDOM en el juego (editor_personaje.gd, _process y _tirar), con semilla fija y sin
## anotar el nombre en la lista de nombres usados de quien usa la compu.
func _girar_ruleta(d: float) -> void:
	if vueltas <= 0:
		return
	vuelta_t -= d
	if vuelta_t <= 0.0:
		vueltas -= 1
		vuelta_t = 0.09 + 0.05 * (5 - vueltas)
		var r: Dictionary = Receta.azar(azar)
		r["nombre"] = load("res://datos/personajes/nombres.gd")._inventar()[0]
		cosa.receta = r
		cosa._rehacer = true
		cosa._poner_nombre(r["nombre"])
		cosa._sonar(1.0 + 0.12 * (5 - vueltas))
		if vueltas == 0:
			cosa._actualizar()
			cosa._giro_a_mano = false
			return
	cosa._mostrar_entero()
	cosa._giro_a_mano = true
	cosa.giro += d * 14.0


func _dar_vuelta(t: float) -> void:
	if giro_desde < 0.0:
		return
	var k := clampf((t - giro_desde) / giro_dura, 0.0, 1.0)
	cosa._giro_a_mano = k < 1.0
	cosa.giro = giro_base + TAU * smoothstep(0.0, 1.0, k)
	if k >= 1.0:
		giro_desde = -1.0


# ---------------------------------------------------------------- puntero y letras

func _montar_capa() -> void:
	capa = CanvasLayer.new()
	capa.layer = 100
	root.add_child(capa)
	placa = PanelContainer.new()
	var e := StyleBoxFlat.new()
	e.bg_color = Color(0.07, 0.035, 0.03, 0.88)
	e.border_color = Color(0.86, 0.2, 0.12)
	e.border_width_left = 6
	e.content_margin_left = 16
	e.content_margin_right = 18
	e.content_margin_top = 7
	e.content_margin_bottom = 8
	placa.add_theme_stylebox_override("panel", e)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	placa.add_child(v)
	grande = _letra(25, Color(0.98, 0.93, 0.82), v)
	chico = _letra(17, Color(1.0, 0.72, 0.42), v)
	placa.modulate.a = 0.0
	capa.add_child(placa)
	aro = Line2D.new()
	aro.width = 3.0
	aro.default_color = Color(1.0, 0.75, 0.4)
	for i in 33:
		aro.add_point(Vector2.from_angle(TAU * i / 32.0) * 16.0)
	capa.add_child(aro)
	var forma := PackedVector2Array([Vector2(0, 0), Vector2(0, 23), Vector2(5.5, 18), Vector2(9.5, 27), Vector2(13.5, 25), Vector2(9.5, 16.5), Vector2(17, 16)])
	puntero = Polygon2D.new()
	puntero.polygon = forma
	puntero.color = Color.WHITE
	borde = Line2D.new()
	borde.points = forma
	borde.closed = true
	borde.width = 2.0
	borde.default_color = Color(0.08, 0.05, 0.05)
	puntero.add_child(borde)
	capa.add_child(puntero)


func _letra(tam: int, color: Color, donde: Node) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", load(LETRA))
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	donde.add_child(l)
	return l


func _mover_puntero(t: float) -> void:
	var p := sale
	if hechos < pasos.size():
		var q: Array = pasos[hechos]
		var falta: float = q[0] - t
		if falta < VIAJE + 0.05 and q[1] in ["op", "fila"] and _fila(q[2]) >= 0:
			cosa._desplaza.ensure_control_visible(cosa.filas_ui[_fila(q[2])]["panel"])
		var b := _blanco(q)
		var va := Vector2.INF
		if b:
			va = b.get_global_rect().get_center() + Vector2(6, 8)
		elif q[1] == "descanso":
			va = Vector2(560, 560)
		if va != Vector2.INF and falta < VIAJE:
			p = sale.lerp(va, smoothstep(0.0, 1.0, 1.0 - falta / VIAJE))
	elif modo == "lazo":
		p = Vector2(560, 560)
	puntero.position = p
	var k := clampf((t - toque) / 0.35, 0.0, 1.0)
	aro.position = p
	aro.scale = Vector2.ONE * lerpf(0.4, 1.5, k)
	aro.modulate.a = 1.0 - k
	puntero.scale = Vector2.ONE * (1.0 - 0.18 * sin(k * PI))


func _poner_texto(t: float) -> void:
	placa.modulate.a = 0.0
	for x in textos:
		if t >= x[0] and t < x[1]:
			grande.text = x[2]
			chico.text = x[3]
			placa.reset_size()
			var k := minf(smoothstep(0.0, 0.25, t - x[0]), smoothstep(0.0, 0.2, x[1] - t))
			placa.modulate.a = k
			placa.position = Vector2(30.0 - 24.0 * (1.0 - k), 602)


# ---------------------------------------------------------------- en la partida

func _mundo(t: float) -> void:
	m = current_scene
	if m == null or m.get("jugador") == null:
		n = 0
		return
	j = m.jugador
	if n == 2:
		m.reloj.minutos_por_segundo = 0.0
		m.reloj.minutos = 17.2 * 60.0
		m.clima.poner("despejado", 9999)
		m.clima.fijo = true
		m.vinetas_vistas.append("fabrica")
		for l in ["dachas", "pueblo"]:
			m.vinetas_vistas.append("lugar_" + l)
		for l in get_nodes_in_group("lugares"):
			if l.get("tipo") == "dachas":
				m.depuracion.teletransportar(l.global_position + l.global_basis.z * 14 - Vector3(0.8, 0, 0.6) * 7.0, "")
				m.mundo_grande.crear_todo_ya()
				break
		_montar_capa()
		puntero.visible = false
		aro.visible = false
	if n < 3:
		return
	m.hud.visible = false
	if m.get("tutorial") and m.tutorial:
		m.tutorial.visible = false
	for x in m.find_children("*", "", true, false) if n < 6 else []:
		if x.get_script() and String(x.get_script().resource_path).ends_with("ojo_sigilo.gd"):
			ojos.append(x)
	for x in ojos:
		x.visible = false
	m.supervivencia.salud = 100.0
	for g in ["supervivientes", "enemigos"]:
		for x in get_nodes_in_group(g):
			x.queue_free()
	# camina hacia la cámara, que retrocede delante de él
	for par in [["mover_izquierda", 0.0], ["mover_derecha", 0.7], ["mover_arriba", 0.0], ["mover_abajo", 0.7]]:
		if par[1] > 0.0 and t > -0.6:
			Input.action_press(par[0], par[1])
	var p: Vector3 = j.global_position
	var de := p + Vector3(0.80, 0, 0.60) * (2.6 + t * 0.12)
	de.y = maxf(p.y, m.mundo_grande.altura(de.x, de.z)) + 1.35
	m.camara.fov = 48.0
	m.camara.global_position = de
	m.camara.look_at(p + Vector3.UP * 1.0)
	textos = [[0.4, 4.3, "EVERYTHING HERE IS YOURS", "And everyone else's"]]
	_poner_texto(t)
