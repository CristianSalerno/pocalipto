extends Control
## VENTANA DE OPCIONES (se abre desde el menú principal y desde el menú de pausa).
## Va en cuatro pestañas:
##   - Game: hora de inicio, duración del día y tipo de mapa (se notan en la próxima partida nueva)
##   - Graphics: modo de pantalla, resolución del 3D, VSync, límite de fps, sombras, campo de visión,
##     brillo, contador de fps y calidad gráfica
##   - Sound: volumen general, de la música y de la radio
##   - Controls: mandos conectados (y probar la vibración), sensibilidad del ratón y del stick,
##     invertir Y, vibración y CAMBIAR TECLAS (cada acción con su tecla y su botón del mando)
## Se cambia de pestaña con clic, con L1 / R1 del mando o con Tab / Mayús+Tab (también Re Pág / Av Pág).
## Con el teclado: flechas (o WASD) para elegir y cambiar el valor, Intro para marcar y Esc para volver.
## Los cambios se guardan solos (ver scripts/ajustes.gd); las teclas, en scripts/controles.gd.

signal cerrada

const Estilo = preload("res://scripts/menus/estilo_menu.gd")
const Controles = preload("res://scripts/controles.gd")
const Mando = preload("res://scripts/mando.gd")

const PESTANAS := ["Game", "Graphics", "Sound", "Controls"]
const ALTO_PAGINA := 330  # (la pantalla del menú mide 720 de alto: con más, "Back" no cabe)
const ANCHO_NOMBRE := 270

var pestana := 0
var botones_pestana: Array[Button] = []
var paginas: Array[ScrollContainer] = []
## Por cada página, sus filas de foco: cada fila es una lista de 1 o 2 controles (izquierda a derecha)
var filas_foco: Array = []
var boton_volver: Button
var aviso: Label  # avisos de la pestaña Controls (tecla repetida, "pulsa una tecla"...)

# Los usa tools/rendimiento/probar_resolucion.gd
var lista_resolucion: OptionButton
var texto_resolucion: Label

var _textos: Array[Callable] = []  # cosas que reescriben su texto al cambiar algo
var _lista_mandos: VBoxContainer
var _botones_teclas := {}  # acción → [botón de tecla, botón del mando]
## Cambiando una tecla: {accion, tipo ("tecla" o "mando"), boton, desde (ms)}. Vacío si no.
var _esperando := {}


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

	# Pestañas
	var barra := HBoxContainer.new()
	barra.alignment = BoxContainer.ALIGNMENT_CENTER
	barra.add_theme_constant_override("separation", 10)
	columna.add_child(barra)
	for i in PESTANAS.size():
		var b := Estilo.boton(PESTANAS[i], 200)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.custom_minimum_size.y = 40
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE  # las pestañas van con L1 / R1 o Tab, no con las flechas
		b.mouse_entered.disconnect(b.grab_focus)
		b.pressed.connect(_elegir_pestana.bind(i))
		barra.add_child(b)
		botones_pestana.append(b)

	# Páginas (todas del mismo alto, así la ventana no cambia de tamaño al cambiar de pestaña)
	var marco := PanelContainer.new()
	marco.add_theme_stylebox_override("panel", Estilo.caja(Color(0, 0, 0, 0.25), Color(0.3, 0.25, 0.2, 0.6), 1, 16, 12))
	columna.add_child(marco)
	for i in PESTANAS.size():
		var desliza := ScrollContainer.new()
		desliza.custom_minimum_size = Vector2(900, ALTO_PAGINA)
		desliza.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		desliza.follow_focus = true
		desliza.visible = false
		marco.add_child(desliza)
		paginas.append(desliza)
		filas_foco.append([])
	_pagina_juego(_contenido(0))
	_pagina_graficos(_contenido(1))
	_pagina_sonido(_contenido(2))
	_pagina_controles(_contenido(3))

	aviso = Estilo.etiqueta("", 16, Estilo.COLOR_ACENTO.lightened(0.35))
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso.custom_minimum_size.y = 22
	columna.add_child(aviso)
	var ayuda := Estilo.etiqueta("L1 / R1 or Tab: change tab    ·    Arrows / WASD: select and change    ·    Enter: toggle    ·    Esc: back", 15, Estilo.COLOR_TEXTO_APAGADO)
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(ayuda)
	boton_volver = Estilo.boton("Back", 200)
	boton_volver.alignment = HORIZONTAL_ALIGNMENT_CENTER
	boton_volver.pressed.connect(cerrar)
	var fila := CenterContainer.new()
	fila.add_child(boton_volver)
	columna.add_child(fila)

	Input.joy_connection_changed.connect(_al_cambiar_mandos)
	_escribir_textos()
	_elegir_pestana(0)


## La caja de dentro de una página, donde se meten sus filas.
func _contenido(i: int) -> VBoxContainer:
	var caja := VBoxContainer.new()
	caja.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caja.add_theme_constant_override("separation", 10)
	paginas[i].add_child(caja)
	return caja


func _rejilla(dentro: Control) -> GridContainer:
	var r := GridContainer.new()
	r.columns = 3
	r.add_theme_constant_override("h_separation", 18)
	r.add_theme_constant_override("v_separation", 8)
	dentro.add_child(r)
	return r


func _nota(dentro: Control, texto: String) -> void:
	var n := Estilo.etiqueta(texto, 15, Estilo.COLOR_TEXTO_APAGADO)
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.custom_minimum_size.x = 860
	dentro.add_child(n)


func _titulo(dentro: Control, texto: String) -> void:
	var t := Estilo.etiqueta(texto, 18, Estilo.COLOR_ACENTO.lightened(0.2))
	dentro.add_child(t)


# ---------------------------------------------------------------- pestaña GAME
# (Cada fila recibe dos funciones: qué hacer al cambiar el valor y qué texto poner a la derecha.)

func _pagina_juego(caja: VBoxContainer) -> void:
	var r := _rejilla(caja)
	var poner_hora := func(v: float): Ajustes.hora_inicio = int(v)
	var texto_hora := func(v: float) -> String:
		var h := int(v)
		var fase := "night"
		if h >= 5 and h < 8:
			fase = "dawn"
		elif h >= 8 and h < 18:
			fase = "day"
		elif h >= 18 and h < 21:
			fase = "dusk"
		return "%02d:00 (%s)" % [h, fase]
	_fila_deslizador(0, r, "Start time", 0, 23, 1, Ajustes.hora_inicio, poner_hora, texto_hora)
	var poner_dia := func(v: float): Ajustes.duracion_dia = int(v)
	var texto_dia := func(v: float) -> String: return Ajustes.DURACIONES[int(v)]
	_fila_deslizador(0, r, "Day length", 0, 2, 1, Ajustes.duracion_dia, poner_dia, texto_dia)
	var poner_mapa := func(si: bool): Ajustes.mapa_aleatorio = si
	_fila_casilla(0, r, "Map", Ajustes.mapa_aleatorio, poner_mapa, "New every game", "Always the same")
	_nota(caja, "These apply when you start a new game.")


# ---------------------------------------------------------------- pestaña GRAPHICS

func _pagina_graficos(caja: VBoxContainer) -> void:
	var r := _rejilla(caja)
	var poner_modo := func(i: int):
		Ajustes.modo_pantalla = i
		if i != 0:
			Ajustes._ultimo_completo = i
		Ajustes.aplicar()
	var nota_modo := func() -> String: return ["", "borderless", "may be a bit smoother"][Ajustes.modo_pantalla]
	_fila_lista(1, r, "Display mode", Ajustes.MODOS_PANTALLA, Ajustes.modo_pantalla, poner_modo, nota_modo)
	# Resolución del 3D: a la derecha se ve a qué tamaño se está dibujando de verdad, en píxeles reales
	var nombres := []
	for x in Ajustes.RESOLUCIONES:
		nombres.append(x[0])
	lista_resolucion = _fila_lista(1, r, "3D resolution", nombres, Ajustes.resolucion, _al_elegir_resolucion, Callable())
	texto_resolucion = r.get_child(r.get_child_count() - 1) as Label
	var poner_vsync := func(si: bool):
		Ajustes.vsync = si
		Ajustes.aplicar()
	_fila_casilla(1, r, "VSync", Ajustes.vsync, poner_vsync, "On", "Off (may tear)")
	var limites := ["Unlimited"]
	for f in Ajustes.LIMITES_FPS.slice(1):
		limites.append("%d fps" % f)
	var poner_limite := func(i: int):
		Ajustes.limite_fps = i
		Ajustes.aplicar()
	var nota_limite := func() -> String: return "VSync also caps it at the monitor's rate" if Ajustes.vsync else ""
	_fila_lista(1, r, "FPS limit", limites, Ajustes.limite_fps, poner_limite, nota_limite)
	var poner_sombras := func(i: int):
		Ajustes.sombras = i
		Ajustes.aplicar()
	var nota_sombras := func() -> String: return ["blurrier edges, faster", "", "sharper edges, slower"][Ajustes.sombras]
	_fila_lista(1, r, "Shadows", Ajustes.SOMBRAS, Ajustes.sombras, poner_sombras, nota_sombras)
	var poner_fov := func(v: float): Ajustes.fov = v
	var texto_fov := func(v: float) -> String: return "%d°  (first person)" % int(v)
	_fila_deslizador(1, r, "Field of view", 60, 100, 2, Ajustes.fov, poner_fov, texto_fov)
	# Brillo (lo mismo que se calibra al empezar: scripts/menus/ventana_brillo.gd)
	var poner_brillo := func(v: float):
		Ajustes.brillo = v / 100.0
		Ajustes.brillo_calibrado = true
	var texto_brillo := func(v: float) -> String: return "%d %%  (night: dark, never black)" % int(v)
	_fila_deslizador(1, r, "Brightness", 60, 180, 5, roundf(Ajustes.brillo * 100.0), poner_brillo, texto_brillo)
	var poner_fps := func(si: bool):
		Ajustes.mostrar_fps = si
		Ajustes.aplicar()
	_fila_casilla(1, r, "Show FPS (F3)", Ajustes.mostrar_fps, poner_fps, "Yes", "No")
	var poner_calidad := func(i: int): Ajustes.poner_calidad(i)
	var nota_calidad := func() -> String: return ["", "slower computers", "blurrier, foggier, much faster"][Ajustes.calidad()]
	_fila_lista(1, r, "Graphics quality", Ajustes.CALIDADES, Ajustes.calidad(), poner_calidad, nota_calidad)
	var poner_sola := func(si: bool): Ajustes.calidad_sola = si
	_fila_casilla(1, r, "Automatic quality", Ajustes.calidad_sola, poner_sola, "Lowers itself if the game runs slow", "No")
	_nota(caja, "Quality changes right away; grass and lamps, in the next game. On slow computers, Very low quality and Low shadows help the most.")


func _al_elegir_resolucion(indice: int) -> void:
	Ajustes.resolucion = indice
	Ajustes.aplicar()
	Ajustes.guardar()
	_escribir_textos()


# ---------------------------------------------------------------- pestaña SOUND

func _pagina_sonido(caja: VBoxContainer) -> void:
	var r := _rejilla(caja)
	var por_ciento := func(v: float) -> String: return "%d %%" % int(v)
	var poner_volumen := func(v: float):
		Ajustes.volumen = v / 100.0
		Ajustes.aplicar()
	_fila_deslizador(2, r, "Master volume", 0, 100, 5, roundf(Ajustes.volumen * 100.0), poner_volumen, por_ciento)
	var poner_musica := func(v: float):
		Ajustes.volumen_musica = v / 100.0
		Ajustes.aplicar()
	_fila_deslizador(2, r, "Music volume", 0, 100, 5, roundf(Ajustes.volumen_musica * 100.0), poner_musica, por_ciento)
	var poner_radio := func(v: float):
		Ajustes.volumen_radio = v / 100.0
		Ajustes.aplicar_radio()
	_fila_deslizador(2, r, "Radio in-game volume", 0, 100, 5, roundf(Ajustes.volumen_radio * 100.0), poner_radio, por_ciento)
	_nota(caja, "In a game the music also gets quieter by itself when danger is near.")
	_voz(caja)


## La voz jugando en compañía (scripts/red/red_voz.gd): micrófono apagado de fábrica, volumen y a quién oír.
func _voz(caja: VBoxContainer) -> void:
	var voz: Node = Red.extra.voz
	_titulo(caja, "VOICE CHAT (ONLINE)")
	var r := _rejilla(caja)
	_fila_casilla(2, r, "Microphone", Ajustes.voz_activa, voz.poner_activa, "On (push to talk)", "Off")
	var poner_voces := func(v: float):
		Ajustes.volumen_voces = v / 100.0
		voz.aplicar_volumen()
	_fila_deslizador(2, r, "Voices volume", 0, 100, 5, roundf(Ajustes.volumen_voces * 100.0), poner_voces,
			func(v: float) -> String: return "%d %%" % int(v))
	if Red.activa():
		for id in Red.jugadores:
			if int(id) != Red.mi_id():
				_fila_casilla(2, r, String(Red.jugadores[id].get("nombre", "Survivor")), not voz.silenciado(id),
						func(si: bool): voz.silenciar(id, not si), "Heard", "Muted")
	var estado := Estilo.etiqueta("", 16, Estilo.COLOR_TEXTO_APAGADO)
	caja.add_child(estado)
	_textos.append(func(): estado.text = voz.estado_texto())
	_nota(caja, "Only sent while you hold the key, only to players who can hear you. Nothing is recorded or saved.")


# ---------------------------------------------------------------- pestaña CONTROLS

func _pagina_controles(caja: VBoxContainer) -> void:
	var r := _rejilla(caja)
	var poner_raton := func(v: float): Ajustes.sens_raton = v / 100.0
	var texto_raton := func(v: float) -> String: return "%d %%  (first person)" % int(v)
	_fila_deslizador(3, r, "Mouse sensitivity", 20, 300, 10, roundf(Ajustes.sens_raton * 100.0), poner_raton, texto_raton)
	var poner_stick := func(v: float): Ajustes.sens_stick = v / 100.0
	var texto_stick := func(v: float) -> String: return "%d %%  (right stick, first person)" % int(v)
	_fila_deslizador(3, r, "Stick sensitivity", 20, 300, 10, roundf(Ajustes.sens_stick * 100.0), poner_stick, texto_stick)
	var poner_invertir := func(si: bool): Ajustes.invertir_y = si
	_fila_casilla(3, r, "Invert Y axis", Ajustes.invertir_y, poner_invertir, "Yes (mouse and stick)", "No")
	var poner_vibracion := func(si: bool):
		Ajustes.vibracion = si
		if si:
			_probar_vibracion()
	_fila_casilla(3, r, "Vibration", Ajustes.vibracion, poner_vibracion, "On", "Off")

	# Mandos conectados (se actualiza al enchufar o quitar uno)
	_titulo(caja, "CONTROLLERS")
	_lista_mandos = VBoxContainer.new()
	caja.add_child(_lista_mandos)
	var fila_prueba := HBoxContainer.new()
	var nombre_prueba := Estilo.etiqueta("Test", 20)
	nombre_prueba.custom_minimum_size.x = ANCHO_NOMBRE
	fila_prueba.add_child(nombre_prueba)
	var prueba := _boton_pequeno("Test vibration", 260)
	prueba.pressed.connect(_probar_vibracion)
	fila_prueba.add_child(prueba)
	caja.add_child(fila_prueba)
	_marcar_al_elegir(prueba, nombre_prueba)
	filas_foco[3].append([prueba])
	_al_cambiar_mandos(0, true)

	# Cambiar teclas
	_titulo(caja, "KEY BINDINGS")
	_nota(caja, "Select a key and press Enter (or ✕), then press the new key or button. Esc / Options: cancel. Keys in brackets are spares.")
	var t := GridContainer.new()
	t.columns = 3
	t.add_theme_constant_override("h_separation", 18)
	t.add_theme_constant_override("v_separation", 6)
	caja.add_child(t)
	t.add_child(Control.new())
	t.add_child(Estilo.etiqueta("Keyboard / mouse", 15, Estilo.COLOR_TEXTO_APAGADO))
	t.add_child(Estilo.etiqueta("Controller", 15, Estilo.COLOR_TEXTO_APAGADO))
	for f in Controles.FILAS:
		var accion: String = f[0]
		var nombre := Estilo.etiqueta(f[1], 18)
		nombre.custom_minimum_size.x = ANCHO_NOMBRE + 30
		t.add_child(nombre)
		var b_tecla := _boton_pequeno("", 250)
		b_tecla.pressed.connect(_empezar_captura.bind(accion, "tecla"))
		t.add_child(b_tecla)
		var b_mando := _boton_pequeno("", 170)
		t.add_child(b_mando)
		_marcar_al_elegir(b_tecla, nombre)
		if Controles.CON_STICK.has(accion):
			b_mando.disabled = true  # los sticks no se cambian
			b_mando.focus_mode = Control.FOCUS_NONE
			filas_foco[3].append([b_tecla])
		else:
			b_mando.pressed.connect(_empezar_captura.bind(accion, "mando"))
			_marcar_al_elegir(b_mando, nombre)
			filas_foco[3].append([b_tecla, b_mando])
		_botones_teclas[accion] = [b_tecla, b_mando]
	var fila_reset := HBoxContainer.new()
	var nombre_reset := Estilo.etiqueta("", 20)
	nombre_reset.custom_minimum_size.x = ANCHO_NOMBRE + 30
	fila_reset.add_child(nombre_reset)
	var reset := _boton_pequeno("Reset to defaults", 260)
	reset.pressed.connect(_teclas_de_fabrica)
	fila_reset.add_child(reset)
	caja.add_child(fila_reset)
	_marcar_al_elegir(reset, nombre_reset)
	filas_foco[3].append([reset])
	_escribir_teclas()


func _al_cambiar_mandos(_id: int, _conectado: bool) -> void:
	if _lista_mandos == null:
		return
	for hijo in _lista_mandos.get_children():
		hijo.queue_free()
	var mandos := Input.get_connected_joypads()
	if mandos.is_empty():
		_lista_mandos.add_child(Estilo.etiqueta("No controller connected (plug it by USB or pair it by Bluetooth).", 17, Estilo.COLOR_TEXTO_APAGADO))
	for id in mandos:
		_lista_mandos.add_child(Estilo.etiqueta("●  %d. %s" % [id + 1, Input.get_joy_name(id)], 18))


func _probar_vibracion() -> void:
	Mando.vibrar(0.6, 0.9, 0.4, true)
	if Input.get_connected_joypads().is_empty():
		aviso.text = "No controller connected."


func _escribir_teclas() -> void:
	for accion in _botones_teclas:
		var b_tecla: Button = _botones_teclas[accion][0]
		var b_mando: Button = _botones_teclas[accion][1]
		var teclas := Controles.teclas_de(accion, Ajustes.teclas_propias)
		var texto := Controles.nombre_tecla(teclas[0] if not teclas.is_empty() else Controles.NINGUNO)
		if teclas.size() > 1:
			var extras := []
			for x in teclas.slice(1):
				extras.append(Controles.nombre_tecla(x))
			texto += "  (" + ", ".join(extras) + ")"
		b_tecla.text = texto
		if Controles.CON_STICK.has(accion):
			b_mando.text = Controles.CON_STICK[accion]
		else:
			b_mando.text = Controles.nombre_boton(Controles.boton_de(accion, Ajustes.botones_propios))
		# Lo cambiado por el jugador, en naranja
		var cambiada: bool = Ajustes.teclas_propias.has(accion)
		b_tecla.add_theme_color_override("font_color", Estilo.COLOR_ACENTO.lightened(0.3) if cambiada else Estilo.COLOR_TEXTO)
		var cambiado: bool = Ajustes.botones_propios.has(accion)
		b_mando.add_theme_color_override("font_color", Estilo.COLOR_ACENTO.lightened(0.3) if cambiado else Estilo.COLOR_TEXTO)


func _empezar_captura(accion: String, tipo: String) -> void:
	var boton: Button = _botones_teclas[accion][0 if tipo == "tecla" else 1]
	_esperando = {"accion": accion, "tipo": tipo, "boton": boton, "desde": Time.get_ticks_msec()}
	boton.text = "press a key…" if tipo == "tecla" else "press a button…"
	aviso.text = "New %s for \"%s\"  ·  Esc / Options: cancel" % ["key (or mouse button)" if tipo == "tecla" else "controller button", Controles.nombre_de(accion)]


func _terminar_captura(mensaje: String) -> void:
	var boton: Button = _esperando["boton"]
	_esperando = {}
	aviso.text = mensaje
	_escribir_teclas()
	boton.grab_focus()


## Mientras se espera la tecla nueva, se la queda esta ventana (nada más la ve: ni el menú ni F3).
func _captar(evento: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	if Time.get_ticks_msec() - int(_esperando["desde"]) < 150:
		return  # la misma pulsación que ha abierto la espera
	var cancelar: bool = (evento is InputEventKey and evento.pressed and evento.physical_keycode == KEY_ESCAPE) \
		or (evento is InputEventJoypadButton and evento.pressed and evento.button_index == JOY_BUTTON_START)
	if cancelar:
		_terminar_captura("Cancelled.")
		return
	var accion: String = _esperando["accion"]
	var mensaje := ""
	if _esperando["tipo"] == "tecla":
		var codigo := Controles.codigo_de_evento(evento)
		if codigo == Controles.NINGUNO:
			if evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
				aviso.text = "The left mouse button is for menus: press another key or button."
			return
		mensaje = Controles.poner_tecla(accion, codigo, Ajustes.teclas_propias)
	else:
		var boton := Controles.boton_de_evento(evento)
		if boton == Controles.NINGUNO:
			return
		mensaje = Controles.poner_boton(accion, boton, Ajustes.botones_propios)
	Ajustes.aplicar_controles()
	Ajustes.guardar()
	_terminar_captura(mensaje if mensaje != "" else "Saved.")


func _teclas_de_fabrica() -> void:
	Ajustes.teclas_propias.clear()
	Ajustes.botones_propios.clear()
	Ajustes.aplicar_controles()
	Ajustes.guardar()
	_escribir_teclas()
	aviso.text = "All keys and buttons are back to the defaults."


# ---------------------------------------------------------------- filas

## Fila con un deslizador. "al_cambiar" recibe el valor; "texto" devuelve lo que se escribe a la derecha.
func _fila_deslizador(pagina: int, r: GridContainer, nombre: String, minimo: float, maximo: float, paso: float,
		valor: float, al_cambiar: Callable, texto: Callable) -> HSlider:
	var etiqueta := _nombre_fila(r, nombre)
	var d := HSlider.new()
	d.min_value = minimo
	d.max_value = maximo
	d.step = paso
	d.value = valor
	d.custom_minimum_size = Vector2(280, 28)
	d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	d.add_theme_stylebox_override("focus", Estilo.caja(Color(0, 0, 0, 0), Estilo.COLOR_ACENTO, 2, 4, 2))
	r.add_child(d)
	var derecha := _texto_derecha(r)
	_textos.append(func(): derecha.text = texto.call(d.value))
	d.value_changed.connect(func(v: float):
		al_cambiar.call(v)
		Ajustes.guardar()
		_escribir_textos())
	_registrar(pagina, d, etiqueta)
	return d


## Fila con una casilla Sí/No.
func _fila_casilla(pagina: int, r: GridContainer, nombre: String, activa: bool, al_cambiar: Callable, texto_si: String, texto_no: String) -> CheckButton:
	var etiqueta := _nombre_fila(r, nombre)
	var c := CheckButton.new()
	c.button_pressed = activa
	c.add_theme_font_size_override("font_size", 20)
	c.add_theme_font_override("font", Estilo.FUENTE_BOTON)
	for n in ["font_color", "font_pressed_color"]:
		c.add_theme_color_override(n, Estilo.COLOR_TEXTO)
	for n in ["font_focus_color", "font_hover_color", "font_hover_pressed_color"]:
		c.add_theme_color_override(n, Color.WHITE)
	c.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	c.add_theme_stylebox_override("focus", Estilo.caja(Color(0, 0, 0, 0), Estilo.COLOR_ACENTO, 2, 4, 2))
	r.add_child(c)
	_texto_derecha(r)
	_textos.append(func(): c.text = texto_si if c.button_pressed else texto_no)
	c.toggled.connect(func(si: bool):
		al_cambiar.call(si)
		Ajustes.guardar()
		_escribir_textos())
	_registrar(pagina, c, etiqueta)
	return c


## Fila con una lista desplegable (Intro o clic la abre; izquierda/derecha cambian sin abrirla).
## "nota" (opcional) devuelve el texto de la derecha.
func _fila_lista(pagina: int, r: GridContainer, nombre: String, opciones: Array, elegida: int, al_elegir: Callable, nota: Callable) -> OptionButton:
	var etiqueta := _nombre_fila(r, nombre)
	var l := OptionButton.new()
	for o in opciones:
		l.add_item(o)
	l.select(elegida)
	l.custom_minimum_size = Vector2(280, 0)
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_font_override("font", Estilo.FUENTE_BOTON)
	for n in ["font_color", "font_pressed_color"]:
		l.add_theme_color_override(n, Estilo.COLOR_TEXTO)
	for n in ["font_focus_color", "font_hover_color", "font_hover_pressed_color"]:
		l.add_theme_color_override(n, Color.WHITE)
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
	r.add_child(l)
	var derecha := _texto_derecha(r)
	if nota.is_valid():
		_textos.append(func(): derecha.text = nota.call())
	var elegir := func(i: int):
		al_elegir.call(i)
		Ajustes.guardar()
		_escribir_textos()
	l.item_selected.connect(elegir)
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
				elegir.call(nuevo))
	_registrar(pagina, l, etiqueta)
	return l


func _nombre_fila(r: GridContainer, nombre: String) -> Label:
	var e := Estilo.etiqueta(nombre, 20)
	e.custom_minimum_size.x = ANCHO_NOMBRE
	r.add_child(e)
	return e


func _texto_derecha(r: GridContainer) -> Label:
	var e := Estilo.etiqueta("", 16, Estilo.COLOR_TEXTO_APAGADO)
	e.custom_minimum_size.x = 280
	r.add_child(e)
	return e


func _boton_pequeno(texto: String, ancho: int) -> Button:
	var b := Estilo.boton(texto, ancho)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size.y = 36
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_disabled_color", Estilo.COLOR_TEXTO_APAGADO)
	b.add_theme_stylebox_override("disabled", Estilo.caja(Color(0.1, 0.09, 0.085, 0.4), Color(0.3, 0.25, 0.2, 0.4), 1, 18, 6))
	b.clip_text = true
	return b


func _registrar(pagina: int, control: Control, etiqueta: Label) -> void:
	_marcar_al_elegir(control, etiqueta)
	filas_foco[pagina].append([control])


## La opción elegida con el teclado o el mando se marca con un ▶ y en naranja.
func _marcar_al_elegir(control: Control, nombre: Label) -> void:
	control.focus_entered.connect(func():
		if not nombre.text.begins_with("▶ "):
			nombre.text = "▶ " + nombre.text
		nombre.add_theme_color_override("font_color", Estilo.COLOR_ACENTO.lightened(0.25)))
	control.focus_exited.connect(func():
		nombre.text = nombre.text.trim_prefix("▶ ")
		nombre.add_theme_color_override("font_color", Estilo.COLOR_TEXTO))
	if not control.mouse_entered.is_connected(control.grab_focus):
		control.mouse_entered.connect(control.grab_focus)


func _escribir_textos() -> void:
	for t in _textos:
		t.call()
	if texto_resolucion:
		var tam := Ajustes.tamano_3d()
		texto_resolucion.text = "now %d×%d" % [tam.x, tam.y]


# ---------------------------------------------------------------- pestañas y foco

func _elegir_pestana(i: int) -> void:
	pestana = wrapi(i, 0, PESTANAS.size())
	for k in PESTANAS.size():
		paginas[k].visible = k == pestana
		botones_pestana[k].set_pressed_no_signal(k == pestana)
	_enlazar_foco()
	var filas: Array = filas_foco[pestana]
	paginas[pestana].scroll_vertical = 0
	if not filas.is_empty():
		(filas[0][0] as Control).grab_focus.call_deferred()
	if _esperando.is_empty():
		aviso.text = ""


## Orden fijo de arriba a abajo (y vuelta al principio, pasando por "Back"), para que las flechas
## no salten nunca a un botón que haya detrás de la ventana. En las filas de dos (tecla y botón del
## mando), izquierda/derecha pasan de uno a otro y arriba/abajo siguen en la misma columna.
func _enlazar_foco() -> void:
	var filas: Array = filas_foco[pestana].duplicate()
	filas.append([boton_volver])
	var n := filas.size()
	for i in n:
		var fila: Array = filas[i]
		var arriba: Array = filas[(i - 1 + n) % n]
		var abajo: Array = filas[(i + 1) % n]
		for c in fila.size():
			var control: Control = fila[c]
			control.focus_neighbor_top = control.get_path_to(arriba[mini(c, arriba.size() - 1)])
			control.focus_neighbor_bottom = control.get_path_to(abajo[mini(c, abajo.size() - 1)])
			control.focus_next = control.focus_neighbor_bottom
			control.focus_previous = control.focus_neighbor_top
			if fila.size() > 1:
				control.focus_neighbor_left = control.get_path_to(fila[(c - 1 + fila.size()) % fila.size()])
				control.focus_neighbor_right = control.get_path_to(fila[(c + 1) % fila.size()])


## El tamaño real cambia un momento después (al pasar a pantalla completa, por ejemplo): se va actualizando.
func _process(_delta: float) -> void:
	if pestana == 1 and texto_resolucion:
		var tam := Ajustes.tamano_3d()
		texto_resolucion.text = "now %d×%d" % [tam.x, tam.y]


func _input(evento: InputEvent) -> void:
	if not _esperando.is_empty():
		_captar(evento)
		return
	# Cambiar de pestaña: L1 / R1, Tab / Mayús+Tab, Re Pág / Av Pág
	var paso := 0
	if evento is InputEventJoypadButton and evento.pressed:
		if evento.button_index == JOY_BUTTON_LEFT_SHOULDER:
			paso = -1
		elif evento.button_index == JOY_BUTTON_RIGHT_SHOULDER:
			paso = 1
	elif evento is InputEventKey and evento.pressed and not evento.echo:
		if evento.keycode == KEY_TAB:
			paso = -1 if evento.shift_pressed else 1
		elif evento.keycode == KEY_PAGEUP:
			paso = -1
		elif evento.keycode == KEY_PAGEDOWN:
			paso = 1
	if paso != 0:
		get_viewport().set_input_as_handled()
		_elegir_pestana(pestana + paso)


func cerrar() -> void:
	cerrada.emit()
	queue_free()


func _unhandled_input(evento: InputEvent) -> void:
	if not _esperando.is_empty():
		return
	if evento.is_action_pressed("ui_cancel") or evento.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		cerrar()
