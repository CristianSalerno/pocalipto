extends CanvasLayer
## Muestra una página de cómic entera, con todas las viñetas a la vez (van apareciendo muy seguido).
## El juego se para mientras tanto. E, Intro o Espacio: seguir · Esc: saltar.
## Al terminar emite "terminada".

signal terminada

const Vinetas = preload("res://datos/vinetas.gd")
const SEGUNDOS_PAGINA := 11.0  # lo que se queda en pantalla si no pulsas nada

var datos: Dictionary
var textura: Texture2D
var paso := -1  # -1 = aún no; 0 = la página a la vista
var tiempo := 0.0
var fondo: ColorRect
var marco: Panel
var dibujo: TextureRect
var pista: Label
var _antes_pausado := false
var _vinetas: Array[TextureRect] = []
var _todas_a_la_vista := 0.0  # segundos hasta que ha salido la última viñeta


func abrir(clave: String) -> void:
	datos = Vinetas.VINETAS[clave]
	textura = load(datos["imagen"])
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_antes_pausado = get_tree().paused
	get_tree().paused = not Red.activa()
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
	pista.text = "E / Enter: continue    ·    Esc: skip"
	pista.add_theme_font_size_override("font_size", 20)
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
	if paso > 0:
		_cerrar()
		return
	# La página entera de golpe (como un cómic de verdad): lo más grande que quepa en pantalla
	var region := Rect2(Vector2.ZERO, textura.get_size())
	var pantalla := get_viewport().get_visible_rect().size
	var cabe := minf((pantalla.x - 80) / region.size.x, (pantalla.y - 110) / region.size.y)
	var tam := region.size * cabe
	var pos := (pantalla - tam) / 2.0 - Vector2(0, 14)
	var borde := 8.0
	marco.position = pos - Vector2(borde, borde)
	marco.size = tam + Vector2(borde, borde) * 2.0
	marco.pivot_offset = marco.size / 2.0
	marco.scale = Vector2(0.96, 0.96)
	marco.modulate.a = 0.0
	dibujo.visible = false  # en su lugar, cada viñeta por separado (para que vayan apareciendo)
	var t := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(marco, "scale", Vector2.ONE, 0.4)
	t.tween_property(marco, "modulate:a", 1.0, 0.3)
	# Las viñetas aparecen una detrás de otra, muy seguido, con un pequeño "pop"
	var paneles: Array = datos["paneles"]
	for k in paneles.size():
		var r: Rect2 = paneles[k]
		var atlas := AtlasTexture.new()
		atlas.atlas = textura
		atlas.region = r
		var v := TextureRect.new()
		v.texture = atlas
		v.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		v.stretch_mode = TextureRect.STRETCH_SCALE
		v.position = Vector2(borde, borde) + r.position * cabe
		v.size = r.size * cabe
		v.pivot_offset = v.size / 2.0
		v.modulate.a = 0.0
		v.scale = Vector2(0.9, 0.9)
		marco.add_child(v)
		_vinetas.append(v)
		var tv := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tv.tween_property(v, "modulate:a", 1.0, 0.2).set_delay(0.2 + k * 0.16)
		tv.tween_property(v, "scale", Vector2.ONE, 0.3).set_delay(0.2 + k * 0.16)
	_todas_a_la_vista = 0.2 + (paneles.size() - 1) * 0.16 + 0.3


func _process(delta: float) -> void:
	if datos.is_empty():
		return
	tiempo += delta
	# Se cierra sola al rato (o antes con E / Intro)
	if tiempo > SEGUNDOS_PAGINA:
		_siguiente()


func _input(evento: InputEvent) -> void:
	# Mando: ✕ pasa a la siguiente viñeta, ○ cierra el cómic
	if evento is InputEventJoypadButton and evento.pressed:
		get_viewport().set_input_as_handled()
		if evento.button_index == JOY_BUTTON_B:
			_cerrar()
		elif evento.button_index == JOY_BUTTON_A:
			_seguir()
		return
	if not evento is InputEventKey or not evento.pressed or evento.echo:
		return
	get_viewport().set_input_as_handled()
	if evento.keycode == KEY_ESCAPE:
		_cerrar()
	elif evento.keycode in [KEY_E, KEY_ENTER, KEY_SPACE, KEY_KP_ENTER]:
		_seguir()


## E / Intro: si todavía no han salido todas las viñetas, salen ya todas; si ya están, se cierra.
func _seguir() -> void:
	if tiempo < _todas_a_la_vista:
		for v in _vinetas:
			v.modulate.a = 1.0
			v.scale = Vector2.ONE
		tiempo = _todas_a_la_vista
		return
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
