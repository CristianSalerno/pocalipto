extends RefCounted
## ÁLAMO de plaza: sale del árbol "tree_4" del bosque (Quaternius, CC0), con su misma corteza, sus
## mismas hojas y el mismo viento. Aquí solo se le cambia la silueta: cada ramito de hojas se corre
## hacia el eje (sin aplastarlo), para que la copa quede alta y angosta. Abajo, el tronco va encalado.

const Flora = preload("res://scripts/3d/flora.gd")
const ALTO := 9.0
const COPA := 0.42  # cuánto queda del ancho original de la copa
const HOJA := 0.8  # tamaño de cada ramito de hojas
const RADIO_TRONCO := 0.22  # hasta aquí es tronco: se afina menos que la copa
const TRONCO := 0.68
const ENCALADO := 1.35  # metros de cal desde el suelo

static var _malla: ArrayMesh


static func malla() -> ArrayMesh:
	if _malla != null:
		return _malla
	var base := Flora.malla("tree_4", ALTO, 6.0, 0.35)
	var final := ArrayMesh.new()
	for s in base.get_surface_count():
		var original: ShaderMaterial = base.surface_get_material(s)
		var son_hojas: bool = original.get_shader_parameter("recorte") != null  # (los troncos no lo tienen puesto)
		var datos := base.surface_get_arrays(s)
		var puntos: PackedVector3Array = datos[Mesh.ARRAY_VERTEX]
		if son_hojas:
			puntos = _juntar_hojas(puntos, datos[Mesh.ARRAY_INDEX])
		else:
			for i in puntos.size():
				puntos[i] = _al_eje(puntos[i])
		datos[Mesh.ARRAY_VERTEX] = puntos
		final.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
		var m := original
		if not son_hojas:
			m = original.duplicate()
			m.set_shader_parameter("encalado", ENCALADO)
			Flora.sumar_copia(m, original)
		final.surface_set_material(s, m)
	_malla = Flora.con_lods(final)
	return _malla


## Acerca un punto al eje del árbol: poco lo que es tronco, mucho lo que es copa.
static func _al_eje(p: Vector3) -> Vector3:
	var r := Vector2(p.x, p.z).length()
	var k := TRONCO
	if r > RADIO_TRONCO:
		k = (RADIO_TRONCO * TRONCO + (r - RADIO_TRONCO) * COPA) / r
	return Vector3(p.x * k, p.y, p.z * k)


## Mueve cada ramito de hojas (los triángulos que se tocan) entero, por su centro.
static func _juntar_hojas(puntos: PackedVector3Array, indices: Variant) -> PackedVector3Array:
	var padre := PackedInt32Array()
	var primero := {}
	for i in puntos.size():
		var clave := Vector3i((puntos[i] * 1000.0).round())
		if not primero.has(clave):
			primero[clave] = i
		padre.append(primero[clave])
	var cuantos: int = indices.size() if indices != null else puntos.size()
	for t in range(0, cuantos - 2, 3):
		var a := _raiz(padre, indices[t] if indices != null else t)
		for k in [1, 2]:
			padre[_raiz(padre, indices[t + k] if indices != null else t + k)] = a
	var centros := {}  # raíz -> [suma, cantidad]
	for i in puntos.size():
		var r := _raiz(padre, i)
		if not centros.has(r):
			centros[r] = [Vector3.ZERO, 0]
		centros[r][0] += puntos[i]
		centros[r][1] += 1
	for i in puntos.size():
		var c: Array = centros[_raiz(padre, i)]
		var centro: Vector3 = c[0] / c[1]
		puntos[i] = _al_eje(centro) + (puntos[i] - centro) * HOJA
	return puntos


static func _raiz(padre: PackedInt32Array, i: int) -> int:
	while padre[i] != i:
		i = padre[i]
	return i
