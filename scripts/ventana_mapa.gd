extends CanvasLayer
## MAPA (tecla J): el terreno alrededor de ti visto desde arriba, en un panel oscuro sencillo.
## Colores: verde oscuro bosque, verde claro pradera, amarillo cultivos, marrón secarral,
## azul lagos, gris carreteras. Se ven el barrio, la fábrica y los lugares que ya has
## descubierto. Tú eres la flecha roja. Z / X: acercar y alejar. J o Esc: cerrar.

const ESCALAS := [600.0, 1500.0, 3500.0, 10000.0]  # metros que se ven de lado a lado
const PIXELES := 180  # resolución del dibujo del terreno

var mundo: Node
var abierta := false
var escala := 1
var fondo: ColorRect
var papel: Panel
var dibujo: TextureRect
var hoja: TextureRect  # el papel
var capa: Control  # flecha, lugares y nombres (encima del terreno)
var titulo: Label
var _centro_dibujado := Vector3.INF
var _escala_dibujada := -1


func _ready() -> void:
	layer = 12
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	fondo = ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.6)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	papel = Panel.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.07, 0.07, 0.08, 0.94)
	estilo.set_corner_radius_all(18)
	papel.add_theme_stylebox_override("panel", estilo)
	add_child(papel)
	hoja = TextureRect.new()  # (antes era el papel viejo; ahora no se usa)
	hoja.visible = false
	hoja.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hoja.stretch_mode = TextureRect.STRETCH_SCALE
	hoja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	papel.add_child(hoja)
	dibujo = TextureRect.new()
	dibujo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dibujo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	papel.add_child(dibujo)
	capa = Control.new()
	capa.clip_contents = true
	capa.draw.connect(_dibujar_capa)
	papel.add_child(capa)
	titulo = Label.new()
	titulo.add_theme_font_size_override("font_size", 20)
	titulo.add_theme_color_override("font_color", Color(1, 1, 1, 0.75))
	papel.add_child(titulo)


func alternar() -> void:
	abierta = not abierta
	visible = abierta
	get_tree().paused = abierta and not Red.activa()  # (online no se para) con el mapa abierto el juego se para
	if abierta:
		_colocar()
		_redibujar(true)


func _colocar() -> void:
	var pantalla := get_viewport().get_visible_rect().size
	var lado := minf(pantalla.y - 90.0, pantalla.x - 90.0)
	papel.size = Vector2(lado, lado)
	papel.position = (pantalla - papel.size) / 2.0
	hoja.position = Vector2.ZERO
	hoja.size = papel.size
	dibujo.position = Vector2(20, 52)
	dibujo.size = Vector2(lado - 40, lado - 72)
	capa.position = dibujo.position
	capa.size = dibujo.size
	titulo.position = Vector2(24, 16)


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("mapa") and not mundo.ventana_inventario.abierta and not mundo.supervivencia.esta_muerto:
		alternar()
	if not abierta:
		return
	if Input.is_action_just_pressed("acercar"):
		escala = maxi(0, escala - 1)
		_redibujar(true)
	elif Input.is_action_just_pressed("alejar"):
		escala = mini(ESCALAS.size() - 1, escala + 1)
		_redibujar(true)
	capa.queue_redraw()


func _input(evento: InputEvent) -> void:
	# Depuración: con el modo activo (F2), un clic en el mapa te lleva a ese sitio
	if abierta and evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT \
			and mundo.depuracion and mundo.depuracion.activo():
		var local: Vector2 = capa.get_global_transform().affine_inverse() * evento.position
		if Rect2(Vector2.ZERO, capa.size).has_point(local):
			var ancho: float = ESCALAS[escala]
			var rel := local / capa.size - Vector2(0.5, 0.5)
			var destino := Vector3(_centro_dibujado.x + rel.x * ancho, 0, _centro_dibujado.z + rel.y * ancho)
			alternar()
			mundo.depuracion.teletransportar(destino, "the spot marked on the map")
			get_viewport().set_input_as_handled()
			return
	if abierta and evento is InputEventKey and evento.pressed and not evento.echo and evento.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		alternar()


## Pinta el terreno (solo si te has movido bastante o cambias de escala).
func _redibujar(forzar := false) -> void:
	var j: Vector3 = mundo.jugador.global_position
	var ancho: float = ESCALAS[escala]
	if not forzar and _escala_dibujada == escala and j.distance_to(_centro_dibujado) < ancho * 0.1:
		return
	_centro_dibujado = j
	_escala_dibujada = escala
	var mg: Node = mundo.mundo_grande
	var img := Image.create(PIXELES, PIXELES, false, Image.FORMAT_RGB8)
	var colores := {"bosque": Color(0.2, 0.3, 0.21), "pradera": Color(0.3, 0.37, 0.26), "campo": Color(0.42, 0.4, 0.27),
		"secarral": Color(0.4, 0.35, 0.28), "lago": Color(0.19, 0.3, 0.42)}
	var barrio := Rect2(Vector2.ZERO, Vector2(mundo.tamano_mapa))
	for py in PIXELES:
		for px in PIXELES:
			var x := j.x + (px / float(PIXELES) - 0.5) * ancho
			var z := j.z + (py / float(PIXELES) - 0.5) * ancho
			var c: Color
			if barrio.has_point(Vector2(x, z)):
				c = Color(0.36, 0.35, 0.35)
			elif mg == null:
				c = colores["pradera"]
			else:
				c = colores[mg.bioma(x, z)]
				if mg.costa and mg.costa.color_mapa(x, z).a > 0.0:
					c = mg.costa.color_mapa(x, z)
			if mg and (absf(x - mg.centro.x) > 5000.0 or absf(z - mg.centro.z) > 5000.0 or (mg.costa and z < mg.costa.z_muro)):
				c = Color(0.1, 0.1, 0.11)  # fuera del mundo
			img.set_pixel(px, py, c)
	dibujo.texture = ImageTexture.create_from_image(img)
	titulo.text = ("Map   ·   %s   ·   Z / X: zoom   ·   J: close" + ("   ·   click: go" if mundo.depuracion and mundo.depuracion.activo() else "")) % ("%d m" % int(ancho) if ancho < 1000 else "%.1f km" % (ancho / 1000.0))


## Pasa de coordenadas del mundo a puntos del mapa.
func _a_mapa(p: Vector3) -> Vector2:
	var ancho: float = ESCALAS[escala]
	var rel := Vector2(p.x - _centro_dibujado.x, p.z - _centro_dibujado.z) / ancho + Vector2(0.5, 0.5)
	return rel * capa.size


func _marca(p: Vector3, texto: String, color: Color, a_la_izquierda := false) -> void:
	var m := _a_mapa(p)
	if not Rect2(Vector2.ZERO, capa.size).has_point(m):
		return
	capa.draw_circle(m, 6, Color(1, 1, 1, 0.9))
	capa.draw_circle(m, 4.5, color)
	var f := capa.get_theme_default_font()
	if a_la_izquierda:
		m.x -= f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 20
	capa.draw_string(f, m + Vector2(10, 5) + Vector2(1, 1), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(0, 0, 0, 0.7))
	capa.draw_string(f, m + Vector2(10, 5), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(1, 1, 1, 0.9))


## La red de caminos nueva: cada vía con su color y su grosor. Lo que va por un túnel no se dibuja.
func _dibujar_red(red: RedCaminos) -> void:
	var colores := [Color.WHITE, Color(0.85, 0.85, 0.82, 0.75), Color(0.75, 0.75, 0.72, 0.65), Color(0.7, 0.55, 0.36, 0.6), Color(0.7, 0.6, 0.45, 0.3)]
	var gruesos := [0.0, 3.0, 2.2, 1.6, 1.0]
	for v: Dictionary in red.vias:
		var linea := PackedVector2Array()
		var pts: PackedVector2Array = v.pts
		for i in pts.size():
			if i % 3 and i < pts.size() - 1 and not v.tun[i] and not v.tun[i - 1]:
				continue
			linea.append(_a_mapa(Vector3(pts[i].x, 0, pts[i].y)))
			if v.tun[i] or i == pts.size() - 1:
				if linea.size() > 1:
					capa.draw_polyline(linea, colores[v.nivel], gruesos[v.nivel])
				linea.clear()


func _dibujar_capa() -> void:
	if mundo == null:
		return
	# Carreteras y el sendero del bosque (líneas, para que se vean a cualquier escala)
	var mg: Node = mundo.mundo_grande
	if mg:
		var lejos := 6000.0
		if mg.red:
			_dibujar_red(mg.red)
		for cz in ([] if mg.red else mg.carreteras_x):
			capa.draw_line(_a_mapa(Vector3(mg.centro.x - lejos, 0, cz)), _a_mapa(Vector3(mg.centro.x + lejos, 0, cz)), Color(0.75, 0.75, 0.75, 0.55), 2.0)
		for cx in ([] if mg.red else mg.carreteras_z):
			capa.draw_line(_a_mapa(Vector3(cx, 0, mg.costa.fin_carretera() if mg.costa else mg.centro.z - lejos)), _a_mapa(Vector3(cx, 0, mg.centro.z + lejos)), Color(0.75, 0.75, 0.75, 0.55), 2.0)
		for i in range(1, mg.camino.size()):
			capa.draw_line(_a_mapa(Vector3(mg.camino[i - 1].x, 0, mg.camino[i - 1].y)), _a_mapa(Vector3(mg.camino[i].x, 0, mg.camino[i].y)), Color(0.8, 0.65, 0.45, 0.7), 2.0)
	_marca(Vector3(mundo.tamano_mapa.x / 2.0, 0, mundo.tamano_mapa.y / 2.0), "Neighbourhood (your house)", Color(0.85, 0.75, 0.3))
	if mundo.fabrica:
		_marca(mundo.fabrica.global_position, "Factory", Color(0.7, 0.3, 0.2), true)
	if mg and mg.costa:
		for q in mg.costa.puentes:
			var ejes := [Vector3(q["a"], 0, q["fijo"]), Vector3(q["b"], 0, q["fijo"])] if q["eo"] else [Vector3(q["fijo"], 0, q["a"]), Vector3(q["fijo"], 0, q["b"])]
			capa.draw_line(_a_mapa(ejes[0]), _a_mapa(ejes[1]), Color(0.92, 0.9, 0.82), 5.0)
		_marca(Vector3(mg.costa.cx, 0, mg.costa.z_costa + 20.0), "Harbour", Color(0.56, 0.69, 0.71))
	for lugar in get_tree().get_nodes_in_group("lugares"):
		if "lugar_" + lugar.tipo in mundo.vinetas_vistas:
			_marca(lugar.global_position, lugar.nombre().capitalize(), Color(0.3, 0.55, 0.8))
		else:
			_marca(lugar.global_position, "?", Color(0.5, 0.5, 0.5))
	for t in get_tree().get_nodes_in_group("territorios"):  # PS-04: grupos rivales
		if not ("territorio_" + t.id) in mundo.vinetas_vistas:
			continue
		var centro := _a_mapa(t.global_position)
		var r := _a_mapa(t.global_position + Vector3(t.radio, 0, 0)).x - centro.x
		var color: Color = t.datos["panuelo"]
		if t.derrotado:
			color = Color(0.45, 0.42, 0.38)
		capa.draw_circle(centro, maxf(r, 4.0), Color(color, 0.22))
		capa.draw_arc(centro, maxf(r, 4.0), 0.0, TAU, 48, Color(color, 0.9), 2.0)
		_marca(t.global_position, "Territory of " + t.nombre() + (" (empty)" if t.derrotado else ""), color)
	for r in get_tree().get_nodes_in_group("refugios"):  # P3-51
		if "refugio_" + r.dueno_nombre in mundo.vinetas_vistas:
			_marca(r.global_position, "Shelter of " + r.dueno_nombre, Color(0.3, 0.6, 0.3))
	for a in get_tree().get_nodes_in_group("aldeas"):  # AL-01
		if "aldea_" + a.id in mundo.vinetas_vistas:
			_marca(a.global_position, a.nombre(), Color(0.85, 0.45, 0.15))
	for z in get_tree().get_nodes_in_group("zonas_radiactivas"):
		if "zona_" + z.tipo in mundo.vinetas_vistas:
			_marca(z.global_position, z.nombre().capitalize() + " (radiation)", Color(0.35, 0.6, 0.15))
	for coche in get_tree().get_nodes_in_group("vehiculos"):
		var m := _a_mapa(coche.global_position)
		if Rect2(Vector2.ZERO, capa.size).has_point(m):
			capa.draw_rect(Rect2(m - Vector2(3, 3), Vector2(6, 6)), Color(0.6, 0.75, 1.0, 0.85))
	# Ubicaciones que te han compartido por el celular (scripts/celular/celular.gd)
	if mundo.get("movil") and mundo.movil.has_method("dibujar_pines"):
		mundo.movil.dibujar_pines(capa, _a_mapa, capa.size.x / float(ESCALAS[escala]), func(m: Vector2): return Rect2(Vector2.ZERO, capa.size).has_point(m))
	# Tú: flecha roja que apunta adonde miras
	var c := _a_mapa(mundo.jugador.global_position)
	var ang: float = -mundo.jugador.mirando
	var punta := PackedVector2Array([Vector2(0, -13), Vector2(9, 9), Vector2(0, 4), Vector2(-9, 9)])
	var girada := PackedVector2Array()
	for p in punta:
		girada.append(c + p.rotated(ang))
	capa.draw_colored_polygon(girada, Color(1, 1, 1))
	capa.draw_polyline(girada + PackedVector2Array([girada[0]]), Color(0, 0, 0, 0.6), 1.5)
	# Norte
	capa.draw_string(capa.get_theme_default_font(), Vector2(capa.size.x - 30, 24), "N ↑", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, 0.75))
