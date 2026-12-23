extends Node3D
## Un objeto tirado en el suelo, en 3D: su icono está tumbado en el suelo
## (así recibe la luz como el resto) y gira despacio.
## (22/12/2026) Si datos/objetos.gd da un "modelo", se ve ese modelo 3D en vez del icono.
## Se recoge acercándose y pulsando E.

var tipo := ""
var datos := {}
var cantidad := 1
var icono: Sprite3D
var tiempo := 0.0


func configurar(p_tipo: String, p_datos: Dictionary, p_posicion: Vector3, p_cantidad := 1) -> void:
	tipo = p_tipo
	datos = p_datos
	position = p_posicion
	cantidad = p_cantidad


func _ready() -> void:
	add_to_group("interactuables")
	tiempo = randf() * 10.0
	if datos.has("modelo") and ResourceLoader.exists(datos["modelo"]):
		# Lo de los vehículos (bidón, batería, rueda...) es un modelo de verdad, quieto en el suelo
		var modelo: Node3D = (load(datos["modelo"]) as PackedScene).instantiate()
		modelo.rotation.y = tiempo
		add_child(modelo)
		set_process(false)
		return
	icono = Sprite3D.new()
	var ruta: String = datos.get("icono", "")
	if ruta != "" and ResourceLoader.exists(ruta):
		icono.texture = load(ruta)
	icono.pixel_size = 0.028  # 16 píxeles = 0,45 metros
	if icono.texture and icono.texture.get_width() > 64:  # los iconos grandes (256), a su tamaño
		icono.pixel_size = 0.42 / icono.texture.get_width()
	icono.axis = Vector3.AXIS_Y  # tumbado en el suelo
	icono.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST if icono.pixel_size > 0.02 else BaseMaterial3D.TEXTURE_FILTER_LINEAR
	icono.shaded = true
	icono.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD  # para que proyecte sombra
	add_child(icono)


func _process(delta: float) -> void:
	tiempo += delta
	icono.position.y = 0.04 + sin(tiempo * 2.5) * 0.015
	icono.rotation.y = tiempo * 0.6


func texto_accion() -> String:
	var texto: String = "pick up " + datos.get("nombre", "?")
	if cantidad > 1:
		texto += " x%d" % cantidad
	return texto


func usar(principal) -> void:
	cantidad -= principal.recoger(tipo, cantidad)
	Red.objeto_cambiado(tipo, global_position, cantidad)  # (online) que los demás lo vean
	if cantidad <= 0:
		queue_free()
