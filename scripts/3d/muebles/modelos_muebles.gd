class_name ModelosMuebles
extends RefCounted
# Abre los modelos de muebles (assets/muebles/<tema>.glb) una sola vez y reparte sus mallas por clave.
# dar("ropero") -> {"malla": Mesh, "partes": {"pi1": [Mesh, origen], ...}}

static var _temas := {}
static var _piezas := {}


static func dar(clave: String) -> Dictionary:
	if _piezas.has(clave):
		return _piezas[clave]
	if MueblesMedidas.M.has(clave):
		_abrir(MueblesMedidas.M[clave][0])
	return _piezas.get(clave, {})


# Los temas cargados a medias se piden antes en segundo plano para no trabar la partida.
static func pedir(tema: String) -> void:
	if not _temas.has(tema):
		ResourceLoader.load_threaded_request("res://assets/muebles/%s.glb" % tema)


static func _abrir(tema: String) -> void:
	if _temas.has(tema):
		return
	_temas[tema] = true
	var ruta := "res://assets/muebles/%s.glb" % tema
	if not ResourceLoader.exists(ruta):
		push_warning("Falta el modelo de muebles " + ruta)
		return
	var escena: Node = (load(ruta) as PackedScene).instantiate()
	for n in escena.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var malla := mi.mesh
		for i in malla.get_surface_count():
			var viejo := malla.surface_get_material(i)
			malla.surface_set_material(i, MaterialesMuebles.dar(viejo.resource_name if viejo else "loza"))
		var trozos := String(mi.name).split("__")
		if not _piezas.has(trozos[0]):
			_piezas[trozos[0]] = {"malla": null, "partes": {}}
		if trozos.size() == 1:
			_piezas[trozos[0]]["malla"] = malla
		else:
			_piezas[trozos[0]]["partes"][trozos[1]] = [malla, mi.position]
	escena.free()


# ---------------------------------------------------------------- fundir muchos muebles en una sola malla

## Copia en memoria de una malla, para poder fundirla en otro hilo sin preguntarle nada a la tarjeta gráfica.
class MallaCPU:
	extends Mesh
	var capas: Array = []
	var materiales: Array = []

	func _get_surface_count() -> int:
		return capas.size()

	func _surface_get_arrays(i: int) -> Array:
		return capas[i]

	func _surface_get_primitive_type(_i: int) -> int:
		return Mesh.PRIMITIVE_TRIANGLES

	func _surface_get_format(_i: int) -> int:
		return 0

	func _surface_get_array_len(i: int) -> int:
		return capas[i][0].size()


## Junta mallas por material: sumar(...) muchas veces y al final malla().
class Fundidor:
	extends RefCounted
	var _por_material := {}

	func sumar(m: MallaCPU, t: Transform3D) -> void:
		if m == null:
			return
		for i in m.capas.size():
			var mat: Material = m.materiales[i]
			if not _por_material.has(mat):
				var nuevo := SurfaceTool.new()
				nuevo.begin(Mesh.PRIMITIVE_TRIANGLES)
				_por_material[mat] = nuevo
			(_por_material[mat] as SurfaceTool).append_from(m, i, t)

	func malla() -> ArrayMesh:
		if _por_material.is_empty():
			return null
		var r := ArrayMesh.new()
		for mat in _por_material:
			r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, (_por_material[mat] as SurfaceTool).commit_to_arrays())
			r.surface_set_material(r.get_surface_count() - 1, mat)
		return r


static var _cpu := {}
static var _cerradas := {}


## Abre todos los temas y guarda la copia en memoria (cerca de 1 s: se hace al construir el mundo, con la pantalla de carga).
static func preparar() -> void:
	if not _cpu.is_empty():
		return
	for clave in MueblesMedidas.M:
		_abrir(MueblesMedidas.M[clave][0])
	for clave in _piezas:
		var p: Dictionary = _piezas[clave]
		_cpu[clave] = _copiar(p["malla"])
		for n in p["partes"]:
			_cpu[clave + "__" + n] = _copiar(p["partes"][n][0])


static func _copiar(m: Mesh) -> MallaCPU:
	if m == null:
		return null
	var c := MallaCPU.new()
	for i in m.get_surface_count():
		c.capas.append(m.surface_get_arrays(i))
		c.materiales.append(m.surface_get_material(i))
	return c


static func cpu(clave: String, parte := "") -> MallaCPU:
	return _cpu.get(clave if parte == "" else clave + "__" + parte)


## ¿Es una puerta, tapa o cajón? (se mueve al registrar)
static func se_abre(clave: String, parte: String) -> bool:
	return parte.substr(0, 2) in ["pi", "pd", "pa", "cj", "ta"] and parte.length() > 2 and parte.substr(2).is_valid_int() and clave != "tocadiscos"


## Todas las puertas y cajones de un mueble, cerrados, en una sola malla (compartida por los iguales).
static func cerrada(clave: String) -> ArrayMesh:
	if not _cerradas.has(clave):
		var f := Fundidor.new()
		var partes: Dictionary = dar(clave).get("partes", {})
		for n in partes:
			if se_abre(clave, n):
				f.sumar(cpu(clave, n), Transform3D(Basis(), partes[n][1]))
		_cerradas[clave] = f.malla()
	return _cerradas[clave]
