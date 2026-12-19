extends SceneTree
## Abre la partida directamente con la VITRINA DEL CLIMA (F7) a la vista, en plena tormenta de noche.
## Uso: godot --path . -s res://tools/clima/abrir_vitrina.gd
var n := 0


func _initialize() -> void:
	var ajustes = root.get_node("Ajustes")
	ajustes.intro = false
	ajustes.hora_inicio = 22
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _process(_d: float) -> bool:
	var m = current_scene
	if m == null or m.get("vitrina_clima") == null:
		return false
	n += 1
	if n == 30:
		m.clima.poner("tormenta", 600.0)
		m.vitrina_clima.alternar()
	return false
