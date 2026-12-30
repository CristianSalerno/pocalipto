extends SceneTree
## Prueba el sorteo de las aldeas sin ventana (AL-01): en un mundo ya hecho, tira 60 semillas y dice en cuántas
## sale, qué tan repartidas quedan y si alguna pisa algo. También que lo guardado se respete al cargar.
##   POCALIPTO_SEMILLA=5 godot --headless --path . -s res://tools/aldeas/sorteo.gd

func _initialize() -> void:
	_probar()


func _probar() -> void:
	await process_frame
	var ajustes := root.get_node("Ajustes")
	ajustes.mapa_aleatorio = true
	ajustes.intro = false
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	for i in 40:
		await physics_frame
	var mundo := current_scene
	var m = mundo.modulo("aldeas")
	var mg = mundo.mundo_grande
	print("REAL semilla=", mundo.semilla_mapa, " ", m.guardar())
	for datos in m.Datos.LISTA:
		var salen := 0
		var sin_sitio := 0
		var mal := 0
		var sitios := []
		var t := Time.get_ticks_usec()
		for semilla in range(1, 61):
			var r: RandomNumberGenerator = mundo.modulos.azar(semilla, "aldea_" + datos["id"])
			salen += int(r.randf() < datos["probabilidad"])
			r.randi()
			var p: Vector3 = m._elegir_sitio(r, datos)
			if p == Vector3.INF:
				sin_sitio += 1
				continue
			sitios.append(p)
			var lado: float = datos["lado"]
			for x in range(-int(lado / 2), int(lado / 2) + 1, 4):
				for z in range(-int(lado / 2), int(lado / 2) + 1, 4):
					if mg.en_carretera(p.x + x, p.z + z, 2.0) or mg._reservado(p.x + x, p.z + z, 0.0) or mg.bioma(p.x + x, p.z + z) == "lago" or (mg.costa and mg.costa.moja(p.x + x, p.z + z)):
						mal += 1
		print("SORTEO ", datos["id"], ": sale en ", salen, "/60, sin sitio ", sin_sitio, ", puntos que pisan algo ", mal, ", ms por sorteo %.1f" % ((Time.get_ticks_usec() - t) / 60000.0))
		print("  ejemplos: ", sitios.slice(0, 5))
	var antes: Dictionary = m.guardar()
	mundo.datos_cargados = {"modulos": {"aldeas": {"fort_mullet": {"pos": Vector3(1000, 0, 1000), "giro": 2, "muertos": ["Earl"]}}}}
	m.poner_lugares()
	print("CARGADA: ", m.guardar(), "  (antes: ", antes, ")")
	quit()
