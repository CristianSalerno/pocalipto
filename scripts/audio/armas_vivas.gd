extends Node3D
## TIROS VIVOS: toca los sonidos nuevos de las armas (datos/armas_sonido.gd). No crea nada al disparar: todas las
## voces nacen al empezar la partida y se reciclan.
##   - Tiro propio: seco (en el centro) + cola estéreo del lugar (campo, calle o interior). En ráfaga, la cola
##     anterior se apaga enseguida y solo la última queda entera.
##   - Tiro de otro: en su sitio, con el retraso del sonido, y cada vez más "lejano" con los metros.
##   - Tras un tiro fuerte, el ambiente y la música se agachan un instante (los infectados no: hay que oírlos).
##   - Todo sale por el bus "Armas", con un limitador para que una ráfaga no sature.
## Se usa desde SonidoVivo.arma_*(): ahí está el interruptor "tiros_vivos".

const BUS := &"Armas"
const DE_CERCA := 2.5         # hasta aquí una mecánica es "en mis manos": suena al centro, sin posición
const COLA_VIEJA := 0.25      # segundos que tarda en irse la cola del tiro anterior
const REPETIDO := 0.15        # el mismo sonido de mecánica dos veces seguidas en este tiempo: solo uno
const AGUANTE := 0.15         # el ambiente se queda agachado esto…
const VUELTA := 9.0           # …y vuelve a este ritmo (dB por segundo)
# Metros a los que cada cosa se oye a volumen completo (después baja con la distancia)
const TAMANO := {"tiro": 12.0, "lejos": 45.0, "mecanica": 2.0, "vaina": 2.2, "impacto": 7.0, "bala": 6.0}
# Quién le puede quitar la voz a quién cuando están todas ocupadas
const PRIORIDAD := {"tiro": 4, "lejos": 3, "bala": 3, "impacto": 2, "mecanica": 1, "vaina": 0}

var _secos: Array[AudioStreamPlayer] = []
var _colas: Array[AudioStreamPlayer] = []
var _manos: Array[AudioStreamPlayer] = []
var _marca: AudioStreamPlayer
var _puntos: Array[AudioStreamPlayer3D] = []
var _turno := {}         # reserva → cuál toca
var _yendose := {}       # colas que se están apagando: voz → dB por segundo
var _prioridades := {}   # voz 3D → prioridad de lo que toca
var _cola_espera: Array[Dictionary] = []  # sonidos que vienen en camino (por la distancia)
var _ultima := {}        # nombre → últimas variantes usadas
var _hace := {}          # nombre de mecánica → cuándo sonó
var _por_cargar: Array[String] = []
var _agacho := 0.0       # dB que está bajado el ambiente
var _aguante := 0.0
var _calle := 0          # direcciones con techo cerca (de 8): 2 o más = hay fachadas donde rebotar
var _mira_calle := 0
var _cuenta_calle := 0
var _espera_calle := 0.0


func _ready() -> void:
	for i in 5:
		_secos.append(_voz_centro())
	for i in 6:
		_colas.append(_voz_centro())
	for i in 5:
		_manos.append(_voz_centro())
	_marca = _voz_centro()
	for i in 20:
		var v := AudioStreamPlayer3D.new()
		v.bus = BUS
		v.max_polyphony = 1
		v.max_db = 0.0
		v.panning_strength = 1.2
		add_child(v)
		_puntos.append(v)
	_por_cargar = ArmasSonido.todos()


func _exit_tree() -> void:
	SonidoVivo.agachar(0.0)


func _voz_centro() -> AudioStreamPlayer:
	var v := AudioStreamPlayer.new()
	v.bus = BUS
	add_child(v)
	return v


func _process(delta: float) -> void:
	if not _por_cargar.is_empty() and SonidoVivo.todo_leido():  # uno por fotograma, para que no se note
		SonidoVivo.variantes("armas/" + _por_cargar.pop_front())
	for v: AudioStreamPlayer in _yendose.keys():
		v.volume_db -= _yendose[v] * delta
		if v.volume_db < -50.0 or not v.playing:
			v.stop()
			_yendose.erase(v)
	for i in range(_cola_espera.size() - 1, -1, -1):
		var s := _cola_espera[i]
		s.falta -= delta
		if s.falta <= 0.0:
			_cola_espera.remove_at(i)
			_en_punto(s.nombre, s.punto, s.db, s.clase)
	if _agacho > 0.0:
		_aguante -= delta
		if _aguante <= 0.0:
			_agacho = maxf(0.0, _agacho - VUELTA * delta)
		SonidoVivo.agachar(_agacho)
	_mirar_calle(delta)


# ---------------------------------------------------------------------------------------------- lo que se pide

func tiro(clave: String, boca: Vector3, propio: bool) -> bool:
	var d := 0.0 if propio else boca.distance_to(SonidoVivo.cabeza())
	var aqui := entorno()
	var alli := aqui
	if not propio and d > 6.0:
		alli = ArmasSonido.cola(SonidoVivo.lugar(boca))
		if alli == "interior" and aqui != "interior":
			alli = aqui  # tira desde dentro de una casa: desde fuera no se oye el cuarto, se oye el eco de aquí
	var capas := ArmasSonido.pedir(clave, "tiro", alli, d)
	for c in capas:
		if not propio:
			_encargar(c.nombre, boca, c.db, "lejos" if c.nombre.ends_with("_lejos") else "tiro", c.retraso)
		elif c.nombre.contains("_cola_"):
			_nueva_cola(c.nombre, c.db)
		else:
			_centro(_secos, "secos", c.nombre, c.db + randf_range(-0.8, 0.4), randf_range(0.985, 1.015))
	if d < 60.0 and not capas.is_empty():
		_agacho = maxf(_agacho, float(ArmasSonido.ARMAS[clave]["baja"]) * (1.0 - d / 60.0))
		_aguante = AGUANTE
	return ArmasSonido.ARMAS.has(clave)


func evento(clave: String, cual: String, punto: Vector3, db: float) -> bool:
	var capas := ArmasSonido.pedir(clave, cual)
	if capas.is_empty():
		return false
	var nombre: String = capas[0].nombre
	var ahora := Time.get_ticks_msec() / 1000.0
	if ahora - float(_hace.get(nombre, -1.0)) < REPETIDO:
		return true
	_hace[nombre] = ahora
	db += capas[0].db
	var d := punto.distance_to(SonidoVivo.cabeza())
	if d < DE_CERCA:
		_centro(_manos, "manos", nombre, db, randf_range(0.98, 1.02))
	elif d < 30.0:
		_en_punto(nombre, punto, db, "mecanica")
	return true


func vaina(clave: String, punto: Vector3, suelo: String) -> bool:
	if not ArmasSonido.ARMAS.has(clave):
		return false
	if punto.distance_to(SonidoVivo.cabeza()) < 18.0:
		_en_punto(ArmasSonido.vaina(clave, suelo), punto, 0.0, "vaina")
	return true


func impacto(material: String, punto: Vector3) -> void:
	var d := punto.distance_to(SonidoVivo.cabeza())
	if d > 150.0:
		return
	var nombre := ArmasSonido.impacto(material)
	var retraso := d / ArmasSonido.VELOCIDAD_SONIDO if d > 10.0 else 0.0
	_encargar(nombre, punto, 0.0, "impacto", retraso)
	if randf() < float(ArmasSonido.REBOTES.get(nombre.trim_prefix("impacto_"), 0.0)):
		_encargar("impacto_rebote", punto, -4.0, "impacto", retraso + 0.01)


## Marca de acierto: muy bajita, sin posición. En la cabeza suena otra.
func acierto(zona: String) -> void:
	_marca.stream = _elegir("acierto_cabeza" if zona == "cabeza" else "acierto")
	_marca.volume_db = 0.0
	_marca.play()


## Una bala de otro que va de un punto a otro: si pasa a menos de 4 m de la cabeza, se la oye.
func bala_pasa(clave: String, desde: Vector3, hasta: Vector3) -> void:
	var yo := SonidoVivo.cabeza()
	var cerca := Geometry3D.get_closest_point_to_segment(yo, desde, hasta)
	var d := cerca.distance_to(yo)
	if d > 4.0 or cerca.distance_to(desde) < 6.0:
		return
	var rapida: bool = ArmasSonido.ARMAS.get(clave, {}).get("supersonica", false)
	_en_punto("bala_latigazo" if rapida else "bala_silbido", cerca, -1.5 * d, "bala")


## Dónde está Guido, para el eco del tiro: "interior", "calle" (barrio, o casas alrededor) o "campo".
func entorno() -> String:
	var e := ArmasSonido.cola(SonidoVivo.lugar_guido)
	return "calle" if e == "campo" and _calle >= 2 else e


# ---------------------------------------------------------------------------------------------- por dentro

## Mira de a un punto por vez (8 alrededor, a 11 m) si hay un techo: así un pueblo suena a calle.
func _mirar_calle(delta: float) -> void:
	_espera_calle -= delta
	if _espera_calle > 0.0:
		return
	_espera_calle = 0.12
	var lado := Vector3(11, 0, 0).rotated(Vector3.UP, _mira_calle * TAU / 8.0)
	if SonidoVivo.bajo_techo(Vector3(SonidoVivo.cabeza().x, 1.0, SonidoVivo.cabeza().z) + lado):
		_cuenta_calle += 1
	_mira_calle += 1
	if _mira_calle >= 8:
		_calle = _cuenta_calle
		_mira_calle = 0
		_cuenta_calle = 0


## Una variante que no sea ninguna de las dos últimas (así una ráfaga no suena a repetición).
func _elegir(nombre: String) -> AudioStream:
	var v := SonidoVivo.variantes("armas/" + nombre)
	if v.is_empty():
		return null
	var usadas: Array = _ultima.get_or_add(nombre, [])
	var i := randi() % v.size()
	while i in usadas:
		i = (i + 1) % v.size()
	usadas.append(i)
	if usadas.size() > mini(2, v.size() - 1):
		usadas.pop_front()
	return v[i]


func _centro(reserva: Array[AudioStreamPlayer], cual: String, nombre: String, db: float, tono := 1.0) -> AudioStreamPlayer:
	var n: int = _turno.get(cual, 0)
	_turno[cual] = (n + 1) % reserva.size()
	var v := reserva[n]
	v.stream = _elegir(nombre)
	v.volume_db = db
	v.pitch_scale = tono
	v.play()
	return v


func _nueva_cola(nombre: String, db: float) -> void:
	for v in _colas:
		if v.playing and not _yendose.has(v):
			_yendose[v] = 40.0 / COLA_VIEJA
	_yendose.erase(_centro(_colas, "colas", nombre, db))


func _encargar(nombre: String, punto: Vector3, db: float, clase: String, retraso: float) -> void:
	if retraso <= 0.0:
		_en_punto(nombre, punto, db, clase)
	elif _cola_espera.size() < 48:
		_cola_espera.append({"nombre": nombre, "punto": punto, "db": db, "clase": clase, "falta": retraso})


func _en_punto(nombre: String, punto: Vector3, db: float, clase: String) -> void:
	var p: int = PRIORIDAD[clase]
	var voz: AudioStreamPlayer3D = null
	for v in _puntos:  # una libre; si no hay, la menos importante (y la más avanzada)
		if not v.playing:
			voz = v
			break
		var suya: int = _prioridades.get(v, 0)
		if suya <= p and (voz == null or suya < _prioridades[voz]
				or (suya == _prioridades[voz] and v.get_playback_position() > voz.get_playback_position())):
			voz = v
	if voz == null:
		return
	_prioridades[voz] = p
	voz.stream = _elegir(nombre)
	voz.unit_size = TAMANO[clase]
	voz.global_position = punto
	voz.pitch_scale = randf_range(0.97, 1.03)
	SonidoVivo.tapar_si_pared(voz, db)
	voz.play()
