extends "res://tools/rendimiento/medir_recorrido.gd"
## CAUSA DE CADA TIRÓN (27/12/2026): el mismo recorrido que medir_recorrido.gd, pero por cada
## fotograma lento dice en qué se fue el tiempo:
##   guiones (los _process y lo encargado a Reparto) · dibujo (preparar y mandar la imagen) ·
##   física (y cuántos pasos) · otros (esperar a la pantalla, entrada)
##   comb = sombreadores compilados en ese fotograma [malla, superficie, dibujo, especialización]
##   nuevos = qué nodos aparecieron · sube = KB nuevos en la placa y recursos nuevos, en este fotograma y el anterior
## Uso: igual que medir_recorrido.gd. LENTO=18 (ms desde los que avisa).
## Con POCALIPTO_REPARTO_LENTO=1 salen también los encargos lentos, justo antes de su fotograma.

const COMPILAR := [Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE,
	Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]

var _lento := 18.0
var _enganchado := false
var _a := 0  # empieza _process
var _antes_dibujo := 0
var _tras_dibujo := 0
var _fis0 := 0  # primer paso de física de este fotograma
var _pasos := 0
var _comb := [0, 0, 0, 0]
var _nuevos := {}
const MEMORIA := [Performance.RENDER_TEXTURE_MEM_USED, Performance.RENDER_BUFFER_MEM_USED, Performance.OBJECT_RESOURCE_COUNT,
	Performance.RENDER_TOTAL_OBJECTS_IN_FRAME]
var _mem := [0, 0, 0, 0]
var _sube := [0, 0, 0, 0]
var _sumas := {"guiones": 0.0, "dibujo": 0.0, "fisica": 0.0, "otros": 0.0}
var _n := 0


func _enganchar() -> void:
	_enganchado = true
	if OS.get_environment("LENTO") != "":
		_lento = float(OS.get_environment("LENTO"))
	RenderingServer.frame_pre_draw.connect(func(): _antes_dibujo = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func(): _tras_dibujo = Time.get_ticks_usec())
	physics_frame.connect(func():
		if _pasos == 0:
			_fis0 = Time.get_ticks_usec()
		_pasos += 1)
	node_added.connect(func(n: Node):
		var s: Script = n.get_script()
		var clave: String = s.resource_path.get_file() if s and s.resource_path != "" else n.get_class()
		_nuevos[clave] = _nuevos.get(clave, 0) + 1)


func _process(delta: float) -> bool:
	if not _enganchado:
		_enganchar()
	var ahora := Time.get_ticks_usec()
	if _a > 0 and preparado and not _terminando and Time.get_ticks_msec() / 1000.0 - t_inicio > CALENTAR:
		_apuntar(ahora)
	for i in 4:
		_comb[i] = int(Performance.get_monitor(COMPILAR[i]))
	_nuevos.clear()
	_pasos = 0
	_a = Time.get_ticks_usec()
	return super(delta)


func _apuntar(ahora: int) -> void:
	var total := (ahora - _a) / 1000.0
	var g := (_antes_dibujo - _a) / 1000.0
	var d := (_tras_dibujo - _antes_dibujo) / 1000.0
	var f := (ahora - _fis0) / 1000.0 if _pasos > 0 else 0.0
	var o := total - g - d - f
	_sumas.guiones += g
	_sumas.dibujo += d
	_sumas.fisica += f
	_sumas.otros += o
	_n += 1
	var antes := _sube.duplicate()
	for i in 4:
		var m := int(Performance.get_monitor(MEMORIA[i]))
		_sube[i] = (m - _mem[i]) / (1024 if i < 2 else 1)
		_mem[i] = m
	if total < _lento:
		return
	var comb := []
	for i in 4:
		comb.append(int(Performance.get_monitor(COMPILAR[i])) - _comb[i])
	print("LENTO t=%.2f %.1f ms: guiones %.1f · dibujo %.1f · física %.1f (%d) · otros %.1f · comb %s · sube %s antes %s · nuevos %s" % [
		Time.get_ticks_msec() / 1000.0 - t_inicio - CALENTAR, total, g, d, f, _pasos, o, comb, _sube, antes, _nuevos])


func _guardar() -> void:
	super()
	print("MEDIA por fotograma: guiones %.2f · dibujo %.2f · física %.2f · otros %.2f (%d fotogramas)" % [
		_sumas.guiones / _n, _sumas.dibujo / _n, _sumas.fisica / _n, _sumas.otros / _n, _n])
