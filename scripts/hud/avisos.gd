extends VBoxContainer
## AVISOS (toasts) del HUD nuevo: a la izquierda, a media altura. Cosas que acaban de pasar
## ("Tree chopped! (+5 wood)", "The infected broke your door!").
##   - Se apilan (el más nuevo abajo), como mucho MAXIMO a la vez: si llega otro, el más viejo se va.
##   - Cada uno se va solo. Los de "peligro" duran más.
##   - Si llega el mismo texto que uno que aún se ve, no se duplica: se renueva y pone "×2", "×3"...
##   - El tipo cambia el icono y el color: "info", "bien", "peligro", "botin" y "voz" (alguien habla,
##     la radio). Ver tipo_de() en scripts/hud/hud_papel.gd para cómo se adivina si no viene.
## Al irse, el aviso se desvanece y luego su hueco se cierra suave (los de abajo no saltan).

const Estilo = preload("res://scripts/hud/estilo_papel.gd")
const Iconos = preload("res://scripts/hud/iconos_tinta.gd")

const MAXIMO := 4
const ANCHO_MAX := 400.0
const TAM := 16
const COLORES := {
	"info": Estilo.TINTA_CLARA,
	"bien": Estilo.BIEN,
	"peligro": Estilo.PELIGRO,
	"botin": Estilo.AVISO,
	"voz": Color(0.78, 0.86, 1.0),
	"telefono": Color(0.72, 0.9, 0.62),  # los avisos del celular (verde de su pantalla)
}

var _fondo: StyleBoxFlat
var _fuente: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 0)
	_fondo = Estilo.caja_mancha(8, 0)
	_fondo.content_margin_left = 8
	_fondo.content_margin_right = 12
	_fondo.content_margin_top = 4
	_fondo.content_margin_bottom = 4
	_fuente = Estilo.fuente(Estilo.FUENTE_HUD)


func agregar(texto: String, segundos: float, tipo: String) -> void:
	if texto.strip_edges() == "":
		return
	# ¿Ya se ve el mismo texto? Se renueva en vez de repetirlo
	for hueco in get_children():
		if hueco.get_meta("texto", "") == texto and not hueco.get_meta("saliendo", false):
			var n: int = hueco.get_meta("veces", 1) + 1
			hueco.set_meta("veces", n)
			var lbl: Label = hueco.get_meta("etiqueta")
			lbl.text = texto + "  ×%d" % n
			_programar_salida(hueco, segundos)
			var panel: Control = hueco.get_meta("panel")
			panel.modulate = Color(1.3, 1.3, 1.3, 1.0)
			create_tween().tween_property(panel, "modulate", Color.WHITE, 0.3)
			return
	# Demasiados: el más viejo se va ya
	var vivos := get_children().filter(func(h): return not h.get_meta("saliendo", false))
	if vivos.size() >= MAXIMO:
		_irse(vivos[0])
	_crear(texto, segundos, tipo)


func _crear(texto: String, segundos: float, tipo: String) -> void:
	var color: Color = COLORES.get(tipo, Estilo.TINTA_CLARA)
	var hueco := Control.new()  # reserva el sitio (se encoge al irse)
	hueco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hueco.clip_contents = true
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _fondo)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 6)
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(fila)
	var icono := Control.new()
	icono.custom_minimum_size = Vector2(18, 18)
	icono.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icono.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icono.draw.connect(func(): Iconos.dibujar(icono, tipo, Vector2(9, 9), 16.0, color))
	fila.add_child(icono)
	var lbl := Label.new()
	lbl.text = texto
	lbl.add_theme_font_override("font", _fuente)
	lbl.add_theme_font_size_override("font_size", TAM)
	lbl.add_theme_color_override("font_color", Estilo.TINTA_CLARA if tipo == "info" else Estilo.TINTA_CLARA.lerp(color, 0.35))
	lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if _fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, TAM).x > ANCHO_MAX:
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.custom_minimum_size.x = ANCHO_MAX
	fila.add_child(lbl)
	hueco.add_child(panel)
	hueco.set_meta("texto", texto)
	hueco.set_meta("etiqueta", lbl)
	hueco.set_meta("panel", panel)
	add_child(hueco)
	# El hueco sigue el tamaño del aviso (más un respiro entre avisos)
	var ajustar := func():
		if not hueco.get_meta("saliendo", false):
			hueco.custom_minimum_size = panel.get_combined_minimum_size() + Vector2(0, 5)
	panel.minimum_size_changed.connect(ajustar)
	ajustar.call()
	# Entra desde la izquierda con fundido
	panel.modulate.a = 0.0
	panel.position.x = -24.0
	var t := hueco.create_tween().set_parallel(true)
	t.tween_property(panel, "modulate:a", 1.0, Estilo.SEGUNDOS_APARECER * 1.5)
	t.tween_property(panel, "position:x", 0.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_programar_salida(hueco, segundos)


func _programar_salida(hueco: Control, segundos: float) -> void:
	# La espera va en un tween del propio aviso: si el aviso se quita antes, se va con él
	if hueco.has_meta("tween_salida"):
		var anterior: Tween = hueco.get_meta("tween_salida")
		if anterior and anterior.is_valid():
			anterior.kill()
	var t := hueco.create_tween()
	t.tween_interval(segundos)
	t.tween_callback(_irse.bind(hueco))
	hueco.set_meta("tween_salida", t)


func _irse(hueco: Control) -> void:
	if hueco.get_meta("saliendo", false):
		return
	hueco.set_meta("saliendo", true)
	var panel: Control = hueco.get_meta("panel")
	var t := hueco.create_tween()
	t.tween_property(panel, "modulate:a", 0.0, Estilo.SEGUNDOS_IRSE)
	t.tween_property(hueco, "custom_minimum_size:y", 0.0, 0.2).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(hueco.queue_free)


## Quita todos (por ejemplo al morir).
func limpiar() -> void:
	for h in get_children():
		_irse(h)
