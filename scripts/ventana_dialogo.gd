extends CanvasLayer
## VENTANA DE CONVERSACIÓN con otro superviviente (PS-02).
## Sale abajo, encima de la franja del HUD: su RETRATO (la cara, en 3D), el nombre, una barra
## con cuánto se fía de ti, lo que te dice y tus respuestas (numeradas).
## Usa la fuente del HUD (PT Sans Narrow); los textos están en inglés.
##
## Teclas (todo con teclado, el ratón también vale):
##   1, 2, 3... : elegir esa respuesta directamente
##   W / S o flechas : moverse por las respuestas
##   E, Intro o Espacio : elegir la marcada
##   Esc : irte de la conversación
##
## Lo que dice cada persona y qué pasa con cada respuesta está en scripts/3d/conversacion.gd.
## Mientras está abierta, el personaje no se mueve (pero el tiempo sigue: ¡ojo con los infectados!).

const Estilo = preload("res://scripts/menus/estilo_menu.gd")
const VELOCIDAD_TEXTO := 55.0  # letras por segundo al ir apareciendo lo que te dicen

var mundo: Node
var persona: Node  # el superviviente (scripts/3d/superviviente_3d.gd)
var charla  # su conversación (scripts/3d/conversacion.gd)

var etiqueta_nombre: Label
var etiqueta_confianza: Label
var barra_confianza: ColorRect  # el relleno de la barra (de -100 a 100)
var fondo_barra: ColorRect
var retrato: SubViewport
var etiqueta_detalle: Label  # carácter y salud
var ayuda: Label
var texto: Label
var lista: VBoxContainer
var botones: Array[Button] = []
var opciones: Array = []
var elegida := 0
var letras := 0.0
var cerrando := false


func _ready() -> void:
	layer = 6
	add_to_group("dialogo_abierto")  # mundo_3d.gd no mueve al personaje mientras exista
	# Panel pegado abajo en el centro, encima de la franja del HUD; crece hacia arriba
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 900
	var caja := StyleBoxFlat.new()
	caja.bg_color = Color(0.05, 0.05, 0.06, 0.9)
	caja.set_corner_radius_all(16)
	caja.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", caja)
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_top = -78
	panel.offset_bottom = -78
	add_child(panel)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 18)
	panel.add_child(fila)

	# Retrato: su cara en 3D (el mismo muñeco), en un marco redondeado
	var marco := PanelContainer.new()
	var estilo_marco := StyleBoxFlat.new()
	estilo_marco.bg_color = Color(0.16, 0.17, 0.19)
	estilo_marco.set_corner_radius_all(12)
	marco.add_theme_stylebox_override("panel", estilo_marco)
	marco.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	fila.add_child(marco)
	var contenedor := SubViewportContainer.new()
	contenedor.custom_minimum_size = Vector2(150, 170)
	contenedor.stretch = true
	marco.add_child(contenedor)
	retrato = SubViewport.new()
	retrato.own_world_3d = true
	retrato.transparent_bg = true
	retrato.size = Vector2i(150, 170)
	retrato.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	contenedor.add_child(retrato)

	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 8)
	columna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(columna)

	var cabecera := HBoxContainer.new()
	columna.add_child(cabecera)
	etiqueta_nombre = _texto(36, Color(0.85, 1.0, 0.8))
	etiqueta_nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cabecera.add_child(etiqueta_nombre)
	etiqueta_confianza = _texto(24, Estilo.COLOR_TEXTO)
	etiqueta_confianza.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cabecera.add_child(etiqueta_confianza)
	# Barra de confianza: roja a la izquierda (no se fía), verde a la derecha (confía)
	fondo_barra = ColorRect.new()
	fondo_barra.color = Color(1, 1, 1, 0.12)
	fondo_barra.custom_minimum_size = Vector2(0, 6)
	columna.add_child(fondo_barra)
	barra_confianza = ColorRect.new()
	fondo_barra.add_child(barra_confianza)
	var medio := ColorRect.new()  # la raya del 0
	medio.color = Color(1, 1, 1, 0.5)
	medio.set_anchors_preset(Control.PRESET_CENTER_TOP)
	medio.size = Vector2(2, 10)
	medio.position.y = -2
	fondo_barra.add_child(medio)
	etiqueta_detalle = _texto(19, Estilo.COLOR_TEXTO_APAGADO)
	columna.add_child(etiqueta_detalle)

	texto = _texto(27, Estilo.COLOR_TEXTO)
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.custom_minimum_size = Vector2(700, 60)
	texto.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	columna.add_child(texto)

	var raya := ColorRect.new()
	raya.color = Color(1, 1, 1, 0.12)
	raya.custom_minimum_size.y = 1
	columna.add_child(raya)

	lista = VBoxContainer.new()
	lista.add_theme_constant_override("separation", 3)
	columna.add_child(lista)

	ayuda = _texto(18, Estilo.COLOR_TEXTO_APAGADO)
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	columna.add_child(ayuda)


## Un texto con la fuente del HUD (PT Sans Narrow, la del tema).
func _texto(tam: int, color: Color) -> Label:
	var e := Label.new()
	e.add_theme_font_size_override("font_size", tam)
	e.add_theme_color_override("font_color", color)
	e.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	e.add_theme_constant_override("shadow_offset_x", 1)
	e.add_theme_constant_override("shadow_offset_y", 1)
	return e


## Pone su muñeco (con su mismo aspecto) delante de una cámara que le enfoca la cara.
func _montar_retrato() -> void:
	var raiz := Node3D.new()
	retrato.add_child(raiz)
	var ojos := 1.6
	if Personajes.nuevos() and persona.get("receta"):
		Personajes.jugador(raiz, persona.receta, 1)
		ojos = Personajes.altura_ojos(persona.receta, ojos)
	else:
		var asp: Dictionary = persona.aspecto_completo() if persona.has_method("aspecto_completo") else {}
		load("res://scripts/3d/guido_caricatura.gd").new().construir(raiz, 1, asp)
	raiz.rotation.y = PI + 0.35  # de tres cuartos, mirándote
	var cam := Camera3D.new()
	cam.fov = 30.0
	retrato.add_child(cam)
	cam.look_at_from_position(Vector3(0, ojos - 0.02, 1.75), Vector3(0, ojos - 0.1, 0))
	var luz := DirectionalLight3D.new()
	luz.rotation = Vector3(-0.6, 0.5, 0)
	luz.light_energy = 1.3
	retrato.add_child(luz)
	var entorno := WorldEnvironment.new()
	entorno.environment = Environment.new()
	entorno.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	entorno.environment.ambient_light_color = Color(0.75, 0.75, 0.8)
	entorno.environment.ambient_light_energy = 0.8
	retrato.add_child(entorno)


## Empieza a hablar con "con_quien".
func abrir(el_mundo: Node, con_quien: Node) -> void:
	mundo = el_mundo
	persona = con_quien
	charla = persona.conversacion
	etiqueta_nombre.text = persona.nombre.to_upper()
	mundo.jugador.puede_moverse = false
	_montar_retrato()
	_mostrar(charla.empezar())


## Enseña una "pantalla" de la conversación: {"texto": lo que dice, "opciones": [{"texto", "id"}]}
func _mostrar(pantalla: Dictionary) -> void:
	texto.text = pantalla["texto"]
	texto.visible_characters = 0
	letras = 0.0
	opciones = pantalla["opciones"]
	for b in botones:
		b.queue_free()
	botones.clear()
	for i in opciones.size():
		var op: Dictionary = opciones[i]
		var b := Estilo.boton("%d.  %s" % [i + 1, op["texto"]], 700)
		b.custom_minimum_size.y = 30
		b.remove_theme_font_override("font")  # la del HUD (PT Sans Narrow)
		b.add_theme_font_size_override("font_size", 25)
		b.focus_mode = Control.FOCUS_NONE  # las teclas las lleva esta ventana (ver _input)
		if op.get("apagada", false):
			b.add_theme_color_override("font_color", Estilo.COLOR_TEXTO_APAGADO)
		b.pressed.connect(_elegir.bind(i))
		b.mouse_entered.connect(_marcar.bind(i))
		lista.add_child(b)
		botones.append(b)
	_marcar(0)
	_poner_confianza()
	_poner_confianza.call_deferred()  # (otra vez cuando la barra ya tiene su ancho)
	ayuda.text = "1-%d or W/S + E: answer    ·    Esc: leave" % opciones.size()


func _poner_confianza() -> void:
	var c: int = persona.confianza
	var palabra := "Neutral"
	var color := Estilo.COLOR_TEXTO_APAGADO
	if c < -20:
		palabra = "Hostile"
		color = Color(0.95, 0.3, 0.25)
	elif c < 10:
		palabra = "Wary of you"
		color = Color(0.95, 0.65, 0.3)
	elif c < 40:
		palabra = "Neutral"
		color = Color(0.85, 0.85, 0.75)
	elif c < 70:
		palabra = "Friendly"
		color = Color(0.6, 0.9, 0.5)
	else:
		palabra = "Trusts you"
		color = Color(0.45, 1.0, 0.55)
	if persona.get("aliado"):
		palabra = "With you"
		color = Color(0.6, 0.85, 1.0)
	etiqueta_confianza.text = "%s  (%+d)" % [palabra, c]
	etiqueta_confianza.add_theme_color_override("font_color", color)
	# La barra: desde el centro (0) hacia la izquierda o la derecha
	var ancho := fondo_barra.size.x if fondo_barra.size.x > 10.0 else 700.0
	var mitad := ancho / 2.0
	var largo := mitad * absf(c) / 100.0
	barra_confianza.color = color
	barra_confianza.size = Vector2(largo, 6)
	barra_confianza.position = Vector2(mitad if c >= 0 else mitad - largo, 0)
	var caracteres := {"amable": "Kind", "desconfiado": "Wary", "hostil": "Hostile"}
	var detalle := "%s  ·  Health %d/100" % [caracteres.get(persona.caracter, "?"), roundi(persona.salud)]
	if persona.get("ayudado"):
		detalle += "  ·  You helped them"
	if c < persona.CONFIANZA_ALIARSE and not persona.get("aliado"):
		detalle += "  ·  Will join you at trust %d" % persona.CONFIANZA_ALIARSE
	etiqueta_detalle.text = detalle


## Marca una respuesta (la que se elegiría con E).
func _marcar(i: int) -> void:
	if botones.is_empty():
		return
	elegida = wrapi(i, 0, botones.size())
	var normal: StyleBox = botones[0].get_theme_stylebox("hover")
	for j in botones.size():
		if j == elegida:
			botones[j].add_theme_stylebox_override("normal", normal)
			botones[j].add_theme_color_override("font_color", Color.WHITE)
		else:
			botones[j].remove_theme_stylebox_override("normal")
			botones[j].add_theme_stylebox_override("normal", Estilo.caja(Color(0.1, 0.09, 0.085, 0.75), Color(0.3, 0.25, 0.2, 0.8), 1, 18, 6))
			var apagada: bool = opciones[j].get("apagada", false)
			botones[j].add_theme_color_override("font_color", Estilo.COLOR_TEXTO_APAGADO if apagada else Estilo.COLOR_TEXTO)


func _elegir(i: int) -> void:
	if cerrando or i < 0 or i >= opciones.size():
		return
	# Si el texto aún se está escribiendo, la primera pulsación solo lo enseña entero
	if texto.visible_characters >= 0 and texto.visible_characters < texto.text.length():
		texto.visible_characters = -1
		return
	var siguiente: Dictionary = charla.elegir(opciones[i]["id"])
	if persona.get("remoto"):
		persona.charla_cambio()  # en compañía: se lo cuenta al anfitrión
	if siguiente.is_empty():
		cerrar()
	else:
		_mostrar(siguiente)


func cerrar(mensaje := "") -> void:
	if cerrando:
		return
	cerrando = true
	if is_instance_valid(persona):
		persona.terminar_charla()
	if mundo and not mundo.supervivencia.esta_muerto:
		mundo.jugador.puede_moverse = true
		if mensaje != "":
			mundo.mostrar_mensaje(mensaje, 3.0)
	# Se borra al final del fotograma: así la misma tecla E no vuelve a abrir la conversación
	queue_free()


func _input(evento: InputEvent) -> void:
	if not cerrando and (evento is InputEventJoypadButton or evento is InputEventJoypadMotion):
		_input_mando(evento)
		return
	if cerrando or not (evento is InputEventKey) or not evento.pressed:
		return
	var tecla: int = evento.physical_keycode
	var usada := true
	if evento.is_action_pressed("pausa"):
		cerrar()
	elif tecla >= KEY_1 and tecla <= KEY_9:
		if not evento.echo:
			_marcar(tecla - KEY_1)
			_elegir(tecla - KEY_1)
	elif tecla in [KEY_W, KEY_UP]:
		_marcar(elegida - 1)
	elif tecla in [KEY_S, KEY_DOWN]:
		_marcar(elegida + 1)
	elif tecla in [KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		if not evento.echo:
			_elegir(elegida)
	else:
		usada = false
	if usada:
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if cerrando:
		return
	# El texto va apareciendo poco a poco
	if texto.visible_characters >= 0:
		letras += VELOCIDAD_TEXTO * delta
		texto.visible_characters = int(letras)
		if texto.visible_characters >= texto.text.length():
			texto.visible_characters = -1
	# Se acaba sola si pasa algo
	if not is_instance_valid(persona) or mundo.supervivencia.esta_muerto:
		cerrar()
	elif persona.enfadado:
		pass  # le has amenazado: la ventana espera a que leas lo que te dice
	elif persona.estado == "huir":
		cerrar(persona.nombre + " runs away: there's an infected nearby!")
	elif persona.global_position.distance_to(mundo.jugador.global_position) > 4.5:
		cerrar()


## Con el mando: cruceta o stick arriba/abajo para elegir, ✕ para decir, ○ u Options para irse.
var _stick_antes := 0
func _input_mando(evento: InputEvent) -> void:
	var usada := true
	if evento is InputEventJoypadMotion:
		if evento.axis != JOY_AXIS_LEFT_Y:
			return
		var dir := 0 if absf(evento.axis_value) < 0.6 else int(signf(evento.axis_value))
		if dir != 0 and dir != _stick_antes:
			_marcar(elegida + dir)
		_stick_antes = dir
	elif not evento.pressed:
		return
	elif evento.button_index == JOY_BUTTON_DPAD_UP:
		_marcar(elegida - 1)
	elif evento.button_index == JOY_BUTTON_DPAD_DOWN:
		_marcar(elegida + 1)
	elif evento.button_index == JOY_BUTTON_A:
		_elegir(elegida)
	elif evento.button_index in [JOY_BUTTON_B, JOY_BUTTON_START]:
		cerrar()
	else:
		usada = false
	if usada:
		get_viewport().set_input_as_handled()
