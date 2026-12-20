extends SceneTree
## Prueba sin ventana: cambia la bici nueva por la vieja y al revés (como el menú F2) con alguien
## montado y pedaleando, y comprueba que manillar, bielas, faro y ruedas siguen bien.
##   godot --headless --path . -s res://tools/pruebas_bici/probar_cambio.gd

var n := 0
var mundo: Node = null
var bici: Node3D = null
var fallos := 0


func _initialize() -> void:
	var ajustes = root.get_node("Ajustes")
	ajustes.mapa_aleatorio = false
	ajustes.intro = false
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _comprobar(que: String) -> void:
	var ok: bool = bici.manillar != null and bici.bielas != null and bici.bielas.get_child_count() >= 2 \
		and bici.faro != null and bici.luz_faro != null and bici.ruedas.size() == 2
	var mallas := bici.find_children("*", "MeshInstance3D", true, false).size()
	print("%s: nueva=%s ok=%s mallas=%d ruedas=%d puño=%s" % [que, root.get_node("Ajustes").bici_hd, ok, mallas, bici.ruedas.size(), bici.puno_manillar])
	if not ok:
		fallos += 1


func _process(_delta: float) -> bool:
	n += 1
	mundo = current_scene
	if mundo == null or mundo.get("jugador") == null:
		return false
	if n == 3:
		bici = CharacterBody3D.new()
		bici.set_script(load("res://scripts/3d/bici_3d.gd"))
		mundo.add_child(bici)
		bici.global_position = mundo.jugador.global_position + Vector3(2, 0, 0)
		mundo.subir_a_bici(bici)
		Input.action_press("mover_arriba")
		_comprobar("al empezar")
	if n == 60:
		root.get_node("Ajustes").bici_hd = not root.get_node("Ajustes").bici_hd
		for b in get_nodes_in_group("bicis"):
			b.rehacer_modelo()
		_comprobar("cambiada")
	if n == 120:
		root.get_node("Ajustes").bici_hd = not root.get_node("Ajustes").bici_hd
		for b in get_nodes_in_group("bicis"):
			b.rehacer_modelo()
		_comprobar("vuelta")
	if n == 150:
		bici.tumbar(1.0)
	if n == 200:
		bici.levantar()
	if n == 240:
		print("velocidad=%.2f fase_pedal=%.2f" % [bici.velocidad, bici.fase_pedal])
		print("FALLOS: ", fallos)
		quit()
	return false
