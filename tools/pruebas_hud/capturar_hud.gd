extends SceneTree
## FOTOS DEL HUD (nuevo o viejo). Necesita ventana; usa el lanzador quieto:
##   tools/rendimiento/godot_quieto.sh --path . -s res://tools/pruebas_hud/capturar_hud.gd -- _capturas_hud nuevo
##   (cambia "nuevo" por "viejo" para el HUD de antes)
## Guarda en la carpeta: 1_tranquilo, 2_puerta, 3_problemas, 4_bici (png).
## No toca la partida guardada ni lo aprendido de las pistas.

var carpeta := "_capturas_hud"
var cual := "nuevo"
var n := 0
var mundo: Node = null
const ARCHIVO_PISTAS := "user://pistas.cfg"
var _guardado := PackedByteArray()
var _habia := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 1:
		carpeta = args[0]
	if args.size() >= 2:
		cual = args[1]
	DirAccess.make_dir_recursive_absolute(carpeta)
	_habia = FileAccess.file_exists(ARCHIVO_PISTAS)
	if _habia:
		_guardado = FileAccess.get_file_as_bytes(ARCHIVO_PISTAS)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ARCHIVO_PISTAS))
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	ajustes.hora_inicio = 13
	ajustes.hud_nuevo = cual == "nuevo"
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _process(_delta: float) -> bool:
	mundo = current_scene
	if mundo == null or mundo.get("jugador") == null:
		return false
	n += 1
	var j: Node3D = mundo.jugador
	var s: Node = mundo.supervivencia
	match n:
		5:
			mundo.reloj.minutos_por_segundo = 0.0
		150:
			_foto("1_tranquilo")
		160:  # junto a la puerta más cercana
			var mejor: Node3D = null
			for p in get_nodes_in_group("puertas"):
				if mejor == null or p.global_position.distance_to(j.global_position) < mejor.global_position.distance_to(j.global_position):
					mejor = p
			if mejor:
				j.global_position = mejor.global_position + Vector3(0.7, 0.1, 0.7)
		230:
			_foto("2_puerta")
		240:  # todo mal a la vez
			s.salud = 32.0
			s.hambre = 14.0
			s.sed = 45.0
			s.energia = 30.0
			s.mojado = 0.7
			s.radiacion = 55.0
			s.cambiado.emit()
			mundo.mostrar_mensaje("Tree chopped!  (+5 wood)", 6.0)
			mundo.mostrar_mensaje("The infected broke your barricade!", 6.0)
			mundo.mostrar_mensaje("Your vegetables are ready to harvest!", 6.0)
			mundo.alternar_linterna()
		241, 260, 280, 300:
			s.mojado = 0.7
			s.energia = 30.0
			s.radiacion = 55.0
		320:
			_foto("3_problemas")
		330:  # en bici eléctrica con poca batería
			s.salud = 100.0
			s.hambre = 100.0
			s.sed = 100.0
			s.energia = 100.0
			s.mojado = 0.0
			s.radiacion = 0.0
			s.cambiado.emit()
			var bici := CharacterBody3D.new()
			bici.set_script(load("res://scripts/3d/bici_3d.gd"))
			bici.tipo = "ebike"
			mundo.add_child(bici)
			bici.global_position = j.global_position + Vector3(6, 0, 6)
			bici.bateria = 23.0
			mundo.subir_a_bici(bici)
		420:
			_foto("4_bici")
		440:
			_restaurar()
			print("FOTOS en ", carpeta)
			quit(0)
	return false


func _restaurar() -> void:
	if _habia:
		var f := FileAccess.open(ARCHIVO_PISTAS, FileAccess.WRITE)
		f.store_buffer(_guardado)
	elif FileAccess.file_exists(ARCHIVO_PISTAS):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ARCHIVO_PISTAS))


func _foto(nombre: String) -> void:
	RenderingServer.frame_post_draw.connect(func():
		root.get_texture().get_image().save_png("%s/%s_%s.png" % [carpeta, cual, nombre])
		print("foto ", nombre), CONNECT_ONE_SHOT)
