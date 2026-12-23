extends Node3D
var mundo: Node3D
var costa: RefCounted

func poner_lugares() -> void:
	costa = mundo.mundo_grande.costa if mundo.mundo_grande else null
	MundoVivo.mar = costa

func _exit_tree() -> void:
	MundoVivo.mar = null
