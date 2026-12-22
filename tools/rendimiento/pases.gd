extends "res://tools/rendimiento/medir_recorrido.gd"
## PASES DE LA TARJETA GRÁFICA (21/12/2026): cuánto tarda la tarjeta en cada paso del dibujo
## (sombras, suelo y objetos, cielo, niebla, SSAO, desenfoque, brillo...). Usa las marcas de tiempo
## que Godot pone entre pasos (las mismas del "Visual Profiler" del editor).
##   tools/rendimiento/godot_quieto.sh --disable-vsync --path . -s res://tools/rendimiento/pases.gd -- RUTA HORA salida.txt
## RUTA como en medir_recorrido.gd (este, barrio, quieto, bosque...). Se queda quieto y mide 200 fotogramas.

var _listo := false
var _t0 := 0.0
var _sumas := {}
var _orden: Array = []
var _n := 0


func _process(_delta: float) -> bool:
	mundo = current_scene
	if mundo == null or mundo.get("jugador") == null:
		return false
	if mundo.has_method("precalentando") and mundo.precalentando():
		return false
	if not _listo:
		_listo = true
		_preparar()
		if ruta == "este":
			_poner(mundo.jugador, mundo.jugador.global_position + Vector3(200, 0, 0))
		_t0 = Time.get_ticks_msec() / 1000.0
		return false
	if Time.get_ticks_msec() / 1000.0 - _t0 < 6.0:
		return false
	var rd := RenderingServer.get_rendering_device()
	var cuantos := rd.get_captured_timestamps_count()
	if cuantos > 1:
		_n += 1
		for i in cuantos - 1:
			var nombre := rd.get_captured_timestamp_name(i + 1)
			var ms := (rd.get_captured_timestamp_gpu_time(i + 1) - rd.get_captured_timestamp_gpu_time(i)) / 1000000.0
			if not _sumas.has(nombre):
				_sumas[nombre] = 0.0
				_orden.append(nombre)
			_sumas[nombre] += ms
		var total := (rd.get_captured_timestamp_gpu_time(cuantos - 1) - rd.get_captured_timestamp_gpu_time(0)) / 1000000.0
		_sumas["TOTAL"] = _sumas.get("TOTAL", 0.0) + total
	if _n >= 200:
		var texto := "PASES %s %s (%d fotogramas, ms de tarjeta por fotograma)\n" % [ruta, hora, _n]
		for nombre in _orden + ["TOTAL"]:
			var ms: float = _sumas[nombre] / _n
			if ms >= 0.05 or nombre == "TOTAL":
				texto += "%7.2f  %s\n" % [ms, nombre]
		print(texto)
		var f := FileAccess.open(salida, FileAccess.WRITE)
		if f:
			f.store_string(texto)
		quit()
	return false
