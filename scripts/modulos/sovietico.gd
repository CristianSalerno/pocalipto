extends Node3D
## Vehículos y armas de aire soviético (MS-07). Los vehículos van por datos (datos/vehiculos.gd); este módulo
## engancha el arsenal (scripts/3d/armas/arsenal.gd): equipar desde el inventario, rueda, pistas y guardado.

const Arsenal := preload("res://scripts/3d/armas/arsenal.gd")

var mundo: Node3D
var arsenal: Node3D


func empezar(_nueva: bool) -> void:
	arsenal = Arsenal.new()
	arsenal.name = "Arsenal"
	add_child(arsenal)
	arsenal.preparar(mundo)
	mundo.arsenal = arsenal


## Desde el inventario. Las armas se sacan o se guardan (no se gastan).
func usar_objeto(tipo: String, _datos: Dictionary) -> bool:
	if Armas.ARMAS.has(tipo) or Armas.GOLPE.has(tipo) or Armas.TIRAR.has(tipo):
		if mundo.coche_actual:
			mundo.mostrar_mensaje("Not while driving", 1.2)
		else:
			arsenal.alternar(tipo)
	else:
		mundo.mostrar_mensaje("Ammo: equip a gun that takes it and reload", 2.0)
	return false


func guardar() -> Dictionary:
	return {"en_mano": arsenal.en_mano if arsenal else ""}


func cargar(d: Dictionary) -> void:
	var clave := String(d.get("en_mano", ""))
	if arsenal and (Armas.ARMAS.has(clave) or Armas.GOLPE.has(clave) or Armas.TIRAR.has(clave)):
		arsenal.equipar(clave, true)


func pistas() -> Array:
	if arsenal == null or arsenal.en_mano == "":
		return []
	if arsenal.de_golpe():
		return [{"accion": "golpear", "texto": "Hit"}]
	if Armas.TIRAR.has(arsenal.en_mano):
		return [{"accion": "golpear", "texto": "Throw"}]
	return []


## Rueda del ratón en primera persona: pasa de un arma a otra.
func _unhandled_input(evento: InputEvent) -> void:
	if arsenal == null or not (evento is InputEventMouseButton) or not evento.pressed or not mundo.primera_persona:
		return
	if mundo.coche_actual or mundo.construccion.activo or mundo.movil.abierto or not mundo.jugador.puede_moverse:
		return
	if evento.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		arsenal.siguiente(1)
	elif evento.button_index == MOUSE_BUTTON_WHEEL_UP:
		arsenal.siguiente(-1)
