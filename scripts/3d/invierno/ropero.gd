extends Node
const Datos = preload("res://datos/invierno.gd")
var mundo: Node3D
func abrigo() -> float: return Datos.abrigo_de(Ajustes.personaje)
func guardar() -> Dictionary: return {}
func cargar(_d: Dictionary) -> void: pass
func usar(_t: String, _d: Dictionary) -> bool: return false
