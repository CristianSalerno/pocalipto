extends "res://scripts/3d/energia/fuente_nafta.gd"
## Barril de nafta: se le saca nafta con E y explota si le disparan (o si explota algo al lado).
## Vacío no explota: solo suena a chapa.

const Atrezo = preload("res://scripts/3d/atrezo.gd")

var _modelo: Node3D


func preparar() -> void:
	add_to_group("barriles_nafta")
	_modelo = Piezas.poner(self, "barril_nafta")
	var forma := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = 0.3
	c.height = 0.9
	forma.shape = c
	forma.position.y = 0.45
	add_child(forma)


func nombre_fuente() -> String:
	return "barrel"


func radio_ruido() -> float:
	return 5.0


func recibir_golpe(_dano: float, _desde: Vector3) -> void:
	reventar()


func recibir_dano(_cantidad: float, _punto := Vector3.ZERO) -> void:
	reventar()


## Lo llama SOLO la máquina que lo provoca: el daño a infectados y vehículos sale de aquí.
func reventar() -> void:
	if rota:
		return
	if litros < 1.0:
		if gestor.mundo.efectos:
			gestor.mundo.efectos.sonar("barril", global_position, 0.8, 1.2)
		return
	_quemar()
	gestor.cambiado(self)
	gestor.explotar(global_position + Vector3(0, 0.5, 0), true)


func _quemar() -> void:
	litros = 0.0
	rota = true
	remove_from_group("interactuables")
	# Queda la chapa quemada y aplastada (material compartido por todos los barriles)
	var quemado := Atrezo.color(Color(0.05, 0.045, 0.04), 0.95)
	for mi in _modelo.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = quemado
	_modelo.scale = Vector3(1.15, 0.45, 1.1)
	_modelo.rotation.z = 0.12
	for f in get_children():
		if f is CollisionShape3D:
			f.set_deferred("disabled", true)


func poner_estado(v: Variant, de_golpe := false) -> void:
	litros = v[0]
	if v[1] and not rota:
		_quemar()
		if not de_golpe:  # ha explotado ahora mismo en otra máquina
			gestor.explotar(global_position + Vector3(0, 0.5, 0), false)
