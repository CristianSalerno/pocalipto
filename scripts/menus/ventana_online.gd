extends Control
## Ventana "Play online" del menú principal (hasta 5 jugadores en la misma red).
## - "Host a new game": tú montas la partida; al entrar verás un código (arriba a la derecha
##   y en el menú de pausa) para pasárselo a los demás.
## - "Host my saved game": lo mismo, pero con tu partida guardada.
## - "Join with a code": escribes el código que te han pasado y entras en su partida.
## La conexión la lleva el autoload Red (scripts/red.gd). Esta ventana solo pregunta qué quieres hacer.

signal cerrada
signal anfitrion(cargar: bool)  # el menú abre el creador de personaje y luego monta la partida
signal unirse(codigo: String)  # el menú abre el creador de personaje y luego se conecta

const Estilo = preload("res://scripts/menus/estilo_menu.gd")

var campo_codigo: LineEdit
var aviso: Label
var primero: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var oscuro := ColorRect.new()
	oscuro.color = Color(0, 0, 0, 0.6)
	oscuro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(oscuro)
	var partes := Estilo.panel_centrado("PLAY ONLINE")
	add_child(partes[0])
	var columna: VBoxContainer = partes[1]

	var explica := Estilo.etiqueta("Up to 5 players on the same network (same Wi-Fi or router).", 16, Estilo.COLOR_TEXTO_APAGADO)
	explica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(explica)

	primero = _boton(columna, "Host a new game", func(): anfitrion.emit(false))
	if load("res://scripts/partida.gd").existe():
		_boton(columna, "Host my saved game", func(): anfitrion.emit(true))

	columna.add_child(Estilo.etiqueta("Join a friend's game:", 18))
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	columna.add_child(fila)
	campo_codigo = LineEdit.new()
	campo_codigo.placeholder_text = "K7Q2M-9XA4B"
	campo_codigo.custom_minimum_size = Vector2(250, 46)
	campo_codigo.max_length = 21
	campo_codigo.add_theme_font_override("font", Estilo.FUENTE_BOTON)
	campo_codigo.add_theme_font_size_override("font_size", 24)
	campo_codigo.add_theme_stylebox_override("normal", Estilo.caja(Color(0.05, 0.05, 0.05, 0.9), Estilo.COLOR_BORDE, 1, 12, 6))
	campo_codigo.add_theme_stylebox_override("focus", Estilo.caja(Color(0.05, 0.05, 0.05, 0.9), Estilo.COLOR_ACENTO, 2, 12, 6))
	campo_codigo.text_submitted.connect(func(_t): _unirse())
	fila.add_child(campo_codigo)
	var entrar := Estilo.boton("Join", 120)
	entrar.alignment = HORIZONTAL_ALIGNMENT_CENTER
	entrar.pressed.connect(_unirse)
	fila.add_child(entrar)

	aviso = Estilo.etiqueta("", 16, Color(1.0, 0.55, 0.4))
	aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aviso.custom_minimum_size.x = 520
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(aviso)

	_boton(columna, "Back", cerrar)
	primero.grab_focus.call_deferred()


func _boton(columna: Control, texto: String, accion: Callable) -> Button:
	var b := Estilo.boton(texto, 520)
	b.pressed.connect(accion)
	columna.add_child(b)
	return b


func _unirse() -> void:
	var texto := campo_codigo.text.strip_edges()
	if texto.is_empty():
		mostrar_aviso("Type the code the host gave you.")
		campo_codigo.grab_focus()
		return
	if Red.leer_codigo(texto).is_empty():
		mostrar_aviso("That code doesn't look right (it should be like K7Q2M-9XA4B).")
		campo_codigo.grab_focus()
		return
	unirse.emit(texto)


func mostrar_aviso(texto: String) -> void:
	aviso.text = texto


func cerrar() -> void:
	cerrada.emit()
	queue_free()


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		cerrar()
