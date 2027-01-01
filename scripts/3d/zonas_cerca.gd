class_name ZonasCerca
extends RefCounted
## ZONAS CERCA (31/12/2026): el terreno pregunta miles de veces por fotograma "¿qué lugar reservado tengo
## cerca?" y recorría los ~140 rectángulos del mapa en cada punto. Esto los reparte una vez en casillas y
## contesta solo los que pueden importar, EN EL MISMO ORDEN (así las cuentas dan exactamente igual).
## Se rehace solo si la lista cambió. Vale desde cualquier hilo.

const CASILLA := 64.0

static var apagadas := false  # (pruebas: recorrer todo, como antes)
var alcance := 50.0
var _casillas := {}  # Vector2i -> Array[Rect2]
var _cuantas := -1
var _candado := Mutex.new()
const NINGUNA: Array[Rect2] = []


func _init(p_alcance: float) -> void:
	alcance = p_alcance


## La lista se cambió entera (no solo creció): a rehacer.
func olvidar() -> void:
	_candado.lock()
	_cuantas = -1
	_candado.unlock()


## Las zonas de "todas" que están a "alcance" metros o menos de (x, z) (puede venir alguna de más, nunca de menos).
func de(todas: Array[Rect2], x: float, z: float) -> Array[Rect2]:
	if apagadas:
		return todas
	var c := Vector2i(floori(x / CASILLA), floori(z / CASILLA))
	_candado.lock()
	if _cuantas != todas.size():
		_repartir(todas)
	var r: Array[Rect2] = _casillas.get(c, NINGUNA)
	_candado.unlock()
	return r


func _repartir(todas: Array[Rect2]) -> void:
	_casillas = {}
	_cuantas = todas.size()
	for r in todas:
		var g := r.grow(alcance + 1.0)
		for j in range(floori(g.position.y / CASILLA), floori(g.end.y / CASILLA) + 1):
			for i in range(floori(g.position.x / CASILLA), floori(g.end.x / CASILLA) + 1):
				var c := Vector2i(i, j)
				if not _casillas.has(c):
					var lista: Array[Rect2] = []
					_casillas[c] = lista
				_casillas[c].append(r)
