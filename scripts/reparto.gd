extends Node
## REPARTO: cola de trabajo con presupuesto de tiempo (R-01 del plan de rendimiento).
## Todo lo que se crea o se borra durante la partida (parcelas de campo, sus choques, infectados,
## coches, la horda...) se "encarga" aquí en vez de hacerse de golpe. Cada fotograma se hace
## trabajo hasta gastar PRESUPUESTO_MS y el resto queda para el siguiente fotograma. Así no hay
## un fotograma que tarde 30 ms porque han coincidido muchas cosas (eso es un tirón).
##
## Lo más urgente va primero: cada encargo lleva una prioridad (número más bajo = antes); para
## las cosas del mundo se usa la distancia al jugador, así lo cercano aparece antes.
##
## Es un "autoload" (siempre cargado) llamado Reparto. Con el interruptor de F2
## "Performance · Spread work over frames" apagado, todo se hace al momento, como antes.

const PRESUPUESTO_MS := 2.0  # trabajo como mucho por fotograma (a 120 fps un fotograma son 8 ms)
## Prioridades base (se les suma la distancia al jugador en metros / 1000)
const URGENTE := 0.0  # choques cerca del jugador
const NORMAL := 1.0  # parcelas, gente
const BORRAR := 5.0  # borrar cosas lejanas (no corre prisa)

var _cola: Array = []  # [prioridad, orden, Callable]
var _orden := 0
var _desordenada := false
## Cuánto trabajo quedó en la cola en el último fotograma (para F3 y las mediciones)
var pendientes := 0


func _ready() -> void:
	process_priority = -100  # antes que el resto, así lo que se crea ya está en este fotograma


func activo() -> bool:
	return Ajustes.con_ahorro("reparto")


## Encarga un trabajo. Si el reparto está apagado, se hace ahora mismo.
func encargar(trabajo: Callable, prioridad := NORMAL) -> void:
	if not activo():
		trabajo.call()
		return
	_orden += 1
	_cola.append([prioridad, _orden, trabajo])
	_desordenada = true


## Borra un nodo más tarde, sin prisa (los nodos con muchas piezas tardan en borrarse).
func borrar(nodo: Node) -> void:
	if not is_instance_valid(nodo):
		return
	if not activo():
		nodo.queue_free()
		return
	# Que deje de verse y de chocar ya, aunque se borre unos fotogramas después
	if nodo is Node3D:
		nodo.visible = false
	nodo.process_mode = Node.PROCESS_MODE_DISABLED
	encargar(func():
		if is_instance_valid(nodo):
			nodo.queue_free(), BORRAR)


## Prioridad según lo lejos que está algo del jugador (más cerca = antes).
func por_distancia(base: float, pos: Vector3, jugador: Node3D) -> float:
	if jugador == null:
		return base
	return base + pos.distance_to(jugador.global_position) / 1000.0


## Hace todo lo pendiente ya (por ejemplo al cargar, con la pantalla de "cargando" delante).
func terminar_todo() -> void:
	while not _cola.is_empty():
		_hacer_uno()


## Olvida todo lo pendiente (al salir de la partida).
func vaciar() -> void:
	_cola.clear()


func _process(_delta: float) -> void:
	pendientes = _cola.size()
	if _cola.is_empty():
		return
	var inicio := Time.get_ticks_usec()
	var tope := int(PRESUPUESTO_MS * 1000.0)
	# Siempre al menos un trabajo por fotograma, aunque sea largo, para que la cola avance
	while not _cola.is_empty():
		_hacer_uno()
		if Time.get_ticks_usec() - inicio >= tope:
			break


func _hacer_uno() -> void:
	if _desordenada:
		_cola.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
		_desordenada = false
	var t: Array = _cola.pop_front()
	var trabajo: Callable = t[2]
	if trabajo.is_valid():
		if _avisar_lentos:
			var t0 := Time.get_ticks_usec()
			trabajo.call()
			var ms := (Time.get_ticks_usec() - t0) / 1000.0
			if ms > 4.0:
				var extra = trabajo.get_bound_arguments().back() if not trabajo.get_bound_arguments().is_empty() else ""
				print("REPARTO LENTO %.1f ms: %s %s" % [ms, trabajo.get_method(), str(extra) if typeof(extra) in [TYPE_INT, TYPE_VECTOR2I, TYPE_CALLABLE] else ""])
		else:
			trabajo.call()


## Para medir (POCALIPTO_REPARTO_LENTO=1): avisa en la consola de cada trabajo de más de 4 ms.
var _avisar_lentos := OS.get_environment("POCALIPTO_REPARTO_LENTO") != ""
