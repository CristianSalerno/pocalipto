extends SceneTree
## Prueba automática del celular ONLINE: dos copias del juego en el mismo ordenador.
##   tools/pruebas_celular/probar_online.sh      (lanza las dos y junta el resultado)
## Una es el anfitrión ("host") y la otra el invitado ("cliente"). El invitado:
##   1) manda un mensaje al anfitrión · 2) sin señal: el mensaje queda pendiente y sale solo al volver
##   3) comparte su ubicación (foto) · 4) le manda el mapa · 5) lo llama; el anfitrión contesta y cuelga.
## Cada uno escribe "TODO BIEN" o sus fallos.

var rol := "host"
var n := 0
var mundo: Node = null
var cel: Node = null
var fallos: Array[String] = []
var paso := 0
var t := 0.0
var _intento := 0.0
var _conectando := false
var otro := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 1:
		rol = args[0]
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.hora_inicio = 12
	ajustes.personaje = {"nombre": "Host" if rol == "host" else "Guest"}


func _ok(condicion: bool, que: String) -> void:
	print("[%s] " % rol + ("  ok   " if condicion else "  FALLA ") + que)
	if not condicion:
		fallos.append(que)


func _process(delta: float) -> bool:
	n += 1
	var red = root.get_node("Red")
	if rol == "host" and n == 2:
		var error: String = red.crear()  # (en _initialize aún no hay "multiplayer")
		if error != "":
			print("FALLOS: no se pudo crear la partida: ", error)
			quit(1)
			return false
		change_scene_to_file("res://escenas/mundo_3d.tscn")
	if rol == "cliente" and current_scene == null or (rol == "cliente" and not current_scene.has_method("cambiar_movil")):
		# Conectarse (reintenta mientras el anfitrión carga)
		_intento -= delta
		if not _conectando and _intento <= 0.0:
			_intento = 4.0
			_conectando = true
			red.fallo.connect(func(_m): _conectando = false, CONNECT_ONE_SHOT)
			red.conectado.connect(func(): change_scene_to_file("res://escenas/mundo_3d.tscn"), CONNECT_ONE_SHOT)
			var e: String = red.unirse(red.codigo_de("127.0.0.1", red.PUERTO))
			if e != "":
				print("unirse: ", e)
				_conectando = false
		if n > 60 * 240:
			print("FALLOS: el invitado no pudo entrar")
			quit(1)
		return false
	mundo = current_scene
	if mundo == null or mundo.get("jugador") == null or mundo.get("movil") == null or red.mundo == null:
		return false
	cel = mundo.movil
	t += delta
	if rol == "host":
		return _anfitrion(red)
	return _invitado(red)


func _anfitrion(red) -> bool:
	match paso:
		0:
			if red.jugadores.size() < 2:
				if t > 400.0:
					print("FALLOS: el invitado nunca llegó")
					quit(1)
				return false
			for id in red.jugadores:
				if int(id) != 1:
					otro = int(id)
			mundo.depuracion.inmortal = true
			_siguiente()
		1:
			# Esperar el primer mensaje
			if cel.conversaciones.has("p%d" % otro) and _tiene(cel.conversaciones["p%d" % otro], "Hello host"):
				_ok(true, "llega el mensaje del invitado")
				_ok(cel.contactos.has(otro) and cel._rayas_de(otro) > 0, "se ven las rayitas del invitado")
				_siguiente()
			elif t > 60.0:
				_ok(false, "llega el mensaje del invitado")
				_siguiente()
		2:
			if cel.conversaciones.has("p%d" % otro) and _tiene(cel.conversaciones["p%d" % otro], "Sent later"):
				_ok(true, "el mensaje pendiente llega cuando vuelve la señal")
				var r: Node = red.remotos.get(otro)
				_ok(r != null and r.mira_celular, "se ve al invitado mirando el teléfono")
				_siguiente()
			elif t > 60.0:
				_ok(false, "el mensaje pendiente llega cuando vuelve la señal")
				_siguiente()
		3:
			var hay := false
			for p in cel.pines:
				if p["peer"] == otro:
					hay = true
			if hay:
				_ok(true, "aparece el pin de la ubicación del invitado")
				_siguiente()
			elif t > 60.0:
				_ok(false, "aparece el pin de la ubicación del invitado")
				_siguiente()
		4:
			if "zona_prueba_celular" in mundo.vinetas_vistas:
				_ok(true, "llega el mapa del invitado (sitios descubiertos)")
				_siguiente()
			elif t > 90.0:
				_ok(false, "llega el mapa del invitado (sitios descubiertos)")
				_siguiente()
		5:
			if not cel.llamada.is_empty() and cel.llamada["estado"] == "entrante":
				_ok(true, "suena la llamada del invitado")
				cel._contestar()
				_siguiente()
			elif t > 60.0:
				_ok(false, "suena la llamada del invitado")
				_siguiente()
		6:
			if t > 3.0:
				_ok(not cel.llamada.is_empty() and cel.llamada["estado"] == "hablando", "la llamada queda conectada")
				cel._colgar()
				_siguiente()
		7:
			if t > 12.0:
				_terminar()
	return false


func _invitado(red) -> bool:
	match paso:
		0:
			if t < 4.0:
				return false
			mundo.depuracion.inmortal = true
			_ok(cel.rayas > 0, "el invitado tiene señal")
			_ok(cel._rayas_de(1) > 0, "el invitado ve las rayitas del anfitrión")
			if not cel.abierto:
				cel.alternar()  # saca el teléfono: el anfitrión tiene que ver a su muñeco mirándolo
			cel.mandar_mensaje("p1", "Hello host")
			_siguiente()
		1:
			if t < 2.0:
				return false
			_ok(cel.conversaciones["p1"].back()["estado"] == "enviado", "el mensaje sale (✓)")
			cel.forzar_rayas = 0
			_siguiente()
		2:
			if t < 1.5:
				return false
			_ok(cel.rayas == 0, "sin señal (forzada)")
			cel.mandar_mensaje("p1", "Sent later")
			_ok(cel.conversaciones["p1"].back()["estado"] == "pendiente", "sin señal el mensaje queda pendiente (⌛)")
			_siguiente()
		3:
			if t < 4.0:
				return false
			_ok(cel.conversaciones["p1"].back()["estado"] == "pendiente", "sigue pendiente mientras no hay señal")
			cel.forzar_rayas = -1
			_siguiente()
		4:
			if t < 3.0:
				return false
			_ok(cel.conversaciones["p1"].back()["estado"] == "enviado", "al volver la señal sale solo")
			cel.mandar_ubicacion(false)
			_siguiente()
		5:
			if t < 3.0:
				return false
			mundo.vinetas_vistas.append("zona_prueba_celular")
			cel.empezar_mapa(1)
			_ok(not cel.envio_mapa.is_empty(), "empieza a mandar el mapa (barra de progreso)")
			_siguiente()
		6:
			if cel.envio_mapa.is_empty():
				_ok(t > 5.0, "mandar el mapa tarda unos segundos (%.1f s)" % t)
				_siguiente()
			elif t > 80.0:
				_ok(false, "el mapa termina de mandarse")
				_siguiente()
		7:
			if t < 3.0:
				return false
			cel.llamar("p1")
			_ok(not cel.llamada.is_empty() and cel.llamada["estado"] == "llamando", "llamando (tono)")
			_siguiente()
		8:
			if not cel.llamada.is_empty() and cel.llamada["estado"] == "hablando":
				_ok(true, "el anfitrión contesta: conectados (sin voz)")
				_siguiente()
			elif t > 30.0:
				_ok(false, "el anfitrión contesta")
				_siguiente()
		9:
			if cel.llamada.is_empty():
				_ok(true, "el anfitrión cuelga y se termina la llamada")
				_siguiente()
			elif t > 20.0:
				_ok(false, "el anfitrión cuelga y se termina la llamada")
				_siguiente()
		10:
			if t > 2.0:
				_terminar()
	return false


func _tiene(lista: Array, texto: String) -> bool:
	for m in lista:
		if m["texto"] == texto:
			return true
	return false


func _siguiente() -> void:
	paso += 1
	t = 0.0


func _terminar() -> void:
	print("[%s] " % rol + ("TODO BIEN" if fallos.is_empty() else "FALLOS: " + ", ".join(fallos)))
	quit(0 if fallos.is_empty() else 1)
