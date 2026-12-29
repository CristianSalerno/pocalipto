extends SceneTree
## Comprueba Villa Consigna sin ventana (AL-06 y AL-07): gente, marcha, portón, excusas y vuelta al puesto.
##   POCALIPTO_SEMILLA=123 POCALIPTO_ALDEA=villa_consigna godot --headless --fixed-fps 60 --path . -s res://tools/aldeas/comprobar_consigna.gd
## Con "-- cortes" al final prueba lo que interrumpe la marcha: una charla, la noche, un golpe e irse lejos.

var mundo: Node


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
	mundo = current_scene
	var a = mundo.modulo("aldeas").aldeas.get("villa_consigna")
	if a == null:
		print("FALLO: la aldea no está")
		quit(1)
		return
	mundo.depuracion.inmortal = true
	var m = a.get_meta("marcha")
	print("recorrido %.1f m, portón a %.1f, semilla %s, en %s" % [m.largo, m.porton, mundo.semilla_mapa, a.global_position])
	mundo.jugador.global_position = a.to_global(Vector3(12, 0.3, 27))
	await _esperar(420)
	print("gente=", a.gente.size())
	for n in a.gente:
		var s = a.gente[n]
		print("  %s y=%.2f lejos=%.1f %s cantos=%d excusa=%s" % [n, s.global_position.y - a.global_position.y, s.global_position.distance_to(s.origen), s.estado, s.cantos.size(), s.excusa != ""])
	m._t = 0.0
	if "cortes" in OS.get_cmdline_user_args():
		await _cortes(a, m)
		quit()
		return
	var z_max := -99.0
	var canto := {}
	var fases := {}
	var peor := 0.0
	var falla_furgon := 0.0
	var pasos := 0
	while m.vueltas == 0 and pasos < 60 * 170:
		await physics_frame
		pasos += 1
		fases[m.fase] = fases.get(m.fase, 0) + 1
		for n in a.gente:
			var s = a.gente[n]
			var l: Vector3 = a.to_local(s.global_position)
			z_max = maxf(z_max, l.z)
			if s.burbuja and s.burbuja.visible and s.estado == "marchar":
				canto[n] = s.burbuja.text.replace("\n", " / ")
			if m.fase == "andar" and pasos > 1200:
				peor = maxf(peor, m.lugar_de(n).distance_to(s.global_position))
		if pasos % 900 == 0:
			var e := {}
			for n in a.gente:
				e[n] = "%s %.1f" % [a.gente[n].estado, m.lugar_de(n).distance_to(a.gente[n].global_position)]
			print("  %d s fase=%s avance=%.1f furgón=%.1f %s" % [pasos / 60, m.fase, m.avance, m.furgon_s, e])
	print("vueltas=", m.vueltas, " en ", pasos / 60, " s; fases=", fases, "; z más lejos=%.1f (portón en 35); peor atraso=%.1f" % [z_max, peor])
	print("cantaron: ", canto)
	await _esperar(1500)
	for n in a.gente:
		var s = a.gente[n]
		print("  descanso: %s lejos del puesto=%.1f %s" % [n, s.global_position.distance_to(s.origen), s.estado])
	print("furgón en ", a.to_local(m.furgon.global_position))
	var Conv = load("res://scripts/3d/conversacion.gd")
	for n in a.gente:
		var c = Conv.new(a.gente[n], mundo)
		var p: Dictionary = c.empezar() if c.has_method("empezar") else c._pantalla("")
		var ids: Array = p["opciones"].map(func(o): return o["id"])
		print("  ", n, " ", ids, " -> ", c.elegir("casa")["texto"])
	quit()


func _estados(a: Node) -> Dictionary:
	var r := {}
	for n in a.gente:
		r[n] = a.gente[n].estado
	return r


func _cortes(a: Node, m: Node) -> void:
	await _esperar(1200)
	print("andando: ", m.fase, " ", _estados(a))
	a.gente["Bruno"].estado = "hablando"
	await _esperar(180)
	print("charla: Bruno=", a.gente["Bruno"].estado, " y los demás ", _estados(a))
	a.gente["Bruno"].estado = "rebuscar"
	await _esperar(600)
	print("tras la charla: ", m.fase, " ", _estados(a), " atraso=%.1f" % m._mas_atrasado())
	mundo.reloj.minutos = 23 * 60.0
	await _esperar(900)
	print("noche (", mundo.reloj.fase(), "): ", m.fase, " ", _estados(a))
	mundo.reloj.minutos = 13 * 60.0
	m._t = 0.0
	await _esperar(900)
	print("otra vez de día: ", m.fase, " ", _estados(a))
	a.ofendida()
	await _esperar(120)
	print("golpe: hostil=", a.hostil, " ", m.fase, " ", _estados(a))
	mundo.jugador.global_position = a.to_global(Vector3(0, 0.3, 500))
	await _esperar(300)
	print("lejos: gente=", a.gente.size(), " visible=", a.visible)
	mundo.jugador.global_position = a.to_global(Vector3(12, 0.3, 27))
	await _esperar(400)
	print("vuelta: gente=", a.gente.size(), " ", m.fase)
