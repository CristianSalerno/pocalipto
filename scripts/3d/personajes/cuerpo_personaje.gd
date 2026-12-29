class_name CuerpoPersonaje
extends Resource
## Un cuerpo del sistema de personajes (assets/personajes/cuerpos/*.res, los hace tools/personajes/empaquetar.gd).

@export var nombre := ""
@export var arreglos := []            ## la piel del cuerpo (Mesh.ARRAY_*), sin antebrazos
@export var lods := {}                ## versiones con menos triángulos {distancia: índices}
@export var indices_manos := PackedInt32Array()   ## antebrazos y manos simples, para el modo barato
@export var brazo_izq: ArrayMesh      ## piel del brazo con dedos, ajustada a este cuerpo
@export var brazo_der: ArrayMesh
@export var escala_brazo := 1.0
@export var art := {}                 ## articulación -> Vector3 (metros, pies en 0, mirando a -Z)
@export var alto := 1.75
@export var cabeza: PiezaPersonaje

var _mallas := {}   # tapado -> ArrayMesh (compartida entre todos los que visten parecido)


## La piel del cuerpo sin lo que queda debajo de la ropa (no se dibuja lo que no se ve, ni asoma al moverse).
## tapado: {"manga": hasta dónde (0..1), "pierna": hasta dónde (0..1), "tronco": [desde, hasta], "pie": desde,
##   "costado": [desde, hasta, x]: igual que "tronco" pero dejando el medio (camisas que se abren entre los botones);
##   "axila": [desde, hasta, x]: igual, para la piel de la sisa, que asomaba al cruzar los brazos}
## La medida de cada vértice está en su color: ver exportar.py.
func malla(tapado := {}) -> ArrayMesh:
	var clave := str(tapado)
	if not _mallas.has(clave):
		var visibles := _visibles(tapado)
		var a := arreglos.duplicate()
		a[Mesh.ARRAY_INDEX] = _filtrar(a[Mesh.ARRAY_INDEX], visibles)
		var l := {}
		for d in lods:
			var i := _filtrar(lods[d], visibles)
			if i.size() > 0:
				l[d] = i
		var m := ArrayMesh.new()
		if a[Mesh.ARRAY_INDEX].size() > 0:
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], l)
		_mallas[clave] = m
	return _mallas[clave]


func _visibles(t: Dictionary) -> PackedByteArray:
	var col: PackedColorArray = arreglos[Mesh.ARRAY_COLOR]
	var manga: float = t.get("manga", 0.0)
	var pierna: float = t.get("pierna", 0.0)
	var pie: float = t.get("pie", 2.0)
	var tronco: Array = t.get("tronco", [2.0, 2.0])
	var costado: Array = t.get("costado", [2.0, 2.0, 0.0])
	var axila: Array = t.get("axila", [2.0, 2.0, 0.0])
	var v: PackedVector3Array = arreglos[Mesh.ARRAY_VERTEX]
	var s := PackedByteArray()
	s.resize(col.size())
	for i in col.size():
		var c := col[i]
		s[i] = 0 if (c.r > 0.0 and c.r < manga) or (c.g > 0.0 and (c.g < pierna or c.g > pie)) \
			or (c.b > tronco[0] and c.b < tronco[1]) \
			or (c.b > costado[0] and c.b < costado[1] and absf(v[i].x) > costado[2]) \
			or (c.b > axila[0] and c.b < axila[1] and absf(v[i].x) > axila[2]) else 1
	return s


func _filtrar(idx: PackedInt32Array, ver: PackedByteArray) -> PackedInt32Array:
	var s := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		if ver[idx[t]] + ver[idx[t + 1]] + ver[idx[t + 2]] > 0:
			s.append(idx[t])
			s.append(idx[t + 1])
			s.append(idx[t + 2])
	return s
