extends "res://scripts/3d/energia/fuente_nafta.gd"
## Surtidor de gasolinera. Con corriente la bomba va rápida (y ruidosa); sin ella, se bombea a mano.

var instalacion: Node  # casa_energia.gd que le da corriente (o null)


## `dibujado`: el modelo de la gasolinera ya trae el surtidor; aquí solo está el sitio para usarlo.
func preparar(antiguo: bool, dibujado := false) -> void:
	add_to_group("surtidores")
	if dibujado:
		return
	Piezas.poner(self, "surtidor_antiguo" if antiguo else "surtidor_moderno")
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	caja.size = Vector3(0.9, 1.7, 0.6)
	forma.shape = caja
	forma.position.y = 0.85
	add_child(forma)


func con_corriente() -> bool:
	return instalacion != null and instalacion.con_corriente()


func litros_por_segundo() -> float:
	return 2.5 if con_corriente() else 0.8


func radio_ruido() -> float:
	return 14.0 if con_corriente() else 9.0


func pistas_accion() -> Array:
	var lista := super()
	if litros > 0.05:
		lista[0]["detalle"] += " · powered" if con_corriente() else " · no power, slow"
	return lista
