extends Control
## Iconos sencillos dibujados con formas (sin imágenes): corazón, lata, gota, rayo, mochila,
## sol, luna, nube, lluvia, tormenta, niebla, pistola y linterna.
## Se usan en el HUD. Para cambiar el icono basta con cambiar "tipo".

var tipo := "corazon":
	set(v):
		if v == tipo:
			return  # (igual que antes: no hace falta dibujarlo de nuevo)
		tipo = v
		queue_redraw()
var color := Color.WHITE:
	set(v):
		if v == color:
			return
		color = v
		queue_redraw()


func _init(p_tipo := "corazon", p_color := Color.WHITE, tam := 22.0) -> void:
	tipo = p_tipo
	color = p_color
	custom_minimum_size = Vector2(tam, tam)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var t := minf(size.x, size.y)
	var c := size / 2.0
	var sombra := Color(0, 0, 0, 0.55)
	# Primero la sombra (un poco desplazada) y luego el icono
	for capa in 2:
		var col := sombra if capa == 0 else color
		var o := Vector2(1.5, 1.5) if capa == 0 else Vector2.ZERO
		_dibujar(tipo, c + o, t, col)


func _dibujar(que: String, c: Vector2, t: float, col: Color) -> void:
	var u := t / 22.0  # unidad: así todo escala con el tamaño
	match que:
		"corazon":
			draw_circle(c + Vector2(-4.5, -3) * u, 5.2 * u, col)
			draw_circle(c + Vector2(4.5, -3) * u, 5.2 * u, col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-9.6, -1.5) * u, c + Vector2(9.6, -1.5) * u, c + Vector2(0, 9.5) * u]), col)
		"lata":
			draw_rect(Rect2(c + Vector2(-6, -7) * u, Vector2(12, 15) * u), col)
			var hueco := Color(0, 0, 0, 0.35 * col.a)
			draw_rect(Rect2(c + Vector2(-6, -3) * u, Vector2(12, 6) * u), hueco)
			draw_line(c + Vector2(-6, -7.5) * u, c + Vector2(6, -7.5) * u, col, 2.0 * u)
		"gota":
			draw_circle(c + Vector2(0, 3) * u, 6.2 * u, col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-5.6, 0.5) * u, c + Vector2(0, -9.5) * u, c + Vector2(5.6, 0.5) * u]), col)
		"rayo":
			draw_colored_polygon(PackedVector2Array([c + Vector2(2, -10) * u, c + Vector2(-6, 1.5) * u, c + Vector2(-0.5, 1.5) * u,
				c + Vector2(-2.5, 10) * u, c + Vector2(6, -2) * u, c + Vector2(0.5, -2) * u]), col)
		"mochila":
			draw_arc(c + Vector2(0, -6) * u, 3.5 * u, PI, TAU, 10, col, 2.0 * u)  # asa
			draw_colored_polygon(PackedVector2Array([c + Vector2(-6, -6) * u, c + Vector2(6, -6) * u, c + Vector2(8, 9) * u, c + Vector2(-8, 9) * u]), col)
			var oscuro := Color(0, 0, 0, 0.35 * col.a)
			draw_rect(Rect2(c + Vector2(-5, -6) * u, Vector2(10, 5) * u), oscuro)  # tapa
			draw_rect(Rect2(c + Vector2(-4, 3) * u, Vector2(8, 4) * u), oscuro)  # bolsillo
		"sol":
			draw_circle(c, 5.5 * u, col)
			for i in 8:
				var a := i * TAU / 8.0
				draw_line(c + Vector2.from_angle(a) * 7.5 * u, c + Vector2.from_angle(a) * 10.5 * u, col, 2.0 * u)
		"luna":
			# Media luna: arco de fuera (ancho) y arco de dentro (estrecho), los dos por la izquierda
			var puntos := PackedVector2Array()
			for k in 17:
				var a := -PI / 2 - k * PI / 16.0
				puntos.append(c + Vector2(cos(a) * 8.5 + 1.5, sin(a) * 9.0) * u)
			for k in range(15, 0, -1):
				var a := -PI / 2 - k * PI / 16.0
				puntos.append(c + Vector2(cos(a) * 2.0 + 1.5, sin(a) * 8.0) * u)
			draw_colored_polygon(puntos, col)
		"nube":
			_nube(c, u, col)
		"lluvia":
			_nube(c + Vector2(0, -3) * u, u, col)
			for x in [-5, 0, 5]:
				draw_line(c + Vector2(x, 5) * u, c + Vector2(x - 2, 10) * u, col, 1.8 * u)
		"tormenta":
			_nube(c + Vector2(0, -3) * u, u, col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(1, 3) * u, c + Vector2(-3, 8) * u, c + Vector2(0, 8) * u,
				c + Vector2(-2, 12) * u, c + Vector2(4, 6) * u, c + Vector2(1, 6) * u]), Color(1, 0.85, 0.3, col.a))
		"niebla":
			for i in 4:
				var y := -6 + i * 4.2
				draw_line(c + Vector2(-9 + (i % 2) * 2, y) * u, c + Vector2(9 - (i % 2) * 3, y) * u, col, 2.2 * u)
		"pistola":
			draw_rect(Rect2(c + Vector2(-9, -5) * u, Vector2(17, 5) * u), col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(1, 0) * u, c + Vector2(7, 0) * u, c + Vector2(5, 9) * u, c + Vector2(0, 9) * u]), col)
		"linterna":
			draw_rect(Rect2(c + Vector2(-9, -2.5) * u, Vector2(11, 5) * u), col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(2, -2.5) * u, c + Vector2(7, -5) * u, c + Vector2(7, 5) * u, c + Vector2(2, 2.5) * u]), col)


func _nube(c: Vector2, u: float, col: Color) -> void:
	draw_circle(c + Vector2(-4.5, 1) * u, 4.5 * u, col)
	draw_circle(c + Vector2(1, -2) * u, 6 * u, col)
	draw_circle(c + Vector2(6, 1.5) * u, 4 * u, col)
	draw_rect(Rect2(c + Vector2(-4.5, 1.5) * u, Vector2(10.5, 4) * u), col)
