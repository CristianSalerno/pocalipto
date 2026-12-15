extends StaticBody2D
## Puerta que se abre y se cierra con la tecla E.
## Cerrada: bloquea el paso, tapa la luz y tapa la vista (niebla de memoria).
## Abierta: se puede pasar y la luz entra.

signal cambiada(puerta)  # avisa a la escena principal cuando se abre o cierra

const TEXTURA_PUERTA := preload("res://assets/objetos/puerta.png")  # 32x12 píxeles
const CAPA_PAREDES := 2  # misma capa de luz que las paredes

var tile := 32
var casilla := Vector2i.ZERO  # posición de la puerta en el mapa (en casillas)
var horizontal := true  # true si la puerta está entre paredes a izquierda y derecha
var abierta := false

var forma: CollisionShape2D
var oclusor: LightOccluder2D
var hoja: Sprite2D  # el dibujo de la puerta (la "hoja" de madera)


## Prepara la puerta. Llamar antes de añadirla a la escena.
func configurar(p_casilla: Vector2i, p_tile: int, p_horizontal: bool) -> void:
	casilla = p_casilla
	tile = p_tile
	horizontal = p_horizontal
	position = (Vector2(casilla) + Vector2(0.5, 0.5)) * tile


func _ready() -> void:
	add_to_group("puertas")
	add_to_group("interactuables")  # se puede usar con la tecla E
	var medio := _medidas_cerrada()  # mitad del ancho y del alto de la tabla

	forma = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = medio * 2.0
	forma.shape = rect
	add_child(forma)

	oclusor = LightOccluder2D.new()
	var poligono := OccluderPolygon2D.new()
	poligono.polygon = _rectangulo(medio)
	oclusor.occluder = poligono
	add_child(oclusor)

	hoja = Sprite2D.new()
	hoja.texture = TEXTURA_PUERTA
	add_child(hoja)

	_aplicar_estado()


## Abre la puerta si está cerrada y la cierra si está abierta.
func alternar() -> void:
	abierta = not abierta
	_aplicar_estado()
	cambiada.emit(self)


## Nombre de la acción que haría la tecla E ahora mismo.
func texto_accion() -> String:
	return "cerrar puerta" if abierta else "abrir puerta"


## Lo que pasa al pulsar E cerca de la puerta.
func usar(principal) -> void:
	# No dejamos cerrar la puerta si el jugador está justo en medio
	if abierta and toca_circulo(principal.jugador.global_position, principal.RADIO_JUGADOR + 1.0):
		principal.mostrar_mensaje("Apártate de la puerta para cerrarla")
		return
	alternar()


## ¿El rectángulo de la puerta toca este círculo? (para no cerrarla encima de alguien)
func toca_circulo(centro: Vector2, radio: float) -> bool:
	var medio := _medidas_cerrada()
	var local := centro - global_position
	var cercano := Vector2(clamp(local.x, -medio.x, medio.x), clamp(local.y, -medio.y, medio.y))
	return local.distance_to(cercano) < radio


func _aplicar_estado() -> void:
	var m := tile / 2.0
	# set_deferred: cambiar colisiones en mitad de la física puede dar avisos
	forma.set_deferred("disabled", abierta)
	oclusor.visible = not abierta

	if not abierta:
		# Cerrada: la puerta llena el hueco entre las dos paredes
		hoja.position = Vector2.ZERO
		hoja.rotation = 0.0 if horizontal else PI / 2.0
		hoja.light_mask = CAPA_PAREDES  # se ilumina como las paredes
	else:
		# Abierta: la puerta queda girada, pegada a un lado del hueco (la bisagra)
		if horizontal:
			hoja.position = Vector2(-m + 6, 0)
			hoja.rotation = PI / 2.0
		else:
			hoja.position = Vector2(0, -m + 6)
			hoja.rotation = 0.0
		hoja.light_mask = 1  # como el suelo: puede quedar en sombra


## Mitad del tamaño de la puerta cerrada: ocupa todo el hueco a lo largo
## y 12 píxeles de grosor (como su dibujo).
func _medidas_cerrada() -> Vector2:
	var m := tile / 2.0
	var g := 6.0
	return Vector2(m, g) if horizontal else Vector2(g, m)


func _rectangulo(medio: Vector2) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(-medio.x, -medio.y), Vector2(medio.x, -medio.y),
		Vector2(medio.x, medio.y), Vector2(-medio.x, medio.y)
	])
