extends Node3D
## Un barrio (o lugar suelto con nombre) de casas nuevas, para el mapa, el minimapa y los rótulos.
## Tiene las mismas funciones que lugar_3d.gd.

var tipo := "dachas"
var DATOS := {}
var radio := 60.0


func configurar(p_tipo: String, p_nombre: String, frase: String, p_radio: float) -> void:
	tipo = p_tipo
	DATOS = {tipo: {"nombre": p_nombre, "frase": frase}}
	radio = p_radio
	add_to_group("lugares")


func nombre() -> String:
	return DATOS[tipo]["nombre"]


func cerca(p: Vector3) -> bool:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length() < radio


func sitios_cemento() -> Array:
	return []


func poner_objetos() -> void:
	pass
