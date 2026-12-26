extends SceneTree
## PROBAR los sonidos de las armas sin ventana y sin parlantes: arranca la partida, dispara por SonidoVivo.arma_*()
## y graba lo que saldría a un WAV. Imprime lo que falte.
##   ../_cierre/con_godot.sh godot --headless --path . -s res://tools/mundo_vivo/sonido/probar_armas.gd -- /ruta/salida.wav [sitio]

var sv: Node
var mundo: Node


func _initialize() -> void:
	var ajustes = root.get_node("Ajustes")
	ajustes.hora_inicio = 13
	ajustes.intro = false
	if OS.get_environment("POCALIPTO_SEMILLA") == "":
		OS.set_environment("POCALIPTO_SEMILLA", "4242")
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	_probar.call_deferred()


func _esperar(seg: float) -> void:
	await create_timer(seg).timeout


func _probar() -> void:
	await _esperar(3.0)
	var args := OS.get_cmdline_user_args()
	sv = root.get_node("SonidoVivo")
	mundo = current_scene
	var Datos = load("res://datos/armas_sonido.gd")
	if args.size() > 1 and args[1] != "barrio":
		mundo.depuracion._ir_a_bioma(args[1])
	await _esperar(4.0)
	var faltan := []
	for n in Datos.todos():
		if sv.variantes("armas/" + n).is_empty():
			faltan.append(n)
	var a = sv.parte("Armas")
	print("nombres: ", Datos.todos().size(), " · faltan: ", faltan, " · por cargar: ", a._por_cargar.size())
	print("lugar: ", sv.lugar_guido, " · entorno: ", a.entorno(), " · direcciones con techo: ", a._calle)
	var g := AudioEffectRecord.new()
	AudioServer.add_bus_effect(0, g)
	g.set_recording_active(true)
	var nodos := get_node_count()
	var t0 := Time.get_ticks_msec()
	var yo: Vector3 = sv.cabeza()
	for clave in Datos.ARMAS:
		print("%.2f s: %s" % [(Time.get_ticks_msec() - t0) / 1000.0, clave])
		print("  tiro ", sv.arma_tiro(clave, yo), " agachado ", a._agacho, " vaina ", sv.arma_vaina(clave, yo + Vector3(1, -1.5, 0), 0, "metal"))
		await _esperar(0.12)
		var baja = AudioServer.get_bus_effect(AudioServer.get_bus_index("Ambiente"), AudioServer.get_bus_effect_count(AudioServer.get_bus_index("Ambiente")) - 1).volume_db
		await _esperar(1.9)
		for i in 10 if clave == "asalto" else 3:
			sv.arma_tiro(clave, yo)
			await _esperar(0.105 if clave == "asalto" else 0.25)
		print("  ambiente bajó ", baja, " · colas sonando ", a._colas.filter(func(v): return v.playing).size())
		await _esperar(1.0)
		for e in Datos.ARMAS[clave]["eventos"]:
			if not sv.arma_evento(clave, e, yo):
				print("  sin sonido: ", e)
			await _esperar(0.2)
		sv.arma_tiro(clave, yo + Vector3(200, 0, 0), false)
		sv.arma_bala_pasa(clave, yo + Vector3(200, 0, 1), yo + Vector3(-20, 0, 1))
		await _esperar(2.0)
	print("%.2f s: impactos" % ((Time.get_ticks_msec() - t0) / 1000.0))
	for m in ["suelo", "arbol", "auto", "pared", "vidrio", "agua", "cuerpo", "cabeza"]:
		sv.arma_impacto(m, yo + Vector3(4, -1, 0))
		await _esperar(0.4)
	sv.arma_acierto("cabeza")
	for i in 80:  # muchas voces a la vez: no debe crear nada ni fallar
		sv.arma_impacto("auto", yo + Vector3(5, 0, 0))
		sv.arma_tiro("asalto", yo + Vector3(60, 0, 0), false)
		await process_frame
	await _esperar(1.5)
	print("agachado al final: ", a._agacho, " · nodos de más en Armas: ", a.get_child_count() - 37, " (escena ", get_node_count() - nodos, ")")
	print("con la torreta: ", sv.arma_tiro("", yo), " · clave_de: ", Datos.clave_de(load("res://datos/armas.gd").ARMAS["cerrojo"]))
	sv.poner("tiros_vivos", false)
	print("apagado: ", sv.arma_tiro("asalto", yo), sv.arma_impacto("auto", yo))
	g.set_recording_active(false)
	g.get_recording().save_to_wav(args[0])
	quit()
