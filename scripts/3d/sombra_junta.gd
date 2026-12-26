extends Node3D
## SOMBRA JUNTA (MS-25): las piezas sueltas del barrio (paredes, puertas, muebles, tejados...) hacen su
## sombra todas juntas. Cada pieza se sigue DIBUJANDO igual que siempre; lo que se junta es solo la
## sombra: una malla invisible por trozo de 8 × 8 m con la forma exacta de todas. Así la luna, el sol y
## las lámparas reciben una orden por trozo y no una por pieza.
##
## Si una pieza se mueve, se rompe, se agarra, se esconde o se pone transparente, en ese mismo fotograma
## se borra de la malla y vuelve a hacer su propia sombra (`soltar`). Cuando lleva un rato quieta, vuelve.
## Quién avisa: sombra_testigo.gd (moverse, esconderse, irse), corte_camara.gd y los techos (transparencia)
## y un repaso de unas pocas piezas por fotograma (cambios de forma o de capa).
##
## La propiedad `cast_shadow` de la pieza no se toca (solo se apaga en el servidor de dibujo): quien la
## lea o copie la pieza la encuentra como siempre.
## Interruptor: F2 → "Neighbourhood casts merged shadows" (Ajustes.ahorro["sombra_junta"]).

const Testigo := preload("res://scripts/3d/sombra_testigo.gd")
const TROZO := 8.0
const TAM_MAX := 20.0  # lo más grande que esto (suelos enteros) sigue por su cuenta
const VERTICES_MAX := 6000  # las muy detalladas (o ya fundidas) también: son pocas órdenes y muchos triángulos
const REPASO := 30  # piezas que se revisan por fotograma
const LEJOS_MIN := 60.0  # las que desaparecen más cerca que esto siguen por su cuenta
const ON := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
const OFF := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
const SOLO := GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
const GRUPOS_FUERA := ["vehiculos", "bicis", "enemigos", "animales", "jugador", "personajes"]

class Trozo:
	var mi: MeshInstance3D
	var malla: ArrayMesh
	var vertices: PackedVector3Array  # como se hizo al principio
	var caja: AABB

class Pieza:
	var mi: MeshInstance3D
	var malla: Mesh
	var capas := 1
	var donde: Transform3D  # dónde está su sombra ahora
	var base_inv: Transform3D  # para llevar los vértices de donde se hizo a donde esté
	var espejo := false
	var partes: Array = []  # [Trozo, primer vértice, cuántos]
	var junto := true
	var vuelve := 0.0  # a qué hora se prueba a juntarla otra vez
	var espera := 1.0  # crece con cada vez que se suelta: lo que se mueve siempre no molesta

static var yo: Node = null
static var _de := {}  # id de la pieza dibujada -> Pieza
static var _mats := {}
static var _sirve := {}  # id del material -> [sirve, lados]

var piezas: Array = []
var trozos: Array = []
var _sueltas: Array = []
var _turno := 0
var _hora := 0.0
var _activo := true


## Llamar después de cambiar transparencia, capa o sombra de una pieza (barato si no está junta).
static func revisar(g: GeometryInstance3D) -> void:
	var p: Pieza = _de.get(g.get_instance_id())
	if p == null or not p.junto or not is_instance_valid(yo):
		return
	if yo._esta_igual(p):
		RenderingServer.instance_geometry_set_cast_shadows_setting(g.get_instance(), RenderingServer.SHADOW_CASTING_SETTING_OFF)
	else:
		yo.soltar(p)


func _ready() -> void:
	yo = self
	_de.clear()


func _exit_tree() -> void:
	if yo == self:
		yo = null
		_de.clear()


## Busca las piezas de `mundo` dentro de `zona` (x, z) y junta sus sombras. Devuelve [piezas, mallas].
func construir(mundo: Node3D, zona: Rect2) -> Array:
	var grupos := {}
	var pila: Array[Node] = [mundo]
	while not pila.is_empty():
		var n: Node = pila.pop_back()
		if n != mundo and _fuera(n):
			continue
		pila.append_array(n.get_children())
		if n is MeshInstance3D and _se_puede(n):
			var mi: MeshInstance3D = n
			var p := mi.global_position
			if zona.has_point(Vector2(p.x, p.z)):
				_apuntar(mi, grupos)
	for clave in grupos:
		_hacer_trozo(grupos[clave])
	_formas.clear()
	_activo = Ajustes.con_ahorro("sombra_junta")
	for t in trozos:
		t.mi.visible = _activo
	for p in piezas:
		var t := Testigo.new()
		t.junta = self
		t.pieza = p
		p.mi.add_child(t, false, Node.INTERNAL_MODE_BACK)
		if _activo and _esta_igual(p):
			_sombra_propia(p, false)
		else:
			soltar(p)
	return [piezas.size(), trozos.size()]


func _fuera(n: Node) -> bool:
	if n == self or n is CharacterBody3D or n is VehicleBody3D or n is Skeleton3D or n is BoneAttachment3D or n is CanvasLayer or n is Viewport:
		return true
	for g in GRUPOS_FUERA:
		if n.is_in_group(g):
			return true
	return false


func _se_puede(mi: MeshInstance3D) -> bool:
	if mi.mesh == null or mi.cast_shadow != ON or mi.skin != null or mi.mesh is ImmediateMesh:
		return false
	if mi.visibility_range_begin > 0.0 or mi.visibility_range_end > 0.0 and mi.visibility_range_end < LEJOS_MIN:
		return false
	if mi.mesh is ArrayMesh and mi.mesh.get_blend_shape_count() > 0 or mi.mesh.get_surface_count() == 0:
		return false
	var caja := mi.global_transform * mi.get_aabb()
	if maxf(caja.size.x, caja.size.z) > TAM_MAX or absf(mi.global_basis.determinant()) < 0.000000001:
		return false
	if mi.material_overlay and not _mueve_poco(mi.material_overlay):
		return false
	var vertices := 0
	for s in mi.mesh.get_surface_count():
		if mi.mesh is ArrayMesh:
			vertices += mi.mesh.surface_get_array_len(s)
			if vertices > VERTICES_MAX or mi.mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
				return false
		if not _de_material(mi.get_active_material(s))[0]:
			return false
	return true


## [¿hace una sombra maciza con su forma tal cual?, qué lados dibuja]
static func _de_material(m: Material) -> Array:
	if m == null:
		return [true, BaseMaterial3D.CULL_BACK]
	var id := m.get_instance_id()
	if _sirve.has(id):
		return _sirve[id]
	var lados := BaseMaterial3D.CULL_BACK
	var si := _mueve_poco(m)
	if m is BaseMaterial3D:
		lados = m.cull_mode
		si = si and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and m.distance_fade_mode == BaseMaterial3D.DISTANCE_FADE_DISABLED and not m.no_depth_test
	elif m is ShaderMaterial and m.shader:
		var c: String = m.shader.code
		if c.contains("cull_disabled"):
			lados = BaseMaterial3D.CULL_DISABLED
		elif c.contains("cull_front"):
			lados = BaseMaterial3D.CULL_FRONT
		si = si and not c.contains("ALPHA") and not c.contains("discard") and not c.contains("shadows_disabled") and not c.contains("depth_test_disabled")
	else:
		si = false
	_sirve[id] = [si, lados]
	return _sirve[id]


## ¿El material deja la forma como está? (el pasto que se mece, por ejemplo, no)
static func _mueve_poco(m: Material) -> bool:
	if m.next_pass and not _mueve_poco(m.next_pass):
		return false
	if m is BaseMaterial3D:
		return not m.grow and m.billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED and not m.fixed_size
	if m is ShaderMaterial and m.shader:
		var r := RegEx.create_from_string("(\\b(VERTEX|POSITION|MODELVIEW_MATRIX)(\\.\\w+)?\\s*[-+*/]?=[^=])")
		return r.search(m.shader.code) == null
	return false


func _apuntar(mi: MeshInstance3D, grupos: Dictionary) -> void:
	var p := Pieza.new()
	p.mi = mi
	p.malla = mi.mesh
	p.capas = mi.layers
	p.donde = mi.global_transform
	p.base_inv = p.donde.affine_inverse()
	p.espejo = p.donde.basis.determinant() < 0.0
	piezas.append(p)
	_de[mi.get_instance_id()] = p
	var centro := (p.donde * mi.get_aabb()).get_center()
	var t := Vector2i(floori(centro.x / TROZO), floori(centro.z / TROZO))
	for s in mi.mesh.get_surface_count():
		var clave := "%s|%d|%d" % [t, mi.layers, _de_material(mi.get_active_material(s))[1]]
		if not grupos.has(clave):
			grupos[clave] = [mi.layers, _de_material(mi.get_active_material(s))[1], []]
		grupos[clave][2].append([p, s])


func _hacer_trozo(g: Array) -> void:
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	var t := Trozo.new()
	for ps in g[2]:
		var p: Pieza = ps[0]
		var forma: Array = _forma(p.malla, ps[1])
		var desde := vertices.size()
		vertices.append_array(p.donde * (forma[0] as PackedVector3Array))
		var suyos: PackedInt32Array = forma[1]
		var i0 := indices.size()
		indices.resize(i0 + suyos.size())
		if p.espejo:  # del revés: se da la vuelta a cada triángulo
			for i in range(0, suyos.size() - 2, 3):
				indices[i0 + i] = suyos[i] + desde
				indices[i0 + i + 1] = suyos[i + 2] + desde
				indices[i0 + i + 2] = suyos[i + 1] + desde
		else:
			for i in suyos.size():
				indices[i0 + i] = suyos[i] + desde
		p.partes.append([t, desde, vertices.size() - desde])
		var caja := p.donde * p.mi.get_aabb()
		t.caja = caja if desde == 0 else t.caja.merge(caja)
	if indices.is_empty():
		return
	t.caja = t.caja.grow(2.0)
	t.vertices = vertices
	var datos := []
	datos.resize(Mesh.ARRAY_MAX)
	datos[Mesh.ARRAY_VERTEX] = vertices
	datos[Mesh.ARRAY_INDEX] = indices
	t.malla = ArrayMesh.new()
	t.malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos, [], {}, Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE)
	t.malla.custom_aabb = t.caja
	t.mi = MeshInstance3D.new()
	t.mi.name = "SombraJunta"
	t.mi.mesh = t.malla
	t.mi.material_override = _material(g[1])
	t.mi.cast_shadow = SOLO
	t.mi.layers = g[0]
	t.mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(t.mi)
	t.mi.global_transform = Transform3D.IDENTITY
	trozos.append(t)


static var _formas := {}  # solo mientras se construye

func _forma(m: Mesh, s: int) -> Array:
	var clave := Vector2i(m.get_instance_id() & 0x7fffffff, s)
	if _formas.has(clave) and _formas[clave][2] == m:
		return _formas[clave]
	var a := m.surface_get_arrays(s)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ind := PackedInt32Array()
	if a[Mesh.ARRAY_INDEX] != null and not a[Mesh.ARRAY_INDEX].is_empty():
		ind = a[Mesh.ARRAY_INDEX]
	else:
		ind.resize(v.size())
		for i in v.size():
			ind[i] = i
	_formas[clave] = [v, ind, m]
	return _formas[clave]


static func _material(lados: int) -> StandardMaterial3D:
	if not _mats.has(lados):
		var m := StandardMaterial3D.new()
		m.cull_mode = lados
		_mats[lados] = m
	return _mats[lados]


# ---------------------------------------------------------------- sacar y volver a poner

func _esta_igual(p: Pieza) -> bool:
	var mi := p.mi
	return mi.cast_shadow == ON and mi.transparency <= 0.0 and mi.layers == p.capas and mi.mesh == p.malla and mi.is_visible_in_tree()


func _sombra_propia(p: Pieza, si: bool) -> void:
	RenderingServer.instance_geometry_set_cast_shadows_setting(p.mi.get_instance(), (p.mi.cast_shadow if si else OFF) as RenderingServer.ShadowCastingSetting)


## La pieza vuelve a hacer su propia sombra, ya mismo.
func soltar(p: Pieza) -> void:
	if not p.junto:
		return
	p.junto = false
	for parte in p.partes:
		var nada := PackedByteArray()
		nada.resize(parte[2] * 12)
		_escribir(parte, nada)
	if is_instance_valid(p.mi):
		_sombra_propia(p, true)
		p.vuelve = _hora + p.espera
		p.espera = minf(p.espera * 2.0, 60.0)
		_sueltas.append(p)


func _volver(p: Pieza) -> bool:
	var ahora := p.mi.global_transform
	if (ahora.basis.determinant() < 0.0) != p.espejo:
		return false
	var caja := ahora * p.mi.get_aabb()
	for parte in p.partes:
		if not parte[0].caja.encloses(caja):
			return false
	var mover := ahora * p.base_inv
	for parte in p.partes:
		var v: PackedVector3Array = parte[0].vertices.slice(parte[1], parte[1] + parte[2])
		_escribir(parte, (mover * v).to_byte_array())
	p.donde = ahora
	p.junto = true
	_sombra_propia(p, false)
	return true


func _escribir(parte: Array, datos: PackedByteArray) -> void:
	var t: Trozo = parte[0]
	t.malla.surface_update_vertex_region(0, parte[1] * 12, datos)
	# Las lámparas guardan su sombra hecha: así se enteran de que hay que rehacerla
	RenderingServer.instance_geometry_set_cast_shadows_setting(t.mi.get_instance(), RenderingServer.SHADOW_CASTING_SETTING_SHADOWS_ONLY)


func _process(delta: float) -> void:
	_hora += delta
	var on: bool = Ajustes.con_ahorro("sombra_junta")
	if on != _activo:
		_activo = on
		for p in piezas:
			if not is_instance_valid(p.mi):
				continue
			p.espera = 0.5
			if not on:
				soltar(p)
			p.vuelve = 0.0
		for t in trozos:
			t.mi.visible = on
	if not on or piezas.is_empty():
		return
	for i in mini(REPASO, piezas.size()):
		_turno = (_turno + 1) % piezas.size()
		var p: Pieza = piezas[_turno]
		if p.junto and is_instance_valid(p.mi) and not _esta_igual(p):
			soltar(p)
	# Las sueltas que ya están quietas, de a pocas (con F2 se vuelven a juntar todas en un momento)
	for i in mini(maxi(12, _sueltas.size() / 20), _sueltas.size()):
		var p: Pieza = _sueltas.pop_front()
		if not is_instance_valid(p.mi):
			continue
		if _hora >= p.vuelve and p.mi.is_inside_tree() and _esta_igual(p):
			if p.mi.global_transform.is_equal_approx(p.donde):
				if _volver(p):
					continue
			else:  # se movió desde la última vez: a esperar que lleve un rato en el mismo sitio
				p.donde = p.mi.global_transform
			p.vuelve = _hora + 1.0
		_sueltas.append(p)
