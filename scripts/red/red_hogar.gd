## Las casas jugando en compañía (MS-20): ventanas, agua y fuegos apagados se ven igual en todos los ordenadores.
## Quien cambia algo lo cuenta a los demás; quien entra a media partida recibe todo lo cambiado (estado()).
extends Node

const LEJOS := 14.0  # m: nadie cambia algo de una casa en la que no está


func limpiar() -> void:
	pass


func _hogar() -> Node3D:
	return Red.mundo.modulo("hogar") if Red.extra.en_marcha() else null


func estado() -> Dictionary:
	var h := _hogar()
	var d: Dictionary = h.guardar() if h else {}
	if d.has("baldes"):
		d["baldes"]["mano"] = []  # el balde que lleva el anfitrión es suyo
	return d


func aplicar(d: Dictionary) -> void:
	var h := _hogar()
	if h and not d.is_empty():
		h.cargar(d)


func decir(que: String, clave: String, valor, pos: Vector3) -> void:
	if Red.extra.en_marcha():
		_cambio.rpc(que, clave, valor, pos)


@rpc("any_peer", "reliable")
func _cambio(que: String, clave: String, valor, pos: Vector3) -> void:
	var h := _hogar()
	if h == null or not pos.is_finite() or clave.length() > 60:
		return
	var id := multiplayer.get_remote_sender_id()
	if id != 1:  # (el anfitrión también cuenta lo que rompen sus infectados, estén donde estén)
		var r: Node3D = Red.extra.remoto(id)
		if r == null or r.global_position.distance_to(pos) > LEJOS:
			return
	h.recibir(que, clave, valor)
