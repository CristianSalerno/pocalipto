extends SceneTree
## PRUEBA DE LOS MENÚS CON EL MANDO: el principal y el de pausa (LC-07), con botones simulados.
##   godot --headless --path . -s res://tools/pruebas_rueda/probar_menu.gd -- [carpeta de fotos]
## Sale con 1 si algo falla. No empieza partida nueva desde el menú ni toca la guardada.

var carpeta := ""
var fallos := 0


func _initialize() -> void:
	RenderingServer.render_loop_enabled = false  # solo se dibuja para las fotos
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and DisplayServer.get_name() != "headless":
		carpeta = args[0]
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	change_scene_to_file("res://escenas/menu_principal.tscn")
	_probar.call_deferred()


func _boton(b: int) -> void:
	for si in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = si
		Input.parse_input_event(e)
		for i in 4:
			await process_frame


func _mira(que: String, bien: bool) -> void:
	print("MENU: ", "ok    " if bien else "FALLO ", que)
	if not bien:
		fallos += 1


func _marcado() -> String:
	var f := root.gui_get_focus_owner()
	return f.text if f is Button else str(f)


func _bajar_a(texto: String) -> void:
	for i in 12:
		if _marcado() == texto:
			return
		await _boton(JOY_BUTTON_DPAD_DOWN)
	_mira("la cruceta llega a " + texto, false)


func _probar() -> void:
	while current_scene == null or current_scene.get("columna_botones") == null:
		await process_frame
	var menu = current_scene
	await create_timer(1.5).timeout
	for nombre in ["Options", "Credits", "Play online"]:
		await _bajar_a(nombre)
		if nombre == "Options" and carpeta != "":
			RenderingServer.render_loop_enabled = true
			for i in 12:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(carpeta.path_join("5_menu_con_mando.jpg"), 0.88)
			RenderingServer.render_loop_enabled = false
		await _boton(JOY_BUTTON_A)
		_mira("✕ abre " + nombre, menu.ventana != null)
		await _boton(JOY_BUTTON_B)
		_mira("○ vuelve de " + nombre, menu.ventana == null)
		_mira("queda marcado " + nombre, _marcado() == nombre)
		while _marcado() != "New game":  # de vuelta arriba
			await _boton(JOY_BUTTON_DPAD_UP)
	_mira("la ayuda enseña el mando", "✕" in menu.ayuda.text)

	change_scene_to_file("res://escenas/mundo_3d.tscn")
	while current_scene == null or current_scene.get("rueda") == null:
		await process_frame
	var mundo = current_scene
	await create_timer(4.0).timeout
	await _boton(JOY_BUTTON_START)
	_mira("Options abre la pausa", paused)
	await _boton(JOY_BUTTON_A)
	_mira("✕ en Resume vuelve al juego", not paused)
	await _boton(JOY_BUTTON_START)
	await _bajar_a("Options")
	await _boton(JOY_BUTTON_A)
	var pausa = null
	for n in mundo.find_children("*", "CanvasLayer", true, false):
		if n.get("panel_pausa") != null:
			pausa = n
	_mira("✕ abre las opciones en la pausa", pausa != null and pausa.opciones != null)
	await _boton(JOY_BUTTON_B)
	_mira("○ vuelve a la pausa", pausa != null and pausa.opciones == null and paused)
	await _boton(JOY_BUTTON_START)
	_mira("Options la cierra", not paused)
	print("MENU: ", "todo bien" if fallos == 0 else "%d fallos" % fallos)
	quit(1 if fallos else 0)
