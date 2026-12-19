extends Control
## Ventana de opciones (se usa desde el menú principal y desde el menú de pausa).
## - Volumen general
## - Pantalla completa
## - Resolución del 3D (FHD de fábrica) y contador de fps
## - Hora a la que empieza la partida (se nota en la próxima partida nueva)
## - Calidad gráfica, duración del día y tipo de mapa (también en la próxima partida)
## Con el teclado: flechas arriba/abajo (o W/S) para elegir, izquierda/derecha
## (o A/D) para cambiar el valor, Intro para marcar y Esc para volver.
## Los cambios se guardan solos (ver scripts/ajustes.gd).

signal cerrada

const Estilo = preload("res://scripts/menus/estilo_menu.gd")

var deslizador_volumen: HSlider
var deslizador_brillo: HSlider
var texto_brillo: Label
var texto_volumen: Label
var casilla_pantalla: CheckButton
var lista_resolucion: OptionButton
var texto_resolucion: Label
var casilla_fps: CheckButton
var deslizador_hora: HSlider
var texto_hora: Label
var casilla_calidad: CheckButton
var deslizador_dia: HSlider
var texto_dia: Label
var casilla_mapa: CheckButton
var boton_volver: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.5)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)

	var partes := Estilo.panel_centrado("OPTIONS")
	add_child(partes[0])
	var columna: VBoxContainer = partes[1]

	var rejilla := GridContainer.new()
	rejilla.columns = 3
	rejilla.add_theme_constant_override("h_separation", 18)
	rejilla.add_theme_constant_override("v_separation", 16)
	columna.add_child(rejilla)

	# Volumen
	var nombre_volumen := Estilo.etiqueta("Volume", 20)
	rejilla.add_child(nombre_volumen)
	deslizador_volumen = _deslizador(0, 100, 5)
	deslizador_volumen.value = roundf(Ajustes.volumen * 100.0)
	rejilla.add_child(deslizador_volumen)
	texto_volumen = Estilo.etiqueta("", 20)
	texto_volumen.custom_minimum_size.x = 150
	rejilla.add_child(texto_volumen)

	# Brillo (lo mismo que se calibra al empezar: scripts/menus/ventana_brillo.gd)
	var nombre_brillo := Estilo.etiqueta("Brightness", 20)
	rejilla.add_child(nombre_brillo)
	deslizador_brillo = _deslizador(60, 180, 5)
	deslizador_brillo.value = roundf(Ajustes.brillo * 100.0)
	rejilla.add_child(deslizador_brillo)
	texto_brillo = Estilo.etiqueta("", 20)
	rejilla.add_child(texto_brillo)

	# Pantalla completa
	var nombre_pantalla := Estilo.etiqueta("Fullscreen", 20)
	rejilla.add_child(nombre_pantalla)
	casilla_pantalla = CheckButton.new()
	casilla_pantalla.button_pressed = Ajustes.pantalla_completa
	casilla_pantalla.add_theme_font_size_override("font_size", 20)
	casilla_pantalla.add_theme_font_override("font", Estilo.FUENTE_BOTON)
	casilla_pantalla.add_theme_color_override("font_color", Estilo.COLOR_TEXTO)
	casilla_pantalla.add_theme_color_override("font_focus_color", Color.WHITE)
	casilla_pantalla.add_theme_color_override("font_pressed_color", Estilo.COLOR_TEXTO)
	casilla_pantalla.add_theme_color_override("font_hover_color", Color.WHITE)
	casilla_pantalla.add_theme_color_override("font_hover_pressed_color", Color.WHITE)
	casilla_pantalla.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	casilla_pantalla.add_theme_stylebox_override("focus", Estilo.caja(Color(0, 0, 0, 0), Estilo.COLOR_ACENTO, 2, 4, 2))
	rejilla.add_child(casilla_pantalla)
	rejilla.add_child(Control.new())

	# Resolución del 3D: lista desplegable (Intro o clic la abre; izquierda/derecha cambian sin abrirla).
	# A la derecha se ve a qué tamaño se está dibujando de verdad, en píxeles reales.
	var nombre_resolucion := Estilo.etiqueta("Resolution", 20)
	rejilla.add_child(nombre_resolucion)
	lista_resolucion = _lista_resolucion()
	rejilla.add_child(lista_resolucion)
	texto_resolucion = Estilo.etiqueta("", 16, Estilo.COLOR_TEXTO_APAGADO)
	rejilla.add_child(texto_resolucion)

	# Contador de fps
	var nombre_fps := Estilo.etiqueta("Show FPS (F3)", 20)
	rejilla.add_child(nombre_fps)
	casilla_fps = _casilla(Ajustes.mostrar_fps)
	rejilla.add_child(casilla_fps)
	rejilla.add_child(Control.new())

	# Hora de inicio
	var nombre_hora := Estilo.etiqueta("Start time", 20)
	rejilla.add_child(nombre_hora)
	deslizador_hora = _deslizador(0, 23, 1)
	deslizador_hora.value = Ajustes.hora_inicio
	rejilla.add_child(deslizador_hora)
	texto_hora = Estilo.etiqueta("", 20)
	rejilla.add_child(texto_hora)

	# Calidad gráfica
	var nombre_calidad := Estilo.etiqueta("Graphics quality", 20)
	rejilla.add_child(nombre_calidad)
	casilla_calidad = _casilla(Ajustes.calidad_alta)
	rejilla.add_child(casilla_calidad)
	rejilla.add_child(Control.new())

	# Duración del día
	var nombre_dia := Estilo.etiqueta("Day length", 20)
	rejilla.add_child(nombre_dia)
	deslizador_dia = _deslizador(0, 2, 1)
	deslizador_dia.value = Ajustes.duracion_dia
	rejilla.add_child(deslizador_dia)
	texto_dia = Estilo.etiqueta("", 20)
	rejilla.add_child(texto_dia)

	# Mapa
	var nombre_mapa := Estilo.etiqueta("Map", 20)
	rejilla.add_child(nombre_mapa)
	casilla_mapa = _casilla(Ajustes.mapa_aleatorio)
	rejilla.add_child(casilla_mapa)
	rejilla.add_child(Control.new())

	var nota := Estilo.etiqueta("Start time, quality, day length and map apply when you start a new game.", 15, Estilo.COLOR_TEXTO_APAGADO)
	columna.add_child(nota)
	var ayuda := Estilo.etiqueta("Arrows / WASD: select and change    ·    Enter: toggle    ·    Esc: back", 15, Estilo.COLOR_TEXTO_APAGADO)
	columna.add_child(ayuda)

	boton_volver = Estilo.boton("Back", 200)
	boton_volver.alignment = HORIZONTAL_ALIGNMENT_CENTER
	var fila := CenterContainer.new()
	fila.add_child(boton_volver)
	columna.add_child(fila)

	deslizador_volumen.value_changed.connect(_al_cambiar_volumen)
	deslizador_brillo.value_changed.connect(func(valor: float):
		Ajustes.brillo = valor / 100.0
		Ajustes.brillo_calibrado = true
		Ajustes.guardar()
		_escribir_textos())
	casilla_pantalla.toggled.connect(_al_cambiar_pantalla)
	deslizador_hora.value_changed.connect(_al_cambiar_hora)
	lista_resolucion.item_selected.connect(_al_elegir_resolucion)
	casilla_fps.toggled.connect(func(activa: bool):
		Ajustes.mostrar_fps = activa
		Ajustes.aplicar()
		Ajustes.guardar()
		_escribir_textos())
	casilla_calidad.toggled.connect(func(activa: bool):
		Ajustes.calidad_alta = activa
		Ajustes.guardar()
		_escribir_textos())
	deslizador_dia.value_changed.connect(func(valor: float):
		Ajustes.duracion_dia = int(valor)
		Ajustes.guardar()
		_escribir_textos())
	casilla_mapa.toggled.connect(func(activa: bool):
		Ajustes.mapa_aleatorio = activa
		Ajustes.guardar()
		_escribir_textos())
	boton_volver.pressed.connect(cerrar)
	# La opción elegida con el teclado se marca con un ▶ y en naranja
	_marcar_al_elegir(deslizador_volumen, nombre_volumen)
	_marcar_al_elegir(deslizador_brillo, nombre_brillo)
	_marcar_al_elegir(casilla_pantalla, nombre_pantalla)
	_marcar_al_elegir(lista_resolucion, nombre_resolucion)
	_marcar_al_elegir(casilla_fps, nombre_fps)
	_marcar_al_elegir(deslizador_hora, nombre_hora)
	_marcar_al_elegir(casilla_calidad, nombre_calidad)
	_marcar_al_elegir(deslizador_dia, nombre_dia)
	_marcar_al_elegir(casilla_mapa, nombre_mapa)
	_escribir_textos()
	# Orden fijo de arriba a abajo (y vuelta al principio), para que las flechas
	# no salten nunca a un botón que haya detrás de la ventana
	var orden: Array[Control] = [deslizador_volumen, deslizador_brillo, casilla_pantalla, lista_resolucion, casilla_fps, deslizador_hora,
		casilla_calidad, deslizador_dia, casilla_mapa, boton_volver]
	for i in orden.size():
		var actual := orden[i]
		actual.focus_neighbor_bottom = actual.get_path_to(orden[(i + 1) % orden.size()])
		actual.focus_neighbor_top = actual.get_path_to(orden[(i - 1 + orden.size()) % orden.size()])
		actual.focus_next = actual.focus_neighbor_bottom
		actual.focus_previous = actual.focus_neighbor_top
	deslizador_volumen.grab_focus.call_deferred()


func _marcar_al_elegir(control: Control, nombre: Label) -> void:
	var texto := nombre.text
	control.focus_entered.connect(func():
		nombre.text = "▶ " + texto
		nombre.add_theme_color_override("font_color", Estilo.COLOR_ACENTO.lightened(0.25)))
	control.focus_exited.connect(func():
		nombre.text = texto
		nombre.add_theme_color_override("font_color", Estilo.COLOR_TEXTO))
	control.mouse_entered.connect(control.grab_focus)


## Casilla Sí/No con el mismo aspecto que la de "Fullscreen".
func _casilla(activa: bool) -> CheckButton:
	var c := CheckButton.new()
	c.button_pressed = activa
	c.add_theme_font_size_override("font_size", 20)
	c.add_theme_font_override("font", Estilo.FUENTE_BOTON)
	for nombre in ["font_color", "font_pressed_color"]:
		c.add_theme_color_override(nombre, Estilo.COLOR_TEXTO)
	for nombre in ["font_focus_color", "font_hover_color", "font_hover_pressed_color"]:
		c.add_theme_color_override(nombre, Color.WHITE)
	c.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	c.add_theme_stylebox_override("focus", Estilo.caja(Color(0, 0, 0, 0), Estilo.COLOR_ACENTO, 2, 4, 2))
	return c


## Lista desplegable con las resoluciones, con el mismo aspecto que el resto del menú.
func _lista_resolucion() -> OptionButton:
	var l := OptionButton.new()
	for r in Ajustes.RESOLUCIONES:
		l.add_item(r[0])
	l.select(Ajustes.resolucion)
	l.custom_minimum_size = Vector2(260, 0)
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_font_override("font", Estilo.FUENTE_BOTON)
	for nombre in ["font_color", "font_pressed_color"]:
		l.add_theme_color_override(nombre, Estilo.COLOR_TEXTO)
	for nombre in ["font_focus_color", "font_hover_color", "font_hover_pressed_color"]:
		l.add_theme_color_override(nombre, Color.WHITE)
	var normal := Estilo.caja(Color(0.12, 0.11, 0.1), Estilo.COLOR_BORDE, 1, 10, 4)
	l.add_theme_stylebox_override("normal", normal)
	l.add_theme_stylebox_override("hover", normal)
	l.add_theme_stylebox_override("pressed", normal)
	l.add_theme_stylebox_override("focus", Estilo.caja(Color(0, 0, 0, 0), Estilo.COLOR_ACENTO, 2, 4, 2))
	var menu := l.get_popup()
	menu.add_theme_font_override("font", Estilo.FUENTE_BOTON)
	menu.add_theme_font_size_override("font_size", 20)
	menu.add_theme_color_override("font_color", Estilo.COLOR_TEXTO)
	menu.add_theme_stylebox_override("panel", Estilo.caja(Estilo.COLOR_PANEL, Estilo.COLOR_BORDE, 2, 8, 6))
	# Con el menú cerrado, izquierda/derecha (o A/D) cambian de resolución, como en el resto de opciones
	l.gui_input.connect(func(evento: InputEvent):
		var paso := 0
		if evento.is_action_pressed("ui_left"):
			paso = -1
		elif evento.is_action_pressed("ui_right"):
			paso = 1
		if paso != 0:
			l.accept_event()
			var nuevo := clampi(l.selected + paso, 0, l.item_count - 1)
			if nuevo != l.selected:
				l.select(nuevo)
				_al_elegir_resolucion(nuevo))
	return l


## El tamaño real cambia un momento después (al pasar a pantalla completa, por ejemplo): se va actualizando.
func _process(_delta: float) -> void:
	var tam := Ajustes.tamano_3d()
	texto_resolucion.text = "now %d×%d" % [tam.x, tam.y]


func _al_elegir_resolucion(indice: int) -> void:
	Ajustes.resolucion = indice
	Ajustes.aplicar()
	Ajustes.guardar()
	_escribir_textos()


func _deslizador(minimo: float, maximo: float, paso: float) -> HSlider:
	var d := HSlider.new()
	d.min_value = minimo
	d.max_value = maximo
	d.step = paso
	d.custom_minimum_size = Vector2(260, 28)
	d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	d.add_theme_stylebox_override("focus", Estilo.caja(Color(0, 0, 0, 0), Estilo.COLOR_ACENTO, 2, 4, 2))
	return d


func _escribir_textos() -> void:
	texto_volumen.text = "%d %%" % int(deslizador_volumen.value)
	texto_brillo.text = "%d %%  (night: dark, never black)" % int(deslizador_brillo.value)
	casilla_pantalla.text = "Yes" if casilla_pantalla.button_pressed else "No"
	var tam := Ajustes.tamano_3d()
	texto_resolucion.text = "now %d×%d" % [tam.x, tam.y]
	casilla_fps.text = "Yes" if casilla_fps.button_pressed else "No"
	var h := int(deslizador_hora.value)
	var fase := "night"
	if h >= 5 and h < 8:
		fase = "dawn"
	elif h >= 8 and h < 18:
		fase = "day"
	elif h >= 18 and h < 21:
		fase = "dusk"
	texto_hora.text = "%02d:00 (%s)" % [h, fase]
	casilla_calidad.text = "High" if casilla_calidad.button_pressed else "Low (slower computers)"
	texto_dia.text = Ajustes.DURACIONES[int(deslizador_dia.value)]
	casilla_mapa.text = "New every game" if casilla_mapa.button_pressed else "Always the same"


func _al_cambiar_volumen(valor: float) -> void:
	Ajustes.volumen = valor / 100.0
	Ajustes.aplicar()
	Ajustes.guardar()
	_escribir_textos()


func _al_cambiar_pantalla(activa: bool) -> void:
	Ajustes.pantalla_completa = activa
	Ajustes.aplicar()
	Ajustes.guardar()
	_escribir_textos()


func _al_cambiar_hora(valor: float) -> void:
	Ajustes.hora_inicio = int(valor)
	Ajustes.guardar()
	_escribir_textos()


func cerrar() -> void:
	cerrada.emit()
	queue_free()


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("ui_cancel") or evento.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		cerrar()
