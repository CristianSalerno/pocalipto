extends RefCounted
## PERSONAJES BARATOS (R-04 del plan de rendimiento).
## Cada infectado o superviviente se construye con unas 70 piezas sueltas (esferas y cajitas, ver
## guido_caricatura.gd), y cada pieza es una orden de dibujo aparte para la tarjeta gráfica (y otra
## más para su sombra). Con 60 infectados eran más de 4.000 piezas.
##
## Aquí se "funden": todas las piezas que se mueven juntas (las que cuelgan de la misma
## articulación: cabeza con cara, pelo y gafas; el pecho con la camiseta; cada tramo de brazo y
## pierna...) pasan a ser UNA sola malla. Quedan unas 11 piezas por personaje y se ve igual:
## la forma es la misma y el color de cada trocito lo pone un material compartido por todos
## (cada malla lleva su lista de colores, como una paleta).
## Las mallas fundidas se guardan y se reutilizan: muchos infectados tienen la misma forma.
##
## Lo que no se puede fundir se queda suelto: lo que brilla (ojos del infectado, bultos verdes),
## lo transparente y lo que tiene textura. Las piezas escondidas se quitan.
##
## Interruptor: F2 → "Performance · Cheap characters" (Ajustes.ahorro["personajes"]).

const MAX_COLORES := 16  # colores distintos por malla fundida (lo que permite Godot por pieza)

const CODIGO := """
shader_type spatial;
// Igual que el StandardMaterial3D de las piezas sueltas (difusa Burley, especular GGX),
// pero el color sale de la paleta de cada pieza: UV.x dice qué color y UV.y la rugosidad.
instance uniform vec4 c0; instance uniform vec4 c1; instance uniform vec4 c2; instance uniform vec4 c3;
instance uniform vec4 c4; instance uniform vec4 c5; instance uniform vec4 c6; instance uniform vec4 c7;
instance uniform vec4 c8; instance uniform vec4 c9; instance uniform vec4 c10; instance uniform vec4 c11;
instance uniform vec4 c12; instance uniform vec4 c13; instance uniform vec4 c14; instance uniform vec4 c15;
varying flat vec3 color_pieza;
varying flat float rugosidad;

void vertex() {
	int i = int(UV.x + 0.5);
	vec4 c = c0;
	if (i == 1) c = c1; else if (i == 2) c = c2; else if (i == 3) c = c3;
	else if (i == 4) c = c4; else if (i == 5) c = c5; else if (i == 6) c = c6;
	else if (i == 7) c = c7; else if (i == 8) c = c8; else if (i == 9) c = c9;
	else if (i == 10) c = c10; else if (i == 11) c = c11; else if (i == 12) c = c12;
	else if (i == 13) c = c13; else if (i == 14) c = c14; else if (i == 15) c = c15;
	color_pieza = c.rgb;
	rugosidad = UV.y;
}

void fragment() {
	ALBEDO = color_pieza;
	ROUGHNESS = rugosidad;
}
"""

static var _material: ShaderMaterial = null
static var _mallas := {}  # clave de la forma -> ArrayMesh fundida (compartida)
static var _arrays := {}  # malla original -> [vértices, normales] sin índices


static func material() -> ShaderMaterial:
	if _material == null:
		var s := Shader.new()
		s.code = CODIGO
		_material = ShaderMaterial.new()
		_material.shader = s
	return _material


## Funde las piezas de un muñeco. `articulaciones`: los nodos que se mueven (los del rig de
## guido_caricatura.gd) y la raíz. Devuelve cuántas piezas quedan.
static func fundir(raiz: Node3D, articulaciones: Array) -> int:
	var es_articulacion := {}
	for a in articulaciones:
		if a is Node3D:
			es_articulacion[a] = true
	es_articulacion[raiz] = true
	var quedan := 0
	for a in es_articulacion.keys():
		quedan += _fundir_articulacion(a, es_articulacion)
	return quedan


static func _fundir_articulacion(art: Node3D, es_articulacion: Dictionary) -> int:
	# Las piezas que cuelgan de esta articulación (también a través de nodos que no se mueven,
	# como las gafas o la estampa de la camiseta), con su posición respecto a ella
	var piezas: Array = []  # [MeshInstance3D, Transform3D]
	var sueltas := 0
	var pila: Array = [[art, Transform3D()]]
	while not pila.is_empty():
		var par: Array = pila.pop_back()
		var nodo: Node = par[0]
		for h in nodo.get_children():
			if es_articulacion.has(h) or not (h is Node3D):
				continue
			var t: Transform3D = par[1] * h.transform
			if h is MeshInstance3D:
				var mi: MeshInstance3D = h
				if not mi.visible:
					mi.queue_free()  # escondida (por ejemplo las pupilas del infectado): fuera
					continue
				if _se_puede_fundir(mi):
					piezas.append([mi, t])
				else:
					sueltas += 1
			if h.get_child_count() > 0 and h.visible:
				pila.append([h, t])
	if piezas.size() < 2:
		return sueltas + piezas.size()
	# Paleta: cada color distinto, un hueco
	var colores: Array[Color] = []
	var capas := 0
	var clave := ""
	var fuera: Array = []
	for p in piezas:
		var mat: StandardMaterial3D = p[0].material_override
		var c := mat.albedo_color
		var hueco := colores.find(c)
		if hueco < 0:
			if colores.size() >= MAX_COLORES:
				fuera.append(p)
				continue
			colores.append(c)
			hueco = colores.size() - 1
		capas |= p[0].layers
		clave += "%d|%s|%d|%.2f;" % [p[0].mesh.get_instance_id(), p[1], hueco, mat.roughness]
	for p in fuera:
		piezas.erase(p)
	var malla: ArrayMesh = _mallas.get(clave)
	if malla == null:
		malla = _crear_malla(piezas, colores)
		if _mallas.size() > 2000:
			_mallas.clear()  # por si acaso (nunca debería llegar)
		_mallas[clave] = malla
	var mi := MeshInstance3D.new()
	mi.name = "Fundido"
	mi.mesh = malla
	mi.material_override = material()
	mi.layers = capas
	for i in colores.size():
		mi.set_instance_shader_parameter("c%d" % i, colores[i])  # (Godot ya lo pasa a color lineal, como el albedo)
	art.add_child(mi)
	for p in piezas:
		var vieja: MeshInstance3D = p[0]
		vieja.get_parent().remove_child(vieja)
		vieja.queue_free()
	return sueltas + fuera.size() + 1


## Solo las piezas de color liso (sin brillo, transparencia ni textura).
static func _se_puede_fundir(mi: MeshInstance3D) -> bool:
	var m := mi.material_override as StandardMaterial3D
	if m == null or mi.mesh == null or mi.mesh.get_surface_count() != 1 or mi.material_overlay != null:
		return false
	if mi.get_child_count() > 0 or mi.transparency > 0.0 or mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
		return false
	return m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and not m.emission_enabled \
		and m.albedo_texture == null and not m.vertex_color_use_as_albedo and m.metallic == 0.0 \
		and m.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL and m.albedo_color.a >= 1.0 \
		and m.cull_mode == BaseMaterial3D.CULL_BACK and m.normal_texture == null and m.next_pass == null


static func _crear_malla(piezas: Array, colores: Array[Color]) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normales := PackedVector3Array()
	var uvs := PackedVector2Array()
	for p in piezas:
		var mi: MeshInstance3D = p[0]
		var t: Transform3D = p[1]
		var base := _arrays_de(mi.mesh)
		var mat: StandardMaterial3D = mi.material_override
		vertices.append_array(t * (base[0] as PackedVector3Array))
		# Las normales, como las calcula Godot con una pieza estirada (inversa traspuesta);
		# el sombreador las vuelve a normalizar
		var tn := Transform3D(t.basis.inverse().transposed(), Vector3.ZERO)
		normales.append_array(tn * (base[1] as PackedVector3Array))
		var uv := PackedVector2Array()
		uv.resize((base[0] as PackedVector3Array).size())
		uv.fill(Vector2(colores.find(mat.albedo_color), mat.roughness))
		uvs.append_array(uv)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normales
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


## Vértices y normales de una malla, sin índices (cada triángulo con sus tres vértices).
static func _arrays_de(malla: Mesh) -> Array:
	if _arrays.has(malla):
		return _arrays[malla]
	var a := malla.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var idx = a[Mesh.ARRAY_INDEX]
	if idx is PackedInt32Array and idx.size() > 0:
		var v2 := PackedVector3Array()
		var n2 := PackedVector3Array()
		v2.resize(idx.size())
		n2.resize(idx.size())
		for i in idx.size():
			v2[i] = v[idx[i]]
			n2[i] = n[idx[i]]
		v = v2
		n = n2
	var r := [v, n]
	_arrays[malla] = r
	return r
