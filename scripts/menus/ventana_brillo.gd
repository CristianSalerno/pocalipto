extends Control
## CALIBRAR EL BRILLO: sale la primera vez que se empieza una partida (y desde Options → Brightness).
## Tres figuras sobre negro, cada una un poco más clara. Se mueve el deslizador hasta que la de la
## IZQUIERDA apenas se vea. Así, de noche, el juego siempre deja ver poco pero algo, en cualquier pantalla.
## Izquierda/derecha (o A/D, o el ratón): cambiar · Intro: listo · Esc: volver sin cambiar.

signal listo

const Estilo = preload("res://scripts/menus/estilo_menu.gd")
## Lo claras que son las tres figuras con brillo 100 % (en luz "lineal", antes de la pantalla).
const TONOS := [0.0028, 0.008, 0.03]

var _deslizador: HSlider
var _texto: Label
var _figuras: Array[Control] = []
var _brillo_antes := 1.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_brillo_antes = Ajustes.brillo
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.92)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	var partes := Estilo.panel_centrado("BRIGHTNESS")
	add_child(partes[0])
	var columna: VBoxContainer = partes[1]
	var explica := Estilo.etiqueta("Move the slider until the LEFT figure is barely visible.\nThe right one should be easy to see. Nights are dark, but you'll always see something.", 18)
	explica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(explica)
	# Las tres figuras, sobre negro de verdad
	var negro := PanelContainer.new()
	var caja := StyleBoxFlat.new()
	caja.bg_color = Color.BLACK
	caja.set_content_margin_all(24)
	negro.add_theme_stylebox_override("panel", caja)
	columna.add_child(negro)
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 70)
	negro.add_child(fila)
	for i in TONOS.size():
		var f := Control.new()
		f.custom_minimum_size = Vector2(110, 170)
		f.draw.connect(_dibujar_figura.bind(f, i))
		fila.add_child(f)
		_figuras.append(f)
	var abajo := HBoxContainer.new()
	abajo.alignment = BoxContainer.ALIGNMENT_CENTER
	abajo.add_theme_constant_override("separation", 16)
	columna.add_child(abajo)
	abajo.add_child(Estilo.etiqueta("Brightness", 20))
	_deslizador = HSlider.new()
	_deslizador.min_value = 0.6
	_deslizador.max_value = 1.8
	_deslizador.step = 0.05
	_deslizador.value = Ajustes.brillo
	_deslizador.custom_minimum_size = Vector2(360, 28)
	_deslizador.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_deslizador.value_changed.connect(_al_cambiar)
	abajo.add_child(_deslizador)
	_texto = Estilo.etiqueta("", 20)
	_texto.custom_minimum_size.x = 80
	abajo.add_child(_texto)
	var ayuda := Estilo.etiqueta("Left / Right: adjust    ·    Enter: done    ·    Esc: back", 15, Estilo.COLOR_TEXTO_APAGADO)
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(ayuda)
	var boton := Estilo.boton("Done", 200)
	boton.alignment = HORIZONTAL_ALIGNMENT_CENTER
	boton.pressed.connect(_terminar)
	var centro := CenterContainer.new()
	centro.add_child(boton)
	columna.add_child(centro)
	_al_cambiar(_deslizador.value)
	_deslizador.grab_focus.call_deferred()


## Una figura de superviviente (cabeza con capucha y cuerpo), del tono que le toca con el brillo elegido.
func _dibujar_figura(f: Control, i: int) -> void:
	var lineal: float = minf(TONOS[i] * Ajustes.brillo * Ajustes.brillo, 1.0)
	var c := Color(lineal, lineal, lineal * 1.08).linear_to_srgb()
	var w := f.size.x
	f.draw_circle(Vector2(w / 2.0, 34), 26, c)
	var cuerpo := PackedVector2Array([Vector2(w * 0.12, 168), Vector2(w * 0.22, 72), Vector2(w * 0.78, 72), Vector2(w * 0.88, 168)])
	f.draw_colored_polygon(cuerpo, c)


func _al_cambiar(valor: float) -> void:
	Ajustes.brillo = valor
	_texto.text = "%d %%" % roundi(valor * 100.0)
	for f in _figuras:
		f.queue_redraw()


func _terminar() -> void:
	Ajustes.brillo_calibrado = true
	Ajustes.guardar()
	listo.emit()
	queue_free()


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("ui_cancel") or evento.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		Ajustes.brillo = _brillo_antes
		listo.emit()
		queue_free()
	elif evento.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_terminar()
