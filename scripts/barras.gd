extends Control
## La barra de abajo, estilo sencillo: salud, hambre, sed y energía en una fila.
## Cada una: su icono pequeño, una línea fina de color que se llena y el número.
## Todo sobre una cápsula oscura medio transparente (sin marcos ni metal).
## Si una baja del 20 %, su icono y su línea parpadean en rojo.

const BARRAS := [
	# [variable, icono, color]
	["salud", "res://assets/hud/tinta/salud.svg", Color(0.93, 0.33, 0.3)],
	["hambre", "res://assets/hud/tinta/hambre.svg", Color(0.96, 0.66, 0.3)],
	["sed", "res://assets/hud/tinta/sed.svg", Color(0.4, 0.7, 1.0)],
	["energia", "res://assets/hud/tinta/energia.svg", Color(0.98, 0.87, 0.4)],
]
const ICONO := 18.0  # lado del icono
const GROSOR := 4.0  # alto de la línea de color
const HUECO := 26.0  # espacio entre una barra y la siguiente
const MARGEN := 16.0  # espacio dentro de la cápsula, a izquierda y derecha
const ANCHO_NUMERO := 26.0

var supervivencia: Node
var piezas := {}  # nombre -> [Label número, TextureRect icono, color]
var _fondo := StyleBoxFlat.new()
var _pista := StyleBoxFlat.new()
var _relleno := StyleBoxFlat.new()


func configurar(p_supervivencia: Node) -> void:
	supervivencia = p_supervivencia
	supervivencia.cambiado.connect(actualizar)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fondo.bg_color = Color(0.05, 0.05, 0.06, 0.42)
	_fondo.set_corner_radius_all(100)
	_pista.bg_color = Color(1, 1, 1, 0.14)
	_pista.set_corner_radius_all(100)
	_relleno.set_corner_radius_all(100)
	for datos in BARRAS:
		var icono := TextureRect.new()
		icono.texture = load(datos[1])
		icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icono.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icono.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		icono.size = Vector2(ICONO, ICONO)
		add_child(icono)
		var numero := Label.new()
		numero.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		numero.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		numero.add_theme_font_size_override("font_size", 18)
		numero.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
		numero.add_theme_constant_override("shadow_offset_x", 1)
		numero.add_theme_constant_override("shadow_offset_y", 1)
		numero.mouse_filter = Control.MOUSE_FILTER_IGNORE
		numero.size = Vector2(ANCHO_NUMERO, ICONO + 4)
		add_child(numero)
		piezas[datos[0]] = [numero, icono, datos[2]]
	resized.connect(_colocar)
	_colocar()
	actualizar()


## Ancho de la línea de color de cada barra (según el ancho total).
func _ancho_linea() -> float:
	return maxf(30.0, (size.x - MARGEN * 2.0 - HUECO * 3.0) / 4.0 - ICONO - 8.0 - ANCHO_NUMERO - 6.0)


func _inicio(i: int) -> float:
	return MARGEN + i * (ICONO + 8.0 + _ancho_linea() + 6.0 + ANCHO_NUMERO + HUECO)


func _colocar() -> void:
	for i in BARRAS.size():
		var p: Array = piezas[BARRAS[i][0]]
		var x := _inicio(i)
		p[1].position = Vector2(x, (size.y - ICONO) / 2.0)
		p[0].position = Vector2(x + ICONO + 8.0 + _ancho_linea() + 6.0, (size.y - ICONO - 4) / 2.0)
	queue_redraw()


func _draw() -> void:
	draw_style_box(_fondo, Rect2(Vector2.ZERO, size))
	if supervivencia == null:
		return
	var parpadeo := 0.5 + 0.5 * absf(sin(Time.get_ticks_msec() / 180.0))
	var ancho := _ancho_linea()
	for i in BARRAS.size():
		var datos: Array = BARRAS[i]
		var valor := clampf(float(supervivencia.get(datos[0])) / supervivencia.tope(datos[0]), 0.0, 1.0)
		var r := Rect2(_inicio(i) + ICONO + 8.0, (size.y - GROSOR) / 2.0, ancho, GROSOR)
		draw_style_box(_pista, r)
		if valor > 0.0:
			var color: Color = datos[2]
			if valor <= 0.2:
				color = color.lerp(Color(1, 0.2, 0.15), parpadeo)
			_relleno.bg_color = color
			draw_style_box(_relleno, Rect2(r.position, Vector2(maxf(GROSOR, r.size.x * valor), GROSOR)))


func actualizar() -> void:
	if supervivencia == null or piezas.is_empty():
		return
	var parpadeo := 0.5 + 0.5 * absf(sin(Time.get_ticks_msec() / 180.0))
	for nombre in piezas:
		var valor: float = 100.0 * supervivencia.get(nombre) / supervivencia.tope(nombre)
		var p: Array = piezas[nombre]
		var bajo := valor <= 20.0
		var rojo := Color(1, 0.3, 0.25)
		p[1].modulate = rojo.lerp(Color.WHITE, 1.0 - parpadeo) if bajo else Color(1, 1, 1, 0.85)
		p[0].text = str(roundi(valor))
		p[0].add_theme_color_override("font_color", Color(1, 0.8, 0.75) if bajo else Color(1, 1, 1, 0.8))
	queue_redraw()


func _process(_delta: float) -> void:
	actualizar()
