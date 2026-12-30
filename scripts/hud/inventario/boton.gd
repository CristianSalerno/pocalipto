extends Control
## Botón dibujado de la ventana de inventario: pestaña, filtro o acción (con su tecla al lado).

signal pulsado

const G := preload("res://scripts/hud/inventario/gusto.gd")

var modo := "accion"  # "pestana", "filtro" o "accion"
var texto := ""
var tecla := ""
var activo := false
var principal := false
var peligro := false
var _encima := false
var _caja := G.caja(G.CASILLA, G.BORDE, 1, 0)


func _init() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(func(): _encima = true; queue_redraw())
	mouse_exited.connect(func(): _encima = false; queue_redraw())


func poner(p_texto: String, p_tecla := "", p_activo := false) -> void:
	texto = p_texto
	tecla = p_tecla
	activo = p_activo
	queue_redraw()


func ancho() -> float:
	var f := G.titulo() if modo == "pestana" else G.letra()
	var w := f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 23 if modo == "pestana" else 13).x
	return w + (44.0 if modo == "pestana" else 22.0)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		pulsado.emit()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	match modo:
		"pestana":
			var color := G.SELLO if activo else (Color.WHITE if _encima else Color(G.CREMA, 0.72))  # van sobre la banda roja
			if activo:
				_caja.bg_color = G.PAPEL
				_caja.set_border_width_all(0)
				_caja.set_corner_radius_all(0)
				draw_style_box(_caja, r)
			var w := G.titulo().get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x
			var x := (size.x - w - (18.0 if tecla != "" else 0.0)) * 0.5
			if tecla != "":
				G.escribir(self, G.letra(), tecla, x, size.y * 0.5 + 4.0, 12, Color(color, 0.65))
				x += 18.0
			G.escribir(self, G.titulo(), texto, x, size.y * 0.5 + 8.0, 23, color)
		"filtro":
			_caja.bg_color = G.SELLO if activo else (G.CASILLA_CLARA if _encima else G.CASILLA)
			_caja.border_color = G.SELLO if activo else G.BORDE
			draw_style_box(_caja, r)
			G.escribir(self, G.letra(), texto, size.x * 0.5, size.y * 0.5 + 4.5, 13, G.CREMA if activo else G.TINTA, 0)
		_:
			var fondo := G.ROJO if principal else G.CASILLA
			_caja.bg_color = fondo.lightened(0.12) if _encima else fondo
			_caja.border_color = G.SELLO if _encima else (Color(1, 1, 1, 0.0) if principal else G.BORDE)
			draw_style_box(_caja, r)
			var x := 10.0
			if tecla != "":
				x += G.tecla(self, tecla, x, size.y * 0.5) + 9.0
			G.escribir(self, G.letra(), G.corto(G.letra(), texto, 14, size.x - x - 6.0), x, size.y * 0.5 + 5.0, 14, G.CREMA if principal else (G.PEOR if peligro else G.TINTA))
