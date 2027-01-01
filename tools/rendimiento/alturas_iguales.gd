extends SceneTree
## ¿EL TERRENO SIGUE SIENDO EL MISMO? (31/12/2026) Calcula la altura, el bioma y si está reservado en 6000
## puntos del mapa fijo y escribe una huella: dos versiones con la misma huella tienen el mismo suelo.
## También dice cuánto tarda.   godot --headless --path . -s res://tools/rendimiento/alturas_iguales.gd

var _cuadros := 0


func _initialize() -> void:
	var a = root.get_node("Ajustes")
	a.mapa_aleatorio = false
	a.intro = false
	change_scene_to_file("res://escenas/mundo_3d.tscn")


func _process(_d: float) -> bool:
	if current_scene == null or current_scene.get("jugador") == null:
		return false
	_cuadros += 1
	if _cuadros < 40:
		return false
	var mg = current_scene.mundo_grande
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var puntos: Array[Vector2] = []
	for i in 6000:
		var lejos := 300.0 if i % 3 == 0 else 2500.0
		puntos.append(Vector2(mg.centro.x + r.randf_range(-lejos, lejos), mg.centro.z + r.randf_range(-lejos, lejos)))
	var res := []
	var t0 := Time.get_ticks_usec()
	for p in puntos:
		res.append(mg.relieve.altura(p.x, p.y))
	var t1 := Time.get_ticks_usec()
	for p in puntos:
		res.append(mg._reservado(p.x, p.y, 3.0))
	var t2 := Time.get_ticks_usec()
	for p in puntos:
		res.append(mg.relieve.pisable(p.x, p.y))
	var t3 := Time.get_ticks_usec()
	for p in puntos:
		res.append(mg.bioma(p.x, p.y))
	var Zonas = load("res://scripts/3d/zonas_cerca.gd")
	var distintos := 0
	for lleno in [false, true]:
		Zonas.apagadas = lleno
		var k := 0
		for p in puntos:
			if mg.relieve.altura(p.x, p.y) != res[k] or mg._reservado(p.x, p.y, 3.0) != res[6000 + k] or mg.bioma(p.x, p.y) != res[18000 + k]:
				distintos += 1
			k += 1
		print("ALTURAS ", "recorriendo todo" if lleno else "otra vez igual", ": ", distintos, " puntos distintos")
	print("ALTURAS huella %d · %d reservas · µs por punto: altura %.1f · reservado %.1f · pisable %.1f" % [hash(res), mg.reservas.size(), (t1 - t0) / 6000.0, (t2 - t1) / 6000.0, (t3 - t2) / 6000.0])
	quit()
	return true
