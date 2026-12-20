extends RefCounted
## FLORA: convierte los modelos bajados (assets/mundo/modelos/*.glb, de Quaternius, CC0; ver CREDITOS.md)
## en mallas listas para dibujar miles de copias con MultiMesh:
##   - junta todas las piezas del modelo en una sola malla (una "superficie" por material),
##   - la deja parada en el suelo (la base en y = 0) y del alto que se pida, en metros,
##   - cambia sus materiales por shaders/planta.gdshader (viento, hojas recortadas, círculo transparente).
## Se guarda lo hecho: pedir dos veces el mismo modelo no lo vuelve a cargar.

const CARPETA := "res://assets/mundo/modelos/"
const SHADER := preload("res://shaders/planta.gdshader")

static var _mallas := {}  # "nombre|alto|rigidez" -> ArrayMesh
## Todos los materiales hechos aquí (mundo_grande.gd les pasa el círculo transparente de la cámara).
static var materiales: Array[ShaderMaterial] = []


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
		final.surface_set_material(final.get_surface_count() - 1, _material(mat, alto, rigidez, traslucidez))
	raiz.free()
	_mallas[clave] = final
	return final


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
