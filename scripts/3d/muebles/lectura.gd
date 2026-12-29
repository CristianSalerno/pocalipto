extends CanvasLayer
## Una hoja de papel en pantalla (cartas, formularios, diarios, manuales). Se cierra con E, Esc, Espacio o un clic.

const PAPEL := {"maquina": Color("e6d9b8"), "mano": Color("efe6cc"), "diario": Color("d6cfbb"), "rojo": Color("a8261c")}
const FUENTE := {"maquina": "VT323-Regular", "mano": "PatrickHand-Regular", "diario": "RussoOne-Regular", "rojo": "RussoOne-Regular"}

var mundo: Node
var nota: Array  # [título, texto, estilo]
var _edad := 0.0
var _hoja: Control


func _ready() -> void:
	layer = 7
	add_to_group("dialogo_abierto")
	if mundo:
		mundo.jugador.puede_moverse = false
	var estilo: String = nota[2] if nota.size() > 2 else "maquina"
	var tinta := Color("f2e6c8") if estilo == "rojo" else Color("2b2620")
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.55)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	var medio := CenterContainer.new()
	medio.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(medio)
	var hoja := PanelContainer.new()
	hoja.custom_minimum_size = Vector2(540, 380)
	var s := StyleBoxFlat.new()
	s.bg_color = PAPEL.get(estilo, PAPEL["maquina"])
	s.border_color = Color("a8261c") if estilo != "rojo" else Color("c98f2b")
	s.border_width_top = 10
	s.set_content_margin_all(38)
	s.shadow_color = Color(0, 0, 0, 0.5)
	s.shadow_size = 22
	s.shadow_offset = Vector2(6, 10)
	hoja.add_theme_stylebox_override("panel", s)
	medio.add_child(hoja)
	_hoja = hoja
	var pila := VBoxContainer.new()
	pila.add_theme_constant_override("separation", 18)
	hoja.add_child(pila)
	pila.add_child(_letra(nota[0], "RussoOne-Regular", 27, Color("a8261c") if estilo != "rojo" else tinta))
	var raya := ColorRect.new()
	raya.color = Color(tinta, 0.5)
	raya.custom_minimum_size = Vector2(0, 2)
	pila.add_child(raya)
	var cuerpo := _letra(nota[1], FUENTE.get(estilo, "VT323-Regular"), 25 if estilo in ["maquina", "mano"] else 18, tinta)
	cuerpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pila.add_child(cuerpo)
	var pie := _letra("E  ·  put it back", "ChakraPetch-SemiBold", 14, Color(tinta, 0.6))
	pie.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pila.add_child(pie)
	hoja.modulate.a = 0.0
	await get_tree().process_frame
	hoja.pivot_offset = hoja.size / 2.0
	hoja.rotation = -0.05
	hoja.scale = Vector2(0.92, 0.92)
	var t := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(hoja, "modulate:a", 1.0, 0.12)
	t.tween_property(hoja, "rotation", -0.012, 0.25)
	t.tween_property(hoja, "scale", Vector2.ONE, 0.25)


func _letra(texto: String, fuente: String, tam: int, color: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 464
	l.add_theme_font_override("font", load("res://assets/fuentes/%s.ttf" % fuente))
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	return l


func _process(delta: float) -> void:
	_edad += delta
	if _edad > 0.25 and (Input.is_action_just_pressed("interactuar") or Input.is_action_just_pressed("rodar") or Input.is_action_just_pressed("golpear")):
		cerrar()


func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.is_action_pressed("ui_cancel"):  # (○ del mando ya se lee en _process)
		get_viewport().set_input_as_handled()
		cerrar()


func cerrar() -> void:
	if is_queued_for_deletion():
		return
	if mundo:
		mundo.jugador.puede_moverse = true
	queue_free()
