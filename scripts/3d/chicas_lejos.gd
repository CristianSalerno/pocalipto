extends Node
## COSAS CHICAS DE LEJOS (29/12/2026, interruptor "flojo_chicas"; PLAN_RENDIMIENTO.md, sección 10).
## Solo en calidad Very low: lo que de lejos ocupa un par de píxeles (tiradores, botellas, tornillos,
## macetas) deja de dibujarse a partir de unos metros, según su tamaño. Cada pieza suelta que no se
## dibuja es una orden menos para el procesador, que en una PC vieja es quien no llega.
## Las piezas de personas, animales e infectados no se tocan, salvo las diminutas.

const CADA := 0.25
const POR_VEZ := 150  # piezas nuevas que se miran en cada repaso (que no dé un tirón)
const TRAMOS := [[0.15, 12.0], [0.4, 20.0], [0.9, 32.0], [1.6, 48.0]]  # [mide menos de, se ve hasta]

var _todas: Array = []  # [pieza, hasta dónde se veía antes, hasta dónde se ve ahora]
var _nuevas: Array = []
var _espera := 0.0
var _puestas := false


func _ready() -> void:
	name = "ChicasLejos"


func _al_entrar(nodo: Node) -> void:
	if nodo is MeshInstance3D:
		_nuevas.append(nodo)


func _process(delta: float) -> void:
	_espera -= delta
	if _espera > 0.0:
		return
	_espera = CADA
	repasar(Ajustes.con_flojo("flojo_chicas"), POR_VEZ)


func repasar(si: bool, cuantas: int) -> void:
	if si != _puestas:
		_puestas = si
		if si:  # (solo se vigila lo que entra al mundo mientras hace falta)
			_nuevas = get_parent().find_children("*", "MeshInstance3D", true, false)
			get_tree().node_added.connect(_al_entrar)
		else:
			_nuevas.clear()
			get_tree().node_added.disconnect(_al_entrar)
		for i in range(_todas.size() - 1, -1, -1):
			var t: Array = _todas[i]
			if is_instance_valid(t[0]):
				t[0].visibility_range_end = t[2] if si else t[1]
			else:
				_todas.remove_at(i)
	if not si:
		return
	for n in mini(cuantas, _nuevas.size()):
		var pieza = _nuevas.pop_back()
		if is_instance_valid(pieza) and pieza.is_inside_tree() and pieza.mesh != null:
			_mirar(pieza)


func _mirar(m: MeshInstance3D) -> void:
	var medida: float = (m.global_transform.basis.get_scale().abs() * m.get_aabb().size).length()
	var hasta := 0.0
	for tramo in TRAMOS:
		if medida < tramo[0]:
			hasta = tramo[1]
			break
	if hasta == 0.0 or (m.visibility_range_end > 0.0 and m.visibility_range_end <= hasta):
		return
	if medida >= TRAMOS[0][0] and _es_de_alguien(m):
		return
	_todas.append([m, m.visibility_range_end, hasta])
	m.visibility_range_end = hasta


func _es_de_alguien(m: Node) -> bool:
	var n := m.get_parent()
	while n != null and n != get_parent():
		if n is CharacterBody3D or n is Skeleton3D:
			return true
		n = n.get_parent()
	return false
