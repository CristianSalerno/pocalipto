extends Node3D
## Lo que hace que un balde del mundo se pueda coger: E lo levanta, R bebe de él. Si se vuelca, se derrama.
## Cuelga de un balde suelto de los muebles (suelto_mueble.gd), que es quien tiene la física.

var control: Node3D  # balde.gd
var cuerpo: RigidBody3D
var litros := 0.0
var calidad := "clean"
var dejado := false  # lo dejó un jugador (se guarda); si no, es de la casa
var _agua: MeshInstance3D
var _mira := 0.0


func _ready() -> void:
	add_to_group("interactuables")
	add_to_group("baldes")
	_dibujar()


func _process(delta: float) -> void:
	_mira -= delta
	if _mira > 0.0:
		return
	_mira = 0.25
	if litros > 0.0 and global_basis.y.y < 0.6:  # volcado
		var p := global_position + Vector3(0, 0.1, 0)
		control.derramar(p, litros, calidad)
		litros = 0.0
		_dibujar()
	elif dejado and litros < control.CABE and control.mundo.clima and control.mundo.clima.valor("lluvia") > 0.25 and global_basis.y.y > 0.9 and not bajo_techo():
		if litros <= 0.0:
			calidad = "cloudy"  # la lluvia de por aquí
		litros = minf(control.CABE, litros + 0.25 * control.LLUVIA)
		_dibujar()


var _techo := -1


func bajo_techo() -> bool:
	if _techo < 0:
		var r := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.6, 0), global_position + Vector3(0, 14, 0), 1, [cuerpo.get_rid()])
		_techo = 0 if get_world_3d().direct_space_state.intersect_ray(r).is_empty() else 1
	return _techo == 1


func _dibujar() -> void:
	if _agua == null and litros > 0.0:
		_agua = control.nueva_agua(self)
	if _agua:
		control.poner_agua(_agua, litros, calidad, 0.0)


func texto_accion() -> String:
	return "" if control.en_mano() else "pick up the bucket"


func pistas_accion() -> Array:
	if control.en_mano():
		return []
	var l := [{"accion": "interactuar", "texto": "Pick up the bucket", "detalle": "%d l · %s" % [roundi(litros), calidad] if litros >= 0.5 else "empty"}]
	if litros >= 0.5:
		l.append({"accion": "reparar", "texto": "Drink"})
	return l


func usar(_m) -> void:
	control.coger(self)


func usar_segundo(_m) -> bool:
	if control.en_mano() or litros < 0.5:
		return false
	control.beber_de(self)
	return true
