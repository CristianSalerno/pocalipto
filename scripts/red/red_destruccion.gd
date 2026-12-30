## Los edificios rotos jugando en compañía. Quien rompe (su cohete lo revienta el anfitrión; su choque, su mazazo y sus
## balazos, él mismo) calcula los agujeros UNA vez y manda el resultado: nadie vuelve a calcular, así el hoyo es idéntico
## en todas las máquinas. Qué edificio se cae lo decide solo el anfitrión. Los escombros son de cada uno (solo se ven).
## Lo que se hace y se ve: scripts/modulos/destruccion.gd.
extends Node

const DE_INVITADO := {"choque": 14.0, "mazazo": 7.0, "balazos": 260.0}  # lo que rompe un invitado, y hasta qué distancia de él
const MAX_HOYOS := 24  # por explosión


func limpiar() -> void:
	pass


func _modulo() -> Node3D:
	var m: Node3D = Red.mundo.modulo("destruccion") if Red.extra.en_marcha() else null
	return m if m != null and m.suelta != null else null


## (anfitrión) Todos los agujeros y derrumbes, para quien entra.
func estado() -> Dictionary:
	return _modulo().guardar() if _modulo() != null else {}


func aplicar(d: Dictionary) -> void:
	if _modulo() != null:
		_modulo().cargar(d)


func decir(que: String, d: Dictionary) -> void:
	if _modulo() != null:
		_pasa.rpc(que, d)


@rpc("any_peer", "reliable")
func _pasa(que: String, d: Dictionary) -> void:
	_llega(multiplayer.get_remote_sender_id(), que, d)


func _llega(id: int, que: String, d: Dictionary) -> void:
	if Red._para_luego(_llega.bind(id, que, d)):
		return
	if _modulo() == null or (id != 1 and not _vale(id, que, d)):
		return
	match que:
		"explosion":
			if _modulo().CLASES.has(d.get("clase")):
				_modulo().recibir(d)
		"barrida":
			_modulo().barrida(d)
		"cruje":
			if id == 1:
				_modulo().crujir(d)
		"derrumbe":
			if id == 1:
				_modulo().derrumbar(d)


## Lo de un invitado: solo lo que puede romper él, cerca de él y sin exagerar.
func _vale(id: int, que: String, d: Dictionary) -> bool:
	var r: Node3D = Red.extra.remoto(id)
	var punto = d.get("punto")
	if r == null or not punto is Vector3 or not punto.is_finite() or not d.get("semilla") is int:
		return false
	var lejos: float = punto.distance_to(r.global_position)
	if que == "barrida":
		return lejos < DE_INVITADO["choque"] and d.get("n") is Vector3 and d.get("indice") is int and d.get("x") is Array and d["x"].size() == 3
	if que != "explosion" or not DE_INVITADO.has(d.get("clase")) or lejos > DE_INVITADO[d["clase"]]:
		return false
	if not d.get("golpes") is Dictionary or not d.get("sueltos", []) is Array:
		return false
	var todos: Array = d.get("sueltos", []).duplicate()
	for i in d["golpes"]:
		if not i is int or not d["golpes"][i] is Array:
			return false
		todos.append_array(d["golpes"][i])
	if todos.size() > MAX_HOYOS:
		return false
	for g in todos:
		if not g is Dictionary or not g.get("r") is float or g["r"] > 4.0 or g.has("caja") or g.has("valle"):
			return false
	return true
