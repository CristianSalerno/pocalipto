extends SceneTree
## ESCUCHAR el sonido vivo sin ventana: arranca la partida, lleva a Guido a un sitio y a una hora, deja correr
## unos segundos, dice qué está sonando y GRABA lo que sale por los altavoces a un WAV (estéreo).
##   godot --headless --path . -s res://tools/mundo_vivo/sonido/escuchar.gd -- SITIO HORA SEGUNDOS ARCHIVO [PRUEBA]
##   SITIO: bosque, pradera, campo, secarral, lago, barrio ·  HORA: 0 a 23 · ARCHIVO: ruta del .wav
##   PRUEBA (opcional): mosquito, mosca, lluvia, tormenta, peligro (a los 4 s trae un infectado alerta a 10 m), susto (a los 2 s, un susto falso)
## Ejemplo: ... -- bosque 13 20 _muestras_sonido/bosque.wav mosquito
## No roba el foco ni el ratón: no abre ventana.

var mundo: Node
var args: PackedStringArray
var grabador: AudioEffectRecord


func _initialize() -> void:
	args = OS.get_cmdline_user_args()
	var ajustes = root.get_node("Ajustes")
	ajustes.hora_inicio = int(args[1]) if args.size() > 1 else 13
	ajustes.mapa_aleatorio = true
	if OS.get_environment("POCALIPTO_SEMILLA") == "":
		OS.set_environment("POCALIPTO_SEMILLA", "4242")
	ajustes.intro = false
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	_escuchar.call_deferred()


func _esperar(seg: float) -> void:
	for i in int(seg * 60.0):
		await physics_frame


func _escuchar() -> void:
	await _esperar(1.0)
	mundo = current_scene
	var sitio := args[0] if args.size() > 0 else "pradera"
	var segundos := float(args[2]) if args.size() > 2 else 15.0
	var archivo := args[3] if args.size() > 3 else ""
	var prueba := args[4] if args.size() > 4 else ""
	if sitio != "barrio":
		mundo.depuracion._ir_a_bioma(sitio)
	mundo.reloj.minutos = (float(args[1]) if args.size() > 1 else 13.0) * 60.0
	if prueba in ["lluvia", "tormenta"]:
		mundo.clima.poner(prueba, 300.0)
	await _esperar(3.0)
	if archivo != "":
		grabador = AudioEffectRecord.new()
		AudioServer.add_bus_effect(0, grabador)
		grabador.set_recording_active(true)
	var sv = root.get_node("SonidoVivo")
	if prueba in ["mosquito", "mosca"]:
		sv.parte("Fauna").probar_zumbido(prueba == "mosca")
	var t := 0.0
	while t < segundos:
		await _esperar(1.0)
		t += 1.0
		if prueba == "susto" and int(t) == 2:
			sv.parte("Tension").probar_susto()
		if prueba == "peligro" and int(t) == 4:
			_traer_infectado()
		if int(t) % 5 == 0:
			_contar(sv)
	if grabador:
		grabador.set_recording_active(false)
		var w := grabador.get_recording()
		if w:
			DirAccess.make_dir_recursive_absolute(archivo.get_base_dir())
			w.save_to_wav(archivo)
			print("grabado: ", archivo, " (", w.get_length(), " s)")
		else:
			print("no se pudo grabar (¿driver de audio sin mezcla?)")
	quit()


func _contar(sv: Node) -> void:
	var sonando := {}
	var reproductores: Array = sv.raiz.find_children("*", "AudioStreamPlayer3D", true, false)
	for z in get_nodes_in_group("enemigos"):
		reproductores += z.find_children("*", "AudioStreamPlayer3D", true, false)
	for p in reproductores:
		if p.playing and p.stream:
			var n: String = p.stream.resource_path.get_file().get_basename()
			if n == "":
				n = p.stream.resource_name
			sonando[n] = sonando.get(n, 0) + 1
	for p in sv.parte("Cuerpo").get_children():
		if p is AudioStreamPlayer and p.playing:
			sonando["cuerpo:" + str(p.stream.resource_name if p.stream.resource_name != "" else p.stream.resource_path.get_file())] = 1
	var fondos := []
	for p in sv.parte("Ambiente").get_children():
		if p is AudioStreamPlayer and p.playing:
			fondos.append("%s %.0fdB" % [p.stream.resource_name, p.volume_db])
	var dt = sv.parte("Tension")
	if dt:
		fondos.append("TENSION %s peligro %.2f" % [dt.fase, dt.peligro])
	var yo: Vector3 = mundo.jugador.global_position
	print("[%s %.1fh luz %.2f calma %.2f] lugar=%s fondos=%s sueltos=%s" % [
		str(Vector2i(int(yo.x), int(yo.z))), sv.hora(), sv.luz(), sv.calma, sv.lugar(yo), fondos, sonando])


## Trae el infectado más cercano a 10 m de Guido, en alerta (para oír cómo se callan los bichos).
func _traer_infectado() -> void:
	var yo: Vector3 = mundo.jugador.global_position
	var zs := get_nodes_in_group("enemigos")
	if zs.is_empty():
		print("no hay infectados")
		return
	var z: Node3D = zs[0]
	z.global_position = yo + Vector3(10, 0, 0)
	z.estado = "investigar"
	z.objetivo = yo
	print("infectado en alerta a 10 m")
