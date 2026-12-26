extends SceneTree
## La radiación baja después de ganar: mide zona, lluvia y cuerpo a los 0, 1, 2 y 3 días, con el
## interruptor "radiacion_baja" apagado y encendido, y tras guardar y recargar.
## godot --headless --path . -s res://tools/pruebas_sueltos/radiacion.gd -- [carpeta_fotos]
var m; var aj; var pl; var fis; var fotos := ""
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size(): fotos = a[0]
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	aj = root.get_node("Ajustes"); fis = root.get_node("Fisica")
	aj.mapa_aleatorio = true; aj.intro = false; aj.patio_vehiculos = false; aj.hora_inicio = 12
	_correr()
func _abrir(cargar: bool) -> void:
	aj.cargar_partida = cargar
	if cargar: reload_current_scene()
	else: change_scene_to_file("res://escenas/mundo_3d.tscn")
	for i in 5: await process_frame
	m = current_scene
	while m == null or not m.is_node_ready():
		await process_frame
		m = current_scene
	for i in 60: await process_frame
	while m.precalentando(): await process_frame
	pl = m.modulo("planta")
	m.reloj.minutos_por_segundo = 0.0
	for i in 20: await process_frame
func _medir(t: String) -> void:
	var z = get_nodes_in_group("zonas_radiactivas").filter(func(x): return x.has_method("apagar"))[0]
	m.jugador.global_position = z.global_position + Vector3(0, 0.5, 6.0)
	m.supervivencia.radiacion = 40.0; m.supervivencia.salud = 100.0
	for e in get_nodes_in_group("enemigos"): e.queue_free()  # (los irradiados también suman: aquí se mide solo la zona)
	await create_timer(1.2).timeout
	pl._limpiar_mundo()
	var nivel: float = m.nivel_radiacion
	var luz: float = z._luz.light_energy
	print("%-28s limpieza %.2f aire %.2f | nivel en la zona %.2f | cuerpo x%.1f | luz %.2f motas %s" % [t, pl.limpieza(), pl.aire(), nivel, m.supervivencia.limpia_radiacion, luz, z._motas.emitting])
	if fotos != "" and t.begins_with("*"):
		await create_timer(2.0).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/rad_%s.png" % [fotos, t.substr(1).replace(" ", "_")])
func _correr() -> void:
	await process_frame
	await _abrir(false)
	print("planta: ", pl.recinto != null, " zonas ", get_nodes_in_group("zonas_radiactivas").size())
	await _medir("*sin ganar")
	var d0: int = m.reloj.dia
	pl.ganada = true
	for on in [false, true]:
		fis.activas["radiacion_baja"] = on
		pl.gano_en = -1.0; m.reloj.dia = d0
		for n in ([0, 3] if not on else [0, 1, 2, 3]):
			m.reloj.dia = d0 + n
			await _medir(("*" if on and n > 0 else "") + "%s dia %d" % ["con" if on else "sin", n])
	m.reloj.dia = d0 + 1
	pl.al_nuevo_dia(d0 + 1); print("aviso: ", m.hud.aviso.text if "aviso" in m.hud else "?")
	print("guardar: '", m.guardar_partida(), "'")
	await _abrir(true)
	print("recargada: dia ", m.reloj.dia, " gano_en ", pl.gano_en, " ganada ", pl.ganada)
	await _medir("recargada dia 1")
	quit()
