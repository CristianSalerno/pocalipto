extends SceneTree
## Comprueba que el esqueleto del glb de los brazos es el mismo que el de Blender (reposo de cada hueso)
## y lista mallas, superficies y formas.  godot --headless --path . -s res://tools/manos/comprobar_esqueleto.gd

const D := preload("res://scripts/3d/brazos_guido_datos.gd")


func _initialize() -> void:
	var escena: Node = load("res://assets/personaje/brazos_guido/brazos_guido.glb").instantiate()
	root.add_child(escena)
	_ver(escena, 0)
	var peor := 0.0
	for esq in escena.find_children("*", "Skeleton3D", true, false):
		var lado := "IZQ" if String(esq.get_parent().name).contains("Izq") else "DER"
		var reposo: Dictionary = D.REPOSO_IZQ if lado == "IZQ" else D.REPOSO_DER
		for h in D.HUESOS:
			var i: int = esq.find_bone(h)
			if i < 0:
				print("FALTA hueso ", h)
				continue
			var q: Quaternion = esq.get_bone_rest(i).basis.get_rotation_quaternion()
			var esperado: Quaternion = reposo[h]
			var dif := rad_to_deg(q.angle_to(esperado))
			if h != "Antebrazo":
				peor = maxf(peor, dif)
			if dif > 0.5:
				print(lado, " ", h, " difiere ", snappedf(dif, 0.01), " grados  godot=", q, " blender=", esperado)
	print("PEOR diferencia de reposo (sin la raíz): ", snappedf(peor, 0.001), " grados")
	quit()


func _ver(n: Node, nivel: int) -> void:
	var extra := ""
	if n is MeshInstance3D:
		var m: Mesh = n.mesh
		extra = " superficies=%d formas=%d" % [m.get_surface_count(), m.get_blend_shape_count()]
		for s in m.get_surface_count():
			extra += " [" + String(m.surface_get_material(s).resource_name) + "]"
	elif n is Skeleton3D:
		extra = " huesos=%d" % n.get_bone_count()
	print("  ".repeat(nivel), n.name, " (", n.get_class(), ")", extra)
	for c in n.get_children():
		_ver(c, nivel + 1)
