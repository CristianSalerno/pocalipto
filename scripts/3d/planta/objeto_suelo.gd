extends Node3D
## Un objeto de la planta tirado en el suelo (o en la mano): la pieza de Blender a su tamaño real.

const Piezas = preload("res://scripts/3d/planta/piezas.gd")

@export var pieza := "llave"


func _ready() -> void:
	Piezas.poner(pieza, self)
