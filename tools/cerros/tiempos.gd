extends SceneTree
## Cuánto tarda en calcularse una mina (sin juego ni ventana, unos segundos).
func _process(_delta: float) -> bool:
	for d in [[3, 46.0], [4, 68.0], [5, 92.0]]:
		var c = load("res://scripts/3d/cerros/cerro.gd").new()
		c.crear(Vector2(1000, 1000), Vector2(0, 1), d[0], d[1], 77)
		var t := Time.get_ticks_msec()
		var r: Dictionary = load("res://scripts/3d/cerros/mina.gd").calcular(c)
		print("vueltas ", d[0], ": mina ", Time.get_ticks_msec() - t, " ms, caja ", c.cueva_caja.size, " caras ", r["choque"].size() / 3)
	return true  # (en el primer fotograma: antes no existen los autoloads)
