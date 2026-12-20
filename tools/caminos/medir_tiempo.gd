extends SceneTree
## Mide cuánto tarda en crearse la capa de los caminos de tierra (sin ventana):
##   godot --headless --path . -s res://tools/caminos/medir_tiempo.gd


func _initialize() -> void:
	var C = load("res://scripts/3d/caminos_tierra.gd")
	var padre := Node3D.new()
	root.add_child(padre)
	var g := Vector2(0, 0)
	var puntos := PackedVector2Array([Vector2(g.x - 390, g.y - 30), Vector2(g.x - 300, g.y - 44), Vector2(g.x - 215, g.y - 30),
		Vector2(g.x - 140, g.y - 36), Vector2(g.x - 75, g.y - 14), Vector2(g.x - 40, g.y - 1), Vector2(g.x, g.y - 1)])
	var t := Time.get_ticks_usec()
	var tramos: Array = C.tramos_de_linea(puntos)
	var mi: MeshInstance3D = C.crear(padre, tramos, 0.0, C.SENDERO)
	print("caminos: sendero de la bici %d tramos, %.1f ms, textura %s" % [tramos.size(), (Time.get_ticks_usec() - t) / 1000.0, mi.material_override.get_shader_parameter("distancia").get_size()])
	t = Time.get_ticks_usec()
	var mapa = load("res://datos/mapa.gd").MAPA
	tramos = C.tramos_de_mapa(mapa)
	mi = C.crear(padre, tramos, 0.0, C.VEREDA)
	print("caminos: barrio %d tramos, %.1f ms" % [tramos.size(), (Time.get_ticks_usec() - t) / 1000.0])
	quit()
