extends SceneTree
## Fotos de Villa Consigna dentro del juego, con cámara suelta (sin primera persona). Uso:
##   POCALIPTO_ALDEA=villa_consigna tools/capturas_luz/godot_quieto.sh --path . -s res://tools/aldeas/fotos_consigna.gd -- carpeta [vista,vista]

const VISTAS := {  # nombre: [desde, hacia, abertura] en metros de la aldea
	"aire": [Vector3(26, 34, 48), Vector3(0, 0, 2), 55.0],
	"porton": [Vector3(5, 2.2, 49), Vector3(0, 3, 30), 60.0],
	"plaza": [Vector3(9, 4.5, 19), Vector3(-3, 1.2, -4), 65.0],
	"cafe": [Vector3(-8, 2.2, 4), Vector3(-23, 1.8, 0), 62.0],
	"casa": [Vector3(-7, 2.4, -8), Vector3(-20, 1.8, -20), 62.0],
	"tienda": [Vector3(4, 2.2, -11), Vector3(0, 2.0, -25), 62.0],
	"taller": [Vector3(7.5, 2.4, -9), Vector3(20, 1.8, -20), 62.0],
	"nodo": [Vector3(9, 2.2, 4), Vector3(23, 2.4, 0), 62.0],
	"coches": [Vector3(8, 2.6, 13), Vector3(12.5, 0.8, 21), 60.0],
	"gato": [Vector3(-14.9, 0.85, -2.9), Vector3(-15.8, 0.4, -4.2), 38.0],
	"marcha": [Vector3(7, 2.4, 22), Vector3(0, 1.2, 9), 60.0],
}


func _initialize() -> void:
	_sacar()


func _sacar() -> void:
	var args := OS.get_cmdline_user_args()
	get_root().size = Vector2i(1280, 720)
	await process_frame
	var ajustes := root.get_node("Ajustes")
	ajustes.mapa_aleatorio = true
	ajustes.intro = false
	ajustes.hora_inicio = 13
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	for i in 60:
		await physics_frame
	var mundo := current_scene
	mundo.depuracion.inmortal = true
	var a = mundo.modulo("aldeas").aldeas["villa_consigna"]
	mundo.jugador.global_position = a.to_global(Vector3(-13, 0.3, 26))
	var cam := Camera3D.new()
	cam.far = 600.0
	mundo.add_child(cam)
	var pedidas: PackedStringArray = args[1].split(",") if args.size() > 1 else PackedStringArray(VISTAS.keys())
	for i in 240:
		await physics_frame
	# el suelo de alrededor se calcula en otros núcleos y entra por la cola: hasta que no esté, no hay foto (tope 20 s)
	var t0 := Time.get_ticks_msec()
	var quietos := 0
	while quietos < 30 and Time.get_ticks_msec() - t0 < 20000:
		await process_frame
		quietos = quietos + 1 if mundo.mundo_grande._tareas.is_empty() and root.get_node("Reparto").pendientes == 0 else 0
	print("suelo listo: ", quietos >= 30, " tras ", Time.get_ticks_msec() - t0, " ms más")
	for v in pedidas:
		if v == "marcha":
			var m = a.get_meta("marcha")
			if not m.en_marcha():
				m._t = 0.0
			while m.fase != "andar" or m.avance < 45.0:
				await physics_frame
		for c in root.find_children("*", "CanvasLayer", true, false):
			c.visible = false
		cam.fov = VISTAS[v][2]
		cam.global_position = a.to_global(VISTAS[v][0])
		cam.look_at(a.to_global(VISTAS[v][1]))
		if v == "marcha":  # de frente a la fila, donde vaya
			var f: Vector3 = a.get_meta("marcha").lugar_de("Luna")
			var d: Vector3 = a.get_meta("marcha").mirar_de("Luna")
			cam.global_position = f + d * 4.5 + d.cross(Vector3.UP) * 2.2 + Vector3.UP * 1.9
			cam.look_at(f - d * 2.5 + Vector3.UP * 1.2)
		cam.make_current()
		for i in 25:
			await process_frame
		root.get_texture().get_image().save_jpg(args[0] + "/" + v + ".jpg", 0.88)
		print("foto ", v)
	quit()
