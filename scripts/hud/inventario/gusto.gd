extends RefCounted
## Colores, letras y dibujitos comunes de la ventana de inventario nueva.

const Estilo := preload("res://scripts/hud/estilo_papel.gd")

const FONDO := Color(0.062, 0.05, 0.043)
const PANEL := Color(0.115, 0.093, 0.076, 0.94)
const CASILLA := Color(0.165, 0.134, 0.108)
const CASILLA_CLARA := Color(0.225, 0.182, 0.144)
const HUECO := Color(0.1, 0.082, 0.068)
const BORDE := Color(0.34, 0.27, 0.2)
const ORO := Color(0.98, 0.8, 0.36)
const ROJO := Color(0.76, 0.15, 0.1)
const CREMA := Color(0.95, 0.91, 0.82)
const TENUE := Color(0.7, 0.64, 0.55)
const APAGADO := Color(0.47, 0.41, 0.34)
const MEJOR := Color(0.6, 0.85, 0.44)
const PEOR := Color(0.96, 0.47, 0.37)


static func letra() -> Font:
	return Estilo.fuente(Estilo.FUENTE_HUD)


static func titulo() -> Font:
	return Estilo.fuente(Estilo.FUENTE_TITULO)


static func mano() -> Font:
	return Estilo.fuente(Estilo.FUENTE_MANO)


static func caja(fondo: Color, borde := Color.TRANSPARENT, grosor := 0, radio := 6, margen := 0) -> StyleBoxFlat:
	var e := StyleBoxFlat.new()
	e.bg_color = fondo
	e.border_color = borde
	e.set_border_width_all(grosor)
	e.set_corner_radius_all(radio)
	e.set_content_margin_all(margen)
	return e


## Texto en una línea que no se sale de "ancho" (si no entra, termina en puntos suspensivos).
static func corto(f: Font, texto: String, tam: int, ancho: float) -> String:
	if f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x <= ancho:
		return texto
	while texto.length() > 1 and f.get_string_size(texto + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > ancho:
		texto = texto.left(-1)
	return texto.strip_edges() + "…"


## Escribe con la línea de base en "y". "lado": -1 izquierda, 0 centro, 1 derecha (respecto de x).
static func escribir(l: CanvasItem, f: Font, texto: String, x: float, y: float, tam: int, color: Color, lado := -1) -> float:
	var ancho := f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var desde := x if lado < 0 else (x - ancho if lado > 0 else x - ancho * 0.5)
	l.draw_string(f, Vector2(roundf(desde), roundf(y)), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, color)
	return ancho


static func icono(l: CanvasItem, tex: Texture2D, r: Rect2, tinte := Color.WHITE) -> void:
	if tex == null:
		return
	var t := tex.get_size()
	var k := minf(r.size.x / t.x, r.size.y / t.y)
	l.draw_texture_rect(tex, Rect2(r.position + (r.size - t * k) * 0.5, t * k), false, tinte)


static func barra(l: CanvasItem, r: Rect2, valor: float, color: Color) -> void:
	l.draw_rect(r, Color(0, 0, 0, 0.45))
	l.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(valor, 0.0, 1.0), r.size.y)), color)


static func estrella(l: CanvasItem, c: Vector2, radio: float, color: Color) -> void:
	var p := PackedVector2Array()
	for i in 10:
		var a := -PI / 2.0 + i * PI / 5.0
		p.append(c + Vector2(cos(a), sin(a)) * (radio if i % 2 == 0 else radio * 0.42))
	l.draw_colored_polygon(p, color)


## Una tecla (o botón del mando) dibujada; devuelve el ancho.
static func tecla(l: CanvasItem, texto: String, x: float, cy: float, alto := 18.0) -> float:
	var f := letra()
	var w := maxf(alto, f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 10.0)
	l.draw_style_box(_estilo_tecla(), Rect2(x, cy - alto * 0.5, w, alto))
	escribir(l, f, texto, x + w * 0.5, cy + 4.5, 12, CREMA, 0)
	return w


static var _caja_tecla: StyleBoxFlat
static func _estilo_tecla() -> StyleBoxFlat:
	if _caja_tecla == null:
		_caja_tecla = caja(Color(0.95, 0.91, 0.82, 0.13), Color(0.95, 0.91, 0.82, 0.55), 1, 4)
	return _caja_tecla


## Luz suave detrás de un icono: así se ven también los objetos oscuros.
static var _luz: GradientTexture2D
static func halo(l: CanvasItem, r: Rect2, fuerza := 0.3) -> void:
	if _luz == null:
		_luz = GradientTexture2D.new()
		_luz.fill = GradientTexture2D.FILL_RADIAL
		_luz.fill_from = Vector2(0.5, 0.5)
		_luz.fill_to = Vector2(1.0, 0.5)
		_luz.gradient = Gradient.new()
		_luz.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	l.draw_texture_rect(_luz, r, false, Color(0.86, 0.7, 0.52, fuerza))

