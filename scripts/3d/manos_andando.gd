extends RefCounted
## MANOS AL ANDAR (primera persona, 30/12/2026): con las manos vacías, los brazos asoman apenas por abajo
## y se balancean al revés que las piernas, como al andar de verdad. Corriendo suben algo más.
## Quieto, o con algo en la mano (arma, pala, celular, cigarro...), no se ven.
## Interruptor "andar_natural". Lo llama _mover_brazos_fp de mundo_3d.gd.

# Centro de la mano derecha respecto a la cámara, en metros (la izquierda, en espejo)
const ANDAR := Vector3(0.24, -0.40, -0.40)
const CORRER := Vector3(0.22, -0.325, -0.40)
const VAIVEN_ANDAR := Vector3(-0.025, 0.05, -0.085)  # lo que se mueve la mano al ir hacia delante
const VAIVEN_CORRER := Vector3(-0.055, 0.095, -0.12)
const ESCONDIDA := Vector3(0.02, -0.22, 0.10)

var _asoma := [0.0, 0.0]  # izquierda, derecha: 0 escondida, 1 en su sitio
var _corre := 0.0


## La pose de los dedos que toca (se pide una sola por fotograma: si no, empezaría de nuevo cada vez).
func pose(punetazo: bool) -> String:
	return "puno" if punetazo or _corre > 0.5 else "relajada"


## Coloca los brazos libres. vacias: no lleva nada en las manos; punetazo: la derecha está pegando.
func mover(mundo: Node, delta: float, vacias: bool, punetazo: bool) -> void:
	var j: Node = mundo.jugador
	var rapidez := Vector2(j.velocity.x, j.velocity.z).length()
	# (is_on_floor() no sirve: Guido va siempre a la altura del suelo sin apoyarse en la física)
	var en_el_aire: bool = j.tiempo_saltando > 0.0 or j.tiempo_rodando > 0.0 or j._cae_vy != 0.0
	var anda := 0.0 if en_el_aire else clampf(rapidez / 2.2, 0.0, 1.0)
	_corre = move_toward(_corre, 1.0 if j.modo == "correr" and rapidez > 2.8 else 0.0, delta * 3.5)
	var c := smoothstep(0.0, 1.0, _corre)
	var fase: float = j.fase_paso
	for lado in 2:
		var brazo: Node3D = mundo.brazo_izq_fp if lado == 0 else mundo.brazo_der_fp
		var signo := -1.0 if lado == 0 else 1.0
		var pega := lado == 1 and punetazo
		var quiere := anda > 0.15 and vacias and not pega
		_asoma[lado] = move_toward(_asoma[lado], 1.0 if quiere else 0.0, delta * (3.0 if vacias else 7.0))
		if pega:
			continue  # el puñetazo ya la ha colocado
		brazo.visible = _asoma[lado] > 0.01
		if not brazo.visible:
			continue
		# Pierna izquierda delante (cos = 1): va delante la mano derecha. Hacia delante sube un poco más
		# deprisa de lo que baja, y la muñeca llega tarde.
		var v := signo * cos(fase) * anda
		var tarde := signo * cos(fase - 0.45) * anda
		var va := VAIVEN_ANDAR.lerp(VAIVEN_CORRER, c)
		var mano := ANDAR.lerp(CORRER, c) + Vector3(va.x * v, va.y * (v * 0.75 + v * v * 0.25), va.z * v)
		mano += ESCONDIDA * (1.0 - smoothstep(0.0, 1.0, _asoma[lado]))
		mano.x *= signo
		var hacia := Vector3(-0.22 * signo, lerpf(0.30, 0.62, c) + 0.22 * tarde, -1.0)
		# (el giro: el dorso arriba y el pulgar hacia dentro; en positivo enseñaría las palmas)
		mundo._poner_brazo(brazo, mano, hacia, signo * (lerpf(-1.15, -0.85, c) + 0.10 * tarde))
