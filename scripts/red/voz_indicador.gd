## El aviso de la voz en pantalla (P3-85): un micrófono rojo con "TALKING" mientras transmites, apagadito cuando el
## micrófono está abierto pero nadie te oye, y los nombres de quienes hablan. Lo maneja scripts/red/red_voz.gd.
extends CanvasLayer

const Papel = preload("res://scripts/hud/estilo_papel.gd")

var transmite := false
var abierto := false
var nivel := 0.0
var destino := ""  # "nearby", "phone"...
var hablan: Array[String] = []
var _lienzo: Control


func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	_lienzo = Control.new()
	_lienzo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lienzo.draw.connect(_dibujar)
	add_child(_lienzo)


func refrescar() -> void:
	visible = transmite or abierto or not hablan.is_empty()
	if visible:
		_lienzo.queue_redraw()


func texto() -> String:
	return "TALKING  ·  " + destino if transmite else ""


func _dibujar() -> void:
	var letra := Papel.fuente(Papel.FUENTE_HUD)
	var centro := Vector2(_lienzo.size.x * 0.5, 66.0)  # bajo el ojo del sigilo y sobre los títulos
	if transmite:
		var t := texto()
		var ancho := letra.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		var caja := Rect2(centro.x - ancho * 0.5 - 30.0, centro.y - 17.0, ancho + 46.0, 34.0)
		_lienzo.draw_rect(caja, Papel.MANCHA)
		_microfono(Vector2(caja.position.x + 17.0, centro.y), Papel.PELIGRO)
		_lienzo.draw_string(letra, Vector2(caja.position.x + 34.0, centro.y + 6.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Papel.TINTA_CLARA)
		_lienzo.draw_rect(Rect2(caja.position.x, caja.end.y - 3.0, caja.size.x * clampf(nivel * 4.0, 0.0, 1.0), 3.0), Papel.PELIGRO)
	elif abierto:
		_microfono(centro, Papel.TINTA_TENUE)
	for i in hablan.size():
		# Quién habla: a la izquierda, para no tapar los títulos del centro
		var ancho := letra.get_string_size(hablan[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		var y := 84.0 + i * 26.0
		_lienzo.draw_rect(Rect2(18.0, y - 17.0, ancho + 34.0, 23.0), Papel.MANCHA)
		_lienzo.draw_circle(Vector2(29.0, y - 5.0), 4.0, Papel.PELIGRO)
		_lienzo.draw_string(letra, Vector2(42.0, y), hablan[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Papel.TINTA_CLARA)


func _microfono(c: Vector2, color: Color) -> void:
	_lienzo.draw_circle(c + Vector2(0, -6), 4.0, color)
	_lienzo.draw_rect(Rect2(c.x - 4.0, c.y - 6.0, 8.0, 7.0), color)
	_lienzo.draw_circle(c + Vector2(0, 1), 4.0, color)
	_lienzo.draw_arc(c, 8.0, 0.15, PI - 0.15, 12, color, 1.6)
	_lienzo.draw_line(c + Vector2(0, 8), c + Vector2(0, 12), color, 1.6)
	_lienzo.draw_line(c + Vector2(-4, 12), c + Vector2(4, 12), color, 1.6)
