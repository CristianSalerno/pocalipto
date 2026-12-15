extends Area2D
## Un objeto tirado en el suelo (madera, clavos, una lata...).
## Se recoge acercándose y pulsando E. Su escena es escenas/objeto.tscn.

var tipo := ""  # letra del objeto en el mapa ("m", "c", "l", "a"...)
var datos := {}  # nombre, color e icono del objeto
var cantidad := 1  # cuántas unidades hay en este montón


## Prepara el objeto. Llamar antes de añadirlo a la escena.
func configurar(p_tipo: String, p_datos: Dictionary, p_posicion: Vector2, p_cantidad := 1) -> void:
	tipo = p_tipo
	datos = p_datos
	position = p_posicion
	cantidad = p_cantidad


func _ready() -> void:
	add_to_group("interactuables")
	# Se dibuja con el mismo icono que en el inventario (16x16 píxeles)
	var icono: String = datos.get("icono", "")
	if icono != "" and ResourceLoader.exists(icono):
		$Dibujo.texture = load(icono)


## Texto que aparece en el aviso: "E: recoger Madera"
func texto_accion() -> String:
	var texto: String = "recoger " + datos.get("nombre", "?")
	if cantidad > 1:
		texto += " x%d" % cantidad
	return texto


## Lo que pasa al pulsar E cerca del objeto.
func usar(principal) -> void:
	cantidad -= principal.recoger(tipo, cantidad)
	if cantidad <= 0:
		queue_free()  # si no cabía todo, el resto se queda en el suelo
