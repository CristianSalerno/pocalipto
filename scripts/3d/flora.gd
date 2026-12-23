extends RefCounted
## FLORA: convierte los modelos bajados (assets/mundo/modelos/*.glb, de Quaternius, CC0; ver CREDITOS.md)
## en mallas listas para dibujar miles de copias con MultiMesh:
##   - junta todas las piezas del modelo en una sola malla (una "superficie" por material),
##   - la deja parada en el suelo (la base en y = 0) y del alto que se pida, en metros,
##   - cambia sus materiales por shaders/planta.gdshader (viento, hojas recortadas, círculo transparente).
## Se guarda lo hecho: pedir dos veces el mismo modelo no lo vuelve a cargar.

const CARPETA := "res://assets/mundo/modelos/"
const SHADER := preload("res://shaders/planta.gdshader")
const Corteza = preload("res://scripts/3d/corteza.gd")

static var _mallas := {}  # "nombre|alto|rigidez" -> ArrayMesh
## Todos los materiales hechos aquí (mundo_grande.gd les pasa el círculo transparente de la cámara).
static var materiales: Array[ShaderMaterial] = []
## Materiales de tronco de los modelos de árboles: [material, modo de corteza, relieve]. Se les pone
## o se les quita la corteza con el interruptor "arboles_nuevos" (scripts/fisica.gd).
static var _troncos: Array = []
## Partes de los modelos que son madera (sin textura propia): se les pega la corteza de scripts/3d/corteza.gd
const MADERAS := ["Wood", "LightWood", "Wood_Light", "White", "Atlas"]
const ARBOLES_MODELO := ["pine", "tree", "willow", "birch", "wood_log"]


## La malla de un modelo, de "alto" metros. rigidez: 0,3 pasto · 1 planta · 3 arbusto · 6 árbol.
## traslucidez: cuánta luz atraviesa las hojas (0 = nada).
static func malla(nombre: String, alto: float, rigidez := 1.0, traslucidez := 0.3) -> ArrayMesh:
	var clave := "%s|%.2f|%.2f" % [nombre, alto, rigidez]
	if _mallas.has(clave):
		return _mallas[clave]
	var escena: PackedScene = load(CARPETA + nombre + ".glb")
	var raiz: Node = escena.instantiate()
	# Piezas y dónde está cada una respecto a la raíz del modelo
	var piezas := []
	var caja := AABB()
	var primera := true
	for mi in raiz.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D()
		var n: Node = mi
		while n != raiz and n is Node3D:
			t = (n as Node3D).transform * t
			n = n.get_parent()
		piezas.append([mi, t])
		var c: AABB = t * (mi as MeshInstance3D).mesh.get_aabb()
		caja = c if primera else caja.merge(c)
		primera = false
	# De pie en el suelo, centrado y del alto pedido
	var escala := alto / maxf(caja.size.y, 0.001)
	var ajuste := Transform3D(Basis().scaled(Vector3.ONE * escala), Vector3(-caja.get_center().x * escala, -caja.position.y * escala, -caja.get_center().z * escala))
	var por_material := {}  # material original -> SurfaceTool
	for p in piezas:
		var mi: MeshInstance3D = p[0]
		for s in mi.mesh.get_surface_count():
			var mat: Material = mi.get_active_material(s)
			if not por_material.has(mat):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				por_material[mat] = st
			(por_material[mat] as SurfaceTool).append_from(mi.mesh, s, ajuste * p[1])
	var final := ArrayMesh.new()
	for mat in por_material:
		var st: SurfaceTool = por_material[mat]
		st.commit(final)
		var m := _material(mat, alto, rigidez, traslucidez)
		_corteza(m, mat, nombre, caja)
		final.surface_set_material(final.get_surface_count() - 1, m)
	raiz.free()
	final = con_lods(final)
	_mallas[clave] = final
	return final


## RENDIMIENTO (21/12/2026, mejora "lods" de F2 → Rendimiento): versiones con menos triángulos de
## la malla (LOD), como las que Godot hace solo al importar un modelo. Al juntar las piezas con
## SurfaceTool se perdían. El motor elige sola cuál usar según lo chica que se ve en pantalla, con
## un error de menos de un píxel (mesh_lod_threshold): de cerca, la de siempre; de lejos, la simple.
static func con_lods(m: ArrayMesh) -> ArrayMesh:
	if not Engine.get_main_loop().root.get_node("Ajustes").con_ahorro("lods"):
		return m
	var im := ImporterMesh.new()
	for s in m.get_surface_count():
		im.add_surface(m.surface_get_primitive_type(s), m.surface_get_arrays(s), [], {}, m.surface_get_material(s), m.surface_get_name(s))
	im.generate_lods(60.0, 25.0, [])
	var r := im.get_mesh()
	return r if r and r.get_surface_count() == m.get_surface_count() else m


static func _material(original: Material, alto: float, rigidez: float, traslucidez: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("alto_modelo", alto)
	m.set_shader_parameter("rigidez", rigidez)
	if original is BaseMaterial3D:
		var b: BaseMaterial3D = original
		m.set_shader_parameter("color", b.albedo_color)
		m.set_shader_parameter("rugosidad", clampf(b.roughness, 0.6, 1.0))
		if b.albedo_texture:
			m.set_shader_parameter("textura", b.albedo_texture)
			m.set_shader_parameter("con_textura", true)
		if b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			m.set_shader_parameter("recorte", 0.45)  # hojas: se recortan, no se mezclan
			m.set_shader_parameter("traslucidez", traslucidez)
	materiales.append(m)
	return m


## Si la parte es el tronco de un árbol, le pone corteza: a los que no traen textura, la de
## Quaternius pegada desde los lados; a los que sí, relieve sacado de su propia textura.
static func _corteza(m: ShaderMaterial, original: Material, nombre: String, caja: AABB) -> void:
	var es_arbol := false
	for a in ARBOLES_MODELO:
		if nombre.contains(a):
			es_arbol = true
	if not es_arbol or original == null:
		return
	var nombre_mat := original.resource_name
	var modo := 0
	var relieve := 0.0
	if nombre_mat in MADERAS:
		if nombre_mat == "Atlas" and not nombre.begins_with("dead_tree"):
			return  # en los demás modelos, el atlas puede ser hojas
		modo = 1
		m.set_shader_parameter("corteza_tex", load(Corteza.TEX_CORTEZA))
		m.set_shader_parameter("corteza_media", Corteza.media())
		m.set_shader_parameter("abedul", nombre_mat == "White")
		m.set_shader_parameter("corteza_contraste", 0.55 if nombre_mat == "White" else 0.9)
		# Los troncos caídos están tumbados: la veta de la corteza va a lo largo
		var eje := 1
		if caja.size.x > caja.size.y * 1.5 and caja.size.x >= caja.size.z:
			eje = 0
		elif caja.size.z > caja.size.y * 1.5:
			eje = 2
		m.set_shader_parameter("corteza_eje", eje)
		# Repeticiones por metro (la malla se escala al alto pedido: se compensa)
		m.set_shader_parameter("corteza_escala", 1.3)
	elif nombre_mat.begins_with("Bark"):
		relieve = 0.6
	else:
		return
	_troncos.append([m, modo, relieve])
	_poner_corteza_a(m, modo, relieve, Corteza.encendido())


static func _poner_corteza_a(m: ShaderMaterial, modo: int, relieve: float, si: bool) -> void:
	m.set_shader_parameter("modo_corteza", modo if si else 0)
	m.set_shader_parameter("relieve_bump", relieve if si else 0.0)


## Anota la copia de un material de aquí (scripts/3d/pueblos/alamo.gd), para que también le lleguen el
## círculo transparente de la cámara y el interruptor de la corteza.
static func sumar_copia(copia: ShaderMaterial, original: ShaderMaterial) -> void:
	materiales.append(copia)
	for t in _troncos.duplicate():
		if t[0] == original:
			_troncos.append([copia, t[1], t[2]])


## Interruptor "arboles_nuevos": pone o quita la corteza de todos los modelos de árboles.
static func poner_corteza(si: bool) -> void:
	for t in _troncos:
		_poner_corteza_a(t[0], t[1], t[2], si)


## Un MultiMesh con copias de una malla en los sitios dados (Transform3D en el mundo).
static func copias(malla_: Mesh, sitios: Array, sombra := false, hasta := 60.0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malla_
	mm.instance_count = sitios.size()
	for i in sitios.size():
		mm.set_instance_transform(i, sitios[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = hasta
	mmi.visibility_range_end_margin = 6.0
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	return mmi
