extends "res://tools/rendimiento/perfil.gd"
## QUÉ VEHÍCULOS TRABAJAN SIN MOVERSE (31/12/2026): lista los que siguen calculando su física, cuánto
## cuesta cada uno, en qué función se va el tiempo y cuál de las condiciones no los deja dormir.
## Uso: como perfil.gd (SITIO HORA salida.json)

func _armar_pruebas() -> void:
	var despiertos := 0
	var todos := 0
	for v in get_nodes_in_group("vehiculos"):
		todos += 1
		if not v.is_physics_processing():
			continue
		despiertos += 1
		var t := {}
		for f in ["_physics_process", "_paso_motor", "_mover", "_medir_movimiento", "_paso_fuego", "_enviar", "_paso_bocina", "_luces_de_freno", "_dormir_si_puede", "_agua_debajo", "_animar", "_apoyar"]:
			if not v.has_method(f):
				continue
			var a: Array[float] = []
			for i in 21:
				var t0 := Time.get_ticks_usec()
				v.call(f, 1.0 / 60.0)
				a.append(float(Time.get_ticks_usec() - t0))
			t[f] = int(_mediana(a))
		print("VEH %s a %.0f m · conducido %s velocidad %.3f vel %.4f bocina %s ardiendo %s agua %s vuela %s opticas %s tumbo %.2f volcado %s quieto %.2f especial %s vuelo %s · %s" % [v.modelo,
			v.global_position.distance_to(mundo.jugador.global_position), v.conducido, v.velocidad, v.vel.length_squared(), v.bocina, v.ardiendo, v.datos.agua, v.datos.vuela,
			v.opticas.despiertas(), v._tumbo, v.volcado, v._quieto, v.Especial.despierto(v), v.Vuelo.despierto(v), t])
	print("VEH despiertos %d de %d" % [despiertos, todos])
