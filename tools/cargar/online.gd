extends SceneTree
## Cargar gente en compañía (CG-01): dos copias sin ventana en este ordenador. La lanza tools/cargar/online.sh.

var rol := "host"
var carpeta := ""
var n := 0
var _intento := 0.0
var _conectando := false
var _empezo := false
var _fin := false
var m: Node3D
var red: Node
var j: Node3D
var c: Node3D


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	rol = a[0]
	carpeta = a[1]
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.hora_inicio = 12
	ajustes.ahorro["precalentar"] = false
	ajustes.personaje = {"nombre": "Host" if rol == "host" else "Guest"}


func _process(delta: float) -> bool:
	n += 1
	if _empezo:
		return _fin
	red = root.get_node("Red")
	if rol == "host" and n == 2:
		ok(red.crear() == "", "crear la partida")
		change_scene_to_file("res://escenas/mundo_3d.tscn")
	if rol == "cliente" and (current_scene == null or not current_scene.has_method("cambiar_movil")):
		_intento -= delta
		if not _conectando and _intento <= 0.0:
			_intento = 1.0
			_conectando = true
			red.fallo.connect(func(_m): _conectando = false, CONNECT_ONE_SHOT)
			red.conectado.connect(func(): change_scene_to_file("res://escenas/mundo_3d.tscn"), CONNECT_ONE_SHOT)
			if red.unirse(red.codigo_de("127.0.0.1", int(OS.get_environment("POCALIPTO_PUERTO")))) != "":
				_conectando = false
		return false
	m = current_scene as Node3D
	if m == null or m.get("jugador") == null or red.mundo == null or m.modulo("cargar") == null:
		return false
	j = m.jugador
	c = m.modulo("cargar")
	_empezo = true
	_vigilar()
	print("%s: mundo listo a los %d s" % [rol, Time.get_ticks_msec() / 1000])
	red.jugadores_cambiados.connect(func(): print("%s: %d s, jugadores %s" % [rol, Time.get_ticks_msec() / 1000, red.jugadores.keys()]))
	call("guion_" + rol)
	return false


## Deja escrito cada vez que alguien empieza o deja de ir al hombro, y por qué podría haber sido.
func _vigilar() -> void:
	var antes := []
	while not _fin:
		var ahora: Array = c.llevados.keys()
		if ahora != antes:
			antes = ahora
			print("%s: %d ms, llevados %s | libre %s, muerto %s, rueda %.2f, salto %.2f, agua %.2f, trepa %s, remotos %s" % [rol, Time.get_ticks_msec(), ahora,
					c._libre(j), m.supervivencia.esta_muerto, j.tiempo_rodando, j.tiempo_saltando, j.en_agua, j.trepando != null, red.remotos.keys()])
		await physics_frame


func ok(bien: bool, que: String) -> void:
	print("%s %s: %s" % ["OK  " if bien else "MAL ", rol, que])


func dar(s: String) -> void:
	FileAccess.open(carpeta + "/senal_" + s, FileAccess.WRITE).close()


func hasta(f: Callable, seg := 40.0) -> bool:
	var fin := Time.get_ticks_msec() + seg * 1000.0
	while not f.call():
		if Time.get_ticks_msec() > fin:
			return false
		await process_frame
	return true


func senal(s: String) -> bool:
	return await hasta(func(): return FileAccess.file_exists(carpeta + "/senal_" + s), 120.0)


func otro() -> Node3D:
	return red.remotos.values()[0]


func guion_host() -> void:
	await hasta(func(): return not red.remotos.is_empty(), 120.0)
	await senal("cliente_listo")
	for e in get_nodes_in_group("enemigos"):
		e.queue_free()
	var gente := get_nodes_in_group("supervivientes").filter(func(x): return not x.muerto)
	var a: Node3D = gente[0]
	var b: Node3D = gente[1]
	a.aliado = true
	a.confianza = 80
	a.global_position = otro().global_position + Vector3(0, 0, -0.9)
	FileAccess.open(carpeta + "/nombres", FileAccess.WRITE).store_string(a.nombre + "|" + b.nombre)
	dar("uno")
	ok(await hasta(func(): return a.cargado_por == otro()), "el invitado carga a mi vecino")
	dar("uno_visto")
	await senal("uno_suelto")
	ok(await hasta(func(): return a.cargado_por == null and a.estado != "cargado"), "y lo baja")
	b.caracter = "hostil"
	b.confianza = -60
	b.aliado = false
	b.global_position = otro().global_position + Vector3(0, 0, -0.9)
	dar("dos")
	ok(await hasta(func(): return b.cargado_por == otro()), "el invitado carga a uno hostil")
	await senal("dos_visto")
	c.soltar_a(b)
	ok(b.cargado_por == null, "se lo quito al invitado")
	a.global_position = j.global_position + Vector3(0, 0, -0.9)
	a.trabajo = {}
	c.levantar(a)
	ok(c.llevo() == a, "cargo yo")
	dar("tres")
	await senal("tres_visto")
	c.soltar()
	await create_timer(1.5).timeout
	a.global_position = otro().global_position + Vector3(0, 0, -0.9)
	dar("cuatro")
	ok(await hasta(func(): return a.cargado_por == otro()), "el invitado lo vuelve a cargar")
	dar("vete")
	ok(await hasta(func(): return red.remotos.is_empty() and a.cargado_por == null and c.llevados.is_empty()), "se desconecta y queda en el suelo")
	print("FIN host")
	_fin = true


func guion_cliente() -> void:
	await hasta(func(): return not red.remotos.is_empty(), 120.0)
	await create_timer(1.0).timeout
	j.global_position = otro().global_position + Vector3(2.5, 0.2, 0)
	await create_timer(1.5).timeout
	dar("cliente_listo")
	await senal("uno")
	var nombres := FileAccess.get_file_as_string(carpeta + "/nombres").split("|")
	var gente: Node = red.extra.gente
	ok(await hasta(func(): return gente.persona(nombres[0]) != null and gente.persona(nombres[1]) != null), "me llegaron los vecinos")
	var a: Node3D = gente.persona(nombres[0])
	var b: Node3D = gente.persona(nombres[1])
	if a == null or b == null:
		print("NOMBRES ", get_nodes_in_group("supervivientes").map(func(x): return x.nombre), " busco ", nombres)
		_fin = true
		return
	ok(await agarrar(a), "cargo al vecino")
	await senal("uno_visto")
	await create_timer(1.0).timeout
	ok(a.global_position.distance_to(j.global_position) < 0.3 and j.efectos.has("cargar"), "va conmigo y peso (a %.2f m, efectos %s)" % [a.global_position.distance_to(j.global_position), j.efectos.keys()])
	c.soltar()
	ok(await hasta(func(): return a.cargado_por == null and not j.efectos.has("cargar")), "lo bajo")
	dar("uno_suelto")
	await senal("dos")
	m.supervivencia.salud = 100.0
	ok(await agarrar(b), "cargo al hostil")
	ok(await hasta(func(): return m.supervivencia.salud < 96.0, 15.0), "me pega (%.0f)" % m.supervivencia.salud)
	dar("dos_visto")
	ok(await hasta(func(): return b.cargado_por == null), "el anfitrion me lo quita")
	await senal("tres")
	ok(await hasta(func(): return a.cargado_por == otro()), "veo al anfitrion cargando")
	dar("tres_visto")
	ok(await hasta(func(): return a.cargado_por == null), "veo que lo baja")
	await senal("cuatro")
	ok(await agarrar(a), "lo cargo otra vez")
	await senal("vete")
	print("FIN cliente")
	_fin = true


func agarrar(quien: Node3D) -> bool:
	return await hasta(func():
		if quien.global_position.distance_to(j.global_position) < 2.5 and c.llevo() == null:
			c.levantar(quien)
		return quien.cargado_por == j)
