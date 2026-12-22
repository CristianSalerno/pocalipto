extends Node3D
## Molino de viento: las aspas giran con el viento del mundo. Lejos del jugador no se mueve.

const Piezas = preload("res://scripts/3d/energia/piezas_energia.gd")
const Atrezo = preload("res://scripts/3d/atrezo.gd")
const LEJOS := 220.0

var gestor: Node
var _aspas: Node3D
var _vel := 0.0


func _ready() -> void:
	var modelo := Piezas.poner(self, "molino")
	_aspas = modelo.find_child("aspas*", true, false) as Node3D
	Atrezo.choque_cilindro(self, 0.45, 6.0)
	set_process(false)


## Lo llama el gestor cada segundo: solo gira si estás a la vista.
func revisar(jugador: Vector3) -> void:
	set_process(_aspas != null and global_position.distance_to(jugador) < LEJOS)


func _process(delta: float) -> void:
	_vel = lerpf(_vel, 0.3 + gestor.viento() * 4.5, 1.0 - exp(-0.6 * delta))
	_aspas.rotate_object_local(Vector3.BACK, -_vel * delta)
