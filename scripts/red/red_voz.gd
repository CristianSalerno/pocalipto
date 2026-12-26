## VOZ JUGANDO EN COMPAÑÍA (P3-85 cercanía y P3-86 llamadas). Cuelga de RedMundo ("Voz").
##
## PRIVACIDAD:
##   - El micrófono viene APAGADO. Se enciende en Options > Sound ("Voice chat"). Con él apagado el motor ni siquiera
##     prepara la entrada de sonido (ver preparar_motor), por eso la primera vez hay que reiniciar el juego.
##   - Encendido, solo se abre dentro de una partida online y solo se manda algo mientras aprietas la tecla
##     (Options > Controls, "Push to talk"). En pantalla se ve cuándo transmites.
##   - Nada se graba ni se guarda: el sonido vive en memoria unas décimas de segundo.
##   - A cada jugador se le puede silenciar (su ficha en el celular, u Options > Sound).
##
## CAMINO: micrófono → bus mudo con AudioEffectCapture → 16 kHz → ADPCM (scripts/red/voz_codec.gd) → paquetes no
## fiables por su propio canal, solo a quien puede oírlos → scripts/red/voz_oido.gd (uno por jugador).
## Los infectados también oyen: el anfitrión los atrae hacia quien habla (más lejos cuanto más fuerte).
## (Interruptor "voz" del menú F2.)
extends Node

const RedMundo = preload("res://scripts/red/red_mundo.gd")
const Codec = preload("res://scripts/red/voz_codec.gd")
const Oido = preload("res://scripts/red/voz_oido.gd")
const Indicador = preload("res://scripts/red/voz_indicador.gd")
const Controles = preload("res://scripts/controles.gd")
const Partida = preload("res://scripts/partida.gd")

const CANAL := 3  # canal de red solo para la voz: no atasca ni retrasa a lo demás
const ALCANCE := 24.0  # metros
const PAQUETES_S := 35.0  # más que esto de una misma persona no es voz (lo normal son 25)
const ACOPLE_A := 6.0  # en llamada y a menos de estos metros, los teléfonos pitan
const RUIDO_BAJO := 4.0  # a cuántos metros te oyen los infectados hablando bajito…
const RUIDO_FUERTE := 14.0  # …y a los gritos (el timbre del celular son 16)
const RUIDO_AURICULAR := 3.0  # la voz del otro saliendo de tu teléfono
const CADA_RUIDO := 2.0
const MOTOR := "user://voz_motor.cfg"  # lo lee el motor al arrancar (project.godot, project_settings_override)

var silenciados := {}  # id → true (solo esta partida)
var oidos := {}  # id → Oido
var transmitiendo := false
var nivel := 0.0
var indicador: CanvasLayer

## Para las pruebas: un sonido hecho por código en vez del micrófono, y la tecla apretada.
var sonido_prueba: AudioStream = null
var hablar_prueba := false
var perdida_prueba := 0.0  # parte de los paquetes que se tiran al llegar

var bytes_enviados := 0
var paquetes_enviados := 0
var rechazados := 0

var _entrada: AudioStreamPlayer
var _captura: AudioEffectCapture
var _codec := Codec.new()
var _numero := 0
var _pendiente := PackedFloat32Array()
var _resto := 0.0
var _sobra := PackedVector2Array()
var _cupo := {}  # id → [paquetes que le quedan, cuándo]
var _ruido_de := {}  # id → último ruido admitido (ms)
var _t_ruido := 0.0
var _ruido_max := 0.0
var _t_pared := 0.0
var _tecla_antes := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_crear_buses()
	aplicar_volumen()
	if not Partida.es_prueba():
		preparar_motor(Ajustes.voz_activa)
	indicador = Indicador.new()
	add_child(indicador)
	indicador.visible = false


## La partida se cerró: se suelta el micrófono y se olvida todo.
func limpiar() -> void:
	_cerrar_entrada()
	for id in oidos.keys():
		_quitar_oido(id)
	silenciados.clear()
	_cupo.clear()
	_ruido_de.clear()
	transmitiendo = false
	hablar_prueba = false
	if indicador:
		indicador.transmite = false
		indicador.abierto = false
		indicador.hablan.clear()
		indicador.refrescar()


func encendida() -> bool:
	return Fisica.on("voz") and RedMundo.en_marcha()


# ---------------------------------------------------------------- buses y ajustes

func _crear_buses() -> void:
	_bus("Voces", &"Master")
	if _bus("VozTelefono", &"Voces"):
		# El auricular: ni graves ni agudos, y algo rota
		var i := AudioServer.get_bus_index("VozTelefono")
		var graves := AudioEffectHighPassFilter.new()
		graves.cutoff_hz = 420.0
		var agudos := AudioEffectLowPassFilter.new()
		agudos.cutoff_hz = 3000.0
		var rota := AudioEffectDistortion.new()
		rota.mode = AudioEffectDistortion.MODE_OVERDRIVE
		rota.drive = 0.15
		for e in [graves, agudos, rota]:
			AudioServer.add_bus_effect(i, e)


func _bus(nombre: String, hacia: StringName) -> bool:
	if AudioServer.get_bus_index(nombre) >= 0:
		return false
	var i := AudioServer.bus_count
	AudioServer.add_bus(i)
	AudioServer.set_bus_name(i, nombre)
	AudioServer.set_bus_send(i, hacia)
	return true


func aplicar_volumen() -> void:
	var i := AudioServer.get_bus_index("Voces")
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(Ajustes.volumen_voces, 0.0001)))
	AudioServer.set_bus_mute(i, Ajustes.volumen_voces <= 0.001)


## Options: encender o apagar el micrófono.
func poner_activa(si: bool) -> void:
	Ajustes.voz_activa = si
	if not si:
		_cerrar_entrada()
	if not Partida.es_prueba():
		preparar_motor(si)


## Godot solo puede usar el micrófono si al ARRANCAR estaba permitido, y en ese caso ya prepara el aparato aunque
## nadie hable. Por eso project.godot no lo permite, y el permiso se deja en un archivo que se lee al arrancar.
static func preparar_motor(si: bool, archivo := MOTOR) -> void:
	var cfg := ConfigFile.new()
	cfg.load(archivo)
	if bool(cfg.get_value("audio", "driver/enable_input", false)) == si:
		return
	cfg.set_value("audio", "driver/enable_input", si)
	cfg.save(archivo)


## ¿Arrancó el motor con el micrófono permitido?
static func motor_listo() -> bool:
	return bool(ProjectSettings.get_setting("audio/driver/enable_input", false))


func falta_reiniciar() -> bool:
	return Ajustes.voz_activa and not motor_listo() and sonido_prueba == null


func estado_texto() -> String:
	if not Ajustes.voz_activa:
		return "The microphone is off. You can still hear the others."
	if falta_reiniciar():
		return "Restart the game once to switch the microphone on."
	return "Ready: hold %s to talk in an online game." % tecla()


func tecla() -> String:
	return Controles.nombre_tecla(Controles.tecla_principal("hablar", Ajustes.teclas_propias))


# ---------------------------------------------------------------- silenciar

func silenciado(id: int) -> bool:
	return silenciados.has(id)


func silenciar(id: int, si: bool) -> void:
	if si:
		silenciados[id] = true
		if oidos.has(id):
			oidos[id].callar()
	else:
		silenciados.erase(id)


# ---------------------------------------------------------------- micrófono

func _abrir_entrada() -> bool:
	if _entrada:
		return true
	var sonido := sonido_prueba
	if sonido == null:
		# El de verdad: nunca en las pruebas, ni sin permiso
		if Partida.es_prueba() or not Ajustes.voz_activa or not motor_listo():
			return false
		sonido = AudioStreamMicrophone.new()
	if _bus("Microfono", &"Master"):
		AudioServer.set_bus_mute(AudioServer.get_bus_index("Microfono"), true)  # nadie se oye a sí mismo
	var i := AudioServer.get_bus_index("Microfono")
	_captura = AudioEffectCapture.new()
	_captura.buffer_length = 0.5
	AudioServer.add_bus_effect(i, _captura)
	_entrada = AudioStreamPlayer.new()
	_entrada.stream = sonido
	_entrada.bus = &"Microfono"
	add_child(_entrada)
	_entrada.play()
	return true


func _cerrar_entrada() -> void:
	if _entrada:
		_entrada.stop()
		_entrada.queue_free()
		_entrada = null
	var i := AudioServer.get_bus_index("Microfono")
	if i >= 0:
		while AudioServer.get_bus_effect_count(i) > 0:
			AudioServer.remove_bus_effect(i, 0)
	_captura = null
	_pendiente.clear()


func microfono_abierto() -> bool:
	return _entrada != null


func _quiere_hablar() -> bool:
	if hablar_prueba:
		return true
	var movil = Red.mundo.get("movil")
	if movil and movil.get("escribiendo"):
		return false
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return false
	return Input.is_action_pressed("hablar")


# ---------------------------------------------------------------- cada fotograma

func _process(delta: float) -> void:
	if not encendida():
		if _entrada or not oidos.is_empty() or indicador.visible:
			var antes := silenciados.duplicate()
			limpiar()
			if Red.activa():
				silenciados = antes  # (solo se apagó el interruptor: los silenciados se recuerdan)
		return
	if Ajustes.voz_activa:
		_abrir_entrada()
	elif _entrada:
		_cerrar_entrada()
	var quiere := _quiere_hablar()
	if quiere and not _tecla_antes and _entrada == null:
		Red.mundo.mostrar_mensaje("Restart the game once to use the microphone" if Ajustes.voz_activa
				else "Voice chat is off  ·  Options > Sound", 3.0)
	_tecla_antes = quiere
	_transmitir(quiere and _entrada != null)
	_escuchar(delta)
	_avisar_ruido(delta)
	_refrescar_indicador()


func _transmitir(si: bool) -> void:
	if _captura == null or not si:
		if _captura:
			_captura.clear_buffer()  # sin la tecla, lo que entra se tira
		transmitiendo = false
		_pendiente.clear()
		_sobra.clear()
		_resto = 0.0
		nivel = 0.0
		return
	if not transmitiendo:
		transmitiendo = true
		_captura.clear_buffer()
		return
	_pendiente.append_array(_a_16k(_captura.get_buffer(_captura.get_frames_available())))
	while _pendiente.size() >= Codec.TROZO:
		var trozo := _pendiente.slice(0, Codec.TROZO)
		_pendiente = _pendiente.slice(Codec.TROZO)
		nivel = Codec.nivel(trozo)
		_ruido_max = maxf(_ruido_max, lerpf(RUIDO_BAJO, RUIDO_FUERTE, clampf(nivel / 0.2, 0.0, 1.0)))
		_mandar(trozo)


## Del ritmo del ordenador (44.100 o 48.000) a 16.000: cada muestra es la media de las que le tocan.
func _a_16k(nuevos: PackedVector2Array) -> PackedFloat32Array:
	var fuera := PackedFloat32Array()
	var paso := AudioServer.get_mix_rate() / Codec.MUESTRAS_S
	_sobra.append_array(nuevos)
	var desde := _resto
	while desde + paso <= _sobra.size():
		var suma := 0.0
		var a := int(desde)
		var b := maxi(int(desde + paso), a + 1)
		for i in range(a, b):
			suma += _sobra[i].x + _sobra[i].y
		fuera.append(suma * 0.5 / (b - a))
		desde += paso
	_sobra = _sobra.slice(int(desde))  # lo que no llegó a una muestra espera al próximo fotograma
	_resto = desde - int(desde)
	return fuera


## A quién le toca este paquete: { id: banderas }
func destinos() -> Dictionary:
	var d := {}
	var yo: Vector3 = Red.mundo.jugador.global_position
	for id in Red.remotos:
		var r := RedMundo.remoto(id)
		if r and Red.jugadores.has(id) and r.global_position.distance_to(yo) < ALCANCE + 2.0:
			d[id] = Oido.CERCA
	var otro := en_llamada_con()
	if otro >= 0 and Red.jugadores.has(otro):
		d[otro] = int(d.get(otro, 0)) | Oido.LLAMADA
	return d


func _mandar(trozo: PackedFloat32Array) -> void:
	var p := _codec.codificar(trozo, _numero, 0)
	_numero += 1
	var para := destinos()
	for id in para:
		p[4] = para[id]
		_voz.rpc_id(id, p)
		bytes_enviados += p.size()
		paquetes_enviados += 1


## Con quién estoy hablando por teléfono (-1 = con nadie).
func en_llamada_con() -> int:
	var movil = Red.mundo.get("movil") if Red.mundo else null
	if movil == null or not (movil.get("llamada") is Dictionary) or movil.llamada.get("estado") != "hablando":
		return -1
	return int(movil.llamada["para"])


## La peor señal de los dos.
func rayas_llamada(id: int) -> int:
	var movil = Red.mundo.movil
	return mini(movil.rayas, movil._rayas_de(id))


## Lo que pone el celular mientras hablas.
func texto_llamada(id: int) -> String:
	if not Fisica.on("voz"):
		return "(voice is off)"
	if silenciado(id):
		return "You muted this survivor."
	if rayas_llamada(id) <= 1:
		return "Bad signal: it breaks up."
	if not Ajustes.voz_activa:
		return "Your mic is off (Options > Sound)."
	return "Hold %s to talk." % tecla()


@rpc("any_peer", "call_remote", "unreliable", CANAL)
func _voz(p: PackedByteArray) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not encendida() or silenciados.has(id) or not Red.jugadores.has(id):
		return
	if not Codec.vale(p) or not _con_cupo(id):
		rechazados += 1
		return
	if perdida_prueba > 0.0 and randf() < perdida_prueba:
		return
	var b := Codec.banderas(p) & (Oido.CERCA | Oido.LLAMADA)
	if en_llamada_con() != id:
		b &= Oido.CERCA  # por teléfono solo habla quien está en la llamada
	if RedMundo.remoto(id) == null:
		b &= Oido.LLAMADA
	if b == 0:
		return
	p[4] = b
	if not oidos.has(id):
		var o := Oido.new()
		o.name = "Oido%d" % id
		add_child(o)
		oidos[id] = o
	oidos[id].recibir(p)


func _con_cupo(id: int) -> bool:
	var ahora := Time.get_ticks_msec()
	var c: Array = _cupo.get(id, [PAQUETES_S, ahora])
	c[0] = minf(float(c[0]) + (ahora - int(c[1])) * 0.001 * PAQUETES_S, PAQUETES_S)
	c[1] = ahora
	_cupo[id] = c
	if c[0] < 1.0:
		return false
	c[0] -= 1.0
	return true


# ---------------------------------------------------------------- oír a los demás

func _escuchar(delta: float) -> void:
	_t_pared -= delta
	var mirar := _t_pared <= 0.0
	if mirar:
		_t_pared = 0.2
	var cabeza: Vector3 = Red.mundo.jugador.global_position + Vector3(0, 1.6, 0)
	var llamada := en_llamada_con()
	for id in oidos.keys():
		var o: Node = oidos[id]
		var r := RedMundo.remoto(id)
		if not Red.jugadores.has(id):
			_quitar_oido(id)
			continue
		if r:
			var suya := r.global_position + Vector3(0, 1.6, 0)
			o.cerca.global_position = suya
			if mirar and o.hablando:
				o.pared_meta = _tapado(cabeza, suya)
			o.acople = 0.0
			if llamada == id:
				o.acople = clampf(1.0 - cabeza.distance_to(suya) / ACOPLE_A, 0.0, 1.0)
		if llamada == id:
			o.rayas = rayas_llamada(id)
			if o.hablando and o.por_telefono:
				_ruido_max = maxf(_ruido_max, RUIDO_AURICULAR)
		elif o.por_telefono:
			o.telefono.stop()  # colgaron: lo que quedaba en la línea no suena
			o.por_telefono = false
		if llamada == id and o.hablando and not o.telefono.playing:
			o.telefono.play()
		o.avanzar(delta)


func _quitar_oido(id: int) -> void:
	oidos[id].queue_free()
	oidos.erase(id)


## Cuánto tapa lo que hay entre las dos cabezas. Tres líneas separadas: un tronco o un poste corta una y no tapa
## la voz; una pared las corta todas.
func _tapado(a: Vector3, b: Vector3) -> float:
	var lado := (b - a).cross(Vector3.UP)
	if lado.length() < 0.5:
		return 0.0
	lado = lado.normalized() * 0.7
	var cortadas := 0
	for k in [0.0, 1.0, -1.0]:
		if _corta(a + lado * k * 0.3, b + lado * k):
			cortadas += 1
	return [0.0, 0.0, 0.5, 1.0][cortadas]


func _corta(a: Vector3, b: Vector3) -> bool:
	var rayo := PhysicsRayQueryParameters3D.create(a, b, 1)
	var fuera: Array[RID] = [Red.mundo.jugador.get_rid()]
	for vez in 4:
		rayo.exclude = fuera
		var choque: Dictionary = Red.mundo.jugador.get_world_3d().direct_space_state.intersect_ray(rayo)
		if choque.is_empty():
			return false
		if not (choque.collider is CharacterBody3D):
			return true
		fuera.append(choque.rid)  # gente e infectados no tapan
	return false


# ---------------------------------------------------------------- los infectados también oyen

func _avisar_ruido(delta: float) -> void:
	_t_ruido -= delta
	if _ruido_max <= 0.0 or _t_ruido > 0.0:
		return
	_t_ruido = CADA_RUIDO
	if Red.es_anfitrion():
		_atraer(Red.mundo.jugador.global_position, _ruido_max)
	else:
		_ruido_voz.rpc_id(1, _ruido_max)
	_ruido_max = 0.0


@rpc("any_peer", "call_remote", "unreliable", CANAL)
func _ruido_voz(radio: float) -> void:
	var id := multiplayer.get_remote_sender_id()
	var ahora := Time.get_ticks_msec()
	if not Red.es_anfitrion() or not encendida() or not is_finite(radio) or ahora - int(_ruido_de.get(id, -9999)) < CADA_RUIDO * 700.0:
		return
	_ruido_de[id] = ahora
	var r := RedMundo.remoto(id)
	if r:
		_atraer(r.global_position, clampf(radio, 0.0, RUIDO_FUERTE))


func _atraer(p: Vector3, radio: float) -> void:
	var movil = Red.mundo.get("movil")
	if movil and movil.has_method("atraer"):
		movil.atraer(p, radio)


# ---------------------------------------------------------------- pantalla

func _refrescar_indicador() -> void:
	indicador.transmite = transmitiendo
	indicador.abierto = _entrada != null
	indicador.nivel = nivel
	if transmitiendo:
		var otro := en_llamada_con()
		indicador.destino = "on the phone" if otro >= 0 else "nearby survivors"
	indicador.hablan.clear()
	for id in oidos:
		var o: Node = oidos[id]
		if o.hablando and o.nivel > 0.004:
			indicador.hablan.append(String(Red.jugadores.get(id, {}).get("nombre", "Survivor")) + ("  (phone)" if o.por_telefono else ""))
	indicador.refrescar()
