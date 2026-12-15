extends CanvasLayer
## MAPA (tecla J): el terreno alrededor de ti visto desde arriba, como un mapa de papel.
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
	estilo.bg_color = Color(0.86, 0.8, 0.66)
	estilo.border_color = Color(0.35, 0.27, 0.18)
	estilo.set_border_width_all(4)
	estilo.set_corner_radius_all(6)
	estilo.shadow_color = Color(0, 0, 0, 0.5)
	estilo.shadow_size = 16
	papel.add_theme_stylebox_override("panel", estilo)
	add_child(papel)
	# El papel viejo (assets/hud/mapa_papel.jpg) por debajo de todo
	estilo.bg_color = Color(0, 0, 0, 0)
	estilo.set_border_width_all(0)
	hoja = TextureRect.new()
	hoja.texture = load("res://assets/hud/mapa_papel.jpg")
	hoja.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hoja.stretch_mode = TextureRect.STRETCH_SCALE
	hoja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	papel.add_child(hoja)
	dibujo = TextureRect.new()
	dibujo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dibujo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var multiplicar := CanvasItemMaterial.new()
	multiplicar.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL  # el terreno "pintado" sobre el papel
	dibujo.material = multiplicar
	papel.add_child(dibujo)
	capa = Control.new()
	capa.clip_contents = true
	capa.draw.connect(_dibujar_capa)
	papel.add_child(capa)
	titulo = Label.new()
	titulo.add_theme_font_override("font", load("res://assets/fuentes/Bangers.ttf"))
	titulo.add_theme_font_size_override("font_size", 30)
	titulo.add_theme_color_override("font_color", Color(0.28, 0.16, 0.08))
	papel.add_child(titulo)


func alternar() -> void:
	abierta = not abierta
	visible = abierta
	get_tree().paused = abierta  # con el mapa abierto el juego se para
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
	dibujo.position = Vector2(lado * 0.07, lado * 0.1)
	dibujo.size = Vector2(lado * 0.86, lado * 0.84)
	capa.position = dibujo.position
	capa.size = dibujo.size
	titulo.position = Vector2(lado * 0.07, lado * 0.035)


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
			mundo.depuracion.teletransportar(destino, "el sitio marcado en el mapa")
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
	var colores := {"bosque": Color(0.55, 0.68, 0.5), "pradera": Color(0.88, 0.92, 0.78), "campo": Color(1.0, 0.95, 0.7),
		"secarral": Color(0.95, 0.85, 0.72), "lago": Color(0.55, 0.72, 0.85)}
	var barrio := Rect2(Vector2.ZERO, Vector2(mundo.tamano_mapa))
	for py in PIXELES:
		for px in PIXELES:
			var x := j.x + (px / float(PIXELES) - 0.5) * ancho
			var z := j.z + (py / float(PIXELES) - 0.5) * ancho
			var c: Color
			if barrio.has_point(Vector2(x, z)):
				c = Color(0.78, 0.68, 0.62)
			elif mg == null:
				c = colores["pradera"]
			else:
				c = colores[mg.bioma(x, z)]
			if mg and (absf(x - mg.centro.x) > 5000.0 or absf(z - mg.centro.z) > 5000.0):
				c = Color(0.45, 0.4, 0.35)  # fuera del mundo
			img.set_pixel(px, py, c)
	dibujo.texture = ImageTexture.create_from_image(img)
	titulo.text = ("MAPA   ·   %s   ·   Z / X: zoom   ·   J: cerrar" + ("   ·   clic: ir" if mundo.depuracion and mundo.depuracion.activo() else "")) % ("%d m" % int(ancho) if ancho < 1000 else "%.1f km" % (ancho / 1000.0))


## Pasa de coordenadas del mundo a puntos del mapa.
func _a_mapa(p: Vector3) -> Vector2:
	var ancho: float = ESCALAS[escala]
	var rel := Vector2(p.x - _centro_dibujado.x, p.z - _centro_dibujado.z) / ancho + Vector2(0.5, 0.5)
	return rel * capa.size


func _marca(p: Vector3, texto: String, color: Color, a_la_izquierda := false) -> void:
	var m := _a_mapa(p)
	if not Rect2(Vector2.ZERO, capa.size).has_point(m):
		return
	capa.draw_circle(m, 7, Color(0.15, 0.1, 0.05))
	capa.draw_circle(m, 5, color)
	var f := capa.get_theme_default_font()
	if a_la_izquierda:
		m.x -= f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 20
	capa.draw_string(f, m + Vector2(10, 5) + Vector2(1, 1), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 0.7))
	capa.draw_string(f, m + Vector2(10, 5), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.18, 0.12, 0.08))


func _dibujar_capa() -> void:
	if mundo == null:
		return
	# Carreteras y el sendero del bosque (líneas, para que se vean a cualquier escala)
	var mg: Node = mundo.mundo_grande
	if mg:
		var lejos := 6000.0
		for cz in mg.carreteras_x:
			capa.draw_line(_a_mapa(Vector3(mg.centro.x - lejos, 0, cz)), _a_mapa(Vector3(mg.centro.x + lejos, 0, cz)), Color(0.32, 0.24, 0.18, 0.75), 3.0)
		for cx in mg.carreteras_z:
			capa.draw_line(_a_mapa(Vector3(cx, 0, mg.centro.z - lejos)), _a_mapa(Vector3(cx, 0, mg.centro.z + lejos)), Color(0.32, 0.24, 0.18, 0.75), 3.0)
		for i in range(1, mg.camino.size()):
			capa.draw_line(_a_mapa(Vector3(mg.camino[i - 1].x, 0, mg.camino[i - 1].y)), _a_mapa(Vector3(mg.camino[i].x, 0, mg.camino[i].y)), Color(0.55, 0.38, 0.22), 2.5)
	_marca(Vector3(mundo.tamano_mapa.x / 2.0, 0, mundo.tamano_mapa.y / 2.0), "Barrio (tu casa)", Color(0.85, 0.75, 0.3))
	if mundo.fabrica:
		_marca(mundo.fabrica.global_position, "Fábrica", Color(0.7, 0.3, 0.2), true)
	for lugar in get_tree().get_nodes_in_group("lugares"):
		if "lugar_" + lugar.tipo in mundo.vinetas_vistas:
			_marca(lugar.global_position, lugar.nombre().capitalize(), Color(0.3, 0.55, 0.8))
		else:
			_marca(lugar.global_position, "?", Color(0.5, 0.5, 0.5))
	for z in get_tree().get_nodes_in_group("zonas_radiactivas"):
		if "zona_" + z.tipo in mundo.vinetas_vistas:
			_marca(z.global_position, z.nombre().capitalize() + " (radiación)", Color(0.35, 0.6, 0.15))
	for coche in get_tree().get_nodes_in_group("vehiculos"):
		var m := _a_mapa(coche.global_position)
		if Rect2(Vector2.ZERO, capa.size).has_point(m):
			capa.draw_rect(Rect2(m - Vector2(3, 3), Vector2(6, 6)), Color(0.2, 0.25, 0.4))
	# Tú: flecha roja que apunta adonde miras
	var c := _a_mapa(mundo.jugador.global_position)
	var ang: float = -mundo.jugador.mirando
	var punta := PackedVector2Array([Vector2(0, -13), Vector2(9, 9), Vector2(0, 4), Vector2(-9, 9)])
	var girada := PackedVector2Array()
	for p in punta:
		girada.append(c + p.rotated(ang))
	capa.draw_colored_polygon(girada, Color(0.85, 0.12, 0.08))
	capa.draw_polyline(girada + PackedVector2Array([girada[0]]), Color(0.2, 0.05, 0.02), 2.0)
	# Norte
	capa.draw_string(capa.get_theme_default_font(), Vector2(capa.size.x - 30, 24), "N ↑", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.2, 0.12, 0.06))
