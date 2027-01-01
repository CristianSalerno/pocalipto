extends Node
## JUEGO ONLINE (P3-58 y P3-59). Es un "autoload" llamado Red (ver project.godot): está siempre
## cargado, también al cambiar del menú al mundo, y por eso guarda la conexión.
##
## Cómo funciona:
##   - Quien ARMA la partida (anfitrión) juega como siempre: en su ordenador viven los infectados,
##     la hora y el clima. Su juego abre una "puerta" (el puerto 24680) y enseña un CÓDIGO
##     (por ejemplo K7Q2M-9XA4B) que lleva dentro la dirección de su ordenador.
##   - Los demás (hasta 4) escriben ese código y entran. Reciben el número del barrio (para construir
##     el mismo mundo), la hora, el clima, lo construido, los objetos del suelo y los muebles ya registrados.
##   - Cada uno mueve su personaje en su ordenador y envía dónde está 15 veces por segundo.
##   - Los infectados solo piensan en el ordenador del anfitrión; a los demás les llegan sus posiciones.
##     Si un invitado golpea a un infectado, se le pide al anfitrión; si un infectado golpea a un invitado,
##     el anfitrión se lo dice.
##   - Construir, desmontar, abrir puertas, coger objetos y registrar muebles se avisa a todos.
##
## Funciona en la misma red (misma casa o wifi), o por internet si el anfitrión abre el puerto 24680
## en su router. Solo guarda la partida el anfitrión.
## Fase 2 (P3-59), cada cosa en su pieza de scripts/red/: red_base (almacén, huerto, búnker, objetos),
## red_gente (supervivientes, aliados y refugios), red_rivales y red_bicis. Los vehículos están en este archivo.

signal conectado  # (invitado) ya tenemos los datos del mundo: se puede cargar
signal fallo(motivo: String)  # no se pudo conectar, o se ha cortado
signal jugadores_cambiados

const Nombres := preload("res://datos/personajes/nombres.gd")
const LegendarioAjeno = preload("res://scripts/red/legendario_ajeno.gd")
const PUERTO := 24680
const MAX_JUGADORES := 5
const VERSION := 20  # si cambia lo que se envía, súbelo (así no entra alguien con otro juego)
const ENVIOS_POR_SEGUNDO := 15.0
const ZOMBIS_POR_SEGUNDO := 10.0
const ALFABETO := "0123456789ABCDEFGHJKMNPQRSTVWXYZ"  # sin I, L, O, U para no confundirse

var modo := ""  # "" (sin conexión), "anfitrion" o "cliente"
var codigo := ""
var _cambio_de_nombre := false  # ya había alguien con mi nombre: avisar al entrar
var jugadores := {}  # id de red -> {"nombre", "eleccion"}
var bienvenida := {}  # (invitado) lo que manda el anfitrión al entrar
var mundo: Node = null  # el mundo, cuando ya está construido
var remotos := {}  # id de red -> muñeco del otro jugador (scripts/3d/jugador_remoto.gd)
var zombis := {}  # id -> infectado (en el anfitrión, los de verdad; en los invitados, los "muñecos")
var aplicando := false  # true mientras se aplica algo que llega por la red (para no reenviarlo)
var creando_zombi := false  # (invitado) true al crear el muñeco de un infectado del anfitrión
var pendientes: Array[Callable] = []  # (invitado) cambios que llegan mientras aún se construye el mundo
var _siguiente_id := 1
var _t_envio := 0.0
var _t_zombis := 0.0
var _t_reloj := 0.0
var _t_aparecer := 0.0
var _visto_zombi := {}  # (invitado) id -> último momento en que llegó
var etiqueta_hud: Label


func activa() -> bool:
	return modo != ""


func es_anfitrion() -> bool:
	return modo == "anfitrion"


func es_cliente() -> bool:
	return modo == "cliente"


# ---------------------------------------------------------------- el código

## La dirección del ordenador dentro de la red de casa (192.168..., 10..., 172.16-31...).
func ip_local() -> String:
	var mejor := "127.0.0.1"
	for ip in IP.get_local_addresses():
		if ip.count(".") != 3 or ip.begins_with("127.") or ip.begins_with("169.254."):
			continue
		if ip.begins_with("192.168.") or ip.begins_with("10."):
			return ip
		var p := ip.split(".")
		if p[0] == "172" and int(p[1]) >= 16 and int(p[1]) <= 31:
			return ip
		mejor = ip
	return mejor


## IP y puerto -> código de 10 letras, como "K7Q2M-9XA4B".
static func codigo_de(ip: String, puerto: int) -> String:
	var p := ip.split(".")
	var n := 0
	for i in 4:
		n = (n << 8) | (int(p[i]) & 255)
	n = (n << 16) | (puerto & 0xFFFF)  # 48 bits
	var t := ""
	for i in 10:
		t = ALFABETO[n & 31] + t
		n >>= 5
	return t.substr(0, 5) + "-" + t.substr(5)


## Código (o una IP escrita a mano, con o sin ":puerto") -> [ip, puerto], o [] si no vale.
static func leer_codigo(texto: String) -> Array:
	var t := texto.strip_edges().to_upper().replace(" ", "")
	if t.count(".") == 3:  # una IP escrita tal cual
		var partes := t.split(":")
		return [partes[0], int(partes[1]) if partes.size() > 1 else PUERTO]
	t = t.replace("-", "").replace("O", "0").replace("I", "1").replace("L", "1")
	if t.length() != 10:
		return []
	var n := 0
	for ch in t:
		var v := ALFABETO.find(ch)
		if v < 0:
			return []
		n = (n << 5) | v
	var puerto := n & 0xFFFF
	n >>= 16
	var ip := "%d.%d.%d.%d" % [(n >> 24) & 255, (n >> 16) & 255, (n >> 8) & 255, n & 255]
	return [ip, puerto]


# ---------------------------------------------------------------- conectar

## Armar una partida. Devuelve "" si va bien, o el motivo del fallo.
func crear() -> String:
	salir()
	var peer := ENetMultiplayerPeer.new()
	var puerto := PUERTO
	if OS.get_environment("POCALIPTO_PUERTO").is_valid_int():  # (varias pruebas a la vez en la misma Mac)
		puerto = int(OS.get_environment("POCALIPTO_PUERTO"))
	var err := peer.create_server(puerto, MAX_JUGADORES - 1)
	if err != OK:
		return "Couldn't open port %d (is another game already hosting on this computer?)" % puerto
	multiplayer.multiplayer_peer = peer
	modo = "anfitrion"
	var ip := OS.get_environment("POCALIPTO_IP")  # (las pruebas fuerzan 127.0.0.1)
	codigo = codigo_de(ip if ip != "" else ip_local(), puerto)
	jugadores = {1: {"nombre": _mi_nombre(), "eleccion": Ajustes.personaje}}
	multiplayer.peer_connected.connect(_al_conectarse_alguien)
	multiplayer.peer_disconnected.connect(_al_irse_alguien)
	return ""


## Entrar en una partida con su código. Devuelve "" si se está intentando, o el motivo del fallo.
func unirse(texto_codigo: String) -> String:
	salir()
	var destino := leer_codigo(texto_codigo)
	if destino.is_empty():
		return "That code doesn't look right (it should be like K7Q2M-9XA4B)."
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(destino[0], destino[1]) != OK:
		return "Couldn't start the connection."
	multiplayer.multiplayer_peer = peer
	modo = "cliente"
	codigo = codigo_de(destino[0], destino[1])
	multiplayer.connected_to_server.connect(_al_conectar, CONNECT_ONE_SHOT)
	multiplayer.connection_failed.connect(_al_fallar, CONNECT_ONE_SHOT)
	multiplayer.server_disconnected.connect(_al_cortarse)
	return ""


## Botella, animales, mascotas y limosna en compañía: cada cosa en su archivo de scripts/red/
var extra: Node


func _ready() -> void:
	extra = load("res://scripts/red/red_mundo.gd").new()
	extra.name = "RedMundo"
	add_child(extra)


## Cerrar la conexión y olvidarlo todo (al volver al menú).
func salir() -> void:
	for s in [multiplayer.peer_connected, multiplayer.peer_disconnected, multiplayer.server_disconnected]:
		for c in s.get_connections():
			s.disconnect(c["callable"])
	if multiplayer.multiplayer_peer and not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer):
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	modo = ""
	codigo = ""
	extra.limpiar()
	jugadores.clear()
	bienvenida.clear()
	vehiculos = {}
	asientos_vehiculo = {}
	duenos_vehiculo = {}
	remotos.clear()
	zombis.clear()
	_visto_zombi.clear()
	pendientes.clear()
	mundo = null
	etiqueta_hud = null


func _mi_nombre() -> String:
	var n := String(Ajustes.personaje.get("nombre", "")).strip_edges()
	return n if n != "" else "Survivor"


## Cómo me llamo en esta partida (el anfitrión me pudo cambiar el nombre si estaba repetido).
func nombre_propio() -> String:
	if activa():
		return String(jugadores.get(multiplayer.get_unique_id(), {}).get("nombre", _mi_nombre()))
	return _mi_nombre()


func _al_conectar() -> void:
	_paciencia(1, true)
	_hola.rpc_id(1, _mi_nombre(), Ajustes.personaje, VERSION)


func _al_fallar() -> void:
	salir()
	fallo.emit("Couldn't reach the host. Check the code, that you're on the same network, and that their game is open.")


func _al_cortarse() -> void:
	var habia_mundo := mundo != null
	var planta: Node = mundo.modulo("planta") if habia_mundo and is_instance_valid(mundo) else null
	salir()
	if planta and planta.final:  # (MS-10c) el final ya es de todos: se acaba de ver aunque el anfitrión se vaya
		planta.sin_anfitrion()
		return
	fallo.emit("The host closed the game.")
	if habia_mundo:
		get_tree().paused = false
		get_tree().change_scene_to_file("res://escenas/menu_principal.tscn")


func _al_conectarse_alguien(id: int) -> void:
	_paciencia(id, true)  # y espera a su "hola" para saber cómo se llama


## Cuánto se aguanta sin noticias de alguien antes de darlo por perdido. Mientras carga el mundo se queda
## callado muchos segundos (de fábrica se le echaba a los 5); ya dentro, con 10 basta.
func _paciencia(id: int, cargando: bool) -> void:
	var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if enet == null or not id in multiplayer.get_peers():
		return
	var ms := 90000 if cargando else 10000
	enet.get_peer(id).set_timeout(32, ms, maxi(ms, 20000))


@rpc("any_peer", "reliable")
func _ya_dentro() -> void:
	if es_anfitrion():
		# Bastante después: lo que se le mandó mientras cargaba aún está sin confirmar, y con la paciencia corta
		# ya cuenta como "20 s sin noticias" (a quien tardaba más de eso en cargar se le echaba justo al entrar).
		var quien := multiplayer.get_remote_sender_id()
		get_tree().create_timer(40.0).timeout.connect(func(): _paciencia(quien, false))


func _al_irse_alguien(id: int) -> void:
	var nombre: String = jugadores.get(id, {}).get("nombre", "Someone")
	jugadores.erase(id)
	_quitar_remoto(id)
	_soltar_vehiculos_de(id)
	_jugador_se_fue.rpc(id)
	if mundo:
		mundo.mostrar_mensaje("%s left the game" % nombre, 3.0)
	jugadores_cambiados.emit()


# ---------------------------------------------------------------- entrar (mensajes)

@rpc("any_peer", "reliable")
func _hola(nombre: String, eleccion: Dictionary, version: int) -> void:
	if not es_anfitrion():
		return
	var quien := multiplayer.get_remote_sender_id()
	if version != VERSION:
		_rechazado.rpc_id(quien, "Your game is a different version from the host's. Update both to the same installer.")
		return
	if jugadores.size() >= MAX_JUGADORES:
		_rechazado.rpc_id(quien, "This game is full (%d players)." % MAX_JUGADORES)
		return
	if mundo == null:
		_rechazado.rpc_id(quien, "The host is still loading. Try again in a few seconds.")
		return
	# Dos no se pueden llamar igual: al que llega segundo se le inventa otro nombre.
	var usados := jugadores.values().map(func(j: Dictionary) -> String: return j["nombre"])
	nombre = nombre.strip_edges().left(Nombres.LARGO_MAX)
	if nombre == "" or Nombres.esta_en(nombre, usados):
		nombre = Nombres.nuevo(usados)
	jugadores[quien] = {"nombre": nombre, "eleccion": eleccion}
	_bienvenida.rpc_id(quien, estado_del_mundo())
	_nuevo_jugador.rpc(quien, jugadores[quien])  # (al que entra no le hace daño recibirlo)
	_poner_remoto(quien)
	mundo.mostrar_mensaje("%s joined the game" % nombre, 3.0)
	jugadores_cambiados.emit()


@rpc("authority", "reliable")
func _rechazado(motivo: String) -> void:
	salir()
	fallo.emit(motivo)


@rpc("authority", "reliable")
func _bienvenida(datos: Dictionary) -> void:
	bienvenida = datos
	jugadores = datos["jugadores"]
	_cambio_de_nombre = nombre_propio() != _mi_nombre()
	conectado.emit()


@rpc("authority", "reliable")
func _nuevo_jugador(id: int, info: Dictionary) -> void:
	if id == multiplayer.get_unique_id():
		return
	jugadores[id] = info
	if mundo:
		_poner_remoto(id)
		mundo.mostrar_mensaje("%s joined the game" % info.get("nombre", "Someone"), 3.0)
	jugadores_cambiados.emit()


@rpc("authority", "reliable")
func _jugador_se_fue(id: int) -> void:
	var nombre: String = jugadores.get(id, {}).get("nombre", "Someone")
	jugadores.erase(id)
	_quitar_remoto(id)
	if mundo:
		mundo.mostrar_mensaje("%s left the game" % nombre, 3.0)
	jugadores_cambiados.emit()


## (anfitrión) Todo lo que necesita saber alguien que entra.
func estado_del_mundo() -> Dictionary:
	var construidas := []
	for p in get_tree().get_nodes_in_group("construcciones"):
		if not p.is_queued_for_deletion() and not p.has_meta("refugio"):
			construidas.append([p.pieza, p.casilla, p.a_lo_largo_x, p.salud, p.nivel, p.abierta, p.forma_guardada()])
	var objetos := []
	for cosa in get_tree().get_nodes_in_group("interactuables"):
		if cosa.get("tipo") != null and cosa.get("cantidad") != null and not cosa.is_queued_for_deletion():
			objetos.append([cosa.tipo, cosa.global_position, cosa.cantidad])
	var registrados := []
	for m in get_tree().get_nodes_in_group("muebles"):
		if m.registrado:
			registrados.append(m.clave())
	var como_estan := {}  # (las de las casas nuevas van con su casa: scripts/red/red_hogar.gd)
	for puerta in get_tree().get_nodes_in_group("puertas"):
		if puerta.casilla.x < 100000:
			como_estan[puerta.casilla] = 2 if puerta.rota else int(puerta.abierta)
	var donde := {}
	for id in jugadores:
		donde[id] = _posicion_de(id)
	if mundo.modulo("muebles"):
		registrados.append_array(mundo.modulo("muebles").registrados.keys())  # (los de cuartos que no están puestos)
	return {
		"extra": extra.estado(),
		"gente": mundo.con_gente,
		"semilla": mundo.semilla_mapa, "agua_entra": mundo.agua_entra, "mapa_aleatorio": mundo.MAPA_ALEATORIO, "calles_nuevas": mundo.calles_nuevas, "mundo_lleno": mundo.mundo_lleno,
		"dia": mundo.reloj.dia, "minutos": mundo.reloj.minutos, "decreto": Decreto.activo(),
		"lugares": mundo.modulo("lugares") != null and mundo.modulo("lugares").activo,
		"legendarios": mundo.modulo("legendarios") != null and mundo.modulo("legendarios").activo,
		"parada": mundo.modulo("campana").sitio if mundo.modulo("campana") else Vector3.INF,
		"clima": [mundo.clima.actual, mundo.clima.siguiente, mundo.clima.mezcla, mundo.clima.minutos_para_cambiar],
		"construcciones": construidas, "objetos": objetos, "muebles": registrados, "puertas": como_estan,
		"jugadores": jugadores, "posiciones": donde, "refugio": mundo.refugio,
		"energia": mundo.energia_mundo.guardar() if mundo.energia_mundo else {},
		"vehiculos": _vehiculos_para_enviar(),
		"pueblos": mundo.modulo("pueblos").guardar() if mundo.modulo("pueblos") else {},
		"aldeas": mundo.modulo("aldeas").guardar() if mundo.modulo("aldeas") else {},
	}


func _posicion_de(id: int) -> Vector3:
	if id == multiplayer.get_unique_id() and mundo:
		return mundo.jugador.global_position
	if remotos.has(id) and is_instance_valid(remotos[id]):
		return remotos[id].global_position
	return Vector3.INF


# ---------------------------------------------------------------- el mundo ya está construido

## Lo llama el mundo al final de _ready (en el anfitrión y en los invitados).
func mundo_listo(el_mundo: Node) -> void:
	mundo = el_mundo
	if es_cliente():
		_aplicar_bienvenida()
		for c in pendientes:  # lo que pasó mientras cargaba
			c.call()
		pendientes.clear()
		get_tree().create_timer(30.0).timeout.connect(func(): _paciencia(1, false))  # (con holgura: recién entrado, el ida y vuelta llega a 20 s y se cortaba)
		_ya_dentro.rpc_id(1)
		if _cambio_de_nombre:
			_cambio_de_nombre = false
			mundo.mostrar_mensaje("Someone here is already called %s. Now you are %s" % [_mi_nombre(), nombre_propio()], 6.0)
	for id in jugadores:
		if id != multiplayer.get_unique_id():
			_poner_remoto(id)
	_crear_etiqueta()


func _aplicar_bienvenida() -> void:
	var d := bienvenida
	aplicando = true
	mundo.reloj.dia = d["dia"]
	mundo.reloj.minutos = d["minutos"]
	mundo.reloj.fase_actual = mundo.reloj.fase()
	_poner_clima(d["clima"])
	mundo.refugio = d["refugio"]
	if mundo.energia_mundo:
		mundo.energia_mundo.cargar(d.get("energia", {}), false)
	_poner_vehiculos(d.get("vehiculos", {}))
	if mundo.modulo("pueblos"):
		mundo.modulo("pueblos").cargar(d.get("pueblos", {}))
	# Infectados: los del invitado no existen (llegan del anfitrión)
	for e in get_tree().get_nodes_in_group("enemigos"):
		e.remove_from_group("enemigos")
		e.queue_free()
	# Objetos del suelo: los mismos que tiene el anfitrión
	for cosa in get_tree().get_nodes_in_group("interactuables"):
		if cosa.get("tipo") != null and cosa.get("cantidad") != null:
			cosa.remove_from_group("interactuables")
			cosa.queue_free()
	for o in d["objetos"]:
		mundo._crear_objeto(o[0], o[1], o[2])
	extra.base.aplicar_antes(d.get("extra", {}).get("base", {}))  # (el búnker, antes que lo que tiene dentro)
	for c in d["construcciones"]:
		var p: Node3D = mundo.crear_construccion(c[0], c[1], c[2], c[3], c[4], c[6])
		if c[5] and p.has_method("usar"):
			p.usar(mundo)
	if mundo.modulo("muebles"):
		mundo.modulo("muebles").cargar({"registrados": d["muebles"]})
	for m in get_tree().get_nodes_in_group("muebles"):
		if m.clave() in d["muebles"]:
			m.marcar_registrado()
	for puerta in get_tree().get_nodes_in_group("puertas"):
		var como: int = d["puertas"].get(puerta.casilla, -1)
		if como == 2 and not puerta.rota:
			puerta.romper(false)
		elif como in [0, 1] and puerta.abierta != (como == 1):
			puerta.alternar()
	# Aparece al lado del anfitrión
	var donde: Vector3 = d["posiciones"].get(1, Vector3.INF)
	if donde != Vector3.INF:
		var a := randf() * TAU
		var arriba: bool = donde.y - MundoVivo.altura(Vector3(donde.x, 0.0, donde.z)) > 1.0  # en un piso o un tejado
		var en_casa: bool = mundo.modulo("casas") != null and mundo.modulo("casas").en(donde) != null
		mundo.jugador.global_position = donde + Vector3(cos(a), 0, sin(a)) * (0.25 if arriba or en_casa else 1.6)
		if mundo.modulo("campana"):  # (en la parada del comienzo, delante: no detrás de su muro)
			mundo.jugador.global_position = mundo.modulo("campana").sitio_invitado(mundo.jugador.global_position)
		mundo.jugador.suelo_y = donde.y if donde.y < -1.0 else 0.0
	extra.aplicar(d.get("extra", {}))
	aplicando = false


func _crear_etiqueta() -> void:
	if mundo == null or mundo.hud == null:
		return
	etiqueta_hud = Label.new()
	etiqueta_hud.add_theme_font_size_override("font_size", 22)
	etiqueta_hud.add_theme_color_override("font_color", Color(0.75, 1.0, 0.75))
	etiqueta_hud.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	etiqueta_hud.add_theme_constant_override("shadow_offset_y", 1)
	etiqueta_hud.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	etiqueta_hud.offset_left = 18
	etiqueta_hud.offset_top = -86
	etiqueta_hud.offset_bottom = -62
	mundo.hud.add_child(etiqueta_hud)
	_actualizar_etiqueta()
	jugadores_cambiados.connect(_actualizar_etiqueta)


func _actualizar_etiqueta() -> void:
	if etiqueta_hud == null or not is_instance_valid(etiqueta_hud):
		return
	if es_anfitrion():
		etiqueta_hud.text = "ONLINE · CODE %s · %d/%d players" % [codigo, jugadores.size(), MAX_JUGADORES]
	else:
		etiqueta_hud.text = "ONLINE · %d/%d players" % [jugadores.size(), MAX_JUGADORES]


# ---------------------------------------------------------------- otros jugadores

func _poner_remoto(id: int) -> void:
	if mundo == null or remotos.has(id) or id == multiplayer.get_unique_id():
		return
	var r := CharacterBody3D.new()
	r.set_script(load("res://scripts/3d/jugador_remoto.gd"))
	r.peer = id
	r.nombre = String(jugadores.get(id, {}).get("nombre", "Player"))
	r.eleccion = jugadores.get(id, {}).get("eleccion", {})
	mundo.add_child(r)
	var donde := Vector3.INF
	if bienvenida.has("posiciones"):
		donde = bienvenida["posiciones"].get(id, Vector3.INF)
	r.global_position = donde if donde != Vector3.INF else mundo.jugador.global_position + Vector3(1.5, 0, 0)
	r.colocar_ya()
	remotos[id] = r


func _quitar_remoto(id: int) -> void:
	extra.animales.se_fue(id)
	extra.gente.se_fue(id)
	extra.hogar.se_fue(id)
	extra.legendarios.se_fue(id)
	extra.bicis.se_fue(id)
	extra.cargar.se_fue(id)
	if remotos.has(id):
		if is_instance_valid(remotos[id]):
			remotos[id].queue_free()
		remotos.erase(id)


## Todos los personajes vivos (el tuyo y los de los demás) para que los infectados elijan a quién ir.
func objetivos() -> Array:
	var lista := []
	if mundo and not mundo.supervivencia.esta_muerto:
		lista.append(mundo.jugador)
	for id in remotos:
		var r = remotos[id]
		if is_instance_valid(r) and not r.muerto:
			lista.append(r)
	return lista


## El jugador vivo más cercano a un punto (jugando solo, tú).
func jugador_cercano(p: Vector3) -> Node3D:
	if not activa():  # (jugando solo, "mundo" está vacío)
		return get_tree().get_first_node_in_group("jugador")
	var mejor: Node3D = mundo.jugador if mundo else null
	var dist := INF
	for j in objetivos():
		var d := p.distance_squared_to(j.global_position)
		if d < dist:
			dist = d
			mejor = j
	return mejor


## (invierno) Te cambiaste de ropa: los demás te ven con ella.
func cambio_de_ropa() -> void:
	if activa():
		jugadores.get(multiplayer.get_unique_id(), {})["eleccion"] = Ajustes.personaje
		_ropa.rpc(Ajustes.personaje)


@rpc("any_peer", "reliable")
func _ropa(eleccion: Dictionary) -> void:
	var quien := multiplayer.get_remote_sender_id()
	if jugadores.has(quien):
		jugadores[quien]["eleccion"] = eleccion
	if remotos.has(quien) and is_instance_valid(remotos[quien]):
		remotos[quien].vestir(eleccion)


@rpc("any_peer", "unreliable_ordered")
func _estado_jugador(datos: Array) -> void:
	var quien := multiplayer.get_remote_sender_id()
	if remotos.has(quien) and is_instance_valid(remotos[quien]):
		remotos[quien].recibir(datos)


## Lo que llevo en la mano (las armas de época las sabe el arsenal; la pistola y la pala de siempre, el mundo).
func _arma_en_mano() -> String:
	if mundo.arsenal and mundo.arsenal.en_mano != "":
		return mundo.arsenal.en_mano
	if mundo.modulo("hogar") and mundo.modulo("hogar").balde.en_mano():
		return "balde"
	return "pala" if mundo.lleva_pala else ("pistola" if mundo.lleva_pistola else "")


## Por dónde va mi recarga: 0 = no recargo; si no, de 0 a 1.
func _recarga() -> float:
	var a: ArmaEnMano = mundo.disparos.arma
	return clampf(1.0 - a.recargando / a.recarga_total, 0.01, 1.0) if a.recargando > 0.0 else 0.0


## Qué recarga con estilo hago (0 = la normal), para que los demás vean la misma.
func _estilo_recarga() -> int:
	var a: ArmaEnMano = mundo.disparos.arma
	return ArmasEstilo.codigo(a.clave, a.secuencia) if a.recargando > 0.0 else 0


## Un disparo mío (dispersión incluida: van los puntos donde acabó cada bala): los demás lo ven y lo oyen (fogonazo, trazo e impacto). El daño va aparte, como siempre.
func contar_disparo(clave: String, boca: Vector3, fines: PackedVector3Array) -> void:
	if activa():
		_disparo_ajeno.rpc(clave, boca, fines)


@rpc("any_peer", "unreliable")
func _disparo_ajeno(clave: String, boca: Vector3, fines: PackedVector3Array) -> void:
	if mundo == null or not is_instance_valid(mundo) or not (Armas.ARMAS.has(clave) or clave == "torreta") or not boca.is_finite():
		return
	if fines.is_empty() or fines.size() > (int(Armas.de(clave).get("perdigones", 1)) if clave != "torreta" else 1):
		return
	for f in fines:
		if not f.is_finite():
			return
	if remotos.has(multiplayer.get_remote_sender_id()) and mundo.disparos:
		mundo.disparos.tiro_ajeno(clave, extra.tiro_de(multiplayer.get_remote_sender_id(), clave, boca), fines)


# ---------------------------------------------------------------- cada fotograma

func _process(delta: float) -> void:
	if not activa() or mundo == null or not is_instance_valid(mundo):
		return
	# Dónde estoy yo (a todos)
	_t_envio -= delta
	if _t_envio <= 0.0:
		_t_envio = 1.0 / ENVIOS_POR_SEGUNDO
		var j: Node3D = mundo.jugador
		var leg: Array = LegendarioAjeno.mio(mundo.modulo("legendarios"))
		_estado_jugador.rpc([j.global_position, j.mirando, j.modo, Vector2(j.velocity.x, j.velocity.z).length(),
			j.factor_luz if mundo.get("lleva_linterna") else 0.0, j.nivel_ruido(), mundo.supervivencia.esta_muerto,
			bool(mundo.get("lleva_linterna")), j.modelo.position.y, bool(j.get("mira_celular")),
			String(mundo.coche_actual.name) if mundo.coche_actual else "",
			mundo.coche_actual.mi_asiento if mundo.coche_actual else 0,
			mundo.modulo("vicios").para_red() if mundo.modulo("vicios") else 0,
			_arma_en_mano(), bool(j.apuntando_mira), _recarga(), _estilo_recarga(), leg[0], leg[1]])
	if es_anfitrion():
		_enviar_zombis(delta)
		_t_reloj -= delta
		if _t_reloj <= 0.0:
			_t_reloj = 2.0
			_reloj.rpc(mundo.reloj.dia, mundo.reloj.minutos,
				[mundo.clima.actual, mundo.clima.siguiente, mundo.clima.mezcla, mundo.clima.minutos_para_cambiar])
		_aparecer_cerca_de_invitados(delta)
	else:
		_limpiar_zombis()


# ---------------------------------------------------------------- hora y clima

## (anfitrión) La hora saltó (se durmió, el final de la planta): que llegue ya.
func mandar_hora() -> void:
	_t_reloj = 0.0


@rpc("authority", "unreliable_ordered")
func _reloj(dia: int, minutos: float, clima: Array) -> void:
	if mundo == null:
		return
	if dia != mundo.reloj.dia or absf(minutos - mundo.reloj.minutos) > 3.0:
		mundo.reloj.dia = dia
		mundo.reloj.minutos = minutos
	_poner_clima(clima)


func _poner_clima(c: Array) -> void:
	var cl: Node = mundo.clima
	if cl.siguiente != c[1]:
		cl.cambiar_a(c[1])
	cl.actual = c[0]
	cl.siguiente = c[1]
	cl.mezcla = c[2]
	cl.minutos_para_cambiar = c[3] + 60.0  # que no cambie por su cuenta antes que el anfitrión


# ---------------------------------------------------------------- infectados

## (anfitrión) Le pone un número a cada infectado nuevo.
func registrar_zombi(e: Node3D) -> void:
	if not es_anfitrion():
		return
	e.red_id = _siguiente_id
	_siguiente_id += 1
	if e.semilla_aspecto == 0:
		e.semilla_aspecto = randi() % 1000000 + 1
	zombis[e.red_id] = e


func _enviar_zombis(delta: float) -> void:
	_t_zombis -= delta
	if _t_zombis > 0.0 or remotos.is_empty():
		return
	_t_zombis = 1.0 / ZOMBIS_POR_SEGUNDO
	var lista := []
	var cerca := []
	for id in remotos:
		if is_instance_valid(remotos[id]):
			cerca.append(remotos[id].global_position)
	for id in zombis.keys():
		var e = zombis[id]
		if not is_instance_valid(e) or not e.is_in_group("enemigos"):
			zombis.erase(id)
			continue
		var p: Vector3 = e.global_position
		var importa := false
		for c in cerca:
			if Vector2(p.x - c.x, p.z - c.z).length() < 80.0:
				importa = true
				break
		if importa:
			lista.append([id, p, e.mirando, e.estado_para_red(), e.radiactivo, e.semilla_aspecto]
					+ ([extra.rivales.ficha(e)] if e.is_in_group("rivales") else []))
	_zombis.rpc(lista)


@rpc("authority", "unreliable_ordered")
func _zombis(lista: Array) -> void:
	if mundo == null:
		return
	var ahora := Time.get_ticks_msec()
	for z in lista:
		var id: int = z[0]
		var e = zombis.get(id)
		if e == null or not is_instance_valid(e):
			if z.size() > 6:
				e = extra.rivales.muneco(z[6])  # una persona de un grupo rival
				if e == null:
					continue
			else:
				e = CharacterBody3D.new()
				e.set_script(load("res://scripts/3d/enemigo_3d.gd"))
			creando_zombi = true
			e.remoto = true
			e.red_id = id
			e.radiactivo = z[4]
			e.semilla_aspecto = z[5]
			e.mirando = z[2]
			e.position = z[1]
			e.mundo = mundo
			e.jugador = mundo.jugador
			mundo.add_child(e)
			creando_zombi = false
			zombis[id] = e
		e.objetivo_red(z[1], z[2], z[3])
		_visto_zombi[id] = ahora


## (invitado) Los infectados que el anfitrión ya no manda (lejos o desaparecidos) se quitan.
func _limpiar_zombis() -> void:
	var ahora := Time.get_ticks_msec()
	for id in zombis.keys():
		var e = zombis[id]
		if not is_instance_valid(e):
			zombis.erase(id)
		elif ahora - _visto_zombi.get(id, ahora) > 1500 and not e.get("muriendo"):
			e.remove_from_group("enemigos")
			e.queue_free()
			zombis.erase(id)


## (invitado) Ha golpeado a un infectado: se lo pide al anfitrión.
func golpe_a_zombi(id: int, dano: float, desde: Vector3, clave := "") -> void:
	_golpe_zombi.rpc_id(1, id, dano, desde, clave)


@rpc("any_peer", "reliable")
func _golpe_zombi(id: int, dano: float, desde: Vector3, clave: String) -> void:
	var e = zombis.get(id)
	if es_anfitrion() and e and is_instance_valid(e) and e.is_in_group("enemigos"):
		e.recibir_golpe_arma(dano, desde, clave)


## (invitado) Un tiro mío le dio a alguno: [[id, zona, punto, perdigones], …]. El daño lo pone el anfitrión.
func tiro_a_zombis(clave: String, desde: Vector3, golpes: Array) -> void:
	if activa() and not es_anfitrion():
		_tiro_zombis.rpc_id(1, clave, desde, golpes.slice(0, 9))


@rpc("any_peer", "reliable")
func _tiro_zombis(clave: String, desde: Vector3, golpes: Array) -> void:
	if not es_anfitrion() or mundo == null or not is_instance_valid(mundo) or not mundo.disparos:
		return
	var quien := multiplayer.get_remote_sender_id()
	var que: Array = mundo.disparos.tiro_de_invitado(quien, clave, desde, golpes)
	if not que.is_empty():
		_tiro_respuesta.rpc_id(quien, que)


@rpc("authority", "reliable")
func _tiro_respuesta(golpes: Array) -> void:
	if mundo and is_instance_valid(mundo) and mundo.disparos:
		mundo.disparos.respuesta_del_tiro(golpes)


## (anfitrión) A un infectado le dieron: los demás ven la sacudida, y si cae, hacia dónde.
func contar_herida(id: int, zona: String, dir: Vector3, empuje: float, cae: bool) -> void:
	if id != 0 and activa() and es_anfitrion() and not remotos.is_empty():
		_herida_zombi.rpc(id, zona, dir, empuje, cae)


@rpc("authority", "unreliable")
func _herida_zombi(id: int, zona: String, dir: Vector3, empuje: float, cae: bool) -> void:
	var e = zombis.get(id)
	if e and is_instance_valid(e) and not e.muriendo and e.has_method("ver_tiro"):
		e.ver_tiro(zona, dir, empuje, cae)


## (invitado) Ha atropellado a un infectado: el anfitrión lo tira, lo mata o lo empuja.
func atropello_a_zombi(id: int, lanzada: Vector3, golpe: float, vehiculo: String) -> void:
	_atropello_zombi.rpc_id(1, id, lanzada, golpe, vehiculo)


@rpc("any_peer", "reliable")
func _atropello_zombi(id: int, lanzada: Vector3, golpe: float, vehiculo: String) -> void:
	var e = zombis.get(id)
	if not es_anfitrion() or not e or not is_instance_valid(e) or not e.is_in_group("enemigos"):
		return
	if not lanzada.is_finite() or not is_finite(golpe):
		return
	e.atropello_de_red(lanzada.limit_length(45.0), clampf(golpe, 0.0, 60.0), _vehiculo(vehiculo))


## (anfitrión) Un infectado ha muerto: los demás lo ven caer.
func zombi_muerto(id: int, lado := 0.0) -> void:
	if es_anfitrion() and id != 0:
		_zombi_muere.rpc(id, lado)
		zombis.erase(id)


@rpc("authority", "reliable")
func _zombi_muere(id: int, lado: float) -> void:
	var e = zombis.get(id)
	if e and is_instance_valid(e):
		e.caida_lado = signf(lado)
		e.morir()
	zombis.erase(id)


## (anfitrión) Un infectado ha golpeado a un invitado.
func herir(id: int, dano: float, desde: Vector3, radiacion: float, tipo := "mordida") -> void:
	_herido.rpc_id(id, dano, desde, radiacion, tipo)


@rpc("authority", "reliable")
func _herido(dano: float, desde: Vector3, radiacion: float, tipo: String) -> void:
	if mundo:
		mundo.jugador_herido(dano, desde, tipo)
		if radiacion > 0.0:
			mundo.supervivencia.sumar("radiacion", radiacion)


## (anfitrión) Fuera del barrio, el campo solo se llena de infectados alrededor del anfitrión:
## aquí se ponen también alrededor de los invitados que andan lejos.
func _aparecer_cerca_de_invitados(delta: float) -> void:
	_t_aparecer -= delta
	if _t_aparecer > 0.0 or mundo.mundo_grande == null:
		return
	_t_aparecer = 8.0
	var mg: Node = mundo.mundo_grande
	for id in remotos:
		var r = remotos[id]
		if not is_instance_valid(r) or r.muerto:
			continue
		var p: Vector3 = r.global_position
		if p.y < -1.0 or mg.barrio.grow(60).has_point(Vector2(p.x, p.z)):
			continue
		if p.distance_to(mundo.jugador.global_position) < 120.0:
			continue  # cerca del anfitrión ya salen solos
		var cerca := 0
		for e in get_tree().get_nodes_in_group("enemigos"):
			if e.global_position.distance_to(p) < 50.0:
				cerca += 1
		var probabilidad := 0.5 if mundo.reloj.fase() != "Noche" else 0.8
		if cerca >= 4 or randf() > probabilidad:
			continue
		for i in randi_range(1, 2):
			var a := randf() * TAU
			var q := p + Vector3(cos(a), 0, sin(a)) * randf_range(36.0, 50.0)
			if mg.bioma(q.x, q.z) == "lago" or mg._reservado(q.x, q.z):
				continue
			var e: Node3D = mundo.crear_enemigo(q)
			e.set_meta("del_campo", true)


# ---------------------------------------------------------------- construir, puertas, objetos, muebles

func construccion_creada(pieza: String, casilla: Vector2i, x: bool, salud: float, nivel: float, esquina: int) -> void:
	if activa() and mundo and not aplicando:
		_construir.rpc(pieza, casilla, x, salud, nivel, esquina)


@rpc("any_peer", "reliable")
func _construir(pieza: String, casilla: Vector2i, x: bool, salud: float, nivel: float, esquina: int) -> void:
	if _para_luego(_construir.bind(pieza, casilla, x, salud, nivel, esquina)):
		return
	if mundo.construccion_en(casilla, nivel) != null:
		extra.base.obra_ocupada(multiplayer.get_remote_sender_id(), pieza, casilla, nivel)
		return
	aplicando = true
	mundo.crear_construccion(pieza, casilla, x, salud, nivel, esquina)
	aplicando = false


func construccion_quitada(pieza: String, casilla: Vector2i, nivel: float) -> void:
	if activa() and mundo and not aplicando:
		_quitar.rpc(pieza, casilla, nivel)


@rpc("any_peer", "reliable")
func _quitar(pieza: String, casilla: Vector2i, nivel: float) -> void:
	if _para_luego(_quitar.bind(pieza, casilla, nivel)):
		return
	var p: Node3D = mundo.construccion_en(casilla, nivel)
	if p and p.pieza == pieza:
		aplicando = true
		mundo.quitar_construccion(p)
		aplicando = false


## Una puerta de una casa o una puerta construida se ha abierto o cerrado.
func puerta_cambiada(casilla: Vector2i, nivel: float, abierta: bool, de_obra: bool) -> void:
	if activa() and mundo and not aplicando:
		_puerta.rpc(casilla, nivel, abierta, de_obra)


@rpc("any_peer", "reliable")
func _puerta(casilla: Vector2i, nivel: float, abierta: bool, de_obra: bool) -> void:
	if _para_luego(_puerta.bind(casilla, nivel, abierta, de_obra)):
		return
	aplicando = true
	if de_obra:
		var p: Node3D = mundo.construccion_en(casilla, nivel)
		if p and p.es_puerta() and p.abierta != abierta:
			p.usar(mundo)
	else:
		var puerta: Node3D = mundo.puerta_en(casilla)
		if puerta and puerta.abierta != abierta:
			puerta.alternar()
			if not puerta.has_method("_sonar"):  # (las de las casas nuevas suenan solas)
				SonidoVivo.emitir("casas/puerta_abre" if abierta else "casas/puerta_cierra", puerta.global_position + Vector3(0, 1.2, 0), &"Suspenso", 0.0, 1.0, 30.0)
		elif puerta == null and mundo.modulo("casas"):
			mundo.modulo("casas").apuntar(casilla, "abierta" if abierta else "cerrada")
	aplicando = false


## Golpean la puerta de una casa (los infectados del anfitrión): los demás ven el golpe, y si cae, cae para todos.
func puerta_golpeada(casilla: Vector2i, salud: float) -> void:
	if activa() and mundo and not aplicando:
		_golpe_puerta.rpc(casilla, salud)


@rpc("any_peer", "reliable")
func _golpe_puerta(casilla: Vector2i, salud: float) -> void:
	if _para_luego(_golpe_puerta.bind(casilla, salud)):
		return
	var puerta: Node3D = mundo.puerta_en(casilla)
	aplicando = true
	if puerta and not puerta.rota:
		puerta.recibir_dano(maxf(puerta.salud - salud, 0.0))
	elif puerta == null and salud <= 0.0 and mundo.modulo("casas"):
		mundo.modulo("casas").apuntar(casilla, "rota")
	aplicando = false


## Nafta, corriente, barriles rotos y paneles puestos (scripts/3d/energia/energia_mundo.gd).
func energia_cambiada(clave: String, estado: Variant) -> void:
	if activa() and mundo and not aplicando:
		_energia.rpc(clave, estado)


@rpc("any_peer", "reliable")
func _energia(clave: String, estado: Variant) -> void:
	if _para_luego(_energia.bind(clave, estado)):
		return
	aplicando = true
	if mundo.energia_mundo:
		mundo.energia_mundo.recibir(clave, estado)
	aplicando = false


## Portones y armarios de los garages (scripts/modulos/pueblos.gd). Del armario viaja lo que entra o sale.
func pueblo_cambiado(que: String, clave: String, tipo: String, valor: int) -> void:
	if activa() and mundo and not aplicando:
		_pueblo.rpc(que, clave, tipo, valor)


@rpc("any_peer", "reliable")
func _pueblo(que: String, clave: String, tipo: String, valor: int) -> void:
	if _para_luego(_pueblo.bind(que, clave, tipo, valor)):
		return
	aplicando = true
	if mundo.modulo("pueblos"):
		mundo.modulo("pueblos").recibir(que, clave, tipo, valor)
	aplicando = false


func mueble_registrado(clave: String) -> void:
	if activa() and mundo and not aplicando:
		_mueble.rpc(clave)


@rpc("any_peer", "reliable")
func _mueble(clave: String) -> void:
	if _para_luego(_mueble.bind(clave)):
		return
	if mundo and mundo.modulo("muebles"):
		mundo.modulo("muebles").registrado_por_otro(clave)
	for m in get_tree().get_nodes_in_group("muebles"):
		if m.clave() == clave:
			m.marcar_registrado()


## (invitado) Si el mundo aún se está construyendo, guarda el cambio para aplicarlo al terminar.
## Devuelve true si no se puede aplicar ahora.
func _para_luego(c: Callable) -> bool:
	if mundo != null and is_instance_valid(mundo):
		return false
	if es_cliente() and not bienvenida.is_empty():
		pendientes.append(c)
	return true


# ---------------------------------------------------------------- celular (P3-84, scripts/celular/celular.gd)
## Todo lo del celular va por aquí: el estado de la señal (cada 1,5 s) y un mensaje genérico
## ("msg", "pin", "mapa", "llama", "atiende", "cuelga", "suena") que el celular del otro interpreta.
## Los invitados se hablan entre ellos a través del anfitrión (Godot lo reenvía solo).

func _celular() -> Node:
	if mundo == null or not is_instance_valid(mundo):
		return null
	var c = mundo.get("movil")
	if c and c.has_method("red_recibir"):
		return c
	return null


func cel_estado(rayas: int) -> void:
	if activa() and mundo:
		_cel_estado.rpc(rayas)


@rpc("any_peer", "unreliable_ordered")
func _cel_estado(rayas: int) -> void:
	var c := _celular()
	if c:
		c.red_estado(multiplayer.get_remote_sender_id(), rayas)


## para = id del jugador, o 0 para todos.
func cel_mandar(para: int, que: String, datos: Array) -> void:
	if not activa() or mundo == null:
		return
	if para == 0:
		_cel.rpc(que, datos)
	elif jugadores.has(para):
		_cel.rpc_id(para, que, datos)


@rpc("any_peer", "reliable")
func _cel(que: String, datos: Array) -> void:
	var c := _celular()
	if c:
		c.red_recibir(multiplayer.get_remote_sender_id(), que, datos)


# ---------------------------------------------------------------- vehículos (scripts/3d/vehiculo_3d.gd)
## Cada vehículo lo mueve y lo rompe UNA sola máquina, su "dueño": el último que lo condujo
## (al principio, el anfitrión). Los demás ven una copia y le PIDEN las cosas al dueño.
## Quién va en cada asiento lo decide siempre el anfitrión, para que no se sienten dos en el mismo.

const PEDIDOS_VEHICULO := ["sacar_parte", "poner_parte", "arreglar_chapa", "cargar_energia", "recibir_dano",
	"romper_por_golpe", "golpe_de_infectado", "apagar", "recibir_empujon", "enderezar", "poner_extra",
	"maletero_cambia", "blindar", "pedir_cabina", "empujar_con"]

var vehiculos := {}  # nombre → último estado conocido (también de los que aquí aún no existen)
var asientos_vehiculo := {}  # nombre → {asiento: jugador}
var duenos_vehiculo := {}  # nombre → jugador


func mi_id() -> int:
	return multiplayer.get_unique_id() if activa() else 1


func _vehiculo(nombre: String) -> Node3D:
	if mundo == null or not is_instance_valid(mundo):
		return null
	return mundo.vehiculo_llamado(nombre)


## El mundo acaba de crear un vehículo (puede ser al acercarse a una zona nueva): se pone al día.
func vehiculo_creado(v: Node3D) -> void:
	if not activa():
		return
	var nombre := String(v.name)
	if vehiculos.has(nombre):
		var antes := aplicando  # (al entrar a una partida ya estaba en true y tiene que seguir así)
		aplicando = true
		v.aplicar_estado(vehiculos[nombre], true)
		aplicando = antes
	if asientos_vehiculo.has(nombre) or duenos_vehiculo.has(nombre):
		v.poner_asientos(asientos_vehiculo.get(nombre, {}), duenos_vehiculo.get(nombre, 1))


## (anfitrión) Un vehículo que solo crea él (garages y calles de los pueblos) acaba de aparecer: los demás también lo ven.
func vehiculo_nuevo(v: Node3D) -> void:
	if es_anfitrion() and activa() and not aplicando:
		_vehiculo_nuevo.rpc(String(v.name), v.estado())


@rpc("authority", "reliable")
func _vehiculo_nuevo(nombre: String, estado: Dictionary) -> void:
	if _para_luego(_vehiculo_nuevo.bind(nombre, estado)):
		return
	if nombre.is_valid_filename():
		vehiculos[nombre] = estado  # lo crea red_base.gd cuando ande cerca (así vale también para quien entra tarde)


func _vehiculos_para_enviar() -> Dictionary:
	for v in get_tree().get_nodes_in_group("vehiculos"):
		if v is Vehiculo and v.mio() and not v.is_queued_for_deletion():
			vehiculos[String(v.name)] = v.estado()
	return {"estados": vehiculos, "asientos": asientos_vehiculo, "duenos": duenos_vehiculo}


func _poner_vehiculos(d: Dictionary) -> void:
	vehiculos = d.get("estados", {})
	asientos_vehiculo = d.get("asientos", {})
	duenos_vehiculo = d.get("duenos", {})
	for nombre in vehiculos:
		var v := _vehiculo(nombre)
		if v == null:
			mundo.crear_vehiculo_guardado(nombre, vehiculos[nombre])  # llama a vehiculo_creado
		else:
			vehiculo_creado(v)


func _soltar_vehiculos_de(id: int) -> void:
	for nombre in asientos_vehiculo.keys():
		_sentar(nombre, id, 0)
	for nombre in duenos_vehiculo.keys():
		if duenos_vehiculo[nombre] == id:
			duenos_vehiculo[nombre] = 1
			_repartir_asientos(nombre)
			var v := _vehiculo(nombre)
			if v:
				v.sin_conductor()
			elif vehiculos.has(nombre):  # estaba lejos: así lo encontrará el que llegue
				vehiculos[nombre]["mo"] = false
				vehiculos[nombre]["lu"] = false


# --- pedirle algo al dueño

func vehiculo_pedir(nombre: String, metodo: String, args: Array) -> void:
	if not activa():
		return
	var quien: int = duenos_vehiculo.get(nombre, 1)
	if quien != mi_id():
		_vehiculo_pedir.rpc_id(quien, nombre, metodo, args)


@rpc("any_peer", "reliable")
func _vehiculo_pedir(nombre: String, metodo: String, args: Array, rebote := false) -> void:
	if not metodo in PEDIDOS_VEHICULO:
		return
	var v := _vehiculo(nombre)
	if v:
		if v.mio():
			if metodo == "maletero_cambia":
				if rebote:
					v.avisar()  # me lo devuelve el anfitrión: aquí ya lo cambié al pedirlo
					return
				_sobra_del_maletero(v, args, multiplayer.get_remote_sender_id())
			v.callv(metodo, args)
		return
	# El anfitrión está lejos y esa zona aquí no existe: que se ocupe quien lo tiene delante
	if es_anfitrion() and mundo:
		var quien := multiplayer.get_remote_sender_id()
		duenos_vehiculo[nombre] = quien
		_repartir_asientos(nombre)
		_vehiculo_pedir.rpc_id(quien, nombre, metodo, args, true)


## (el dueño) Si sacan del maletero más de lo que queda (dos a la vez), el último devuelve lo que sobra.
func _sobra_del_maletero(v: Node3D, args: Array, quien: int) -> void:
	if not v.maletero_listo:
		v._sortear_maletero()
	var sobra: int = -int(args[1]) - int(v.maletero.get(args[0], 0))
	if sobra > 0:
		_devuelve_del_maletero.rpc_id(quien, args[0], sobra)


@rpc("any_peer", "reliable")
func _devuelve_del_maletero(tipo: String, n: int) -> void:
	if mundo:
		extra.base.quitar_de_mas(tipo, n)


## (el dueño de un vehículo) Lo de la guantera es para el primero que la revisó.
func cabina_para(quien: int, nombre: String, queda: bool) -> void:
	if quien == mi_id():
		_cabina(nombre, queda)
	else:
		_cabina.rpc_id(quien, nombre, queda)


@rpc("any_peer", "reliable")
func _cabina(nombre: String, queda: bool) -> void:
	var v := _vehiculo(nombre)
	if v:
		v.dar_cabina(queda)


func vehiculo_herir(quien: int, dano: float) -> void:
	if activa():
		_vehiculo_herir.rpc_id(quien, dano)


@rpc("any_peer", "reliable")
func _vehiculo_herir(dano: float) -> void:
	if mundo and mundo.coche_actual:
		mundo.herir_en_vehiculo(clampf(dano, 0.0, 200.0))


# --- asientos

func vehiculo_sentarse(nombre: String, asiento: int) -> void:
	if not activa() or aplicando:
		return
	if es_anfitrion():
		_sentar(nombre, 1, asiento)
	else:
		_vehiculo_sentarse.rpc_id(1, nombre, asiento)


@rpc("any_peer", "reliable")
func _vehiculo_sentarse(nombre: String, asiento: int) -> void:
	if es_anfitrion():
		_sentar(nombre, multiplayer.get_remote_sender_id(), asiento)


func _sentar(nombre: String, quien: int, asiento: int) -> void:
	var a: Dictionary = asientos_vehiculo.get(nombre, {})
	if asiento > 0 and a.get(asiento, quien) != quien and not quien in a.values():
		# Dos personas subieron a la vez: a la segunda le toca otro asiento libre
		var v := _vehiculo(nombre)
		for n in range(2, (v.asientos() if v else 1) + 1):
			if not a.has(n):
				asiento = n
				break
	if asiento == 0 or a.get(asiento, quien) == quien:
		var estaba := false
		for n in a.keys():
			if a[n] == quien:
				a.erase(n)
				estaba = true
		if asiento == 0 and not estaba:
			return
		if asiento > 0:
			a[asiento] = quien
			if asiento == 1:
				duenos_vehiculo[nombre] = quien
	asientos_vehiculo[nombre] = a
	_repartir_asientos(nombre)


func _repartir_asientos(nombre: String) -> void:
	_asientos.rpc(nombre, asientos_vehiculo.get(nombre, {}), duenos_vehiculo.get(nombre, 1))


@rpc("authority", "call_local", "reliable")
func _asientos(nombre: String, quienes: Dictionary, quien_manda: int) -> void:
	if _para_luego(_asientos.bind(nombre, quienes, quien_manda)):
		return
	asientos_vehiculo[nombre] = quienes
	duenos_vehiculo[nombre] = quien_manda
	var v := _vehiculo(nombre)
	if v:
		v.poner_asientos(quienes, quien_manda)


# --- puertas, estado y movimiento

func vehiculo_puerta(nombre: String, pieza: String, hasta: float) -> void:
	if activa() and not aplicando:
		_vehiculo_puerta.rpc(nombre, pieza, hasta)


@rpc("any_peer", "reliable")
func _vehiculo_puerta(nombre: String, pieza: String, hasta: float) -> void:
	var v := _vehiculo(nombre)
	if v == null:
		return
	aplicando = true
	v.mover_pieza(pieza, clampf(hasta, 0.0, 1.0))
	aplicando = false


func vehiculo_estado(nombre: String, estado: Dictionary) -> void:
	if not activa() or aplicando:
		return
	vehiculos[nombre] = estado
	_vehiculo_estado.rpc(nombre, estado)


@rpc("any_peer", "reliable")
func _vehiculo_estado(nombre: String, estado: Dictionary) -> void:
	if _para_luego(_vehiculo_estado.bind(nombre, estado)):
		return
	vehiculos[nombre] = estado
	var v := _vehiculo(nombre)
	if v and not v.mio():
		aplicando = true
		v.aplicar_estado(estado, false)
		aplicando = false


func vehiculo_mueve(nombre: String, pos: Vector3, giro: float, vel: Vector3, volante: float, giro_vel: float, gas: float, banderas: int) -> void:
	if activa():
		_vehiculo_mueve.rpc(nombre, pos, giro, vel, volante, giro_vel, gas, banderas)


@rpc("any_peer", "unreliable_ordered")
func _vehiculo_mueve(nombre: String, pos: Vector3, giro: float, vel: Vector3, volante: float, giro_vel: float, gas: float, banderas: int) -> void:
	if vehiculos.has(nombre):
		vehiculos[nombre]["p"] = pos
		vehiculos[nombre]["g"] = giro
	var v := _vehiculo(nombre)
	if v and not v.mio():
		v.recibir_movimiento(pos, giro, vel, volante, giro_vel, gas, banderas)


## (invitado) Del bus que abrió ha salido un infectado: los infectados los crea el anfitrión.
func vehiculo_sorpresa(pos: Vector3) -> void:
	if es_cliente():
		_vehiculo_sorpresa.rpc_id(1, pos)


@rpc("any_peer", "reliable")
func _vehiculo_sorpresa(pos: Vector3) -> void:
	if es_anfitrion() and mundo:
		mundo.crear_enemigo(pos, false)
