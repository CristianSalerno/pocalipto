extends SceneTree
## Saca del brazo de Guido (primera y tercera persona) los datos en crudo que usa
## _referencias/blender/personajes/exportar.py para ajustarlo a cada cuerpo.
##   godot --headless --path . -s res://tools/personajes/volcar_brazo.gd -- <carpeta>


func _init() -> void:
	var carpeta: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(carpeta)
	var e: Node = load("res://assets/personaje/brazos_guido/brazos_guido.glb").instantiate()
	var info := {}
	for hijo in e.get_children():
		var esq: Skeleton3D = hijo.find_children("*", "Skeleton3D", true, false)[0]
		var mi: MeshInstance3D = esq.find_children("*", "MeshInstance3D", true, false)[0]
		var t: Transform3D = hijo.transform * esq.transform
		var lado := "Izq" if String(hijo.name).contains("Izq") else "Der"
		var formas := []
		for i in mi.mesh.get_blend_shape_count():
			formas.append(mi.mesh.get_blend_shape_name(i))
		var sup := []
		for s in mi.mesh.get_surface_count():
			var a: Array = mi.mesh.surface_get_arrays(s)
			var m: Material = mi.mesh.surface_get_material(s)
			sup.append({"material": m.resource_name, "uv": a[Mesh.ARRAY_TEX_UV] != null, "v": a[Mesh.ARRAY_VERTEX].size()})
			var base := carpeta + "/brazo_%s_%d" % [lado, s]
			_guardar(base + "_v", _mover(t, a[Mesh.ARRAY_VERTEX]).to_byte_array())
			_guardar(base + "_n", _girar(t, a[Mesh.ARRAY_NORMAL]).to_byte_array())
			_guardar(base + "_i", (a[Mesh.ARRAY_INDEX] as PackedInt32Array).to_byte_array())
			if a[Mesh.ARRAY_COLOR] != null:
				_guardar(base + "_c", (a[Mesh.ARRAY_COLOR] as PackedColorArray).to_byte_array())
			var f: Array = mi.mesh.surface_get_blend_shape_arrays(s)
			for k in f.size():
				_guardar(base + "_f_" + formas[k], _mover(t, f[k][Mesh.ARRAY_VERTEX]).to_byte_array())
		info[lado] = {"superficies": sup, "formas": formas, "modo": mi.mesh.blend_shape_mode,
			"transform": var_to_str(t), "malla": var_to_str(mi.transform)}
	print(JSON.stringify(info, "  "))
	quit()


func _mover(t: Transform3D, v: PackedVector3Array) -> PackedVector3Array:
	for i in v.size():
		v[i] = t * v[i]
	return v


func _girar(t: Transform3D, v: PackedVector3Array) -> PackedVector3Array:
	for i in v.size():
		v[i] = (t.basis * v[i]).normalized()
	return v


func _guardar(ruta: String, b: PackedByteArray) -> void:
	var f := FileAccess.open(ruta + ".bin", FileAccess.WRITE)
	f.store_buffer(b)
	f.close()
