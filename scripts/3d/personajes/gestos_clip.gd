class_name GestosClip
extends RefCounted
## Toca los movimientos de la Universal Animation Library (assets/animaciones/gestos.res) sobre las
## articulaciones de un personaje, encima de la postura que ya le puso su propio código, y con entrada y
## salida suaves. Interruptor "gestos_clip" de scripts/fisica.gd.
##   antes()    al empezar a animar: devuelve las articulaciones a como las dejó el código (sin el clip)
##   tocar()    empieza un clip      soltar()   lo va apagando
##   aplicar()  al terminar de animar: pone el clip encima
## Quien no está tocando nada no paga nada: las dos funciones salen en la primera línea.

const RUTA := "res://assets/animaciones/gestos.res"
const PRIMERO_BRAZOS := 4
## Qué mueve: todo; del tronco para arriba; todo menos el sitio y el giro de la cadera; todo menos los brazos.
enum {CUERPO, SUPERIOR, MIEMBROS, PIERNAS}

static var _clips: ClipsGestos

var nombre := ""
var tiempo := 0.0
var _n: Array[Node3D] = []
var _rig: Dictionary
var _clip := {}
var _op := {}
var _peso := 0.0
var _yendose := false
var _base: Array[Quaternion] = []      # lo que había puesto el código del personaje
var _base_sitio := Vector3.ZERO
var _puesto := false
var _giros: Array[Quaternion] = []
var _previos: Array[Quaternion] = []   # la postura del clip anterior, para pasar de uno a otro sin salto
var _previo_sitio := Vector3.ZERO
var _ultimos: Array[Quaternion] = []  # la última postura con el clip puesto
var _ultimo_sitio := Vector3.ZERO
var _cruce := 1.0
var _panza: Array = []


static func hay() -> bool:
	return Fisica.on("gestos_clip")


## En la pantalla de carga (hilo aparte): que nada se lea del disco en mitad de la partida.
static func precargar() -> ClipsGestos:
	if _clips == null:
		_clips = load(RUTA)
	return _clips


## El tocador de este personaje, o null si el interruptor está apagado o el cuerpo es el viejo.
static func de(rig: Dictionary) -> GestosClip:
	if not hay() or not rig.has("personaje"):
		return null
	if not rig.has("gestos_clip"):
		rig["gestos_clip"] = GestosClip.new(rig)
	return rig["gestos_clip"]


func _init(rig: Dictionary) -> void:
	precargar()
	_rig = rig
	for h in ArmazonPersonaje.HUESOS:
		_n.append(rig[ArmazonPersonaje.CLAVES[h]])
	_base.resize(12)
	_giros.resize(12)
	_previos.resize(12)
	_ultimos.resize(12)


func activo() -> bool:
	return nombre != ""


## ¿Es de los que se repiten hasta que alguien los suelta?
func seguido() -> bool:
	return nombre != "" and not _yendose and _op.get("bucle", false)


## ¿Se le puede poner otro encima? (ya se está yendo, o era de los que se repiten)
func cede() -> bool:
	return _yendose or _op.get("bucle", false)


## Dónde queda la mitad del cuerpo (la cadera) en ese momento del clip, respecto de los pies y sin contar la altura.
func centro(clip: String, t: float) -> Vector3:
	var sitio := _clips.leer(_clips.clips[clip], t, _giros) * float(_rig["altura_cadera"])
	return Vector3(sitio.x, 0.0, sitio.z)


## Termina, pero el código sigue desde esta postura y no desde la que había al empezar (tirado en el suelo).
## Solo se queda el doblez hacia delante y atrás, que es lo que él mueve; la cadera vuelve a la que se le diga.
func dejar(cadera: Transform3D) -> void:
	for i in range(1, 12):
		_base[i] = Quaternion.from_euler(Vector3(_n[i].rotation.x, 0.0, 0.0))
	_base[0] = cadera.basis.get_rotation_quaternion()
	_base_sitio = cadera.origin
	soltar(0.25)


func dura(clip: String) -> float:
	return _clips.clips[clip]["dura"]


## op: velocidad, desde y hasta (segundos del clip), entra y sale (segundos), parte (CUERPO, SUPERIOR, MIEMBROS),
## cola (no empieza a salir hasta llegar al final), bucle, espejo (cambia izquierda por derecha), fuerza (0 a 1), quieto (se queda en la última postura).
## Pedir otra vez el mismo clip en bucle no lo empieza de nuevo.
func tocar(clip: String, op := {}) -> void:
	if clip == nombre and op.get("bucle", false):
		_yendose = false
		return
	_cruce = 1.0
	if activo():
		_cruce = 0.0
		for i in 12:
			_previos[i] = _ultimos[i]
		_previo_sitio = _ultimo_sitio
	nombre = clip
	_clip = _clips.clips[clip]
	_op = op
	_yendose = false
	tiempo = op.get("desde", 0.0)


func soltar(sale := -1.0) -> void:
	_yendose = true
	if sale > 0.0:
		_op["sale"] = sale


## Lo quita de golpe (al subir a un vehículo, al despedirse el cuerpo...).
func cortar() -> void:
	antes()
	nombre = ""
	_peso = 0.0


func antes() -> void:
	if not _puesto:
		return
	_puesto = false
	for i in 12:
		_n[i].quaternion = _base[i]
	_n[0].position = _base_sitio


func aplicar(delta: float) -> void:
	if nombre == "":
		return
	var hasta: float = _op.get("hasta", _clip["dura"])
	tiempo += delta * _op.get("velocidad", 1.0)
	if _op.get("bucle", false):
		if tiempo >= hasta:
			tiempo = _op.get("desde", 0.0) + fmod(tiempo - hasta, maxf(0.05, hasta - _op.get("desde", 0.0)))
	elif not _op.get("quieto", false) and (hasta - tiempo) / _op.get("velocidad", 1.0) <= (0.0 if _op.get("cola", false) else _op.get("sale", 0.2)):
		_yendose = true
	if _yendose:
		_peso = move_toward(_peso, 0.0, delta / _op.get("sale", 0.2))
		if _peso <= 0.0:
			antes()
			nombre = ""
			return
	else:
		_peso = move_toward(_peso, 1.0, delta / _op.get("entra", 0.12))
	_cruce = move_toward(_cruce, 1.0, delta / _op.get("entra", 0.12))
	poner(minf(tiempo, hasta), smoothstep(0.0, 1.0, _peso) * _op.get("fuerza", 1.0))


## Pone el momento t del clip con ese peso (0 a 1) encima de la postura que haya.
func poner(t: float, peso: float) -> void:
	antes()
	for i in 12:
		_base[i] = _n[i].quaternion
	_base_sitio = _n[0].position
	_puesto = true
	var sitio := _clips.leer(_clip, t, _giros)
	if _op.get("espejo", false):
		sitio.x = -sitio.x
		_espejar()
	var parte: int = _op.get("parte", CUERPO)
	if parte == SUPERIOR:
		_giros[1] = _giros[0] * _giros[1]   # el giro de la cadera lo pone el tronco: las piernas siguen a lo suyo
	var k := smoothstep(0.0, 1.0, _cruce)
	for i in range(0 if parte == CUERPO or parte == PIERNAS else 1, 8 if parte == SUPERIOR else 12):
		if parte == PIERNAS and i >= PRIMERO_BRAZOS and i < 8:
			continue
		_n[i].quaternion = _base[i].slerp(_previos[i].slerp(_giros[i], k) if k < 1.0 else _giros[i], peso)
	if parte == CUERPO or parte == PIERNAS:
		var alto: float = _rig["altura_cadera"]
		var fin := Vector3(sitio.x * alto, 0.0, sitio.z * alto)
		if k < 1.0:
			fin = Vector3(_previo_sitio.x, 0.0, _previo_sitio.z).lerp(fin, k)
		_n[0].position = Vector3(lerpf(_base_sitio.x, fin.x, peso), 0.0, lerpf(_base_sitio.z, fin.z, peso))
		_n[0].position.y = lerpf(_base_sitio.y, -_mas_bajo(), peso)
	_librar_panza(peso)
	for i in 12:
		_ultimos[i] = _n[i].quaternion
	_ultimo_sitio = _n[0].position


func _espejar() -> void:
	for i in 4:
		_giros[i] = _volteado(_giros[i])
	for par in [[4, 6], [5, 7], [8, 10], [9, 11]]:
		var a := _volteado(_giros[par[0]])
		_giros[par[0]] = _volteado(_giros[par[1]])
		_giros[par[1]] = a


static func _volteado(q: Quaternion) -> Quaternion:
	return Quaternion(q.x, -q.y, -q.z, q.w)


## Lo más bajo del cuerpo con la cadera en y = 0: ahí tiene que estar el suelo, sea quien sea y mida lo que mida.
func _mas_bajo() -> float:
	var c := _n[0].basis
	var bajo := 0.0
	var cana: float = _rig["pantorrilla"]
	for i in [8, 10]:
		var muslo := c * _n[i].basis
		var rodilla: Vector3 = c * _n[i].position + muslo * _n[i + 1].position
		var pierna := muslo * _n[i + 1].basis
		bajo = minf(bajo, rodilla.y - 0.07)
		bajo = minf(bajo, (rodilla + pierna * Vector3(0, -cana, -0.1)).y)
		bajo = minf(bajo, (rodilla + pierna * Vector3(0, -cana, 0.05)).y)
	# (tirado: la espalda, la cola y la cabeza)
	var tronco := c * _n[1].basis
	var pecho := tronco * _n[2].basis
	var en_pecho := c * _n[1].position + tronco * _n[2].position
	var en_cabeza := en_pecho + pecho * _n[3].position + pecho * _n[3].basis * Vector3(0, 0.12, 0)
	var gordura: Array = panza()
	var radio: float = gordura[2]
	bajo = minf(bajo, -radio * (1.0 - absf(c.y.y)))
	bajo = minf(bajo, en_pecho.y - radio * (1.0 - absf(pecho.y.y)))
	return minf(bajo, en_cabeza.y - 0.1)


## [centro, radios, grosor de la espalda] de la panza de este cuerpo, respecto del Tronco. Se mide una vez por cuerpo.
func panza() -> Array:
	if _panza.is_empty():
		var cuerpo: CuerpoPersonaje = _rig["personaje"].cuerpo
		_panza = medir_panza(cuerpo)
	return _panza


## (en la pantalla de carga se pide para los cuerpos que se repiten: infectados y rivales)
static func medir_panza(cuerpo: CuerpoPersonaje) -> Array:
	if cuerpo.has_meta("panza"):
		return cuerpo.get_meta("panza")
	var tronco: Vector3 = cuerpo.art["Tronco"]
	var a := Vector3(INF, INF, INF)
	var b := -a
	var v: PackedVector3Array = cuerpo.arreglos[Mesh.ARRAY_VERTEX]
	var huesos: PackedInt32Array = cuerpo.arreglos[Mesh.ARRAY_BONES]
	var por := huesos.size() / v.size()
	for i in v.size():
		if huesos[i * por] > 2 or v[i].y > cuerpo.art["HombroIzq"].y - 0.12 or v[i].y < cuerpo.art["Cadera"].y - 0.05:
			continue
		a = a.min(v[i])
		b = b.max(v[i])
	var medida := [(a + b) * 0.5 - tronco, (b - a) * 0.5 * Vector3(1.0, 1.25, 1.0), absf(b.z)]
	cuerpo.set_meta("panza", medida)
	return medida


## Si la mano o el antebrazo quedaron dentro de la panza, abre el hombro lo justo para que salgan.
func _librar_panza(peso: float) -> void:
	var p := panza()
	var centro: Vector3 = p[0]
	var radios: Vector3 = p[1] + Vector3.ONE * 0.05
	var pecho := _n[2].transform
	for i in [PRIMERO_BRAZOS, PRIMERO_BRAZOS + 2]:
		for largo in [0.14, 0.27]:
			var hombro := pecho * _n[i].position
			var punto: Vector3 = pecho * (_n[i].transform * (_n[i + 1].transform * Vector3(0, -largo, 0)))
			var u := (punto - centro) / radios
			var d := u.length()
			if d >= 1.0 or d < 0.01:
				continue
			var fuera := centro + u / d * radios
			var giro := Quaternion((pecho.basis.inverse() * (punto - hombro)).normalized(),
				(pecho.basis.inverse() * (fuera - hombro)).normalized())
			_n[i].quaternion = Quaternion().slerp(giro, peso) * _n[i].quaternion
