extends Control
## ELEGIR EL DECRETO (la dificultad) al empezar una partida nueva: los siete afiches en fila, los cerrados envueltos
## y con el sello "CLASSIFIED". Se abre uno ganando la partida con el anterior (scripts/3d/campana/decretos.gd).
## Izquierda/derecha (A/D, cruceta, palanca o ratón): cambiar · Intro/A o clic en el elegido: firmar · Esc/B: volver.

signal elegido
signal cancelado

const Estilo = preload("res://scripts/menus/estilo_menu.gd")
const Datos = preload("res://datos/campana.gd")
const Decretos = preload("res://scripts/3d/campana/decretos.gd")
const CREMA := Color("e6d9b8")
const ROJO := Color("a8261c")

var cual := 0
var _afiches: Array[TextureRect] = []
var _titulo: Label
var _frase: Label
var _efecto: Label
var _firmar: Button
var _volver: Button
var _sello: Label
var _botones: HBoxContainer
var _s: AudioStreamPlayer
var _tiembla := 0.0
var _firmado := false
var _primera := true
var _lee := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fondo := ColorRect.new()
	fondo.color = Color(0.055, 0.045, 0.04, 0.94)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	_s = AudioStreamPlayer.new()
	add_child(_s)
	var arriba := _letra("CHOOSE A DECREE", "RussoOne-Regular", 40, CREMA)
	arriba.name = "Arriba"
	var sub := _letra("Finish the plan under one decree and the next one will be declassified.", "ChakraPetch-SemiBold", 17, Color(CREMA, 0.6))
	sub.name = "Sub"
	for i in Datos.DECRETOS.size():
		var d: Dictionary = Datos.DECRETOS[i]
		var a := TextureRect.new()
		a.texture = load("res://assets/campana/decretos/%s.jpg" % (d.id if Decretos.abierto(d.id) else "clasificado"))
		a.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		a.stretch_mode = TextureRect.STRETCH_SCALE
		a.mouse_filter = Control.MOUSE_FILTER_STOP
		a.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		a.gui_input.connect(_raton.bind(i))
		add_child(a)
		_afiches.append(a)
		if Decretos.abierto(d.id):
			cual = i  # de entrada, el más alto que tengas abierto
		if d.id in Ajustes.decretos_ganados:
			var f := _letra("FULFILLED", "RussoOne-Regular", 20, ROJO)
			f.reparent(a)
			f.name = "Cumplido"
			var caja := StyleBoxFlat.new()
			caja.bg_color = Color(CREMA, 0.9)
			caja.border_color = ROJO
			caja.set_border_width_all(3)
			caja.content_margin_left = 8
			caja.content_margin_right = 8
			f.add_theme_stylebox_override("normal", caja)
			f.rotation = -0.16
	_titulo = _letra("", "RussoOne-Regular", 30, CREMA)
	_frase = _letra("", "PatrickHand-Regular", 23, Color(CREMA, 0.85))
	_efecto = _letra("", "ChakraPetch-SemiBold", 19, Color("c98f2b"))
	_botones = HBoxContainer.new()
	_botones.add_theme_constant_override("separation", 18)
	add_child(_botones)
	_volver = Estilo.boton("Back", 170)
	_volver.pressed.connect(func(): cancelado.emit())
	_botones.add_child(_volver)
	_firmar = Estilo.boton("Sign it", 260)
	_firmar.pressed.connect(_firma)
	_botones.add_child(_firmar)
	for b: Button in [_volver, _firmar]:  # izquierda y derecha son para los afiches; arriba y abajo cambian de botón
		b.focus_neighbor_left = b.get_path()
		b.focus_neighbor_right = b.get_path()
	_volver.focus_neighbor_bottom = _firmar.get_path()
	_volver.focus_neighbor_top = _firmar.get_path()
	_firmar.focus_neighbor_top = _volver.get_path()
	_firmar.focus_neighbor_bottom = _volver.get_path()
	_sello = _letra("APPROVED", "RussoOne-Regular", 54, ROJO)
	var s := StyleBoxFlat.new()
	s.bg_color = Color(CREMA, 0.88)
	s.border_color = ROJO
	s.set_border_width_all(6)
	s.set_content_margin_all(10)
	_sello.add_theme_stylebox_override("normal", s)
	_sello.visible = false
	_sello.z_index = 10
	_firmar.grab_focus()
	_poner(cual, true)


func _letra(texto: String, fuente: String, tam: int, color: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", load("res://assets/fuentes/%s.ttf" % fuente))
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	add_child(l)
	return l


func _sonar(clave: String, vol: float) -> void:
	_s.stream = load("res://assets/audio/mundo/campana/%s.ogg" % clave)
	_s.volume_db = vol
	_s.play()


func _poner(i: int, callado := false) -> void:
	cual = posmod(i, Datos.DECRETOS.size())
	var d: Dictionary = Datos.DECRETOS[cual]
	var si := Decretos.abierto(d.id)
	_titulo.text = "%s  ·  %s" % [d.numero, d.titulo if si else "CLASSIFIED"]
	_frase.text = d.frase if si else "You are not authorised to know what you are not authorised to know."
	_efecto.text = d.efecto if si else "Finish the plan under \"%s\" first." % Datos.DECRETOS[cual - 1].titulo
	if not si and not Decretos.abierto(Datos.DECRETOS[cual - 1].id):
		_efecto.text = "Finish the previous decree first. Its name is also classified."
	_firmar.disabled = false
	_firmar.modulate.a = 1.0 if si else 0.45
	for k in _afiches.size():
		_afiches[k].z_index = 5 - absi(k - cual)
	if not callado:
		_sonar("papel", -14.0)


func _raton(e: InputEvent, i: int) -> void:
	if e is InputEventMouseButton and e.pressed and not _firmado:
		if e.button_index == MOUSE_BUTTON_LEFT:
			if i == cual:
				_firma()
			else:
				_poner(i)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_poner(cual + 1)
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_poner(cual - 1)
		_firmar.grab_focus()


func _input(e: InputEvent) -> void:
	if _firmado:
		return
	if e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		cancelado.emit()
		return
	var paso := 0
	var tecla: int = e.physical_keycode if e is InputEventKey and e.pressed and not e.echo else 0
	if e.is_action_pressed("ui_right") or tecla == KEY_D:
		paso = 1
	elif e.is_action_pressed("ui_left") or tecla == KEY_A:
		paso = -1
	if paso != 0:
		get_viewport().set_input_as_handled()
		if e is InputEventJoypadMotion:  # (la palanca manda muchos avisos seguidos)
			if Time.get_ticks_msec() < _lee:
				return
			_lee = Time.get_ticks_msec() + 220.0
		_poner(cual + paso)


func _firma() -> void:
	if _firmado:
		return
	var d: Dictionary = Datos.DECRETOS[cual]
	if not Decretos.abierto(d.id):
		_tiembla = 0.4
		_sonar("banco_1", -8.0)
		return
	_firmado = true
	Ajustes.decreto = d.id
	_sonar("sello", -3.0)
	_sello.visible = true
	_sello.reset_size()
	_sello.pivot_offset = _sello.size / 2.0
	_sello.rotation = -0.2
	_sello.position = _afiches[cual].position + (_afiches[cual].size - _sello.size) / 2.0
	_sello.scale = Vector2(2.2, 2.2)
	_sello.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(_sello, "scale", Vector2.ONE, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(_sello, "modulate:a", 1.0, 0.08)
	t.tween_interval(0.75)
	t.tween_callback(func(): elegido.emit())


func _process(delta: float) -> void:
	var v := size
	var k := minf(v.x / 1600.0, v.y / 900.0)  # todo está medido para 1600 x 900
	_tiembla = maxf(0.0, _tiembla - delta)
	_centrar(get_node("Arriba"), 34 * k, 40, k)
	_centrar(get_node("Sub"), 90 * k, 17, k)
	var alto := 470.0 * k
	var medio := 370.0 * k
	var paz := 1.0 if _primera else 1.0 - exp(-delta * 13.0)
	for i in _afiches.size():
		var a := _afiches[i]
		var d := i - cual
		var h := alto * (1.0 if d == 0 else 0.60 - 0.035 * (absi(d) - 1))
		var x := v.x / 2.0
		for j in range(1, absi(d) + 1):
			x += signf(d) * k * (292.0 if j == 1 else 196.0 - j * 8.0)
		var tam := Vector2(h * 2.0 / 3.0, h)
		var donde := Vector2(x, medio) - tam / 2.0
		if d == 0:
			donde.x += sin(_tiembla * 60.0) * _tiembla * 40.0
		a.size = a.size.lerp(tam, paz)
		a.position = a.position.lerp(donde, 1.0 if d == 0 and _tiembla > 0.0 else paz)
		a.modulate = a.modulate.lerp(Color.WHITE if d == 0 else Color(0.5, 0.48, 0.46), paz)
		var f: Label = a.get_node_or_null("Cumplido")
		if f:
			f.position = Vector2(a.size.x * 0.08, a.size.y * 0.60)
			f.scale = Vector2.ONE * a.size.y / 470.0 * 1.25
	_primera = false
	_centrar(_titulo, 628 * k, 30, k)
	_centrar(_frase, 678 * k, 23, k)
	_centrar(_efecto, 716 * k, 19, k)
	_botones.position = Vector2((v.x - _botones.size.x) / 2.0, 776 * k)


func _centrar(l: Label, y: float, tam: int, k: float) -> void:
	l.add_theme_font_size_override("font_size", maxi(12, roundi(tam * k)))
	l.position = Vector2(0, y)
	l.size = Vector2(size.x, 0)
