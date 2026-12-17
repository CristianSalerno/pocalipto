extends Control
## La barra de abajo (assets/hud/barra.png, de metal oxidado): salud, hambre, sed y energía.
## Cada una tiene su icono en el hexágono, una barra de color que se llena y el número.
## Si una baja del 20 %, su icono y su número parpadean en rojo.
## Las posiciones de los huecos están medidas en píxeles de la imagen original (2149 × 253).

const IMAGEN := preload("res://assets/hud/barra.png")
const TAM_IMAGEN := Vector2(2149, 253)
const BARRAS := [
	# [variable, icono, color, hexágono (x0, x1), barra (x0, x1)]
	["salud", "res://assets/hud/tinta/salud.svg", Color(0.9, 0.22, 0.2), Vector2(100, 188), Vector2(196, 552)],
	["hambre", "res://assets/hud/tinta/hambre.svg", Color(0.95, 0.6, 0.18), Vector2(600, 688), Vector2(696, 1050)],
	["sed", "res://assets/hud/tinta/sed.svg", Color(0.3, 0.65, 1.0), Vector2(1102, 1189), Vector2(1197, 1552)],
	["energia", "res://assets/hud/tinta/energia.svg", Color(0.98, 0.85, 0.28), Vector2(1593, 1682), Vector2(1690, 2041)],
]
const ALTO_HUECO := Vector2(116, 171)  # y de arriba y de abajo del relleno

var supervivencia: Node
var piezas := {}  # nombre -> [ColorRect relleno, ColorRect brillo, Label número, TextureRect icono, color, ancho]
var fondo: TextureRect
var escala := 1.0


func configurar(p_supervivencia: Node) -> void:
	supervivencia = p_supervivencia
	supervivencia.cambiado.connect(actualizar)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	fondo = TextureRect.new()
	fondo.texture = IMAGEN
	fondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fondo.stretch_mode = TextureRect.STRETCH_SCALE
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)
	for datos in BARRAS:
		var relleno := ColorRect.new()
		relleno.color = datos[2]
		relleno.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fondo.add_child(relleno)
		var brillo := ColorRect.new()  # franja clara arriba del relleno (como un tubo de luz)
		brillo.color = Color(1, 1, 1, 0.22)
		brillo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		relleno.add_child(brillo)
		var icono := TextureRect.new()
		icono.texture = load(datos[1])
		icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icono.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icono.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		fondo.add_child(icono)
		var numero := Label.new()
		numero.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		numero.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		numero.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		numero.add_theme_constant_override("shadow_offset_x", 1)
		numero.add_theme_constant_override("shadow_offset_y", 1)
		numero.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fondo.add_child(numero)
		piezas[datos[0]] = [relleno, brillo, numero, icono, datos[2], 0.0]
	resized.connect(_colocar)
	_colocar()
	actualizar()


## Coloca todo según el tamaño (la imagen se escala manteniendo la forma).
func _colocar() -> void:
	escala = minf(size.x / TAM_IMAGEN.x, size.y / TAM_IMAGEN.y)
	var tam := TAM_IMAGEN * escala
	fondo.size = tam
	fondo.position = Vector2((size.x - tam.x) / 2.0, size.y - tam.y)
	for datos in BARRAS:
		var p: Array = piezas[datos[0]]
		var hex: Vector2 = datos[3]
		var bar: Vector2 = datos[4]
		var y0 := ALTO_HUECO.x * escala
		var alto := (ALTO_HUECO.y - ALTO_HUECO.x) * escala
		var relleno: ColorRect = p[0]
		relleno.position = Vector2(bar.x * escala, y0)
		relleno.size = Vector2((bar.y - bar.x) * escala, alto)
		p[5] = (bar.y - bar.x) * escala
		var brillo: ColorRect = p[1]
		brillo.position = Vector2.ZERO
		brillo.size = Vector2(relleno.size.x, alto * 0.3)
		var icono: TextureRect = p[3]
		var lado := (hex.y - hex.x) * escala * 0.73
		icono.size = Vector2(lado, lado)
		icono.position = Vector2((hex.x + hex.y) / 2.0 * escala - lado / 2.0, (ALTO_HUECO.x + ALTO_HUECO.y) / 2.0 * escala - lado / 2.0)
		var numero: Label = p[2]
		numero.add_theme_font_size_override("font_size", maxi(11, int(alto * 0.78)))
		numero.position = Vector2(bar.x * escala, y0 - 1)
		numero.size = Vector2((bar.y - bar.x) * escala - 16 * escala, alto)


func actualizar() -> void:
	if supervivencia == null or piezas.is_empty():
		return
	var parpadeo := 0.5 + 0.5 * absf(sin(Time.get_ticks_msec() / 180.0))
	for nombre in piezas:
		var valor: float = supervivencia.get(nombre)
		var p: Array = piezas[nombre]
		var relleno: ColorRect = p[0]
		relleno.size.x = maxf(0.0, p[5] * clampf(valor / 100.0, 0.0, 1.0))
		p[1].size.x = relleno.size.x
		var bajo := valor <= 20.0
		var rojo := Color(1, 0.25, 0.2)
		p[3].modulate = rojo.lerp(Color.WHITE, 1.0 - parpadeo) if bajo else Color(1, 1, 1, 0.92)
		relleno.color = p[4].lerp(rojo, parpadeo * 0.5) if bajo else p[4]
		p[2].text = str(roundi(valor))
		p[2].add_theme_color_override("font_color", Color(1, 0.85, 0.8) if bajo else Color(1, 1, 1, 0.95))


func _process(_delta: float) -> void:
	actualizar()
