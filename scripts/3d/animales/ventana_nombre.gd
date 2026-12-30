extends CanvasLayer
## CERTIFICADO DE CAMARADERÍA: el papel donde le pones nombre a tu perro (o al loro).
## Enter o el botón = firmar. Esc = el nombre que propone el Estado.

signal firmado(nombre: String)

const PAPEL := Color("e6d9b8")
const ROJO := Color("a8261c")
const TINTA := Color("2c241b")
const NOMBRES := ["Sputnik", "Comrade", "Pushok", "Laika II", "Borscht", "Kasha", "Tovarisch", "Kopek", "Pelmen", "Bublik",
	"Tractor", "Pravda", "Samovar", "Quota", "Barbos", "Ryzhik", "Zhuchka", "Vodka", "Blini", "Sharik"]

var mundo: Node3D
var especie := "perro_mestizo"
var pelaje := 0
var raza := "DOG"
var _campo: LineEdit
var _cerrada := false


func _ready() -> void:
	layer = 6
	add_to_group("dialogo_abierto")
	mundo.jugador.puede_moverse = false
	var fuente: Font = load("res://assets/fuentes/Pocalipto-Cartilla.ttf")
	var mano: Font = load("res://assets/fuentes/PatrickHand-Regular.ttf") if ResourceLoader.exists("res://assets/fuentes/PatrickHand-Regular.ttf") else fuente
	var sombra := ColorRect.new()
	sombra.color = Color(0, 0, 0, 0.42)
	sombra.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(sombra)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var hoja := PanelContainer.new()
	var e := StyleBoxFlat.new()
	e.bg_color = PAPEL
	e.border_color = ROJO
	e.set_border_width_all(5)
	e.set_content_margin_all(26)
	e.shadow_color = Color(0, 0, 0, 0.5)
	e.shadow_size = 16
	hoja.add_theme_stylebox_override("panel", e)
	hoja.custom_minimum_size = Vector2(760, 0)
	hoja.rotation_degrees = -0.8
	centro.add_child(hoja)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	hoja.add_child(col)
	col.add_child(_letra("PEOPLE'S COMMISSARIAT OF STRAY AFFAIRS  ·  FORM 1917-D", 15, TINTA.lightened(0.25), fuente))
	col.add_child(_letra("CERTIFICATE OF COMRADESHIP", 34, ROJO, fuente))
	var raya := ColorRect.new()
	raya.color = ROJO
	raya.custom_minimum_size.y = 3
	col.add_child(raya)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 24)
	col.add_child(fila)
	fila.add_child(_foto())
	var der := VBoxContainer.new()
	der.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	der.add_theme_constant_override("separation", 10)
	fila.add_child(der)
	var texto := _letra("The bearer, one %s, having eaten from your hand, is hereby released from the condition of STRAY and assigned to you. From each according to its bark, to each according to its hunger.\nThis bond is dissolved only by death." % raza, 21, TINTA, mano)
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.custom_minimum_size.x = 440
	der.add_child(texto)
	der.add_child(_letra("NAME OF THE COMRADE", 14, ROJO, fuente))
	_campo = LineEdit.new()
	_campo.max_length = 16
	_campo.text = NOMBRES.pick_random()
	_campo.select_all_on_focus = true
	_campo.add_theme_font_override("font", mano)
	_campo.add_theme_font_size_override("font_size", 38)
	_campo.add_theme_color_override("font_color", TINTA)
	_campo.add_theme_color_override("caret_color", ROJO)
	_campo.add_theme_color_override("selection_color", Color(ROJO, 0.3))
	_campo.add_theme_color_override("font_selected_color", TINTA)
	var linea := StyleBoxFlat.new()
	linea.bg_color = Color(1, 1, 1, 0.22)
	linea.border_color = TINTA
	linea.border_width_bottom = 2
	linea.set_content_margin_all(6)
	for n in ["normal", "focus"]:
		_campo.add_theme_stylebox_override(n, linea)
	der.add_child(_campo)
	_campo.text_submitted.connect(func(_t: String) -> void: _firmar())
	var botones := HBoxContainer.new()
	botones.add_theme_constant_override("separation", 12)
	der.add_child(botones)
	botones.add_child(_boton("LET THE STATE DECIDE", Color(0, 0, 0, 0.08), TINTA, fuente, func() -> void:
		_campo.text = NOMBRES.pick_random()
		_campo.grab_focus()
		_campo.select_all()))
	botones.add_child(_boton("STAMP IT  ⏎", ROJO, PAPEL, fuente, _firmar))
	hoja.pivot_offset = Vector2(380, 180)
	hoja.scale = Vector2(0.92, 0.92)
	hoja.modulate.a = 0.0
	var t := create_tween().set_parallel()
	t.tween_property(hoja, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(hoja, "modulate:a", 1.0, 0.15)
	_campo.grab_focus.call_deferred()


func _letra(texto: String, tam: int, color: Color, fuente: Font) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_override("font", fuente)
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	return l


func _boton(texto: String, fondo: Color, letra: Color, fuente: Font, al: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.add_theme_font_override("font", fuente)
	b.add_theme_font_size_override("font_size", 17)
	for n in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(n, letra)
	for n in ["normal", "hover", "pressed", "focus"]:
		var e := StyleBoxFlat.new()
		e.bg_color = fondo.lightened(0.12) if n == "hover" else fondo
		e.border_color = letra if fondo.a < 0.5 else ROJO
		e.set_border_width_all(2)
		e.set_content_margin_all(9)
		b.add_theme_stylebox_override(n, e)
	b.pressed.connect(al)
	return b


## Foto de carné: el mismo perro, en su propio mundito.
func _foto() -> Control:
	var marco := PanelContainer.new()
	var e := StyleBoxFlat.new()
	e.bg_color = Color("8fb0b5")
	e.border_color = Color.WHITE
	e.set_border_width_all(6)
	marco.add_theme_stylebox_override("panel", e)
	marco.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var foto := TextureRect.new()  # la foto se dibuja al triple y se achica: así el pelo queda suave
	foto.custom_minimum_size = Vector2(220, 260)
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	marco.add_child(foto)
	var vista := SubViewport.new()
	vista.own_world_3d = true
	vista.size = Vector2i(660, 780)
	vista.msaa_3d = Viewport.MSAA_4X
	vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	marco.add_child(vista)
	foto.texture = vista.get_texture()
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color("8fb0b5")
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color(0.8, 0.85, 0.9)
	amb.environment.ambient_light_energy = 0.4
	amb.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	vista.add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-38, 150, 0)
	sol.light_energy = 1.05
	vista.add_child(sol)
	var bicho := ModeloAnimal.new()
	vista.add_child(bicho)
	bicho.preparar(especie, pelaje, false, 1)
	bicho.poner("sentado" if especie != "loro" else "quieto", 0.0)
	bicho.gestos.triste = 0.35
	bicho.gestos.jadeo = 0.6
	bicho.gestos.ladeo = 0.6
	bicho.gestos.cola = 0.6
	var alto: float = bicho.medidas.alto
	var cam := Camera3D.new()
	cam.fov = 25
	vista.add_child(cam)
	var h: Array = bicho.medidas.hocico
	cam.look_at_from_position(Vector3(alto * 0.45, alto * 1.15, -float(bicho.medidas.largo) * 0.5 - alto * 2.1), Vector3(0, alto * 0.86, -absf(float(h[1])) * 0.55))
	cam.make_current()
	return marco


func _input(evento: InputEvent) -> void:
	if evento.is_action_pressed("pausa") or evento is InputEventKey and evento.pressed and evento.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_firmar()


func _firmar() -> void:
	if _cerrada:
		return
	_cerrada = true
	var n := _campo.text.strip_edges()
	if n == "":
		n = NOMBRES.pick_random()
	mundo.jugador.puede_moverse = true
	firmado.emit(n)
	queue_free()
