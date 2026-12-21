extends SceneTree
## CAPTURAS DEL MENÚ PRINCIPAL: abre el menú (con su calle en 3D), mide cuánto tarda en cargar
## y los fps durante unos segundos, y guarda dos capturas (al principio y un rato después,
## para ver que el infectado se ha movido).
## Uso (con ventana, sin robar el foco):
##   tools/capturas_luz/godot_quieto.sh --path . -s res://tools/capturas_menu/capturar_menu.gd -- /tmp/menu
## Deja /tmp/menu_1.png y /tmp/menu_2.png y escribe los números en la consola.

var salida := "menu"
var n := 0
var _ms_carga := 0
var _ms_antes := 0
var _peor := 0.0
var _tiempos: Array[float] = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 1:
		salida = args[0]
	var inicio := Time.get_ticks_msec()
	change_scene_to_file("res://escenas/menu_principal.tscn")
	_ms_carga = inicio


func _process(_delta: float) -> bool:
	n += 1
	var ahora := Time.get_ticks_msec()
	if n == 2:
		print("MENU: primer fotograma a los %d ms" % (ahora - _ms_carga))
	if n > 30 and _ms_antes > 0 and n != 91:  # (el 91 es el de guardar la captura)
		var ms := float(ahora - _ms_antes)
		_tiempos.append(ms)
		_peor = maxf(_peor, ms)
		if ms > 25.0:
			print("MENU: tirón de %.0f ms en el fotograma %d" % [ms, n])
	_ms_antes = ahora
	if n == 90:
		_guardar(salida + "_1.png")
	if n == 900:
		_guardar(salida + "_2.png")
		_tiempos.sort()
		var media := 0.0
		for t in _tiempos:
			media += t
		media /= _tiempos.size()
		var p99 := _tiempos[int(_tiempos.size() * 0.99)]
		print("MENU: fps medios %.0f · peor 1%% %.0f fps · peor fotograma %.1f ms" % [1000.0 / media, 1000.0 / p99, _peor])
		quit()
	return false


func _guardar(ruta: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png(ruta)
	print("MENU: captura ", ruta)
