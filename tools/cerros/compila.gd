extends SceneTree
## Carga los scripts de los cerros sin abrir la partida: en segundos dice si alguno no compila.
##   godot --headless --path . -s res://tools/cerros/compila.gd

func _process(_d: float) -> bool:
	var mal := 0
	for r in ["3d/cerros/cerro", "3d/cerros/obra", "3d/cerros/piezas_cerro", "3d/cerros/camino_cerro", "3d/cerros/mina", "3d/cerros/cerro_3d", "modulos/cerros", "3d/mundo_3d"]:
		var g = load("res://scripts/%s.gd" % r)
		if g == null or not g.can_instantiate():
			mal += 1
			print("NO COMPILA: ", r)
	print("compila: ", "todo bien" if mal == 0 else "%d mal" % mal)
	quit(mal)
	return true
