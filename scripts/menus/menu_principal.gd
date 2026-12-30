extends Control
## Menú principal: es lo primero que se ve al abrir el juego.
## Botones: Nueva partida, Opciones, Créditos y Salir.
## Se maneja con flechas o W/S y se elige con Intro, Espacio o E (o con el ratón).
## Con el mando: cruceta o stick para moverse, ✕ para elegir y ○ para volver.
## El fondo es una escena 3D hecha para el menú (escenas/fondo_menu_3d.tscn): una calle del barrio
## de noche, con la luna, farolas que parpadean y un infectado que pasa despacio.
## Encima, un degradado oscuro a la izquierda para que el título y los botones se lean bien.

const Estilo = preload("res://scripts/menus/estilo_menu.gd")
const ESCENA_JUEGO := "res://escenas/mundo_3d.tscn"
const ESCENA_FONDO := preload("res://escenas/fondo_menu_3d.tscn")
const LOGO := preload("res://assets/propaganda/logo.png")

var fondo: Node3D  # la calle en 3D
var columna_botones: VBoxContainer
var boton_nueva: Button
var boton_continuar: Button = null  # solo si hay partida guardada
var ventana: Control = null  # opciones o créditos, cuando están abiertos
var boton_anterior: Control = null  # para volver a él al cerrar la ventana
var velo: ColorRect  # fundido a negro al empezar la partida
var empezando := false
var ayuda: Label  # abajo: con qué se maneja el menú (teclas o botones del mando)
var _esperando: Label = null  # "Connecting to the host..." mientras se entra en una partida online


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	get_tree().paused = false
	Ajustes.patio_vehiculos = false
	if Red.activa():
		Red.salir()  # al volver al menú se acaba la partida online

	fondo = ESCENA_FONDO.instantiate()
	add_child(fondo)
	_anadir_sombras()

	# Título y botones, a la izquierda
	var margen := MarginContainer.new()
	margen.set_anchors_preset(Control.PRESET_FULL_RECT)
	margen.add_theme_constant_override("margin_left", 70)
	margen.add_theme_constant_override("margin_top", 22)
	add_child(margen)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 6)
	columna.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	columna.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	margen.add_child(columna)

	# El título: POCALIPTO, real communism (dibujado por tools/propaganda/logo.py)
	var titulo := TextureRect.new()
	titulo.texture = LOGO
	titulo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	titulo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	titulo.custom_minimum_size = Vector2(610, 227)
	titulo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	titulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columna.add_child(titulo)
	var hueco := Control.new()
	hueco.custom_minimum_size.y = 6
	columna.add_child(hueco)

	columna_botones = VBoxContainer.new()
	columna_botones.add_theme_constant_override("separation", 9)
	columna_botones.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	columna.add_child(columna_botones)
	# "Continuar partida" solo aparece si hay una partida guardada
	var Partida = load("res://scripts/partida.gd")
	if Partida.existe():
		boton_continuar = _anadir_boton("Continue   (%s)" % Partida.resumen(), _continuar_partida)
	boton_nueva = _anadir_boton("New game", _nueva_partida)
	_anadir_boton("Play online", _abrir_online)
	_anadir_boton("Vehicle yard", _abrir_patio)
	_anadir_boton("Options", _abrir_opciones)
	_anadir_boton("Credits", _abrir_creditos)
	_anadir_boton("Log files", Registro.abrir_carpeta)  # beta: la carpeta con lo que pasó en tus partidas (scripts/registro.gd)
	_anadir_boton("Quit", _salir)

	ayuda = Estilo.etiqueta("", 15, Estilo.COLOR_TEXTO_APAGADO)
	ayuda.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	ayuda.offset_left = 74
	ayuda.offset_top = -46
	add_child(ayuda)

	velo = ColorRect.new()
	velo.color = Color(0, 0, 0, 1)
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(velo)
	create_tween().tween_property(velo, "color:a", 0.0, 0.8)

	if boton_continuar:
		boton_continuar.grab_focus.call_deferred()
	else:
		boton_nueva.grab_focus.call_deferred()


## La ayuda de abajo enseña los botones del mando o las teclas, según lo último que se haya tocado.
func _process(_delta: float) -> void:
	ayuda.text = "D-pad / Left stick: select    ·    ✕: accept    ·    ○: back" if Ajustes.usando_mando \
		else "Arrows / W S: select    ·    Enter / Space / E: accept"


func _anadir_boton(texto: String, accion: Callable) -> Button:
	var b := Estilo.boton(texto)
	b.pressed.connect(accion)
	columna_botones.add_child(b)
	return b


## Degradados oscuros encima de la calle: a la izquierda (detrás del título y los botones) y abajo
## (detrás de la ayuda). Se pintan una vez; no cambian.
func _anadir_sombras() -> void:
	var izquierda := Gradient.new()
	izquierda.set_color(0, Color(0, 0, 0, 0.8))
	izquierda.set_color(1, Color(0, 0, 0, 0.0))
	izquierda.add_point(0.6, Color(0, 0, 0, 0.45))
	var lado := _degradado(izquierda, Vector2(0, 0), Vector2(1, 0))
	lado.anchor_right = 0.62
	var abajo := Gradient.new()
	abajo.set_color(0, Color(0, 0, 0, 0.0))
	abajo.set_color(1, Color(0, 0, 0, 0.55))
	var pie := _degradado(abajo, Vector2(0, 0), Vector2(0, 1))
	pie.anchor_top = 0.8


func _degradado(colores: Gradient, desde: Vector2, hasta: Vector2) -> TextureRect:
	var textura := GradientTexture2D.new()
	textura.gradient = colores
	textura.fill_from = desde
	textura.fill_to = hasta
	textura.width = 256
	textura.height = 256
	var t := TextureRect.new()
	t.texture = textura
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(t)
	return t


# ---------------------------------------------------------------- botones

func _continuar_partida() -> void:
	Ajustes.cargar_partida = true
	# El personaje de esa partida (las guardadas antes de poder crearlo: Guido)
	Ajustes.personaje = load("res://scripts/partida.gd").cargar().get("personaje", {})
	_empezar_partida("Loading your game...")


## "New game": primero se crea el personaje (scripts/menus/editor_personaje.gd).
## El patio de pruebas: todos los vehículos juntos, sin infectados (scripts/3d/patio_vehiculos.gd)
func _abrir_patio() -> void:
	if empezando or ventana != null:
		return
	Ajustes.patio_vehiculos = true
	_empezar_partida("Parking all the vehicles...")


func _nueva_partida() -> void:
	if empezando or ventana != null:
		return
	boton_anterior = get_viewport().gui_get_focus_owner()
	Ajustes.cargar_partida = false
	# La primera vez: calibrar el brillo (de noche siempre se tiene que ver algo), y después el personaje
	if not Ajustes.brillo_calibrado:
		ventana = Control.new()
		ventana.set_script(load("res://scripts/menus/ventana_brillo.gd"))
		ventana.listo.connect(func():
			ventana = null
			_elegir_decreto(func(): _abrir_creador(func(): _empezar_partida())))
		add_child(ventana)
		return
	_elegir_decreto(func(): _abrir_creador(func(): _empezar_partida()))


## La campaña: antes del personaje se firma un decreto del Plan Quinquenal (la dificultad), scripts/menus/elegir_decreto.gd.
func _elegir_decreto(despues: Callable) -> void:
	Ajustes.decreto = "base"
	if not Fisica.on("campana"):
		despues.call()
		return
	ventana = Control.new()
	ventana.set_script(load("res://scripts/menus/elegir_decreto.gd"))
	ventana.elegido.connect(func():
		ventana.queue_free()
		ventana = null
		despues.call())
	ventana.cancelado.connect(func():
		ventana.queue_free()
		_al_cerrar_ventana())
	add_child(ventana)


## Abre "Create your survivor" y, al pulsar Start, guarda lo elegido y llama a "despues".
func _abrir_creador(despues: Callable) -> void:
	ventana = Control.new()
	# El editor nuevo, o el de siempre si los personajes nuevos están apagados (F2)
	ventana.set_script(load("res://scripts/menus/%s.gd" % ("editor_personaje" if Personajes.nuevos() else "crear_personaje")))
	ventana.elegido.connect(func(eleccion: Dictionary):
		Ajustes.personaje = eleccion
		Ajustes.guardar()
		ventana.queue_free()
		ventana = null
		despues.call())
	ventana.cancelado.connect(func():
		ventana.queue_free()
		_al_cerrar_ventana())
	add_child(ventana)


# ---------------------------------------------------------------- online (scripts/red.gd)

func _abrir_online(aviso := "") -> void:
	if empezando or ventana != null:
		return
	if aviso == "" or not is_instance_valid(boton_anterior):  # (con aviso se vuelve a abrir tras un fallo: vale el de antes)
		boton_anterior = get_viewport().gui_get_focus_owner()
	ventana = Control.new()
	ventana.set_script(load("res://scripts/menus/ventana_online.gd"))
	ventana.cerrada.connect(_al_cerrar_ventana)
	ventana.anfitrion.connect(_montar_online)
	ventana.unirse.connect(_unirse_online)
	add_child(ventana)
	if aviso != "":
		ventana.mostrar_aviso(aviso)


## Tú montas la partida: tu personaje (nuevo o el de la guardada), abrir la conexión y a jugar.
func _montar_online(cargar: bool) -> void:
	ventana.queue_free()
	ventana = null
	var montar := func():
		var error := Red.crear()
		if error != "":
			_abrir_online(error)
			return
		_empezar_partida("Loading your game..." if cargar else "Inventing a new neighbourhood...")
	Ajustes.cargar_partida = cargar
	if cargar:
		Ajustes.personaje = load("res://scripts/partida.gd").cargar().get("personaje", {})
		montar.call()
	else:
		_elegir_decreto(func(): _abrir_creador(montar))


## Entras en la partida de otro: tu personaje, conectar con el código y esperar a que te deje entrar.
func _unirse_online(codigo: String) -> void:
	ventana.queue_free()
	ventana = null
	Ajustes.cargar_partida = false
	_abrir_creador(func():
		var error := Red.unirse(codigo)
		if error != "":
			_abrir_online(error)
			return
		_esperando = Estilo.etiqueta("Connecting to the host...", 22)
		_esperando.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		_esperando.grow_horizontal = Control.GROW_DIRECTION_BOTH
		add_child(_esperando)
		empezando = true  # nada de tocar botones mientras tanto
		Red.conectado.connect(_al_conectar_online, CONNECT_ONE_SHOT)
		Red.fallo.connect(_al_fallar_online, CONNECT_ONE_SHOT))


func _fin_espera() -> void:
	if Red.conectado.is_connected(_al_conectar_online):
		Red.conectado.disconnect(_al_conectar_online)
	if Red.fallo.is_connected(_al_fallar_online):
		Red.fallo.disconnect(_al_fallar_online)
	if _esperando:
		_esperando.queue_free()
		_esperando = null
	empezando = false


func _al_conectar_online() -> void:
	_fin_espera()
	_empezar_partida("Joining the game...")


func _al_fallar_online(motivo: String) -> void:
	_fin_espera()
	_abrir_online(motivo)


func _empezar_partida(texto := "Inventing a new neighbourhood...") -> void:
	if empezando:
		return
	empezando = true
	# Pantalla de carga, con la fuente de 8 bits (Press Start 2P)
	var cargando := Estilo.etiqueta("LOADING...\n\n" + texto, 18)
	cargando.add_theme_font_override("font", Estilo.FUENTE_CARGA)
	cargando.add_theme_constant_override("line_spacing", 10)
	cargando.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	cargando.grow_horizontal = Control.GROW_DIRECTION_BOTH
	cargando.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cargando.modulate.a = 0.0
	add_child(cargando)
	var t := create_tween().set_parallel(true)
	t.tween_property(velo, "color:a", 1.0, 0.6)
	t.tween_property(cargando, "modulate:a", 1.0, 0.6)
	await t.finished
	# Dos fotogramas para que se vea el texto antes de construir el mundo
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().change_scene_to_file(ESCENA_JUEGO)


func _abrir_opciones() -> void:
	boton_anterior = get_viewport().gui_get_focus_owner()
	ventana = Control.new()
	ventana.set_script(load("res://scripts/menus/ventana_opciones.gd"))
	ventana.cerrada.connect(_al_cerrar_ventana)
	add_child(ventana)


func _abrir_creditos() -> void:
	boton_anterior = get_viewport().gui_get_focus_owner()
	ventana = Control.new()
	ventana.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var oscuro := ColorRect.new()
	oscuro.color = Color(0, 0, 0, 0.5)
	oscuro.set_anchors_preset(Control.PRESET_FULL_RECT)
	ventana.add_child(oscuro)
	var partes := Estilo.panel_centrado("CREDITS")
	ventana.add_child(partes[0])
	var columna: VBoxContainer = partes[1]
	columna.add_theme_constant_override("separation", 7)  # (con 14 no cabía en 720 de alto)
	var lineas := [
		["An idea by", 14, true], ["Conie", 21, false],
		["Programming", 14, true], ["Conie and Claude", 20, false],
		["Graphics and textures", 14, true], ["Made for Pocalipto, with free CC0 work from Poly Haven, Quaternius and MakeHuman", 17, false],
		["Sounds", 14, true], ["Made for Pocalipto, with CC0 recordings from Freesound", 17, false],
		["Made with", 14, true], ["Godot Engine and Jolt physics (MIT licence)", 17, false],
		["Fonts", 14, true], ["Pocalipto lettering, drawn for this game · PT Sans, PT Mono, VT323, Patrick Hand (OFL) · Yellowtail (Apache 2.0)", 17, false],
		["Thanks for playing.", 18, true],
	]
	for l in lineas:
		var e := Estilo.etiqueta(l[0], l[1], Estilo.COLOR_TEXTO_APAGADO if l[2] else Estilo.COLOR_TEXTO)
		e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if l[2] and columna.get_child_count() > 1:  # un respiro antes de cada apartado
			var aire := Control.new()
			aire.custom_minimum_size.y = 8
			columna.add_child(aire)
		columna.add_child(e)
	var volver := Estilo.boton("Back", 200)
	volver.alignment = HORIZONTAL_ALIGNMENT_CENTER
	var fila := CenterContainer.new()
	fila.add_child(volver)
	columna.add_child(fila)
	volver.pressed.connect(_cerrar_creditos)
	add_child(ventana)
	volver.grab_focus.call_deferred()


func _cerrar_creditos() -> void:
	ventana.queue_free()
	_al_cerrar_ventana()


func _al_cerrar_ventana() -> void:
	ventana = null
	if boton_anterior and is_instance_valid(boton_anterior):
		boton_anterior.grab_focus()
	else:
		boton_nueva.grab_focus()


func _salir() -> void:
	get_tree().quit()


func _unhandled_input(evento: InputEvent) -> void:
	# Esc en los créditos vuelve al menú (las opciones lo hacen por su cuenta)
	if evento.is_action_pressed("ui_cancel") and ventana != null and not ventana.has_signal("cerrada"):
		get_viewport().set_input_as_handled()
		_cerrar_creditos()
