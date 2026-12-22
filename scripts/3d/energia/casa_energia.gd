extends Node3D
## Una instalación con corriente propia: batería de casa (0-100) que cargan los paneles solares de
## día y los molinos con el viento. De noche se gasta en la luz; al vaciarse, se apaga todo.
## No tiene _process: la mueve energia_mundo.gd cada segundo.

const POR_SOL := 0.32  # % de batería por minuto de juego a pleno sol
const POR_VIENTO := 0.75  # % por minuto con viento de 1 (lo normal es 0,35)
const GASTO_DIA := 0.03
const GASTO_NOCHE := 0.24  # llena dura unas 7 horas de noche
const MINIMA := 2.0
const LUZ_LEJOS := 50.0

var gestor: Node
var clave := ""
var bateria := 60.0
var con_sol := true
var con_viento := false
var _luces: Array[Node3D] = []  # bombillas y sus luces
var _encendida := false
var _habia := true


## Luz tenue (posición local): una dentro y otra pequeña fuera, encima del enchufe, que es la que
## se ve desde la calle.
func poner_luz(pos: Vector3, alcance := 6.5, fuerza := 1.3) -> void:
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.78, 0.5)
	luz.light_energy = fuerza
	luz.omni_range = alcance
	luz.shadow_enabled = false
	luz.position = pos
	luz.visible = false
	add_child(luz)
	var bombilla := MeshInstance3D.new()
	bombilla.mesh = gestor.malla_bombilla
	bombilla.material_override = gestor.mat_bombilla
	bombilla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bombilla.position = pos
	bombilla.visible = false
	add_child(bombilla)
	_luces.append_array([luz, bombilla])


func con_corriente() -> bool:
	return bateria > MINIMA


## Gasta batería (lo usan los enchufes al cargar cosas).
func gastar(cuanto: float) -> void:
	bateria = maxf(0.0, bateria - cuanto)


## Pasan `minutos` de juego. sol y viento, de 0 a 1.
func pasar(minutos: float, sol: float, viento: float) -> void:
	var entra := (sol * POR_SOL if con_sol else 0.0) + (viento * POR_VIENTO if con_viento else 0.0)
	var sale := lerpf(GASTO_NOCHE, GASTO_DIA, clampf(sol * 3.0, 0.0, 1.0)) if con_corriente() else 0.0
	bateria = clampf(bateria + (entra - sale) * minutos, 0.0, 100.0)


func actualizar_luz(es_noche: bool, jugador: Vector3) -> void:
	var hay := con_corriente()
	var ver := hay and es_noche and global_position.distance_to(jugador) < LUZ_LEJOS
	if _encendida != ver:
		_encendida = ver
		for l in _luces:
			l.visible = ver
	if _habia and not hay and global_position.distance_to(jugador) < 12.0 and gestor.mundo.efectos:
		gestor.mundo.efectos.sonar("luz_clic", global_position, 0.6, 0.8)
	_habia = hay


func estado() -> Variant:
	return bateria


func poner_estado(v: Variant, _de_golpe := false) -> void:
	bateria = v
