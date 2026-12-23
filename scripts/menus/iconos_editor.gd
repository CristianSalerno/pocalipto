extends Control
## Los dibujitos del editor de personajes, hechos con líneas (sin imágenes).

var icono := ""
var color := Color.WHITE:
	set(v):
		color = v
		queue_redraw()


func _init(cual := "", lado := 22.0) -> void:
	icono = cual
	custom_minimum_size = Vector2(lado, lado)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var e := minf(size.x, size.y) / 24.0   # todo está pensado en un cuadro de 24
	draw_set_transform((size - Vector2(24, 24) * e) * 0.5, 0.0, Vector2(e, e))
	match icono:
		"Body":
			draw_circle(Vector2(12, 5), 3.6, color, true, -1.0, true)
			_forma([5, 11, 19, 11, 17.5, 17, 16, 17, 15.5, 23, 8.5, 23, 8, 17, 6.5, 17])
		"Face":
			draw_arc(Vector2(12, 12), 9.5, 0, TAU, 28, color, 2.2, true)
			draw_circle(Vector2(8.5, 10), 1.6, color, true, -1.0, true)
			draw_circle(Vector2(15.5, 10), 1.6, color, true, -1.0, true)
			draw_arc(Vector2(12, 12.5), 5, 0.4, PI - 0.4, 12, color, 2.0, true)
		"Features":
			_linea([13, 2, 11, 9, 7, 15, 9, 18.5, 15, 18, 16.5, 15])
			_linea([9, 22, 16, 22])
		"Hair":
			_linea([3, 6, 21, 6])
			for x in [4, 8, 12, 16, 20]:
				_linea([x, 6, x, 18])
		"Clothes":
			_forma([8, 3, 16, 3, 23, 8, 20, 12.5, 17.5, 11, 17.5, 22, 6.5, 22, 6.5, 11, 4, 12.5, 1, 8])
		"Style":
			_linea([12, 21, 3, 11, 4, 5, 9, 4, 12, 8, 15, 4, 20, 5, 21, 11, 12, 21])
			_linea([5, 21, 19, 3])
		"Extras":
			_forma([5, 14, 6, 7, 10, 4, 14, 4, 18, 7, 19, 14])
			_linea([2, 16, 22, 16])
		"Winter":   # copo de nieve
			for i in 3:
				var h := Vector2.from_angle(PI / 6.0 + i * PI / 3.0)
				_linea([12 - h.x * 10, 12 - h.y * 10, 12 + h.x * 10, 12 + h.y * 10])
				for lado in [-1.0, 1.0]:
					var p: Vector2 = Vector2(12, 12) + h * 6.0 * lado
					for g in [-0.9, 0.9]:
						var q: Vector2 = p + (h * lado).rotated(g) * 3.6
						_linea([p.x, p.y, q.x, q.y])
		"dado":
			_linea([4, 4, 20, 4, 20, 20, 4, 20, 4, 4])
			for p in [Vector2(8, 8), Vector2(16, 8), Vector2(12, 12), Vector2(8, 16), Vector2(16, 16)]:
				draw_circle(p, 1.8, color, true, -1.0, true)
		"candado", "abierto":
			_forma([5, 11, 19, 11, 19, 21, 5, 21])
			var x := 12.0 if icono == "candado" else 17.0
			draw_arc(Vector2(x, 10), 4.6, PI, TAU, 14, color, 2.2, true)
		"mas":
			_linea([12, 5, 12, 19])
			_linea([5, 12, 19, 12])
		"ninguno":
			draw_arc(Vector2(12, 12), 8, 0, TAU, 28, color, 2.0, true)
			_linea([6.4, 17.6, 17.6, 6.4])


func _forma(n: Array) -> void:
	draw_colored_polygon(_puntos(n), color)


func _linea(n: Array) -> void:
	draw_polyline(_puntos(n), color, 2.2, true)


func _puntos(n: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in range(0, n.size(), 2):
		p.append(Vector2(n[i], n[i + 1]))
	return p
