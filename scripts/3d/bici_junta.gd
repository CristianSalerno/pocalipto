extends Node
## BICIS APARCADAS EN UNA SOLA PIEZA (MS-25, 26/12/2026; interruptor de F2 "Parked bikes drawn as one piece").
## Una bici son unas 45 mallas con su material (más 25 del panel y la batería en la eléctrica), y cada una se
## manda a dibujar dos veces: para verla y para su sombra. Mientras está aparcada y dormida (bici_3d.gd,
## _duerme) no se mueve nada, así que se esconde el dibujo suelto y se enseña una copia ya unida:
##   - lo pintado con bici_desgaste.gdshader va todo junto (el sombreador lleva los valores de cada material
##     en listas; cada vértice sabe cuál es el suyo), con los mismos escalones de detalle a lo lejos;
##   - el resto (batería, pantalla, cristal del faro), junto por material.
## Las piezas de verdad siguen en su sitio, escondidas: el manillar, los pedales y el faro se pueden consultar
## igual, y al montarla, empujarla o tumbarla vuelven en ese mismo paso.
## La malla unida la comparten todas las bicis del mismo tipo que tengan el manillar y las ruedas igual (las
## abandonadas, todas); solo el material es de cada una (su color y cómo quedaron los pedales).

const SOMBREADOR := preload("res://scripts/3d/bici_desgaste_junta.gdshader")
const SUELTO := preload("res://scripts/3d/bici_desgaste.gdshader")
const BiciHD := preload("res://scripts/3d/bici_hd.gd")
const D := preload("res://scripts/3d/bici_hd_datos.gd")
## Escalones de detalle de la malla unida: en cada uno, cada pieza usa el suyo más gastado que no lo pase
const ESCALONES := [0.004, 0.01, 0.024, 0.055, 0.11, 0.18, 0.32]

static var _moldes := {}  # tipo de bici → piezas ya leídas (lo que no depende de la postura)
static var _de_serie := {}  # tipo → las mallas con todo derecho (las de las abandonadas): siempre a mano
static var _mallas := {}  # tipo + postura → WeakRef de las mallas unidas

var bici: Node3D
var _dibujos: Array[MeshInstance3D] = []
var _material: ShaderMaterial
var _encargada := false


static func activo() -> bool:
	return Ajustes.con_ahorro("bicis_juntas")


## La bici se durmió: que se junte en cuanto haya un hueco.
static func dormir(b: Node3D) -> void:
	if b.cadena_salida:
		return  # (con la cadena colgando se queda suelta: la malla unida la lleva puesta)
	var j: Node = b.get_node_or_null("BiciJunta")
	if j == null:
		j = Node.new()
		j.set_script(load("res://scripts/3d/bici_junta.gd"))
		j.name = "BiciJunta"
		j.bici = b
		b.add_child(j)
	j.set_process(true)


## La bici despertó (o le van a cambiar el dibujo): vuelven las piezas sueltas ahora mismo.
static func despertar(b: Node3D) -> void:
	var j: Node = b.get_node_or_null("BiciJunta")
	if j:
		j.set_process(false)
		j._soltar()


## Solo mira el interruptor (lo cambian desde F2 con la bici dormida).
func _process(_delta: float) -> void:
	var quiere := activo()
	if quiere and _dibujos.is_empty() and not _encargada:
		_encargada = true
		Reparto.encargar(_juntar, Reparto.NORMAL)
	elif not quiere and not _dibujos.is_empty():
		_soltar()


func _soltar() -> void:
	for d in _dibujos:
		d.queue_free()
		d.visible = false
	_dibujos.clear()
	if is_instance_valid(bici) and bici._cuerpo:
		bici._cuerpo.visible = true


func _juntar() -> void:
	_encargada = false
	if not is_inside_tree() or not is_processing() or not activo() or not _dibujos.is_empty():
		return
	if bici.faro.visible or not bici._cuerpo.visible or not _poner():
		return
	bici._cuerpo.visible = false


## Cuelga la copia unida. false: esta bici no se puede juntar.
func _poner() -> bool:
	if bici._pedales.size() != 2:
		return false  # (la bici de antes, la de cajas y tubos, se queda suelta: es solo para comparar)
	var molde := _molde(bici)
	if molde.is_empty():
		return false
	for grupo in _mallas_de(bici, molde):
		var mi := MeshInstance3D.new()
		mi.name = "Junta"
		mi.mesh = grupo.malla
		mi.visibility_range_end = grupo.lejos
		mi.cast_shadow = grupo.sombra
		for i in grupo.materiales.size():
			var m = grupo.materiales[i]
			if m is String:
				m = _material_junto(molde) if m == "desgaste" else bici.luz_faro
			mi.set_surface_override_material(i, m)
		mi.transform = bici._cuerpo.transform
		bici.add_child(mi)
		_dibujos.append(mi)
	return true


## El material de esta bici: los mismos valores que sus materiales sueltos, en listas.
func _material_junto(molde: Dictionary) -> ShaderMaterial:
	var sueltos := {}
	for mi: MeshInstance3D in bici._cuerpo.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.material_override:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i)
			if m is ShaderMaterial and m.shader == SUELTO:
				sueltos[mi.mesh.surface_get_material(i).resource_name] = m
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = SOMBREADOR
	var base := PackedVector3Array()
	var rayon := PackedVector3Array()
	var uno := PackedVector4Array()
	var dos := PackedVector4Array()
	var de_serie := Color(0.58, 0.57, 0.54)
	var moja := PackedFloat32Array()
	var mojado := 0.0
	for nombre in molde.nombres:
		var m: ShaderMaterial = sueltos.get(nombre)
		moja.append(0.0)
		if m == null:
			base.append(Vector3.ZERO)
			rayon.append(Vector3.ZERO)
			uno.append(Vector4.ZERO)
			dos.append(Vector4.ZERO)
			continue
		var c: Color = (m.get_shader_parameter("color_base") as Color).srgb_to_linear()
		base.append(Vector3(c.r, c.g, c.b))
		var cr = m.get_shader_parameter("color_rayon")
		c = (cr if cr is Color else de_serie).srgb_to_linear()
		rayon.append(Vector3(c.r, c.g, c.b))
		uno.append(Vector4(m.get_shader_parameter("metal_base"), m.get_shader_parameter("rugosidad_base"), m.get_shader_parameter("rayones"), m.get_shader_parameter("oxido")))
		dos.append(Vector4(m.get_shader_parameter("mugre"), m.get_shader_parameter("polvo_abajo"), m.get_shader_parameter("altura_polvo"), m.get_shader_parameter("emision")))
		_material.set_shader_parameter("ruido", m.get_shader_parameter("ruido"))
		_material.set_shader_parameter("rayas", m.get_shader_parameter("rayas"))
		# La lluvia: mojado_3d.gd solo moja los materiales que ya tienen "mojado" puesto (hoy, la pintura)
		var agua = m.get_shader_parameter("mojado")
		if agua != null:
			moja[moja.size() - 1] = 1.0
			mojado = agua
	_material.set_shader_parameter("t_color_base", base)
	_material.set_shader_parameter("t_color_rayon", rayon)
	_material.set_shader_parameter("t_uno", uno)
	_material.set_shader_parameter("t_dos", dos)
	_material.set_shader_parameter("t_moja", moja)
	_material.set_shader_parameter("mojado", mojado)
	_material.set_shader_parameter("fase", bici.fase_pedal)
	_material.set_shader_parameter("pedalier", D.PEDALIER)
	_material.set_shader_parameter("pedal", D.PEDAL)
	return _material


# ---------------------------------------------------------------- la malla unida

## Las piezas visibles de la bici, siempre en el mismo orden.
static func _piezas(b: Node3D) -> Array:
	return b._cuerpo.find_children("*", "MeshInstance3D", true, false).filter(func(mi): return mi.visible and mi.mesh != null)


## Dónde está una pieza dentro del dibujo, con las bielas a cero (su giro lo pone el sombreador).
static func _sitio(b: Node3D, mi: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n := mi
	while n != b._cuerpo:
		t = (Transform3D(Basis.IDENTITY, n.position) if n == b.bielas or n in b._pedales else n.transform) * t
		n = n.get_parent()
	return t


## Lee las piezas de un tipo de bici: una vez por tipo (se hace al cargar, ver muestra()).
static func _molde(b: Node3D) -> Dictionary:
	var piezas := _piezas(b)
	if _moldes.has(b.tipo):
		return _moldes[b.tipo] if _moldes[b.tipo].piezas == piezas.size() else {}
	var nombres: Array = BiciHD.MATERIALES.keys()
	var grupos := {}
	for np in piezas.size():
		var mi: MeshInstance3D = piezas[np]
		var parte := 0.0
		if b._pedales[1].is_ancestor_of(mi):
			parte = 2.0
		elif b._pedales[0].is_ancestor_of(mi):
			parte = 3.0
		elif b.bielas.is_ancestor_of(mi):
			parte = 1.0
		for s in mi.mesh.get_surface_count():
			var m := mi.get_active_material(s)
			var que = m
			var k := 0
			if m is ShaderMaterial and m.shader == SUELTO:
				que = "desgaste"
				k = nombres.find(mi.mesh.surface_get_material(s).resource_name)
			elif m == b.luz_faro:
				que = "faro"
			var clave := "%d_%d" % [roundi(mi.visibility_range_end), mi.cast_shadow]
			if not grupos.has(clave):
				grupos[clave] = {"lejos": mi.visibility_range_end, "sombra": mi.cast_shadow, "capas": {}}
			var capas: Dictionary = grupos[clave].capas
			if not capas.has(que):
				capas[que] = {"trozos": [], "uv": PackedVector2Array(), "c0": PackedVector3Array(), "c1": PackedVector3Array(), "indices": PackedInt32Array(), "niveles": []}
				for e in ESCALONES:
					capas[que].niveles.append(PackedInt32Array())
			var capa: Dictionary = capas[que]
			var a := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var primero: int = capa.uv.size()
			var uv := PackedVector2Array()
			uv.resize(v.size())
			uv.fill(Vector2(k, parte))
			capa.trozos.append([np, v, a[Mesh.ARRAY_NORMAL]])
			capa.uv.append_array(uv)
			capa.c0.append_array(v)
			capa.c1.append_array(a[Mesh.ARRAY_NORMAL])
			capa.indices.append_array(_corridos(a[Mesh.ARRAY_INDEX], primero))
			# Los escalones de detalle de la pieza (los calculó Godot al importarla)
			var suyos: Array = RenderingServer.mesh_get_surface(mi.mesh.get_rid(), s).get("lods", []) if not mi.mesh is PrimitiveMesh else []
			for e in ESCALONES.size():
				var mejor = a[Mesh.ARRAY_INDEX]
				for l in suyos:
					if l.edge_length <= ESCALONES[e]:
						mejor = l.index_data
				capa.niveles[e].append_array(_corridos(mejor, primero))
	_moldes[b.tipo] = {"piezas": piezas.size(), "nombres": nombres, "grupos": grupos}
	return _moldes[b.tipo]


static func _corridos(de, cuanto: int) -> PackedInt32Array:
	var r := PackedInt32Array()
	if de is PackedByteArray:  # (así los guarda la tarjeta: de 16 bits)
		r.resize(de.size() / 2)
		for i in r.size():
			r[i] = de.decode_u16(i * 2) + cuanto
	else:
		r.resize(de.size())
		for i in r.size():
			r[i] = de[i] + cuanto
	return r


static func _mallas_de(b: Node3D, molde: Dictionary) -> Array:
	var sitios: Array[Transform3D] = []
	var firma: String = b.tipo
	for mi in _piezas(b):
		var t := _sitio(b, mi)
		sitios.append(t)
		firma += "|%.4v%.4v%.4v" % [t.basis.x, t.basis.y, t.origin]
	var guardadas = _mallas.get(firma)
	if guardadas:
		var vivas: Array = guardadas.map(func(g): return {"malla": g.malla.get_ref(), "lejos": g.lejos, "sombra": g.sombra, "materiales": g.materiales})
		if vivas.all(func(g): return g.malla != null):
			return vivas
	var r := []
	for clave in molde.grupos:
		var g: Dictionary = molde.grupos[clave]
		var malla := ArrayMesh.new()
		var materiales := []
		for que in g.capas:
			var capa: Dictionary = g.capas[que]
			var v := PackedVector3Array()
			var n := PackedVector3Array()
			for t in capa.trozos:
				var x: Transform3D = sitios[t[0]]
				v.append_array(x * (t[1] as PackedVector3Array))
				n.append_array(Transform3D(x.basis, Vector3.ZERO) * (t[2] as PackedVector3Array))
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = v
			a[Mesh.ARRAY_NORMAL] = n
			a[Mesh.ARRAY_INDEX] = capa.indices
			var formato := 0
			if que is String and que == "desgaste":
				a[Mesh.ARRAY_TEX_UV] = capa.uv
				a[Mesh.ARRAY_CUSTOM0] = capa.c0.to_byte_array().to_float32_array()
				a[Mesh.ARRAY_CUSTOM1] = capa.c1.to_byte_array().to_float32_array()
				formato = (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
			var niveles := {}
			var antes: int = capa.indices.size()
			for e in ESCALONES.size():
				if capa.niveles[e].size() < antes:
					niveles[ESCALONES[e]] = capa.niveles[e]
					antes = capa.niveles[e].size()
			malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], niveles, formato)
			materiales.append(que)
		# (los pedales giran dentro del sombreador: que la caja los cubra en cualquier postura)
		if g.capas.has("desgaste"):
			var radio: float = Vector2(D.PEDAL.y, D.PEDAL.z).length() + 0.12
			malla.custom_aabb = malla.get_aabb().merge(AABB(D.PEDALIER - Vector3(0.2, radio, radio), Vector3(0.4, radio * 2.0, radio * 2.0)))
		r.append({"malla": malla, "lejos": g.lejos, "sombra": g.sombra, "materiales": materiales})
	_mallas[firma] = r.map(func(g): return {"malla": weakref(g.malla), "lejos": g.lejos, "sombra": g.sombra, "materiales": g.materiales})
	for f in _mallas.keys():  # (las posturas que ya nadie usa no se guardan)
		if _mallas[f].any(func(g): return g.malla.get_ref() == null):
			_mallas.erase(f)
	return r


## Para la pantalla de carga (precalentar.gd): junta esta bici de muestra sin esconder nada. Así quedan leídas
## las piezas de su tipo, hecha la malla de las abandonadas y preparado el sombreador.
static func muestra(b: Node3D) -> void:
	if not activo():
		return
	var j := Node.new()
	j.set_script(load("res://scripts/3d/bici_junta.gd"))
	j.bici = b
	b.add_child(j)
	j.set_process(false)
	if j._poner():
		_de_serie[b.tipo] = j._dibujos.map(func(d): return d.mesh)
