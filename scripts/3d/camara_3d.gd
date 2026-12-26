extends RefCounted
## CÁMARA DE ARRIBA "CON MUELLE" (la vista normal, no la primera persona).
##
## Antes la cámara se pegaba al jugador con una mezcla simple y se quedaba retrasada:
## cuanto más rápido ibas, más veías lo que dejabas atrás. Ahora hace lo que hacen
## los juegos grandes de vista desde arriba:
##   1. Zona muerta: si te mueves un poquito, la cámara no se mueve (no tiembla con cada paso).
##   2. Mirar adelante: se adelanta hacia donde vas (más cuanto más rápido), así ves
##      lo que viene y no lo que dejas atrás.
##   3. Muelle: arranca y frena con suavidad, sin tirones (un "muelle amortiguado").
##   4. Temblor: los golpes, los disparos y el daño la sacuden un momento ("trauma").
##   5. Al correr se aleja un poquito, y el zoom de la rueda entra suave.
##
## Todos los números de abajo se pueden tocar a mano para afinar la sensación.

## Dónde se coloca respecto a lo que mira (arriba y hacia atrás). Igual que antes.
const DESPLAZAMIENTO := Vector3(0, 10.5, 8.5)
## Altura del punto al que mira (a la altura del pecho, no de los pies).
const ALTURA_MIRA := 0.6

## Zona muerta: metros que te puedes mover sin que la cámara te siga.
const ZONA_MUERTA := 0.35
## Tiempo que tarda la cámara en alcanzar su sitio (segundos). Menos = más pegada.
const TIEMPO_SEGUIR := 0.22

## Mirar adelante: segundos "hacia el futuro" que se adelanta la cámara.
## Andando (4,4 m/s) son ~1,5 m; corriendo (7,2 m/s) ~2,5 m.
const TIEMPO_ADELANTO := 0.2
const ADELANTO_MAXIMO := 1.4  # a pie (al rodar no se va lejísimos)
const ADELANTO_MAXIMO_COCHE := 6.0  # en coche o bici: ves más carretera
## Aunque estés parado, la cámara mira un poquito hacia donde mira el personaje.
const ADELANTO_MIRADA := 0.5
## Hacia abajo de la pantalla se ve menos (la cámara está inclinada), así que ahí se adelanta más.
const EXTRA_HACIA_ABAJO := 1.3
## Lo que tarda el adelanto en cambiar (segundos). Más lento que el seguimiento:
## si das media vuelta, la cámara no pega un latigazo.
const TIEMPO_ADELANTO_CAMBIA := 1.8

## Correr aleja un poco la cámara (1,0 = nada).
const ALEJAR_CORRIENDO := 1.07
const TIEMPO_ZOOM := 0.25

## Temblor: el "trauma" va de 0 a 1 y se apaga solo. El temblor es trauma² (los golpes
## pequeños casi no se notan; los grandes sí).
const TRAUMA_BAJA_POR_SEGUNDO := 1.2
const TEMBLOR_METROS := 0.45  # cuánto se desplaza la cámara como máximo
const TEMBLOR_GRADOS := 3.0  # cuánto se ladea como máximo
const TEMBLOR_RAPIDEZ := 22.0  # lo rápido que vibra
## Contexto (fase 3)
const ACERCAR_EN_CASA := 0.8  # dentro de casa, la cámara al 80 % de distancia
const DISTANCIA_COMBATE := 10.0  # metros a los que un infectado que te persigue cuenta
const ALEJAR_COMBATE := 1.2  # como mucho se aleja un 20 % para que entren en pantalla
const PESO_ENEMIGOS := 0.35  # cuánto se desplaza el centro hacia los infectados
const DESPLAZAMIENTO_COMBATE := 2.5  # metros como mucho
const TIEMPO_CONTEXTO := 0.7  # lo que tarda en adaptarse (lento: que no se note el cambio)
const TIEMPO_TRANSICION := 0.45  # el viaje al pulsar V

## Si el jugador aparece de golpe lejos (teletransporte, subir a la bici...), la cámara salta.
const SALTO_TELETRANSPORTE := 6.0

## Interruptores (menú de depuración, F2): para comparar la cámara nueva con la de antes
## y probar cada mejora por separado.
var nueva := true  # false = la cámara de antes (se pega con retraso, sin nada más)
var con_zona_muerta := true
var con_adelanto := true
var con_muelle := true  # false = sigue con la mezcla simple de antes (sin inercia)
var con_temblor := true
var con_alejar := true  # alejar al correr y zoom suave
# Fase 2 (ocultar con estilo, ver corte_camara.gd)
var con_corte := true  # círculo transparente en árboles, arbustos y rocas que tapan
var con_fundido := true  # los tejados se desvanecen en vez de desaparecer de golpe
var con_silueta := true  # silueta de Guido a través de lo que lo tapa
# Fase 3 (contexto)
var con_casa := true  # dentro de una casa se acerca un poco
var con_combate := true  # con infectados cerca se aleja y los encuadra
var con_transicion := true  # al pulsar V viaja de una vista a otra en vez de cortar

var foco := Vector3.ZERO  # el punto que sigue la cámara (con la zona muerta aplicada)
var foco_suave := Vector3.ZERO  # el mismo punto, pasado por el muelle
var _vel_foco := Vector3.ZERO  # velocidad del muelle (la necesita para no dar tirones)
var adelanto := Vector3.ZERO
var _vel_adelanto := Vector3.ZERO
var _antes := Vector3.ZERO  # posición del jugador el fotograma anterior
var _velocidad := Vector3.ZERO  # velocidad medida del jugador (vale también para coche y bici)
var distancia := 1.0
var _vel_distancia := 0.0
var trauma := 0.0
var _ctx_distancia := 1.0  # factor de distancia por el contexto (suavizado)
var _ctx_foco := Vector3.ZERO  # desplazamiento por el contexto (suavizado)
var _quiere_distancia := 1.0
var _quiere_foco := Vector3.ZERO
var _ruido := FastNoiseLite.new()
var _tiempo := 0.0
var _iniciada := false


func _init() -> void:
	_ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_ruido.frequency = 1.0
	_ruido.seed = 7


## Sacude la cámara. 0,1 = toque suave, 0,5 = golpe fuerte, 1 = explosión.
func sacudir(cuanto: float) -> void:
	trauma = clampf(trauma + cuanto, 0.0, 1.0)


## Le dice a la cámara qué pasa alrededor (lo llama el mundo cada fotograma, antes de colocar).
## `enemigos`: posiciones de los infectados que te persiguen o atacan.
func contexto(jugador: Vector3, en_casa: bool, enemigos: Array) -> void:
	_quiere_distancia = 1.0
	_quiere_foco = Vector3.ZERO
	if en_casa and con_casa:
		_quiere_distancia *= ACERCAR_EN_CASA
	if con_combate and not enemigos.is_empty():
		var suma := Vector3.ZERO
		var lejos := 0.0
		var cuantos := 0
		for e in enemigos:
			var hacia: Vector3 = e - jugador
			hacia.y = 0.0
			if hacia.length() > DISTANCIA_COMBATE:
				continue
			suma += hacia
			lejos = maxf(lejos, hacia.length())
			cuantos += 1
		if cuantos > 0:
			_quiere_foco = (suma / cuantos * PESO_ENEMIGOS).limit_length(DESPLAZAMIENTO_COMBATE)
			_quiere_distancia *= lerpf(1.0, ALEJAR_COMBATE, clampf(lejos / DISTANCIA_COMBATE + 0.25 * (cuantos - 1), 0.0, 1.0))


## Pone la cámara directamente en su sitio, sin muelle (al empezar o tras un teletransporte).
func saltar(objetivo: Vector3, mirando: float) -> void:
	foco = objetivo
	adelanto = _mirada(mirando) * ADELANTO_MIRADA if nueva and con_adelanto else Vector3.ZERO
	foco_suave = foco + adelanto
	_vel_foco = Vector3.ZERO
	_vel_adelanto = Vector3.ZERO
	_velocidad = Vector3.ZERO
	_antes = objetivo
	_vel_distancia = 0.0
	_ctx_distancia = _quiere_distancia
	_ctx_foco = _quiere_foco
	_iniciada = true


## Coloca la cámara. `jugador` es la posición del jugador; `mirando`, su ángulo;
## `zoom` lo que pide la rueda; `corriendo` y `en_vehiculo` cambian el encuadre.
## `saltar_ya` = true pone la cámara en su sitio sin muelle.
func colocar(camara: Camera3D, jugador: Vector3, mirando: float, zoom: float,
		corriendo: bool, en_vehiculo: bool, delta: float, saltar_ya := false) -> void:
	if saltar_ya or not _iniciada or jugador.distance_to(_antes) > SALTO_TELETRANSPORTE:
		saltar(jugador, mirando)
		distancia = zoom
		delta = maxf(delta, 0.0001)
	if delta <= 0.0:
		return  # tiempo parado del todo: la cámara se queda donde está (si no, dividiría por cero)
	delta = minf(delta, 0.1)  # tras un tirón del ordenador, que no salga disparada

	# Velocidad real del jugador (filtrada para que no tiemble)
	var medida := (jugador - _antes) / delta
	medida.y = 0.0
	_velocidad = _velocidad.lerp(medida, 1.0 - exp(-12.0 * delta))
	_antes = jugador

	if not nueva:
		# La cámara de antes: se acerca al jugador con una mezcla simple y se queda atrás
		var mezcla := 1.0 - exp(-6.0 * delta)
		foco_suave = foco_suave.lerp(jugador, mezcla)
		foco = jugador
		adelanto = Vector3.ZERO
		_vel_foco = Vector3.ZERO
		distancia = lerpf(distancia, zoom, mezcla)
		_poner(camara)
		return

	# Contexto (casa, combate): cambia despacio
	var k := 1.0 - exp(-delta * 3.0 / TIEMPO_CONTEXTO)
	_ctx_distancia = lerpf(_ctx_distancia, _quiere_distancia, k)
	_ctx_foco = _ctx_foco.lerp(_quiere_foco, k)

	# 1. Zona muerta: el foco solo se mueve cuando te sales del círculo
	var plano := Vector3(jugador.x - foco.x, 0.0, jugador.z - foco.z)
	var zona := ZONA_MUERTA if con_zona_muerta else 0.0
	if plano.length() > zona:
		var sobra := plano - plano.normalized() * zona
		foco.x += sobra.x
		foco.z += sobra.z
	foco.y = jugador.y  # la altura (búnker) se sigue siempre

	# 2. Mirar adelante
	var maximo := ADELANTO_MAXIMO_COCHE if en_vehiculo else ADELANTO_MAXIMO
	var querido := Vector3.ZERO
	if con_adelanto:
		querido = (_velocidad * TIEMPO_ADELANTO).limit_length(maximo)
		if not en_vehiculo:
			querido += _mirada(mirando) * ADELANTO_MIRADA
		if querido.z > 0.0:
			querido.z *= EXTRA_HACIA_ABAJO
	adelanto = _muelle(adelanto, querido, TIEMPO_ADELANTO_CAMBIA, delta, "_vel_adelanto")

	# 3. El muelle que sigue al foco. Un muelle siempre va un poco por detrás de lo que
	# sigue (velocidad × tiempo de seguir); se lo sumamos al objetivo para compensarlo,
	# si no, la cámara se quedaría atrás justo cuando más rápido vas.
	if con_muelle:
		var compensa := (_velocidad * TIEMPO_SEGUIR).limit_length(maximo)
		foco_suave = _muelle(foco_suave, foco + adelanto + compensa + _ctx_foco, TIEMPO_SEGUIR, delta, "_vel_foco")
	else:
		foco_suave = foco_suave.lerp(foco + adelanto + _ctx_foco, 1.0 - exp(-6.0 * delta))
		_vel_foco = Vector3.ZERO

	# 5. Distancia: zoom de la rueda + un poco más lejos corriendo
	if con_alejar:
		var dist_querida := zoom * _ctx_distancia * (ALEJAR_CORRIENDO if corriendo else 1.0)
		var r := _muelle_num(distancia, dist_querida, _vel_distancia, TIEMPO_ZOOM, delta)
		distancia = r.x
		_vel_distancia = r.y
	else:
		distancia = zoom * _ctx_distancia
		_vel_distancia = 0.0

	_poner(camara)

	# 4. Temblor
	aplicar_temblor(camara, delta, true)


func _poner(camara: Camera3D) -> void:
	var mira := foco_suave + Vector3(0, ALTURA_MIRA, 0)
	camara.global_position = mira + DESPLAZAMIENTO * distancia
	camara.look_at(mira, Vector3.UP)


## Sacude la cámara ya colocada según el trauma. `mover` = false solo la ladea
## (en primera persona, moverla marea).
func aplicar_temblor(camara: Camera3D, delta: float, mover: bool) -> void:
	_tiempo += delta
	trauma = maxf(trauma - TRAUMA_BAJA_POR_SEGUNDO * delta, 0.0)
	if trauma <= 0.0 or not (nueva and con_temblor):
		return
	var fuerza := trauma * trauma
	var t := _tiempo * TEMBLOR_RAPIDEZ
	# El ruido suave da valores de -0,5 a 0,5 más o menos: x2 para llegar a -1..1
	var lado := clampf(_ruido.get_noise_2d(t, 0.0) * 2.0, -1.0, 1.0)
	var arriba := clampf(_ruido.get_noise_2d(t, 100.0) * 2.0, -1.0, 1.0)
	var giro := clampf(_ruido.get_noise_2d(t, 200.0) * 2.0, -1.0, 1.0)
	var b := camara.global_basis
	if mover:
		camara.global_position += (b.x * lado + b.y * arriba) * TEMBLOR_METROS * fuerza
	else:
		camara.rotate_object_local(Vector3.RIGHT, deg_to_rad(arriba * TEMBLOR_GRADOS * 0.6 * fuerza))
		camara.rotate_object_local(Vector3.UP, deg_to_rad(lado * TEMBLOR_GRADOS * 0.6 * fuerza))
	camara.rotate_object_local(Vector3.BACK, deg_to_rad(giro * TEMBLOR_GRADOS * fuerza))


func _mirada(mirando: float) -> Vector3:
	return Vector3(-sin(mirando), 0, -cos(mirando))


## Muelle amortiguado (como SmoothDamp de Unity): va de `actual` a `objetivo` en unos
## `tiempo` segundos, acelerando y frenando suave, sin pasarse. Guarda su velocidad
## en la variable llamada `nombre_vel`.
func _muelle(actual: Vector3, objetivo: Vector3, tiempo: float, delta: float, nombre_vel: String) -> Vector3:
	var vel: Vector3 = get(nombre_vel)
	var omega := 2.0 / maxf(tiempo, 0.0001)
	var x := omega * delta
	var e := 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
	var cambio := actual - objetivo
	var temp := (vel + cambio * omega) * delta
	vel = (vel - temp * omega) * e
	var nuevo := objetivo + (cambio + temp) * e
	set(nombre_vel, vel)
	return nuevo


## Lo mismo para un número. Devuelve (valor nuevo, velocidad nueva).
func _muelle_num(actual: float, objetivo: float, vel: float, tiempo: float, delta: float) -> Vector2:
	var omega := 2.0 / maxf(tiempo, 0.0001)
	var x := omega * delta
	var e := 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
	var cambio := actual - objetivo
	var temp := (vel + cambio * omega) * delta
	vel = (vel - temp * omega) * e
	return Vector2(objetivo + (cambio + temp) * e, vel)
