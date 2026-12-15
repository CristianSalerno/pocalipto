extends StaticBody2D
## Un mueble que se puede registrar con E (armario, cajonera...).
## Al registrarlo da objetos al azar según su "tabla de botín".
## Solo se puede registrar una vez: después queda vacío.

var clase := ""  # "armario" o "cajonera"
var datos := {}  # nombre, tamaño, colores y tabla de botín del mueble
var registrado := false
var dibujo: Node2D


## Prepara el mueble. Llamar antes de añadirlo a la escena.
func configurar(p_clase: String, p_datos: Dictionary, p_posicion: Vector2) -> void:
	clase = p_clase
	datos = p_datos
	position = p_posicion


func _ready() -> void:
	add_to_group("interactuables")
	var tam: Vector2 = datos.get("tamaño", Vector2(28, 28))

	var forma := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = tam
	forma.shape = rect
	add_child(forma)

	dibujo = Node2D.new()
	add_child(dibujo)
	_dibujar()


func texto_accion() -> String:
	return "registrar " + datos.get("nombre", "mueble").to_lower()


## Lo que pasa al pulsar E cerca del mueble.
func usar(principal) -> void:
	registrado = true
	remove_from_group("interactuables")  # ya no se puede volver a registrar
	_dibujar()

	var encontrado := []
	var sobra := false
	for entrada in datos.get("botin", []):
		# entrada = [tipo de objeto, probabilidad (0 a 1), mínimo, máximo]
		if randf() < entrada[1]:
			var cantidad := randi_range(entrada[2], entrada[3])
			var metidos: int = principal.recoger(entrada[0], cantidad)
			if metidos < cantidad:
				# Lo que no cabe en la mochila se queda en el suelo
				principal.soltar_en_suelo(entrada[0], cantidad - metidos)
				sobra = true
			encontrado.append("%s x%d" % [principal.OBJETOS[entrada[0]]["nombre"], cantidad])

	if encontrado.is_empty():
		principal.mostrar_mensaje("No hay nada útil", 2.0)
	elif sobra:
		principal.mostrar_mensaje("Encontraste: %s (no te cabe todo: lo dejas en el suelo)" % ", ".join(encontrado), 3.0)
	else:
		principal.mostrar_mensaje("Encontraste: " + ", ".join(encontrado), 2.5)


## Dibuja el mueble: con su textura (assets/objetos/) o, si no tiene, con rectángulos.
func _dibujar() -> void:
	for hijo in dibujo.get_children():
		hijo.queue_free()
	var ruta: String = datos.get("textura", "")
	if ruta != "" and ResourceLoader.exists(ruta):
		var sprite := Sprite2D.new()
		sprite.texture = load(ruta)
		sprite.hframes = 2
		sprite.frame = 1 if registrado else 0  # fotograma 1 = abierto / ya registrado
		dibujo.add_child(sprite)
		return
	var tam: Vector2 = datos.get("tamaño", Vector2(28, 28))
	var color: Color = datos.get("color", Color(0.4, 0.25, 0.12))
	if registrado:
		color = color.darkened(0.35)  # los muebles ya registrados se ven más oscuros

	_rect(-tam / 2.0, tam, color.darkened(0.4))  # borde
	_rect(-tam / 2.0 + Vector2(2, 2), tam - Vector2(4, 4), color)  # tapa

	if clase == "armario":
		# Dos puertas con una raya en medio y dos tiradores
		_rect(Vector2(-1, -tam.y / 2.0 + 2), Vector2(2, tam.y - 4), color.darkened(0.4))
		_rect(Vector2(-5, -2), Vector2(2, 4), Color(0.8, 0.7, 0.4))
		_rect(Vector2(3, -2), Vector2(2, 4), Color(0.8, 0.7, 0.4))
	else:
		# Cajones: rayas horizontales con un tirador cada uno
		var cajones := 3
		var alto := (tam.y - 4) / cajones
		for i in cajones:
			var y := -tam.y / 2.0 + 2 + alto * i
			if i > 0:
				_rect(Vector2(-tam.x / 2.0 + 2, y - 1), Vector2(tam.x - 4, 2), color.darkened(0.4))
			_rect(Vector2(-3, y + alto / 2.0 - 1), Vector2(6, 2), Color(0.8, 0.7, 0.4))
	if registrado:
		# Un cajón o puerta entreabierta para que se note que ya se registró
		_rect(Vector2(-tam.x / 2.0 + 2, tam.y / 2.0 - 2), Vector2(tam.x - 4, 4), Color(0.1, 0.07, 0.05))


func _rect(pos: Vector2, tam: Vector2, color: Color) -> void:
	var r := Polygon2D.new()
	r.polygon = PackedVector2Array([pos, pos + Vector2(tam.x, 0), pos + tam, pos + Vector2(0, tam.y)])
	r.color = color
	dibujo.add_child(r)
