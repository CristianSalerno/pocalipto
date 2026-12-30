extends RefCounted
## POSTURA NATURAL: espalda, cabeza y brazos al andar y al correr (30/12/2026). La usan Guido
## (jugador_3d.gd), los supervivientes, el otro jugador online y los rivales; las piernas y la cadera
## las mueve zancada.gd. Interruptor "andar_natural" en el menú de desarrollo; apagado, todo como antes.
##
## Lo que hace el cuerpo de verdad al andar, y se copia aquí en suave:
##   - La cadera gira con la pierna que se adelanta y el pecho gira al revés (así no damos vueltas).
##   - Los brazos van al revés que las piernas. El antebrazo llega un poco tarde y el codo se dobla
##     algo más cuando el brazo va hacia delante: es un péndulo, no un palo.
##   - La espalda va un pelín inclinada y los hombros algo caídos; al correr se echa hacia delante.
##   - La cabeza casi no se mueve: deshace lo que gira el tronco, para mirar siempre al frente.
##   - Cada persona tiene su manera: un poco más de braceo, de hombros caídos o de bamboleo.

# En radianes (0,1 = casi 6 grados). Tronco negativo = hacia delante; brazo positivo = hacia delante.
const ESPALDA := {"parado": -0.035, "andar": -0.095, "correr": -0.24}
const HOMBROS_CAIDOS := -0.06   # el pecho, encima de la espalda
const PECHO_GIRA := 0.16        # (deshace el giro de la cadera, 0.07, y gira 0.09 al revés)
const PECHO_LADEA := 0.035
const BRACEO := {"andar": 0.33, "correr": 0.60}
const CODO := {"parado": 0.20, "andar": 0.24, "correr": 1.22}
const CODO_SUBE := {"andar": 0.22, "correr": 0.28}   # lo que se dobla de más con el brazo delante
const TARDE := 0.07             # cuánto se atrasa el antebrazo (en zancadas)
const ADENTRO := {"parado": 0.05, "andar": 0.14, "correr": 0.28}  # la mano pasa por delante, no por fuera

var tronco := Vector3.ZERO
var cabeza := Vector3.ZERO
var pecho_x := 0.0
var hombros: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]  # izquierdo, derecho
var codos: Array[float] = [0.0, 0.0]

var _corre := 0.0
var _puesta := false
# Manera de andar de cada uno (1 = lo normal)
var _braceo := 1.0
var _caidos := 1.0
var _bamboleo := 1.0
var _desigual := 0.0   # un brazo se mueve algo más que el otro


## Manera de andar de esta persona: siempre la misma para el mismo nombre.
func estilo(quien: String) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(quien)
	_braceo = r.randf_range(0.82, 1.18)
	_caidos = r.randf_range(0.6, 1.7)
	_bamboleo = r.randf_range(0.8, 1.35)
	_desigual = r.randf_range(-0.14, 0.14)


## Calcula la postura. z: su zancada.gd (ya animada en este paso); fuerza: 0 quieto, 1 andando;
## inclinado: lo que ya va inclinado el cuerpo entero; agachado: 0..1.
func calcular(z: RefCounted, delta: float, fuerza: float, corre: bool, inclinado := 0.0, agachado := 0.0) -> void:
	_corre = move_toward(_corre, 1.0 if corre else 0.0, delta * 4.0)
	var c := smoothstep(0.0, 1.0, _corre)
	var f := clampf(fuerza, 0.0, 1.15)
	var anda := minf(f, 1.0)
	var fase: float = TAU * z.ciclo
	var s := cos(fase) * f           # 1 = pierna izquierda delante
	var tarde := cos(fase - TAU * TARDE) * f
	var apoya := sin(fase) * f       # 1 = el peso en la izquierda
	var pesado: float = z.pesado     # los gordos se bambolean más y bracean menos
	var bambolea := _bamboleo * (1.0 + 0.5 * pesado)

	pecho_x = HOMBROS_CAIDOS * _caidos * (1.0 - 0.4 * c)
	tronco.x = lerpf(ESPALDA["parado"], lerpf(ESPALDA["andar"], ESPALDA["correr"], c), anda) - 0.35 * agachado
	tronco.y = s * PECHO_GIRA * lerpf(1.0, 1.25, c)
	tronco.z = apoya * PECHO_LADEA * bambolea
	# La cabeza deshace casi todo: mira al frente y no cabecea
	cabeza = Vector3(-(tronco.x + pecho_x + inclinado) * 0.85, -s * 0.075, apoya * 0.012)

	var va := lerpf(BRACEO["andar"], BRACEO["correr"], c) * _braceo * (1.0 - 0.15 * pesado)
	var cuelga := -(tronco.x + pecho_x) * lerpf(0.9, 0.35, c)  # aunque la espalda se incline, el brazo cuelga recto
	var codo := lerpf(CODO["parado"], lerpf(CODO["andar"], CODO["correr"], c), anda)
	var sube := lerpf(CODO_SUBE["andar"], CODO_SUBE["correr"], c)
	var adentro := lerpf(ADENTRO["parado"], lerpf(ADENTRO["andar"], ADENTRO["correr"], c), anda) * (1.0 - 0.6 * float(z.panza))
	for i in 2:
		var signo := -1.0 if i == 0 else 1.0
		var x := signo * s * va * (1.0 + signo * _desigual)
		var delante := signo * tarde
		hombros[i] = Vector3(cuelga + x, signo * adentro, -signo * float(z.cierra_brazos))
		codos[i] = codo + sube * delante * (1.0 if delante > 0.0 else 0.45)


## Coloca lo calculado. k: 1 = directo; menos = acercándose desde donde esté (sale suave de un gesto).
func poner(rig: Dictionary, k := 1.0, brazo_der := true) -> void:
	_puesta = true
	_hacia(rig["tronco"], tronco, k)
	_hacia(rig["cabeza"], cabeza, k)
	var pecho: Node3D = rig["pecho"]
	pecho.rotation.x = lerp_angle(pecho.rotation.x, pecho_x, k)
	_hacia(rig["hombro_izq"], hombros[0], k)
	_hacia(rig["codo_izq"], Vector3(codos[0], 0, 0), k)
	if brazo_der:
		_hacia(rig["hombro_der"], hombros[1], k)
		_hacia(rig["codo_der"], Vector3(codos[1], 0, 0), k)


## Deja derechos el pecho y la cadera, que las demás posturas (bici, coche, rodar, dormir) no tocan.
func soltar(rig: Dictionary, k := 1.0) -> void:
	if not _puesta or (rig.has("gestos_clip") and rig["gestos_clip"].activo()):
		return
	var pecho: Node3D = rig["pecho"]
	var cadera: Node3D = rig["cadera"]
	pecho.rotation.x = lerpf(pecho.rotation.x, 0.0, k)
	cadera.rotation.y = lerpf(cadera.rotation.y, 0.0, k)
	cadera.rotation.z = lerpf(cadera.rotation.z, 0.0, k)
	if absf(pecho.rotation.x) + absf(cadera.rotation.y) + absf(cadera.rotation.z) < 0.003:
		_puesta = false


## Al apagar el interruptor en mitad de la partida: lo que la animación de antes no vuelve a poner.
func quitar(rig: Dictionary) -> void:
	if not _puesta:
		return
	soltar(rig)
	for n in ["tronco", "cabeza", "hombro_izq", "hombro_der"]:
		rig[n].rotation.y = 0.0
		rig[n].rotation.z = 0.0
	rig["cadera"].position.x = 0.0


static func _hacia(p: Node3D, r: Vector3, k: float) -> void:
	p.rotation = Vector3(lerp_angle(p.rotation.x, r.x, k), lerp_angle(p.rotation.y, r.y, k), lerp_angle(p.rotation.z, r.z, k))
