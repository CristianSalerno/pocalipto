extends SceneTree
## Dibuja el mapa del agua sin abrir el juego: godot --headless --path . -s res://tools/agua/mapa_costa.gd -- salida.png [semilla]

class Falso extends Node:
	var centro: Vector3
	var barrio: Rect2
	var carreteras_x: Array = []
	var carreteras_z: Array = []


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	var mapa: Array = load("res://datos/mapa.gd").MAPA
	var tam := Vector2i(0, mapa.size())
	for f: String in mapa:
		tam.x = maxi(tam.x, f.length())
	var mg := Falso.new()
	mg.barrio = Rect2(-2, -2, tam.x + 4, tam.y + 4)
	mg.centro = Vector3(tam.x / 2.0, 0, tam.y / 2.0)
	for y in mapa.size():
		var f: String = mapa[y]
		if f.length() > 0 and (f[0] == "=" or f[-1] == "=") and (mg.carreteras_x.is_empty() or absf(mg.carreteras_x[-1] - y - 0.5) > 1.5):
			mg.carreteras_x.append(y + 0.5)
	for x in tam.x:
		var toca := false
		for f: String in [mapa[0], mapa[-1]]:
			toca = toca or (x < f.length() and f[x] == "=")
		if toca and (mg.carreteras_z.is_empty() or absf(mg.carreteras_z[-1] - x - 0.5) > 1.5):
			mg.carreteras_z.append(x + 0.5)
	if mg.carreteras_x.is_empty():  # (lo mismo que mundo_grande._buscar_carreteras)
		mg.carreteras_x.append(tam.y + 8.5)
	if mg.carreteras_z.is_empty():
		mg.carreteras_z.append(tam.x + 30.5)
	var c: RefCounted = load("res://scripts/3d/mar/costa.gd").new()
	c.configurar(mg, int(a[1]) if a.size() > 1 else 1234)
	print("CENTRO ", mg.centro, " barrio ", mg.barrio, " x=", mg.carreteras_x, " z=", mg.carreteras_z)
	for q in c.puentes:
		print("PUENTE ", q)
	for t in c.tableros:
		print("TABLERO ", t)
	const N := 360
	const P := 6.0
	var im := Image.create(N, N, false, Image.FORMAT_RGB8)
	for i in N:
		for j in N:
			var x: float = mg.centro.x + (i - N / 2.0) * P
			var z: float = mg.centro.z - 420.0 + (j - N / 2.0) * P
			var k: Color = c.color_mapa(x, z)
			if k.a == 0.0:
				k = Color(0.35, 0.45, 0.25)
				for v in mg.carreteras_x:
					if absf(z - v) < 4.5: k = Color(0.15, 0.15, 0.15)
				for v in mg.carreteras_z:
					if absf(x - v) < 4.5: k = Color(0.15, 0.15, 0.15)
				if mg.barrio.has_point(Vector2(x, z)): k = Color(0.7, 0.3, 0.2)
				if c.zona_planta.has_point(Vector2(x, z)): k = Color(0.7, 0.7, 0.2)
			im.set_pixel(i, j, k)
	im.save_png(a[0] if a.size() > 0 else "user://mapa_costa.png")
	mg.free()
	quit()
