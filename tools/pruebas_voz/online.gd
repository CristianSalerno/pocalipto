extends SceneTree
## Voz online con dos copias SIN ventana (tools/pruebas_voz/online.sh). El anfitrión dirige y mide lo que de verdad
## sale por el bus "Voces"; el invitado "habla" con una voz hecha por código. El micrófono real no se abre nunca.

const Mando = preload("res://tools/pruebas_voz/mando.gd")
const Falsa = preload("res://tools/pruebas_voz/voz_falsa.gd")
const ALTO := 80.0  # los dos quietos en el aire: así no estorba ninguna casa ni nadie los muerde

var rol := "host"
var n := 0
var red: Node
var voz: Node
var mundo: Node
var cel: Node
var mando: Node
var otro := 0
var sitio := Vector3.INF  # dónde se queda clavado el jugador de esta copia
var fallos: Array[String] = []
var _intento := 0.0
var _conectando := false
var _dentro := false
var _captura: AudioEffectCapture
var _red_total := 0.0
var _ritmo := 1.0  # el sonido sin aparato va algo más lento que el reloj


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 1:
		rol = args[0]
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.hora_inicio = 12
	ajustes.voz_activa = false
	ajustes.volumen_voces = 1.0
	ajustes.personaje = {"nombre": "Host" if rol == "host" else "Guest"}
	mando = Mando.new()
	mando.name = "MandoVoz"
	mando.al_ordenar = _obedecer
	root.add_child(mando)


func _ok(si: bool, que: String) -> void:
	print("[%s] " % rol + ("  ok    " if si else "  FALLA ") + que)
	if not si:
		fallos.append(que)


func _process(delta: float) -> bool:
	n += 1
	red = root.get_node("Red")
	if n == 2:
		voz = red.extra.voz
		if rol == "host":
			var e: String = red.crear()
			if e != "":
				print("FALLOS: no se pudo crear la partida: ", e)
				quit(1)
				return false
			change_scene_to_file("res://escenas/mundo_3d.tscn")
	if n < 3:
		return false
	if rol == "cliente" and (current_scene == null or not current_scene.has_method("cambiar_movil")):
		if _dentro:
			return false
		_intento -= delta
		if not _conectando and _intento <= 0.0:
			_intento = 4.0
			_conectando = true
			red.fallo.connect(func(_m): _conectando = false, CONNECT_ONE_SHOT)
			red.conectado.connect(func(): change_scene_to_file("res://escenas/mundo_3d.tscn"), CONNECT_ONE_SHOT)
			if red.unirse(red.codigo_de("127.0.0.1", red.PUERTO)) != "":
				_conectando = false
		return false
	mundo = current_scene
	if mundo == null or mundo.get("jugador") == null or mundo.get("movil") == null or red.mundo == null:
		return false
	cel = mundo.movil
	if sitio != Vector3.INF:
		mundo.jugador.set_physics_process(false)
		mundo.jugador.velocity = Vector3.ZERO
		mundo.jugador.global_position = sitio
	if not _dentro:
		_dentro = true
		mundo.depuracion.inmortal = true
		if rol == "host":
			_dirigir()
	return false


func _esperar(s: float) -> void:
	await create_timer(s).timeout


## Espera a que se cumpla algo; devuelve si se cumplió a tiempo.
func _hasta(que: Callable, tope: float) -> bool:
	var fin := Time.get_ticks_msec() + tope * 1000.0
	while Time.get_ticks_msec() < fin:
		if que.call():
			return true
		await process_frame
	return que.call()


func _mandar(que: String, con: Variant = null) -> Dictionary:
	var caja := [{}]
	var llego := [false]
	mando.respuesta.connect(func(d): caja[0] = d; llego[0] = true, CONNECT_ONE_SHOT)
	mando.orden.rpc_id(otro, que, con)
	await _hasta(func(): return llego[0], 10.0)
	return caja[0]


## Lo que sale por los altavoces de esta copia (dB, media de "s" segundos). -120 = silencio.
func _medir(s := 2.0) -> float:
	if _captura == null:
		_captura = AudioEffectCapture.new()
		_captura.buffer_length = 6.0
		AudioServer.add_bus_effect(AudioServer.get_bus_index("Voces"), _captura)
	_captura.clear_buffer()
	var t0 := Time.get_ticks_usec()
	await _esperar(s)
	var b := _captura.get_buffer(_captura.get_frames_available())
	_ritmo = b.size() / AudioServer.get_mix_rate() / ((Time.get_ticks_usec() - t0) / 1e6)
	var suma := 0.0
	for v in b:
		suma += v.length_squared() * 0.5
	return 10.0 * log(maxf(suma / maxi(b.size(), 1), 1e-12)) / log(10.0)


## Órdenes que cumple el invitado
func _obedecer(que: String, con: Variant) -> Dictionary:
	match que:
		"sitio":
			sitio = con
		"sonido":
			voz.sonido_prueba = Falsa.habla() if con else null
			voz.poner_activa(con)
		"tecla":  # la tecla de verdad (acción "hablar"), no un atajo
			if con:
				Input.action_press("hablar")
			else:
				Input.action_release("hablar")
		"rayas":
			cel.forzar_rayas = con
		"llamar":
			cel.llamar("p1")
		"colgar":
			cel._colgar()
		"atender":
			cel._contestar()
		"irse":
			_irse()
	var pub: ENetMultiplayerPeer = red.multiplayer.multiplayer_peer
	_red_total += pub.host.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA)
	return {"transmite": voz.transmitiendo, "abierto": voz.microfono_abierto(), "bytes": voz.bytes_enviados,
		"paquetes": voz.paquetes_enviados, "llamada": cel.llamada.get("estado", ""), "ms": Time.get_ticks_msec(),
		"texto": voz.indicador.texto() if voz.indicador.visible else "", "oidos": voz.oidos.size(),
		"red": _red_total,
		"oye": voz.oidos.has(1) and voz.oidos[1].hablando}


func _irse() -> void:
	await _esperar(0.5)
	print("[cliente] TODO BIEN" if fallos.is_empty() else "[cliente] FALLOS")
	red.salir()
	await _esperar(1.0)
	quit(0)


func _dirigir() -> void:
	if not await _hasta(func(): return red.jugadores.size() > 1, 300.0):
		print("FALLOS: el invitado nunca llegó")
		quit(1)
		return
	for id in red.jugadores:
		if int(id) != 1:
			otro = int(id)
	if not await _hasta(func(): return red.remotos.has(otro), 240.0):
		print("FALLOS: el invitado no terminó de cargar")
		quit(1)
		return
	await _esperar(6.0)
	var suelo: Vector3 = mundo.jugador.global_position
	await _paredes_de_verdad(suelo)
	var aqui := suelo + Vector3(0, ALTO, 0)
	sitio = aqui
	await _mandar("sitio", aqui + Vector3(3, 0, 0))
	await _esperar(2.0)
	await _privacidad()
	await _cercania(aqui)
	await _infectados(aqui)
	await _llamadas(aqui)
	print("[host] " + ("TODO BIEN" if fallos.is_empty() else "FALLOS: " + ", ".join(fallos)))
	quit(0 if fallos.is_empty() else 1)


## Las casas del mapa tapan de verdad (no solo la pared inventada de la prueba).
func _paredes_de_verdad(p: Vector3) -> void:
	var tapadas := 0
	var libres := 0
	for k in 32:
		var a := p + Vector3(0, 1.6, 0)
		var t: float = voz._tapado(a, a + Vector3(cos(TAU * k / 32.0), 0, sin(TAU * k / 32.0)) * 15.0)
		tapadas += 1 if t >= 1.0 else 0
		libres += 1 if t == 0.0 else 0
	_ok(tapadas > 0, "las paredes del mapa tapan la voz (de 32 direcciones: %d tapadas, %d libres)" % [tapadas, libres])


func _privacidad() -> void:
	var d := await _mandar("tecla", true)
	await _esperar(1.0)
	d = await _mandar("ver")
	_ok(not d["abierto"] and not d["transmite"] and d["paquetes"] == 0, "con la voz apagada, la tecla no abre nada ni manda nada")
	await _mandar("tecla", false)
	await _mandar("sonido", true)
	await _esperar(1.0)
	d = await _mandar("ver")
	_ok(d["abierto"] and d["paquetes"] == 0, "encendida pero sin la tecla: no sale ni un paquete")
	_ok(not voz.microfono_abierto(), "quien solo escucha no abre su micrófono")
	_ok(await _medir(1.0) < -100.0, "silencio total antes de hablar")


func _cercania(aqui: Vector3) -> void:
	var c0 := await _mandar("ver")
	await _esperar(4.0)
	var c1 := await _mandar("ver")
	var callado: float = (c1["red"] - c0["red"]) / (c1["ms"] - c0["ms"]) * 1000.0 / 1024.0
	await _mandar("tecla", true)
	await _esperar(1.0)
	var antes := await _mandar("ver")
	_ok(antes["transmite"] and "TALKING" in antes["texto"], "con la tecla transmite y se ve en pantalla (\"%s\")" % antes["texto"].replace("\n", " / "))
	var db := {}
	for m in [2, 6, 12, 20]:
		await _mandar("sitio", aqui + Vector3(m, 0, 0))
		await _esperar(1.5)
		db[m] = await _medir()
	print("  volumen a 2 / 6 / 12 / 20 m: %.1f / %.1f / %.1f / %.1f dB" % [db[2], db[6], db[12], db[20]])
	_ok(db[2] > -45.0, "la voz llega y suena")
	_ok(voz.indicador.visible and String(red.jugadores[otro]["nombre"]) in voz.indicador.hablan, "se ve quién habla: %s" % [voz.indicador.hablan])
	_ok(db[2] > db[6] + 2.0 and db[6] > db[12] + 2.0 and db[12] > db[20] + 2.0, "cuanto más lejos, más bajo")
	var despues := await _mandar("ver")
	var s: float = (despues["ms"] - antes["ms"]) / 1000.0
	print("  %.1f KB/s de voz, %.1f paquetes/s" % [(despues["bytes"] - antes["bytes"]) / s / 1024.0, (despues["paquetes"] - antes["paquetes"]) / s])
	print("  todo lo que manda el invitado hablando (voz + juego): %.1f KB/s (callado: %.1f)" % [(despues["red"] - antes["red"]) / s / 1024.0, callado])
	# (el ritmo se mide en el anfitrión y el invitado puede ir algo más rápido, nunca más que el reloj)
	var por_s: float = (despues["paquetes"] - antes["paquetes"]) / s
	_ok(por_s > 25.0 * _ritmo - 1.0 and por_s < 26.0, "salen 25 paquetes por cada segundo de sonido (%.1f; aquí el sonido va al %.0f %%)" % [por_s, _ritmo * 100.0])

	await _mandar("sitio", aqui + Vector3(6, 0, 0))
	await _esperar(1.5)
	var libre := await _medir()
	var pared := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	forma.shape.size = Vector3(0.3, 6, 8)
	pared.add_child(forma)
	mundo.add_child(pared)
	pared.global_position = aqui + Vector3(3, 1, 0)
	await _esperar(1.0)
	var tapada := await _medir()
	pared.queue_free()
	_ok(tapada < libre - 8.0, "una pared la apaga (%.1f → %.1f dB)" % [libre, tapada])
	await _esperar(1.0)
	_ok(absf(await _medir() - libre) < 3.0, "sin la pared vuelve")

	var o: Node = voz.oidos[otro]
	var perdidos: int = o.perdidos
	voz.perdida_prueba = 0.15
	var con_perdidas := await _medir(3.0)
	voz.perdida_prueba = 0.0
	_ok(o.perdidos > perdidos and absf(con_perdidas - libre) < 3.0, "perdiendo 15 de cada 100 paquetes se sigue oyendo (%.1f dB, %d tapados, retraso %.2f s)" % [con_perdidas, o.perdidos - perdidos, o._delante])

	voz.silenciar(otro, true)
	await _esperar(0.5)
	_ok(await _medir(1.0) < -100.0, "silenciar a un jugador lo calla")
	voz.silenciar(otro, false)
	await _esperar(0.7)
	_ok(await _medir(1.0) > -60.0, "y al quitarlo vuelve")

	var fisica := root.get_node("Fisica")
	fisica.poner("voz", false)
	await _esperar(0.7)
	_ok(await _medir(1.0) < -100.0 and voz.oidos.is_empty(), "con el interruptor \"voz\" (F2) apagado no hay voz")
	fisica.poner("voz", true)
	await _esperar(0.7)
	_ok(await _medir(1.0) > -60.0, "y al prenderlo vuelve")
	await _mandar("sitio", aqui + Vector3(60, 0, 0))
	await _esperar(2.0)
	var a := await _mandar("ver")
	_ok(await _medir(1.0) < -100.0, "a 60 m no se oye nada")
	var b := await _mandar("ver")
	_ok(a["paquetes"] == b["paquetes"], "y ni siquiera se manda")


func _infectados(aqui: Vector3) -> void:
	await _mandar("sitio", aqui + Vector3(12, 0, 0))
	await _esperar(1.0)
	var bicho: Node = null
	for e in get_nodes_in_group("enemigos"):
		if not e.get("remoto") and e.has_method("oir_grunido"):
			bicho = e
			break
	if bicho == null:
		_ok(false, "hay algún infectado para probar")
		return
	bicho.process_mode = Node.PROCESS_MODE_DISABLED
	bicho._grunido_en = -1.0
	bicho.global_position = aqui + Vector3(16, -ALTO, 0)
	var oyo := await _hasta(func(): return bicho._grunido_en >= 0.0, 6.0)
	_ok(oyo and bicho._grunido_donde.distance_to(aqui + Vector3(12, 0, 0)) < 2.0, "un infectado a 4 m de quien habla lo oye y va hacia allí")
	await _mandar("tecla", false)
	await _esperar(2.5)
	bicho._grunido_en = -1.0
	await _esperar(4.0)
	_ok(bicho._grunido_en < 0.0, "callado, no oye nada")
	bicho.process_mode = Node.PROCESS_MODE_INHERIT


func _estado() -> String:
	return cel.llamada.get("estado", "")


func _llamadas(aqui: Vector3) -> void:
	cel.forzar_rayas = 4
	await _mandar("sitio", aqui + Vector3(200, 0, 0))
	await _mandar("rayas", 4)
	await _esperar(4.0)
	print("  rayitas: anfitrión %d, invitado %d" % [cel.rayas, cel._rayas_de(otro)])
	# Rechazar
	var d := await _mandar("llamar")
	_ok(d["llamada"] == "llamando", "el invitado llama")
	_ok(await _hasta(func(): return _estado() == "entrante", 5.0), "suena en el anfitrión")
	cel._colgar()
	await _esperar(1.0)
	d = await _mandar("ver")
	_ok(_estado() == "" and d["llamada"] == "", "rechazar la termina en los dos")
	# Atender y hablar de lejos
	await _mandar("llamar")
	await _hasta(func(): return _estado() == "entrante", 5.0)
	cel._contestar()
	await _esperar(1.0)
	d = await _mandar("tecla", true)
	_ok(_estado() == "hablando" and d["llamada"] == "hablando", "atender conecta a los dos")
	await _esperar(1.0)
	var o: Node = voz.oidos.get(otro)
	var bien := await _medir()
	_ok(bien > -45.0 and voz.oidos.has(otro), "a 200 m se oye por teléfono (%.1f dB)" % bien)
	o = voz.oidos[otro]
	_ok(o.por_telefono and not o.cerca.get_stream_playback() == null, "suena por el auricular")
	d = await _mandar("ver")
	_ok("phone" in d["texto"], "el que habla ve que va por teléfono")
	# Hablar los dos a la vez
	voz.sonido_prueba = Falsa.tono()
	voz.poner_activa(true)
	Input.action_press("hablar")
	await _esperar(1.5)
	d = await _mandar("ver")
	_ok(d["oye"] and o.hablando, "los dos pueden hablar a la vez")
	Input.action_release("hablar")
	voz.poner_activa(false)
	await _esperar(0.3)
	_ok(not voz.microfono_abierto(), "apagar la voz suelta la entrada al momento")
	# Mala señal
	var cortes: int = o.cortes
	cel.forzar_rayas = 1
	await _esperar(1.5)
	var mal := await _medir(4.0)
	_ok(o.cortes > cortes + 10, "con 1 rayita se entrecorta (%d trozos perdidos, %.1f dB)" % [o.cortes - cortes, mal])
	print("  el teléfono dice: ", voz.texto_llamada(otro))
	cel.forzar_rayas = 4
	# Acople
	_ok(o.acople == 0.0, "lejos no acopla")
	await _mandar("sitio", aqui + Vector3(1.5, 0, 0))
	await _esperar(2.0)
	_ok(o.acople > 0.3, "juntos, los teléfonos acoplan (%.2f)" % o.acople)
	await _mandar("sitio", aqui + Vector3(200, 0, 0))
	await _esperar(1.5)
	# Colgar
	cel._colgar()
	await _esperar(1.0)
	d = await _mandar("ver")
	_ok(_estado() == "" and d["llamada"] == "", "colgar la termina en los dos")
	_ok(await _medir(1.0) < -100.0, "y ya no se oye, aunque el otro siga hablando")
	# Sin señal
	await _mandar("llamar")
	await _hasta(func(): return _estado() == "entrante", 5.0)
	cel._contestar()
	await _esperar(1.0)
	cel.forzar_rayas = 0
	_ok(await _hasta(func(): return _estado() == "", 5.0), "quedarse sin señal la corta")
	await _esperar(1.0)
	d = await _mandar("ver")
	_ok(d["llamada"] == "", "también en el otro")
	cel.forzar_rayas = 4
	await _esperar(3.0)
	# Desconectarse a mitad
	await _mandar("llamar")
	await _hasta(func(): return _estado() == "entrante", 5.0)
	cel._contestar()
	await _esperar(1.5)
	_ok(_estado() == "hablando" and voz.oidos.has(otro), "otra llamada en marcha")
	_mandar("irse")
	_ok(await _hasta(func(): return _estado() == "", 15.0), "si el otro se desconecta, la llamada se corta")
	await _esperar(0.5)
	_ok(voz.oidos.is_empty() and await _medir(1.0) < -100.0, "y no queda nada sonando")
