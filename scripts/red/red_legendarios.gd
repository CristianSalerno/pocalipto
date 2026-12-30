## Los objetos legendarios en compañía: avisa a los demás de cada cosa (un aparato apoyado o guardado, un rayo, el
## baile, la bomba…). Quien lo usa ya vio lo suyo; el anfitrión lo reparte y es quien hace daño a los infectados.
extends Node

const NOMBRES := ["clima", "tesla", "orbital", "baile", "te", "fuga", "bomba", "humo", "puesto", "quitado", "cuenta", "despierta"]


func limpiar() -> void:
	pass


func _parte() -> Node3D:
	return Red.mundo.modulo("legendarios") if is_instance_valid(Red.mundo) else null


func mandar(nombre: String, pos: Vector3, datos: Dictionary) -> void:
	if Red.es_cliente():
		_pide.rpc_id(1, nombre, pos, datos)
	else:
		_haz.rpc(1, nombre, pos, datos)


@rpc("any_peer", "reliable")
func _pide(nombre: String, pos: Vector3, datos: Dictionary) -> void:
	if not Red.es_anfitrion() or not nombre in NOMBRES or _parte() == null:
		return
	var quien := multiplayer.get_remote_sender_id()
	_parte().de_otro(quien, nombre, pos, datos)
	for id in multiplayer.get_peers():
		if id != quien:
			_haz.rpc_id(id, quien, nombre, pos, datos)


@rpc("authority", "reliable")
func _haz(quien: int, nombre: String, pos: Vector3, datos: Dictionary) -> void:
	if Red._para_luego(_haz.bind(quien, nombre, pos, datos)):
		return
	if _parte() != null:
		_parte().de_otro(quien, nombre, pos, datos)


func se_fue(quien: int) -> void:
	if _parte() != null:
		_parte().se_fue(quien)


## Lo que ve quien entra a mitad de partida.
func estado() -> Dictionary:
	var p := _parte()
	if p == null:
		return {}
	var l: Array = []
	for a in p.aparatos:
		l.append([1, a.clave, a.global_position, a.rotation.y])
	for id in p.ajenos:
		var a: Node3D = p.ajenos[id]
		l.append([int(String(id).get_slice("_", 0)), a.clave, a.global_position, a.rotation.y])
	return {"aparatos": l, "hongos": p.hongos.duplicate(), "estados": p.estados.duplicate(true)}


func aplicar(d: Dictionary) -> void:
	var p := _parte()
	if p == null:
		return
	for clave in d.get("estados", {}):
		p.poner_estado(clave, d["estados"][clave])
	for f in d.get("aparatos", []):
		p.de_otro(f[0], "puesto", f[2], {"clave": f[1], "giro": f[3]})
	for h in d.get("hongos", []):
		p.apuntar_hongo(h)
