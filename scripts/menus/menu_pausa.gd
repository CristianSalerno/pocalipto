extends CanvasLayer
## Menú de pausa: se abre y se cierra con Esc (o P) durante la partida.
## Mientras está abierto, el juego se para del todo (reloj, enemigos, hambre...),
## menos en las partidas online (los demás siguen jugando): ahí además enseña el código y quién juega.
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
var panel_pausa: Control  # se esconde mientras se ven las opciones (si no, se transparenta debajo)
var abierto := false
var aviso_guardado: Label  # "Game saved" o por qué no se pudo
var guardado_ya := false  # ya se guardó desde que se abrió esta pausa
var _confirmando: Button = null  # el botón de salir que ya se pulsó una vez
var info_online: Label  # (online) el código para pasar y quién está jugando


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

	var partes := Estilo.panel_centrado("PAUSED")
	contenido.add_child(partes[0])
	panel_pausa = partes[0]
	var columna: VBoxContainer = partes[1]
	boton_continuar = _boton(columna, "Resume", cerrar)
	_boton(columna, "Save game", _guardar)
	if mundo.modulo("campana") and mundo.modulo("campana").cuotas:
		_boton(columna, "Quotas", _abrir_cuotas)
	_boton(columna, "Options", _abrir_opciones)
	var al_menu := _boton(columna, "Main menu", Callable())
	al_menu.pressed.connect(_salir_seguro.bind(al_menu, _ir_al_menu))
	var al_escritorio := _boton(columna, "Quit game", Callable())
	al_escritorio.pressed.connect(_salir_seguro.bind(al_escritorio, func(): get_tree().quit()))

	var teclas := Estilo.etiqueta(
		"WASD: move · Shift: run · Ctrl: crouch · Space: roll / jump\n" +
		"F: hit · E: use · Tab: inventory · Z / X: zoom · T: fast time\n" +
		"PS5 controller: left stick move · L2 run · L1 crouch · ○ roll · □ hit · ✕ use · △ inventory · Create: all buttons",
		14, Estilo.COLOR_TEXTO_APAGADO)
	teclas.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(teclas)
	info_online = Estilo.etiqueta("", 18, Color(0.75, 1.0, 0.75))
	info_online.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_online.visible = false
	columna.add_child(info_online)
	aviso_guardado = Estilo.etiqueta("", 16, Estilo.COLOR_ACENTO.lightened(0.3))
	aviso_guardado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(aviso_guardado)
	var ayuda := Estilo.etiqueta("Esc: back to the game", 15, Estilo.COLOR_TEXTO_APAGADO)
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(ayuda)


func _boton(columna: VBoxContainer, texto: String, accion: Callable) -> Button:
	var b := Estilo.boton(texto, 320)
	if accion.is_valid():
		b.pressed.connect(accion)
	columna.add_child(b)
	return b


func abrir() -> void:
	guardado_ya = false
	_confirmando = null
	aviso_guardado.text = ""
	info_online.visible = Red.activa()
	if Red.activa():
		var nombres := []
		for id in Red.jugadores:
			nombres.append(String(Red.jugadores[id].get("nombre", "?")))
		info_online.text = "ONLINE GAME · code to share: %s\nPlaying: %s" % [Red.codigo, ", ".join(nombres)]
	abierto = true
	contenido.visible = true
	get_tree().paused = not Red.activa()  # (online no se para)
	boton_continuar.grab_focus()


func cerrar() -> void:
	if opciones:
		opciones.cerrar()
	abierto = false
	contenido.visible = false
	get_tree().paused = false


## Salir sin haber guardado en esta pausa pide pulsar dos veces (antes se perdía la partida sin aviso).
func _salir_seguro(boton: Button, accion: Callable) -> void:
	var nada_que_perder: bool = guardado_ya or mundo.en_patio() or Red.es_cliente()
	if nada_que_perder or _confirmando == boton:
		accion.call()
		return
	_confirmando = boton
	aviso_guardado.text = "Not saved yet. Press \"%s\" again to leave anyway." % boton.text


func _guardar() -> void:
	var problema: String = mundo.guardar_partida()
	guardado_ya = problema == ""
	_confirmando = null
	aviso_guardado.text = "Game saved" if problema == "" else problema


func _abrir_cuotas() -> void:  # la cartilla de la campaña (scripts/3d/campana/cartilla.gd)
	cerrar()
	mundo.modulo("campana").cuotas.abrir()


func _abrir_opciones() -> void:
	opciones = Control.new()
	opciones.set_script(load("res://scripts/menus/ventana_opciones.gd"))
	opciones.cerrada.connect(_al_cerrar_opciones)
	add_child(opciones)
	panel_pausa.visible = false


func _al_cerrar_opciones() -> void:
	opciones = null
	panel_pausa.visible = true
	if abierto:
		boton_continuar.grab_focus()


func _ir_al_menu() -> void:
	get_tree().paused = false
	Red.salir()  # (online) cortar la conexión al volver al menú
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
	elif mundo.construccion.activo:  # Esc sale primero de construir, como en las ventanas
		mundo.construccion.salir()
	else:
		abrir()
