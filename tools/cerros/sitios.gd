extends SceneTree
## Por qué no entra un cerro: cuenta el motivo de cada sitio descartado (sin ventana).
##   godot --headless --path . -s res://tools/cerros/sitios.gd
var n := 0

func _initialize() -> void:
	var a = root.get_node("Ajustes")
	a.mapa_aleatorio = false
	a.intro = false
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _process(_d: float) -> bool:
	var m = current_scene
	if m == null or m.get("jugador") == null:
		return false
	n += 1
	if n < 3:
		return false
	var cs = m.modulo("cerros")
	var mg = m.mundo_grande
	cs._firmes = cs._reservas_firmes()
	print("firmes ", cs._firmes.size(), " cerros ", cs.lista.size())
	for c in cs.lista:
		cs._firmes = cs._firmes.filter(func(r): return r != c.zona)
	print("carreteras_x ", mg.carreteras_x, "\ncarreteras_z ", mg.carreteras_z, "\nbarrio ", mg.barrio, " reservas ", mg.reservas.size())
	for q in mg.reservas:
		if q.size.x > 150 or q.size.y > 150:
			print("  reserva grande ", q)
	for c in cs.lista:
		print("  cerro ", c.nombre, " ", c.centro, " radio ", c.radio, " zona ", c.zona)
	for q in cs._firmes:
		if q.end.y > mg.carreteras_x[0] - 200 and q.position.y < mg.carreteras_x[0] + 200 and absf(q.position.x) < 2000:
			print("  junto a la EO ", q)
		elif absf(q.get_center().x - mg.carreteras_z[0]) < 200 and absf(q.position.y) < 2000:
			print("  junto a la NS ", q)
	var antes: Array = cs.lista
	cs.lista = []
	for v in [3, 4, 5]:
		var hasta: float = cs.Cerro.radio_para(v) + 14.0
		var por := {}
		var buenos := []
		for eo in [true, false]:
			for eje: float in (mg.carreteras_x if eo else mg.carreteras_z):
				for paso in range(-100, 101):
					for l in [-1.0, 1.0]:
						var s: float = (mg.centro.x if eo else mg.centro.z) + paso * 48.0
						var f := Vector2(0, -l) if eo else Vector2(-l, 0)
						var c := (Vector2(s, eje) if eo else Vector2(eje, s)) - f * hasta
						var por_que: String = cs.estorbo(c, f, hasta)
						por[por_que] = por.get(por_que, 0) + 1
						if por_que == "":
							buenos.append(int(c.distance_to(Vector2(mg.centro.x, mg.centro.z))))
		buenos.sort()
		print("vueltas ", v, " hasta ", hasta, " ", por, "\n   distancias ", buenos)
	cs.lista = antes
	quit(0)
	return true
