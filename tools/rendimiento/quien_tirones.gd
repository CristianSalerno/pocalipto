extends "res://tools/rendimiento/causa_tirones.gd"
## QUIÉN CAUSA CADA TIRÓN (27/12/2026): como causa_tirones.gd, pero además llama a mano a los
## _process y _physics_process de cada guion para cronometrarlos uno por uno dentro del recorrido.
## Por cada fotograma lento dice los que más tardaron. Los fps de aquí no sirven (el cronómetro
## también cuesta): para medir, usar medir_recorrido.gd.

var _de_dibujo := {}  # número del nodo -> nombre del guion
var _de_fisica := {}
var _gasto := {}  # guion -> ms en este fotograma
var _total := {}
var _por_mirar: Array[Node] = []
var _listo := false
var _detalle := []  # llamadas sueltas de más de 2,5 ms
var _dormidos := {}
var _veces := {}


func _process(delta: float) -> bool:
	var r := super(delta)
	if not preparado:
		return r
	if not _listo:
		_listo = true
		for n in root.find_children("*", "", true, false):
			_por_mirar.append(n)
		node_added.connect(func(n: Node): _por_mirar.append(n))
		physics_frame.connect(_llamar_fisica)
	_gasto.clear()
	_detalle.clear()
	for n in _por_mirar:
		if is_instance_valid(n):
			_adoptar(n)
	_por_mirar.clear()
	_llamar(_de_dibujo, "_process", delta, "")
	return r


func _llamar_fisica() -> void:
	_llamar(_de_fisica, "_physics_process", root.get_physics_process_delta_time(), "F:")


func _adoptar(n: Node) -> void:
	var s: Script = n.get_script()
	if s == null or not n.is_inside_tree():
		return
	var clave := s.resource_path.get_file()
	if n.is_processing() and n.has_method("_process"):
		n.set_process(false)
		_de_dibujo[n.get_instance_id()] = clave
	if n.is_physics_processing() and n.has_method("_physics_process"):
		n.set_physics_process(false)
		_de_fisica[n.get_instance_id()] = clave


func _llamar(cuales: Dictionary, metodo: String, delta: float, prefijo: String) -> void:
	var fisica := metodo == "_physics_process"
	for id in cuales.keys():
		var n := instance_from_id(id) as Node
		var llave := prefijo + str(id)
		if n == null:
			cuales.erase(id)
			_dormidos.erase(llave)
			continue
		# (31/12/2026) Quien se duerme solo (set_physics_process(false)) no se llama más hasta que lo
		# despierten: antes se lo seguía llamando y los autos estacionados parecían carísimos.
		if n.is_physics_processing() if fisica else n.is_processing():
			_dormidos.erase(llave)
		elif _dormidos.has(llave):
			continue
		if not n.is_inside_tree() or not n.can_process():
			continue
		_prender(n, fisica, true)
		var t0 := Time.get_ticks_usec()
		n.call(metodo, delta)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		if not is_instance_valid(n):
			continue
		if not (n.is_physics_processing() if fisica else n.is_processing()):
			_dormidos[llave] = true
		_prender(n, fisica, false)
		var clave: String = prefijo + cuales[id]
		if ms > 2.5:
			_detalle.append("%s[%s] %.1f" % [clave, str(n.get("modelo")) if "modelo" in n else (str(n.get("especie")) if "especie" in n else ""), ms])
		_gasto[clave] = _gasto.get(clave, 0.0) + ms
		_total[clave] = _total.get(clave, 0.0) + ms
		_veces[clave] = _veces.get(clave, 0) + 1


func _prender(n: Node, fisica: bool, si: bool) -> void:
	if fisica:
		n.set_physics_process(si)
	else:
		n.set_process(si)


func _apuntar(ahora: int) -> void:
	super(ahora)
	if (ahora - _a) / 1000.0 >= _lento:
		print("  QUIÉN: " + _primeros(_gasto, 6, 1.0) + " | " + str(_detalle))


func _guardar() -> void:
	super()
	print("QUIÉN MEDIA: " + _primeros(_total, int(OS.get_environment("CUANTOS")) if OS.get_environment("CUANTOS") != "" else 25, float(_n)))
	var suma := 0.0
	for k in _total:
		suma += _total[k]
	print("SUMA DE GUIONES (sin el cronómetro): %.2f ms por fotograma, %d guiones" % [suma / _n, _total.size()])
	# Lo que mueve el motor por su cuenta (animaciones, partículas, relojes, voces...)
	var motor := {}
	for n in root.find_children("*", "", true, false):
		if n.is_processing_internal() or n.is_physics_processing_internal():
			motor[n.get_class()] = motor.get(n.get_class(), 0) + 1
	print("MOTOR: ", motor, " nodos ", Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		" · en process_frame ", process_frame.get_connections().size(), " · en physics_frame ", physics_frame.get_connections().size())


func _primeros(d: Dictionary, cuantos: int, entre: float) -> String:
	var claves := d.keys()
	claves.sort_custom(func(a, b): return d[a] > d[b])
	var r := []
	for c in claves.slice(0, cuantos):
		r.append("%s %.2f (x%.0f)" % [c, d[c] / entre, _veces.get(c, 0) / entre] if entre > 1.0 else "%s %.2f" % [c, d[c]])
	return " · ".join(r)
