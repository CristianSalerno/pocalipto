extends Node3D
## LAIKA-2 despierta: te sigue, muerde infectados y olfatea el legendario sin abrir más cercano.

const DURA := 720.0
var modulo: Node3D
var mundo: Node3D
var resta := DURA
var _piezas := {}
var _t := 0.0
var _muerde := 0.0
var _olfatea := 8.0
var _busca := 0.0
var _presa: Node3D
var _boca := 0.0


func configurar(el_modulo: Node3D, cuanto: float) -> void:
	modulo = el_modulo
	mundo = modulo.mundo
	resta = cuanto
	var m: Node3D = load("res://assets/legendarios/laika.glb").instantiate()
	add_child(m)
	for n in m.find_children("*", "Node3D", true, false):
		_piezas[String(n.name)] = [n, n.transform]


func _ready() -> void:
	add_to_group("interactuables")


func distancia_uso(p: Vector3) -> float:
	var d := p.distance_to(global_position)
	return INF if d > 1.6 or is_instance_valid(_presa) else d + 0.8  # (lo demás gana: no estorba)


func texto_accion() -> String:
	return "Fold Laika-2 (%d min left)  ·  %s sniff!" % [ceili(resta / 60.0), preload("res://datos/legendarios.gd").tecla_r()]


func usar(_m: Node3D) -> void:
	modulo.dormir_laika(false)


func usar_segundo(_m: Node3D) -> bool:
	_oler()
	return true


func _oler() -> void:
	_olfatea = 60.0
	_ladrar()
	mundo.mostrar_mensaje("Laika-2: " + modulo.pista(global_position), 5.0)


func _ladrar() -> void:
	_boca = 1.0
	mundo.efectos.sonar("arranque_falla", global_position + Vector3.UP * 0.6, 0.8, 2.3)


func _girar(pieza: String, eje: Vector3, a: float) -> void:
	if _piezas.has(pieza):
		var b: Transform3D = _piezas[pieza][1]
		_piezas[pieza][0].transform = Transform3D(b.basis * Basis(eje, a), b.origin)


func _process(delta: float) -> void:
	resta -= delta
	if resta <= 0.0:
		mundo.mostrar_mensaje("Laika-2 needs a new heart.", 3.0)
		modulo.dormir_laika(true)
		return
	_t += delta
	_muerde -= delta
	_busca -= delta
	_olfatea -= delta
	_boca = move_toward(_boca, 0.0, delta * 3.0)
	if _olfatea <= 0.0:
		_oler()
	var j: Node3D = mundo.jugador
	if _busca <= 0.0:
		_busca = 0.4
		_presa = null
		var mejor := 10.0
		for e in get_tree().get_nodes_in_group("enemigos"):
			var de: float = e.global_position.distance_to(j.global_position)
			if de < mejor and not e.muriendo and e.get("cargado_por") == null and absf(e.global_position.y - global_position.y) < 2.5:
				mejor = de
				_presa = e
	var caza: bool = is_instance_valid(_presa) and not _presa.muriendo
	var meta: Vector3 = _presa.global_position if caza else j.global_position
	var falta := Vector3(meta.x - global_position.x, 0, meta.z - global_position.z)
	var d := falta.length()
	if d > 45.0:  # (coche, cohete o escalera: aparece a tu lado)
		global_position = j.global_position + Vector3(1.5, 0, 1.0)
		return
	var paso := 0.0
	if d > (1.1 if caza else 2.5):
		paso = minf(8.5 if caza or d > 7.0 else 4.0, (d - 0.9) * 4.0)
		var p := global_position + falta / d * paso * delta
		p.y = MundoVivo.altura(p + Vector3.UP * 0.5)
		global_position = p
	if d > 0.3:
		rotation.y = lerp_angle(rotation.y, atan2(falta.x, falta.z), minf(1.0, delta * 9.0))
	if caza and d < 1.5 and _muerde <= 0.0:
		_muerde = 0.8
		_ladrar()
		_presa.recibir_golpe(25.0, global_position)
	var a := sin(_t * 15.0) * clampf(paso / 6.0, 0.0, 1.0) * 0.7
	_girar("PataDI", Vector3.RIGHT, a)
	_girar("PataTD", Vector3.RIGHT, a)
	_girar("PataDD", Vector3.RIGHT, -a)
	_girar("PataTI", Vector3.RIGHT, -a)
	_girar("Cola", Vector3.UP, sin(_t * 11.0) * 0.6)
	_girar("Mandibula", Vector3.RIGHT, _boca * 0.5)
