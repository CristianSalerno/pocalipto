extends CanvasLayer
## RADIO UNANIMIDAD: la única emisora (23/12/2026). Hay UN programa para todo el mundo: canción,
## sintonía, dos o tres noticias, canción... Las radios de casa y las de los vehículos son solo
## "receptores": enganchan con el programa por donde vaya, así todas suenan igual a la vez.
## Las canciones salen de datos/radio_canciones.gd (cambiar una = otro archivo y su ficha) y los
## textos del locutor de datos/radio.gd. También lleva el subtítulo (radio y altavoces de la calle).
## Online: cada ordenador lleva su propio programa.

const Textos = preload("res://datos/radio.gd")
const Canciones = preload("res://datos/radio_canciones.gd")
const VOZ := "res://assets/audio/radio/voz/"
const SINTONIA := "res://assets/audio/radio/sintonia.ogg"
const LETRA := preload("res://assets/fuentes/Pocalipto-Cartilla.ttf")
const CREMA := Color("#e6d9b8")
const BUS := &"Radio"

var mundo: Node3D
var ahora := {}  # lo que está sonando: {"ruta", "dura", "texto"} o {"ruta", "dura", "letra", "titulo"}
var t := 0.0  # por dónde va
var _cola: Array = []
var _canciones: Array = []
var _noticias: Array = []
var _azar := RandomNumberGenerator.new()
var _receptores: Array[AudioStreamPlayer3D] = []
var _espera := 0.0
var _etiqueta: Label
var _calle := ""  # lo que dice ahora un altavoz (manda sobre la radio)
var _calle_t := 0.0


func _ready() -> void:
	layer = 4
	_azar.seed = hash(str(mundo.semilla_mapa) + "radio")
	if AudioServer.get_bus_index(BUS) < 0:  # bus propio: ni el eco de fuera ni el director de tensión lo tocan
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, BUS)
		AudioServer.set_bus_send(AudioServer.bus_count - 1, &"Master")
	_etiqueta = Label.new()
	_etiqueta.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_etiqueta.offset_top = -150
	_etiqueta.offset_bottom = -92
	_etiqueta.offset_left = 220
	_etiqueta.offset_right = -220
	_etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_etiqueta.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_etiqueta.add_theme_font_override("font", LETRA)
	_etiqueta.add_theme_font_size_override("font_size", 17)
	_etiqueta.add_theme_color_override("font_color", CREMA)
	_etiqueta.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.04, 0.9))
	_etiqueta.add_theme_constant_override("outline_size", 6)
	add_child(_etiqueta)
	_siguiente()
	t = _azar.randf_range(0.0, float(ahora.dura) * 0.5)  # al encenderla ya iba empezada


func _process(delta: float) -> void:
	t += delta
	_calle_t -= delta
	if t >= float(ahora.dura):
		_siguiente()
		for r in _receptores:
			if is_instance_valid(r):
				r.stop()
		_espera = 0.0
	_espera -= delta
	if _espera <= 0.0:
		_espera = 0.3
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUS), linear_to_db(maxf(Ajustes.volumen_musica, 0.0001)))
		_repasar()
		_etiqueta.text = _subtitulo()


## Una radio nueva. `db`: qué tan fuerte; `alcance`: metros a los que se oye bien. Se quita con apagar().
func encender(padre: Node3D, pos: Vector3, alcance: float, db: float) -> AudioStreamPlayer3D:
	var r := SonidoVivo.crear_emisor(padre, BUS, alcance)
	r.position = pos
	r.set_meta("db", db)
	r.set_meta("alcance", alcance)
	_receptores.append(r)
	_espera = 0.0
	return r


func apagar(r: AudioStreamPlayer3D) -> void:
	_receptores.erase(r)
	if is_instance_valid(r):
		r.queue_free()
	_espera = 0.0


## Lo que dice un altavoz de la calle, escrito debajo mientras lo dice.
func subtitulo_calle(texto: String, segundos: float) -> void:
	_calle = texto
	_calle_t = segundos
	_espera = 0.0


## Algo urgente: es lo próximo que dice el locutor.
func urgente(texto: String) -> void:
	_cola.push_front({"ruta": SINTONIA, "dura": 2.0 + texto.length() * 0.065, "texto": texto})


## Texto e identificador de un anuncio para los altavoces.
func anuncio_de_calle() -> Dictionary:
	var lista: Array = Textos.LOCUTOR.filter(func(n): return n.get("calle", false) and int(n.get("dia", 1)) <= mundo.reloj.dia)
	var n: Dictionary = lista[_azar.randi() % lista.size()]
	return {"ruta": VOZ + n.id + ".ogg", "texto": n.texto}


# Cerca de los oídos suenan; lejos se callan, y al volver enganchan por donde va el programa.
func _repasar() -> void:
	for i in range(_receptores.size() - 1, -1, -1):
		var r := _receptores[i]
		if not is_instance_valid(r):
			_receptores.remove_at(i)
			continue
		var cerca: bool = r.global_position.distance_to(SonidoVivo.cabeza()) < float(r.get_meta("alcance")) * 1.5
		if not cerca:
			r.stop()
			continue
		SonidoVivo.tapar_si_pared(r, float(r.get_meta("db")))
		if not r.playing and ResourceLoader.exists(ahora.ruta) and t < float(ahora.dura) - 0.2:
			r.stream = load(ahora.ruta)
			r.play(t)


func _subtitulo() -> String:
	if _calle_t > 0.0:
		return "« " + _calle + " »"
	for r in _receptores:
		if is_instance_valid(r) and r.playing and r.global_position.distance_to(SonidoVivo.cabeza()) < float(r.get_meta("alcance")):
			if ahora.has("letra"):
				if t < 3.0 and ahora.has("titulo"):
					return "Radio Unanimity presents: " + ahora.titulo
				return verso(ahora.letra, t)
			return ahora.get("texto", "")
	return ""


static func verso(letra: Array, segundo: float) -> String:
	var dice := ""
	for linea in letra:
		if float(linea[0]) > segundo:
			break
		dice = linea[1]
	return dice


func _siguiente() -> void:
	while _cola.size() < 2:
		_llenar()
	ahora = _cola.pop_front()
	t = 0.0
	# Lo que viene después se va leyendo del disco en otro hilo, para que el cambio no dé un tirón
	if ResourceLoader.exists(_cola[0].ruta) and DisplayServer.get_name() != "headless":
		ResourceLoader.load_threaded_request(_cola[0].ruta)


func _llenar() -> void:
	if _canciones.is_empty():
		_canciones = _barajar(Canciones.LISTA)
	var c: Dictionary = _canciones.pop_back()
	_cola.append({"ruta": Canciones.CARPETA + c.archivo, "dura": float(c.duracion) + 0.8, "letra": c.letra, "titulo": c.titulo})
	_cola.append({"ruta": SINTONIA, "dura": 3.8, "texto": Textos.EMISORA})
	for i in _azar.randi_range(2, 3):
		if _noticias.is_empty():
			_noticias = _barajar(Textos.LOCUTOR)
		# Con la campaña, lo primero es el parte del día
		var n: Dictionary = Textos.parte(mundo.reloj.dia) if i == 0 and Fisica.on("campana") else _noticias.pop_back()
		if int(n.get("dia", 1)) > mundo.reloj.dia:
			continue
		var ruta: String = VOZ + n.id + ".ogg"
		var dura := 2.0 + String(n.texto).length() * 0.065
		if ResourceLoader.exists(ruta):
			dura = (load(ruta) as AudioStream).get_length()
		_cola.append({"ruta": ruta, "dura": dura + 0.9, "texto": n.texto})
	var aldeas: Node = mundo.modulo("aldeas")
	if aldeas:  # de noche se cuela la radio pirata de una aldea
		_cola.append_array(aldeas.por_radio())


func _barajar(lista: Array) -> Array:
	var copia := lista.duplicate()
	for i in range(copia.size() - 1, 0, -1):
		var j := _azar.randi_range(0, i)
		var x = copia[i]
		copia[i] = copia[j]
		copia[j] = x
	return copia
