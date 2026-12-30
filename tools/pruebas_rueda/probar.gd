extends SceneTree
## PRUEBA DE LA RUEDA DE ACCIONES (scripts/hud/rueda_acciones.gd) con eventos de verdad de mando, ratón y teclado.
##   godot --path . -s res://tools/pruebas_rueda/probar.gd -- [carpeta de fotos]
## Sale con 1 si algo falla. Sin carpeta (o con --headless) no saca fotos. No toca la partida guardada.

var carpeta := ""
var mundo: Node
var fallos := 0


func _initialize() -> void:
	RenderingServer.render_loop_enabled = false  # solo se dibuja para las fotos: sin tarjeta gráfica tarda mucho
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and DisplayServer.get_name() != "headless":
		carpeta = args[0]
		DirAccess.make_dir_recursive_absolute(carpeta)
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.hora_inicio = 13
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	_probar.call_deferred()


func _boton(b: int, si: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	e.pressed = si
	Input.parse_input_event(e)
	await _espera(3)


func _stick(x: float, y: float) -> void:
	for f in [[JOY_AXIS_RIGHT_X, x], [JOY_AXIS_RIGHT_Y, y]]:
		var e := InputEventJoypadMotion.new()
		e.axis = f[0]
		e.axis_value = f[1]
		Input.parse_input_event(e)
	await _espera(3)


func _tecla(k: int, si: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = si
	Input.parse_input_event(e)
	await _espera(3)


func _raton(b: int, si: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = b
	e.pressed = si
	Input.parse_input_event(e)
	await _espera(3)


func _mover(d: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.relative = d
	Input.parse_input_event(e)
	await _espera(3)


func _espera(n: int) -> void:
	for i in n:
		await process_frame


func _segundos(s: float) -> void:
	await create_timer(s, true, false, true).timeout


func _mira(que: String, bien: bool) -> void:
	print("RUEDA: ", "ok    " if bien else "FALLO ", que)
	if not bien:
		fallos += 1


func _foto(nombre: String) -> void:
	if carpeta != "":
		RenderingServer.render_loop_enabled = true
		await _espera(12)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(carpeta.path_join(nombre + ".jpg"), 0.88)
		RenderingServer.render_loop_enabled = false


## Gira hasta la cosa pedida de la pestaña abierta con el stick.
func _al(id: String) -> void:
	var r = mundo.rueda
	var ids: Array = r.pestanas[r.pestana].cosas.map(func(c): return c.id)
	var i := ids.find(id)
	_mira("está '%s' en %s" % [id, r.pestanas[r.pestana].nombre], i >= 0)
	if i >= 0:
		var v := Vector2.UP.rotated(TAU * i / ids.size())
		await _stick(v.x, v.y)
		_mira("el stick apunta a '%s'" % id, r.elegido == i)
		await _stick(0, 0)


func _abrir_mando() -> void:
	await _boton(JOY_BUTTON_DPAD_LEFT, true)
	await _segundos(0.35)


func _probar() -> void:
	while current_scene == null or current_scene.get("jugador") == null or current_scene.get("rueda") == null:
		await process_frame
	mundo = current_scene
	await _segundos(4.0 if carpeta == "" else 12.0)  # (para las fotos: que se vaya el rótulo del día 1)
	mundo.reloj.minutos_por_segundo = 0.0
	mundo.tutorial_paso = 99
	mundo.supervivencia.salud = 100.0
	for t in ["hacha", "botella", "cigarrillos", "vodka", "moneda"]:
		mundo.mochila.anadir(t, 3)
	var r = mundo.rueda
	_mira("se puede abrir", r.puede_abrir())

	# Mando, a pie
	var t0 := Time.get_ticks_msec()
	await _boton(JOY_BUTTON_DPAD_LEFT, true)
	print("RUEDA: el toque duró %d ms (con %d o más ya es mantener: la máquina va lenta)" % [Time.get_ticks_msec() - t0, r.TOQUE_MS])
	await _boton(JOY_BUTTON_DPAD_LEFT, false)
	await _espera(4)
	_mira("toque corto de ← construye", mundo.construccion.activo and not r.abierta)
	await _boton(JOY_BUTTON_DPAD_LEFT, true)
	await _boton(JOY_BUTTON_DPAD_LEFT, false)
	await _espera(4)
	_mira("otro toque sale de construir", not mundo.construccion.activo)
	await _abrir_mando()
	_mira("mantener ← abre la rueda y no construye", r.abierta and not mundo.construccion.activo)
	await _al("doscanos")
	await _foto("1_armas")
	await _boton(JOY_BUTTON_DPAD_LEFT, false)
	_mira("soltar saca la escopeta", not r.abierta and mundo.arsenal.en_mano == "doscanos")
	await _abrir_mando()
	await _al("pistola")
	await _boton(JOY_BUTTON_DPAD_LEFT, false)
	_mira("de la escopeta a la pistola", mundo.arsenal.en_mano == "" and mundo.lleva_pistola)
	await _abrir_mando()
	await _al("hacha")
	await _boton(JOY_BUTTON_B, true)
	await _boton(JOY_BUTTON_B, false)
	await _boton(JOY_BUTTON_DPAD_LEFT, false)
	await _segundos(0.1)
	_mira("○ cancela y no rueda por el suelo", not r.abierta and mundo.lleva_pistola and mundo.arsenal.en_mano == "" and mundo.jugador.modo != "rodar")
	await _abrir_mando()
	await _boton(JOY_BUTTON_RIGHT_SHOULDER, true)
	await _boton(JOY_BUTTON_RIGHT_SHOULDER, false)
	_mira("R1 pasa a Actions y no cambia de arma", r.pestanas[r.pestana].nombre == "Actions" and mundo.lleva_pistola and mundo.arsenal.en_mano == "")
	await _boton(JOY_BUTTON_LEFT_SHOULDER, true)
	_mira("L1 vuelve y no agacha", r.pestana == 0 and mundo.jugador.modo != "agachado")
	await _boton(JOY_BUTTON_LEFT_SHOULDER, false)
	await _boton(JOY_BUTTON_RIGHT_SHOULDER, true)
	await _boton(JOY_BUTTON_RIGHT_SHOULDER, false)
	await _al("cuclillas")
	await _foto("2_acciones")
	await _boton(JOY_BUTTON_DPAD_LEFT, false)
	await _espera(10)
	_mira("la sentadilla", mundo.modulo("vicios").yo.cuclillas)
	mundo.modulo("vicios")._levantarse()
	await _abrir_mando()
	await _boton(JOY_BUTTON_RIGHT_SHOULDER, true)
	await _boton(JOY_BUTTON_RIGHT_SHOULDER, false)
	await _al("construir")
	await _boton(JOY_BUTTON_DPAD_LEFT, false)
	await _espera(6)
	_mira("construir desde la rueda", mundo.construccion.activo)
	mundo.construccion.salir()

	# Ratón y teclado
	await _raton(MOUSE_BUTTON_MIDDLE, true)
	_mira("la rueda del ratón abre", r.abierta)
	var zoom: float = mundo.zoom
	await _raton(MOUSE_BUTTON_WHEEL_DOWN, true)
	_mira("girarla cambia de pestaña y no hace zoom", r.pestana == 1 and is_equal_approx(zoom, mundo.zoom))
	await _raton(MOUSE_BUTTON_WHEEL_UP, true)
	await _mover(Vector2(0, -60))
	_mira("el ratón apunta arriba", r.elegido == 0)
	await _raton(MOUSE_BUTTON_MIDDLE, false)
	_mira("soltar la cierra", not r.abierta)
	await _tecla(KEY_Q, true)
	await _tecla(KEY_RIGHT, true)
	_mira("→ apunta y no anda", r.abierta and r.elegido == 0 and mundo.jugador.modo == "parado")
	await _tecla(KEY_RIGHT, false)
	await _tecla(KEY_ESCAPE, true)
	await _tecla(KEY_ESCAPE, false)
	_mira("Esc cancela sin abrir la pausa", not r.abierta and not paused)
	await _tecla(KEY_Q, false)
	await _tecla(KEY_Q, true)
	var ids: Array = r.pestanas[0].cosas.map(func(c): return c.id)
	for i in ids.find("asalto") + 1:
		await _tecla(KEY_RIGHT, true)
		await _tecla(KEY_RIGHT, false)
	await _tecla(KEY_Q, false)
	_mira("solo con teclado: el AK", mundo.arsenal.en_mano == "asalto")
	mundo.abrir_inventario()
	await _tecla(KEY_Q, true)
	_mira("con el inventario abierto no sale", not r.abierta)
	await _tecla(KEY_Q, false)
	mundo.ventana_inventario.alternar()
	mundo.jugador.puede_moverse = true

	# En un vehículo con radio
	var propaganda = mundo.modulo("propaganda")
	var coche: Node3D = null
	for v in get_nodes_in_group("vehiculos"):
		if propaganda.con_radio(v) and v.volante != null and not v.explotado and (coche == null or v.global_position.distance_to(mundo.jugador.global_position) < coche.global_position.distance_to(mundo.jugador.global_position)):
			coche = v
	_mira("hay un coche con radio", coche != null)
	if coche:
		mundo.subir_al_coche(coche)
		for i in 60:
			await _segundos(0.2)
			if mundo.coche_actual and not mundo.subir_bajar.ocupado:
				break
		_mira("subido", mundo.coche_actual != null)
		if not mundo.primera_persona:
			mundo.cambiar_vista()
		await _segundos(1.5)
		await _boton(JOY_BUTTON_DPAD_LEFT, true)
		_mira("en el coche se abre sin esperar", r.abierta)
		for i in 4:
			if r.pestanas[r.pestana].nombre == "Radio":
				break
			await _boton(JOY_BUTTON_RIGHT_SHOULDER, true)
			await _boton(JOY_BUTTON_RIGHT_SHOULDER, false)
		var varias: bool = propaganda.has_method("numero_radio")
		await _al("2" if varias else "1")
		await _foto("3_radio")
		await _boton(JOY_BUTTON_DPAD_LEFT, false)
		await _segundos(0.8)
		_mira("suena la emisora elegida", int(coche.extra.get("radio", 0)) == (2 if varias else 1) and propaganda._radios.has(coche))
		await _boton(JOY_BUTTON_DPAD_LEFT, true)
		_mira("en el coche solo hay armas de fuego", r.pestanas[0].cosas.all(func(c): return c.fuego or c.id == ""))
		await _boton(JOY_BUTTON_DPAD_LEFT, false)
	print("RUEDA: ", "todo bien" if fallos == 0 else "%d fallos" % fallos)
	quit(1 if fallos else 0)
