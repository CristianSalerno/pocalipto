## Mascotas en compañía (MS-15): moverse y sufrir va con los animales (red_animales.gd). Aquí, adoptar el perro
## abandonado que lleva otro ordenador (pasa entero al tuyo: nunca hay dos) y las tumbas.
extends Node

const Perro := preload("res://scripts/3d/animales/perro_mascota.gd")

var _pedido := 0.0


func limpiar() -> void:
	_pedido = 0.0


func _modulo() -> Node3D:
	return Red.mundo.modulo("mascota")


func estado() -> Dictionary:
	var tumbas := []
	for t in get_tree().get_nodes_in_group("tumbas_mascota"):
		tumbas.append(t.datos_guardados())
	return {"tumbas": tumbas}


func aplicar(d: Dictionary) -> void:
	for t in d.get("tumbas", []):
		_modulo()._poner_tumba(t)


func puedo_adoptar() -> bool:
	var m := _modulo()
	return m != null and m._vale() and m.perro == null and _comida() != ""


## La comida para perro que llevo (la misma lista que usa el perro).
func _comida() -> String:
	var m: Node3D = Red.mundo
	for tipo in Perro.COMIDAS:
		if m.mochila.cantidad(m.OBJETOS[tipo]["nombre"]) > 0:
			return tipo
	return ""


func pedir_perro(a: Node3D) -> void:
	var ahora := Time.get_ticks_msec() / 1000.0
	if ahora - _pedido < 2.0 and _pedido > 0.0:
		return
	_pedido = ahora
	_dame.rpc_id(a.dueno, a.numero)


@rpc("any_peer", "reliable")
func _dame(n: int) -> void:
	var a = Red.extra.animales.mios.get(n)
	if not is_instance_valid(a) or a.is_queued_for_deletion() or not "mia" in a or a.mia or not a.esta_vivo() or a.estado == "comiendo":
		return
	var m := _modulo()
	if m.callejero == a:
		m.callejero = null
		m._t_callejero = 60.0
	_tuyo.rpc_id(multiplayer.get_remote_sender_id(), a.datos_guardados(), a.global_position, a.rotation.y)
	a.queue_free()


@rpc("any_peer", "reliable")
func _tuyo(d: Dictionary, pos: Vector3, giro: float) -> void:
	if not Red.extra.en_marcha() or _pedido <= 0.0:
		return
	_pedido = 0.0
	var m := _modulo()
	if is_instance_valid(m.callejero):
		m.callejero.queue_free()
	d["mia"] = false
	m.callejero = m._crear(m._enteros(d), pos, giro)
	m.callejero.usar(Red.mundo)


func tumba(d: Dictionary) -> void:
	if Red.extra.en_marcha():
		_cava.rpc(d)


@rpc("any_peer", "reliable")
func _cava(d: Dictionary) -> void:
	if Red.extra.en_marcha():
		_modulo()._poner_tumba(d)
