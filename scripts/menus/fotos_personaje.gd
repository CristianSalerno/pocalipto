extends Node
## Estudio de fotitos del editor: arma el personaje de prueba en otro hilo (para que la pantalla no dé tirones), le saca
## una foto a la parte que toca y la guarda. Pedir dos veces lo mismo no cuesta nada.

signal lista(id: String, foto: Texture2D)

const Receta := preload("res://datos/personajes/receta.gd")
const Encuadre := preload("res://scripts/menus/encuadre_personaje.gd")
const LADO := 160
const MAXIMO := 400

var _vista: SubViewport
var _camara: Camera3D
var _cola := []            # [{id, receta, clave}]
var _hechas := {}          # id -> foto
var _tarea := -1
var _actual := {}
var _armado := {}          # lo que deja listo el hilo: {raiz, rig}
var _espera := 0
var _sin_raiz: Node3D


func _ready() -> void:
	_vista = SubViewport.new()
	_vista.own_world_3d = true
	_vista.transparent_bg = true
	_vista.msaa_3d = Viewport.MSAA_4X
	_vista.size = Vector2i(LADO, LADO)
	_vista.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vista)
	_camara = Camera3D.new()
	_camara.fov = Encuadre.FOV
	_vista.add_child(_camara)
	for l in [[Vector3(-0.5, 0.6, 0), Color(1.0, 0.95, 0.88), 1.35], [Vector3(-0.2, -0.9, 0), Color(0.7, 0.8, 1.0), 0.5], [Vector3(-0.4, PI - 0.6, 0), Color(1.0, 0.6, 0.35), 1.2]]:
		var luz := DirectionalLight3D.new()
		luz.rotation = l[0]
		luz.light_color = l[1]
		luz.light_energy = l[2]
		_vista.add_child(luz)
	var entorno := WorldEnvironment.new()
	entorno.environment = Environment.new()
	entorno.environment.background_mode = Environment.BG_CLEAR_COLOR
	entorno.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	entorno.environment.ambient_light_color = Color(0.8, 0.76, 0.72)
	entorno.environment.ambient_light_energy = 0.55
	entorno.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	entorno.environment.tonemap_white = 1.6
	_vista.add_child(entorno)


## El nombre de una foto: la receta entera (menos el nombre) y qué parte se mira.
static func id_de(receta: Dictionary, clave: String) -> String:
	var r := receta.duplicate()
	r.erase("nombre")
	return "%s|%s" % [clave, JSON.stringify(r, "", true)]


func foto(id: String) -> Texture2D:
	return _hechas.get(id)


## Olvida lo que faltaba (al cambiar de fila lo anterior ya no importa), menos las fotos fijas: los retratos guardados.
func vaciar_cola() -> void:
	_cola = _cola.filter(func(p): return p["fija"])


func pedir(receta: Dictionary, clave: String, fija := false) -> String:
	var id := id_de(receta, clave)
	if not _hechas.has(id) and _actual.get("id", "") != id and not _cola.any(func(p): return p["id"] == id):
		_cola.append({"id": id, "receta": receta.duplicate(), "clave": clave, "fija": fija})
	return id


## Espera a que el hilo suelte lo que está armando: dos a la vez se pisarían las mallas guardadas.
func esperar() -> void:
	if _tarea != -1:
		WorkerThreadPool.wait_for_task_completion(_tarea)
		_tarea = -1
		_posar()


func _armar(receta: Dictionary) -> void:
	var raiz := Node3D.new()
	var rig := PersonajeDetalle.construir(raiz, Receta.para_armar(receta), 1)
	_armado = {"raiz": raiz, "rig": rig}


func _process(_delta: float) -> void:
	if _tarea != -1:
		if WorkerThreadPool.is_task_completed(_tarea):
			esperar()
		return
	if _espera > 0:
		_espera -= 1
		if _espera == 0:
			_guardar()
		return
	if _cola.is_empty():
		return
	_actual = _cola.pop_front()
	_tarea = WorkerThreadPool.add_task(_armar.bind(_actual["receta"]))


func _posar() -> void:
	var rig: Dictionary = _armado["rig"]
	_sin_raiz = _armado["raiz"]
	_vista.add_child(_sin_raiz)
	rig["hombro_izq"].rotation = Vector3(-0.05, 0, -0.10)
	rig["hombro_der"].rotation = Vector3(-0.05, 0, 0.10)
	rig["codo_izq"].rotation.x = 0.16
	rig["codo_der"].rotation.x = 0.16
	var e: Dictionary = Encuadre.de(_actual["clave"], _actual["receta"], rig["personaje"].cuerpo.art)
	if _actual["clave"] == "cuerpo":
		e["alto"] = 1.95
	_sin_raiz.rotation.y = PI + e["giro"]
	var mira: Vector3 = _sin_raiz.transform * (e["punto"] as Vector3)
	_camara.position = mira + Vector3(0, 0.02, Encuadre.distancia(e["alto"]))
	_vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_espera = 3
	_armado = {}


func _guardar() -> void:
	_vista.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var img := _vista.get_texture().get_image()
	var foto_nueva := ImageTexture.create_from_image(img)
	if _hechas.size() > MAXIMO:
		_hechas.clear()
	_hechas[_actual["id"]] = foto_nueva
	_sin_raiz.queue_free()
	var id: String = _actual["id"]
	_actual = {}
	lista.emit(id, foto_nueva)


func _exit_tree() -> void:
	if _tarea != -1:   # el hilo termina siempre antes de cerrar
		WorkerThreadPool.wait_for_task_completion(_tarea)
		_tarea = -1
		if _armado.has("raiz"):
			_armado["raiz"].free()
