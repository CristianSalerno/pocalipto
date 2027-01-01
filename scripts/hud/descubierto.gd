extends Node
## LO QUE SABES DEL MAPA (HUD nuevo, mapa de papel):
##   1. La "niebla": el mundo (10 × 10 km) partido en celdas de CELDA metros. Las que has tenido
##      cerca se destapan (como si el personaje las fuera dibujando en su mapa). Lo demás, negro.
##   2. Tus NOTAS en el mapa (marcas con icono y un texto corto).
## Lo usan el mapa grande (scripts/hud/mapa_papel.gd) y el minimapa (scripts/hud/minimapa_papel.gd).
## Hay uno solo por partida: un nodo "Descubierto" hijo del mundo. Pídelo con:
##   Descubierto.de(mundo)
##
## Pensado para compartirse (a futuro, "send map to X" desde el móvil): lo descubierto es una
## máscara (se une con la de otro jugador con un O lógico, ver unir()) y las notas son
## diccionarios simples {id, x, z, icono, texto, autor, dia}.

signal notas_cambiadas

const CELDA := 8.0  # metros de lado de cada celda
const LADO := 1250  # celdas por lado (1250 × 8 m = 10 km)
const RADIO_DIA := 56.0  # metros que destapas a tu alrededor de día
const RADIO_NOCHE := 32.0  # ... y de noche
const CADA := 0.25  # segundos entre una mirada y la siguiente
const VERSION_DATOS := 1
const ICONOS := ["cruz", "peligro", "casa", "botin", "agua", "comida", "coche", "pregunta"]

## Tipos de terreno de cada celda (los usa el dibujo del mapa, shader de mapa_papel.gd)
enum { SIN_CALCULAR, PRADERA, BOSQUE, CAMPO, SECARRAL, LAGO, PELADO, FUERA }

var mundo: Node
var origen := Vector2.ZERO  # esquina noroeste del mundo (x, z) en metros
var mascara := PackedByteArray()  # LADO × LADO: 255 = descubierta
var biomas := PackedByteArray()  # LADO × LADO: un número del enum de arriba
var version := 0  # sube cada vez que se destapa algo (para saber cuándo repintar)
var version_biomas := 0
var notas: Array = []  # [{id, x, z, icono, texto, autor, dia}]
var textura_barrio: ImageTexture  # el barrio casilla a casilla (paredes, casas, calles...)

var _pendientes := PackedInt32Array()  # celdas descubiertas a las que falta calcular el terreno
var _escaneo := -1  # al cargar: fila por la que va buscando celdas sin terreno (-1 = nada)
var _espera := 0.0
var _ultima_pos := Vector3.INF
var _tex_mascara: ImageTexture
var _tex_biomas: ImageTexture
var _version_tex := -1
var _version_tex_biomas := -1


## El de esta partida (lo crea la primera vez y carga lo guardado).
static func de(p_mundo: Node) -> Node:
	var d: Node = p_mundo.get_node_or_null("Descubierto")
	if d == null:
		d = load("res://scripts/hud/descubierto.gd").new()
		d.name = "Descubierto"
		d.mundo = p_mundo
		d._empezar()
		p_mundo.add_child(d)
	return d


func _empezar() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # el terreno se sigue calculando con el mapa abierto
	var mg = mundo.get("mundo_grande")
	var centro: Vector3 = mg.centro if mg else Vector3(mundo.tamano_mapa.x / 2.0, 0, mundo.tamano_mapa.y / 2.0)
	origen = Vector2(centro.x, centro.z) - Vector2.ONE * (LADO * CELDA / 2.0)
	mascara.resize(LADO * LADO)
	biomas.resize(LADO * LADO)
	_crear_barrio()
	var guardado: Dictionary = {}
	var cargados = mundo.get("datos_cargados")
	if cargados is Dictionary:
		guardado = cargados.get("mapa_papel", {})
	if not guardado.is_empty():
		cargar_datos(guardado)
	else:
		_destapar_barrio()  # partida nueva (o de antes del mapa de papel): tu barrio ya lo conoces


# ---------------------------------------------------------------- celdas

func celda_de(x: float, z: float) -> Vector2i:
	return Vector2i(floori((x - origen.x) / CELDA), floori((z - origen.y) / CELDA))


func _indice(c: Vector2i) -> int:
	if c.x < 0 or c.y < 0 or c.x >= LADO or c.y >= LADO:
		return -1
	return c.y * LADO + c.x


## ¿Has descubierto este punto del mundo?
func visto(x: float, z: float) -> bool:
	var i := _indice(celda_de(x, z))
	return i >= 0 and mascara[i] != 0


## Destapa un círculo alrededor de un punto. Devuelve cuántas celdas nuevas.
func destapar(centro: Vector3, radio: float) -> int:
	var c := celda_de(centro.x, centro.z)
	var r := int(ceil(radio / CELDA))
	var r2 := (radio / CELDA) * (radio / CELDA)
	var nuevas := 0
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if dx * dx + dy * dy > r2:
				continue
			var i := _indice(c + Vector2i(dx, dy))
			if i >= 0 and mascara[i] == 0:
				mascara[i] = 255
				_pendientes.append(i)
				nuevas += 1
	if nuevas > 0:
		version += 1
	return nuevas


func _destapar_barrio() -> void:
	var t: Vector2i = mundo.tamano_mapa
	var a := celda_de(-24.0, -24.0)
	var b := celda_de(t.x + 24.0, t.y + 24.0)
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			var i := _indice(Vector2i(x, y))
			if i >= 0 and mascara[i] == 0:
				mascara[i] = 255
				_pendientes.append(i)
	version += 1


func _process(delta: float) -> void:
	if mundo == null or mundo.get("jugador") == null:
		return
	if not get_tree().paused:
		_espera -= delta
		if _espera <= 0.0:
			_espera = CADA
			var j: Vector3 = mundo.jugador.global_position
			if _ultima_pos == Vector3.INF or j.distance_to(_ultima_pos) > 2.0:
				_ultima_pos = j
				destapar(j, radio_vista())
	_calcular_terreno(0.6)


## Lo que ves a tu alrededor: menos de noche, más si estás en alto.
func radio_vista() -> float:
	var r := RADIO_DIA
	var reloj = mundo.get("reloj")
	if reloj:
		r = lerpf(RADIO_NOCHE, RADIO_DIA, reloj.luz_del_dia())
	var alto: float = mundo.jugador.global_position.y
	if alto > 2.5:
		r += minf((alto - 2.5) * 4.0, 60.0)
	return r


## Calcula el tipo de terreno de las celdas nuevas, sin pasarse de "ms" milisegundos.
func _calcular_terreno(ms: float) -> void:
	if _pendientes.is_empty() and _escaneo < 0:
		return
	var hasta := Time.get_ticks_usec() + int(ms * 1000.0)
	var mg = mundo.get("mundo_grande")
	var hecho := false
	while not _pendientes.is_empty():
		var i: int = _pendientes[_pendientes.size() - 1]
		_pendientes.resize(_pendientes.size() - 1)
		biomas[i] = _terreno(i, mg)
		hecho = true
		if Time.get_ticks_usec() > hasta:
			break
	# Al cargar una partida: busca, fila a fila, las celdas descubiertas sin terreno
	while _escaneo >= 0 and Time.get_ticks_usec() <= hasta:
		var base := _escaneo * LADO
		for x in LADO:
			if mascara[base + x] != 0 and biomas[base + x] == SIN_CALCULAR:
				_pendientes.append(base + x)
		_escaneo += 1
		if _escaneo >= LADO:
			_escaneo = -1
	if hecho:
		version_biomas += 1


func _terreno(i: int, mg) -> int:
	var x := origen.x + (i % LADO + 0.5) * CELDA
	var z := origen.y + (i / LADO + 0.5) * CELDA
	if mg == null:
		return PRADERA
	if mg.costa and mg.costa.agua(x, z) > 0.0 and not mg.costa.losa(x, z):
		return LAGO  # mar y río, antes que las zonas reservadas del puerto
	for r: Rect2 in mg.reservas_cerca(x, z):
		if r.has_point(Vector2(x, z)):
			return PELADO
	match mg.bioma(x, z):
		"bosque": return BOSQUE
		"campo": return CAMPO
		"secarral": return SECARRAL
		"lago": return LAGO
	return PRADERA


# ---------------------------------------------------------------- texturas (para el dibujo)

## Máscara de lo descubierto como textura (LADO × LADO, se lee con filtro suave).
func textura_mascara() -> ImageTexture:
	if _version_tex != version:
		_version_tex = version
		var img := Image.create_from_data(LADO, LADO, false, Image.FORMAT_R8, mascara)
		if _tex_mascara == null:
			_tex_mascara = ImageTexture.create_from_image(img)
		else:
			_tex_mascara.update(img)
	return _tex_mascara


func textura_biomas() -> ImageTexture:
	if _version_tex_biomas != version_biomas:
		_version_tex_biomas = version_biomas
		var img := Image.create_from_data(LADO, LADO, false, Image.FORMAT_R8, biomas)
		if _tex_biomas == null:
			_tex_biomas = ImageTexture.create_from_image(img)
		else:
			_tex_biomas.update(img)
	return _tex_biomas


## Trozo de "lado" × "lado" celdas que empieza en la celda "desde" (para el minimapa:
## así no sube al gráfico el mundo entero cada vez). Devuelve [máscara, terreno].
func recorte(desde: Vector2i, lado: int) -> Array:
	var y0 := clampi(desde.y, 0, LADO - lado)
	var x0 := clampi(desde.x, 0, LADO - lado)
	var filas_m := Image.create_from_data(LADO, lado, false, Image.FORMAT_R8, mascara.slice(y0 * LADO, (y0 + lado) * LADO))
	var filas_b := Image.create_from_data(LADO, lado, false, Image.FORMAT_R8, biomas.slice(y0 * LADO, (y0 + lado) * LADO))
	return [filas_m.get_region(Rect2i(x0, 0, lado, lado)), filas_b.get_region(Rect2i(x0, 0, lado, lado)), Vector2i(x0, y0)]


## El barrio, casilla a casilla, en una textura pequeña. Códigos (los lee el shader):
## 0 hierba · 1 pared · 2 dentro de casa · 3 carretera · 4 acera o camino · 5 agua
func _crear_barrio() -> void:
	var t: Vector2i = mundo.tamano_mapa
	var img := Image.create(maxi(t.x, 1), maxi(t.y, 1), false, Image.FORMAT_R8)
	var interior: String = mundo.INTERIOR
	var agua = mundo.get("agua")
	for y in t.y:
		for x in t.x:
			var c: String = mundo._letra(x, y)
			var v := 0
			if c == "#" or c == "O":
				v = 1
			elif c == "D" or (c != " " and c in interior):
				v = 2
			elif c == "=" or c == "K":
				v = 3
			elif c == "_" or c == "," or c == "P":
				v = 4
			elif c == "q" or c == "Q":
				v = 5 if agua and agua.profundidad(Vector3(x + 0.5, 0, y + 0.5)) > 0.0 else 4
			if v:
				img.set_pixel(x, y, Color8(v, 0, 0))
	textura_barrio = ImageTexture.create_from_image(img)


# ---------------------------------------------------------------- notas

## Crea una nota y la devuelve.
func nueva_nota(x: float, z: float, icono := "cruz", texto := "") -> Dictionary:
	var reloj = mundo.get("reloj")
	var nota := {
		"id": "n%d_%d" % [Time.get_unix_time_from_system(), randi() % 100000],
		"x": snappedf(x, 0.1), "z": snappedf(z, 0.1),
		"icono": icono if icono in ICONOS else "cruz",
		"texto": texto.strip_edges().left(40),
		"autor": _autor(),
		"dia": reloj.dia if reloj else 1,
	}
	notas.append(nota)
	notas_cambiadas.emit()
	return nota


func cambiar_nota(nota: Dictionary, icono: String, texto: String) -> void:
	nota["icono"] = icono if icono in ICONOS else "cruz"
	nota["texto"] = texto.strip_edges().left(40)
	notas_cambiadas.emit()


func mover_nota(nota: Dictionary, x: float, z: float) -> void:
	nota["x"] = snappedf(x, 0.1)
	nota["z"] = snappedf(z, 0.1)
	notas_cambiadas.emit()


func borrar_nota(nota: Dictionary) -> void:
	notas.erase(nota)
	notas_cambiadas.emit()


func _autor() -> String:
	var p = Ajustes.get("personaje")
	if p is Dictionary and p.has("nombre"):
		return str(p["nombre"])
	return "me"


# ---------------------------------------------------------------- guardar, cargar y unir

## Todo en un diccionario de datos simples (va dentro de la partida guardada).
func datos_guardar() -> Dictionary:
	return {
		"version": VERSION_DATOS,
		"celda": CELDA,
		"lado": LADO,
		"origen": [origen.x, origen.y],
		"descubierto": _empaquetar(),
		"notas": notas.duplicate(true),
	}


func cargar_datos(d: Dictionary) -> void:
	notas = []
	for n in d.get("notas", []):
		if n is Dictionary and n.has("x") and n.has("z"):
			notas.append(n.duplicate())
	if not _mismo_mundo(d) or not unir(d):
		_destapar_barrio()  # dato roto o de otro tamaño: empieza con el barrio
	notas_cambiadas.emit()


## Junta lo descubierto en "d" (de una partida guardada o, a futuro, de otro jugador) con lo
## tuyo: lo que haya visto cualquiera de los dos queda descubierto. Devuelve false si no vale.
func unir(d: Dictionary) -> bool:
	if not _mismo_mundo(d):
		return false
	var otra := _desempaquetar(str(d.get("descubierto", "")))
	if otra.is_empty():
		return false
	if mascara.count(0) == mascara.size():
		mascara = otra  # no tenías nada: lo suyo tal cual (rápido, al cargar)
	else:
		# Solo se recorren las celdas que el otro tiene vistas (find es rápido; recorrer todas tarda ~1 s)
		var i := otra.find(255)
		while i != -1:
			mascara[i] = 255
			i = otra.find(255, i + 1)
	version += 1
	_escaneo = 0  # buscar las celdas sin terreno poco a poco
	return true


func _mismo_mundo(d: Dictionary) -> bool:
	var o: Array = d.get("origen", [])
	return int(d.get("lado", 0)) == LADO and is_equal_approx(float(d.get("celda", 0.0)), CELDA) \
		and o.size() == 2 and Vector2(o[0], o[1]).distance_to(origen) < 0.5


## Máscara (un byte por celda: 0 o 255) → comprimida (zstd) → texto base64. Casi todo son
## ceros, así que comprimida ocupa muy poco (unos pocos KB).
func _empaquetar() -> String:
	return Marshalls.raw_to_base64(mascara.compress(FileAccess.COMPRESSION_ZSTD))


func _desempaquetar(texto: String) -> PackedByteArray:
	if texto.is_empty():
		return PackedByteArray()
	var tam := LADO * LADO
	var bytes := Marshalls.base64_to_raw(texto).decompress(tam, FileAccess.COMPRESSION_ZSTD)
	return bytes if bytes.size() == tam else PackedByteArray()
