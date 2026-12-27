extends RefCounted
## MANOS AL CONDUCIR en primera persona (22/12/2026): el agarre del manubrio de la bici y el volanteo.
##
## Bici: cada mano va sobre su puño, palma hacia abajo y un poco adelante, el pulgar hacia el centro del
## manubrio y los codos abiertos.
##
## Volante: como se volantea de verdad. Cada mano está agarrada a un punto del aro y viaja con él. Cuando
## llega al límite de lo que da el brazo, suelta, se levanta un poco y vuelve a agarrar en la otra punta,
## mientras la otra mano sigue girando (nunca sueltan las dos a la vez). Con el volante quieto, las manos
## vuelven de a una a su lugar.
##
## Los ángulos del aro se miden desde arriba, en grados, hacia el lado de cada mano (0 = arriba, 90 = su costado).

const RADIO_ARO := 0.164
const CASA := 68.0             # dónde descansa cada mano ("diez y diez" un poco más abajo)
const MINIMO := 18.0           # lo más arriba que llega
const MAXIMO := 122.0          # lo más abajo que llega
const TOLERANCIA := 14.0       # si el volante le gana a la mano, resbala un poco sobre el aro
const TIEMPO_SOLTAR := 0.24    # lo que tarda en soltar y volver a agarrar
const LEVANTA := 0.045         # cuánto se separa del aro al soltar (metros)
# Con un arma en la derecha se maneja con la izquierda sola, floja en lo alto del aro
const CASA_UNA := 16.0
const MINIMO_UNA := -72.0      # pasa al otro lado del aro
const MAXIMO_UNA := 112.0
const CODO_UNA := Vector3(-0.4, -0.4, -0.12)      # apoyado en la puerta
const CASA_APARTADA := 104.0   # con el arma hacia la ventanilla, baja la mano para no taparla
const CODO_APARTADO := Vector3(-0.34, -0.72, 0.05)
const CODO_VOLANTE := Vector3(0.3, -0.5, -0.02)   # espacio de la cámara
const CODO_BICI := Vector3(0.36, -0.52, 0.02)

var _manos: Array[Node3D] = []         # [izquierda, derecha]
var _reposo: Array[Transform3D] = []   # cómo estaban para el puñetazo
var _conduciendo := false
var _volante: Node3D
var _giro_antes := 0.0
var _quieto := 0.0
var _radio := RADIO_ARO
var _angulo: Array[float] = [CASA, CASA]
var _desde: Array[float] = [CASA, CASA]
var _hasta: Array[float] = [CASA, CASA]
var _suelta: Array[float] = [1.0, 1.0]  # 0..1 del cambio de lugar (1 = agarrada)
var _una := false              # solo la izquierda
var _aparta := 0.0              # 0..1: la mano baja a un costado
var _tiempo := 0.0             # para el tamborileo de los dedos


func _init(mano_izq: Node3D, mano_der: Node3D) -> void:
	_manos = [mano_izq, mano_der]
	_reposo = [mano_izq.transform, mano_der.transform]


## Deja las manos como estaban para el puñetazo.
func soltar_todo() -> void:
	_volante = null
	if not _conduciendo:
		return
	_conduciendo = false
	for i in 2:
		_manos[i].soltar_muneca()
		_manos[i].transform = _reposo[i]


## manillar: transform global del manubrio. puno: centro del puño derecho en ese espacio.
func bici(manillar: Transform3D, puno: Vector3, camara: Transform3D) -> void:
	_conduciendo = true
	_volante = null
	for i in 2:
		var lado := -1.0 if i == 0 else 1.0
		var pulgar := Vector3(-lado, 0, 0)
		var palma := Vector3(0, -0.85, -0.53).normalized()
		var agarre := Transform3D(Basis(pulgar.cross(palma), pulgar, palma), puno * Vector3(lado, 1, 1))
		_manos[i].poner_pose("volante")
		_manos[i].colocar_agarre(_recto(manillar * agarre), camara * (CODO_BICI * Vector3(lado, 1, 1)), "volante")


## aro: transform global del soporte del volante (sin su giro). giro: rotación actual del volante.
## camara: con una sola mano, los ojos mirando al frente del asiento (así el codo no gira con la cabeza).
## aro: el centro del volante sin girar (Y sale hacia el conductor, -Z es arriba). giro: radianes, izquierda positivo.
func volante(nodo: Node3D, aro: Transform3D, giro: float, radio: float, camara: Transform3D, delta: float, una := false, aparta := false) -> void:
	_radio = radio
	_conduciendo = true
	_tiempo += delta
	if _volante != nodo or _una != una:
		_volante = nodo
		_una = una
		_giro_antes = giro
		_angulo = [CASA_UNA if una else CASA, CASA]
		_suelta = [1.0, 1.0]
	var manos := 1 if una else 2
	var minimo := MINIMO_UNA if una else MINIMO
	var maximo := MAXIMO_UNA if una else MAXIMO
	var casa := (CASA_APARTADA if aparta else CASA_UNA) if una else CASA
	_aparta = move_toward(_aparta, 1.0 if una and aparta else 0.0, delta * 4.0)
	var paso := rad_to_deg(giro - _giro_antes)   # positivo = hacia la izquierda
	_giro_antes = giro
	_quieto = _quieto + delta if absf(paso) < 12.0 * delta else 0.0
	for i in manos:
		var lado := -1.0 if i == 0 else 1.0
		if _suelta[i] < 1.0:
			_suelta[i] = minf(1.0, _suelta[i] + delta / (TIEMPO_SOLTAR * (1.5 if una else 1.0)))
			_angulo[i] = lerpf(_desde[i], _hasta[i], smoothstep(0.0, 1.0, _suelta[i]))
			continue
		_angulo[i] = clampf(_angulo[i] - paso * lado, minimo - TOLERANCIA, maximo + TOLERANCIA)
	for i in manos:
		if _suelta[0] < 1.0 or _suelta[1] < 1.0:
			break
		if _angulo[i] > maximo:
			_mudar(i, minimo + 14.0)
		elif _angulo[i] < minimo:
			_mudar(i, maximo - 14.0)
		elif (_quieto > 0.4 or aparta and _quieto > 0.05) and absf(_angulo[i] - casa) > 22.0:
			_mudar(i, casa)
	for i in manos:
		_colocar_en_aro(i, aro, camara)


func _mudar(i: int, hasta: float) -> void:
	_desde[i] = _angulo[i]
	_hasta[i] = hasta
	_suelta[i] = 0.0


func _colocar_en_aro(i: int, aro: Transform3D, camara: Transform3D) -> void:
	var lado := -1.0 if i == 0 else 1.0
	var a := deg_to_rad(_angulo[i])
	var afuera := Vector3(sin(a) * lado, 0, -cos(a))        # del centro del volante hacia la mano
	var pulgar := Vector3(-cos(a) * lado, 0, -sin(a))       # a lo largo del aro, hacia arriba
	# La palma abraza el aro desde afuera y desde el lado del conductor
	var palma := (-afuera * 0.7 + Vector3.DOWN * 0.72).normalized()
	var aire := sin(_suelta[i] * PI) if _suelta[i] < 1.0 else 0.0
	var donde := afuera * _radio + (Vector3.UP * 0.8 + afuera * 0.6) * LEVANTA * aire
	if _una:   # agarra flojo y de vez en cuando tamborilea con los dedos
		var rato := fposmod(_tiempo, 9.0)
		var toca := maxf(0.0, sin(rato * 11.0)) * 0.3 if rato < 1.7 and _quieto > 0.4 else 0.0
		_manos[i].mezclar("volante", "relajada", clampf(0.3 + toca + aire * 0.6, 0.0, 1.0))
	else:
		_manos[i].poner_pose("relajada" if _suelta[i] < 0.55 else "volante")
	_manos[i].colocar_agarre(_recto(aro * Transform3D(Basis(pulgar.cross(palma), pulgar, palma), donde)),
		camara * (CODO_UNA.lerp(CODO_APARTADO, smoothstep(0.0, 1.0, _aparta)) if _una else CODO_VOLANTE * Vector3(lado, 1, 1)), "volante")


## Sin escala (los vehículos pueden estar un poco estirados): la mano no se deforma.
static func _recto(t: Transform3D) -> Transform3D:
	return Transform3D(t.basis.orthonormalized(), t.origin)
