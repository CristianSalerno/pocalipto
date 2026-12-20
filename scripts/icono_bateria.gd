extends Control
## BATERÍA DE LA BICI ELÉCTRICA (iconito chico arriba, al lado del ojo del sigilo): una pila dibujada
## a mano que se va vaciando, con el número chiquito al lado. Solo se ve cuando vas en una eléctrica.
##   - Verde con mucha batería, amarilla a la mitad, roja casi vacía (y parpadea por debajo del 10 %).
##   - Vacía: pila gris tachada (vas a pierna).

var mundo: Node
var _nivel := 1.0  # lo que se ve dibujado (va detrás del valor de verdad, suave)
var _por_ciento := 100


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(70, 36)


func _process(delta: float) -> void:
	var b: Node = mundo.get("bici_actual") if mundo else null
	visible = b != null and b.get("tipo") == "ebike"
	if not visible:
		return
	# Arriba en el centro, a la derecha del ojo del sigilo
	position = Vector2(get_viewport_rect().size.x * 0.5 + 24.0, 10.0)
	var bateria: float = b.bateria
	_por_ciento = ceili(bateria) if bateria > 0.0 else 0
	_nivel = lerpf(_nivel, clampf(bateria / 100.0, 0.0, 1.0), 1.0 - exp(-8.0 * delta))
	queue_redraw()


func _draw() -> void:
	var c := Vector2(18, 18)
	# Fondo redondo oscuro, como el del ojo
	draw_circle(c, 16.0, Color(0.08, 0.07, 0.06, 0.6))
	var color := Color(0.95, 0.3, 0.25).lerp(Color(1.0, 0.85, 0.35), clampf((_nivel - 0.1) * 5.0, 0.0, 1.0))
	color = color.lerp(Color(0.45, 0.9, 0.45), clampf((_nivel - 0.35) * 4.0, 0.0, 1.0))
	if _por_ciento == 0:
		color = Color(0.55, 0.55, 0.55)
	elif _por_ciento < 10 and int(Time.get_ticks_msec() / 400) % 2 == 0:
		color = color.darkened(0.6)
	# La pila: cuerpo, borne y relleno
	var cuerpo := Rect2(c + Vector2(-10, -5.5), Vector2(18, 11))
	draw_rect(cuerpo, color, false, 1.5, true)
	draw_rect(Rect2(c + Vector2(8.5, -2.5), Vector2(2.5, 5)), color, true)
	if _nivel > 0.001:
		draw_rect(Rect2(cuerpo.position + Vector2(2, 2), Vector2(14.0 * _nivel, 7)), color, true)
	if _por_ciento == 0:
		draw_line(c + Vector2(-11, 7), c + Vector2(11, -7), color, 1.5, true)
	# El número chiquito al lado
	var fuente := ThemeDB.fallback_font
	draw_string(fuente, Vector2(38, 23), "%d%%" % _por_ciento, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(color, 0.95))
