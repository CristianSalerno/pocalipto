## Solo para las pruebas: el anfitrión (que dirige) le da órdenes al invitado y le pide datos.
extends Node

signal respuesta(datos: Dictionary)
var al_ordenar: Callable


@rpc("any_peer", "call_remote", "reliable")
func orden(que: String, con: Variant) -> void:
	var r: Variant = al_ordenar.call(que, con)
	contestar.rpc_id(multiplayer.get_remote_sender_id(), r if r is Dictionary else {})


@rpc("any_peer", "call_remote", "reliable")
func contestar(datos: Dictionary) -> void:
	respuesta.emit(datos)
