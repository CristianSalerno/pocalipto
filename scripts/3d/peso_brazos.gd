extends RefCounted
## PESO DE LOS BRAZOS EN PRIMERA PERSONA (21/12/2026). Lo usa scripts/3d/mundo_3d.gd
## (_mover_brazos_fp). Interruptor "brazos_peso" en el menú de desarrollo (F9); apagado, los
## brazos se mueven como antes.
##
## Lo que hacen los juegos de ahora en primera persona, en suave para no marear:
##   - Balanceo al andar ("view bob"): un ocho pequeño al ritmo de los pasos; al correr, más
##     marcado; quieto, casi nada (solo la respiración).
##   - Atraso al girar ("weapon sway"): al mover el ratón, los brazos se quedan un poco atrás
##     y luego vuelven, con un rebote chiquito (un muelle).
##   - Inercia al arrancar y frenar: al arrancar, los brazos se van un poco hacia ti; al frenar,
##     siguen hacia delante y vuelven. De lado, igual, y se ladean un poquito.
##   - Caídas y agacharse: un pequeño golpe hacia abajo.
## Todo pasa por un muelle con amortiguación: se mueve con peso y vuelve solo a su sitio.

# Muelle: cuanto más FUERZA, más rápido vuelve; AMORTIGUA < 1 deja un rebote pequeño.
const FUERZA := 110.0
const AMORTIGUA := 0.6

# Atraso al girar (por cada radián por segundo que gira la vista)
const GIRO_LADO := 0.035     # los brazos giran hacia atrás (radianes)
const GIRO_LADEO := 0.03     # y se ladean
const GIRO_MOVER := 0.008    # y se desplazan (metros)
const GIRO_MAX := 0.08       # tope (radianes) para que un giro brusco no los saque de la pantalla
const SUBIR_GIRO := 0.03     # lo mismo al mirar arriba / abajo
const SUBIR_MOVER := 0.006

# Inercia al arrancar / frenar (por cada m/s² de aceleración)
const ACEL_MOVER := 0.16
const ACEL_GIRO := 0.12
const ACEL_MAX := 25.0
const LADEO_DE_LADO := 0.012  # al andar de lado, se ladean un poco (por cada m/s)

# Balanceo al andar (metros y radianes, andando a 4 m/s)
const BOB_LADO := 0.011
const BOB_ALTO := 0.013
const BOB_LADEO := 0.012
const BOB_GIRO := 0.008
const BOB_CORRER := 0.9       # al correr, este tanto más

var pos := Vector3.ZERO       # desplazamiento final (lo lee mundo_3d.gd)
var rot := Vector3.ZERO       # giro final

var _muelle_pos := Vector3.ZERO
var _vel_pos := Vector3.ZERO
var _muelle_rot := Vector3.ZERO
var _vel_rot := Vector3.ZERO
var _mirando_antes := 0.0
var _vertical_antes := 0.0
var _vel_antes := Vector3.ZERO
var _altura_antes := 0.0
var _vy_antes := 0.0
var _anda := 0.0
var _corre := 0.0
var _tiempo := 0.0
var _ultimo_cuadro := -10


## Un paso. jugador: el del mundo; vertical: mirada arriba/abajo; altura: altura de los ojos.
func avanzar(delta: float, jugador: Node3D, vertical: float, altura: float) -> void:
	delta = maxf(delta, 0.0001)
	var mirando: float = jugador.mirando
	var delante := Vector3(-sin(mirando), 0, -cos(mirando))
	var derecha := Vector3(-delante.z, 0, delante.x)
	var v: Vector3 = jugador.velocity
	# Velocidad vista desde la cámara: +X derecha, -Z delante
	var v_local := Vector3(v.dot(derecha), 0, -v.dot(delante))
	var cuadro := Engine.get_process_frames()
	if cuadro - _ultimo_cuadro > 2:
		# Se vuelve a la primera persona (o hubo un parón): sin saltos raros
		_mirando_antes = mirando
		_vertical_antes = vertical
		_vel_antes = v_local
		_altura_antes = altura
		_vy_antes = 0.0
	_ultimo_cuadro = cuadro
	_tiempo += delta

	# Girar la vista: los brazos se atrasan
	var giro := clampf(wrapf(mirando - _mirando_antes, -PI, PI) / delta, -8.0, 8.0)
	var subir := clampf((vertical - _vertical_antes) / delta, -8.0, 8.0)
	_mirando_antes = mirando
	_vertical_antes = vertical
	var meta_rot := Vector3(
		clampf(-subir * SUBIR_GIRO, -GIRO_MAX, GIRO_MAX),
		clampf(-giro * GIRO_LADO, -GIRO_MAX, GIRO_MAX),
		clampf(giro * GIRO_LADEO, -GIRO_MAX, GIRO_MAX) - v_local.x * LADEO_DE_LADO)
	var meta_pos := Vector3(
		clampf(giro * GIRO_MOVER, -0.02, 0.02),
		clampf(-subir * SUBIR_MOVER, -0.015, 0.015), 0.0)

	# Arrancar y frenar: empujón contrario a la aceleración
	var acel := (v_local - _vel_antes) / delta
	_vel_antes = v_local
	if acel.length() > ACEL_MAX:
		acel = acel.normalized() * ACEL_MAX
	var vy := (altura - _altura_antes) / delta
	_altura_antes = altura
	var acel_y := clampf((vy - _vy_antes) / delta, -30.0, 30.0)
	_vy_antes = vy
	var empuje_pos := Vector3(-acel.x, -acel_y * 0.3, -acel.z) * ACEL_MOVER
	var empuje_rot := Vector3(acel.z, 0.0, -acel.x * 0.6) * ACEL_GIRO

	# Muelle con amortiguación (semi-implícito: estable aunque baje la imagen)
	var amort := 2.0 * sqrt(FUERZA) * AMORTIGUA
	_vel_pos += ((meta_pos - _muelle_pos) * FUERZA - _vel_pos * amort + empuje_pos) * delta
	_muelle_pos += _vel_pos * delta
	_vel_rot += ((meta_rot - _muelle_rot) * FUERZA - _vel_rot * amort + empuje_rot) * delta
	_muelle_rot += _vel_rot * delta
	_muelle_pos = _muelle_pos.clamp(Vector3(-0.04, -0.04, -0.04), Vector3(0.04, 0.04, 0.04))
	_muelle_rot = _muelle_rot.clamp(Vector3(-0.15, -0.15, -0.15), Vector3(0.15, 0.15, 0.15))

	# Balanceo de los pasos (suavizado para que al parar no se corte de golpe)
	var rapidez := Vector2(v.x, v.z).length()
	var k := 1.0 - exp(-6.0 * delta)
	_anda = lerpf(_anda, clampf(rapidez / 4.0, 0.0, 1.0), k)
	_corre = lerpf(_corre, 1.0 if jugador.modo == "correr" else 0.0, k)
	var amp := _anda * (1.0 + _corre * BOB_CORRER)
	var paso: float = jugador.fase_paso
	var bob_pos := Vector3(sin(paso) * BOB_LADO, -absf(cos(paso)) * BOB_ALTO, 0.0) * amp
	var bob_rot := Vector3(absf(cos(paso)) * BOB_LADEO * 0.5, sin(paso) * BOB_GIRO, sin(paso) * BOB_LADEO) * amp
	# Quieto: solo respirar
	var calma := 1.0 - _anda
	var respira := sin(_tiempo * 1.6)
	bob_pos.y += respira * 0.003 * calma
	bob_rot.x += respira * 0.004 * calma

	pos = _muelle_pos + bob_pos
	rot = _muelle_rot + bob_rot


## El movimiento entero, o una parte (cuanto = 0..1), para colgar los brazos de la cámara.
func transformada(cuanto := 1.0) -> Transform3D:
	return Transform3D(Basis.from_euler(rot * cuanto), pos * cuanto)
