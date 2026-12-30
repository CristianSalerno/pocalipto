extends RefCounted
## ESTILO COMÚN DEL HUD NUEVO ("papel y tinta").
## Todo el HUD nuevo, los hints de teclas, los estados y el mapa sacan de aquí sus colores,
## fuentes y trazos, para que parezca un solo dibujo.
##
## La idea: lo que está SOBRE el juego (vitales, estados, hints) es tinta clara sobre una
## mancha oscura muy suave, chiquito y sin marcos. Lo que es PAPEL (mapa, notas, avisos de
## cosas que encontraste) es papel viejo color crema con tinta marrón oscura, como si lo
## hubiera dibujado el personaje a mano.

# --- Tinta sobre el juego ---
const TINTA_CLARA := Color(0.96, 0.93, 0.86)  # texto e iconos encima del juego
const TINTA_TENUE := Color(0.96, 0.93, 0.86, 0.55)  # lo secundario
const MANCHA := Color(0.06, 0.05, 0.04, 0.5)  # fondo suave detrás de iconos y hints
const PELIGRO := Color(0.93, 0.3, 0.24)
const AVISO := Color(0.98, 0.8, 0.3)
const BIEN := Color(0.55, 0.85, 0.45)

# --- Colores de cada cosa (los mismos en barras, estados y mapa) ---
const SALUD := Color(0.93, 0.33, 0.3)
const HAMBRE := Color(0.96, 0.66, 0.3)
const SED := Color(0.4, 0.7, 1.0)
const ENERGIA := Color(0.98, 0.87, 0.4)
const RADIACION := Color(0.6, 1.0, 0.3)
const MOJADO := Color(0.5, 0.8, 1.0)
const FRIO := Color(0.7, 0.9, 1.0)
const BATERIA := Color(0.45, 0.9, 0.45)

# --- Papel ---
const PAPEL := Color(0.87, 0.8, 0.65)  # el papel del mapa y de las notas
const PAPEL_SOMBRA := Color(0.74, 0.66, 0.5)  # manchas y bordes del papel
const TINTA := Color(0.17, 0.12, 0.08)  # tinta marrón oscura del dibujo
const TINTA_SUAVE := Color(0.17, 0.12, 0.08, 0.45)  # rayados y detalles
const TINTA_ROJA := Color(0.66, 0.14, 0.1)  # marcas tuyas: cruces, peligro, tu flecha
const TINTA_AZUL := Color(0.16, 0.32, 0.5)  # agua y notas azules
const SIN_DESCUBRIR := Color(0.02, 0.02, 0.02)  # lo que aún no has pisado

const FUENTE_HUD := "res://assets/fuentes/PTSans-Bold.ttf"
const FUENTE_TITULO := "res://assets/fuentes/Pocalipto-Cartilla.ttf"  # títulos sobre papel
## Letra "a mano" para las notas del mapa: Patrick Hand (licencia OFL, anotada en CREDITOS.md).
const FUENTE_MANO := "res://assets/fuentes/PatrickHand-Regular.ttf"

const TAM_HINT := 15  # letra de los hints de teclas (chiquita a propósito)
const TAM_ICONO := 22.0  # lado de un icono de estado o vital
const SEGUNDOS_APARECER := 0.18
const SEGUNDOS_IRSE := 0.5

static var _fuentes := {}


static func fuente(ruta: String) -> Font:
	if not _fuentes.has(ruta):
		_fuentes[ruta] = load(ruta) if ResourceLoader.exists(ruta) else ThemeDB.fallback_font
	return _fuentes[ruta]


## Número "al azar" pero siempre el mismo para la misma semilla (para que el trazo a mano
## no tiemble de un fotograma a otro).
static func azar(semilla: float) -> float:
	return fposmod(sin(semilla * 12.9898) * 43758.5453, 1.0)


## Línea dibujada a mano: va de A a B con un temblor pequeño. "tiembla" en píxeles.
## ("lienzo" va sin tipo: puede ser un CanvasItem o una tinta_junta.gd.)
static func trazo(lienzo, a: Vector2, b: Vector2, color: Color, grosor := 1.6, tiembla := 1.2) -> void:
	var largo := a.distance_to(b)
	var trozos := clampi(int(largo / 14.0), 1, 24)
	var normal := (b - a).orthogonal().normalized()
	var puntos := PackedVector2Array([a])
	var semilla := a.x * 0.37 + a.y * 1.13 + b.x * 0.71 + b.y * 0.29
	for i in range(1, trozos):
		var t := float(i) / trozos
		puntos.append(a.lerp(b, t) + normal * (azar(semilla + i) - 0.5) * 2.0 * tiembla)
	puntos.append(b)
	lienzo.draw_polyline(puntos, color, grosor, true)


## Varios puntos unidos con trazo a mano (cerrado si "cerrar").
static func trazo_forma(lienzo, puntos: PackedVector2Array, color: Color, grosor := 1.6, cerrar := true, tiembla := 1.2) -> void:
	for i in range(1, puntos.size()):
		trazo(lienzo, puntos[i - 1], puntos[i], color, grosor, tiembla)
	if cerrar and puntos.size() > 2:
		trazo(lienzo, puntos[-1], puntos[0], color, grosor, tiembla)


## Círculo a mano (un poco irregular).
static func trazo_circulo(lienzo, centro: Vector2, radio: float, color: Color, grosor := 1.6) -> void:
	var puntos := PackedVector2Array()
	var n := clampi(int(radio * 0.9), 10, 40)
	for i in n + 1:
		var a := TAU * i / n
		var r := radio * (1.0 + (azar(centro.x + centro.y * 3.1 + (i % n)) - 0.5) * 0.12)
		puntos.append(centro + Vector2(cos(a), sin(a)) * r)
	lienzo.draw_polyline(puntos, color, grosor, true)


## Rayado en diagonal dentro de un rectángulo (para rellenar casas, sombras...).
static func rayado(lienzo, r: Rect2, color: Color, paso := 5.0, grosor := 1.0) -> void:
	var x := -r.size.y
	while x < r.size.x:
		var a := Vector2(maxf(x, 0.0), maxf(-x, 0.0))
		var b := Vector2(minf(x + r.size.y, r.size.x), minf(r.size.x - x, r.size.y))
		if b.x > a.x:
			lienzo.draw_line(r.position + a, r.position + b, color, grosor, true)
		x += paso


## Mini barra redondeada (la de los iconos): fondo tenue y relleno de color. valor de 0 a 1.
static func mini_barra(lienzo: CanvasItem, r: Rect2, valor: float, color: Color) -> void:
	lienzo.draw_rect(r, Color(1, 1, 1, 0.16))
	if valor > 0.0:
		lienzo.draw_rect(Rect2(r.position, Vector2(maxf(2.0, r.size.x * clampf(valor, 0.0, 1.0)), r.size.y)), color)


## Estilo de la "mancha" oscura que va detrás de un grupo de iconos o de un hint.
static func caja_mancha(radio := 10, margen := 6) -> StyleBoxFlat:
	var e := StyleBoxFlat.new()
	e.bg_color = MANCHA
	e.set_corner_radius_all(radio)
	e.set_content_margin_all(margen)
	return e


## Estilo de un trozo de papel (avisos importantes, notas, ventanas del mapa).
static func caja_papel(margen := 10) -> StyleBoxFlat:
	var e := StyleBoxFlat.new()
	e.bg_color = PAPEL
	e.border_color = TINTA
	e.set_border_width_all(2)
	e.set_corner_radius_all(3)
	e.set_content_margin_all(margen)
	e.shadow_color = Color(0, 0, 0, 0.35)
	e.shadow_size = 5
	e.shadow_offset = Vector2(2, 3)
	return e


## Contorno de un rectángulo con las esquinas redondeadas (para draw_colored_polygon o
## draw_polyline). Lo usan los hints de teclas (scripts/hud/pistas_teclas.gd).
static func rect_redondo(r: Rect2, radio: float, puntos_esquina := 4) -> PackedVector2Array:
	radio = minf(radio, minf(r.size.x, r.size.y) / 2.0)
	var centros := [
		Vector2(r.end.x - radio, r.position.y + radio), Vector2(r.end.x - radio, r.end.y - radio),
		Vector2(r.position.x + radio, r.end.y - radio), Vector2(r.position.x + radio, r.position.y + radio)]
	var forma := PackedVector2Array()
	for i in 4:
		var desde := -PI / 2.0 + i * PI / 2.0
		for k in puntos_esquina + 1:
			var ang := desde + (PI / 2.0) * k / puntos_esquina
			var punto: Vector2 = centros[i] + Vector2(cos(ang), sin(ang)) * radio
			if forma.is_empty() or forma[-1].distance_to(punto) > 0.05:  # sin puntos repetidos
				forma.append(punto)
	if forma.size() > 2 and forma[0].distance_to(forma[-1]) <= 0.05:
		forma.remove_at(forma.size() - 1)
	return forma
