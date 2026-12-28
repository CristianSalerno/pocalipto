extends "res://tools/desayuno/probar.gd"
## Comprobación corta de las radios (RA-01): vehículo, radio de casa y radio de bolsillo.
##   QUIETO_MAX=240 tools/capturas_luz/godot_quieto.sh --path . -s res://tools/propaganda/probar_radio.gd -- CARPETA

func _todo() -> void:
	while current_scene == null or not current_scene.has_method("modulo") or current_scene.modulo("propaganda") == null:
		await process_frame
	mundo = current_scene
	await espera(60)
	var prop: Node = mundo.modulo("propaganda")
	var em: Node = prop.emisora
	mira("hay 4 emisoras con programa", em.programas.size() == 4)
	for p in em.programas:
		var sin_voz := []
		for i in 60:
			em._siguiente(p)
			if not ResourceLoader.exists(p.ahora.ruta):
				sin_voz.append(p.ahora.ruta.get_file())
			elif float(p.ahora.dura) < 0.95 or (not p.ahora.has("letra") and String(p.ahora.texto) == ""):
				sin_voz.append("raro " + p.ahora.ruta.get_file())
		mira("%s: 60 piezas seguidas con sonido y texto %s" % [p.emisora.nombre, sin_voz], sin_voz.is_empty())
	var suelo := 0
	for o in get_nodes_in_group("interactuables"):
		suelo += int(o.get("tipo") == "radio_portatil")
	print("radios por el suelo: ", suelo)
	# de bolsillo
	var tipo := "radio_portatil"
	var datos: Dictionary = load("res://datos/objetos.gd").OBJETOS[tipo]
	mundo.mochila.anadir(tipo, 1)
	await espera()
	for n in [1, 2, 3, 4, 0]:
		var gasta: bool = prop.usar_objeto(tipo, datos)
		var r = prop._bolsillo
		await create_timer(2.5).timeout  # que pase la estática del cambio
		var suena: bool = r != null and is_instance_valid(r) and r.playing
		mira("bolsillo %d: %s | %s" % [n, em._dial.text, em._etiqueta.text + em._verso.text], not gasta and prop._bolsillo_n == n and suena == (n > 0))
		if n == 2:
			await foto("bolsillo")
	prop.usar_objeto(tipo, datos)
	mundo.mochila.quitar(datos.nombre, 1)
	await create_timer(1.0).timeout
	mira("sin la radio en la mochila se apaga", prop._bolsillo == null)
	# vehículo
	for v in get_nodes_in_group("vehiculos"):
		if prop.con_radio(v):
			mira("vehículo: guardado viejo (true) es la emisora 1", _numero(prop, v, true) == 1)
			v.poner_extra("radio", 3)
			await create_timer(0.6).timeout
			mira("vehículo en la 3", prop._radios.has(v) and int(prop._radios[v].get_meta("emisora")) == 2)
			v.poner_extra("radio", 4)
			await create_timer(0.6).timeout
			mira("vehículo pasa a la 4", int(prop._radios[v].get_meta("emisora")) == 3)
			v.poner_extra("radio", 0)
			await create_timer(0.6).timeout
			mira("vehículo apagado", not prop._radios.has(v))
			break
	# de casa
	var casa: Node3D = load("res://scripts/3d/radio_3d.gd").new()
	mundo.add_child(casa)
	casa.global_position = mundo.jugador.global_position + Vector3(1, 0, 0)
	var textos := []
	for i in 5:
		textos.append(casa.texto_accion())
		casa.usar(mundo)
		await espera(6)
	mira("radio de casa: %s" % [textos], casa.receptor == null and textos[4] == "turn off the radio" and textos[1] == "next station")
	quit()


func _numero(prop: Node, v: Node, valor) -> int:
	var antes = v.extra.get("radio", 0)
	v.extra["radio"] = valor
	var n: int = prop.numero_radio(v)
	v.extra["radio"] = antes
	return n
