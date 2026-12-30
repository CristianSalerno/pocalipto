extends SceneTree
## PRUEBA del traje de la planta, dentro de una partida: contar piezas, ponérselas, la radiación dentro con y sin traje,
## la cuota y guardar/cargar. Con ventana saca la foto de la cartilla (_capturas_personajes/traje_cartilla.png).
##   godot --headless --path . -s res://tools/traje_nuclear/probar.gd
##   Solo la foto: SOLO_FOTO=1 tools/capturas_luz/godot_quieto.sh --path . -s res://tools/traje_nuclear/probar.gd

var mundo: Node
var fallos := 0


func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var a := root.get_node("Ajustes")
	a.intro = false
	a.hora_inicio = 13
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	_probar.call_deferred()
	create_timer(200.0).timeout.connect(func():
		print("FALLA la prueba no terminó")
		quit(1))


func _esperar(n: int) -> void:
	for i in n:
		await physics_frame


func _ver(que: String, bien: bool, dato = "") -> void:
	print("  ok  " if bien else "FALLA ", que, "  ", dato)
	if not bien:
		fallos += 1


func _foto(nombre: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://_capturas_personajes/%s.png" % nombre)


## La radiación más alta que llega en varios puntos de dentro de la alambrada.
func _peor(planta: Node, k: float) -> float:
	var peor := 0.0
	for x in range(-70, 71, 10):
		for z in range(-55, 56, 10):
			var n := 0.0
			for zona in get_nodes_in_group("zonas_radiactivas"):
				n += zona.nivel_en(planta.sitio + Vector3(x, 0, z))
			peor = maxf(peor, n)
	return peor * k


func _probar() -> void:
	await _esperar(150)
	mundo = current_scene
	mundo.depuracion.inmortal = true
	var planta: Node = mundo.modulo("planta")
	var traje: Node = planta.traje
	var ropero: Node = mundo.modulo("frio").ropero
	var cuotas: Node = mundo.modulo("campana").cuotas
	var cartilla_foto := func(nombre: String):
		cuotas.abrir()
		await _esperar(50)
		await _foto(nombre)
		if cuotas._cartilla:
			cuotas._cartilla.queue_free()
		paused = false
		await _esperar(5)

	_ver("se pide el traje", planta.pide_traje())
	var antes: int = traje.cuantas()
	print("piezas al empezar: ", antes)
	for p in traje.Datos.PIEZAS.slice(0, 3):
		mundo.mochila.anadir(p.tipo, 1)
	await _esperar(90)
	_ver("tres piezas", traje.cuantas() >= 3, traje.cuantas())
	_ver("avisó", traje.vistas.size() >= 3)
	await cartilla_foto.call("traje_cartilla")

	if OS.has_environment("SOLO_FOTO"):
		quit()
		return
	var casa: Vector3 = mundo.jugador.global_position
	mundo.vinetas_vistas.append("zona_planta")
	mundo.jugador.global_position = planta.sitio + Vector3(60, 1.0, 50)
	await _esperar(5)
	planta._callar = 0.0
	var sin: float = planta.proteccion()
	_ver("el rótulo dice qué falta", "3/7" in planta.objetivo())
	print("dentro sin traje: x", sin, "  peor punto ", _peor(planta, sin), "  objetivo: ", planta.objetivo())
	_ver("sin traje no se aguanta", _peor(planta, sin) > planta.Datos.QUEMA_DESDE)

	for p in traje.Datos.PIEZAS:
		if not traje.tiene(p.tipo):
			mundo.mochila.anadir(p.tipo, 1)
	_ver("siete piezas", traje.cuantas() == 7, traje.cuantas())
	_ver("en la mochila no vale: hay que ponérselo", not traje.completo())
	_ver("el rótulo dice que te lo pongas", "WEAR IT" in planta.objetivo())
	for p in traje.Datos.PIEZAS:
		if p.tipo != "contador" and not traje.puesto(p.tipo):
			mundo.consumir(mundo.OBJETOS[p.tipo].nombre)
	await _esperar(30)
	_ver("completo y puesto", traje.completo(), ropero._puesto.keys())
	var con: float = planta.proteccion()
	print("dentro con traje: x", con, "  peor punto ", _peor(planta, con), "  objetivo: ", planta.objetivo())
	_ver("con traje se trabaja", _peor(planta, con) < planta.Datos.QUEMA_DESDE)
	mundo.jugador.global_position = casa
	await _esperar(90)

	var g: Dictionary = planta.guardar()
	planta.cargar(g)
	_ver("guardar y cargar", traje.vistas.size() == 7 and planta.pide_traje(), g["traje"].size())
	print("FIN, fallos: ", fallos)
	quit(1 if fallos else 0)
