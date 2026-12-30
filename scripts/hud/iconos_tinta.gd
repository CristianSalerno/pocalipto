extends RefCounted
## ICONOS DEL HUD NUEVO, dibujados con código (sin imágenes nuevas) en el estilo "tinta" de
## scripts/hud/estilo_papel.gd. Todos se dibujan centrados en "c" y caben en un cuadrado de lado "t".
## Los que ya tienen dibujo en SVG (salud, hambre, sed, energía, mochila, pistola, linterna,
## en assets/hud/tinta/) se pintan con su textura: pide el tipo "svg:salud", "svg:sed"...
##
## Uso:  Iconos.dibujar(self, "trebol", Vector2(20, 20), 22.0, color)
## Para añadir un icono nuevo: un caso más en el "match" de dibujar().

const Estilo = preload("res://scripts/hud/estilo_papel.gd")

static var _texturas := {}


## Textura SVG de assets/hud/tinta/ (se carga una sola vez).
static func textura(nombre: String) -> Texture2D:
	if not _texturas.has(nombre):
		var ruta := "res://assets/hud/tinta/%s.svg" % nombre
		_texturas[nombre] = load(ruta) if ResourceLoader.exists(ruta) else null
	return _texturas[nombre]


static func dibujar(l: CanvasItem, tipo: String, c: Vector2, t: float, col: Color) -> void:
	var u := t / 22.0  # unidad: todo escala con el tamaño
	if tipo.begins_with("svg:"):
		var tex := textura(tipo.substr(4))
		if tex:
			l.draw_texture_rect(tex, Rect2(c - Vector2(t, t) * 0.5, Vector2(t, t)), false, Color(1, 1, 1, col.a))
		return
	var g := 1.8 * u  # grosor del trazo
	match tipo:
		"trebol":  # trébol de radiación: tres aspas y un punto
			for k in 3:
				var a0 := deg_to_rad(-90.0 - 30.0 + k * 120.0)
				var puntos := PackedVector2Array([c + Vector2.from_angle(a0 + deg_to_rad(30.0)) * 2.6 * u])
				for i in 7:
					puntos.append(c + Vector2.from_angle(a0 + deg_to_rad(60.0) * i / 6.0) * 9.5 * u)
				l.draw_colored_polygon(puntos, col)
			l.draw_circle(c, 2.0 * u, col)
		"gota":
			l.draw_circle(c + Vector2(0, 3) * u, 5.5 * u, col)
			l.draw_colored_polygon(PackedVector2Array([c + Vector2(-5.0, 1.0) * u, c + Vector2(0, -9) * u, c + Vector2(5.0, 1.0) * u]), col)
			l.draw_arc(c + Vector2(0, 3) * u, 3.0 * u, 2.3, 3.3, 5, Color(1, 1, 1, 0.6 * col.a), 1.2 * u)
		"secando":  # secándote: gota más chica y tres hilos de vapor que suben
			l.draw_circle(c + Vector2(0, 5) * u, 4.2 * u, col)
			l.draw_colored_polygon(PackedVector2Array([c + Vector2(-3.8, 3.4) * u, c + Vector2(0, -3.5) * u, c + Vector2(3.8, 3.4) * u]), col)
			for x in [-6.0, 0.0, 6.0]:
				var alto := 0.0 if x != 0.0 else -3.0
				l.draw_polyline(PackedVector2Array([c + Vector2(x, -1.5 + alto) * u, c + Vector2(x + 1.6, -3.8 + alto) * u, c + Vector2(x - 0.6, -6.0 + alto) * u, c + Vector2(x + 1.0, -8.0 + alto) * u]), col, g * 0.8, true)
		"cigarro":  # tabaco
			l.draw_line(c + Vector2(-9, 5) * u, c + Vector2(4, 1) * u, col, g * 2.2, true)
			l.draw_line(c + Vector2(5.5, 0.6) * u, c + Vector2(8.5, -0.4) * u, Color("#a8261c"), g * 2.2, true)
			Estilo.trazo(l, c + Vector2(8, -3) * u, c + Vector2(6, -6) * u, col, g * 0.8, 0.4)
			Estilo.trazo(l, c + Vector2(6, -6) * u, c + Vector2(8.5, -10) * u, col, g * 0.8, 0.4)
		"gafas":  # coolness
			for x in [-5.2, 5.2]:
				l.draw_colored_polygon(PackedVector2Array([c + Vector2(x - 4.4, -2.6) * u, c + Vector2(x + 4.4, -2.6) * u, c + Vector2(x + 3.4, 2.8) * u, c + Vector2(x, 4.4) * u, c + Vector2(x - 3.4, 2.8) * u]), col)
				l.draw_line(c + Vector2(x - 2.4, 1.0) * u, c + Vector2(x - 0.2, -1.4) * u, Color(1, 1, 1, 0.6 * col.a), 1.1 * u, true)
			l.draw_line(c + Vector2(-9.8, -2.8) * u, c + Vector2(9.8, -2.8) * u, col, g * 1.3, true)
		"botella":  # borrachera
			var p := PackedVector2Array()
			for q in [[-1.6, -10], [1.6, -10], [1.6, -4], [4.4, -1], [4.4, 10], [-4.4, 10], [-4.4, -1], [-1.6, -4]]:
				p.append(c + Vector2(q[0], q[1]).rotated(0.22) * u)
			Estilo.trazo_forma(l, p, col, g, true, 0.4)
			l.draw_line(c + Vector2(-4.0, 4).rotated(0.22) * u, c + Vector2(4.0, 4).rotated(0.22) * u, col, g * 2.4, true)
		"vaso":  # desayuno: vaso de café en su portavasos, con vapor
			Estilo.trazo_forma(l, PackedVector2Array([c + Vector2(-6, -2) * u, c + Vector2(4, -2) * u, c + Vector2(3.2, 10) * u, c + Vector2(-5.2, 10) * u]), col, g, true, 0.4)
			l.draw_line(c + Vector2(-5.4, 4) * u, c + Vector2(3.6, 4) * u, col, g * 2.4, true)
			l.draw_arc(c + Vector2(4.4, 4) * u, 3.6 * u, -PI / 2.0, PI / 2.0, 8, col, g, true)
			for x in [-3.0, 1.0]:
				Estilo.trazo(l, c + Vector2(x, -4.5) * u, c + Vector2(x + 1.4, -7) * u, col, g * 0.8, 0.4)
				Estilo.trazo(l, c + Vector2(x + 1.4, -7) * u, c + Vector2(x, -10) * u, col, g * 0.8, 0.4)
		"copo":  # frío
			for k in 3:
				var d := Vector2.from_angle(k * PI / 3.0) * 9.0 * u
				Estilo.trazo(l, c - d, c + d, col, g, 0.4)
				for lado in [-1.0, 1.0]:
					var p: Vector2 = c + d * 0.62 * lado
					var dir: Vector2 = d.normalized() * lado
					l.draw_line(p, p + dir.rotated(2.4) * 3.2 * u, col, g * 0.8, true)
					l.draw_line(p, p + dir.rotated(-2.4) * 3.2 * u, col, g * 0.8, true)
		"lluvia_acida":  # nube con gotas verdes
			_nube(l, c + Vector2(0, -3) * u, u, col)
			for x in [-5.0, 0.0, 5.0]:
				l.draw_line(c + Vector2(x, 5) * u, c + Vector2(x - 2, 10) * u, col, g, true)
		"venda":  # herido: tirita en cruz
			for giro in [PI / 4.0, -PI / 4.0]:
				l.draw_set_transform(c, giro)
				l.draw_rect(Rect2(Vector2(-9, -3) * u, Vector2(18, 6) * u), col)
				l.draw_rect(Rect2(Vector2(-2.5, -3) * u, Vector2(5, 6) * u), Color(0, 0, 0, 0.3 * col.a))
			l.draw_set_transform(Vector2.ZERO)
		"agotado":  # pulmones vacíos: rayo partido
			l.draw_colored_polygon(PackedVector2Array([c + Vector2(2, -10) * u, c + Vector2(-6, 1.5) * u, c + Vector2(-0.5, 1.5) * u,
				c + Vector2(-2.5, 10) * u, c + Vector2(6, -2) * u, c + Vector2(0.5, -2) * u]), Color(col, col.a * 0.45))
			Estilo.trazo(l, c + Vector2(-9, 9) * u, c + Vector2(9, -9) * u, col, g, 0.6)
		"pila":  # batería
			var cuerpo := Rect2(c + Vector2(-9, -5) * u, Vector2(16, 10) * u)
			l.draw_rect(cuerpo, col, false, 1.5 * u, true)
			l.draw_rect(Rect2(c + Vector2(7.5, -2.2) * u, Vector2(2.2, 4.4) * u), col)
		"coche":
			l.draw_rect(Rect2(c + Vector2(-10, -1) * u, Vector2(20, 6) * u), col)
			l.draw_colored_polygon(PackedVector2Array([c + Vector2(-6, -1) * u, c + Vector2(-3.5, -6) * u, c + Vector2(4, -6) * u, c + Vector2(7, -1) * u]), col)
			l.draw_circle(c + Vector2(-5.5, 6) * u, 2.6 * u, col)
			l.draw_circle(c + Vector2(5.5, 6) * u, 2.6 * u, col)
		"llave":  # llave inglesa (avería)
			Estilo.trazo(l, c + Vector2(-7, 7) * u, c + Vector2(3, -3) * u, col, 2.6 * u, 0.3)
			l.draw_arc(c + Vector2(5, -5) * u, 4.0 * u, PI * 0.15, PI * 1.35, 10, col, 2.4 * u, true)
		"pala":
			Estilo.trazo(l, c + Vector2(-8, 8) * u, c + Vector2(3, -3) * u, col, 2.0 * u, 0.3)
			l.draw_line(c + Vector2(-10, 6) * u, c + Vector2(-6, 10) * u, col, 2.0 * u, true)
			l.draw_colored_polygon(PackedVector2Array([c + Vector2(1, -5) * u, c + Vector2(6, -10) * u, c + Vector2(10, -6) * u, c + Vector2(5, -1) * u]), col)
		"bien":  # visto
			Estilo.trazo_forma(l, PackedVector2Array([c + Vector2(-7, 0) * u, c + Vector2(-2, 6) * u, c + Vector2(8, -7) * u]), col, 2.4 * u, false, 0.3)
		"peligro":  # triángulo con "!"
			Estilo.trazo_forma(l, PackedVector2Array([c + Vector2(0, -9) * u, c + Vector2(9.5, 8) * u, c + Vector2(-9.5, 8) * u]), col, g, true, 0.4)
			l.draw_line(c + Vector2(0, -3) * u, c + Vector2(0, 2.5) * u, col, 2.2 * u)
			l.draw_circle(c + Vector2(0, 5.5) * u, 1.3 * u, col)
		"botin":  # saquito con un "+"
			l.draw_circle(c + Vector2(0, 3) * u, 6.5 * u, col)
			l.draw_colored_polygon(PackedVector2Array([c + Vector2(-3, -3) * u, c + Vector2(0, -8) * u, c + Vector2(3, -3) * u]), col)
			var hueco := Color(0, 0, 0, 0.45 * col.a)
			l.draw_line(c + Vector2(-3, 3) * u, c + Vector2(3, 3) * u, hueco, 1.8 * u)
			l.draw_line(c + Vector2(0, 0) * u, c + Vector2(0, 6) * u, hueco, 1.8 * u)
		"voz":  # bocadillo (alguien habla, la radio)
			Estilo.trazo_forma(l, PackedVector2Array([c + Vector2(-9, -7) * u, c + Vector2(9, -7) * u, c + Vector2(9, 4) * u,
				c + Vector2(-1, 4) * u, c + Vector2(-6, 9) * u, c + Vector2(-5, 4) * u, c + Vector2(-9, 4) * u]), col, g, true, 0.4)
		"telefono":  # el celular (avisos del teléfono: mensaje, llamada, batería)
			Estilo.trazo_forma(l, PackedVector2Array([c + Vector2(-5, -10) * u, c + Vector2(5, -10) * u, c + Vector2(5, 10) * u,
				c + Vector2(-5, 10) * u]), col, g, true, 0.4)
			l.draw_rect(Rect2(c + Vector2(-3, -7) * u, Vector2(6, 6) * u), Color(col, col.a * 0.6))
			for k in 3:
				l.draw_circle(c + Vector2(-2.5 + k * 2.5, 3.5) * u, 0.9 * u, col)
			l.draw_line(c + Vector2(-2, 7.5) * u, c + Vector2(2, 7.5) * u, col, 1.2 * u)
		_:  # "info" y cualquier otro: un punto de tinta
			l.draw_circle(c, 3.0 * u, col)


static func _nube(l: CanvasItem, c: Vector2, u: float, col: Color) -> void:
	l.draw_circle(c + Vector2(-4.5, 1) * u, 4.5 * u, col)
	l.draw_circle(c + Vector2(1, -2) * u, 6 * u, col)
	l.draw_circle(c + Vector2(6, 1.5) * u, 4 * u, col)
	l.draw_rect(Rect2(c + Vector2(-4.5, 1.5) * u, Vector2(10.5, 4) * u), col)
