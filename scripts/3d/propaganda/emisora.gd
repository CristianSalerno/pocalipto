extends CanvasLayer
## LAS EMISORAS DE RADIO (23/12/2026; cuatro desde el 27/12, en datos/radio.gd). Cada una tiene UN
## programa para todo el mundo, que sigue aunque nadie escuche. Las radios de casa, las de los vehículos
## y la de bolsillo son solo "receptores": enganchan con su emisora por donde vaya, así todas suenan igual.
## Cambiar de emisora: siguiente(número) da la que toca (0 = apagada) y sintonizar(receptor, número) la pone.
## Las canciones salen de datos/radio_canciones.gd (cambiar una = otro archivo y su ficha) y los
## textos del locutor de datos/radio.gd. También lleva el subtítulo (radio y altavoces de la calle).
## Online: cada ordenador lleva su propio programa.

const Textos = preload("res://datos/radio.gd")
const Canciones = preload("res://datos/radio_canciones.gd")
const VOZ := "res://assets/audio/radio/voz/"
const SINTONIA := "res://assets/audio/radio/sintonia.ogg"
const ESTATICA := preload("res://assets/audio/radio/estatica.ogg")  # el ruidito de girar el dial
const LETRA := preload("res://assets/fuentes/Pocalipto-Cartilla.ttf")
const CREMA := Color("#e6d9b8")
const BUS := &"Radio"  # altavoces de la calle, bocina del faro, carillón: va con el volumen de la música
const BUS_EMISORAS := &"Emisoras"  # solo las radios: va con "Radio in-game volume" (Ajustes.volumen_radio)
const PAUSA_CORTA := 4.0  # segundos: si el cantante calla menos que esto, el verso se queda; si calla más, sale el título

var mundo: Node3D
var programas: Array[Programa] = []  # uno por emisora, en el orden de Textos.EMISORAS
var _azar := RandomNumberGenerator.new()
var _receptores: Array[AudioStreamPlayer3D] = []
var _espera := 0.0
var _etiqueta: Label
var _calle := ""  # lo que dice ahora un altavoz (se lee encima de lo de la radio)
var _calle_t := 0.0
var _dial: Label  # el nombre de la emisora, unos segundos al cambiarla
var _dial_t := 0.0
var _cartel: CenterContainer  # la letra de la canción, con su notita
var _verso: Label


## Lo que lleva cada emisora: qué suena, por dónde va, qué viene y sus mazos (para no repetir).
class Programa:
	var emisora: Dictionary
	var ahora := {}  # {"ruta", "dura", "texto"} o {"ruta", "dura", "letra", "titulo"}
	var t := 0.0
	var cola: Array = []
	var mazos := {}


func _ready() -> void:
	layer = 4
	_azar.seed = hash(str(mundo.semilla_mapa) + "radio")
	for canal in [BUS, BUS_EMISORAS]:  # canales propios: ni el eco de fuera ni el director de tensión los tocan
		if AudioServer.get_bus_index(canal) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, canal)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, &"Master")
	Ajustes.aplicar_radio()
	_etiqueta = _letrero(17, CREMA, -150, -92)
	_dial = _letrero(22, Color("#f0b83c"), -196, -154)
	_armar_cartel()
	for e in Textos.EMISORAS:
		var p := Programa.new()
		p.emisora = e
		programas.append(p)
		_siguiente(p)
		p.t = _azar.randf_range(0.0, float(p.ahora.dura) * 0.5)  # al encenderla ya iba empezada


func _letrero(tamano: int, color: Color, arriba: float, abajo: float) -> Label:
	var l := Label.new()
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	l.offset_top = arriba
	l.offset_bottom = abajo
	l.offset_left = 220
	l.offset_right = -220
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", LETRA)
	l.add_theme_font_size_override("font_size", tamano)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.04, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	add_child(l)
	return l


# La letra: una franja oscura y chica, abajo en el centro, con una nota musical dibujada (así no depende de la fuente).
func _armar_cartel() -> void:
	_cartel = CenterContainer.new()
	_cartel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_cartel.offset_top = -138
	_cartel.offset_bottom = -92
	_cartel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cartel.visible = false
	add_child(_cartel)
	var franja := PanelContainer.new()
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.08, 0.05, 0.04, 0.62)
	fondo.set_corner_radius_all(8)
	fondo.content_margin_left = 12
	fondo.content_margin_right = 16
	fondo.content_margin_top = 6
	fondo.content_margin_bottom = 6
	franja.add_theme_stylebox_override("panel", fondo)
	franja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cartel.add_child(franja)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	franja.add_child(fila)
	var nota := Control.new()
	nota.custom_minimum_size = Vector2(18, 24)
	nota.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nota.draw.connect(func() -> void:
		var oro := Color("#f0b83c")
		nota.draw_circle(Vector2(6, 19), 4.5, oro)
		nota.draw_line(Vector2(9.5, 19), Vector2(9.5, 3), oro, 2.0)
		nota.draw_line(Vector2(9.5, 3), Vector2(16, 9), oro, 3.0))
	fila.add_child(nota)
	_verso = Label.new()
	_verso.add_theme_font_override("font", LETRA)
	_verso.add_theme_font_size_override("font_size", 18)
	_verso.add_theme_color_override("font_color", CREMA)
	fila.add_child(_verso)


func _process(delta: float) -> void:
	_calle_t -= delta
	for i in programas.size():
		var p := programas[i]
		p.t += delta
		if p.t >= float(p.ahora.dura):
			_siguiente(p)
			for r in _receptores:
				if is_instance_valid(r) and r.get_meta("emisora") == i:
					r.stop()
			_espera = 0.0
	if _dial_t > 0.0:
		_dial_t -= delta
		_dial.modulate.a = clampf(_dial_t * 2.0, 0.0, 1.0)
	_espera -= delta
	if _espera <= 0.0:
		_espera = 0.3
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUS), linear_to_db(maxf(Ajustes.volumen_musica, 0.0001)))
		_repasar()
		var cual := _programa_cerca()
		var cantando: bool = cual != null and cual.ahora.has("letra")
		_etiqueta.text = _subtitulo(cual)
		# Si a la vez habla un altavoz de la calle, su texto sube para no tapar la letra
		_etiqueta.offset_top = -258.0 if cantando else -150.0
		_etiqueta.offset_bottom = -200.0 if cantando else -92.0
		_verso.text = _letra(cual) if cantando else ""
		_cartel.visible = _verso.text != ""


## Una radio nueva. `db`: qué tan fuerte; `alcance`: metros a los que se oye bien; `numero`: emisora, desde 1.
## Se quita con apagar().
func encender(padre: Node3D, pos: Vector3, alcance: float, db: float, numero := 1) -> AudioStreamPlayer3D:
	var r := SonidoVivo.crear_emisor(padre, BUS_EMISORAS, alcance)
	r.position = pos
	r.set_meta("db", db)
	r.set_meta("alcance", alcance)
	_receptores.append(r)
	sintonizar(r, numero)
	return r


## Pone un receptor en otra emisora (desde 1), con el ruidito del dial.
func sintonizar(r: AudioStreamPlayer3D, numero: int) -> void:
	r.set_meta("emisora", clampi(numero, 1, programas.size()) - 1)
	r.stop()
	r.stream = ESTATICA
	r.set_meta("estatica", true)
	_espera = 0.0


## El botón de la radio: apagada (0), 1, 2, 3, 4 y otra vez apagada.
static func siguiente(numero: int) -> int:
	return (numero + 1) % (Textos.EMISORAS.size() + 1)


## Lo que ofrece la tecla E delante de una radio.
static func accion(numero: int) -> String:
	if numero == 0:
		return "turn on the radio"
	return "turn off the radio" if siguiente(numero) == 0 else "next station"


static func nombre(numero: int) -> String:
	return Textos.EMISORAS[clampi(numero, 1, Textos.EMISORAS.size()) - 1].nombre


## Escribe en la pantalla, unos segundos, qué emisora es (0 = apagada). Lo llama quien toca el botón.
func anunciar(numero: int) -> void:
	_dial_t = 3.0
	_dial.modulate.a = 1.0
	if numero <= 0:
		_dial.text = "Radio off"
		return
	var e: Dictionary = Textos.EMISORAS[clampi(numero, 1, Textos.EMISORAS.size()) - 1]
	_dial.text = "%s  %s" % [e.dial, e.nombre]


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


## Algo urgente: es lo próximo que dice el locutor de Radio Unanimity.
func urgente(texto: String) -> void:
	programas[0].cola.push_front({"ruta": SINTONIA, "dura": 2.0 + texto.length() * 0.065, "texto": texto})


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
			r.set_meta("estatica", false)
			continue
		SonidoVivo.tapar_si_pared(r, float(r.get_meta("db")))
		if r.playing:
			continue
		if r.get_meta("estatica"):
			r.set_meta("estatica", false)
			r.play()
			continue
		var p := programas[int(r.get_meta("emisora"))]
		if ResourceLoader.exists(p.ahora.ruta) and p.t < float(p.ahora.dura) - 0.2:
			r.stream = load(p.ahora.ruta)
			r.play(p.t)


# Lo que se está oyendo: con varias radios cerca, manda la más próxima. Nada si no suena ninguna.
func _programa_cerca() -> Programa:
	var cual: AudioStreamPlayer3D = null
	var menos := INF
	for r in _receptores:
		if is_instance_valid(r) and r.playing and r.stream != ESTATICA:
			var d := r.global_position.distance_to(SonidoVivo.cabeza())
			if d < float(r.get_meta("alcance")) * 1.5 and d < menos:  # hasta donde se oye
				menos = d
				cual = r
	return programas[int(cual.get_meta("emisora"))] if cual != null else null


func _subtitulo(p: Programa) -> String:
	var radio: String = p.ahora.get("texto", "") if p != null else ""
	if _calle_t <= 0.0:
		return radio
	return "« " + _calle + " »" + ("\n" + radio if radio != "" else "")  # hablan los dos: se leen los dos


# Mientras suena una canción siempre hay algo escrito: el verso de ahora; en una pausa corta, el que acaba de cantar;
# y antes de empezar o si la música sigue sola un rato, el título.
func _letra(p: Programa) -> String:
	var dice := ""
	var calla := -INF  # desde cuándo está callado
	var vuelve: float = p.ahora.dura
	for linea in p.ahora.letra:
		if float(linea[0]) > p.t:
			vuelve = linea[0]
			break
		calla = linea[0]
		if linea[1] != "":
			dice = linea[1]
			calla = INF
	if dice == "" or (calla != INF and vuelve - calla >= PAUSA_CORTA):
		return p.ahora.get("titulo", "")  # la radio pirata de las aldeas no tiene título
	return dice


func _siguiente(p: Programa) -> void:
	while p.cola.size() < 2:
		_llenar(p)
	p.ahora = _pieza(p.cola.pop_front())
	if not p.ahora.has("dura"):  # una voz: dura lo que dure su archivo
		var dura := 2.0 + String(p.ahora.texto).length() * 0.065
		if ResourceLoader.exists(p.ahora.ruta):
			dura = (load(p.ahora.ruta) as AudioStream).get_length()
		p.ahora.dura = dura + 0.9
	p.t = 0.0
	# Lo que viene después se va leyendo del disco en otro hilo, para que el cambio no dé un tirón
	var viene: String = _pieza(p.cola[0]).ruta
	if ResourceLoader.exists(viene) and DisplayServer.get_name() != "headless":
		ResourceLoader.load_threaded_request(viene)


## EN QUÉ IDIOMA SE CANTA: aquí y en ningún otro sitio. Con el juego en español, en español; con cualquier otro, en inglés.
## get_locale() empieza siendo el idioma del SISTEMA aunque el juego no esté traducido; por eso se pide además que el
## juego tenga textos en español cargados. Mientras no los haya, todo suena en inglés. Si algún día el idioma se elige
## de otra forma (un ajuste propio), se cambia solo esta función.
static func en_espanol() -> bool:
	if not _es_espanol(TranslationServer.get_locale()):
		return false
	for idioma in TranslationServer.get_loaded_locales():
		if _es_espanol(idioma):
			return true
	return false


static func _es_espanol(idioma: String) -> bool:
	return idioma == "es" or idioma.begins_with("es_") or idioma.begins_with("es-")


## Lo que suena de una ficha de Canciones.LISTA. Si le falta la versión en español, la inglesa.
static func version(c: Dictionary, espanol: bool) -> Dictionary:
	var cual := "_es" if espanol and c.has("archivo_es") else ""
	return {"ruta": Canciones.CARPETA + c["archivo" + cual], "dura": float(c["duracion" + cual]) + 0.8,
		"letra": c["letra" + cual], "titulo": c["titulo" + cual]}


# Las canciones esperan en la cola sin idioma: se elige al sonar, así un cambio en plena partida vale desde la próxima.
func _pieza(que: Dictionary) -> Dictionary:
	return version(que.cancion, en_espanol()) if que.has("cancion") else que


# Otra tanda de la emisora: lo que diga su "pone" (canción, noticias, anuncio, charla) y su saludo.
func _llenar(p: Programa) -> void:
	for que in p.emisora.pone:
		match que:
			"cancion":
				p.cola.append({"cancion": _carta(p, "canciones", Canciones.LISTA)})
			"noticias":
				p.cola.append({"ruta": SINTONIA, "dura": 3.8, "texto": Textos.EMISORA})
				for i in _azar.randi_range(2, 3):
					# Con la campaña, lo primero es el parte del día
					var n: Dictionary = Textos.parte(mundo.reloj.dia) if i == 0 and Fisica.on("campana") else _carta(p, "noticias", Textos.LOCUTOR)
					if int(n.get("dia", 1)) <= mundo.reloj.dia:
						_voz(p, n)
			"anuncio": _voz(p, _carta(p, "anuncios", Textos.ANUNCIOS))
			"charla": _voz(p, _carta(p, "charlas", Textos.CHARLAS))
	for n in Textos.SALUDOS:
		if n.id == p.emisora.hola:
			_voz(p, n)
	var aldeas: Node = mundo.modulo("aldeas")
	if aldeas and p.emisora == Textos.EMISORAS[0]:  # de noche se cuela en Radio Unanimity la radio pirata de una aldea
		p.cola.append_array(aldeas.por_radio())


func _voz(p: Programa, n: Dictionary) -> void:
	p.cola.append({"ruta": VOZ + n.id + ".ogg", "texto": Textos.dicho(n)})


## La siguiente del mazo de esa emisora: no se repite ninguna hasta que salieron todas.
func _carta(p: Programa, mazo: String, lista: Array) -> Dictionary:
	if p.mazos.get(mazo, []).is_empty():
		p.mazos[mazo] = _barajar(lista)
	return p.mazos[mazo].pop_back()


func _barajar(lista: Array) -> Array:
	var copia := lista.duplicate()
	for i in range(copia.size() - 1, 0, -1):
		var j := _azar.randi_range(0, i)
		var x = copia[i]
		copia[i] = copia[j]
		copia[j] = x
	return copia
