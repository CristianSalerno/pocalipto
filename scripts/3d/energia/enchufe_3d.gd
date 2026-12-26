extends Node3D
## Enchufe de pared (grupo "enchufes"). E enchufa o desenchufa la bici o el vehículo eléctrico más
## cercano, con un cable que se ve. El celular se carga solo con estar al lado.

const Piezas = preload("res://scripts/3d/energia/piezas_energia.gd")
const ALCANCE := 5.5  # metros hasta el centro del vehículo
const SE_SUELTA := 7.0
const POR_SEGUNDO := 0.8  # % de carga por segundo
const COSTE := 0.2  # batería de la casa por cada 1 % cargado
const TRAMOS := 8

var gestor: Node
var clave := ""
var instalacion: Node  # casa_energia.gd (null = enchufe muerto)
var vehiculo: Node3D  # lo enchufado
var _buscar := []  # [nombre, posición, energía] de algo que hay que volver a enchufar (partida, online)
var _intentos := 0
var _cable: Array[MeshInstance3D] = []
var _punta := Vector3.INF


func preparar(modelo: String) -> void:
	add_to_group("enchufes")
	add_to_group("interactuables")
	Piezas.poner(self, modelo)


func con_corriente() -> bool:
	return instalacion != null and instalacion.con_corriente()


func texto_accion() -> String:
	if is_instance_valid(vehiculo):
		return "unplug"
	return "plug in" if con_corriente() else "outlet (no power)"


func pistas_accion() -> Array:
	var detalle := "no power"
	if con_corriente():
		detalle = "house battery %d%%" % roundi(instalacion.bateria)
	if is_instance_valid(vehiculo):
		return [{"accion": "interactuar", "texto": "Unplug", "detalle": "%d%% · %s" % [_porcentaje(), detalle]}]
	return [{"accion": "interactuar", "texto": "Plug in", "detalle": detalle}]


func usar(_principal: Node) -> void:
	var mundo: Node = gestor.mundo
	if is_instance_valid(vehiculo):
		_soltar()
		mundo.mostrar_mensaje("Unplugged", 1.5)
		gestor.cambiado(self)
		return
	if not con_corriente():
		mundo.mostrar_mensaje("Dead outlet. No power here right now.", 2.0)
		return
	var v: Node3D = gestor.vehiculo_cerca(global_position, ALCANCE, "electrica", true)
	if v == null:
		mundo.mostrar_mensaje("Nothing electric close enough. Your phone charges just by standing here.", 3.0)
		return
	_enchufar(v)
	mundo.mostrar_mensaje("Plugged in: %d%%" % _porcentaje(), 2.0)
	gestor.cambiado(self)


func _porcentaje() -> int:
	return roundi(100.0 * vehiculo.energia / maxf(vehiculo.energia_max, 0.01))


func _enchufar(v: Node3D) -> void:
	vehiculo = v
	_buscar = []
	if gestor.mundo.efectos:
		gestor.mundo.efectos.sonar("luz_clic", global_position, 0.7, 1.1)
	_poner_cable()


func _soltar() -> void:
	vehiculo = null
	_buscar = []
	for t in _cable:
		t.visible = false


## Cada segundo, desde el gestor. Solo quien manda (el anfitrión) mete la carga.
func pasar(segundos: float, manda: bool) -> void:
	if not _buscar.is_empty():
		_intentos += 1
		var v: Node3D = gestor.vehiculo_llamado(_buscar[0], _buscar[1], global_position)
		if v:
			v.energia = _buscar[2]
			_enchufar(v)
		elif _intentos > 6:
			_buscar = []
	if vehiculo == null:
		return
	if not is_instance_valid(vehiculo) or vehiculo.is_queued_for_deletion():
		_soltar()
		return
	if vehiculo.global_position.distance_to(global_position) > SE_SUELTA:
		_soltar()
		if manda:
			gestor.cambiado(self)
		return
	_poner_cable()
	# (las bicis también las carga el anfitrión, que cuenta la batería; sin "bicis_online", cada máquina la suya)
	if (manda or (vehiculo.is_in_group("bicis") and not Red.extra.bicis.hay())) and con_corriente():
		var entra: float = vehiculo.cargar_energia(vehiculo.energia_max * POR_SEGUNDO / 100.0 * segundos)
		instalacion.gastar(entra / maxf(vehiculo.energia_max, 0.01) * 100.0 * COSTE)


## Cable colgando hasta el "tanque" del vehículo (su toma) o su centro.
func _poner_cable() -> void:
	var toma := vehiculo.find_child("tanque*", true, false) as Node3D
	var fin: Vector3 = toma.global_position if toma else vehiculo.global_position + Vector3(0, 0.6, 0)
	if fin.distance_to(_punta) < 0.02 and not _cable.is_empty() and _cable[0].visible:
		return
	_punta = fin
	if _cable.is_empty():
		for i in TRAMOS:
			var t := MeshInstance3D.new()
			t.mesh = gestor.malla_cable
			t.material_override = gestor.mat_cable
			t.top_level = true
			add_child(t)
			_cable.append(t)
	var inicio := global_position + global_basis.z * 0.06
	var suelo := minf(vehiculo.global_position.y, global_position.y - 0.4) + 0.03
	var anterior := inicio
	for i in TRAMOS:
		var k := float(i + 1) / TRAMOS
		var p := inicio.lerp(fin, k)
		p.y = maxf(suelo, p.y - sin(k * PI) * 0.8)
		var eje := p - anterior
		var largo := maxf(eje.length(), 0.001)
		var giro := Quaternion(Vector3.UP, eje / largo) if absf(eje.y / largo) < 0.999 else Quaternion.IDENTITY
		_cable[i].global_transform = Transform3D(Basis(giro) * Basis.from_scale(Vector3(1, largo * 1.04, 1)), (p + anterior) / 2.0)
		_cable[i].visible = true
		anterior = p


func estado() -> Variant:
	if not is_instance_valid(vehiculo):
		return []
	return [String(vehiculo.name), vehiculo.global_position, vehiculo.energia]


func poner_estado(v: Variant, _de_golpe := false) -> void:
	if (v as Array).is_empty():
		_soltar()
	elif is_instance_valid(vehiculo) and String(vehiculo.name) == v[0]:
		vehiculo.energia = v[2]
	else:
		_soltar()
		_buscar = v
		_intentos = 0
