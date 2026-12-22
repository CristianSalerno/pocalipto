extends RefCounted
## ICONOS DEL MAPA DE PAPEL, dibujados a mano con código (trazo de tinta de estilo_papel.gd).
## Los de las NOTAS (los que elige el jugador) están en NOTAS; el resto son de lugares y cosas
## que el mapa apunta solo. Todos van centrados en "c" y caben en un cuadrado de lado "t".
##   IconosMapa.dibujar(lienzo, "calavera", Vector2(50, 50), 18.0, Estilo.TINTA_ROJA)

const Estilo = preload("res://scripts/hud/estilo_papel.gd")

## Iconos que puedes poner en una nota (mismo orden que en la ventanita de la nota).
const NOTAS := ["cruz", "peligro", "casa", "botin", "agua", "comida", "coche", "pregunta"]
const NOMBRES := {"cruz": "Mark", "peligro": "Danger", "casa": "Shelter", "botin": "Loot", "agua": "Water",
	"comida": "Food", "coche": "Vehicle", "pregunta": "Unknown"}
## Color de tinta de cada icono de nota.
const COLORES := {"cruz": Estilo.TINTA_ROJA, "peligro": Estilo.TINTA_ROJA, "casa": Estilo.TINTA,
	"botin": Estilo.TINTA, "agua": Estilo.TINTA_AZUL, "comida": Estilo.TINTA, "coche": Estilo.TINTA_AZUL,
	"pregunta": Estilo.TINTA}


static func color_nota(icono: String) -> Color:
	return COLORES.get(icono, Estilo.TINTA)


## (Se dibuja desplazado con draw_set_transform: así el temblor del trazo es siempre el mismo
## aunque el icono se mueva por la pantalla, y no "hierve" al mover el mapa.)
static func dibujar(l: CanvasItem, tipo: String, donde: Vector2, t: float, col: Color) -> void:
	l.draw_set_transform(donde)
	_dibujar(l, tipo, Vector2.ZERO, t, col)
	l.draw_set_transform(Vector2.ZERO)


static func _dibujar(l: CanvasItem, tipo: String, c: Vector2, t: float, col: Color) -> void:
	var u := t / 20.0  # unidad: todo escala con el tamaño
	var g := maxf(1.3, 1.9 * u)  # grosor
	var tb := 0.8 * u  # temblor
	match tipo:
		"cruz":
			Estilo.trazo(l, c + Vector2(-7, -7) * u, c + Vector2(7, 7) * u, col, g * 1.3, tb)
			Estilo.trazo(l, c + Vector2(7, -7) * u, c + Vector2(-7, 7) * u, col, g * 1.3, tb)
		"peligro", "calavera":
			Estilo.trazo_circulo(l, c + Vector2(0, -2) * u, 7.0 * u, col, g)
			l.draw_circle(c + Vector2(-2.8, -2.5) * u, 1.8 * u, col)
			l.draw_circle(c + Vector2(2.8, -2.5) * u, 1.8 * u, col)
			Estilo.trazo(l, c + Vector2(-3.5, 5) * u, c + Vector2(-3.5, 9) * u, col, g, tb)
			Estilo.trazo(l, c + Vector2(3.5, 5) * u, c + Vector2(3.5, 9) * u, col, g, tb)
			Estilo.trazo(l, c + Vector2(-3.5, 9) * u, c + Vector2(3.5, 9) * u, col, g, tb)
			Estilo.trazo(l, c + Vector2(0, 5) * u, c + Vector2(0, 9) * u, col, g * 0.7, tb)
		"casa", "hogar":
			var p := PackedVector2Array([c + Vector2(-7, -1) * u, c + Vector2(0, -8) * u, c + Vector2(7, -1) * u,
				c + Vector2(6, -1) * u, c + Vector2(6, 8) * u, c + Vector2(-6, 8) * u, c + Vector2(-6, -1) * u])
			Estilo.trazo_forma(l, p, col, g, true, tb)
			Estilo.trazo_forma(l, PackedVector2Array([c + Vector2(-2, 8) * u, c + Vector2(-2, 3) * u, c + Vector2(2, 3) * u, c + Vector2(2, 8) * u]), col, g * 0.8, false, tb)
			if tipo == "hogar":
				l.draw_circle(c + Vector2(0, -3) * u, 1.6 * u, col)
		"botin":  # baúl
			Estilo.trazo_forma(l, PackedVector2Array([c + Vector2(-8, -2) * u, c + Vector2(8, -2) * u, c + Vector2(8, 7) * u, c + Vector2(-8, 7) * u]), col, g, true, tb)
			Estilo.trazo_forma(l, PackedVector2Array([c + Vector2(-8, -2) * u, c + Vector2(-7, -6) * u, c + Vector2(7, -6) * u, c + Vector2(8, -2) * u]), col, g, false, tb)
			l.draw_rect(Rect2(c + Vector2(-1.5, -1) * u, Vector2(3, 3.5) * u), col)
		"agua":  # gota
			var gota := PackedVector2Array()
			for i in 17:
				var a := PI * 0.15 + i * PI * 1.7 / 16.0
				gota.append(c + Vector2(cos(a + PI * 0.5), sin(a + PI * 0.5)) * 5.5 * u + Vector2(0, 2.5) * u)
			gota.append(c + Vector2(0, -8.5) * u)
			Estilo.trazo_forma(l, gota, col, g, true, tb * 0.5)
		"comida":  # lata
			Estilo.trazo_forma(l, PackedVector2Array([c + Vector2(-5, -5) * u, c + Vector2(-5, 7) * u, c + Vector2(5, 7) * u, c + Vector2(5, -5) * u]), col, g, false, tb)
			l.draw_arc(c + Vector2(0, -5) * u, 5.0 * u, 0.0, TAU, 16, col, g)
			Estilo.trazo(l, c + Vector2(-5, 1) * u, c + Vector2(5, 1) * u, col, g * 0.6, tb)
		"coche":
			Estilo.trazo_forma(l, PackedVector2Array([c + Vector2(-9, 3) * u, c + Vector2(-9, -1) * u, c + Vector2(-5, -2) * u,
				c + Vector2(-3, -6) * u, c + Vector2(4, -6) * u, c + Vector2(6, -2) * u, c + Vector2(9, -1) * u, c + Vector2(9, 3) * u]), col, g, true, tb)
			l.draw_circle(c + Vector2(-5, 4) * u, 2.4 * u, col)
			l.draw_circle(c + Vector2(5, 4) * u, 2.4 * u, col)
		"bici":
			Estilo.trazo_circulo(l, c + Vector2(-5, 3) * u, 3.6 * u, col, g * 0.8)
			Estilo.trazo_circulo(l, c + Vector2(5, 3) * u, 3.6 * u, col, g * 0.8)
			Estilo.trazo_forma(l, PackedVector2Array([c + Vector2(-5, 3) * u, c + Vector2(-1, -3) * u, c + Vector2(4, -3) * u, c + Vector2(5, 3) * u]), col, g * 0.8, false, tb * 0.5)
			Estilo.trazo(l, c + Vector2(-1, -3) * u, c + Vector2(0, 3) * u, col, g * 0.8, tb * 0.5)
		"pregunta":
			var f := Estilo.fuente(Estilo.FUENTE_TITULO)
			var tam := int(20.0 * u)
			var ancho := f.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
			l.draw_string(f, c + Vector2(-ancho * 0.5, tam * 0.35), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, tam, col)
		"gasolinera", "gasolinera_media", "gasolinera_chica":  # surtidor con manguera
			Estilo.trazo_forma(l, PackedVector2Array([c + Vector2(-6, -8) * u, c + Vector2(2, -8) * u, c + Vector2(2, 8) * u, c + Vector2(-6, 8) * u]), col, g, true, tb)
			Estilo.rayado(l, Rect2(c + Vector2(-4.5, -6) * u, Vector2(5, 5) * u), col, 2.0 * u, 0.8)
			Estilo.trazo_forma(l, PackedVector2Array([c + Vector2(2, -3) * u, c + Vector2(6, -1) * u, c + Vector2(6, 5) * u, c + Vector2(4, 6) * u]), col, g * 0.8, false, tb)
		"granja":  # granero con la X en la puerta
			Estilo.trazo_forma(l, PackedVector2Array([c + Vector2(-8, 8) * u, c + Vector2(-8, -2) * u, c + Vector2(-4, -8) * u,
				c + Vector2(4, -8) * u, c + Vector2(8, -2) * u, c + Vector2(8, 8) * u]), col, g, true, tb)
			Estilo.trazo(l, c + Vector2(-3, 1) * u, c + Vector2(3, 8) * u, col, g * 0.7, tb)
			Estilo.trazo(l, c + Vector2(3, 1) * u, c + Vector2(-3, 8) * u, col, g * 0.7, tb)
		"pueblo":
			for k in 3:
				var o := Vector2(-6 + k * 6, 2 - (k % 2) * 4) * u
				Estilo.trazo_forma(l, PackedVector2Array([c + o + Vector2(-3, 0) * u, c + o + Vector2(0, -3.5) * u, c + o + Vector2(3, 0) * u,
					c + o + Vector2(3, 5) * u, c + o + Vector2(-3, 5) * u]), col, g * 0.8, true, tb * 0.5)
		"fabrica":  # tejado de sierra y chimenea
			Estilo.trazo_forma(l, PackedVector2Array([c + Vector2(-9, 8) * u, c + Vector2(-9, -1) * u, c + Vector2(-4, -5) * u, c + Vector2(-4, -1) * u,
				c + Vector2(1, -5) * u, c + Vector2(1, -1) * u, c + Vector2(5, -1) * u, c + Vector2(5, -10) * u, c + Vector2(8, -10) * u, c + Vector2(8, 8) * u]), col, g, true, tb)
			Estilo.rayado(l, Rect2(c + Vector2(-8, 1) * u, Vector2(12, 6) * u), Color(col, col.a * 0.6), 2.5 * u, 0.8)
		"refugio":  # tienda de campaña
			Estilo.trazo_forma(l, PackedVector2Array([c + Vector2(-9, 7) * u, c + Vector2(0, -8) * u, c + Vector2(9, 7) * u]), col, g, true, tb)
			Estilo.trazo(l, c + Vector2(0, -8) * u, c + Vector2(0, 7) * u, col, g * 0.7, tb)
		"territorio":  # bandera
			Estilo.trazo(l, c + Vector2(-5, 9) * u, c + Vector2(-5, -9) * u, Estilo.TINTA, g, tb)
			l.draw_colored_polygon(PackedVector2Array([c + Vector2(-5, -9) * u, c + Vector2(7, -6) * u, c + Vector2(-5, -2) * u]), col)
			Estilo.trazo_forma(l, PackedVector2Array([c + Vector2(-5, -9) * u, c + Vector2(7, -6) * u, c + Vector2(-5, -2) * u]), Estilo.TINTA, g * 0.7, true, tb * 0.5)
		"radiacion":  # trébol
			Estilo.trazo_circulo(l, c, 9.0 * u, col, g * 0.8)
			for k in 3:
				var a0 := deg_to_rad(-90.0 - 30.0 + k * 120.0)
				var puntos := PackedVector2Array([c + Vector2.from_angle(a0 + deg_to_rad(30.0)) * 2.2 * u])
				for i in 7:
					puntos.append(c + Vector2.from_angle(a0 + deg_to_rad(60.0) * i / 6.0) * 7.0 * u)
				l.draw_colored_polygon(puntos, col)
			l.draw_circle(c, 1.6 * u, col)
		"hoguera":
			Estilo.trazo_forma(l, PackedVector2Array([c + Vector2(-4, 5) * u, c + Vector2(-3, -1) * u, c + Vector2(0, -7) * u,
				c + Vector2(2, -2) * u, c + Vector2(4, 5) * u]), col, g, false, tb)
			Estilo.trazo(l, c + Vector2(-6, 7) * u, c + Vector2(6, 5) * u, col, g, tb)
			Estilo.trazo(l, c + Vector2(-6, 5) * u, c + Vector2(6, 7) * u, col, g, tb)
		"huerto":
			for k in 3:
				Estilo.trazo(l, c + Vector2(-7, -5 + k * 5) * u, c + Vector2(7, -5 + k * 5) * u, col, g * 0.8, tb)
				l.draw_circle(c + Vector2(-3 + k * 3, -7 + k * 5) * u, 1.3 * u, col)
		"cama":
			Estilo.trazo_forma(l, PackedVector2Array([c + Vector2(-8, 4) * u, c + Vector2(-8, -4) * u, c + Vector2(8, -4) * u, c + Vector2(8, 4) * u]), col, g, true, tb)
			Estilo.trazo(l, c + Vector2(-4, -4) * u, c + Vector2(-4, 4) * u, col, g * 0.7, tb)
		"mesa", "almacen":
			Estilo.trazo_forma(l, PackedVector2Array([c + Vector2(-7, -6) * u, c + Vector2(7, -6) * u, c + Vector2(7, 6) * u, c + Vector2(-7, 6) * u]), col, g, true, tb)
			Estilo.trazo(l, c + Vector2(-7, -6) * u, c + Vector2(7, 6) * u, col, g * 0.6, tb)
			if tipo == "almacen":
				Estilo.trazo(l, c + Vector2(7, -6) * u, c + Vector2(-7, 6) * u, col, g * 0.6, tb)
		_:
			Estilo.trazo_circulo(l, c, 5.0 * u, col, g)


## Tu flecha (roja, rellena, con borde de tinta). "angulo" en radianes (0 = norte).
static func flecha(l: CanvasItem, c: Vector2, angulo: float, tam: float, col := Estilo.TINTA_ROJA) -> void:
	var u := tam / 13.0
	var g := PackedVector2Array([Vector2(0, -13) * u, Vector2(9, 9) * u, Vector2(0, 4) * u, Vector2(-9, 9) * u])
	l.draw_set_transform(c, angulo)
	l.draw_colored_polygon(g, col)
	Estilo.trazo_forma(l, g, Estilo.TINTA, maxf(1.2, 1.6 * u), true, 0.4)
	l.draw_set_transform(Vector2.ZERO)
