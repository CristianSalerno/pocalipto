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
	mira("sin textos en español cargados se canta en inglés", not em.en_espanol())
	var versiones := []  # cada canción en inglés y, si la tiene, en español
	for ficha in lista:
		versiones.append({"id": ficha.id, "suena": em.version(ficha, false)})
		if ficha.has("archivo_es"):
			versiones.append({"id": ficha.id + "_es", "suena": em.version(ficha, true)})
	for v in versiones:
		var c: Dictionary = v.suena
		var ruta: String = c.ruta
		var largo := (load(ruta) as AudioStream).get_length() if ResourceLoader.exists(ruta) else 0.0
		var orden := true
		for i in range(1, c.letra.size()):
			orden = orden and float(c.letra[i][0]) > float(c.letra[i - 1][0])
		mira("%s: dura %.1f y la letra va en orden" % [c.titulo, largo], absf(largo + 0.8 - float(c.dura)) < 1.5 and orden and float(c.letra[-1][0]) < largo)
		p.ahora = c
		# el verso más largo de cada una es el que peor puede quedar
		var peor: Array = c.letra[0]
		for l in c.letra:
			if String(l[1]).length() > String(peor[1]).length():
				peor = l
		p.t = float(peor[0]) + 0.1
		prop._bolsillo.stop()
		await create_timer(0.8).timeout
		mira("se lee: " + em._verso.text, em._cartel.visible and em._verso.text == peor[1] and em._etiqueta.text == "")
		if v.id in ["todos", "sopa", "todos_es", "perro_es"]:
			p.t = float(peor[0]) + 0.1
			await foto("letra_" + v.id)
	# un hueco de verdad: un verso vacío que dure al menos 5 segundos (las largas cantan hasta el final)
	var hueco := -1.0
	for v in versiones:
		var letra: Array = v.suena.letra
		for i in letra.size():
			var hasta: float = letra[i + 1][0] if i + 1 < letra.size() else v.suena.dura
			if hueco < 0.0 and letra[i][1] == "" and hasta - float(letra[i][0]) > 5.0:
				p.ahora = v.suena
				hueco = float(letra[i][0])
	mira("hay algún hueco largo sin voz", hueco >= 0.0)
	p.t = hueco + 0.3
	await create_timer(0.7).timeout
	mira("sin voz queda el título: " + em._verso.text, em._cartel.visible and em._verso.text == p.ahora.titulo)
	# nunca una canción sin nada escrito, en ningún momento
	var mudos := 0
	for v in versiones:
		p.ahora = v.suena
		var s := 0.0
		while s < float(p.ahora.dura):
			p.t = s
			mudos += int(em._letra(p) == "")
			s += 0.25
	mira("siempre hay algo escrito mientras suena una canción (%d mudos)" % mudos, mudos == 0)
	p.ahora = versiones[0].suena
	p.t = 40.0
	# el volumen de la radio, desde el menú: solo las emisoras
	var ajustes := root.get_node("Ajustes")
	var antes: float = ajustes.volumen_radio
	var otros := AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Radio"))
	ajustes.volumen_radio = 0.5
	ajustes.aplicar_radio()
	var canal := AudioServer.get_bus_index("Emisoras")
	mira("la radio va por su canal", canal >= 0 and prop._bolsillo.bus == &"Emisoras")
	mira("al 50 % baja la radio y no los altavoces", absf(db_to_linear(AudioServer.get_bus_volume_db(canal)) - 0.5) < 0.01 and AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Radio")) == otros)
	ajustes.volumen_radio = 0.0
	ajustes.aplicar_radio()
	mira("en 0 queda muda", AudioServer.is_bus_mute(canal))
	ajustes.volumen_radio = antes
	ajustes.aplicar_radio()
	mira("y vuelve", not AudioServer.is_bus_mute(canal))
	em.subtitulo_calle("Attention, comrades.", 3.0)
	await espera(20)
	mira("el altavoz de la calle y la canción se leen a la vez: " + em._etiqueta.text, em._etiqueta.text != "" and em._cartel.visible)
	await foto("letra_y_altavoz")
	quit()
