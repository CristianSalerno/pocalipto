extends Control
## LA PANTALLA del celular (P3-84): una pantallita verde de las de antes, estilo Nokia, dibujada a mano.
## La dibuja todo el rato el celular (scripts/celular/celular.gd) unas 10 veces por segundo mientras
## está abierto. Lo que muestra lo prepara el celular en "vista" (pantalla, título, texto, opciones…).
##
##   Arriba siempre: rayitas de señal, modo de sonido, linterna, cargando y la pila.
##   Inicio: la hora grande y una rejilla de iconos (1-9 del teclado = la casilla en la misma posición).
##   Listas: barra de título negra, filas numeradas; la elegida va en negro (invertida).
##   Avisos: un cartel en la pantalla (mensaje nuevo, llamada, batería baja).
##   Fallos: con mala señal sale estática e interferencia; mojada tiene gotas y parpadea.

const VERDE := Color(0.64, 0.74, 0.5)  # luz de fondo
const VERDE_OSCURO := Color(0.55, 0.65, 0.42)
const TINTA := Color(0.08, 0.12, 0.06)
const ICONOS := {
	"mensajes": "Messages", "contactos": "Contacts", "llamar": "Call",
	"ubicacion": "Location", "mapa": "Send map", "linterna": "Flashlight",
	"sonido": "Sound", "cargar": "Charge",
}

var cel: Node  # el celular
var fuente: Font
var vista := {}  # la prepara el celular en _rehacer()
var _gotas: Array = []  # [posición, radio] fijas (al mojarse aparecen poco a poco)
var _semilla := 0


func _ready() -> void:
	fuente = load("res://assets/fuentes/VT323-Regular.ttf")
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r := RandomNumberGenerator.new()
	r.seed = 77
	for i in 18:
		_gotas.append([Vector2(r.randf_range(6, size.x - 6), r.randf_range(20, size.y - 10)), r.randf_range(2.5, 6.5)])


func _draw() -> void:
	_semilla += 1
	var w := size.x
	var h := size.y
	# Fondo con un brillo suave arriba y una trama de píxeles muy floja
	draw_rect(Rect2(0, 0, w, h), VERDE)
	draw_rect(Rect2(0, 0, w, h * 0.45), Color(1, 1, 1, 0.05))
	for y in range(0, int(h), 3):
		draw_line(Vector2(0, y), Vector2(w, y), Color(0, 0, 0, 0.035))
	if cel == null:
		return
	if cel.carga <= 0.0:
		_pantalla_muerta(w, h)
		return
	if cel.apagon > 0.0:
		draw_rect(Rect2(0, 0, w, h), Color(0.04, 0.05, 0.04))
		if fmod(Time.get_ticks_msec() / 1000.0, 1.0) < 0.5:
			_texto_centrado("...", Vector2(w / 2, h / 2), 16, VERDE_OSCURO.darkened(0.6))
		return
	_barra_estado(w)
	match str(vista.get("forma", "lista")):
		"inicio":
			_inicio(w, h)
		"llamada":
			_llamada(w, h)
		"chat":
			_chat(w, h)
		_:
			_lista(w, h)
	_teclas_bajo(w, h)
	if str(vista.get("aviso", "")) != "":
		_cartel(w, h, str(vista["aviso"]), str(vista.get("aviso_icono", "")))
	_fallos(w, h)


# ---------------------------------------------------------------- piezas

func _texto(t: String, pos: Vector2, tam: int, color := TINTA, ancho := -1.0) -> void:
	if ancho > 0.0:
		t = _recortar(t, tam, ancho)
	draw_string(fuente, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, color)


func _texto_centrado(t: String, centro: Vector2, tam: int, color := TINTA) -> void:
	var ancho := fuente.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	draw_string(fuente, Vector2(centro.x - ancho / 2.0, centro.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, color)


func _texto_derecha(t: String, derecha: Vector2, tam: int, color := TINTA) -> void:
	var ancho := fuente.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	draw_string(fuente, Vector2(derecha.x - ancho, derecha.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, color)


func _recortar(t: String, tam: int, ancho: float) -> String:
	if fuente.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x <= ancho:
		return t
	while t.length() > 1 and fuente.get_string_size(t + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > ancho:
		t = t.left(-1)
	return t + "…"


## Barra de arriba: rayitas, sonido, linterna, cargando y la pila (siempre a la vista).
func _barra_estado(w: float) -> void:
	var rayas: int = cel.rayas
	var buscando: bool = rayas == 0
	# Antena y rayitas
	draw_line(Vector2(4, 3), Vector2(4, 11), TINTA, 1.0)
	draw_line(Vector2(1, 3), Vector2(4, 6), TINTA, 1.0)
	draw_line(Vector2(7, 3), Vector2(4, 6), TINTA, 1.0)
	for i in 4:
		var alto := 3.0 + i * 2.0
		var r := Rect2(9 + i * 5, 12 - alto, 3, alto)
		if i < rayas:
			draw_rect(r, TINTA)
		else:
			draw_rect(r, TINTA, false, 1.0)
	if buscando and fmod(Time.get_ticks_msec() / 600.0, 2.0) < 1.0:
		draw_line(Vector2(9, 4), Vector2(27, 12), TINTA, 1.0)  # tachado: sin señal
	# Iconos del medio
	var x := 34.0
	match str(cel.modo_sonido):
		"timbre":
			_campana(Vector2(x + 4, 7), false)
		"vibrar":
			_vibrar(Vector2(x + 4, 7))
		_:
			_campana(Vector2(x + 4, 7), true)
	x += 12
	if cel.luz_encendida:
		_sol(Vector2(x + 4, 7))
		x += 12
	if str(vista.get("envio", "")) != "":
		draw_rect(Rect2(x, 3, 3, 8), TINTA)  # flechita de "mandando"
		draw_colored_polygon(PackedVector2Array([Vector2(x - 2, 4), Vector2(x + 5, 4), Vector2(x + 1.5, 0)]), TINTA)
		x += 9
	if cel.vivo_queda > 0.0:
		_pin(Vector2(x + 4, 6), 0.55)
		x += 10
	# Pila (parpadea si queda poca)
	var bat: int = cel.bateria()
	var bx := w - 22.0
	var pila := Rect2(bx, 3, 17, 9)
	var ver_pila: bool = bat > 15 or cel.cargando != "" or fmod(Time.get_ticks_msec() / 400.0, 2.0) < 1.3
	if ver_pila:
		draw_rect(pila, TINTA, false, 1.0)
		draw_rect(Rect2(bx + 17, 5.5, 2, 4), TINTA)
		var trozos := int(ceilf(bat / 25.0))
		for i in trozos:
			draw_rect(Rect2(bx + 2 + i * 3.75, 5, 3, 5), TINTA)
	if cel.cargando != "":
		_rayo(Vector2(bx - 7, 7))
	_texto_derecha("%d%%" % bat, Vector2(bx - (13 if cel.cargando != "" else 2), 12), 12)
	draw_line(Vector2(0, 15), Vector2(w, 15), TINTA, 1.0)


func _inicio(w: float, _h: float) -> void:
	# Hora grande, día y tiempo
	_texto(str(vista.get("hora", "")), Vector2(4, 38), 30)
	_texto_derecha(str(vista.get("dia", "")), Vector2(w - 4, 27), 14)
	_texto_derecha(str(vista.get("clima", "")), Vector2(w - 4, 39), 12)
	if cel.rayas == 0:
		draw_rect(Rect2(2, 42, w - 4, 11), TINTA)
		_texto_centrado("NO SIGNAL", Vector2(w / 2, 51), 12, VERDE)
	# Rejilla de iconos 3 x 3 (la casilla N es la tecla N)
	var ops: Array = vista.get("opciones", [])
	var cw := (w - 4) / 3.0
	var ch := 40.0
	var y0 := 55.0
	for i in ops.size():
		var col := i % 3
		var fila := int(i / 3)
		var celda := Rect2(2 + col * cw, y0 + fila * ch, cw - 1, ch - 1)
		var elegida: bool = i == int(vista.get("cursor", 0))
		var color := VERDE if elegida else TINTA
		if elegida:
			draw_rect(celda, TINTA)
		_icono(str(ops[i][2]), celda.get_center() + Vector2(0, -4), color, ops[i])
		_texto(str(i + 1), celda.position + Vector2(2, 9), 10, color.lerp(VERDE if not elegida else TINTA, 0.35))
		var globo := int(ops[i][3]) if ops[i].size() > 3 else 0
		if globo > 0:
			var c := celda.position + Vector2(cw - 9, 7)
			draw_circle(c, 5.5, VERDE if elegida else TINTA)
			_texto_centrado(str(mini(globo, 9)), c + Vector2(0, 4), 11, TINTA if elegida else VERDE)
		var corto := str(ops[i][0])
		_texto_centrado(_recortar(corto, 11, cw - 2), Vector2(celda.get_center().x, celda.end.y - 3), 11, color)


func _lista(w: float, h: float) -> void:
	var y := _barra_titulo(w, str(vista.get("titulo", "")))
	var abajo := h - 16.0
	var cuerpo := str(vista.get("cuerpo", ""))
	if cuerpo != "":
		var lineas := int(vista.get("lineas_cuerpo", 4))
		draw_multiline_string(fuente, Vector2(4, y + 11), cuerpo, HORIZONTAL_ALIGNMENT_LEFT, w - 8, 13, lineas, TINTA, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND)
		var alto := fuente.get_multiline_string_size(cuerpo, HORIZONTAL_ALIGNMENT_LEFT, w - 8, 13, lineas).y
		y += alto + 3.0
	if vista.has("progreso"):
		var p: float = vista["progreso"]
		draw_rect(Rect2(6, y, w - 12, 10), TINTA, false, 1.0)
		var bloques := int(p * 20.0)
		var paso := (w - 16) / 20.0
		for i in bloques:
			draw_rect(Rect2(8 + i * paso, y + 2, paso - 1, 6), TINTA)
		y += 15.0
	_filas(w, y, abajo)


func _barra_titulo(w: float, titulo: String) -> float:
	draw_rect(Rect2(0, 16, w, 14), TINTA)
	var icono := str(vista.get("icono", ""))
	if icono != "":
		draw_set_transform(Vector2(10, 23), 0.0, Vector2(0.5, 0.5))
		_icono(icono, Vector2.ZERO, VERDE, [])
		draw_set_transform(Vector2.ZERO)
	_texto_centrado(_recortar(titulo, 14, w - 30), Vector2(w / 2, 27), 14, VERDE)
	return 32.0


## Filas numeradas con la elegida invertida (y barrita de desplazamiento si no caben).
func _filas(w: float, y: float, abajo: float) -> void:
	var ops: Array = vista.get("opciones", [])
	if ops.is_empty():
		return
	var alto_fila := 15.0
	var caben := maxi(1, int((abajo - y) / alto_fila))
	var cursor := int(vista.get("cursor", 0))
	var desde := clampi(cursor - caben + 1, 0, maxi(0, ops.size() - caben))
	var hay_barra := ops.size() > caben
	var ancho := w - (8.0 if hay_barra else 4.0)
	for i in range(desde, mini(ops.size(), desde + caben)):
		var r := Rect2(2, y, ancho - 2, alto_fila - 1)
		var elegida := i == cursor
		var color := VERDE if elegida else TINTA
		if elegida:
			draw_rect(r, TINTA)
		# Numerito en una cajita (la tecla que lo elige)
		draw_rect(Rect2(r.position.x + 2, y + 2, 10, 10), color, false, 1.0)
		_texto_centrado(str(i + 1), Vector2(r.position.x + 7, y + 11), 11, color)
		_texto(str(ops[i][0]), Vector2(r.position.x + 16, y + 11), 13, color, r.size.x - 18)
		y += alto_fila
	if hay_barra:
		var total := abajo - (y - caben * alto_fila)
		var arriba := abajo - total
		draw_line(Vector2(w - 3, arriba), Vector2(w - 3, abajo - 2), TINTA, 1.0)
		var trozo := total * caben / ops.size()
		draw_rect(Rect2(w - 5, arriba + total * desde / ops.size(), 4, trozo), TINTA)


func _chat(w: float, h: float) -> void:
	var y := _barra_titulo(w, str(vista.get("titulo", "")))
	var ops: Array = vista.get("opciones", [])
	var abajo := h - 16.0 - ops.size() * 15.0 - 2.0
	# Los mensajes, de abajo hacia arriba (los últimos que caben)
	var mensajes: Array = vista.get("mensajes", [])
	var fondo := abajo
	var i := mensajes.size() - 1
	while i >= 0 and fondo > y + 12:
		var m: Dictionary = mensajes[i]
		var mio: bool = m["de"] == "me"
		var texto: String = m["texto"] if mio else "%s: %s" % [m["de"], m["texto"]]
		var ancho := w - 30
		var tam := fuente.get_multiline_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, ancho, 12, 4)
		var caja_alto := tam.y + 4
		var arriba := fondo - caja_alto
		if arriba < y:
			break
		var x := w - tam.x - 10 if mio else 4.0
		var caja := Rect2(x - 2, arriba, tam.x + 6, caja_alto)
		if mio:
			draw_rect(caja, TINTA)
		else:
			draw_rect(caja, TINTA, false, 1.0)
		draw_multiline_string(fuente, Vector2(x + 1, arriba + 11), texto, HORIZONTAL_ALIGNMENT_LEFT, ancho, 12, 4, VERDE if mio else TINTA)
		if mio:
			var marca := "..." if m["estado"] == "pendiente" else "ok"
			_texto(marca, Vector2(caja.position.x - fuente.get_string_size(marca, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x - 2, fondo - 2), 10)
		fondo = arriba - 3
		i -= 1
	if mensajes.is_empty():
		_texto_centrado("(no messages)", Vector2(w / 2, y + 30), 13)
	draw_line(Vector2(0, abajo + 1), Vector2(w, abajo + 1), TINTA, 1.0)
	_filas(w, abajo + 3, h - 16.0)


func _llamada(w: float, h: float) -> void:
	var y := _barra_titulo(w, str(vista.get("titulo", "")))
	var estado := str(vista.get("estado_llamada", ""))
	var t := Time.get_ticks_msec() / 1000.0
	var centro := Vector2(w / 2, y + 36)
	# Auricular grande; al sonar se sacude y echa ondas
	var sacude := 0.0
	if estado in ["llamando", "entrante"]:
		sacude = sin(t * 30.0) * 2.0 if fmod(t, 1.2) < 0.6 else 0.0
		for k in 3:
			var radio := 16.0 + fmod(t * 20.0 + k * 8.0, 24.0)
			draw_arc(centro, radio, -0.9, 0.9, 8, TINTA, 1.0)
			draw_arc(centro, radio, PI - 0.9, PI + 0.9, 8, TINTA, 1.0)
	draw_set_transform(centro + Vector2(sacude, 0), 0.0, Vector2(1.6, 1.6))
	_icono("llamar", Vector2.ZERO, TINTA, [])
	draw_set_transform(Vector2.ZERO)
	_texto_centrado(str(vista.get("linea1", "")), Vector2(w / 2, y + 74), 16)
	_texto_centrado(str(vista.get("linea2", "")), Vector2(w / 2, y + 88), 13)
	if str(vista.get("linea3", "")) != "":
		draw_multiline_string(fuente, Vector2(4, y + 102), str(vista["linea3"]), HORIZONTAL_ALIGNMENT_CENTER, w - 8, 11, 3, TINTA)
	var ops: Array = vista.get("opciones", [])
	_filas(w, h - 16.0 - ops.size() * 15.0 - 1.0, h - 16.0)


## Las "teclas blandas" de abajo: qué hace cada tecla en esta pantalla.
func _teclas_bajo(w: float, h: float) -> void:
	draw_line(Vector2(0, h - 15), Vector2(w, h - 15), TINTA, 1.0)
	var izq := str(vista.get("tecla_izq", "0 Back"))
	var der := str(vista.get("tecla_der", "Enter OK"))
	_texto(izq, Vector2(3, h - 4), 11)
	_texto_derecha(der, Vector2(w - 3, h - 4), 11)


## Cartel de aviso en mitad de la pantalla (mensaje nuevo, llamada, batería baja, "mapa enviado"…).
func _cartel(w: float, h: float, texto: String, icono: String) -> void:
	var ancho := w - 16
	var tam := fuente.get_multiline_string_size(texto, HORIZONTAL_ALIGNMENT_CENTER, ancho - 8, 13, 4)
	var alto := tam.y + (30.0 if icono != "" else 10.0)
	var caja := Rect2(8, (h - alto) / 2.0 + 6, ancho, alto)
	draw_rect(caja.grow(2), VERDE)
	draw_rect(caja, TINTA, false, 2.0)
	var y := caja.position.y + 4
	if icono != "":
		_icono(icono, Vector2(w / 2, y + 11), TINTA, [])
		y += 24
	draw_multiline_string(fuente, Vector2(caja.position.x + 4, y + 10), texto, HORIZONTAL_ALIGNMENT_CENTER, ancho - 8, 13, 4, TINTA)


func _pantalla_muerta(w: float, h: float) -> void:
	draw_rect(Rect2(0, 0, w, h), Color(0.05, 0.06, 0.05))
	# Pila vacía que parpadea de vez en cuando (como los de verdad)
	if fmod(Time.get_ticks_msec() / 1000.0, 3.0) < 0.4:
		var c := Vector2(w / 2, h / 2)
		draw_rect(Rect2(c.x - 16, c.y - 8, 30, 16), VERDE_OSCURO.darkened(0.5), false, 2.0)
		draw_rect(Rect2(c.x + 14, c.y - 3, 3, 6), VERDE_OSCURO.darkened(0.5))


## Efectos cuando falla: estática con mala señal, gotas y parpadeo si está mojado.
func _fallos(w: float, h: float) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = _semilla
	# Mala señal: puntitos de estática y una banda de interferencia que baja
	var malo := 0.0
	if cel.rayas == 0:
		malo = 1.0
	elif cel.rayas == 1:
		malo = 0.45
	if malo > 0.0:
		for i in int(70 * malo):
			draw_rect(Rect2(r.randf_range(0, w), r.randf_range(16, h), r.randf_range(1, 3), 1), Color(TINTA, r.randf_range(0.25, 0.6)))
		var banda := fmod(Time.get_ticks_msec() / 18.0, h + 30.0) - 15.0
		for k in 5:
			var yy := banda + k * 2.0
			var corrido := r.randf_range(-6, 6) * malo
			draw_line(Vector2(corrido, yy), Vector2(w + corrido, yy), Color(TINTA, 0.12 * malo), 1.0)
			draw_line(Vector2(0, yy + 1), Vector2(w, yy + 1), Color(1, 1, 1, 0.08 * malo), 1.0)
	# Mojado: gotas (más cuanto más mojado), una mancha oscura que corre, y parpadeo
	var hum: float = cel.humedad
	if hum > 0.15:
		var cuantas := int(_gotas.size() * clampf((hum - 0.15) / 0.7, 0.1, 1.0))
		for i in cuantas:
			var g: Array = _gotas[i]
			var p: Vector2 = g[0]
			draw_circle(p, g[1], Color(1, 1, 1, 0.13))
			draw_arc(p, g[1], 0.3, 2.6, 8, Color(TINTA, 0.35), 1.0)
			draw_circle(p + Vector2(-g[1] * 0.35, -g[1] * 0.35), g[1] * 0.25, Color(1, 1, 1, 0.35))
		if hum > 0.35:
			var yy := r.randf_range(20, h - 20)
			draw_rect(Rect2(0, yy, w, r.randf_range(2, 7)), Color(TINTA, 0.25 * hum))
	if cel._parpadeo > 0.0:
		draw_rect(Rect2(0, 0, w, h), Color(0.03, 0.04, 0.03, cel._parpadeo))


# ---------------------------------------------------------------- iconos (dibujados con rayas, 24 x 24)

func _icono(nombre: String, c: Vector2, color: Color, op: Array) -> void:
	match nombre:
		"mensajes":
			var r := Rect2(c.x - 10, c.y - 7, 20, 14)
			draw_rect(r, color, false, 2.0)
			draw_polyline(PackedVector2Array([r.position, Vector2(c.x, c.y + 1), Vector2(r.end.x, r.position.y)]), color, 2.0)
		"contactos":
			draw_circle(c + Vector2(0, -5), 4.5, color)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-9, 9), c + Vector2(-7, 2), c + Vector2(-3, 0), c + Vector2(3, 0), c + Vector2(7, 2), c + Vector2(9, 9)]), color)
		"llamar":
			var puntos := PackedVector2Array()
			for k in 9:
				var a := PI * 0.15 + PI * 0.7 * k / 8.0
				puntos.append(c + Vector2(cos(a) * -9.0, sin(a) * -9.0 + 6.0))
			draw_polyline(puntos, color, 3.0)
			draw_rect(Rect2(c.x - 12, c.y - 1, 6, 5), color)
			draw_rect(Rect2(c.x + 6, c.y - 1, 6, 5), color)
		"ubicacion":
			_pin(c, 1.0, color)
		"mapa":
			var p := PackedVector2Array([c + Vector2(-11, -7), c + Vector2(-4, -9), c + Vector2(4, -7), c + Vector2(11, -9),
				c + Vector2(11, 7), c + Vector2(4, 9), c + Vector2(-4, 7), c + Vector2(-11, 9), c + Vector2(-11, -7)])
			draw_polyline(p, color, 2.0)
			draw_line(c + Vector2(-4, -9), c + Vector2(-4, 7), color, 1.0)
			draw_line(c + Vector2(4, -7), c + Vector2(4, 9), color, 1.0)
			draw_line(c + Vector2(-8, 3), c + Vector2(1, -2), color, 1.0)
		"linterna":
			var encendida := op.size() > 4 and bool(op[4])
			draw_rect(Rect2(c.x - 11, c.y - 3, 11, 6), color)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -3), c + Vector2(5, -6), c + Vector2(5, 6), c + Vector2(0, 3)]), color)
			if encendida:
				for k in [-1, 0, 1]:
					draw_line(c + Vector2(8, k * 4), c + Vector2(12, k * 7), color, 1.5)
		"sonido":
			var modo := str(op[4]) if op.size() > 4 else "timbre"
			if modo == "vibrar":
				_vibrar(c, color, 1.6)
			else:
				_campana(c, modo == "silencio", color, 1.6)
		"cargar":
			draw_rect(Rect2(c.x - 10, c.y - 6, 18, 12), color, false, 2.0)
			draw_rect(Rect2(c.x + 8, c.y - 3, 3, 6), color)
			_rayo(c + Vector2(-1, 0), color, 1.2)
		"bateria":
			draw_rect(Rect2(c.x - 10, c.y - 6, 18, 12), color, false, 2.0)
			draw_rect(Rect2(c.x + 8, c.y - 3, 3, 6), color)
			draw_rect(Rect2(c.x - 8, c.y - 4, 3, 8), color)
		"senal":
			for k in 4:
				draw_rect(Rect2(c.x - 9 + k * 5, c.y + 6 - (3 + k * 3), 3, 3 + k * 3), color, k < 1)
		"alerta":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -10), c + Vector2(11, 8), c + Vector2(-11, 8)]), color)
			draw_rect(Rect2(c.x - 1, c.y - 4, 2, 7), VERDE if color == TINTA else TINTA)


func _campana(c: Vector2, tachada: bool, color := TINTA, escala := 1.0) -> void:
	var s := escala
	draw_colored_polygon(PackedVector2Array([c + Vector2(-3.5, 2.5) * s, c + Vector2(-2.5, -2) * s, c + Vector2(0, -3.5) * s,
		c + Vector2(2.5, -2) * s, c + Vector2(3.5, 2.5) * s]), color)
	draw_rect(Rect2(c + Vector2(-1, 2.5) * s, Vector2(2, 1.5) * s), color)
	if tachada:
		draw_line(c + Vector2(-5, -4) * s, c + Vector2(5, 4.5) * s, color, 1.5)


func _vibrar(c: Vector2, color := TINTA, escala := 1.0) -> void:
	var s := escala
	draw_rect(Rect2(c + Vector2(-2, -4) * s, Vector2(4, 8) * s), color, false, 1.0)
	for lado in [-1, 1]:
		draw_polyline(PackedVector2Array([c + Vector2(lado * 4, -3) * s, c + Vector2(lado * 5.5, -1) * s, c + Vector2(lado * 4, 1) * s, c + Vector2(lado * 5.5, 3) * s]), color, 1.0)


func _sol(c: Vector2, color := TINTA) -> void:
	draw_circle(c, 2.0, color)
	for k in 8:
		var a := TAU * k / 8.0
		draw_line(c + Vector2(cos(a), sin(a)) * 3.0, c + Vector2(cos(a), sin(a)) * 4.5, color, 1.0)


func _rayo(c: Vector2, color := TINTA, escala := 1.0) -> void:
	var s := escala
	draw_colored_polygon(PackedVector2Array([c + Vector2(1, -5) * s, c + Vector2(-3, 1) * s, c + Vector2(0, 1) * s,
		c + Vector2(-1, 5) * s, c + Vector2(3, -1) * s, c + Vector2(0, -1) * s]), color)


func _pin(c: Vector2, escala := 1.0, color := TINTA) -> void:
	var s := escala
	draw_circle(c + Vector2(0, -3) * s, 6.5 * s, color)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-5.5, 0) * s, c + Vector2(5.5, 0) * s, c + Vector2(0, 10) * s]), color)
	draw_circle(c + Vector2(0, -3) * s, 2.5 * s, VERDE if color == TINTA else TINTA)
