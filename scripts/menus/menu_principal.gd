extends Control
## Menú principal: es lo primero que se ve al abrir el juego.
## Botones: Nueva partida, Opciones, Créditos y Salir.
## Se maneja con flechas o W/S y se elige con Intro, Espacio o E (o con el ratón).
## El fondo (cielo de noche, luna, casas en ruinas y una farola que parpadea)
## se dibuja con código en _dibujar_fondo().

const Estilo = preload("res://scripts/menus/estilo_menu.gd")
const ESCENA_JUEGO := "res://escenas/mundo_3d.tscn"
const VERSION := "version 0.1 · prototype"

var fondo: Control
var columna_botones: VBoxContainer
var boton_nueva: Button
var boton_continuar: Button = null  # solo si hay partida guardada
var ventana: Control = null  # opciones o créditos, cuando están abiertos
var boton_anterior: Control = null  # para volver a él al cerrar la ventana
var velo: ColorRect  # fundido a negro al empezar la partida
var tiempo := 0.0
var estrellas := []  # [posición (0..1), tamaño, fase del parpadeo]
var empezando := false
var _esperando: Label = null  # "Connecting to the host..." mientras se entra en una partida online


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	get_tree().paused = false
	if Red.activa():
		Red.salir()  # al volver al menú se acaba la partida online

	# Estrellas en sitios al azar (siempre los mismos)
	var azar := RandomNumberGenerator.new()
	azar.seed = 1984
	for i in 140:
		estrellas.append([Vector2(azar.randf(), azar.randf() * 0.62), azar.randf_range(0.6, 1.8), azar.randf() * TAU])

	fondo = Control.new()
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fondo.draw.connect(_dibujar_fondo)
	add_child(fondo)

	# Título y botones, a la izquierda
	var margen := MarginContainer.new()
	margen.set_anchors_preset(Control.PRESET_FULL_RECT)
	margen.add_theme_constant_override("margin_left", 90)
	margen.add_theme_constant_override("margin_top", 70)
	add_child(margen)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 6)
	columna.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	columna.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	margen.add_child(columna)

	var titulo := Estilo.etiqueta("POCALIPTO", 92, Color(0.92, 0.84, 0.68))
	titulo.add_theme_constant_override("shadow_offset_x", 4)
	titulo.add_theme_constant_override("shadow_offset_y", 4)
	titulo.add_theme_color_override("font_shadow_color", Color(0.45, 0.08, 0.03, 0.9))
	titulo.add_theme_font_override("font", Estilo.FUENTE_LOGO)  # el logo, en Bungee
	columna.add_child(titulo)
	columna.add_child(Estilo.etiqueta("Survive one more night.", 22, Estilo.COLOR_TEXTO_APAGADO))
	var hueco := Control.new()
	hueco.custom_minimum_size.y = 50
	columna.add_child(hueco)

	columna_botones = VBoxContainer.new()
	columna_botones.add_theme_constant_override("separation", 12)
	columna_botones.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	columna.add_child(columna_botones)
	# "Continuar partida" solo aparece si hay una partida guardada
	var Partida = load("res://scripts/partida.gd")
	if Partida.existe():
		boton_continuar = _anadir_boton("Continue   (%s)" % Partida.resumen(), _continuar_partida)
	boton_nueva = _anadir_boton("New game", _nueva_partida)
	_anadir_boton("Play online", _abrir_online)
	_anadir_boton("Options", _abrir_opciones)
	_anadir_boton("Credits", _abrir_creditos)
	_anadir_boton("Quit", _salir)

	var ayuda := Estilo.etiqueta("Arrows / W S: select    ·    Enter / Space / E: accept", 15, Estilo.COLOR_TEXTO_APAGADO)
	ayuda.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	ayuda.offset_left = 90
	ayuda.offset_top = -46
	add_child(ayuda)
	var version := Estilo.etiqueta(VERSION, 14, Estilo.COLOR_TEXTO_APAGADO)
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	version.offset_left = -300
	version.offset_right = -20
	version.offset_top = -40
	add_child(version)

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


func _anadir_boton(texto: String, accion: Callable) -> Button:
	var b := Estilo.boton(texto)
	b.pressed.connect(accion)
	columna_botones.add_child(b)
	return b


func _process(delta: float) -> void:
	tiempo += delta
	fondo.queue_redraw()


# ---------------------------------------------------------------- botones

func _continuar_partida() -> void:
	Ajustes.cargar_partida = true
	# El personaje de esa partida (las guardadas antes de poder crearlo: Guido)
	Ajustes.personaje = load("res://scripts/partida.gd").cargar().get("personaje", {})
	_empezar_partida("Loading your game...")


## "New game": primero se crea el personaje (scripts/menus/crear_personaje.gd).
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
			_abrir_creador(func(): _empezar_partida()))
		add_child(ventana)
		return
	_abrir_creador(func(): _empezar_partida())


## Abre "Create your survivor" y, al pulsar Start, guarda lo elegido y llama a "despues".
func _abrir_creador(despues: Callable) -> void:
	ventana = Control.new()
	ventana.set_script(load("res://scripts/menus/crear_personaje.gd"))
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
	if boton_anterior == null or not is_instance_valid(boton_anterior):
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
		_abrir_creador(montar)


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
	var lineas := [
		["An idea by", 16, true], ["Conie", 24, false], ["", 6, false],
		["Programming", 16, true], ["Conie and Claude", 22, false], ["", 6, false],
		["Graphics and textures", 16, true], ["Placeholder, made for Pocalipto", 20, false], ["", 6, false],
		["Made with", 16, true], ["Godot Engine and Jolt physics (MIT licence)", 20, false], ["", 6, false],
		["Fonts", 16, true], ["Bungee, Russo One, VT323, Press Start 2P · Google Fonts (OFL licence)", 18, false], ["", 6, false],
		["Thanks for playing.", 18, true],
	]
	for l in lineas:
		var e := Estilo.etiqueta(l[0], l[1], Estilo.COLOR_TEXTO_APAGADO if l[2] else Estilo.COLOR_TEXTO)
		e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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


# ---------------------------------------------------------------- fondo dibujado

func _dibujar_fondo() -> void:
	var tam := fondo.size
	var horizonte := tam.y * 0.74

	# Cielo: de azul casi negro arriba a un rojo apagado en el horizonte
	var arriba := Color(0.02, 0.025, 0.05)
	var abajo := Color(0.2, 0.07, 0.05)
	fondo.draw_rect(Rect2(Vector2.ZERO, tam), abajo)
	var franjas := 48
	for i in franjas:
		var t0 := float(i) / franjas
		var c := arriba.lerp(abajo, pow(t0, 2.2))
		fondo.draw_rect(Rect2(0, horizonte * t0, tam.x, horizonte / franjas + 1), c)

	# Estrellas que parpadean
	for e in estrellas:
		var brillo := 0.45 + 0.4 * sin(tiempo * 1.7 + e[2])
		fondo.draw_circle(e[0] * tam, e[1], Color(0.9, 0.9, 1.0, brillo * (1.0 - e[0].y)))

	# Luna con halo
	var luna := Vector2(tam.x * 0.78, tam.y * 0.2)
	for i in range(6, 0, -1):
		fondo.draw_circle(luna, 46.0 + i * 16.0, Color(0.6, 0.65, 0.8, 0.025))
	fondo.draw_circle(luna, 46.0, Color(0.88, 0.88, 0.8))
	fondo.draw_circle(luna + Vector2(-14, -8), 9.0, Color(0.78, 0.78, 0.72))
	fondo.draw_circle(luna + Vector2(12, 14), 6.0, Color(0.8, 0.8, 0.74))
	fondo.draw_circle(luna + Vector2(18, -16), 4.0, Color(0.8, 0.8, 0.74))

	# Casas lejanas (más claras) y cercanas (casi negras), algunas en ruinas
	fondo.draw_rect(Rect2(0, horizonte, tam.x, tam.y - horizonte), Color(0.07, 0.05, 0.06))
	_casas(tam, horizonte + 8, 0.55, Color(0.07, 0.05, 0.06), 7)
	fondo.draw_rect(Rect2(0, horizonte + 8, tam.x, tam.y - horizonte), Color(0.045, 0.035, 0.04))
	_casas(tam, horizonte + 40, 1.0, Color(0.025, 0.02, 0.025), 3)

	# Suelo
	fondo.draw_rect(Rect2(0, horizonte + 40, tam.x, tam.y - horizonte - 40), Color(0.02, 0.018, 0.02))

	# Farola con luz que parpadea de vez en cuando
	var base := Vector2(tam.x * 0.62, horizonte + 46)
	var cabeza := base + Vector2(0, -230)
	var parpadeo := 1.0
	var ciclo := fmod(tiempo, 5.3)
	if ciclo > 4.6 and ciclo < 4.75 or ciclo > 4.85 and ciclo < 4.92:
		parpadeo = 0.15
	var luz := Color(1.0, 0.75, 0.4)
	var cono := PackedVector2Array([cabeza + Vector2(28, 6), cabeza + Vector2(44, 6), base + Vector2(140, 0), base + Vector2(-80, 0)])
	fondo.draw_colored_polygon(cono, Color(luz.r, luz.g, luz.b, 0.07 * parpadeo))
	fondo.draw_line(base, cabeza, Color(0.01, 0.01, 0.01), 7)
	fondo.draw_line(cabeza, cabeza + Vector2(36, 0), Color(0.01, 0.01, 0.01), 6)
	for i in range(5, 0, -1):
		fondo.draw_circle(cabeza + Vector2(36, 8), 6.0 + i * 9.0, Color(luz.r, luz.g, luz.b, 0.05 * parpadeo))
	fondo.draw_circle(cabeza + Vector2(36, 8), 6.0, luz.lerp(Color.BLACK, 1.0 - parpadeo))
	fondo.draw_rect(Rect2(base + Vector2(-80, -4), Vector2(220, 8)), Color(luz.r, luz.g, luz.b, 0.08 * parpadeo))

	# Niebla baja que se mueve despacio
	for i in 4:
		var x := fmod(tiempo * (12.0 + i * 5.0) + i * 400.0, tam.x + 600.0) - 300.0
		var y := horizonte + 10.0 + i * 18.0
		fondo.draw_circle(Vector2(x, y), 260.0, Color(0.5, 0.45, 0.45, 0.025))
		fondo.draw_circle(Vector2(x + 300, y + 10), 200.0, Color(0.5, 0.45, 0.45, 0.02))

	# Bordes oscuros (viñeta) para que el texto se lea bien
	for i in 12:
		fondo.draw_rect(Rect2(0, 0, tam.x * (0.55 - i * 0.04), tam.y), Color(0, 0, 0, 0.035))


## Siluetas de casas: tejado a dos aguas, chimenea y ventanas, algunas encendidas.
func _casas(tam: Vector2, suelo: float, escala: float, color: Color, semilla: int) -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	var x := -40.0
	while x < tam.x:
		var ancho := azar.randf_range(110, 200) * escala
		var alto := azar.randf_range(80, 150) * escala
		var tejado := azar.randf_range(35, 70) * escala
		var rota := azar.randf() < 0.3  # tejado hundido
		var arriba := suelo - alto
		var pico := Vector2(x + ancho * 0.5, arriba - tejado)
		if rota:
			pico = Vector2(x + ancho * 0.35, arriba - tejado * 0.3)
		fondo.draw_rect(Rect2(x, arriba, ancho, alto), color)
		fondo.draw_colored_polygon(PackedVector2Array([Vector2(x - 8 * escala, arriba + 1), pico, Vector2(x + ancho + 8 * escala, arriba + 1)]), color)
		if azar.randf() < 0.6:
			fondo.draw_rect(Rect2(x + ancho * 0.7, arriba - tejado * 0.8, 14 * escala, tejado * 0.8), color)
		# Ventanas: casi todas apagadas; alguna con luz débil
		for v in 2:
			var vx := x + ancho * (0.22 + v * 0.38)
			var vy := arriba + alto * 0.3
			var encendida := azar.randf() < 0.12
			var c := Color(0.85, 0.55, 0.25, 0.55 + 0.1 * sin(tiempo * 3.0 + vx)) if encendida else color.lightened(0.04)
			fondo.draw_rect(Rect2(vx, vy, 18 * escala, 22 * escala), c)
		x += ancho + azar.randf_range(10, 60) * escala
