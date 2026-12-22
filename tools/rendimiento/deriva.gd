extends "res://tools/rendimiento/medir_recorrido.gd"
## DERIVA: ¿el juego se pone más lento con el tiempo? (21/12/2026)
## El jugador se queda quieto (o da vueltas por el barrio con RUTA=barrio) y cada 5 s apunta cuánto
## dura el fotograma, cuántos nodos hay, qué se dibuja y qué tipos de nodo crecieron.
##   QUIETO_MAX=400 tools/rendimiento/godot_quieto.sh --disable-vsync --path . -s res://tools/rendimiento/deriva.gd -- quieto noche /tmp/x.json
## Variable: DURA=180 (segundos)

var _t_ini := 0.0
var _listo := false
var _ult := 0
var _ventana: Array[float] = []
var _prox := 5.0
var _conteo_ant := {}


func _process(delta: float) -> bool:
	mundo = current_scene
	if mundo == null or mundo.get("jugador") == null:
		return false
	if mundo.has_method("precalentando") and mundo.precalentando():
		return false
	if not _listo:
		_listo = true
		_preparar()
		_t_ini = Time.get_ticks_msec() / 1000.0
		_ult = Time.get_ticks_usec()
		return false
	var ahora := Time.get_ticks_usec()
	_ventana.append((ahora - _ult) / 1000.0)
	_ult = ahora
	var t := Time.get_ticks_msec() / 1000.0 - _t_ini
	if ruta == "barrio":
		_mover(mundo.jugador, delta, t)
	if t >= _prox:
		_prox += 5.0
		var s := 0.0
		for x in _ventana:
			s += x
		var conteo := {}
		for n in root.find_children("*", "", true, false):
			var c := n.get_class()
			conteo[c] = conteo.get(c, 0) + 1
		var crecen := []
		for c in conteo:
			var d: int = conteo[c] - _conteo_ant.get(c, 0)
			if d != 0 and not _conteo_ant.is_empty():
				crecen.append("%s%+d" % [c, d])
		_conteo_ant = conteo
		print("DERIVA t=%3d  ms=%6.2f  nodos=%d  objetos=%d  llamadas=%d  prim=%d  mem=%dMB  vram=%dMB  %s" % [
			int(t), s / maxf(_ventana.size(), 1), Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
			Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
			Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576,
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576, " ".join(crecen)])
		_ventana.clear()
	if t > float(OS.get_environment("DURA") if OS.get_environment("DURA") != "" else "180"):
		quit()
	return false
