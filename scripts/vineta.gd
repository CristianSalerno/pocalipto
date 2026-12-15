extends CanvasLayer
## Muestra una página de cómic viñeta a viñeta (como si la leyeras) y al final la página entera.
## El juego se para mientras tanto. E, Intro o Espacio: siguiente viñeta · Esc: saltar.
## Al terminar emite "terminada".

signal terminada

const Vinetas = preload("res://datos/vinetas.gd")
const SEGUNDOS_POR_VINETA := 3.2

var datos: Dictionary
var textura: Texture2D
var paso := -1  # -1 = aún no; 0..n-1 = cada viñeta; n = la página entera
var tiempo := 0.0
var fondo: ColorRect
var marco: Panel
var dibujo: TextureRect
var pista: Label
var _antes_pausado := false


func abrir(clave: String) -> void:
	datos = Vinetas.VINETAS[clave]
	textura = load(datos["imagen"])
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_antes_pausado = get_tree().paused
	get_tree().paused = true
	fondo = ColorRect.new()
	fondo.color = Color(0.03, 0.03, 0.035, 0.0)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	marco = Panel.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.97, 0.95, 0.9)
	estilo.set_corner_radius_all(3)
	estilo.shadow_color = Color(0, 0, 0, 0.6)
	estilo.shadow_size = 18
	marco.add_theme_stylebox_override("panel", estilo)
	add_child(marco)
	dibujo = TextureRect.new()
	dibujo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dibujo.stretch_mode = TextureRect.STRETCH_SCALE
	marco.add_child(dibujo)
	pista = Label.new()
	pista.text = "E / Intro: seguir    ·    Esc: saltar"
	pista.add_theme_font_size_override("font_size", 15)
	pista.modulate = Color(1, 1, 1, 0.6)
	pista.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	pista.offset_top = -40
	pista.offset_left = -200
	pista.offset_right = 200
	pista.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(pista)
	create_tween().tween_property(fondo, "color:a", 0.92, 0.6)
	_siguiente()


func _siguiente() -> void:
	paso += 1
	tiempo = 0.0
	var paneles: Array = datos["paneles"]
	if paso > paneles.size():
		_cerrar()
		return
	var region: Rect2 = Rect2(Vector2.ZERO, textura.get_size()) if paso == paneles.size() else paneles[paso]
	var atlas := AtlasTexture.new()
	atlas.atlas = textura
	atlas.region = region
	dibujo.texture = atlas
	# Tamaño en pantalla: lo más grande que quepa, dejando margen
	var pantalla := get_viewport().get_visible_rect().size
	var cabe := minf((pantalla.x - 120) / region.size.x, (pantalla.y - 120) / region.size.y)
	var tam := region.size * cabe
	var pos := (pantalla - tam) / 2.0
	var borde := 8.0
	marco.position = pos - Vector2(borde, borde)
	marco.size = tam + Vector2(borde, borde) * 2.0
	dibujo.position = Vector2(borde, borde)
	dibujo.size = tam
	# Entra con un pequeño zoom y aparece
	marco.pivot_offset = marco.size / 2.0
	marco.scale = Vector2(0.94, 0.94)
	marco.modulate.a = 0.0
	var t := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(marco, "scale", Vector2.ONE, 0.45)
	t.tween_property(marco, "modulate:a", 1.0, 0.3)


func _process(delta: float) -> void:
	if datos.is_empty():
		return
	tiempo += delta
	var ultima: bool = paso == datos["paneles"].size()
	# Se pasa sola (la página entera espera un poco más)
	if tiempo > (SEGUNDOS_POR_VINETA * 1.8 if ultima else SEGUNDOS_POR_VINETA):
		_siguiente()


func _input(evento: InputEvent) -> void:
	# Mando: ✕ pasa a la siguiente viñeta, ○ cierra el cómic
	if evento is InputEventJoypadButton and evento.pressed:
		get_viewport().set_input_as_handled()
		if evento.button_index == JOY_BUTTON_B:
			_cerrar()
		elif evento.button_index == JOY_BUTTON_A and tiempo > 0.25:
			_siguiente()
		return
	if not evento is InputEventKey or not evento.pressed or evento.echo:
		return
	get_viewport().set_input_as_handled()
	if evento.keycode == KEY_ESCAPE:
		_cerrar()
	elif evento.keycode in [KEY_E, KEY_ENTER, KEY_SPACE, KEY_KP_ENTER] and tiempo > 0.25:
		_siguiente()


func _cerrar() -> void:
	if datos.is_empty():
		return
	datos = {}
	var t := create_tween().set_parallel(true)
	t.tween_property(fondo, "color:a", 0.0, 0.4)
	t.tween_property(marco, "modulate:a", 0.0, 0.3)
	t.tween_property(pista, "modulate:a", 0.0, 0.3)
	t.chain().tween_callback(func():
		get_tree().paused = _antes_pausado
		terminada.emit()
		queue_free())
