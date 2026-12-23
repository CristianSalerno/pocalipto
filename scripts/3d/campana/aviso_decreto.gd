extends CanvasLayer
## "New decree unlocked": el afiche del decreto que se acaba de abrir entra por un lado, se queda un rato y se va.
## Cuelga de la raíz para que no lo tape ni lo borre la pantalla final de la planta.

const SEGUNDOS := 9.0

var decreto: Dictionary


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	var caja := PanelContainer.new()
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := StyleBoxFlat.new()
	s.bg_color = Color("e6d9b8")
	s.border_color = Color("a8261c")
	s.border_width_left = 8
	s.set_content_margin_all(12)
	s.content_margin_left = 20
	s.shadow_color = Color(0, 0, 0, 0.5)
	s.shadow_size = 14
	caja.add_theme_stylebox_override("panel", s)
	add_child(caja)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 16)
	caja.add_child(fila)
	var foto := TextureRect.new()
	foto.texture = load("res://assets/campana/decretos/%s.jpg" % decreto.id)
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	foto.custom_minimum_size = Vector2(110, 165)
	fila.add_child(foto)
	var pila := VBoxContainer.new()
	pila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_child(pila)
	for r in [["NEW DECREE UNLOCKED", 16, Color("a8261c")], [decreto.titulo, 25, Color("2b2620")], [decreto.efecto, 16, Color("2b2620")],
			["Choose it when you start a new game.", 14, Color(0.17, 0.15, 0.13, 0.65)]]:
		var l := Label.new()
		l.text = r[0]
		l.custom_minimum_size.x = 330
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_override("font", load("res://assets/fuentes/%s.ttf" % ("RussoOne-Regular" if r[1] >= 16 and r[0] != decreto.efecto else "ChakraPetch-SemiBold")))
		l.add_theme_font_size_override("font_size", r[1])
		l.add_theme_color_override("font_color", r[2])
		pila.add_child(l)
	var musica := AudioStreamPlayer.new()
	musica.stream = load("res://assets/audio/mundo/campana/fanfarria.ogg")
	musica.volume_db = -6.0
	add_child(musica)
	musica.play()
	await get_tree().process_frame
	var v := get_viewport().get_visible_rect().size
	caja.position = Vector2(v.x + 20, 40)
	var t := create_tween()
	t.tween_property(caja, "position:x", v.x - caja.size.x - 30, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(SEGUNDOS)
	t.tween_property(caja, "position:x", v.x + 20, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.tween_callback(queue_free)
