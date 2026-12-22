class_name OjosBrillantes
extends RefCounted
## El resplandor de los ojos de los infectados: de noche se ven desde lejos como dos puntitos de luz.
## No son luces de verdad (no alumbran): un cuadradito por ojo que mira siempre a la cámara, y que de lejos no se
## achica más allá de un par de píxeles. La malla se comparte entre los que tienen la misma cabeza y el material entre todos.
##   OjosBrillantes.poner(rig, capa)   # rig de PersonajeBarato con receta "zombi"
##   OjosBrillantes.apagar(rig)        # al morir

static var _mallas := {}   # cuerpo|cara -> malla
static var _material: ShaderMaterial


static func poner(rig: Dictionary, capa := 1) -> void:
	var p: PersonajeBarato = rig["personaje"]
	var z: Dictionary = p.receta.get("zombi", {})
	if z.get("tipo_ojos", 0.0) <= 0.0:
		return
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = preload("res://scripts/3d/personajes/ojos_brillantes.gdshader")
	var m := MeshInstance3D.new()
	m.name = "OjosBrillantes"
	m.mesh = _malla(p.cuerpo, PersonajeBarato._cara(p.receta))
	m.material_override = _material
	m.layers = capa
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.extra_cull_margin = 1.0
	var muerto: int = z.get("ojo_muerto", 0)
	m.set_instance_shader_parameter("color", Color(String(z["iris"])))
	m.set_instance_shader_parameter("datos", Vector4(0.0 if muerto == 1 else 1.0, 0.0 if muerto == 2 else 1.0, z.get("semilla", 0.0), z.get("brillo", 0.0)))
	rig["cabeza"].add_child(m)
	rig["ojos_brillantes"] = m


## Muerto: se apaga el resplandor y quedan los ojos lechosos, sin luz.
static func apagar(rig: Dictionary) -> void:
	if not rig.has("ojos_brillantes"):
		return
	rig["ojos_brillantes"].visible = false
	var p: PersonajeBarato = rig["personaje"]
	var z: Dictionary = p.receta.get("zombi", {})
	p.malla.set_instance_shader_parameter("mirada", Vector4(1.0, 0.0, z.get("podrido", 0.0), 0.0))


## Un cuadrado por ojo, con las cuatro esquinas en el centro del ojo: el sombreador las separa.
static func _malla(c: CuerpoPersonaje, cara: String) -> ArrayMesh:
	var clave := c.nombre + "|" + cara
	if _mallas.has(clave):
		return _mallas[clave]
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ind := PackedInt32Array()
	for lado in 2:
		var caja := AABB()
		var hay := false
		for p in c.cabeza.vertices(1, cara):
			if (p.x > 0.0) == (lado == 1):
				caja = caja.expand(p) if hay else AABB(p, Vector3.ZERO)
				hay = true
		var centro: Vector3 = caja.get_center() - c.art["Cabeza"]
		centro.z = caja.position.z - c.art["Cabeza"].z   # lo de más adelante (el frente es -Z)
		for e in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			v.append(centro)
			uv.append(e)
			uv2.append(Vector2(lado, 0))
		for i in [0, 1, 2, 0, 2, 3]:
			ind.append(lado * 4 + i)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_INDEX] = ind
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_mallas[clave] = m
	return m
