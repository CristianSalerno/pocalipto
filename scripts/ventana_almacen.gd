extends CanvasLayer
## VENTANA DEL ALMACÉN DE LA BASE (PS-05). Se abre con E en una caja de almacén.
## A la izquierda lo que llevas en la mochila; a la derecha lo que hay en el almacén.
## El almacén es compartido: tus aliados que vigilan la base dejan ahí lo que encuentran
## y cada mañana comen y beben de ahí (ver scripts/3d/superviviente_3d.gd).
##
## Teclas (todo con teclado; el ratón también vale):
##   W / S o flechas arriba y abajo : elegir objeto
##   A / D o flechas izquierda y derecha : cambiar de lado (mochila o almacén)
##   E, Intro o Espacio : pasar UNO al otro lado          R : pasarlos TODOS
##   Esc, Tab o I : cerrar
## Con el mando: cruceta para elegir, ✕ pasa uno, □ pasa todos, ○ cierra.
## Ratón: clic izquierdo pasa uno, clic derecho pasa todos.

const Estilo = preload("res://scripts/menus/estilo_menu.gd")
const DatosObjetos = preload("res://datos/objetos.gd")
const NO_SE_GUARDA := ["p"]  # la pala la llevas siempre encima
const DISTANCIA_MAXIMA := 3.5  # si te alejas más de la caja, se cierra

var mundo: Node
var caja: Node3D
var deposito: Node  # quién lleva la cuenta: el mundo (almacén de la base) o la propia caja (armario de un garage)
var lado := 0  # 0 = mochila, 1 = almacén
var elegido := [0, 0]  # objeto elegido en cada lado
var listas: Array[VBoxContainer] = []
var titulos: Array[Label] = []
var tipos := [[], []]  # letras de los objetos de cada lado, en el orden en que se ven
var nota: Label
var etiqueta_notas: Label
var cerrando := false


func _ready() -> void:
	layer = 10
	add_to_group("ventana_almacen")  # (online: se refresca si otro mete o saca)
	add_to_group("dialogo_abierto")  # mundo_3d.gd no mueve al personaje mientras exista
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.5)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)
	var partes: Array = Estilo.panel_centrado("BASE STORAGE")
	add_child(partes[0])
	var columna: VBoxContainer = partes[1]
	var lados := HBoxContainer.new()
	lados.add_theme_constant_override("separation", 26)
	columna.add_child(lados)
	for i in 2:
		var caja_lado := VBoxContainer.new()
		caja_lado.custom_minimum_size = Vector2(330, 330)
		caja_lado.add_theme_constant_override("separation", 6)
		lados.add_child(caja_lado)
		var t := _etiqueta("", 20)
		caja_lado.add_child(t)
		titulos.append(t)
		var lista := VBoxContainer.new()
		lista.add_theme_constant_override("separation", 3)
		caja_lado.add_child(lista)
		listas.append(lista)
	nota = _etiqueta("", 16, Color(0.95, 0.85, 0.55))
	nota.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(nota)
	etiqueta_notas = _etiqueta("", 14, Estilo.COLOR_TEXTO_APAGADO)
	etiqueta_notas.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta_notas.custom_minimum_size.x = 690
	columna.add_child(etiqueta_notas)
	var ayuda := _etiqueta("W/S: select  ·  A/D: backpack or storage  ·  E: move one  ·  R: move all  ·  Esc: close", 13, Estilo.COLOR_TEXTO_APAGADO)
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(ayuda)


func abrir(el_mundo: Node, la_caja: Node3D) -> void:
	mundo = el_mundo
	caja = la_caja
	deposito = caja if caja.has_method("almacen_cuantos") else mundo
	mundo.jugador.puede_moverse = false
	if caja.get("TITULO") != null:  # el armario de un garage tiene su propio letrero
		var viejo := etiqueta_notas.get_parent().get_child(0)
		var letrero := Estilo.banda(caja.TITULO, 30)
		viejo.add_sibling(letrero)
		viejo.free()
		etiqueta_notas.text = caja.NOTA
	elif mundo.notas_almacen.is_empty():
		etiqueta_notas.text = "Allies guarding the base will leave what they find here, and every morning they'll take 1 can and 1 water."
	else:
		etiqueta_notas.text = "Latest news:  " + "   ·   ".join(PackedStringArray(mundo.notas_almacen.slice(0, 3)))
	# Si la mochila está vacía, empieza en el lado del almacén
	lado = 1 if mundo.mochila.contenido.is_empty() else 0
	_actualizar()


func _nombre(tipo: String) -> String:
	return DatosObjetos.OBJETOS[tipo]["nombre"]


func _actualizar() -> void:
	tipos[0] = []
	for nombre in mundo.mochila.contenido:
		var t: String = mundo.mochila.tipo_de(nombre)
		if t != "":
			tipos[0].append(t)
	tipos[1] = []
	for t in DatosObjetos.OBJETOS:  # siempre en el mismo orden
		if deposito.almacen_cuantos(t) > 0:
			tipos[1].append(t)
	titulos[0].text = "YOUR BACKPACK  (%d/%d slots · %.1f/%d kg)" % [mundo.mochila.huecos_usados(), mundo.mochila.HUECOS, mundo.mochila.peso_total(), int(mundo.mochila.peso_maximo())]
	titulos[1].text = "STORAGE  (%d items)" % deposito.almacen_total()
	for i in 2:
		elegido[i] = clampi(elegido[i], 0, maxi(0, tipos[i].size() - 1))
		for hijo in listas[i].get_children():
			hijo.queue_free()
		if tipos[i].is_empty():
			listas[i].add_child(_etiqueta("  (empty)", 16, Estilo.COLOR_TEXTO_APAGADO))
		for j in tipos[i].size():
			listas[i].add_child(_fila(i, j))


func _fila(i: int, j: int) -> Control:
	var tipo: String = tipos[i][j]
	var cuantos: int = mundo.mochila.cantidad(_nombre(tipo)) if i == 0 else deposito.almacen_cuantos(tipo)
	var marcado: bool = i == lado and j == elegido[i]
	var panel := PanelContainer.new()
	if marcado:
		var s := Estilo.caja(Color(0.32, 0.12, 0.06, 0.92), Estilo.COLOR_ACENTO, 2, 10, 3)
		s.border_width_left = 6
		panel.add_theme_stylebox_override("panel", s)
	else:
		panel.add_theme_stylebox_override("panel", Estilo.caja(Color(0.1, 0.09, 0.085, 0.75), Color(0.3, 0.25, 0.2, 0.8), 1, 10, 3))
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(fila)
	var icono := TextureRect.new()
	icono.custom_minimum_size = Vector2(32, 32)
	icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icono.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icono.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ruta: String = DatosObjetos.OBJETOS[tipo].get("icono", "")
	if ruta != "" and ResourceLoader.exists(ruta):
		icono.texture = load(ruta)
	fila.add_child(icono)
	var texto := _etiqueta(_nombre(tipo), 17, Color.WHITE if marcado else Estilo.COLOR_TEXTO)
	texto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_child(texto)
	var numero := _etiqueta("x%d" % cuantos, 17, Color.WHITE if marcado else Estilo.COLOR_TEXTO)
	numero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_child(numero)
	panel.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			lado = i
			elegido[i] = j
			_pasar(ev.button_index == MOUSE_BUTTON_RIGHT))
	return panel


## Pasa el objeto elegido al otro lado: uno, o todos.
func _pasar(todos: bool) -> void:
	if tipos[lado].is_empty():
		return
	var tipo: String = tipos[lado][elegido[lado]]
	var nombre := _nombre(tipo)
	if lado == 0:
		if tipo in NO_SE_GUARDA:
			nota.text = "You always keep the %s with you." % nombre.to_lower()
			return
		var n: int = mundo.mochila.quitar(nombre, mundo.mochila.cantidad(nombre) if todos else 1)
		deposito.almacen_meter(tipo, n)
		nota.text = "You store: %s x%d" % [nombre, n]
	else:
		var quiere: int = deposito.almacen_cuantos(tipo) if todos else mini(1, deposito.almacen_cuantos(tipo))
		var n: int = mundo.mochila.anadir(tipo, quiere)
		deposito.almacen_sacar(tipo, n)
		if n == 0:
			nota.text = mundo.mochila.motivo_lleno(tipo)
		elif n < quiere:
			nota.text = "You take %s x%d (nothing more fits)" % [nombre, n]
		else:
			nota.text = "You take from the storage: %s x%d" % [nombre, n]
	_actualizar()


func cerrar() -> void:
	if cerrando:
		return
	cerrando = true
	if mundo and not mundo.supervivencia.esta_muerto:
		mundo.jugador.puede_moverse = true
	queue_free()  # al final del fotograma: así la misma tecla no vuelve a abrirla


func _mover(dl: int, de: int) -> void:
	if dl != 0:
		lado = clampi(lado + dl, 0, 1)
	if de != 0 and not tipos[lado].is_empty():
		elegido[lado] = wrapi(elegido[lado] + de, 0, tipos[lado].size())
	_actualizar()


func _input(evento: InputEvent) -> void:
	if cerrando:
		return
	if evento is InputEventJoypadButton or evento is InputEventJoypadMotion:
		_input_mando(evento)
		return
	if not (evento is InputEventKey) or not evento.pressed:
		return
	var tecla: int = evento.physical_keycode
	var usada := true
	if evento.is_action_pressed("pausa") or tecla in [KEY_TAB, KEY_I]:
		cerrar()
	elif tecla in [KEY_W, KEY_UP]:
		_mover(0, -1)
	elif tecla in [KEY_S, KEY_DOWN]:
		_mover(0, 1)
	elif tecla in [KEY_A, KEY_LEFT]:
		_mover(-1, 0)
	elif tecla in [KEY_D, KEY_RIGHT]:
		_mover(1, 0)
	elif tecla in [KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		_pasar(false)
	elif tecla == KEY_R:
		if not evento.echo:
			_pasar(true)
	else:
		usada = false
	if usada:
		get_viewport().set_input_as_handled()


var _stick_antes := Vector2i.ZERO
func _input_mando(evento: InputEvent) -> void:
	var usada := true
	if evento is InputEventJoypadMotion:
		if evento.axis != JOY_AXIS_LEFT_X and evento.axis != JOY_AXIS_LEFT_Y:
			return
		var dir := 0 if absf(evento.axis_value) < 0.6 else int(signf(evento.axis_value))
		if evento.axis == JOY_AXIS_LEFT_Y:
			if dir != 0 and dir != _stick_antes.y:
				_mover(0, dir)
			_stick_antes.y = dir
		else:
			if dir != 0 and dir != _stick_antes.x:
				_mover(dir, 0)
			_stick_antes.x = dir
	elif not evento.pressed:
		return
	elif evento.button_index == JOY_BUTTON_DPAD_UP:
		_mover(0, -1)
	elif evento.button_index == JOY_BUTTON_DPAD_DOWN:
		_mover(0, 1)
	elif evento.button_index == JOY_BUTTON_DPAD_LEFT:
		_mover(-1, 0)
	elif evento.button_index == JOY_BUTTON_DPAD_RIGHT:
		_mover(1, 0)
	elif evento.button_index == JOY_BUTTON_A:
		_pasar(false)
	elif evento.button_index == JOY_BUTTON_X:
		_pasar(true)
	elif evento.button_index in [JOY_BUTTON_B, JOY_BUTTON_START]:
		cerrar()
	else:
		usada = false
	if usada:
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if cerrando:
		return
	if not is_instance_valid(caja) or caja.is_queued_for_deletion() or mundo.supervivencia.esta_muerto \
			or caja.global_position.distance_to(mundo.jugador.global_position) > DISTANCIA_MAXIMA:
		cerrar()


## Un texto con la fuente del HUD y del inventario (PT Sans Narrow), un poco más grande porque es más fina.
func _etiqueta(texto: String, tam := 18, color := Estilo.COLOR_TEXTO) -> Label:
	var e := Estilo.etiqueta(texto, roundi(tam * 1.35), color)
	e.remove_theme_font_override("font")
	return e
