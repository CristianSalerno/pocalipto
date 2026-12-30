extends RefCounted
## Aspecto común de los menús (principal, pausa, opciones y créditos):
## colores, botones y paneles. Si quieres cambiar los colores de todos los
## menús a la vez, cámbialos aquí.

## Letras: Pocalipto Cartilla (nuestra, hecha con tools/letras) para títulos y botones; PT Sans (OFL, la letra
## de los formularios rusos; ver CREDITOS.md) para lo que hay que leer. PT Sans Narrow es la del tema (assets/tema.tres).
const FUENTE_TITULO := preload("res://assets/fuentes/Pocalipto-Cartilla.ttf")
const FUENTE_BOTON := preload("res://assets/fuentes/Pocalipto-Cartilla.ttf")
const FUENTE_TEXTO := preload("res://assets/fuentes/PTSans-Bold.ttf")
const FUENTE_LOGO := preload("res://assets/fuentes/Pocalipto-Cartilla.ttf")
const FUENTE_CARGA := preload("res://assets/fuentes/Pocalipto-Cartilla.ttf")

const COLOR_TEXTO := Color(0.93, 0.87, 0.75)
const COLOR_TEXTO_APAGADO := Color(0.62, 0.6, 0.55)
const COLOR_ACENTO := Color(0.78, 0.19, 0.13)  # rojo de cartel viejo: el botón elegido
const COLOR_ROJO := Color(0.66, 0.15, 0.11)
const COLOR_CREMA := Color(0.9, 0.85, 0.72)
const COLOR_PAPEL := Color(0.906, 0.859, 0.741)
const COLOR_TINTA := Color(0.106, 0.086, 0.075)
const COLOR_PANEL := Color(0.08, 0.075, 0.07, 0.92)
const COLOR_BORDE := Color(0.45, 0.36, 0.25)


static func caja(fondo: Color, borde: Color, grosor: int, margen_h: int, margen_v: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fondo
	s.border_color = borde
	s.set_border_width_all(grosor)
	s.content_margin_left = margen_h
	s.content_margin_right = margen_h
	s.content_margin_top = margen_v
	s.content_margin_bottom = margen_v
	return s


## Un botón de menú. Se elige con flechas (o W/S) y se pulsa con Intro, Espacio o E.
static func boton(texto: String, ancho := 300) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(ancho, 46)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 27)
	b.add_theme_font_override("font", FUENTE_BOTON)
	b.add_theme_color_override("font_color", COLOR_TINTA)
	b.add_theme_color_override("font_disabled_color", Color(COLOR_TINTA, 0.45))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_hover_pressed_color", Color.WHITE)
	var normal := caja(COLOR_PAPEL, COLOR_TINTA, 0, 18, 4)  # un cupón de papel
	normal.border_width_left = 6
	normal.border_color = COLOR_ROJO
	var elegido := caja(COLOR_ROJO, COLOR_CREMA, 0, 26, 4)
	elegido.border_width_left = 14  # una barra a la izquierda marca el botón elegido
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("disabled", normal)
	b.add_theme_stylebox_override("hover", elegido)
	b.add_theme_stylebox_override("focus", elegido)
	b.add_theme_stylebox_override("pressed", elegido)
	b.add_theme_stylebox_override("hover_pressed", elegido)
	# Al pasar el ratón por encima, el botón también queda elegido para el teclado
	b.mouse_entered.connect(b.grab_focus)
	return b


static func etiqueta(texto: String, tam := 18, color := COLOR_TEXTO) -> Label:
	var e := Label.new()
	e.text = texto
	e.add_theme_font_size_override("font_size", tam)
	e.add_theme_font_override("font", FUENTE_TITULO if tam >= 30 else FUENTE_TEXTO)
	e.add_theme_color_override("font_color", color)
	e.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	e.add_theme_constant_override("shadow_offset_x", 2)
	e.add_theme_constant_override("shadow_offset_y", 2)
	return e


## Panel con borde, centrado en la pantalla. Devuelve [centro, columna]:
## el "centro" se añade a la escena y en la "columna" se meten las cosas.
static func panel_centrado(titulo: String) -> Array:
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", caja(COLOR_PANEL, COLOR_BORDE, 3, 34, 26))
	centro.add_child(panel)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 14)
	panel.add_child(columna)
	columna.add_child(banda(titulo, 30))
	return [centro, columna]


## Título de aire soviético: banda roja inclinada con sombra negra, letra crema y una estrella a cada lado.
static func banda(texto: String, tam := 30) -> Control:
	var ancho := FUENTE_TITULO.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var c := Control.new()
	c.custom_minimum_size = Vector2(ancho + tam * 4.2, tam * 1.75)
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func(): dibujar_banda(c, Rect2(Vector2.ZERO, c.size), texto, tam))
	return c


static func dibujar_banda(c: CanvasItem, r: Rect2, texto: String, tam: int, alfa := 1.0, avance := 1.0) -> void:
	var sesgo := r.size.y * 0.32
	var fin := lerpf(r.position.x, r.end.x, avance)
	var forma := func(d: Vector2) -> PackedVector2Array:
		return PackedVector2Array([Vector2(r.position.x + sesgo, r.position.y) + d, Vector2(fin, r.position.y) + d,
			Vector2(fin - sesgo, r.end.y) + d, Vector2(r.position.x, r.end.y) + d])
	if avance < 0.05:
		return
	c.draw_colored_polygon(forma.call(Vector2(5, 5)), Color(0.05, 0.04, 0.04, 0.85 * alfa))
	c.draw_colored_polygon(forma.call(Vector2.ZERO), Color(COLOR_ROJO, alfa))
	c.draw_line(Vector2(r.position.x + sesgo * 0.8 + 4, r.position.y + 4), Vector2(fin - 5, r.position.y + 4), Color(COLOR_CREMA, 0.55 * alfa), 1.5, true)
	c.draw_line(Vector2(r.position.x + 5, r.end.y - 4), Vector2(fin - sesgo * 0.8 - 4, r.end.y - 4), Color(COLOR_CREMA, 0.55 * alfa), 1.5, true)
	if avance < 0.98:
		return
	var ancho := FUENTE_TITULO.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var base := Vector2(r.get_center().x - ancho / 2.0, r.get_center().y + tam * 0.36)
	c.draw_string(FUENTE_TITULO, base + Vector2(2, 2), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(0.1, 0.02, 0.02, 0.8 * alfa))
	c.draw_string(FUENTE_TITULO, base, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(COLOR_CREMA, alfa))
	for lado: float in [-1.0, 1.0]:
		estrella(c, Vector2(r.get_center().x + lado * (ancho / 2.0 + tam * 0.95), r.get_center().y), tam * 0.38, Color(COLOR_CREMA, alfa))


static func estrella(c: CanvasItem, centro: Vector2, radio: float, color: Color) -> void:
	var p := PackedVector2Array()
	for i in 10:
		p.append(centro + Vector2.UP.rotated(i * PI / 5.0) * radio * (1.0 if i % 2 == 0 else 0.42))
	c.draw_colored_polygon(p, color)
