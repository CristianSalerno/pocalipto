extends PointLight2D
## Niebla de memoria.
## Recuerda qué casillas del mapa ha visto ya el jugador. Las casillas vistas
## se quedan iluminadas con una luz muy tenue y fría, aunque el jugador se aleje.
## Las que nunca ha visto siguen totalmente a oscuras.
##
## Cómo funciona: cada pocos instantes miramos qué casillas están cerca del
## jugador y si hay "línea de visión" hasta ellas (que ninguna pared tape).
## Las marcamos como vistas en una imagen pequeña (1 píxel = 1 casilla), y esa
## imagen se usa como textura de una luz que cubre todo el mapa.

const RADIO_VISION := 4.5  # en casillas: hasta dónde "recuerda" lo que ve
const INTERVALO := 0.1  # segundos entre cada comprobación
const COLOR_RECUERDO := Color(0.55, 0.62, 0.8)  # tono azulado de lo recordado
const BRILLO_RECUERDO := 0.5

var tile := 32
var ancho := 0
var alto := 0
var opacas := {}  # casillas que tapan la vista: Vector2i -> true
var vistas := {}  # casillas ya vistas: Vector2i -> true
var imagen: Image
var textura: ImageTexture
var jugador: Node2D
var espera := 0.0


## Prepara la niebla. Llamar una vez después de construir el mapa.
func configurar(p_ancho: int, p_alto: int, p_tile: int, p_jugador: Node2D) -> void:
	ancho = p_ancho
	alto = p_alto
	tile = p_tile
	jugador = p_jugador

	imagen = Image.create(ancho, alto, false, Image.FORMAT_L8)
	imagen.fill(Color.BLACK)
	textura = ImageTexture.create_from_image(imagen)

	texture = textura
	texture_scale = tile  # cada píxel de la imagen ocupa una casilla
	position = Vector2(ancho, alto) * tile / 2.0  # la luz cubre el mapa entero
	color = COLOR_RECUERDO
	energy = BRILLO_RECUERDO
	shadow_enabled = false  # la memoria no proyecta sombras
	range_item_cull_mask = 1 | 2  # ilumina suelo, objetos y paredes
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # bordes por casilla

	_actualizar()


## Marca una casilla como opaca (pared, puerta cerrada...) o transparente.
func poner_opaca(casilla: Vector2i, es_opaca: bool) -> void:
	if es_opaca:
		opacas[casilla] = true
	else:
		opacas.erase(casilla)


## Cambia la fuerza de la luz de memoria (1 = normal de noche, 0 = apagada de día).
func poner_intensidad(factor: float) -> void:
	energy = BRILLO_RECUERDO * factor


## Devuelve true si el jugador ya ha visto esa casilla alguna vez.
func esta_vista(casilla: Vector2i) -> bool:
	return vistas.has(casilla)


func _process(delta: float) -> void:
	if jugador == null:
		return
	espera -= delta
	if espera <= 0.0:
		espera = INTERVALO
		_actualizar()


func _actualizar() -> void:
	var origen: Vector2 = jugador.global_position / tile  # posición en casillas
	var centro := Vector2i(floor(origen.x), floor(origen.y))
	var r := int(ceil(RADIO_VISION))
	var hay_cambios := false

	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var casilla := centro + Vector2i(dx, dy)
			if vistas.has(casilla) or not _dentro(casilla):
				continue
			var destino := Vector2(casilla) + Vector2(0.5, 0.5)
			if origen.distance_to(destino) > RADIO_VISION:
				continue
			if _se_ve(origen, casilla):
				vistas[casilla] = true
				imagen.set_pixel(casilla.x, casilla.y, Color.WHITE)
				hay_cambios = true

	if hay_cambios:
		# Godot guarda una copia interna de la textura de cada luz, así que
		# "actualizarla" no basta: creamos una textura nueva con la imagen.
		# (Primero se asigna la nueva y luego se suelta la vieja.)
		var nueva := ImageTexture.create_from_image(imagen)
		texture = nueva
		textura = nueva


## ¿Hay línea de visión desde "origen" hasta alguna parte de la casilla?
## Probamos el centro y, para las casillas opacas, también puntos cerca de
## sus bordes (así se recuerdan bien las paredes vistas de lado).
func _se_ve(origen: Vector2, casilla: Vector2i) -> bool:
	var base := Vector2(casilla)
	var puntos := [Vector2(0.5, 0.5)]
	if opacas.has(casilla):
		puntos += [Vector2(0.5, 0.1), Vector2(0.5, 0.9), Vector2(0.1, 0.5), Vector2(0.9, 0.5)]
	for p in puntos:
		if _linea_libre(origen, base + p, casilla):
			return true
	return false


## Recorre la línea a pasitos y mira si atraviesa alguna casilla opaca
## (sin contar la casilla de destino).
func _linea_libre(desde: Vector2, hasta: Vector2, casilla_destino: Vector2i) -> bool:
	var distancia := desde.distance_to(hasta)
	var pasos := int(ceil(distancia / 0.2))
	for i in range(1, pasos):
		var punto := desde.lerp(hasta, float(i) / pasos)
		var c := Vector2i(floor(punto.x), floor(punto.y))
		if c != casilla_destino and opacas.has(c):
			return false
	return true


func _dentro(casilla: Vector2i) -> bool:
	return casilla.x >= 0 and casilla.y >= 0 and casilla.x < ancho and casilla.y < alto
