extends Node
## SONIDO VIVO (lotes 8, 9 y 10 de MUNDO_VIVO.md): que el lugar se OIGA vivo y con tensión, en estéreo de verdad.
## Está siempre cargado (autoload "SonidoVivo", ver project.godot). Cuando empieza una partida cuelga del mundo
## un nodo "SonidoVivo" con las partes (fauna, ambiente...), que se borran solas al salir de la partida.
##
## Lo que hay aquí:
##   - Interruptores para el menú de desarrollo (F2), uno por mejora. Apagado = como antes.
##   - Los "oídos" (AudioListener3D) en la cabeza de Guido, mirando hacia donde mira la cámara: así lo que
##     está a la izquierda de Guido en pantalla suena por el oído izquierdo (antes los oídos eran la cámara,
##     que en la vista de arriba está lejos y alto).
##   - Buses de sonido (como canales de una mesa de mezclas): Ambiente, Bichos, Zombis, Pasos, Cuerpo, Tension.
##     Cada uno con su volumen, y los de cosas con posición con un eco que cambia según el lugar.
##   - El banco de sonidos: carga una vez lo que hay en assets/audio/mundo/<grupo>/ (lo arma
##     tools/mundo_vivo/sonido/armar.py) y elige una variante al azar ("pajaros/canto" → canto_1..canto_8).
##   - emitir(): un sonido suelto en un punto del mundo, con variación de tono y volumen, y apagado si hay
##     una pared en medio (filtro de pared).
##   - "calma": 1 = tranquilo, 0 = hay infectados en alerta cerca. Los bichos y pájaros se callan con ella.

signal cambiada(clave: String, valor: bool)

const CARPETA := "res://assets/audio/mundo/"
const ESCENA_MUNDO := "res://escenas/mundo_3d.tscn"
const BUSES := ["Ambiente", "Bichos", "Zombis", "Pasos", "Suspenso", "Cuerpo", "Tension", "Musica", "Pisadas", "Armas"]
const BUSES_CON_ECO := ["Bichos", "Zombis", "Pasos", "Suspenso"]
const SE_AGACHAN := ["Ambiente", "Bichos", "Suspenso", "Musica"]  # bajan un instante tras un tiro fuerte
const PANEO := 1.6  # cuánto se separa izquierda y derecha (Godot trae 1 × 0,5: se oía casi en el medio)
const VOCES := 28  # reproductores para sonidos sueltos (se reciclan)
const PARTES := {"Ambiente": "res://scripts/audio/ambiente_vivo.gd", "Fauna": "res://scripts/audio/fauna.gd",
		"Suspenso": "res://scripts/audio/suspenso.gd", "Cuerpo": "res://scripts/audio/cuerpo_guido.gd",
		"Tension": "res://scripts/audio/director_tension.gd",
		"Entorno": "res://scripts/audio/entorno_vivo.gd", "SustoLinterna": "res://scripts/audio/susto_linterna.gd",
		"Pisadas": "res://scripts/audio/pasos_vivos.gd",
		"Armas": "res://scripts/audio/armas_vivas.gd"}
const Nevada := preload("res://scripts/3d/invierno/nevada.gd")
const Reales := preload("res://scripts/audio/zombis_reales.gd")
const VOZ_INFECTADO := preload("res://scripts/audio/voz_infectado.gd")
const ESTADOS_ALERTA := ["investigar", "perseguir", "atacar", "romper", "horda"]

const NOMBRES := {
	"oidos": "Ears on Guido (stereo from his head, not the camera)",
	"fauna": "Animals: birds (flee when you come close), crows, owl, crickets, cicadas, frogs, far dog",
	"mosquitos": "Mosquito and fly circling your head, ear to ear",
	"ambiente": "Ambience by zone, hour and weather (forest, field, night, rain, wind, indoors)",
	"eco": "Echo by place and muffled sound behind walls",
	"fauna_calla": "Animals go quiet when infected are alert nearby",
	"voces_zombi": "Infected voices by state (idle, wander, alert, spotted you, chase, attack, eat, hurt, die)",
	"suspenso": "Suspense noises (twig, leaves, can, bottle, glass, door, sheet metal, wood, drip, radio)",
	"cuerpo": "Guido's body: breathing, panting, heartbeat",
	"pasos_suelo": "Footsteps by ground (grass, dirt, gravel, sand, stone, wood, mud, water)",
	"tension": "Tension director: layers, silences, false scares, relief",
	"prioridad": "Danger lowers ambience, animals, small noises and music",
	"respira": "Nature comes and goes (sounds a while, rests a while) instead of a constant jungle",
	"entorno": "Things around you: gusts in trees, creaking signs, shutters, fish, far sounds",
	"presencia": "Suspense noises come from a real infected nearby; softer ones if nobody is around",
	"lluvia_lugar": "Rain by surface (leaves, street, car roof, gutters)",
	"manos_auto": "Infected hands on your car (sheet metal, glass, scratches)",
	"susto_linterna": "Jump scare when your flashlight finds an infected up close at night",
	"pasos_nuevos": "Quiet footsteps from real recordings, one set per ground",
	"zombis_reales": "Nothing that sounds like an infected unless a living one is really close",
	"spare_change": "Nearby infected moan \"Spare change?\" with a rotten throat (off: only the old phrases)",
	"tiros_vivos": "New gun sounds: layered shots, echo by place, distance, mechanics, casings, impacts",
}

var activas := {"oidos": true, "fauna": true, "mosquitos": true, "ambiente": true, "eco": true, "fauna_calla": true,
		"voces_zombi": true, "suspenso": true, "cuerpo": true, "pasos_suelo": true,
		"tension": true, "prioridad": true, "respira": true, "entorno": true, "presencia": true,
		"lluvia_lugar": true, "manos_auto": true, "susto_linterna": true, "pasos_nuevos": true, "zombis_reales": true,
		"tiros_vivos": true, "spare_change": true}

## 1 = tranquilo; baja a 0 cuando hay infectados en alerta cerca (lo calcula _medir_peligro)
var calma := 1.0
## Infectados en alerta cerca, de 0 a 1 (sin suavizar: para reacciones rápidas, como pájaros que salen volando)
var alerta_cerca := 0.0
## El infectado vivo más cercano y su distancia (para el director de tensión)
var distancia_infectado := INF
## Cuánto te están persiguiendo (0 a 1): infectados persiguiendo o atacando cerca
var persecucion := 0.0
## Miedo de 0 a 1 que da el director de tensión (-1 si está apagado): lo usa el cuerpo de Guido
var miedo := -1.0
## Dónde está Guido ahora ("bosque", "barrio", "interior"...): se mide 5 veces por segundo
var lugar_guido := "pradera"

var mundo: Node = null  # la partida (mundo_3d.gd) mientras se juega
var raiz: Node3D = null  # nodo colgado del mundo con todas las partes
var oidos: AudioListener3D

var _banco := {}  # "grupo/nombre" → Array[AudioStream]
var _archivos := {}  # "grupo" → PackedStringArray con los archivos de esa carpeta
var _voces: Array[AudioStreamPlayer3D] = []
var _siguiente_voz := 0
var _espera_peligro := 0.0
var _espera_vigilar := 0.0
var _espera_oidos := 0.0
var _agachos: Array[AudioEffectAmplify] = []


var _por_leer: PackedStringArray = []  # sonidos por leer del disco, uno por fotograma desde el menú
var _leidos: Array[AudioStream] = []   # (guardados: si nadie los tiene, se olvidan)


## Sin esto, el primer gemido o la primera pisada leía sus veinte variantes de golpe: 13-20 ms de tirón.
func _apuntar_lectura() -> void:
	for carpeta: String in [CARPETA + "zombi/", CARPETA + "pisadas/", CARPETA + "armas/", CARPETA + "animales/", CARPETA + "entorno/", CARPETA + "ambiente/",
			CARPETA + "suspenso/", CARPETA + "tension/", CARPETA + "casas/", CARPETA + "cuerpo/", CARPETA + "equipo/", CARPETA + "pasos/",
			CARPETA + "pajaros/", CARPETA + "bichos/", CARPETA + "invierno/", CARPETA + "bici/", CARPETA + "hogar/", CARPETA + "techos/",
			CARPETA + "pueblos/", CARPETA + "vicios/", CARPETA + "mar/", CARPETA + "planta/", CARPETA + "campana/", "res://assets/audio/limosna/",
			"res://assets/audio/limosna_ataque/"]:
		var hay := ResourceLoader.list_directory(carpeta)
		if carpeta.begins_with(CARPETA):  # (listar la carpeta en plena partida eran 10 ms)
			_archivos[carpeta.trim_prefix(CARPETA).trim_suffix("/")] = hay
		for archivo in hay:
			if archivo.get_extension() in ["wav", "ogg"]:
				_por_leer.append(carpeta + archivo)
	_por_leer.reverse()  # (se sacan del final)
	for ruta in _por_leer:
		if not ruta.begins_with(CARPETA + "zombi/"):
			_tras_voces += 1


func todo_leido() -> bool:
	return _por_leer.is_empty() and _leyendo.is_empty() or not Ajustes.con_ahorro("sonido_en_hilo")


var _tras_voces := 0  # cuántos quedan por leer cuando las voces de los infectados ya están pedidas

## ¿Están ya leídas las voces de los infectados? (31/12) Si no, el primer gruñido las leía de golpe: 30-40 ms.
func voces_leidas() -> bool:
	if _por_leer.is_empty() or not Ajustes.con_ahorro("sonido_en_hilo"):
		return true
	if _por_leer.size() > _tras_voces:
		return false
	for ruta in _leyendo:
		if ruta.contains("/zombi/"):
			return false
	return true


var _leyendo: PackedStringArray = []  # los que están leyendo otros hilos ("sonido_en_hilo")
const LEE_JUNTOS := 48

func _leer_uno() -> void:
	var ultimo := _por_leer.size() - 1
	if Ajustes.con_ahorro("sonido_en_hilo") or not _leyendo.is_empty():
		for i in range(_leyendo.size() - 1, -1, -1):
			if ResourceLoader.load_threaded_get_status(_leyendo[i]) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				_leidos.append(ResourceLoader.load_threaded_get(_leyendo[i]) as AudioStream)
				_leyendo.remove_at(i)
		while _leyendo.size() < LEE_JUNTOS and not _por_leer.is_empty():
			var ruta := _por_leer[_por_leer.size() - 1]
			_por_leer.resize(_por_leer.size() - 1)
			if ResourceLoader.load_threaded_request(ruta) == OK:
				_leyendo.append(ruta)
		return
	_leidos.append(load(_por_leer[ultimo]) as AudioStream)
	_por_leer.resize(ultimo)


func _ready() -> void:
	_apuntar_lectura()
	process_mode = Node.PROCESS_MODE_ALWAYS
	_crear_buses()
	reponer_musica()  # el volumen de música de Options
	# La música va por su propio bus, así el director de tensión la puede bajar con peligro
	for c in get_node("/root/Musica").get_children():
		if c is AudioStreamPlayer:
			c.bus = &"Musica"
	if OS.get_environment("POCALIPTO_MUNDO_VIEJO") != "":
		poner_todas(false)
	oidos = AudioListener3D.new()
	oidos.name = "OidosDeGuido"
	add_child(oidos)


func _process(delta: float) -> void:
	if not _por_leer.is_empty() or not _leyendo.is_empty():
		_leer_uno()
	var justo: bool = Ajustes.con_ahorro("guiones_justos")
	_espera_vigilar -= delta
	if not justo or _espera_vigilar <= 0.0 or not is_instance_valid(raiz) or not is_instance_valid(mundo) or get_tree().current_scene != mundo:
		_espera_vigilar = 0.25
		_vigilar_partida()
	if raiz == null:
		return
	_espera_oidos -= delta
	if not justo or _espera_oidos <= 0.0:
		_espera_oidos = 0.1 if Ajustes.muy_baja else 0.03
		_mover_oidos()
	if get_tree().paused:
		return
	_espera_peligro -= delta
	if _espera_peligro <= 0.0:
		_espera_peligro = 0.2
		_medir_peligro()
		lugar_guido = lugar(mundo.jugador.global_position)
	var objetivo := 1.0 - alerta_cerca if on("fauna_calla") else 1.0
	# Callarse es rápido (unos 2 s); volver a sonar, lento (unos 10 s): los bichos tardan en fiarse
	calma = move_toward(calma, objetivo, delta * (0.5 if objetivo < calma else 0.1))


# ---------------------------------------------------------------------------------------------- interruptores

func on(clave: String) -> bool:
	return activas.get(clave, false)


func poner(clave: String, valor: bool) -> void:
	if activas.get(clave) == valor:
		return
	activas[clave] = valor
	cambiada.emit(clave, valor)


func alternar(clave: String) -> bool:
	poner(clave, not on(clave))
	return on(clave)


func todas_encendidas() -> bool:
	for c in activas:
		if not activas[c]:
			return false
	return true


func poner_todas(valor: bool) -> void:
	for c in activas.keys():
		poner(c, valor)


func alternar_todas() -> bool:
	var nuevo := not todas_encendidas()
	poner_todas(nuevo)
	return nuevo


# ---------------------------------------------------------------------------------------------- partida

## Cuando empieza una partida, le cuelga las partes del sonido vivo; cuando termina, se olvida de ella.
func _vigilar_partida() -> void:
	var escena := get_tree().current_scene
	var es_mundo := escena != null and escena.scene_file_path == ESCENA_MUNDO and escena.get("jugador") != null
	if raiz != null and (not is_instance_valid(raiz) or not es_mundo or escena != mundo):
		raiz = null
		mundo = null
		_voces.clear()
		oidos.clear_current()
	if raiz != null or not es_mundo or not escena.is_node_ready():
		return
	mundo = escena
	raiz = Node3D.new()
	raiz.name = "SonidoVivo"
	mundo.add_child(raiz)
	for i in VOCES:
		var v := AudioStreamPlayer3D.new()
		v.max_polyphony = 1
		v.panning_strength = PANEO
		raiz.add_child(v)
		_voces.append(v)
	for parte in PARTES:
		var n := Node3D.new()
		n.name = parte
		n.set_script(load(PARTES[parte]))
		raiz.add_child(n)


## Una de las partes ("Fauna", "Ambiente"...) de la partida en curso, o null.
func parte(nombre: String) -> Node:
	return raiz.get_node_or_null(nombre) if raiz != null else null


## Pone los oídos en la cabeza de Guido, mirando hacia donde mira la cámara (sin inclinarse).
func _mover_oidos() -> void:
	var camara: Camera3D = mundo.get("camara")
	var jugador: Node3D = mundo.get("jugador")
	if not on("oidos") or camara == null or jugador == null:
		if oidos.is_current():
			oidos.clear_current()
		return
	var giro := camara.global_rotation.y
	oidos.global_transform = Transform3D(Basis(Vector3.UP, giro), cabeza())
	if not oidos.is_current():
		oidos.make_current()


## Dónde están los oídos (la cabeza de Guido, o la cámara si los oídos nuevos están apagados).
func cabeza() -> Vector3:
	if mundo == null:
		return Vector3.ZERO
	if not on("oidos"):
		return mundo.camara.global_position
	return mundo.jugador.global_position + Vector3(0, 1.55, 0)


## Hacia dónde queda la derecha de los oídos (para poner bichos a un lado u otro de la cabeza).
func base_oidos() -> Basis:
	if mundo == null:
		return Basis()
	return Basis(Vector3.UP, mundo.camara.global_rotation.y)


## Mide cuántos infectados en alerta hay cerca (los bichos se callan) y el más cercano.
func _medir_peligro() -> void:
	var yo := cabeza()
	var suma := 0.0
	var caza := 0.0
	var mas_cerca := INF
	for z in get_tree().get_nodes_in_group("enemigos"):
		if not z.has_node("VozInfectado"):  # cada infectado lleva su voz (aunque esté apagada)
			var voz := Node3D.new()
			voz.name = "VozInfectado"
			voz.set_script(VOZ_INFECTADO)
			z.add_child(voz)
		var d: float = (z.global_position - yo).length()
		if on("zombis_reales"):  # ni los muertos, ni los de otro piso o bajo tierra, ni los que están lejos
			if not Reales.vivo(z) or d > Reales.CAZANDO * (Reales.CON_PARED if Reales.otro_piso(z.global_position) else 1.0):
				continue
		mas_cerca = minf(mas_cerca, d)
		var estado = z.get("estado")
		if d < 35.0 and estado in ESTADOS_ALERTA:
			suma += 1.0 - smoothstep(8.0, 35.0, d)
		if estado in ["perseguir", "atacar", "romper"]:
			caza = maxf(caza, 1.0 - smoothstep(3.0, 25.0, d))
	alerta_cerca = clampf(suma, 0.0, 1.0)
	persecucion = caza
	distancia_infectado = mas_cerca


# ---------------------------------------------------------------------------------------------- buses y eco

func _crear_buses() -> void:
	for nombre in BUSES:
		if AudioServer.get_bus_index(nombre) >= 0:
			continue
		var i := AudioServer.bus_count
		AudioServer.add_bus(i)
		AudioServer.set_bus_name(i, nombre)
		AudioServer.set_bus_send(i, &"Master")
		if nombre in BUSES_CON_ECO:
			var eco := AudioEffectReverb.new()
			eco.room_size = 0.3
			eco.damping = 0.6
			eco.wet = 0.0
			eco.dry = 1.0
			eco.spread = 1.0
			AudioServer.add_bus_effect(i, eco)
		if nombre == "Ambiente":
			var tapado := AudioEffectLowPassFilter.new()  # dentro de casa, lo de fuera se oye apagado
			tapado.cutoff_hz = 20000.0
			AudioServer.add_bus_effect(i, tapado)
		if nombre == "Armas":  # empuja los tiros un poco y no los deja saturar
			var tope := AudioEffectHardLimiter.new()
			tope.pre_gain_db = 2.0
			tope.ceiling_db = -1.0
			AudioServer.add_bus_effect(i, tope)
		if nombre in SE_AGACHAN:  # siempre el último efecto: los otros se buscan por su número
			var agacho := AudioEffectAmplify.new()
			AudioServer.add_bus_effect(i, agacho)
			_agachos.append(agacho)


## Baja estos dB lo que no es peligro (ambiente, bichos, música...). Va aparte del volumen de cada bus, que lo
## maneja el director de tensión.
func agachar(db: float) -> void:
	for a in _agachos:
		a.volume_db = -db


## Ajusta el eco de los buses con posición: tamaño del lugar, cuánto rebota y cuánto eco se oye.
func poner_eco(tamano: float, apagado: float, cantidad: float, retardo_ms: float) -> void:
	for nombre in BUSES_CON_ECO:
		var eco := AudioServer.get_bus_effect(AudioServer.get_bus_index(nombre), 0) as AudioEffectReverb
		eco.room_size = tamano
		eco.damping = apagado
		eco.wet = cantidad
		eco.predelay_msec = retardo_ms


## Lo de fuera tapado (dentro de casa): 0 = nada, 1 = muy apagado.
func poner_tapado_ambiente(cuanto: float) -> void:
	var f := AudioServer.get_bus_effect(AudioServer.get_bus_index("Ambiente"), 0) as AudioEffectLowPassFilter
	f.cutoff_hz = lerpf(20000.0, 700.0, cuanto)


func volumen_bus(nombre: String, lineal: float) -> void:
	if nombre == "Musica":
		# La música: lo que pide el director de tensión POR el volumen de música de Options
		_musica_tension = lineal
		lineal *= Ajustes.volumen_musica
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(nombre), linear_to_db(maxf(lineal, 0.0001)))


var _musica_tension := 1.0  # cuánto baja la música el director de tensión (1 = nada)


## Vuelve a poner el volumen de la música (al moverlo en Options).
func reponer_musica() -> void:
	if AudioServer.get_bus_index("Musica") >= 0:
		volumen_bus("Musica", _musica_tension)


# ---------------------------------------------------------------------------------------------- banco

## Todas las variantes de un sonido: "pajaros/canto" → [canto_1, canto_2...]; "ambiente/viento" → [viento].
func variantes(nombre: String) -> Array:
	if _banco.has(nombre):
		return _banco[nombre]
	var grupo := nombre.get_slice("/", 0)
	var base := nombre.get_slice("/", 1)
	if not _archivos.has(grupo):
		_archivos[grupo] = ResourceLoader.list_directory(CARPETA + grupo) if DirAccess.dir_exists_absolute(CARPETA + grupo) else PackedStringArray()
	var lista: Array = []
	for archivo: String in _archivos[grupo]:
		var sin_ext := archivo.get_basename()
		if not archivo.get_extension() in ["wav", "ogg"]:
			continue
		if sin_ext == base or (sin_ext.begins_with(base + "_") and sin_ext.substr(base.length() + 1).is_valid_int()):
			lista.append(load(CARPETA + grupo + "/" + archivo))
	_banco[nombre] = lista
	return lista


## Una variante al azar (null si no hay).
func uno(nombre: String) -> AudioStream:
	var v := variantes(nombre)
	if on("zombis_reales"):
		v = Reales.buenas(nombre, v)
	return v.pick_random() if not v.is_empty() else null


## Copia de un sonido preparada para repetirse sin fin.
func en_bucle(s: AudioStream) -> AudioStream:
	if s is AudioStreamWAV:
		var w: AudioStreamWAV = s.duplicate()
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = w.data.size() / (2 * (2 if w.stereo else 1))
		w.resource_name = s.resource_path.get_file().get_basename()
		return w
	if s is AudioStreamOggVorbis:
		var o: AudioStreamOggVorbis = s.duplicate()
		o.loop = true
		o.resource_name = s.resource_path.get_file().get_basename()
		return o
	return s


# ---------------------------------------------------------------------------------------------- emisores

## Un sonido suelto en un punto del mundo. volumen en dB (0 = tal cual), alcance en metros.
## Varía solo un poco el tono y el volumen para que no suene dos veces igual.
func emitir(nombre: String, punto: Vector3, bus: StringName, volumen_db := 0.0, tono := 1.0, alcance := 40.0) -> AudioStreamPlayer3D:
	if raiz == null or _voces.is_empty():
		return null
	if on("zombis_reales") and not Reales.deja(nombre, punto):
		return null
	var s := uno(nombre)
	if s == null:
		return null
	var voz: AudioStreamPlayer3D = null
	for i in _voces.size():  # una libre; si no hay, la más vieja
		var v := _voces[(_siguiente_voz + i) % _voces.size()]
		if not v.playing:
			voz = v
			break
	if voz == null:
		voz = _voces[_siguiente_voz % _voces.size()]
	_siguiente_voz = (_voces.find(voz) + 1) % _voces.size()
	voz.stream = s
	voz.bus = bus
	voz.global_position = punto
	voz.unit_size = alcance / 8.0
	voz.max_distance = alcance * 1.5
	voz.pitch_scale = clampf(tono * randf_range(0.93, 1.07), 0.3, 3.0)
	voz.volume_db = volumen_db + randf_range(-2.0, 1.0)
	tapar_si_pared(voz, volumen_db)
	voz.play()
	return voz


## Un emisor que se queda sonando (bichos, voces): se crea colgado de `padre` y se maneja desde fuera.
func crear_emisor(padre: Node, bus: StringName, alcance := 20.0) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.bus = bus
	p.panning_strength = PANEO
	p.unit_size = alcance / 8.0
	p.max_distance = alcance * 1.5
	padre.add_child(p)
	return p


## Filtro de pared: si entre los oídos y el sonido hay una pared (o una puerta cerrada), se oye apagado y más bajo.
func tapar_si_pared(p: AudioStreamPlayer3D, volumen_db: float) -> bool:
	var tapado := pared_en_medio(p)
	p.volume_db = volumen_db - (TAPADO_DB if tapado else 0.0)
	return tapado


const TAPADO_DB := 7.0  # cuánto más bajo se oye algo detrás de una pared


## ¿Hay una pared entre los oídos y este emisor? Si la hay, le pone el filtro de "apagado" (sin tocar el volumen).
func pared_en_medio(p: AudioStreamPlayer3D) -> bool:
	var tapado := false
	if on("eco") and mundo != null and p.is_inside_tree():
		var rayo := PhysicsRayQueryParameters3D.create(cabeza(), p.global_position + Vector3(0, 0.3, 0))
		rayo.collision_mask = 1
		rayo.exclude = [mundo.jugador.get_rid()]
		var golpe := p.get_world_3d().direct_space_state.intersect_ray(rayo)
		tapado = not golpe.is_empty() and (golpe.position - p.global_position).length() > 0.6
	p.attenuation_filter_cutoff_hz = 900.0 if tapado else 5000.0
	p.attenuation_filter_db = -30.0 if tapado else -24.0
	return tapado


# ---------------------------------------------------------------------------------------------- lugar

## Cómo es el sitio en un punto: "interior", "barrio", "bosque", "pradera", "campo", "secarral" o "lago".
func lugar(p: Vector3) -> String:
	if mundo == null:
		return "pradera"
	if bajo_techo(p):
		return "interior"
	var mg: Node = mundo.get("mundo_grande")
	if mg == null:
		return "barrio"
	if mg.barrio.has_point(Vector2(p.x, p.z)):
		return "barrio"
	return mg.bioma(p.x, p.z)


## ¿Hay un techo encima de este punto?
func bajo_techo(p: Vector3) -> bool:
	var c := Vector2i(floori(p.x), floori(p.z))
	for techo in get_tree().get_nodes_in_group("techos"):
		if techo.cubre(c):
			return true
	return p.y < -1.0  # el búnker está bajo tierra


## Luz del día de 0 (noche) a 1 (día). Sin reloj, de día.
func luz() -> float:
	return mundo.reloj.luz_del_dia() if mundo != null and mundo.get("reloj") != null else 1.0


func hora() -> float:
	return mundo.reloj.hora() if mundo != null and mundo.get("reloj") != null else 12.0


## Cuánta lluvia hay (0 a 1).
func lluvia() -> float:
	return mundo.clima.valor("lluvia") if mundo != null and mundo.get("clima") != null else 0.0


# ---------------------------------------------------------------------------------------------- pasos

## Qué se pisa en un punto: "pasto", "tierra", "grava", "arena", "piedra", "madera", "barro" o "agua".
func suelo(p: Vector3) -> String:
	if mundo == null:
		return "piedra"
	if p.y < -1.0:
		return "piedra"  # el búnker
	if bajo_techo(p):
		return "madera"
	if Nevada.en(p) > 0.35:
		return "nieve"
	var mg: Node = mundo.get("mundo_grande")
	if mg == null:
		return "piedra"
	if mg.costa and mg.costa.tablero(p.x, p.z) > -100.0 and p.y > 0.3:
		return "madera" if mg.costa.sobre_madera(p.x, p.z) else "piedra"
	if mg.en_carretera(p.x, p.z, 0.3):
		return "piedra"
	var lluvia_ahora := lluvia()
	if mg.barrio.has_point(Vector2(p.x, p.z)):
		return "piedra" if mg.en_carretera(p.x, p.z, 2.5) else ("barro" if lluvia_ahora > 0.5 else "pasto")
	if mg.bioma(p.x, p.z) == "lago" and MundoVivo.altura(p) < 0.15:
		return "agua"
	if MundoVivo.relieve == null or not MundoVivo.relieve.has_method("mezcla"):
		return "pasto"
	# [pasto seco, tierra, bosque, arena, secarral, grava, humedad]
	var m: PackedFloat32Array = MundoVivo.relieve.mezcla(p.x, p.z)
	var mejor := "pasto"
	var cuanto := 0.45
	for par in [[1, "tierra"], [3, "arena"], [4, "tierra"], [5, "grava"], [2, "tierra"]]:
		if m[par[0]] > cuanto:
			cuanto = m[par[0]]
			mejor = par[1]
	if lluvia_ahora > 0.4 and mejor in ["tierra", "pasto"] and (m[6] > 0.5 or lluvia_ahora > 0.8):
		return "barro"
	return mejor


## Un paso en un punto, con el sonido del suelo que se pisa. volumen 0..1 (como el de antes).
func paso(p: Vector3, volumen: float, tono := 1.0, bus := &"Pasos") -> void:
	var tipo := suelo(p)
	if on("pasos_nuevos"):
		if volumen < 0.6:  # (los fuertes no son pisadas: cavar, revolcarse...)
			parte("Pisadas").pisar(p, volumen, bus == &"Zombis")
			return
		if tipo == "nieve":
			tipo = "tierra"  # la nieve vieja (sintética) ya no se usa
	emitir("pasos/" + tipo, p + Vector3(0, 0.05, 0), bus, linear_to_db(clampf(volumen * 1.2, 0.01, 1.5)), tono * randf_range(0.94, 1.06), 20.0)


# ---------------------------------------------------------------------------------------------- armas

# Todas devuelven true si el sonido nuevo se encargó, o false si hay que tocar el de antes (interruptor
# "tiros_vivos" apagado, sin partida, o un arma sin sonidos nuevos). Los sonidos: datos/armas_sonido.gd.

func _armas() -> Node:
	return parte("Armas") if on("tiros_vivos") else null


## Un tiro con su cola. propio = lo dispara Guido (si no, se oye desde `boca`, con distancia y retraso).
func arma_tiro(clave: String, boca: Vector3, propio := true) -> bool:
	var a := _armas()
	return a != null and ArmasSonido.ARMAS.has(clave) and (not Fisica.on("sonido") or a.tiro(clave, boca, propio))


## La mecánica: sacar, meter, bala, peine, empuja, toque, corredera, cerrojo, abre, cierra, destraba, vacio, atasco,
## equipar, guardar, agarra, apuntar, selector.
func arma_evento(clave: String, evento: String, punto: Vector3, db := 0.0) -> bool:
	var a := _armas()
	return a != null and ArmasSonido.ARMAS.has(clave) and (not Fisica.on("sonido") or a.evento(clave, evento, punto, db))


## La vaina toca el suelo. El sonido ya trae todos los botes: solo suena en el primero (rebote 0).
## en: "piedra", "madera", "tierra" o "metal" si ya se sabe (el techo de un auto); si no, se mira el suelo.
func arma_vaina(clave: String, punto: Vector3, rebote := 0, en := "") -> bool:
	var a := _armas()
	if a == null or not ArmasSonido.ARMAS.has(clave):
		return false
	return rebote > 0 or not Fisica.on("sonido") or a.vaina(clave, punto, en if en != "" else suelo(punto))


## La bala pega. material: los de ArmasSonido.MATERIALES, los de EfectosFisica.material_de, o "suelo" (se mira cuál es).
func arma_impacto(material: String, punto: Vector3) -> bool:
	var a := _armas()
	if a == null:
		return false
	if Fisica.on("sonido"):
		a.impacto(suelo(punto) if material == "suelo" else material, punto)
	return true


## Marca de acierto para quien dispara. zona: "cabeza", "cuerpo" o "piernas".
func arma_acierto(zona: String) -> bool:
	var a := _armas()
	if a == null:
		return false
	if Fisica.on("sonido"):
		a.acierto(zona)
	return true


## La bala de otro pasa cerca de la cabeza (si pasa a menos de 4 m, se oye).
func arma_bala_pasa(clave: String, desde: Vector3, hasta: Vector3) -> bool:
	var a := _armas()
	if a == null:
		return false
	if Fisica.on("sonido"):
		a.bala_pasa(clave, desde, hasta)
	return true
