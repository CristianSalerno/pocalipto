extends CanvasLayer
## Menú de pausa: se abre y se cierra con Esc (o P) durante la partida.
## Mientras está abierto, el juego se para del todo (reloj, enemigos, hambre...).
## Botones: Continuar, Opciones, Menú principal y Salir del juego.
## Además, Esc también sirve para:
##  - cerrar el inventario si está abierto (en vez de pausar),
##  - volver al menú principal desde la pantalla de "HAS MUERTO".

const Estilo = preload("res://scripts/menus/estilo_menu.gd")
const ESCENA_MENU := "res://escenas/menu_principal.tscn"

var mundo: Node  # la escena del juego (scripts/3d/mundo_3d.gd)
var contenido: Control
var boton_continuar: Button
var opciones: Control = null
var abierto := false
var aviso_guardado: Label  # "Partida guardada" o por qué no se pudo


func _ready() -> void:
	layer = 20  # por encima de todo lo demás
	process_mode = Node.PROCESS_MODE_ALWAYS  # sigue funcionando con el juego parado

	contenido = Control.new()
	contenido.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	contenido.visible = false
	add_child(contenido)
	var oscuro := ColorRect.new()
	oscuro.color = Color(0, 0, 0, 0.6)
	oscuro.set_anchors_preset(Control.PRESET_FULL_RECT)
	contenido.add_child(oscuro)

	var partes := Estilo.panel_centrado("PAUSA")
	contenido.add_child(partes[0])
	var columna: VBoxContainer = partes[1]
	boton_continuar = _boton(columna, "Continuar", cerrar)
	_boton(columna, "Guardar partida", _guardar)
	_boton(columna, "Opciones", _abrir_opciones)
	_boton(columna, "Menú principal", _ir_al_menu)
	_boton(columna, "Salir del juego", func(): get_tree().quit())

	var teclas := Estilo.etiqueta(
		"WASD: moverse · Shift: correr · Ctrl: agacharse · Espacio: rodar / saltar\n" +
		"F: golpear · E: usar · Tab: inventario · Z / X: zoom · T: tiempo rápido\n" +
		"Mando de PS5: stick izq. mover · L2 correr · L1 agacharse · ○ rodar · □ golpear · ✕ usar · △ inventario · Create: todos los botones",
		14, Estilo.COLOR_TEXTO_APAGADO)
	teclas.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(teclas)
	aviso_guardado = Estilo.etiqueta("", 16, Estilo.COLOR_ACENTO.lightened(0.3))
	aviso_guardado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(aviso_guardado)
	var ayuda := Estilo.etiqueta("Esc: volver al juego", 15, Estilo.COLOR_TEXTO_APAGADO)
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(ayuda)


func _boton(columna: VBoxContainer, texto: String, accion: Callable) -> Button:
	var b := Estilo.boton(texto, 320)
	b.pressed.connect(accion)
	columna.add_child(b)
	return b


func abrir() -> void:
	aviso_guardado.text = ""
	abierto = true
	contenido.visible = true
	get_tree().paused = true
	boton_continuar.grab_focus()


func cerrar() -> void:
	if opciones:
		opciones.cerrar()
	abierto = false
	contenido.visible = false
	get_tree().paused = false


func _guardar() -> void:
	var problema: String = mundo.guardar_partida()
	aviso_guardado.text = "Partida guardada" if problema == "" else problema


func _abrir_opciones() -> void:
	opciones = Control.new()
	opciones.set_script(load("res://scripts/menus/ventana_opciones.gd"))
	opciones.cerrada.connect(_al_cerrar_opciones)
	add_child(opciones)


func _al_cerrar_opciones() -> void:
	opciones = null
	if abierto:
		boton_continuar.grab_focus()


func _ir_al_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(ESCENA_MENU)


func _unhandled_input(evento: InputEvent) -> void:
	if not evento.is_action_pressed("pausa"):
		return
	get_viewport().set_input_as_handled()
	if abierto:
		cerrar()
	elif mundo.supervivencia.esta_muerto:
		if mundo.hud.pantalla_final_visible():
			_ir_al_menu()
	elif mundo.ventana_inventario.abierta:
		mundo.ventana_inventario.alternar()
		mundo.jugador.puede_moverse = true
	else:
		abrir()
