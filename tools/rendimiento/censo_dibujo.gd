extends "res://tools/rendimiento/medir_recorrido.gd"
## CENSO DE LO QUE SE DIBUJA (21/12/2026): con el jugador quieto, cuenta las piezas visibles
## (MeshInstance3D y MultiMeshInstance3D) a menos de 80 m, agrupadas por quién las creó (el
## primer padre con script), cuántas hacen sombra y cuántos triángulos suman.
##   tools/rendimiento/godot_quieto.sh --path . -s res://tools/rendimiento/censo_dibujo.gd -- RUTA HORA salida.txt

var _listo := false
var _t0 := 0.0


func _process(_delta: float) -> bool:
	mundo = current_scene
	if mundo == null or mundo.get("jugador") == null:
		return false
	if mundo.has_method("precalentando") and mundo.precalentando():
		return false
	if not _listo:
		_listo = true
		_preparar()
		_t0 = Time.get_ticks_msec() / 1000.0
		return false
	if Time.get_ticks_msec() / 1000.0 - _t0 < 4.0:
		return false
	var j: Vector3 = mundo.jugador.global_position
	var grupos := {}
	for g in root.find_children("*", "GeometryInstance3D", true, false):
		if not g.is_visible_in_tree() or not (g is MeshInstance3D or g is MultiMeshInstance3D):
			continue
		if g.global_position.distance_to(j) > 80.0 and not g is MultiMeshInstance3D:
			continue
		var n: Node = g
		while n and n.get_script() == null:
			n = n.get_parent()
		var clave: String = (n.get_script().resource_path.get_file() if n else "?") + " / " + g.get_class()
		if not grupos.has(clave):
			grupos[clave] = [0, 0, 0, 0]
		var malla: Mesh = g.mesh if g is MeshInstance3D else (g.multimesh.mesh if g.multimesh else null)
		var tris := 0
		if malla:
			for s in malla.get_surface_count():
				var a := malla.surface_get_arrays(s)
				tris += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] else a[Mesh.ARRAY_VERTEX].size()) / 3
			if g is MultiMeshInstance3D:
				tris *= g.multimesh.instance_count
		grupos[clave][0] += 1
		grupos[clave][1] += 1 if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else 0
		grupos[clave][2] += tris
		grupos[clave][3] += malla.get_surface_count() if malla else 0
	var claves := grupos.keys()
	claves.sort_custom(func(a, b): return grupos[a][3] > grupos[b][3])
	var texto := "CENSO %s %s  (piezas · con sombra · triángulos · superficies)\n" % [ruta, hora]
	for c in claves:
		texto += "%6d %6d %10d %6d  %s\n" % [grupos[c][0], grupos[c][1], grupos[c][2], grupos[c][3], c]
	print(texto)
	var f := FileAccess.open(salida, FileAccess.WRITE)
	if f:
		f.store_string(texto)
	quit()
	return false
