extends RefCounted
## BARRIO FUNDIDO (R-05 del plan de rendimiento).
## El barrio está hecho de miles de piezas sueltas: cada casilla de suelo, de acera y de asfalto
## es una pieza; cada valla, farola o barril, varias. Cada pieza es una orden de dibujo aparte.
##
## Aquí se juntan las que NUNCA cambian en pocas mallas grandes: una por trozo de 16 × 16 m y
## por material. Se ven exactamente igual (misma forma, mismo material y las texturas del suelo
## van por posición en el mundo), pero la tarjeta gráfica recibe muchísimas menos órdenes.
##
## Lo que puede cambiar se queda como estaba: lo que tiene comportamiento propio (puertas,
## ventanas, muebles que se registran o desmontan, árboles que se talan, lo construido, techos,
## coches, personajes...), lo que está en algún grupo y las paredes (que bajan cuando tapan a
## Guido): de esas solo se juntan sus piezas entre sí, por material, así siguen bajando enteras.
##
## Interruptor: F2 → "Performance · Merged neighbourhood (next game)" (Ajustes.ahorro["barrio"]).

const TROZO := 16.0  # metros de cada trozo


## Junta lo que no se mueve del barrio. `excluir`: nodos que no se tocan (con todo lo de dentro).
## Devuelve [piezas antes, piezas después].
static func fundir(mundo: Node3D, excluir: Array) -> Array:
	var fuera := {}
	for n in excluir:
		if n is Node:
			fuera[n] = true
	var grupos := {}  # clave -> [Transform3D origen del trozo, [[MeshInstance3D, Transform3D]...], plantilla]
	var antes := 0
	for hijo in mundo.get_children():
		if fuera.has(hijo) or not _quieto(hijo):
			continue
		var pila: Array[Node] = [hijo]
		while not pila.is_empty():
			var n: Node = pila.pop_back()
			if n != hijo and not _quieto(n):
				continue
			if n is Node3D and not n.visible:
				continue
			for h in n.get_children():
				pila.append(h)
			if n is MeshInstance3D and _se_puede_juntar(n):
				antes += 1
				var mi: MeshInstance3D = n
				var p := mi.global_position
				var trozo := Vector2i(floori(p.x / TROZO), floori(p.z / TROZO))
				var clave := "%s|%s" % [trozo, _clave_dibujo(mi)]
				if not grupos.has(clave):
					grupos[clave] = [Vector3(trozo.x * TROZO, 0, trozo.y * TROZO), [], mi]
				grupos[clave][1].append(mi)
	var despues := 0
	for clave in grupos:
		var g: Array = grupos[clave]
		var lista: Array = g[1]
		if lista.size() < 2:
			despues += lista.size()
			continue
		var origen: Vector3 = g[0]
		var nueva := juntar(lista, Transform3D(Basis(), origen).affine_inverse())
		nueva.position = origen
		mundo.add_child(nueva)
		despues += 1
	return [antes, despues]


## Junta las piezas de dentro de un nodo (por ejemplo una pared) por material, sin moverlas de
## sitio: el nodo sigue siendo el mismo (se puede escalar o esconder entero).
static func fundir_dentro(raiz: Node3D) -> void:
	var grupos := {}
	for n in raiz.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		if not _se_puede_juntar(mi) or not mi.is_visible_in_tree():
			continue
		var clave := _clave_dibujo(mi)
		if not grupos.has(clave):
			grupos[clave] = []
		grupos[clave].append(mi)
	for clave in grupos:
		var lista: Array = grupos[clave]
		if lista.size() < 2:
			continue
		var nueva := juntar(lista, raiz.global_transform.affine_inverse())
		raiz.add_child(nueva)


## Una malla nueva con todas las piezas (con su posición relativa a `a_local`) y quita las viejas.
static func juntar(lista: Array, a_local: Transform3D) -> MeshInstance3D:
	var modelo: MeshInstance3D = lista[0]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for mi in lista:
		var t: Transform3D = a_local * mi.global_transform
		for s in mi.mesh.get_surface_count():
			st.append_from(mi.mesh, s, t)
	var nueva := MeshInstance3D.new()
	nueva.name = "Fundido"
	nueva.mesh = st.commit()
	nueva.material_override = modelo.material_override if modelo.material_override else modelo.mesh.surface_get_material(0)
	if modelo.material_override == null and modelo.get_surface_override_material_count() > 0 and modelo.get_surface_override_material(0):
		nueva.material_override = modelo.get_surface_override_material(0)
	nueva.material_overlay = modelo.material_overlay
	nueva.cast_shadow = modelo.cast_shadow
	nueva.layers = modelo.layers
	nueva.gi_mode = modelo.gi_mode
	nueva.visibility_range_begin = modelo.visibility_range_begin
	nueva.visibility_range_end = modelo.visibility_range_end
	nueva.visibility_range_end_margin = modelo.visibility_range_end_margin
	nueva.visibility_range_fade_mode = modelo.visibility_range_fade_mode
	for mi in lista:
		mi.get_parent().remove_child(mi)
		mi.queue_free()
	return nueva


## ¿Este nodo es "quieto" (sin comportamiento propio, sin grupos, no es algo que se mueva)?
static func _quieto(n: Node) -> bool:
	if n.get_script() != null or not n.get_groups().is_empty():
		return false
	if n is RigidBody3D or n is CharacterBody3D or n is AnimatableBody3D or n is VehicleBody3D:
		return false
	if n is Skeleton3D or n is AnimationPlayer or n is AnimationMixer:
		return false
	return n is Node3D


static func _se_puede_juntar(mi: MeshInstance3D) -> bool:
	if mi.mesh == null or mi.skeleton != NodePath("") and mi.has_node(mi.skeleton) and mi.get_node(mi.skeleton) is Skeleton3D:
		return false
	if mi.transparency > 0.0 or mi.get_child_count() > 0:
		return false
	if not mi.get_meta_list().is_empty():
		return false  # alguien la busca por su marca: mejor no tocarla
	# Un solo material para toda la pieza (el general, o una sola superficie)
	if mi.material_override == null:
		if mi.mesh.get_surface_count() != 1:
			return false
		var m: Material = mi.get_surface_override_material(0) if mi.get_surface_override_material_count() > 0 else null
		if m == null and mi.mesh.surface_get_material(0) == null:
			return false
	return true


## Lo que tiene que ser igual para que dos piezas se puedan dibujar como una.
static func _clave_dibujo(mi: MeshInstance3D) -> String:
	var mat: Material = mi.material_override
	if mat == null:
		mat = mi.get_surface_override_material(0) if mi.get_surface_override_material_count() > 0 else null
	if mat == null:
		mat = mi.mesh.surface_get_material(0)
	var formato := 0
	if mi.mesh is ArrayMesh:
		for s in mi.mesh.get_surface_count():
			formato |= mi.mesh.surface_get_format(s) & (Mesh.ARRAY_FORMAT_NORMAL | Mesh.ARRAY_FORMAT_TANGENT | Mesh.ARRAY_FORMAT_COLOR | Mesh.ARRAY_FORMAT_TEX_UV | Mesh.ARRAY_FORMAT_TEX_UV2)
	else:
		formato = -1  # las formas hechas (caja, plano, cilindro...) llevan normales, tangentes y UV
	return "%d|%d|%d|%d|%d|%.1f|%.1f|%d" % [mat.get_instance_id(), mi.material_overlay.get_instance_id() if mi.material_overlay else 0,
		mi.cast_shadow, mi.layers, formato, mi.visibility_range_begin, mi.visibility_range_end, mi.gi_mode]
