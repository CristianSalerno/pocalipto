extends "res://tools/rendimiento/ab_dentro.gd"
## TRABAJO DEL PROCESADOR, sin esperas (29/12/2026). Como ab_dentro.gd, pero en vez de mirar el reloj
## cuenta cuánto TRABAJÓ el hilo principal del juego (macOS lo apunta por hilo). Así la tarjeta gráfica
## y la pantalla no tapan nada, y las medidas casi no se mueven. Es lo que manda en una PC con procesador flojo.
## Con --fixed-fps 15 el juego cree que va a 15 fps (varios pasos de física por fotograma, como en una
## PC lenta) aunque esta computadora lo calcule rápido.
##
## Uso:  CALIDAD=muy_baja QUE=ahorros SOLO=guiones_justos tools/rendimiento/godot_quieto.sh --disable-vsync --fixed-fps 15 \
##         --path . -s res://tools/rendimiento/trabajo_hilo.gd -- barrio noche salida.json
## Variables: las de ab_dentro.gd (CUADROS=60 fotogramas por tanda, VUELTAS=3)

var _antes := -1.0
var _cuadros_tanda := 0
var _gasto := [0.0, 0.0]


func _armar_pruebas() -> void:
	super._armar_pruebas()
	if OS.get_environment("CUADROS") == "":
		_n_cuadros = 60
	if OS.get_environment("VUELTAS") == "":
		_vueltas = 3


## Milisegundos trabajados por el hilo principal desde que se abrió el juego
func _trabajado() -> float:
	var sale := []
	OS.execute("/bin/ps", ["-M", "-p", str(OS.get_process_id())], sale)
	var ms := 0.0
	for parte in String(sale[0]).split("\n")[1].split(" ", false):
		if parte.count(":") == 1 and parte.contains("."):  # las columnas STIME y UTIME, "1:02.34"
			ms += (parte.get_slice(":", 0).to_float() * 60.0 + parte.get_slice(":", 1).to_float()) * 1000.0
	return ms


func _medir(_ms: float) -> void:
	if _i >= _pruebas.size():
		return
	if _espera > 0:
		_espera -= 1
		return
	if _antes < 0.0:
		_antes = _trabajado()
		_cuadros_tanda = 0
		return
	_cuadros_tanda += 1
	if _cuadros_tanda < _n_cuadros:
		return
	_gasto[_paso] += (_trabajado() - _antes) / _cuadros_tanda
	_antes = -1.0
	_espera = 8
	var prueba: Array = _pruebas[_i]
	if _paso == 0:
		prueba[1].call()
		_paso = 1
		return
	prueba[2].call()
	_paso = 0
	_vuelta += 1
	if _vuelta < _vueltas:
		return
	var con: float = _gasto[0] / _vueltas
	var sin: float = _gasto[1] / _vueltas
	_gasto = [0.0, 0.0]
	_resultados.append({"que": prueba[0], "con_ms": snappedf(con, 0.01), "sin_ms": snappedf(sin, 0.01), "ahorra_ms": snappedf(con - sin, 0.01)})
	print("HILO %-42s con %6.2f  sin %6.2f  ahorra %6.2f ms" % [prueba[0], con, sin, con - sin])
	_siguiente()
