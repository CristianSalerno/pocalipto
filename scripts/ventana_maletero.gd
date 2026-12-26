extends CanvasLayer
## EL BAÚL DE UN VEHÍCULO (VH-04). Se abre con E detrás del vehículo; la tapa se levanta de verdad.
## A la izquierda la mochila, a la derecha el baúl: cada cuadradito es un hueco, y el baúl tiene
## más o menos huecos según el modelo (datos/vehiculos.gd, "maletero"). Es compartido en el online.
##
## Teclas: W/A/S/D o flechas eligen · E, Intro o Espacio pasa UNO · R pasa TODOS los de ese tipo ·
## F guarda de una vez todo lo que ya hay en el baúl · Esc, Tab o I cierra.
## Ratón: clic izquierdo pasa uno, clic derecho pasa todos.

const Estilo = preload("res://scripts/menus/estilo_menu.gd")
const DatosObjetos = preload("res://datos/objetos.gd")
const NO_SE_GUARDA := ["p"]  # la pala la llevas siempre encima
const DISTANCIA_MAXIMA := 3.0  # metros desde la chapa
const HUECO := 58.0
const COLUMNAS := [4, 8]

var mundo: Node
var vehiculo: Node3D
var lado := 0
var elegido := [0, 0]
var montones := [[], []]  # [letra, cantidad] de cada hueco ocupado
var rejas: Array[GridContainer] = []
var titulos: Array[Label] = []
var nota: Label
var titulo: Label
var cerrando := false
var _firma := 0
var _sonido: AudioStreamPlayer


func _ready() -> void:
	layer = 10
	add_to_group("dialogo_abierto")
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0.45)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)
	var partes: Array = Estilo.panel_centrado(_dice("titulo_ventana", "TRUNK"))
	add_child(partes[0])
	var columna: VBoxContainer = partes[1]
	titulo = _etiqueta("", 20, Estilo.COLOR_ACENTO)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(titulo)
	var lados := HBoxContainer.new()
	lados.add_theme_constant_override("separation", 34)
	columna.add_child(lados)
	for i in 2:
		var caja := VBoxContainer.new()
		caja.add_theme_constant_override("separation", 8)
		lados.add_child(caja)
		var t := _etiqueta("", 17)
		caja.add_child(t)
		titulos.append(t)
		var reja := GridContainer.new()
		reja.columns = COLUMNAS[i]
		reja.add_theme_constant_override("h_separation", 5)
		reja.add_theme_constant_override("v_separation", 5)
		caja.add_child(reja)
		rejas.append(reja)
	nota = _etiqueta(" ", 16, Color(0.95, 0.85, 0.55))
	nota.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(nota)
	var ayuda := _etiqueta("E / click: move one  ·  R / right click: move the pile  ·  F: stash what matches  ·  Esc: close", 13, Estilo.COLOR_TEXTO_APAGADO)
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(ayuda)
	_sonido = AudioStreamPlayer.new()
	_sonido.volume_db = -14.0
	add_child(_sonido)


func abrir(el_mundo: Node, el_vehiculo: Node3D) -> void:
	mundo = el_mundo
	vehiculo = el_vehiculo
	mundo.jugador.puede_moverse = false
	titulo.text = String(vehiculo.datos.nombre)
	for p in vehiculo.partes_del_baul():
		vehiculo.mover_pieza(p, 1.0, 0.45)
	_sonar(_dice("sonido_abrir", "puerta_abre"))
	lado = 0 if vehiculo.maletero.is_empty() else 1
	_actualizar()


## Lo que no es un vehículo (un cuerpo, por ejemplo) trae sus propias palabras y su sonido.
func _dice(campo: String, normal: String) -> String:
	var v: Variant = vehiculo.get(campo) if vehiculo else null
	return v if v is String else normal


func _sonar(cual: String) -> void:
	_sonido.stream = load("res://assets/audio/sfx/%s.wav" % cual)
	_sonido.play()


static func _pila(tipo: String) -> int:
	return maxi(int(DatosObjetos.OBJETOS[tipo].get("pila", 1)), 1)


## Parte una cantidad en montones de hueco: 25 clavos con pila de 20 son dos huecos.
static func _partir(tipo: String, n: int) -> Array:
	var l := []
	while n > 0:
		l.append([tipo, mini(n, _pila(tipo))])
		n -= _pila(tipo)
	return l


func _actualizar() -> void:
	montones = [[], []]
	for nombre in mundo.mochila.contenido:
		var t: String = mundo.mochila.tipo_de(nombre)
		if t != "":
			montones[0].append_array(_partir(t, mundo.mochila.cantidad(nombre)))
	for t in DatosObjetos.OBJETOS:
		if vehiculo.maletero.has(t):
			montones[1].append_array(_partir(t, vehiculo.maletero[t]))
	_firma = _huella()
	titulos[0].text = "BACKPACK   %.1f / %d kg" % [mundo.mochila.peso_total(), int(mundo.mochila.peso_maximo())]
	titulos[1].text = _dice("titulo_ventana", "TRUNK") + "   %d / %d slots" % [vehiculo.maletero_usados(), vehiculo.huecos_maletero()]
	for i in 2:
		for h in rejas[i].get_children():
			rejas[i].remove_child(h)
			h.queue_free()
		var total := _total(i)
		elegido[i] = clampi(elegido[i], 0, total - 1)
		for j in total:
			rejas[i].add_child(_cuadro(i, j))


func _total(i: int) -> int:
	return maxi(int(mundo.mochila.HUECOS) if i == 0 else int(vehiculo.huecos_maletero()), maxi(montones[i].size(), 1))


func _huella() -> int:
	return hash([mundo.mochila.contenido, vehiculo.maletero])


func _cuadro(i: int, j: int) -> Control:
	var marcado: bool = i == lado and j == elegido[i]
	var p := Panel.new()
	p.custom_minimum_size = Vector2(HUECO, HUECO)
	if marcado:
		p.add_theme_stylebox_override("panel", Estilo.caja(Color(0.32, 0.12, 0.06, 0.95), Estilo.COLOR_ACENTO, 3, 0, 0))
	else:
		p.add_theme_stylebox_override("panel", Estilo.caja(Color(0.1, 0.09, 0.085, 0.8), Color(0.3, 0.25, 0.2, 0.8), 1, 0, 0))
	if j < montones[i].size():
		var tipo: String = montones[i][j][0]
		var ruta: String = DatosObjetos.OBJETOS[tipo].get("icono", "")
		var icono := TextureRect.new()
		icono.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
		icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icono.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if ruta != "" and ResourceLoader.exists(ruta):
			icono.texture = load(ruta)
		p.add_child(icono)
		p.tooltip_text = _nombre(tipo)
		if montones[i][j][1] > 1:
			var n := _etiqueta(str(montones[i][j][1]), 15, Color.WHITE)
			n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			n.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			n.add_theme_color_override("font_outline_color", Color.BLACK)
			n.add_theme_constant_override("outline_size", 6)
			n.mouse_filter = Control.MOUSE_FILTER_IGNORE
			p.add_child(n)
	p.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			lado = i
			elegido[i] = j
			_pasar(ev.button_index == MOUSE_BUTTON_RIGHT))
	return p


func _nombre(tipo: String) -> String:
	return DatosObjetos.OBJETOS[tipo]["nombre"]


func _pasar(todos: bool) -> void:
	if elegido[lado] >= montones[lado].size():
		_actualizar()
		return
	var tipo: String = montones[lado][elegido[lado]][0]
	var nombre := _nombre(tipo)
	if lado == 0:
		var n := _guardar(tipo, mundo.mochila.cantidad(nombre) if todos else 1)
		if tipo in NO_SE_GUARDA:
			nota.text = "You always keep the %s with you." % nombre.to_lower()
		elif n == 0:
			nota.text = _dice("texto_lleno", "The trunk is full.")
		else:
			nota.text = "Stored: %s x%d" % [nombre, n]
			_sonar("golpe_seco")
	else:
		var quiere: int = int(vehiculo.maletero.get(tipo, 0)) if todos else 1
		var n: int = mundo.mochila.anadir(tipo, quiere)
		if n > 0:
			vehiculo.maletero_cambia(tipo, -n)
			nota.text = "You take: %s x%d" % [nombre, n]
			_sonar("rodar_ropa")
		else:
			nota.text = mundo.mochila.motivo_lleno(tipo)
	_actualizar()


func _guardar(tipo: String, cuantos: int) -> int:
	if tipo in NO_SE_GUARDA:
		return 0
	var n: int = mundo.mochila.quitar(_nombre(tipo), mini(cuantos, vehiculo.maletero_cabe(tipo)))
	if n > 0:
		vehiculo.maletero_cambia(tipo, n)
	return n


## Guarda de la mochila todo lo que ya tenga un montón en el baúl.
func _guardar_iguales() -> void:
	var total := 0
	for t in vehiculo.maletero.keys():
		total += _guardar(t, mundo.mochila.cantidad(_nombre(t)))
	nota.text = "Stashed %d items." % total if total > 0 else "Nothing in your backpack matches."
	if total > 0:
		_sonar("golpe_seco")
	_actualizar()


func cerrar() -> void:
	if cerrando:
		return
	cerrando = true
	if is_instance_valid(vehiculo) and not (vehiculo is Vehiculo and vehiculo.extra.get("cajon", false)):  # (con el cajón afuera no cierran)
		for p in vehiculo.partes_del_baul():
			vehiculo.mover_pieza(p, 0.0, 0.3)
	if mundo and not mundo.supervivencia.esta_muerto:
		mundo.jugador.puede_moverse = true
	queue_free()


func _mover(dx: int, dy: int) -> void:
	var col: int = COLUMNAS[lado]
	var x: int = elegido[lado] % col
	var y: int = elegido[lado] / col
	if dx != 0:
		if x + dx < 0 and lado == 1:
			lado = 0
			elegido[0] = mini(y * COLUMNAS[0] + COLUMNAS[0] - 1, _total(0) - 1)
		elif (x + dx >= col or elegido[lado] + dx >= _total(lado)) and lado == 0:
			lado = 1
			elegido[1] = mini(y * COLUMNAS[1], _total(1) - 1)
		elif x + dx >= 0 and x + dx < col:
			elegido[lado] = mini(elegido[lado] + dx, _total(lado) - 1)
	var nuevo: int = elegido[lado] + dy * col
	if dy != 0 and nuevo >= 0 and nuevo < _total(lado):
		elegido[lado] = nuevo
	if elegido[lado] < montones[lado].size():
		nota.text = _nombre(montones[lado][elegido[lado]][0])
	else:
		nota.text = " "
	_actualizar()


func _input(evento: InputEvent) -> void:
	if cerrando or not evento.is_pressed():
		return
	var usada := true
	if evento is InputEventJoypadButton:
		match evento.button_index:
			JOY_BUTTON_DPAD_UP: _mover(0, -1)
			JOY_BUTTON_DPAD_DOWN: _mover(0, 1)
			JOY_BUTTON_DPAD_LEFT: _mover(-1, 0)
			JOY_BUTTON_DPAD_RIGHT: _mover(1, 0)
			JOY_BUTTON_A: _pasar(false)
			JOY_BUTTON_X: _pasar(true)
			JOY_BUTTON_Y: _guardar_iguales()
			JOY_BUTTON_B, JOY_BUTTON_START: cerrar()
			_: usada = false
	elif evento is InputEventKey:
		if evento.is_action_pressed("pausa"):
			cerrar()
		else:
			match evento.physical_keycode:
				KEY_TAB, KEY_I: cerrar()
				KEY_W, KEY_UP: _mover(0, -1)
				KEY_S, KEY_DOWN: _mover(0, 1)
				KEY_A, KEY_LEFT: _mover(-1, 0)
				KEY_D, KEY_RIGHT: _mover(1, 0)
				KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: _pasar(false)
				KEY_R:
					if not evento.echo:
						_pasar(true)
				KEY_F:
					if not evento.echo:
						_guardar_iguales()
				_: usada = false
	else:
		usada = false
	if usada and is_inside_tree():
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if cerrando:
		return
	if not is_instance_valid(vehiculo) or vehiculo.is_queued_for_deletion() or mundo.supervivencia.esta_muerto \
			or vehiculo.distancia_a(mundo.jugador.global_position) > DISTANCIA_MAXIMA:
		cerrar()
	elif _huella() != _firma:  # un amigo movió algo
		_actualizar()


func _etiqueta(texto: String, tam := 18, color := Estilo.COLOR_TEXTO) -> Label:
	var e := Estilo.etiqueta(texto, roundi(tam * 1.35), color)
	e.remove_theme_font_override("font")
	return e
