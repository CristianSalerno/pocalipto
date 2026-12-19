extends SceneTree
## Mide si el personaje tiembla: cambio de inclinación y de velocidad cuadro a cuadro.
## POCALIPTO_SIN_INTRO=1 godot --headless --path . -s res://tools/pruebas_fisica/prueba_temblor.gd

var mundo: Node
var fisica: Node

func _initialize() -> void:
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	_prueba.call_deferred()

func _prueba() -> void:
	await process_frame
	await process_frame
	mundo = current_scene
	fisica = root.get_node("Fisica")
	var j = mundo.jugador
	var inicio: Vector3 = j.global_position
	var mascara: int = j.collision_mask
	for lugar in ["ABIERTO", "MAPA"]:
		for modo in ["NUEVA", "VIEJA"]:
			fisica.poner_todas(modo == "NUEVA")
			j.collision_mask = 0 if lugar == "ABIERTO" else mascara
			for accion in [[], ["mover_arriba"], ["mover_arriba", "correr"], ["mover_arriba", "mover_derecha"]]:
				j.global_position = inicio
				j.velocity = Vector3.ZERO
				for a in accion: Input.action_press(a)
				for i in 60: await physics_frame
				var rx := []; var rz := []; var vv := []; var py := []
				var antes_x: float = j.modelo.rotation.x
				var antes_z: float = j.modelo.rotation.z
				for i in 60:
					await physics_frame
					rx.append(absf(j.modelo.rotation.x - antes_x)); rz.append(absf(j.modelo.rotation.z - antes_z))
					antes_x = j.modelo.rotation.x; antes_z = j.modelo.rotation.z
					vv.append(Vector2(j.velocity.x, j.velocity.z).length())
					py.append(j.modelo.position.y)
				for a in accion: Input.action_release(a)
				print(lugar + " %s %-28s dRotX max %.4f  dRotZ max %.4f  rotX %.3f rotZ %.3f  vel %.2f..%.2f  modeloY %.3f..%.3f" % [modo, str(accion), rx.max(), rz.max(), j.modelo.rotation.x, j.modelo.rotation.z, vv.min(), vv.max(), py.min(), py.max()])
				for i in 30: await physics_frame
	quit()
