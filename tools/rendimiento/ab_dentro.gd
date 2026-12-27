extends "res://tools/rendimiento/perfil.gd"
## A/B DENTRO DE LA MISMA PARTIDA (26/12/2026): prende y apaga cada cosa muchas veces, en tandas
## cortas e intercaladas (con, sin, con, sin...). Como las dos caras viven los mismos segundos, el
## ruido de una computadora cargada les toca por igual; se compara la mediana de todas las tandas.
##
## Uso (ventana invisible, sin foco):
##   tools/capturas_luz/godot_quieto.sh --path . -s res://tools/rendimiento/ab_dentro.gd -- SITIO HORA salida.json
## Variables: QUE=scripts,efectos,mejoras,ahorros,propias · SOLO=texto,texto (solo las que lo contengan)
##   VUELTAS=4 · CUADROS=30 (fotogramas por tanda) · HORDA=1 (con la horda más grande)
##   FOTOS=carpeta (saca una foto con y otra sin cada cosa, del mismo encuadre)

var _vuelta := 0
var _vueltas := 4
var _con: Array[float] = []
var _sin: Array[float] = []
var _suma := {"proceso": 0.0, "fisica": 0.0, "dibujo_cpu": 0.0, "gpu": 0.0, "n": 0}
var _fotos := ""


func _armar_pruebas() -> void:
	if OS.get_environment("VUELTAS") != "":
		_vueltas = int(OS.get_environment("VUELTAS"))
	if OS.get_environment("CUADROS") == "":
		_n_cuadros = 30
	_fotos = OS.get_environment("FOTOS")
	super._armar_pruebas()
	var que := OS.get_environment("QUE")
	var ajustes := root.get_node("Ajustes")
	if "ahorros" in que:
		# Al revés que lo demás: "con" = ahorro puesto, "sin" = ahorro quitado (ahorra negativo = el ahorro sirve)
		for clave in ajustes.ahorro:
			if clave in ["general", "barrio", "precalentar", "personajes", "campo_hilos", "reparto"]:
				continue  # solo cuentan al empezar partida
			var c: String = clave
			_pruebas.append(["ahorro " + c,
				func(): ajustes.ahorro[c] = false; mundo.aplicar_rendimiento(),
				func(): ajustes.ahorro[c] = true; mundo.aplicar_rendimiento()])
		# Todos los recortes de la ronda AR-fps juntos
		var nuevos := ["res_75", "sin_dof", "ssao_noche", "sol_corto", "sombra_filtro"]
		var poner := func(si: bool):
			for c in nuevos:
				ajustes.ahorro[c] = si
			mundo.aplicar_rendimiento()
		_pruebas.append(["ahorro RONDA", func(): poner.call(false), func(): poner.call(true)])
	if "propias" in que:
		_propias()
	var solo := OS.get_environment("SOLO").split(",", false)
	if not solo.is_empty():
		_pruebas = _pruebas.filter(func(p): return Array(solo).any(func(s): return s in p[0]))
	if OS.get_environment("HORDA") != "":
		mundo.noches_con_horda = 99
		mundo.tope_enemigos = 999
		mundo._lanzar_horda()


## Pruebas sueltas de resolución y forma de ampliar
func _propias() -> void:
	var e := [root.scaling_3d_scale, root.scaling_3d_mode, root.msaa_3d]
	var volver := func():
		root.scaling_3d_scale = e[0]
		root.scaling_3d_mode = e[1]
		root.msaa_3d = e[2]
	_pruebas.append(["res mitad", func(): root.scaling_3d_scale = e[0] * 0.5, volver])
	_pruebas.append(["res 75", func(): root.scaling_3d_scale = e[0] * 0.75, volver])
	_pruebas.append(["res sin fsr1", func(): root.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR, volver])
	_pruebas.append(["res metalfx espacial", func(): root.scaling_3d_mode = Viewport.SCALING_3D_MODE_METALFX_SPATIAL, volver])
	for f in [1.0, 0.77, 0.67]:
		var k: float = f
		_pruebas.append(["res metalfx temporal %.2f" % k, func():
			root.msaa_3d = Viewport.MSAA_DISABLED
			root.scaling_3d_mode = Viewport.SCALING_3D_MODE_METALFX_TEMPORAL
			root.scaling_3d_scale = e[0] * k, volver])
	_pruebas.append(["res fsr2 0.67", func():
		root.msaa_3d = Viewport.MSAA_DISABLED
		root.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
		root.scaling_3d_scale = e[0] * 0.67, volver])
	_pruebas.append(["interfaz 2d", func(): _capas(false), func(): _capas(true)])
	_pruebas.append(["sin 3d", func(): root.disable_3d = true, func(): root.disable_3d = false])


var _ocultas: Array = []
func _capas(ver: bool) -> void:
	if ver:
		for c in _ocultas:
			if is_instance_valid(c):
				c.visible = true
		return
	_ocultas.clear()
	for c in root.find_children("*", "CanvasLayer", true, false):
		if c.visible:
			c.visible = false
			_ocultas.append(c)


func _siguiente() -> void:
	_vuelta = 0
	_con.clear()
	_sin.clear()
	super._siguiente()
	_espera = 8


func _medir(ms: float) -> void:
	if _i >= _pruebas.size():
		return
	if _paso == 0:
		_suma["proceso"] += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		_suma["fisica"] += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		_suma["dibujo_cpu"] += RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()) + RenderingServer.get_frame_setup_time_cpu()
		_suma["gpu"] += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
		_suma["n"] += 1
	if _espera > 0:
		_espera -= 1
		return
	var prueba: Array = _pruebas[_i]
	var lista := _con if _paso == 0 else _sin
	lista.append(ms)
	if lista.size() < _n_cuadros * (_vuelta + 1):
		return
	if _fotos != "" and _vuelta == 0:
		root.get_texture().get_image().save_png("%s/%s_%s.png" % [_fotos, prueba[0].validate_filename().replace(" ", "_"), "con" if _paso == 0 else "sin"])
	if _paso == 0:
		_datos_con = _dibujo()
		prueba[1].call()
		_paso = 1
		_espera = 8
		return
	var datos_sin := _dibujo()
	prueba[2].call()
	_paso = 0
	_espera = 8
	_vuelta += 1
	if _vuelta < _vueltas:
		return
	var con := _mediana(_con)
	var sin := _mediana(_sin)
	_resultados.append({"que": prueba[0], "con_ms": snappedf(con, 0.01), "sin_ms": snappedf(sin, 0.01), "ahorra_ms": snappedf(con - sin, 0.01), "dibujo_con": _datos_con, "dibujo_sin": datos_sin})
	print("AB %-42s con %6.2f  sin %6.2f  ahorra %6.2f ms   órdenes %d → %d   triángulos %dk → %dk" % [prueba[0], con, sin, con - sin, _datos_con[0], datos_sin[0], _datos_con[1] / 1000, datos_sin[1] / 1000])
	_siguiente()


var _datos_con := [0, 0]
func _dibujo() -> Array:
	return [int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))]


func _terminar() -> void:
	var n: float = maxf(_suma["n"], 1.0)
	print("AB REPARTO ms: guiones %.2f · física %.2f · dibujo (procesador) %.2f · tarjeta %.2f · luces %d · infectados %d" % [_suma["proceso"] / n, _suma["fisica"] / n, _suma["dibujo_cpu"] / n, _suma["gpu"] / n, root.find_children("*", "Light3D", true, false).filter(func(l): return l.is_visible_in_tree()).size(), get_nodes_in_group("enemigos").size()])
	super._terminar()
