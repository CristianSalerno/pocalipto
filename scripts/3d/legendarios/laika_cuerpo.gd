extends Node3D
## El cuerpo de LAIKA-2 y cómo se mueve. Lo usan la tuya (laika.gd) y la de otro jugador (red/legendario_ajeno.gd).

const RUTA := "res://assets/legendarios/laika.glb"
var _piezas := {}
var _t := 0.0
var _boca := 0.0


func armar(escena: PackedScene) -> void:
	var m: Node3D = escena.instantiate()
	add_child(m)
	for n in m.find_children("*", "Node3D", true, false):
		_piezas[String(n.name)] = [n, n.transform]


## ¿Acaba de ladrar o morder? (viaja por la red)
func ladrando() -> bool:
	return _boca > 0.0


func _ladrar() -> void:
	_boca = 1.0
	MundoVivo.epicos.mundo.efectos.sonar("arranque_falla", global_position + Vector3.UP * 0.6, 0.8, 2.3)


func _girar(pieza: String, eje: Vector3, a: float) -> void:
	if _piezas.has(pieza):
		var b: Transform3D = _piezas[pieza][1]
		_piezas[pieza][0].transform = Transform3D(b.basis * Basis(eje, a), b.origin)


## paso = metros por segundo.
func animar(delta: float, paso: float) -> void:
	_t += delta
	_boca = move_toward(_boca, 0.0, delta * 3.0)
	var a := sin(_t * 15.0) * clampf(paso / 6.0, 0.0, 1.0) * 0.7
	_girar("PataDI", Vector3.RIGHT, a)
	_girar("PataTD", Vector3.RIGHT, a)
	_girar("PataDD", Vector3.RIGHT, -a)
	_girar("PataTI", Vector3.RIGHT, -a)
	_girar("Cola", Vector3.UP, sin(_t * 11.0) * 0.6)
	_girar("Mandibula", Vector3.RIGHT, _boca * 0.5)
