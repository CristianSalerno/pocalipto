extends Node3D
## Movimientos del jugador al comer y al recibir daño (interruptor "gestos_clip", ver
## scripts/3d/personajes/gestos_accion.gd).

var mundo: Node3D


func empezar(_nueva: bool) -> void:
	GestosAccion.mundo = mundo


func al_consumir(_tipo: String, datos: Dictionary) -> void:
	if String(datos.get("verbo", "")) in ["Eat", "Drink", "Take"]:
		GestosAccion.comer(mundo.jugador, mundo.jugador._rig)


func al_herir(_dano: float) -> void:
	var j: Node3D = mundo.jugador
	if not j.primera_persona and not j.muerto and j.is_physics_processing():
		GestosAccion.golpeado(j._rig, 1.0)


func _physics_process(_delta: float) -> void:
	# En un vehículo, durmiendo... otro código coloca el cuerpo: que no le quede medio gesto encima
	var j: Node3D = mundo.jugador
	if j and not j.is_physics_processing() and not j.muerto and j._rig.has("gestos_clip") and j._rig["gestos_clip"].activo():
		GestosAccion.cortar(j._rig)
