## Trampillas, puertas y ventanas de arriba en compañía: quien la abre avisa, el anfitrión lo reparte y lo apunta.
## Lo que se hace y se ve: scripts/modulos/techos.gd.
extends Node

const LEJOS := 10.0  # m: nadie abre desde aquí lo que tiene lejos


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
	if Red.es_anfitrion() and _en_marcha() and est >= 0 and est <= 3 and clave.length() < 40 \
			and _al_lado(multiplayer.get_remote_sender_id(), clave):
		_modulo().cambiar(clave, est, true)
		_hace.rpc(clave, est)


## ¿Ese jugador está junto a esa trampilla? (si aquí aún no está montada, se le cree)
func _al_lado(id: int, clave: String) -> bool:
	var r: Node3D = Red.extra.remoto(id)
	if r == null:
		return false
	for t in _modulo().techos:
		for i in t.pasos.size():
			if t.clave(i) == clave:
				return t.pasos[i].global_position.distance_to(r.global_position) < LEJOS
	return true


@rpc("authority", "reliable")
func _hace(clave: String, est: int) -> void:
	if Red._para_luego(_hace.bind(clave, est)):
		return
	if _en_marcha():
		_modulo().cambiar(clave, est, true)


func ruido(p: Vector3, radio: float) -> void:
	if _en_marcha():
		_ruido.rpc_id(1, p, radio)


@rpc("any_peer", "reliable")
func _ruido(p: Vector3, radio: float) -> void:
	if Red.es_anfitrion() and _en_marcha():
		_modulo().atraer(p, minf(radio, 30.0))
