## Las balas de un arma y todo lo que le pasa entre tiro y tiro: cargador, recarga, dispersión y
## retroceso. No sabe nada del mundo: lo mueve mundo_3d.gd (disparar, recargar).
## Los números salen de datos/armas.gd.
class_name ArmaEnMano
extends RefCounted

var clave := "pistola"
var d: Dictionary
var balas := 0
var a_medias: Array = []  # cargadores empezados que se han guardado (balas de cada uno)
var espera := 0.0
var recargando := 0.0     # segundos que faltan (0 = no está recargando)
var recarga_total := 1.0
var calor := 0.0          # grados de más por disparar seguido
# Patada de la cámara (radianes): x = arriba, y = a un lado. Golpea de golpe y vuelve sola.
var patada := Vector2.ZERO
var _empuje := Vector2.ZERO
var corredera := 0.0      # 1 = atrás del todo (para el modelo)
var _pasos_recarga: Array = []
# --- Para quien la dibuja (interruptor "armas_vivas": manejo_arma.gd, piezas_vivas.gd)
var secuencia := ""       # la de datos/armas_animacion.gd que toca mientras recarga
var tiros := 0            # tiros dados en total (el que dibuja se entera de cada uno)
var desde_tiro := 99.0    # segundos desde el último tiro
var desde_seco := 99.0    # segundos desde el último clic sin bala
var apuntando := 0.0      # 0 desde la cadera, 1 con el ojo en la mira
var entran := 0           # balas que se están metiendo en esta recarga
var _racha := 0           # por dónde va el dibujo de la ráfaga

const AL_ANDAR := 1.5     # por cuánto se multiplica la dispersión…
const AL_CORRER := 2.5
const EN_EL_AIRE := 3.0
const AGACHADO := 0.75
const UNA_MANO := 1.4
const CALOR_MIRA := 0.25  # lo que suma cada tiro seguido, con el ojo en la mira
const ENFRIA := 0.3       # segundos en perder todo el calor, desde que se suelta (con la espera, medio segundo)


## ¿Se mueve con el sistema nuevo?
func viva() -> bool:
	return ArmasAnimacion.tiene(clave) and Fisica.on("armas_vivas")


## Qué secuencia se está haciendo y por dónde va (0..1). ["", 0] = ninguna.
func animacion() -> Array:
	if recargando > 0.0 and secuencia != "":
		return [secuencia, clampf(1.0 - recargando / recarga_total, 0.0, 1.0)]
	return ["", 0.0]


func _al_tirar(k: float) -> Vector2:
	var anim: Dictionary = ArmasAnimacion.ARMAS[clave]
	if desde_tiro > float(d["espera"]) + 0.22:
		_racha = 0
	var dibujo: Array = anim["dibujo"]
	var i := _racha
	if i >= dibujo.size():   # ráfaga larguísima: sigue meciéndose con el final del dibujo
		i = dibujo.size() - 1 - (_racha - dibujo.size()) % mini(8, dibujo.size())
	_racha += 1
	var v: Vector2 = dibujo[i]
	var firme := lerpf(1.0, 0.72, apuntando)
	return Vector2(deg_to_rad(float(d["sube"]) * v.x * randf_range(0.93, 1.07)),
			deg_to_rad(-float(d["ladea"]) * (v.y + randf_range(-0.12, 0.12)))) * k * firme


func _init(cual := "pistola") -> void:
	clave = cual
	d = Armas.de(cual)


func avanzar(delta: float) -> void:
	espera -= delta
	desde_tiro += delta
	desde_seco += delta
	if _nueva():   # mientras dura la ráfaga no afloja; al soltar se va en ENFRIA segundos
		if desde_tiro > minf(float(d["espera"]), 0.2) * 1.15:
			calor = maxf(0.0, calor - float(d["calor_tope"]) / ENFRIA * delta)
	else:
		calor = maxf(0.0, calor - float(d["desvio_baja"]) * delta)
	corredera = move_toward(corredera, 1.0 if balas == 0 and recargando <= 0.0 else 0.0, delta * 14.0)
	# La subida entra en unas centésimas y la mano la baja en un cuarto de segundo
	# (la cuenta exacta de las dos curvas: igual a 30 que a 144 fotogramas)
	var entra := exp(-delta * 45.0)
	var baja := exp(-delta * 7.5)
	patada = patada * baja + _empuje * (45.0 / (45.0 - 7.5)) * (baja - entra)
	_empuje *= entra


func _nueva() -> bool:
	return d.has("cadera") and viva()


## La puntería de ahora mismo, en grados a cada lado (ningún tiro sale de ahí: es lo que abre la cruz).
func desvio(velocidad: float, corriendo: bool, una_mano: bool, agachado := false, en_el_aire := false) -> float:
	if _nueva():
		var n := lerpf(float(d["cadera"]), float(d["mira"]), apuntando)
		if en_el_aire:
			n *= EN_EL_AIRE
		elif corriendo:
			n *= AL_CORRER
		else:
			n *= lerpf(1.0, AL_ANDAR, clampf(velocidad / 2.0, 0.0, 1.0)) * (AGACHADO if agachado else 1.0)
		if una_mano:
			n *= UNA_MANO
		return n + calor * lerpf(1.0, CALOR_MIRA, apuntando)
	var g: float = float(d["desvio"]) + calor
	if corriendo:
		g += float(d["desvio_corriendo"])
	else:
		g += float(d["desvio_andando"]) * clampf(velocidad / 2.0, 0.0, 1.0)
	if una_mano:
		g += float(d["desvio_una_mano"])
	return g * lerpf(1.0, 0.25, apuntando)


## Una dirección desviada al azar dentro del cono (más tiros cerca del centro que del borde).
static func desviar(dir: Vector3, grados: float) -> Vector3:
	var lado := dir.cross(Vector3.UP)
	lado = Vector3.RIGHT if lado.length() < 0.01 else lado.normalized()
	var arriba := lado.cross(dir).normalized()
	var a := randf() * TAU
	var r := tan(deg_to_rad(grados)) * randf()
	return (dir + lado * cos(a) * r + arriba * sin(a) * r).normalized()


func gastar(una_mano: bool) -> void:
	balas -= 1
	# lo que se pasó del momento justo se descuenta: la cadencia es la misma a 30 que a 144 fotogramas
	espera = float(d["espera"]) + (espera if espera > -0.034 else 0.0)
	if _nueva():
		calor = minf(calor + float(d["calor_tiro"]), float(d["calor_tope"]))
	else:
		calor = minf(calor + float(d["desvio_por_tiro"]), float(d["desvio_tope"]))
	corredera = 1.0
	var k: float = float(d["una_mano_patea"]) if una_mano else 1.0
	if viva():
		_empuje += _al_tirar(k)
		tiros += 1
		desde_tiro = 0.0
		return
	tiros += 1
	desde_tiro = 0.0
	_empuje += Vector2(deg_to_rad(float(d["sube"]) + randfn(0.0, float(d["sube_varia"]))),
			deg_to_rad(randf_range(-1.0, 1.0) * float(d["ladea"]))) * k


var prisa := 1.0  # recargar más rápido con cinturón o canana (scripts/modulos/equipo.gd)


func empezar_recarga(una_mano := false) -> void:
	recarga_total = float(d["recarga_vacia"] if balas == 0 else d["recarga"])
	recargando = recarga_total
	secuencia = ""
	if viva():
		secuencia = ArmasEstilo.elegir(clave, "vacia" if balas == 0 else "tactica", una_mano)
		if ":" in secuencia:
			recarga_total *= ArmasEstilo.dura(clave, secuencia)
			recargando = recarga_total
		_pasos_recarga = ArmasAnimacion.eventos(clave, secuencia)
		return
	_pasos_recarga = [[0.12, "sacar"], [0.62, "meter"]]
	if balas == 0:
		_pasos_recarga.append([0.86, "corredera"])


## Devuelve los sonidos que tocan en este fotograma; "lista" cuando ha terminado.
func avanzar_recarga(delta: float) -> Array:
	var tocan: Array = []
	if recargando <= 0.0:
		return tocan
	recargando -= delta * prisa
	var k := 1.0 - recargando / recarga_total
	while not _pasos_recarga.is_empty() and k >= float(_pasos_recarga[0][0]):
		tocan.append(_pasos_recarga.pop_front()[1])
	if recargando <= 0.0:
		recargando = 0.0
		tocan.append("lista")
	return tocan


func cancelar_recarga() -> void:
	recargando = 0.0
	secuencia = ""
	_pasos_recarga.clear()


## 0 → 1 → 0 mientras se recarga: cuánto baja el arma.
func bajada_recarga() -> float:
	if recargando <= 0.0:
		return 0.0
	var k := 1.0 - recargando / recarga_total
	return smoothstep(0.0, 0.16, k) * (1.0 - smoothstep(0.84, 1.0, k))


## Balas de repuesto a mano: los cargadores enteros de la mochila y los empezados.
func repuesto(enteros: int) -> int:
	var n := enteros * int(d["cargador"])
	for b in a_medias:
		n += int(b)
	return n


## Cambia el cargador. `enteros` = cargadores llenos en la mochila. Devuelve si gastó uno de ellos.
## El que sale, si tenía balas, se guarda para después. Nunca se mezclan balas de dos cargadores.
func cambiar_cargador(enteros: int) -> bool:
	var sale := balas
	var entero := enteros > 0
	if entero:
		balas = int(d["cargador"])
	else:
		a_medias.sort()
		if a_medias.is_empty() or int(a_medias.back()) <= balas:
			return false
		balas = int(a_medias.pop_back())
	if sale > 0:
		a_medias.append(sale)
	return entero


func a_datos() -> Dictionary:
	return {"balas": balas, "a_medias": a_medias.duplicate()}


func de_datos(g: Dictionary) -> void:
	balas = clampi(int(g.get("balas", d["cargador"])), 0, int(d["cargador"]))
	a_medias.clear()
	for b in g.get("a_medias", []):
		a_medias.append(clampi(int(b), 1, int(d["cargador"])))


## Lo que se ve en pantalla: "15 / 15".
func texto(enteros: int) -> String:
	return "%d / %d" % [balas, repuesto(enteros)]
