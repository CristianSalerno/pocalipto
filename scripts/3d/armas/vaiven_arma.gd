## EL CUERPO DETRÁS DEL ARMA en primera persona (interruptor "armas_vivas", lo usa manejo_arma.gd): los pasos, la
## respiración, el atraso al girar la vista, el ladeo de costado, la frenada y la caída. El arma se mueve como algo
## que llevan dos brazos, no pegada a la cámara: los codos van por su lado y a destiempo.
## Los pasos salen de jugador.fase_paso, la misma cuenta que hace sonar las pisadas (cada PI, un pie en el suelo).
## Los muelles van a pasos cortos y fijos: se mueve igual a 30 que a 144 fotogramas.
extends RefCounted

const PASO := 1.0 / 240.0

# lo que se lee (posiciones en metros y giros en grados, vistos desde la cámara)
var pos := Vector3.ZERO
var giro := Vector3.ZERO
var codo_d := Vector3.ZERO
var codo_i := Vector3.ZERO
var dedos := 0.0             # 0..1: los dedos se aflojan y vuelven a agarrar (de vez en cuando, quieto)

var _anda := 0.0
var _corre := 0.0
var _agacha := 0.0
var _cansa := 0.0
var _lado := 0.0
var _aire := 0.0             # por dónde va la respiración (radianes)
var _tiempo := 0.0
var _toca_dedos := 5.0
var _azar := RandomNumberGenerator.new()
var _vista := Vector2.ZERO    # cuánto va el arma por detrás de la mirada (radianes): x = arriba, y = al costado
var _vista_v := Vector2.ZERO
var _tiron := Vector3.ZERO    # arrancar, frenar, saltar y caer (metros)
var _tiron_v := Vector3.ZERO
var _mirada := Vector2.ZERO
var _vel := Vector3.ZERO
var _fisico := -1
var _fase_a := 0.0
var _fase_b := 0.0
var _listo := false


## Olvida lo anterior (acaba de aparecer el arma): sin tirones.
func empezar() -> void:
	_listo = false
	_vista = Vector2.ZERO
	_vista_v = Vector2.ZERO
	_tiron = Vector3.ZERO
	_tiron_v = Vector3.ZERO


## La cuenta de los pasos avanza con la física (60 veces por segundo): aquí se reparte entre los fotogramas.
func _fase(j: Node3D) -> float:
	var ahora: float = j.fase_paso
	var cuadro := Engine.get_physics_frames()
	if _fisico < 0 or absf(ahora - _fase_b) > 2.0:
		_fase_a = ahora
		_fase_b = ahora
	elif cuadro != _fisico:
		_fase_a = ahora - (ahora - _fase_b) / float(cuadro - _fisico)
		_fase_b = ahora
	_fisico = cuadro
	return lerpf(_fase_a, _fase_b, Engine.get_physics_interpolation_fraction())


## Cada paso sale un poco distinto del anterior.
static func _cada_paso(fase: float) -> float:
	var n := floorf(fase / PI)
	var f := fase / PI - n
	var a := fposmod(sin(n * 12.9898) * 43758.5453, 1.0)
	var b := fposmod(sin((n + 1.0) * 12.9898) * 43758.5453, 1.0)
	return 0.82 + 0.36 * lerpf(a, b, f * f * (3.0 - 2.0 * f))


static func _tope(x: float, maximo: float) -> float:
	return maximo * tanh(x / maximo)


## peso: 0 la pistola .. 1 el fusil largo. mira: 0..1. energia: 0..1.
func avanzar(delta: float, j: Node3D, vertical: float, energia: float, peso: float, mira: float) -> void:
	var fase := _fase(j)
	var m: float = j.mirando
	var v: Vector3 = (j.velocity as Vector3).rotated(Vector3.UP, -m)   # vista desde los ojos: X derecha, -Z delante
	if not _listo:
		_listo = true
		_mirada = Vector2(vertical, m)
		_vel = v
	var gira := Vector2(vertical - _mirada.x, wrapf(m - _mirada.y, -PI, PI))
	_mirada = Vector2(vertical, m)
	# lo que cambia por girar la cabeza no es acelerar
	var antes := _vel.rotated(Vector3.UP, -gira.y)
	var salto := v - antes
	_vel = v
	if gira.length() > 1.2 or salto.length() > 12.0:   # lo cambiaron de sitio: no es un movimiento
		gira = Vector2.ZERO
		salto = Vector3.ZERO

	# --- muelles
	var w := lerpf(17.0, 11.0, peso)
	var z := 0.55
	var pasos := maxi(1, ceili(minf(delta, 0.1) / PASO))
	var h := minf(delta, 0.1) / pasos
	gira /= pasos
	salto *= 0.26 / pasos
	for i in pasos:
		_vista -= gira
		_vista_v += (-w * w * _vista - 2.0 * z * w * _vista_v) * h
		_vista += _vista_v * h
		_tiron_v += (-w * w * _tiron - 2.0 * z * w * _tiron_v) * h - salto
		_tiron += _tiron_v * h

	# --- cuánto se mueve
	var rapidez := Vector2(v.x, v.z).length()
	var normal: float = j.vel_andar() if j.has_method("vel_andar") else 2.4
	var k := 1.0 - exp(-7.0 * delta)
	_anda = lerpf(_anda, clampf(rapidez / normal, 0.0, 1.15), k)
	_corre = lerpf(_corre, 1.0 if j.modo == "correr" else 0.0, k)
	_agacha = lerpf(_agacha, 1.0 if j.modo == "agachado" else 0.0, k)
	_lado = lerpf(_lado, clampf(v.x / normal, -1.3, 1.3), k)
	_cansa = lerpf(_cansa, clampf(1.0 - energia, 0.0, 1.0), 1.0 - exp(-1.5 * delta))
	_tiempo += delta
	_aire = fposmod(_aire + delta * lerpf(1.45, 3.6, _cansa), TAU)

	# --- los pasos: un ocho. Al pisar, abajo; el peso va hacia el pie apoyado (0 = izquierdo, PI = derecho)
	var amp := _anda * lerpf(1.35, 1.9, _corre) * lerpf(1.0, 0.55, _agacha) * _cada_paso(fase)
	var cojea := 1.0 + 0.14 * cos(fase - 0.6)          # una pierna empuja más que la otra
	var s := sin(fase - 0.25)
	var c := cos(2.0 * fase - 0.5)
	var paso_pos := Vector3(-s * 0.018, -c * 0.0125 * cojea, sin(2.0 * fase - 1.1) * 0.008) * amp
	var paso_giro := Vector3(-cos(2.0 * fase - 1.2) * 1.1 * cojea, sin(fase - 0.75) * 1.8, sin(fase - 0.95) * 2.2) * amp
	paso_pos *= lerpf(0.85, 1.15, peso)
	# los hombros acompañan al revés que las piernas; los codos llegan tarde y cada uno a lo suyo
	var hd := sin(fase + 0.55)
	var hi := sin(fase + 0.55 + PI * 0.86)
	codo_d = Vector3(0.055 * hd, 0.055 * cos(2.0 * fase - 1.5) + 0.026 * hd, 0.055 * hd) * amp
	codo_i = Vector3(-0.055 * hi, 0.050 * cos(2.0 * fase - 1.9) + 0.030 * hi, 0.055 * hi) * amp

	# --- quieto: respira y el arma nunca está clavada del todo
	var calma := 1.0 - 0.7 * minf(_anda, 1.0)
	var hondo := calma * lerpf(1.0, 3.2, _cansa) * lerpf(1.0, 0.8, _agacha)
	var pecho := sin(_aire) + 0.22 * sin(2.0 * _aire + 0.6)
	var aire_pos := Vector3(0.0, pecho * 0.0026, pecho * 0.0008) * hondo
	var aire_giro := Vector3(sin(_aire - 0.7) * 0.32 * hondo,
			(sin(_tiempo * 0.53) + 0.6 * sin(_tiempo * 0.87 + 1.3)) * 0.30 * calma,
			(sin(_tiempo * 0.41 + 2.0) + 0.5 * sin(_tiempo * 0.71)) * 0.34 * calma)
	codo_d += Vector3(0.010, 0.012, 0.0) * sin(_aire - 0.5) * hondo
	codo_i += Vector3(-0.010, 0.012, 0.0) * sin(_aire - 0.7) * hondo
	_toca_dedos -= delta * calma
	if _toca_dedos < 0.0:
		dedos = sin(PI * clampf(-_toca_dedos / 0.55, 0.0, 1.0))
		if _toca_dedos < -0.55:
			_toca_dedos = _azar.randf_range(5.0, 11.0)
			dedos = 0.0
	aire_giro += Vector3(0.5, 0.3, -0.9) * dedos

	# --- girar la vista, ladearse, arrancar, frenar y caer
	var g := lerpf(0.42, 0.62, peso)
	var sube := _tope(rad_to_deg(_vista.x) * g, 5.0)
	var cruza := _tope(rad_to_deg(_vista.y) * g, 7.0)
	var t := Vector3(_tope(_tiron.x, 0.035), _tope(_tiron.y, 0.06), _tope(_tiron.z, 0.045)) * lerpf(0.8, 1.1, peso)
	var peso_pos := Vector3(-cruza * 0.0040, sube * 0.0035, 0.0) + t
	var peso_giro := Vector3(sube + t.y * 55.0 - t.z * 40.0, cruza, -cruza * 0.55 - _lado * lerpf(2.4, 3.6, peso) - t.x * 60.0)
	codo_d += Vector3(t.x, t.y * 0.4, t.z) * 0.6
	codo_i += Vector3(t.x, t.y * 0.4, t.z) * 0.6

	pos = paso_pos + aire_pos + peso_pos
	giro = paso_giro + aire_giro + peso_giro
	var queda := lerpf(1.0, 0.45, mira)   # con el ojo en la mira los brazos van apretados
	codo_d *= queda
	codo_i *= queda
