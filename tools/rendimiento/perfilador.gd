extends SceneTree
## PERFILADOR POR FUNCIÓN (31/12/2026): hace de "editor" para otro Godot y le pide su perfil de guiones,
## el mismo que se ve en Depurador → Perfilador, pero sin abrir el editor y guardado en un archivo.
## Dice cuánto tarda CADA FUNCIÓN y cuántas veces se la llama: es la forma de saber qué arreglar.
##
## Uso (perfilar.sh hace los dos pasos):
##   godot --headless --path . -s res://tools/rendimiento/perfilador.gd -- salida.txt [puerto]
##   godot --remote-debug tcp://127.0.0.1:PUERTO --path . -s res://tools/rendimiento/medir_recorrido.gd -- RUTA HORA x.json
## Los tiempos salen inflados (medir cada llamada cuesta): sirven para comparar funciones, no como fps.

var _servidor := TCPServer.new()
var _par: StreamPeerTCP
var _salida := "perfil.txt"
var _nombres := {}
var _suma := {}  # función -> [veces, propio, total]
var _cuadros := 0
var _tiempos := [0.0, 0.0, 0.0, 0.0]
var _servidores := {}


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		_salida = a[0]
	var puerto := int(a[1]) if a.size() > 1 else 6107
	var e := _servidor.listen(puerto, "127.0.0.1")
	print("PERFILADOR esperando en ", puerto, " ", error_string(e))


func _process(_d: float) -> bool:
	if _par == null:
		if _servidor.is_connection_available():
			_par = _servidor.take_connection()
			_par.big_endian = false
			print("PERFILADOR conectado")
		OS.delay_msec(10)
		return false
	_par.poll()
	if _par.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		print("PERFILADOR se cortó")
		_escribir()
		return true
	while _par.get_available_bytes() > 4:
		var m: Variant = _par.get_var()
		if m is Array and m.size() >= 3:
			_llega(str(m[0]), m[2])
	OS.delay_msec(1)
	return false


func _pedir(si: bool) -> void:
	_par.put_var(["profiler:servers", 1, [si, [512, OS.get_environment("NATIVAS") != ""]] if si else [si]])


func _llega(que: String, datos: Array) -> void:
	match que:
		"medir:empieza":
			print("PERFILADOR empieza")
			_pedir(true)
		"medir:termina":
			_pedir(false)
		"servers:function_signature":
			_nombres[datos[1]] = str(datos[0])
		"servers:profile_frame":
			_sumar(datos)
		"debug_enter":  # un error lo frenó: que siga
			_par.put_var(["continue", 1, []])


## [cuadro, t_cuadro, t_proceso, t_física, t_paso_física, t_guiones, n_servidores, (nombre, n, función, t...)..., n, (id, veces, propio, total, interno)...]
func _sumar(d: Array) -> void:
	_cuadros += 1
	for i in 4:
		_tiempos[i] += float(d[1 + i])
	var i := 7
	for s in int(d[6]):
		var nombre := str(d[i])
		var n := int(d[i + 1])
		i += 2
		for k in range(0, n, 2):
			var c := nombre + "." + str(d[i + k])
			_servidores[c] = _servidores.get(c, 0.0) + float(d[i + k + 1])
		i += n
	var largo := int(d[i])
	i += 1
	for k in range(0, largo, 5):
		var id = d[i + k]
		if not _suma.has(id):
			_suma[id] = [0, 0.0, 0.0]
		var x: Array = _suma[id]
		x[0] += int(d[i + k + 1])
		x[1] += float(d[i + k + 2])
		x[2] += float(d[i + k + 3])


func _escribir() -> void:
	var f := FileAccess.open(_salida, FileAccess.WRITE)
	var n := maxf(_cuadros, 1)
	f.store_line("%d cuadros · ms por cuadro: total %.2f · proceso %.2f · física %.2f · paso de física %.2f" % [_cuadros, _tiempos[0] / n * 1000.0, _tiempos[1] / n * 1000.0, _tiempos[2] / n * 1000.0, _tiempos[3] / n * 1000.0])
	for c in _servidores:
		f.store_line("  motor %-50s %.3f" % [c, _servidores[c] / n * 1000.0])
	for modo in [1, 2]:
		f.store_line("\n=== por tiempo %s (ms por cuadro · veces por cuadro · µs por llamada)" % ("PROPIO" if modo == 1 else "TOTAL, con lo que llama"))
		var ids := _suma.keys()
		ids.sort_custom(func(a, b): return _suma[a][modo] > _suma[b][modo])
		for id in ids.slice(0, 110):
			var x: Array = _suma[id]
			f.store_line("%8.3f %8.1f %9.1f  %s" % [x[modo] / n * 1000.0, x[0] / n, x[modo] / maxf(x[0], 1) * 1000000.0, _nombres.get(id, str(id))])
	f.close()
	print("PERFILADOR listo: ", _salida)
