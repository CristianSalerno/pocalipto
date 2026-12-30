extends Control
## Una casilla de la ventana de inventario. Se dibuja sola a partir de "d" y se reutiliza (no se crean nuevas al
## refrescar). Modos: "ranura" (alrededor del personaje), "arma" (ranura ancha), "carta" (mochila y ropa),
## "fila" (lista de armas) y "receta".
##   d: id, nombre, icono, silueta, rotulo, cantidad, estado (-1 = no tiene), marca, apagada, dato, barras, piezas

signal mirada(casilla: Control)
signal dejada(casilla: Control)
signal pulsada(casilla: Control, doble: bool)
signal opciones(casilla: Control)

const G := preload("res://scripts/hud/inventario/gusto.gd")

var ventana: CanvasLayer
var modo := "carta"
var d := {}
var _encima := false
var _brillo := 0.0  # destello al poner algo
var _caja := G.caja(G.CASILLA, G.BORDE, 1, 0)


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_PASS   # la rueda sigue deslizando la lista
	set_process(false)
	mouse_entered.connect(func(): _encima = true; queue_redraw(); mirada.emit(self))
	mouse_exited.connect(func(): _encima = false; queue_redraw(); dejada.emit(self))
	focus_entered.connect(func(): queue_redraw(); mirada.emit(self))
	focus_exited.connect(queue_redraw)


func poner(datos: Dictionary) -> void:
	if modo in ["ranura", "arma"] and datos.get("nombre", "") != d.get("nombre", "") and datos.get("nombre", "") != "" and not d.is_empty():
		_brillo = 1.0
		set_process(true)
	d = datos
	var icono: Texture2D = d.get("icono")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if icono and icono.get_width() <= 64 else CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	queue_redraw()


func _process(delta: float) -> void:
	_brillo = maxf(0.0, _brillo - delta * 2.6)
	set_process(_brillo > 0.0)
	queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_LEFT:
			grab_focus()
			pulsada.emit(self, e.double_click)
		elif e.button_index == MOUSE_BUTTON_RIGHT:
			grab_focus()
			accept_event()
			opciones.emit(self)


func _get_drag_data(_p: Vector2) -> Variant:
	var dato: Dictionary = ventana.arrastrar(d.get("id", ""))
	if dato.is_empty():
		return null
	var caja := Control.new()
	var foto := TextureRect.new()
	foto.texture = d.get("icono")
	foto.texture_filter = texture_filter
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	foto.size = Vector2(76, 76)
	foto.position = -foto.size * 0.5
	caja.add_child(foto)
	set_drag_preview(caja)
	return dato


func _can_drop_data(_p: Vector2, dato: Variant) -> bool:
	return ventana.vale_en(d.get("id", ""), dato)


func _drop_data(_p: Vector2, dato: Variant) -> void:
	ventana.soltar_en(d.get("id", ""), dato)


func _draw() -> void:
	if d.is_empty():
		return
	var vacia: bool = d.get("nombre", "") == ""
	var apagada: bool = d.get("apagada", false)
	var elegida := has_focus()
	var recibe: bool = get_viewport().gui_is_dragging() and modo in ["ranura", "arma"] and ventana.vale_en(d["id"], get_viewport().gui_get_drag_data())
	_caja.bg_color = G.HUECO if vacia else (G.CASILLA_CLARA if _encima or elegida else G.CASILLA)
	_caja.border_color = G.MEJOR if recibe else (G.SELLO if elegida else (G.TENUE if _encima else Color.TRANSPARENT))
	_caja.set_border_width_all(2 if elegida or recibe else 1)
	draw_style_box(_caja, Rect2(Vector2.ZERO, size))
	if not (elegida or recibe or _encima):
		G.cupon(self, Rect2(Vector2.ONE * 0.5, size - Vector2.ONE), G.BORDE)
	var foto := _foto()
	if not vacia:
		draw_rect(foto, G.FOTO)
	if d.get("marca", false) and modo in ["carta", "fila"]:
		draw_colored_polygon(PackedVector2Array([Vector2(size.x - 26, 1), Vector2(size.x - 1, 1), Vector2(size.x - 1, 26)]), G.ROJO)
		G.estrella(self, Vector2(size.x - 9, 9.5), 5.5, G.CREMA)
	if not vacia and size.x > 4.0 and size.y > 4.0:
		var lado := minf(foto.size.x, foto.size.y) * 1.2
		G.halo(self, Rect2(foto.get_center() - Vector2.ONE * lado * 0.5, Vector2.ONE * lado).intersection(foto), 0.3)
	match modo:
		"ranura": _ranura(vacia)
		"arma": _arma(vacia)
		"carta": _carta(apagada)
		"fila": _fila()
		"receta": _receta(apagada)
	if _brillo > 0.0:
		draw_rect(Rect2(Vector2.ONE * 2, size - Vector2.ONE * 4), Color(G.SELLO, 0.4 * _brillo))


## La foto pegada en el cupón: fondo oscuro, que los objetos se dibujaron para verse así.
func _foto() -> Rect2:
	match modo:
		"ranura": return Rect2(5, 18, size.x - 10, size.y - 25)
		"arma": return Rect2(5, 18, size.x - 10, size.y - 39)
		"carta": return Rect2(6, 6, size.x - 12, size.y - 39)
		"fila": return Rect2(5, 5, 106, size.y - 10)
	return Rect2(6, 5, 54, size.y - 10)


func _estado(r: Rect2) -> void:
	var e: float = d.get("estado", -1.0)
	if e >= 0.0:
		G.barra(self, r, e, G.MEJOR if e > 0.6 else (G.REGULAR if e > 0.3 else G.PEOR))


func _ranura(vacia: bool) -> void:
	var r := _foto().grow(-4)
	if vacia:
		G.icono(self, d.get("silueta"), r, Color(0.36, 0.28, 0.18, 0.3))
	else:
		G.icono(self, d.get("icono"), r)
	G.escribir(self, G.letra(), d["rotulo"], 6, 14, 11, G.APAGADO if vacia else G.TENUE)
	if d.get("dato", "") != "":
		G.escribir(self, G.letra(), d["dato"], size.x - 9, size.y - 12, 11, G.CREMA, 1)
	_estado(Rect2(5, size.y - 5, size.x - 10, 2.5))


func _arma(vacia: bool) -> void:
	var r := _foto().grow(-2)
	if vacia:
		G.icono(self, d.get("silueta"), r, Color(0.36, 0.28, 0.18, 0.3))
	else:
		G.icono(self, d.get("icono"), r)
	G.escribir(self, G.letra(), d["rotulo"], 7, 14, 11, G.APAGADO if vacia else G.TENUE)
	if d.get("en_mano", false):
		_caja.border_color = G.SELLO
		draw_rect(Rect2(1, size.y - 3, size.x - 2, 3), G.SELLO)
	if vacia:
		return
	var dato: String = d.get("dato", "")
	var w := 0.0
	if dato != "":
		w = G.escribir(self, G.letra(), dato, size.x - 7, size.y - 8, 12, G.SELLO, 1) + 8.0
	var nombre: String = d["nombre"]
	if G.letra().get_string_size(nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x > size.x - 14 - w:
		nombre = nombre.get_slice(" ", 0)   # "Edinstvo assault rifle" -> "Edinstvo"
	G.escribir(self, G.letra(), G.corto(G.letra(), nombre, 12, size.x - 14 - w), 7, size.y - 8, 12, G.TINTA)


func _carta(apagada: bool) -> void:
	var tinte := Color(1, 1, 1, 0.4) if apagada else Color.WHITE
	G.icono(self, d.get("icono"), _foto().grow(-3), tinte)
	var f := G.letra()
	# el nombre, en una línea o en dos
	var palabras: PackedStringArray = String(d["nombre"]).split(" ")
	var uno := ""
	var dos := ""
	for p in palabras:
		var junto := (uno + " " + p).strip_edges()
		if dos == "" and (uno == "" or f.get_string_size(junto, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x <= size.x - 10):
			uno = junto
		else:
			dos = (dos + " " + p).strip_edges()
	var y := size.y - 20 if dos != "" else size.y - 13
	G.escribir(self, f, G.corto(f, uno, 12, size.x - 8), size.x * 0.5, y, 12, G.TINTA, 0)
	if dos != "":
		G.escribir(self, f, G.corto(f, dos, 12, size.x - 8), size.x * 0.5, size.y - 7, 12, G.TINTA, 0)
	var n: int = d.get("cantidad", 1)
	if n > 1:
		var t := "×%d" % n
		var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_rect(Rect2(size.x - w - 15, 6, w + 9, 18), G.CASILLA)
		G.escribir(self, f, t, size.x - 10, 20, 13, G.SELLO, 1)
	_estado(Rect2(8, size.y - 4.5, size.x - 16, 2.5))


func _fila() -> void:
	G.icono(self, d.get("icono"), _foto().grow(-3))
	var f := G.letra()
	var x := 120.0
	G.escribir(self, f, G.corto(f, d["nombre"], 15, size.x - x - 30), x, 23, 15, G.TINTA)
	var y := 41.0
	for b in d.get("barras", []):   # [rótulo, 0..1, color, texto]
		G.escribir(self, f, b[0], x, y + 4, 11, G.TENUE)
		G.barra(self, Rect2(x + 54, y - 3, 84, 5), b[1], b[2])
		G.escribir(self, f, b[3], x + 146, y + 4, 11, G.TINTA)
		y += 16.0
	if d.get("dato", "") != "":
		G.escribir(self, f, d["dato"], size.x - 12, 49, 17, G.SELLO, 1)
	if d.get("rotulo", "") != "":
		G.escribir(self, f, d["rotulo"], size.x - 12, 66, 11, G.MEJOR if d.get("en_mano", false) else G.TENUE, 1)


func _receta(apagada: bool) -> void:
	G.icono(self, d.get("icono"), _foto().grow(-3), Color(1, 1, 1, 0.45) if apagada else Color.WHITE)
	var f := G.letra()
	var n: int = d.get("cantidad", 1)
	G.escribir(self, f, G.corto(f, d["nombre"] + (" ×%d" % n if n > 1 else ""), 15, size.x - 180), 68, 24, 15, G.TENUE if apagada else G.TINTA)
	var x := 68.0
	for p in d.get("piezas", []):   # [icono, tengo, pido]
		G.icono(self, p[0], Rect2(x, 32, 20, 20))
		x += 23.0 + G.escribir(self, f, "%d/%d" % [p[1], p[2]], x + 23, 47, 12, G.MEJOR if p[1] >= p[2] else G.PEOR) + 11.0
	if d.get("dato", "") != "":
		G.escribir(self, f, d["dato"], size.x - 12, 24, 12, G.PEOR if apagada else G.MEJOR, 1)
