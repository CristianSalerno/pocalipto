extends SceneTree
## Comprueba las aldeas sin ventana (AL-01). Una semilla por vez:
##   POCALIPTO_SEMILLA=123 godot --headless --path . -s res://tools/aldeas/comprobar.gd
##   POCALIPTO_ALDEA=fort_mullet ... la fuerza, lleva al jugador, mira a la gente y prueba a pegarle a uno.

func _initialize() -> void:
	_probar()


func _esperar(n: int) -> void:
	for i in n:
		await physics_frame


func _probar() -> void:
	await process_frame
	var ajustes := root.get_node("Ajustes")
	ajustes.mapa_aleatorio = true
	ajustes.intro = false
	ajustes.hora_inicio = 13
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	await _esperar(60)
	var mundo := current_scene
	var m = mundo.modulo("aldeas")
	print("ALDEAS semilla=", mundo.semilla_mapa, " guardado=", m.guardar())
	if OS.get_environment("POCALIPTO_ALDEA") == "" or m.aldeas.is_empty():
		quit()
		return
	mundo.depuracion.inmortal = true
	var a = m.aldeas.values()[0]
	print("lejos: gente=", a.gente.size(), " visible=", a.visible)
	mundo.jugador.global_position = a.to_global(Vector3(0, 0.3, 24))
	await _esperar(420)
	print("cerca: gente=", a.gente.size(), " visible=", a.visible)
	for n in a.gente:
		var s = a.gente[n]
		print("  ", n, " y=%.2f" % s.global_position.y, " lejos del puesto=%.1f" % s.global_position.distance_to(s.origen), " estado=", s.estado, " escala=", s.modelo.scale.x)
	mundo.jugador.global_position = a.to_global(Vector3(0, 0.3, 6))
	await _esperar(120)
	print("descubierta: ", "aldea_" + a.id in mundo.vinetas_vistas)
	var dw = a.gente["Dwayne"]
	dw.confianza += 20
	await _esperar(70)
	print("tras un regalo a Dwayne (+20): Earl=", a.gente["Earl"].confianza, " media=", a.confianza_media())
	dw.recibir_golpe(20, mundo.jugador.global_position, mundo.jugador)
	await _esperar(90)
	var enojados := 0
	for n in a.gente:
		enojados += int(a.gente[n].furia > 0)
	print("tras un golpe: hostil=", a.hostil, " atacan=", enojados, "/", a.gente.size())
	a.gente["Brisket"].recibir_golpe(500, mundo.jugador.global_position, mundo.jugador)
	await _esperar(120)
	print("tras matar a Brisket: ", a.datos_guardar())
	mundo.jugador.global_position = a.global_position + Vector3(300, 0.5, 0)
	await _esperar(150)
	print("lejos otra vez: gente=", a.gente.size())
	mundo.jugador.global_position = a.to_global(Vector3(0, 0.3, 24))
	await _esperar(300)
	print("vuelta: gente=", a.gente.keys())
	quit()
