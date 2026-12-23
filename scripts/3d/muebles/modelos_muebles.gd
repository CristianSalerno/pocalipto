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
