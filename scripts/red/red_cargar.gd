## Llevar gente al hombro en compañía: quien quiere levantar o soltar lo pide y el anfitrión decide y lo reparte.
## Lo que se hace y se ve: scripts/modulos/cargar.gd.
extends Node

const LEJOS := 3.5  # m: con el retraso de la red, un poco más que el alcance


func limpiar() -> void:
	pass


func _modulo() -> Node3D:
	return Red.mundo.modulo("cargar") if Red.mundo != null else null


func _en_marcha() -> bool:
	return Red.extra.en_marcha() and _modulo() != null


func estado() -> Dictionary:
	var d := {}
	if _modulo() != null:
		for id in _modulo().llevados:
			d[id] = [_modulo().llevados[id]["clave"], _modulo().llevados[id]["pelea"]]
	return d


func aplicar(d: Dictionary) -> void:
	if _modulo() != null:
		for id in d:
			_modulo().poner(id, d[id][0], d[id][1])


## (anfitrión) Se fue alguien: lo que llevaba se queda en el suelo.
func se_fue(id: int) -> void:
	if Red.es_anfitrion() and _modulo() != null:
		_modulo().dejar(id)


func pedir_levantar(clave: String) -> void:
	if _en_marcha():
		_pide_levantar.rpc_id(1, clave)


func pedir_soltar() -> void:
	if _en_marcha():
		_pide_soltar.rpc_id(1)


@rpc("any_peer", "reliable")
func _pide_levantar(clave: String) -> void:
	if not Red.es_anfitrion() or not _en_marcha() or clave.length() > 60:
		return
	var quien := multiplayer.get_remote_sender_id()
	var j: Node3D = Red.extra.remoto(quien)
	var n: Node3D = _modulo().buscar(clave)
	if j != null and n != null and j.global_position.distance_to(n.global_position) < LEJOS:
		_modulo().empezar_a_llevar(quien, n)


@rpc("any_peer", "reliable")
func _pide_soltar() -> void:
	if Red.es_anfitrion() and _en_marcha():
		_modulo().dejar(multiplayer.get_remote_sender_id())


func avisar_poner(id: int, clave: String, pelea: bool) -> void:
	if _en_marcha() and Red.es_anfitrion():
		_pone.rpc(id, clave, pelea)


func avisar_quitar(id: int, sitio: Vector3) -> void:
	if _en_marcha() and Red.es_anfitrion():
		_quita.rpc(id, sitio)


func avisar_animo(id: int, pelea: bool) -> void:
	if _en_marcha() and Red.es_anfitrion():
		_animo.rpc(id, pelea)


@rpc("authority", "reliable")
func _pone(id: int, clave: String, pelea: bool) -> void:
	if Red._para_luego(_pone.bind(id, clave, pelea)):
		return
	if _en_marcha():
		_modulo().poner(id, clave, pelea)


@rpc("authority", "reliable")
func _quita(id: int, sitio: Vector3) -> void:
	if Red._para_luego(_quita.bind(id, sitio)):
		return
	if _en_marcha():
		_modulo().quitar(id, sitio)


@rpc("authority", "reliable")
func _animo(id: int, pelea: bool) -> void:
	if Red._para_luego(_animo.bind(id, pelea)):
		return
	if _en_marcha():
		_modulo().animo(id, pelea)
