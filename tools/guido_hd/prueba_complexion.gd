extends SceneTree
## Prueba sin ventana: arma un Guido nuevo por complexión y dice qué forma quedó puesta en cada pieza.
##   godot --headless --path . -s res://tools/guido_hd/prueba_complexion.gd

func _initialize() -> void:
	_probar.call_deferred()


func _probar() -> void:
	var P = load("res://datos/personaje.gd")
	var G = load("res://scripts/3d/guido_caricatura.gd")
	root.get_node("Ajustes").guido_hd = true
	for c in ["delgado", "normal", "fuerte"]:
		var raiz := Node3D.new()
		root.add_child(raiz)
		G.new().construir(raiz, 1, P.aspecto({"complexion": c}))
		var formas := {}
		for mi in raiz.find_children("*", "MeshInstance3D", true, false):
			for f in ["Delgado", "Fuerte"]:
				var i: int = mi.find_blend_shape_by_name(f)
				if i >= 0 and mi.get_blend_shape_value(i) > 0.5:
					formas[f] = formas.get(f, 0) + 1
		print("COMPLEXION ", c, " -> piezas con forma: ", formas, " GuidoHD=", raiz.find_children("GuidoHD", "", true, false).size())
		raiz.free()
	quit()
