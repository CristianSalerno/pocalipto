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
		var modelo := crear_modelo(datos["modelo"])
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
	add_to_group("iconos_sueltos")  # de lejos no gira (scripts/3d/descanso_lejano.gd)


## El modelo 3D de un objeto, con sus colores: vienen pintados en los vértices y Godot, al importar, no lo marca
## en el material (salía todo blanco). Se marca en el material del propio modelo, que comparten todas las copias.
static func crear_modelo(ruta: String) -> Node3D:
	var modelo: Node3D = (load(ruta) as PackedScene).instantiate()
	for nodo: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		var malla := nodo.mesh as ArrayMesh
		if malla == null:
			continue
		for i in malla.get_surface_count():
			var m := malla.surface_get_material(i) as BaseMaterial3D
			if m and not m.vertex_color_use_as_albedo and malla.surface_get_format(i) & Mesh.ARRAY_FORMAT_COLOR:
				m.vertex_color_use_as_albedo = true
	return modelo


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
	var n: int = principal.recoger(tipo, cantidad)
	cantidad -= n
	if n > 0:
		principal.mostrar_mensaje("+%d %s" % [n, datos.get("nombre", "?")], 2.0, "botin")
	Red.extra.base.objeto_cogido(tipo, global_position, n, cantidad)  # (online) que los demás lo vean
	if cantidad <= 0:
		queue_free()
