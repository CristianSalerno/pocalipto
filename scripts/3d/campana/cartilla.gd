extends CanvasLayer
## La cartilla de cuotas: a la izquierda el afiche del decreto de esta partida, a la derecha la lista con sus sellos.
## Se cierra con E, 0, Esc, Espacio o un clic.

const Datos = preload("res://datos/campana.gd")
const Decretos = preload("res://scripts/3d/campana/decretos.gd")
const TINTA := Color("2b2620")
const ROJO := Color("a8261c")
const PAPEL := Color("e6d9b8")

var cuotas: CanvasLayer
var _edad := 0.0


func _ready() -> void:
	layer = 7
	add_to_group("dialogo_abierto")
	cuotas.mundo.jugador.puede_moverse = false
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.55)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	var medio := CenterContainer.new()
	medio.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(medio)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 0)
	medio.add_child(fila)
	var decreto := Datos.decreto(Decretos.activo())
	var afiche := TextureRect.new()
	afiche.texture = load("res://assets/campana/decretos/%s.jpg" % decreto.id)
	afiche.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	afiche.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	afiche.custom_minimum_size = Vector2(344, 516)
	fila.add_child(afiche)
	var hoja := PanelContainer.new()
	hoja.custom_minimum_size = Vector2(500, 516)
	var s := StyleBoxFlat.new()
	s.bg_color = PAPEL
	s.border_color = ROJO
	s.border_width_top = 8
	s.set_content_margin_all(26)
	hoja.add_theme_stylebox_override("panel", s)
	fila.add_child(hoja)
	var pila := VBoxContainer.new()
	pila.add_theme_constant_override("separation", 7)
	hoja.add_child(pila)
	pila.add_child(_letra("PERSONAL QUOTAS", "Pocalipto-Cartilla", 27, ROJO))
	pila.add_child(_letra("%s  ·  Day %d" % [decreto.numero, cuotas.mundo.reloj.dia], "PTSans-Bold", 15, Color(TINTA, 0.7)))
	pila.add_child(_raya())
	var toca: String = cuotas.siguiente().get("id", "")
	for c in cuotas.lista():
		pila.add_child(_cuota(c, cuotas.hechas.get(c.id, 0), c.id == toca))
	_poner_traje(pila)
	var hueco := Control.new()
	hueco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pila.add_child(hueco)
	pila.add_child(_raya())
	var yo: Vector3 = cuotas.mundo.jugador.global_position
	pila.add_child(_letra("The Plant: %s. Follow the smoke." % cuotas.modulo.rumbo(yo, cuotas.modulo.donde_planta()), "PatrickHand-Regular", 19, TINTA))
	pila.add_child(_letra(decreto.efecto, "PatrickHand-Regular", 17, Color(TINTA, 0.7)))
	fila.modulate.a = 0.0
	await get_tree().process_frame
	fila.pivot_offset = fila.size / 2.0
	fila.scale = Vector2(0.94, 0.94)
	var t := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(fila, "modulate:a", 1.0, 0.12)
	t.tween_property(fila, "rotation", -0.008, 0.25)
	t.tween_property(fila, "scale", Vector2.ONE, 0.25)


## Las siete piezas del traje de la planta: las que tienes, con un +; y dónde buscar la siguiente.
func _poner_traje(pila: VBoxContainer) -> void:
	var traje: Node = cuotas.traje()
	if traje == null:
		return
	pila.add_child(_raya())
	pila.add_child(_letra("PLANT SUIT  %d/%d" % [traje.cuantas(), traje.total()], "PTSans-Bold", 16, ROJO))
	var rejilla := GridContainer.new()
	rejilla.columns = 4
	rejilla.add_theme_constant_override("h_separation", 10)
	rejilla.add_theme_constant_override("v_separation", 0)
	pila.add_child(rejilla)
	for p in traje.Datos.PIEZAS:
		var ya: bool = traje.tiene(p.tipo)
		var l := _letra(("+ " if ya else "- ") + p.corto, "PatrickHand-Regular", 18, Color(TINTA, 1.0 if ya else 0.45))
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rejilla.add_child(l)
	pila.add_child(_letra("All of it. Wear it, and go armed." if traje.faltan().is_empty() else traje.pista(), "PatrickHand-Regular", 17, Color(TINTA, 0.8)))


func _raya() -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(TINTA, 0.5)
	r.custom_minimum_size = Vector2(0, 2)
	return r


func _letra(texto: String, fuente: String, tam: int, color: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", load("res://assets/fuentes/%s.ttf" % fuente))
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	return l


func _cuota(c: Dictionary, dia: int, toca: bool) -> Control:
	var f := HBoxContainer.new()
	f.add_theme_constant_override("separation", 12)
	var casilla := Control.new()
	casilla.custom_minimum_size = Vector2(24, 26)
	casilla.draw.connect(func():
		casilla.draw_rect(Rect2(2, 4, 19, 19), TINTA, false, 2.0)
		if dia > 0:
			casilla.draw_polyline([Vector2(4, 13), Vector2(10, 21), Vector2(25, 1)], ROJO, 3.5, true))
	f.add_child(casilla)
	var l := _letra(c.corto if toca else c.texto, "Pocalipto-Cartilla" if toca else "PTSans-Bold", 18, TINTA if toca else Color(TINTA, 0.45 if dia > 0 else 0.8))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	f.add_child(l)
	if dia > 0:
		f.add_child(_sello(dia))
	return f


func _sello(dia: int) -> Label:
	var l := _letra("DAY %d" % dia, "Pocalipto-Cartilla", 13, ROJO)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	var s := StyleBoxFlat.new()
	s.draw_center = false
	s.border_color = ROJO
	s.set_border_width_all(2)
	s.content_margin_left = 6
	s.content_margin_right = 6
	l.add_theme_stylebox_override("normal", s)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


func _process(delta: float) -> void:
	_edad += delta
	if _edad > 0.25 and ["interactuar", "rodar", "golpear", "cuotas"].any(func(a): return Input.is_action_just_pressed(a)):
		cerrar()


func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.is_action_pressed("ui_cancel"):  # (○ del mando ya se lee en _process)
		get_viewport().set_input_as_handled()
		cerrar()


func cerrar() -> void:
	if is_queued_for_deletion():
		return
	var muebles: Node = cuotas.mundo.modulo("muebles")
	if muebles == null or not muebles.sentado_en:  # (si estás sentado, sigues sentado)
		cuotas.mundo.jugador.puede_moverse = true
	queue_free()
