extends RefCounted
## Aspecto común de los menús (principal, pausa, opciones y créditos):
## colores, botones y paneles. Si quieres cambiar los colores de todos los
## menús a la vez, cámbialos aquí.

## Fuentes (Google Fonts, licencia OFL; ver CREDITOS.md):
## Russo One para los menús, Bungee para el logo y Press Start 2P para la pantalla de carga.
## (El HUD y el inventario usan VT323: es la fuente por defecto, en assets/tema.tres.)
const FUENTE_TITULO := preload("res://assets/fuentes/RussoOne-Regular.ttf")
const FUENTE_BOTON := preload("res://assets/fuentes/RussoOne-Regular.ttf")
const FUENTE_TEXTO := preload("res://assets/fuentes/RussoOne-Regular.ttf")
const FUENTE_LOGO := preload("res://assets/fuentes/Bungee-Regular.ttf")
const FUENTE_CARGA := preload("res://assets/fuentes/PressStart2P-Regular.ttf")

const COLOR_TEXTO := Color(0.93, 0.87, 0.75)
const COLOR_TEXTO_APAGADO := Color(0.62, 0.6, 0.55)
const COLOR_ACENTO := Color(0.86, 0.32, 0.16)  # naranja óxido: el botón elegido
const COLOR_PANEL := Color(0.08, 0.075, 0.07, 0.92)
const COLOR_BORDE := Color(0.45, 0.36, 0.25)


static func caja(fondo: Color, borde: Color, grosor: int, margen_h: int, margen_v: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fondo
	s.border_color = borde
	s.set_border_width_all(grosor)
	s.set_corner_radius_all(6)
	s.corner_detail = 1  # esquinas cortadas en diagonal (chaflán), no redondas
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
	b.add_theme_font_size_override("font_size", 22)
	b.add_theme_font_override("font", FUENTE_BOTON)
	b.add_theme_color_override("font_color", COLOR_TEXTO)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_hover_pressed_color", Color.WHITE)
	var normal := caja(Color(0.1, 0.09, 0.085, 0.75), Color(0.3, 0.25, 0.2, 0.8), 1, 18, 6)
	var elegido := caja(Color(0.32, 0.12, 0.06, 0.92), COLOR_ACENTO, 2, 18, 6)
	elegido.border_width_left = 6  # una barra a la izquierda marca el botón elegido
	b.add_theme_stylebox_override("normal", normal)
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
	var t := etiqueta(titulo, 32, COLOR_TEXTO)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(t)
	return [centro, columna]
