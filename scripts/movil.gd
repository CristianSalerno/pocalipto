extends CanvasLayer
## MÓVIL VIEJO (tipo los de tapa dura de antes): se saca y se guarda con la tecla M.
## En su pantallita verde se ve la hora, el día, el tiempo que hace y la batería.
## No hay cobertura, pero en la bandeja quedan mensajes que llegaron antes del apagón:
## pistas de que hay más gente viva. Con la tecla N se pasa al siguiente mensaje.

const VERDE := Color(0.62, 0.72, 0.52)  # luz de la pantalla
const TINTA := Color(0.1, 0.14, 0.08)  # letras de la pantalla
const MENSAJES := [
	["Unknown", "anyone alive? if u read this we're at the corner shop. bring water"],
	["Neighbour 3B", "Don't open the door to anyone. ANYONE. They're not themselves anymore"],
	["No name", "Camp at the north gas station. There's food. Come by day"],
	["Unknown", "the bikers take everything. careful with lights at night"],
	["Mum", "I love you. Hide and don't go out at night"],
]

var reloj: Node  # los pone el mundo
var clima: Node
var abierto := false
var mensaje := 0
var aparato: Control
var lbl_hora: Label
var lbl_dia: Label
var lbl_estado: Label
var lbl_mensaje: Label
var lbl_bateria: Label
## En primera persona el móvil se ve en la mano (en 3D): su dibujo se pinta en esta "pantalla"
## escondida y el mundo la pega en la cara del móvil 3D.
var pantalla_3d: SubViewport
var en_3d := false


func _ready() -> void:
	layer = 5
	aparato = Control.new()
	aparato.custom_minimum_size = Vector2(190, 400)
	aparato.size = Vector2(190, 400)
	aparato.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	aparato.position = Vector2(-1000, -1000)
	add_child(aparato)
	# Carcasa
	var carcasa := Panel.new()
	carcasa.size = aparato.size
	carcasa.add_theme_stylebox_override("panel", _caja(Color(0.2, 0.24, 0.3), Color(0.08, 0.09, 0.11), 34, 3))
	aparato.add_child(carcasa)
	var marco := Panel.new()
	marco.position = Vector2(16, 34)
	marco.size = Vector2(158, 150)
	marco.add_theme_stylebox_override("panel", _caja(Color(0.12, 0.13, 0.14), Color(0.05, 0.05, 0.06), 10, 2))
	aparato.add_child(marco)
	var marca := _texto("TOKO", 11, Color(0.75, 0.78, 0.82), Vector2(16, 14), 158)
	marca.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Pantalla verde
	var pantalla := Panel.new()
	pantalla.position = Vector2(26, 44)
	pantalla.size = Vector2(138, 112)
	pantalla.add_theme_stylebox_override("panel", _caja(VERDE, VERDE.darkened(0.3), 4, 1))
	aparato.add_child(pantalla)
	lbl_estado = _texto("", 10, TINTA, Vector2(30, 46), 130)
	lbl_bateria = _texto("", 10, TINTA, Vector2(30, 46), 130)
	lbl_bateria.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_hora = _texto("", 30, TINTA, Vector2(26, 58), 138)
	lbl_hora.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_dia = _texto("", 11, TINTA, Vector2(26, 96), 138)
	lbl_dia.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_mensaje = _texto("", 9, TINTA, Vector2(30, 112), 130)
	lbl_mensaje.autowrap_mode = TextServer.AUTOWRAP_WORD
	lbl_mensaje.size.y = 42
	lbl_mensaje.clip_text = true
	# Botones de debajo de la pantalla y teclado numérico
	for i in 2:
		var b := Panel.new()
		b.position = Vector2(22 + i * 98, 196)
		b.size = Vector2(48, 16)
		b.add_theme_stylebox_override("panel", _caja(Color(0.72, 0.74, 0.76), Color(0.4, 0.42, 0.45), 8, 1))
		aparato.add_child(b)
	var centro := Panel.new()
	centro.position = Vector2(76, 192)
	centro.size = Vector2(38, 24)
	centro.add_theme_stylebox_override("panel", _caja(Color(0.62, 0.66, 0.7), Color(0.4, 0.42, 0.45), 12, 1))
	aparato.add_child(centro)
	var teclas := ["1", "2 abc", "3 def", "4 ghi", "5 jkl", "6 mno", "7 pqrs", "8 tuv", "9 wxyz", "*", "0 ⎵", "#"]
	for i in teclas.size():
		var b := Panel.new()
		b.position = Vector2(20 + (i % 3) * 52, 226 + int(i / 3) * 40)
		b.size = Vector2(46, 32)
		b.add_theme_stylebox_override("panel", _caja(Color(0.8, 0.82, 0.84), Color(0.45, 0.47, 0.5), 14, 1))
		aparato.add_child(b)
		var l := _texto(teclas[i], 11, Color(0.15, 0.17, 0.2), b.position + Vector2(0, 8), 46)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	visible = false
	pantalla_3d = SubViewport.new()
	pantalla_3d.size = Vector2i(190, 400)
	pantalla_3d.transparent_bg = true
	pantalla_3d.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(pantalla_3d)


## En primera persona (true) el móvil se dibuja en la pantalla escondida; si no, encima del juego.
func poner_en_3d(si: bool) -> void:
	if si == en_3d:
		return
	en_3d = si
	aparato.get_parent().remove_child(aparato)
	if si:
		pantalla_3d.add_child(aparato)
		aparato.position = Vector2.ZERO
		aparato.set_anchors_preset(Control.PRESET_TOP_LEFT)
		visible = false
	else:
		add_child(aparato)
		aparato.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		var tam := get_viewport().get_visible_rect().size
		aparato.position = Vector2(tam.x - 230, tam.y - 420)
		visible = abierto
	pantalla_3d.render_target_update_mode = SubViewport.UPDATE_ALWAYS if si and abierto else SubViewport.UPDATE_DISABLED


func _caja(fondo: Color, borde: Color, radio: int, grosor: int) -> StyleBoxFlat:
	var e := StyleBoxFlat.new()
	e.bg_color = fondo
	e.border_color = borde
	e.set_border_width_all(grosor)
	e.set_corner_radius_all(radio)
	return e


func _texto(t: String, tam: int, color: Color, pos: Vector2, ancho: float) -> Label:
	var l := Label.new()
	l.text = t
	l.position = pos
	l.size = Vector2(ancho, tam + 6)
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	aparato.add_child(l)
	return l


func alternar() -> void:
	abierto = not abierto
	_actualizar()
	if en_3d:
		# En primera persona la animación la hace la mano (en el mundo)
		pantalla_3d.render_target_update_mode = SubViewport.UPDATE_ALWAYS if abierto else SubViewport.UPDATE_DISABLED
		return
	visible = true
	var tam := get_viewport().get_visible_rect().size
	var fuera := Vector2(tam.x - 230, tam.y + 20)
	var dentro := Vector2(tam.x - 230, tam.y - 420)
	aparato.position = fuera if abierto else dentro
	var t := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(aparato, "position", dentro if abierto else fuera, 0.3)
	if not abierto:
		t.tween_callback(func(): visible = abierto)
	_actualizar()


func bateria() -> int:
	return clampi(100 - (reloj.dia - 1) * 6 - int(reloj.minutos / 300.0), 3, 100)


func _actualizar() -> void:
	var total := int(reloj.minutos)
	lbl_hora.text = "%02d:%02d" % [total / 60, total % 60]
	lbl_dia.text = "Day %d · %s" % [reloj.dia, load("res://scripts/hud.gd").CLIMAS_EN.get(clima.nombre(), clima.nombre()) if clima else ""]
	lbl_estado.text = "No signal"
	lbl_bateria.text = "%d%%" % bateria()
	var m: Array = MENSAJES[mensaje % MENSAJES.size()]
	lbl_mensaje.text = "✉ %d/%d %s: %s" % [mensaje % MENSAJES.size() + 1, MENSAJES.size(), m[0], m[1]]


func _process(_delta: float) -> void:
	if not abierto:
		return
	if Input.is_action_just_pressed("movil_siguiente"):
		mensaje += 1
	_actualizar()
