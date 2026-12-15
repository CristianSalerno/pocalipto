extends Control
## Flecha del tutorial: señala adónde ir (0 = hacia arriba de la pantalla) y pone los metros.

var angulo := 0.0:
	set(v):
		angulo = v
		queue_redraw()
var distancia := 0.0


func _draw() -> void:
	var c := Vector2(size.x / 2.0, 22)
	var puntos := PackedVector2Array([Vector2(0, -18), Vector2(13, 8), Vector2(0, 2), Vector2(-13, 8)])
	var girados := PackedVector2Array()
	var sombra := PackedVector2Array()
	for p in puntos:
		girados.append(c + p.rotated(angulo))
		sombra.append(c + p.rotated(angulo) + Vector2(2, 2))
	draw_colored_polygon(sombra, Color(0, 0, 0, 0.5))
	draw_colored_polygon(girados, Color(1.0, 0.82, 0.25))
	draw_polyline(girados + PackedVector2Array([girados[0]]), Color(0.1, 0.08, 0.05), 2.0)
	draw_string(get_theme_default_font(), Vector2(0, 54), "%d m" % roundi(distancia), HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Color(1, 1, 1, 0.9))
