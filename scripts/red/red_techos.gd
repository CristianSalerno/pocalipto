## Trampillas, puertas y ventanas de arriba en compañía: quien la abre avisa, el anfitrión lo reparte y lo apunta.
## Lo que se hace y se ve: scripts/modulos/techos.gd.
extends Node


func limpiar() -> void:
	pass


func _modulo() -> Node3D:
	return Red.mundo.modulo("techos") if Red.mundo != null else null


func _en_marcha() -> bool:
	return Red.extra.en_marcha() and _modulo() != null


func estado() -> Dictionary:
	return _modulo()._cambios if _modulo() != null else {}


func aplicar(d: Dictionary) -> void:
	if _modulo() != null:
		_modulo().poner_cambios(d)


func avisar(clave: String, est: int) -> void:
	if not _en_marcha():
		return
	if Red.es_anfitrion():
		_hace.rpc(clave, est)
	else:
		_pide.rpc_id(1, clave, est)


@rpc("any_peer", "reliable")
func _pide(clave: String, est: int) -> void:
	if Red.es_anfitrion() and _en_marcha() and est >= 0 and est <= 3 and clave.length() < 40:
		_modulo().cambiar(clave, est, true)
		_hace.rpc(clave, est)


@rpc("authority", "reliable")
func _hace(clave: String, est: int) -> void:
	if _en_marcha():
		_modulo().cambiar(clave, est, true)


func ruido(p: Vector3, radio: float) -> void:
	if _en_marcha():
		_ruido.rpc_id(1, p, radio)


@rpc("any_peer", "reliable")
func _ruido(p: Vector3, radio: float) -> void:
	if Red.es_anfitrion() and _en_marcha():
		_modulo().atraer(p, minf(radio, 30.0))
