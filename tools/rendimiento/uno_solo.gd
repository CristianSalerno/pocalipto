extends "res://tools/rendimiento/medir_recorrido.gd"
## UNO SOLO: ¿cuánto cuesta DE VERDAD cada tipo de nodo? (29/12/2026)
## Al revés que perfil.gd: para todo el mundo y prende un solo tipo por vez. Como el resto está
## quieto, el fotograma es corto y el ruido también: en un minuto se miden todos.
## Incluye lo que el motor hace después por culpa de ese guion (mover hijos, redibujar textos...),
## que costo_guiones.gd no ve.
##
## Uso:  LENTO=1 CALIDAD=muy_baja tools/rendimiento/godot_quieto.sh --disable-vsync --path . \
##         -s res://tools/rendimiento/uno_solo.gd -- barrio noche salida.json
## Variables: CUADROS=16 (fotogramas por medida) · LENTO=1 (como PC lenta)

var _fase := 0
var _t0 := 0
var _ultimo := 0
var _grupos := {}  # clave -> [[nodo, proceso, fisica, proceso interno, fisica interna], ...]
var _claves: Array = []
var _i := -1
var _acum: Array[float] = []
var _espera := 0
var _n := 16
var _res: Array = []
var _todo_ms := 0.0


func _process(_d: float) -> bool:
	mundo = current_scene
	if mundo == null or mundo.get("jugador") == null:
		return false
	if mundo.has_method("precalentando") and mundo.precalentando():
		return false
	var ahora := Time.get_ticks_usec()
	var ms := (ahora - _ultimo) / 1000.0
	_ultimo = ahora
	match _fase:
		0:
			if OS.get_environment("CUADROS") != "":
				_n = int(OS.get_environment("CUADROS"))
			var campo := ruta == "campo"
			_preparar()
			if campo:
				_poner(mundo.jugador, mundo.jugador.global_position + Vector3(200, 0, 0))
			_t0 = Time.get_ticks_msec()
			_fase = 1
		1:
			if Time.get_ticks_msec() - _t0 > 9000:
				_acum.append(ms)
				if _acum.size() >= _n * 2:
					_todo_ms = _mediana(_acum)
					_juntar()
					_fase = 2
					_siguiente()
		2:
			if _espera > 0:
				_espera -= 1
			else:
				_acum.append(ms)
				if _acum.size() >= _n:
					_res.append([_mediana(_acum), _claves[_i], _grupos[_claves[_i]].size()])
					_poner_grupo(_claves[_i], false)
					_siguiente()
	return false


func _juntar() -> void:
	_grupos["(nada)"] = []
	for n in root.find_children("*", "", true, false):
		var e := [n, n.is_processing(), n.is_physics_processing(), n.is_processing_internal(), n.is_physics_processing_internal()]
		if not (e[1] or e[2] or e[3] or e[4]):
			continue
		var s: Script = n.get_script()
		var nombre: String = s.resource_path.trim_prefix("res://scripts/") if s and s.resource_path != "" else n.get_class()
		for f in [[1, ""], [2, " [fisica]"], [3, " [motor]"], [4, " [motor fisica]"]]:
			if e[f[0]]:
				var c: String = nombre + f[1]
				if not _grupos.has(c):
					_grupos[c] = []
				_grupos[c].append([n, f[0]])
	_claves = _grupos.keys()
	for c in _claves:
		_poner_grupo(c, false)
	_claves.append("(nada)")
	_claves.append_array(_claves.duplicate())  # dos vueltas: vale la menor (la otra pudo pillar un ruido)


func _poner_grupo(c: String, si: bool) -> void:
	for e in _grupos[c]:
		if not is_instance_valid(e[0]):
			continue
		match e[1]:
			1: e[0].set_process(si)
			2: e[0].set_physics_process(si)
			3: e[0].set_process_internal(si)
			4: e[0].set_physics_process_internal(si)


func _siguiente() -> void:
	_i += 1
	_acum.clear()
	_espera = 6
	if _i >= _claves.size():
		_fin()
		return
	_poner_grupo(_claves[_i], true)


func _mediana(a: Array[float]) -> float:
	var b := a.duplicate()
	b.sort()
	return b[b.size() / 2]


func _fin() -> void:
	_fase = 3
	var bases: Array[float] = []
	for r in _res:
		if r[1] == "(nada)":
			bases.append(r[0])
	var base := _mediana(bases)
	var menor := {}
	for r in _res:
		if not menor.has(r[1]) or r[0] < menor[r[1]][0]:
			menor[r[1]] = r
	_res = menor.values()
	_res.sort_custom(func(a, b): return a[0] > b[0])
	print("SOLO con todo %.1f ms · sin nada %.1f ms (medidas: %s)" % [_todo_ms, base, bases])
	var suma := 0.0
	for r in _res:
		suma += maxf(r[0] - base, 0.0)
		if r[0] - base > 0.15:
			print("SOLO %6.2f ms  %s x%d" % [r[0] - base, r[1], r[2]])
	print("SOLO suma %.1f ms en %d tipos" % [suma, _res.size()])
	quit()
