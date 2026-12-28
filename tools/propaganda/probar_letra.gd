extends "res://tools/desayuno/probar.gd"
## Las canciones cantadas: que todas carguen, que sus tiempos vayan en orden y fotos de la letra en pantalla.
##   QUIETO_MAX=150 tools/capturas_luz/godot_quieto.sh --path . -s res://tools/propaganda/probar_letra.gd -- CARPETA

func _todo() -> void:
	while current_scene == null or not current_scene.has_method("modulo") or current_scene.modulo("propaganda") == null:
		await process_frame
	mundo = current_scene
	await espera(60)
	var prop: Node = mundo.modulo("propaganda")
	var em: Node = prop.emisora
	var lista: Array = load("res://datos/radio_canciones.gd").LISTA
	var p = em.programas[0]
	mundo.mochila.anadir("radio_portatil", 1)
	prop.usar_objeto("radio_portatil", load("res://datos/objetos.gd").OBJETOS["radio_portatil"])
	await espera(50)
	for c in lista:
		var ruta: String = em.Canciones.CARPETA + c.archivo
		var largo := (load(ruta) as AudioStream).get_length() if ResourceLoader.exists(ruta) else 0.0
		var orden := true
		for i in range(1, c.letra.size()):
			orden = orden and float(c.letra[i][0]) > float(c.letra[i - 1][0])
		mira("%s: dura %.1f y la letra va en orden" % [c.titulo, largo], absf(largo - float(c.duracion)) < 1.5 and orden and float(c.letra[-1][0]) < largo)
		if c.provisional:
			continue
		p.ahora = {"ruta": ruta, "dura": float(c.duracion) + 0.8, "letra": c.letra, "titulo": c.titulo}
		# el verso más largo de cada una es el que peor puede quedar
		var peor: Array = c.letra[0]
		for l in c.letra:
			if String(l[1]).length() > String(peor[1]).length():
				peor = l
		p.t = float(peor[0]) + 0.1
		prop._bolsillo.stop()
		await create_timer(0.8).timeout
		mira("se lee: " + em._verso.text, em._cartel.visible and em._verso.text == peor[1] and em._etiqueta.text == "")
		if c.id in ["todos", "plan"]:
			p.t = float(peor[0]) + 0.1
			await foto("letra_" + c.id)
	p.t = p.ahora.dura - 5.0  # el final sin voz
	await create_timer(0.7).timeout
	mira("sin voz no hay cartel", not em._cartel.visible)
	em.subtitulo_calle("Attention, comrades.", 3.0)
	await espera(20)
	mira("el altavoz de la calle manda: " + em._etiqueta.text, em._etiqueta.text != "" and not em._cartel.visible)
	quit()
