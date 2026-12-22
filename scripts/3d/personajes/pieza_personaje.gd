class_name PiezaPersonaje
extends Resource
## Una pieza que se acomoda en memoria antes de dibujarla (cabeza con distintas caras, pelo, barba, lentes).
## Guarda los números de la malla tal cual; "formas" son variantes: nombre -> {"v": diferencias, "n": normales}.

@export var nombre := ""
@export var partes: Array[Dictionary] = []   ## cada una: arreglos (Mesh.ARRAY_*), lods, material
@export var formas := {}                     ## forma -> [por parte: {"v", "n"}]
@export var datos := {}

var _con_rasgos := {}   # aparte de "formas" para que nunca se guarden en el archivo
static var _candado := Mutex.new()


## Una variante, por nombre ([] = no la tiene). Las caras con rasgos ("redonda~102030") se hacen la primera vez que se piden.
func forma_de(forma: String) -> Array:
	if formas.has(forma) or not forma.contains("~"):
		return formas.get(forma, [])
	var base := forma.get_slice("~", 0)
	if not formas.has(base) or partes.size() < 2:
		return formas.get(base, [])
	_candado.lock()
	if not _con_rasgos.has(forma):
		_con_rasgos[forma] = RasgosCara.hacer(self, base, forma.get_slice("~", 1))
	var f: Array = _con_rasgos[forma]
	_candado.unlock()
	return f


## Malla lista para dibujar. forma: "" o el nombre de una variante. mover: por parte, desplazamientos extra.
func malla(forma := "", mover: Array = []) -> ArrayMesh:
	var m := ArrayMesh.new()
	var de_forma := forma_de(forma)
	for i in partes.size():
		var a: Array = (partes[i]["arreglos"] as Array).duplicate()
		if not de_forma.is_empty():
			var f: Dictionary = de_forma[i]
			a[Mesh.ARRAY_VERTEX] = sumar(a[Mesh.ARRAY_VERTEX], f["v"])
			if f.has("n"):
				a[Mesh.ARRAY_NORMAL] = f["n"]
		if i < mover.size() and mover[i] is PackedVector3Array:
			a[Mesh.ARRAY_VERTEX] = sumar(a[Mesh.ARRAY_VERTEX], mover[i])
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], partes[i].get("lods", {}))
		m.surface_set_name(i, String(partes[i]["nombre"]))
	return m


## Vértices de una parte con la forma aplicada.
func vertices(parte := 0, forma := "") -> PackedVector3Array:
	var v: PackedVector3Array = partes[parte]["arreglos"][Mesh.ARRAY_VERTEX]
	var f := forma_de(forma)
	return v if f.is_empty() else sumar(v, f[parte]["v"])


static func sumar(a: PackedVector3Array, b: PackedVector3Array) -> PackedVector3Array:
	var s := a.duplicate()
	for i in s.size():
		s[i] += b[i]
	return s
