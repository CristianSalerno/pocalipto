## EL MUÑECO CON EL ARMA (tercera persona, interruptor "armas_vivas"): la lleva baja, la levanta al apuntar o tirar,
## la cruza al correr y recarga con las dos manos siguiendo las mismas pistas que la primera persona.
## La llama arsenal._postura en cada paso de física, después de la postura de andar. Los sitios se miden desde el
## muñeco (metros; X derecha, -Z delante) y siguen la altura de los hombros: agachado bajan con él.
extends RefCounted

const Vaiven := preload("res://scripts/3d/armas/vaiven_arma.gd")
## [palma derecha, giro en grados]
const LARGA := {
	"baja": [Vector3(0.16, 1.12, -0.20), Vector3(-20, 46, 0)],
	"alta": [Vector3(0.17, 1.38, -0.305), Vector3(0, 0, 0)],
	"corre": [Vector3(0.21, 1.10, -0.25), Vector3(28, 52, 12)],
	"obra": [Vector3(0.18, 1.14, -0.30), Vector3(12, 20, -10)],
}
const CORTA := {
	"baja": [Vector3(0.27, 0.93, -0.24), Vector3(-48, 10, 0)],
	"alta": [Vector3(0.05, 1.42, -0.56), Vector3(0, 0, 0)],
	"corre": [Vector3(0.25, 1.10, -0.27), Vector3(34, 14, 0)],
	"obra": [Vector3(0.11, 1.22, -0.34), Vector3(14, 12, -12)],
}
const HOMBRO := 1.38      # altura de los hombros del muñeco de pie (de ahí salen los números de arriba)
const CODO_BAJO := Vector3(0.6, -0.65, 0.5)   # hacia dónde cae el codo derecho (el izquierdo, en espejo)
const CODO_ALTO := Vector3(0.6, -0.8, 0.1)
const TORSO := {"larga": [-0.30, -0.62], "corta": [0.0, -0.16]}   # el pecho de costado (rad): [baja, alta]. El hombro izquierdo va adelante
const MUNECA_TOPE := 1.75      # la mano no se despega del arma aunque la muñeca se doble mucho (rad)
const APARTE := Vector3(0.10, 0.0, 0.0)   # con una sola mano, más abierta

var arsenal: Node
var mundo: Node3D
var vaiven: RefCounted = Vaiven.new()
var modelos := {}          # clave -> PiezasVivas
var forzar_mira := false   # (pruebas)
var _cuerpo: Node3D
var _vista := ""
var _en_palma := Transform3D.IDENTITY   # el arma en la mano, sin contar si va por el aire
var _alta := 0.0
var _corre := 0.0
var _obra := 0.0
var _lado := 0.0           # hacia dónde patea este tiro
var _tiros := 0
var _brazos := {}          # "der"/"izq" -> el brazo del muñeco
var _largo := {}           # del codo a la muñeca de verdad (el hueso del andar llega hasta la palma)
var _base := {}            # y dónde estaba en su codo
var _giro_codo := {"der": 0.0, "izq": 0.0}   # cuánto se corrió el codo para descansar la muñeca
var _torso := 0.0          # cuánto está girado el pecho por el arma
var _mano := {}            # la muñeca (espacio del arma) que se ve
var _mano_antes := {}


func _init(p_arsenal: Node) -> void:
	arsenal = p_arsenal
	mundo = arsenal.mundo


## Qué arma le toca llevar así ("" = las de antes, la pala, nada).
func toca() -> String:
	var j: Node3D = mundo.jugador
	if not Fisica.on("armas_vivas") or not j.lleva_pistola:
		return ""
	var clave: String = arsenal.en_mano if arsenal.en_mano != "" else "pistola"
	return clave if ArmasAnimacion.tiene(clave) else ""


func _piezas(clave: String) -> PiezasVivas:
	var j: Node3D = mundo.jugador
	if _cuerpo != j.modelo:
		_cuerpo = j.modelo
		modelos.clear()
		_brazos.clear()
		_mano.clear()
	if not modelos.has(clave):
		var p := PiezasVivas.new(clave, arsenal.CAPA_CUERPO, true)
		p.alto = 1.4   # de lejos, el arco un poco más grande
		arsenal.enganchar_en_mano(j.modelo, j._rig, p.nodo)
		p.nodo.visible = false
		modelos[clave] = p
	return modelos[clave]


## Lo que se ve de lo viejo y de lo nuevo (en cada fotograma).
func mostrar() -> void:
	var j: Node3D = mundo.jugador
	var va := toca()
	if va != "" and is_instance_valid(arsenal._tp) and arsenal.en_mano != "":
		arsenal._tp.visible = false
	if j.pistola:
		for h in j.pistola.get_children():
			h.visible = va != "pistola"
	if _cuerpo != j.modelo or not is_instance_valid(_cuerpo):
		return
	var libre: bool = j.celular_t <= arsenal.CelularEnMano.BOLSILLO or j.celular_lado == "Izq"
	for c in modelos:
		(modelos[c] as PiezasVivas).nodo.visible = c == va and libre and j.vehiculo == null


## true = del arma se encargó esto.
func posar(delta: float) -> bool:
	var clave := toca()
	var j: Node3D = mundo.jugador
	if clave == "":
		_vista = ""
		_soltar()
		_girar_torso(j, 0.0, delta)
		return false
	if j.muerto or j.tiempo_rodando > 0.0 or j.vehiculo:
		_soltar()
		_girar_torso(j, 0.0, delta)
		return true
	var p := _piezas(clave)
	var arma: ArmaEnMano = mundo.disparos.arma
	if _vista != clave:
		_vista = clave
		_tiros = arma.tiros
		_alta = 0.0
		vaiven.empezar()
	if arma.tiros != _tiros:
		_tiros = arma.tiros
		_lado = randf_range(-1.0, 0.7)
		_alta = maxf(_alta, 0.8)   # el tiro sale de arriba: que el fogonazo no quede solo en el aire
	var larga := Armas.dos_manos(clave)
	var una_mano: bool = j.celular_t > arsenal.CelularEnMano.BOLSILLO
	if una_mano and (larga or j.celular_lado != "Izq") or j.tiempo_golpe > 0.0:
		_soltar()
		_girar_torso(j, 0.0, delta)
		return true      # el teléfono o el golpe mandan sobre los brazos
	p.mover(delta, arma, una_mano)
	var ocupada := p.secuencia != ""
	if not mundo.primera_persona:   # (en primera persona la pone manejo_arma.gd)
		# entre tiro y tiro (el cerrojo) no baja el arma: solo la recarga la saca de la mira
		j.apuntando_mira = (forzar_mira or _pide_mira()) and arma.recargando <= 0.0 and j.puede_moverse
	var sube: bool = (j.apuntando_mira or j.tiempo_disparo > 0.0) and arma.recargando <= 0.0
	_alta = lerpf(_alta, 1.0 if sube else 0.0, 1.0 - exp(-(17.0 if sube else 7.0) * delta))
	if not mundo.primera_persona:
		arma.apuntando = _alta if j.apuntando_mira else 0.0
	_corre = lerpf(_corre, 1.0 if j.modo == "correr" and not sube and not ocupada else 0.0, 1.0 - exp(-8.0 * delta))
	_obra = lerpf(_obra, 1.0 if ocupada else 0.0, 1.0 - exp(-10.0 * delta))
	vaiven.avanzar(delta, j, 0.0, 1.0, p.datos["peso"], _alta)

	var costado: Array = TORSO["larga" if larga else "corta"]
	_girar_torso(j, lerpf(costado[0], costado[1], _alta) * (1.0 - _corre * 0.6), delta)

	# --- dónde va el arma
	var sitios := LARGA if larga else CORTA
	var palma: Vector3 = sitios["baja"][0]
	var giro: Vector3 = sitios["baja"][1]
	for paso in [["corre", _corre], ["alta", _alta], ["obra", _obra * (1.0 - _alta * 0.6)]]:
		palma = palma.lerp(sitios[paso[0]][0], paso[1])
		giro = giro.lerp(sitios[paso[0]][1], paso[1])
	if una_mano:
		palma += APARTE
	var suelto := lerpf(1.0, 0.25, _alta)
	palma += (vaiven.pos as Vector3) * 2.2 * suelto * (1.0 + _corre * 0.6)
	giro += (vaiven.giro as Vector3) * 1.5 * suelto
	var v := ArmasAnimacion.valor(ArmasAnimacion.secuencia(clave, p.secuencia).get("arma", []), p.k)
	palma += (v[0] as Vector3) * 0.6
	giro += (v[1] as Vector3) * 0.7
	var patea: float = j.golpe_arma * j.golpe_arma
	var fuerte: float = float(p.datos["patada"][2]) / 7.5
	palma += Vector3(0.0, 0.015, 0.06) * patea * fuerte
	giro += Vector3(8.0, 3.0 * _lado, 4.0 * _lado) * patea * fuerte
	var hombro: Vector3 = (j.modelo as Node3D).global_transform.affine_inverse() * (j.hombro_der as Node3D).global_position
	palma.y += hombro.y - HOMBRO
	var quiere := Transform3D(Basis.from_euler(giro * (PI / 180.0)), palma)

	# --- las manos: las mismas muñecas de la primera persona (medidas en el espacio del arma)
	var sec := ArmasAnimacion.secuencia(clave, p.secuencia)
	var falta := _llevar(j, p, "der", sec.get("der", [[0.0, "empunadura", "pistola"]]), quiere)
	# la pistola baja se lleva con una mano y el otro brazo va suelto al andar: la izquierda llega al apuntar
	var junta := 1.0 if larga else smoothstep(0.05, 0.75, maxf(_alta, _obra))
	if una_mano or junta <= 0.0:
		_soltar_mano("izq")
	else:
		quiere.origin += falta   # si el brazo derecho no llega, el arma se queda con él
		_llevar(j, p, "izq", sec.get("izq", [[0.0, "apoyo", "guarda" if larga else "apoyo"]]), quiere, junta)
	return true


## El pecho se pone de costado (como para tirar) y la cabeza sigue mirando al frente.
func _girar_torso(j: Node3D, meta: float, delta: float) -> void:
	if meta == 0.0 and _torso == 0.0:
		return
	_torso = lerpf(_torso, meta, 1.0 - exp(-14.0 * delta))
	if meta == 0.0 and absf(_torso) < 0.005:
		_torso = 0.0
	j.pecho.rotation.y = _torso
	j.cabeza.rotation.y = -_torso


## La punta del cañón con el arma levantada (calculada: en el primer fotograma del tiro el brazo todavía sube).
func boca_alta() -> Vector3:
	var p := _piezas(toca())
	return sitio_alto(arsenal._dentro(p.nodo, p.boca) if p.boca else Vector3(0, 0.07, -0.3))


## Un punto del arma (en su espacio) con el arma levantada.
func sitio_alto(punta: Vector3) -> Vector3:
	var j: Node3D = mundo.jugador
	var sitios := LARGA if Armas.dos_manos(toca()) else CORTA
	var baja := ((j.modelo as Node3D).global_transform.affine_inverse() * (j.hombro_der as Node3D).global_position).y - HOMBRO
	return j.global_transform.origin + Basis(Vector3.UP, j.mirando) * ((sitios["alta"][0] as Vector3) + punta + Vector3(0, baja, 0))


func _pide_mira() -> bool:
	return Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and mundo.get_viewport().gui_get_hovered_control() == null


## Los brazos del muñeco: su sitio de siempre y las poses de dedos nuevas, prestadas de la primera persona.
func _brazo(j: Node3D, lado: String) -> Node3D:
	if _brazos.has(lado) and is_instance_valid(_brazos[lado]):
		return _brazos[lado]
	var hd := Personajes.con_manos(j.modelo)
	var b: Node3D = hd.get("brazo_" + lado) if hd else null
	if b == null:
		return null
	var fp: Node3D = arsenal._der if lado == "der" else arsenal._izq
	for pose in ["pistola_viva", "apoyo_vivo", "guarda", "cargador", "gancho", "pulgar", "pinza", "dedo"]:
		if fp.tiene_pose(pose) and not b.tiene_pose(pose):
			b.agregar_pose(pose, fp.datos_pose(pose), "pala")
	_brazos[lado] = b
	_base[lado] = load("res://scripts/3d/armas/mano_en_mango.gd").reposo(b)   # (load: ese guion usa este)
	_largo[lado] = b.esqueleto.get_bone_rest(b._indice["Muneca"]).origin.length() * b.transform.basis.get_scale().x
	return b


## La muñeca (espacio del arma) para agarrar un sitio, corregida por el tamaño de la mano del muñeco.
func _muneca(p: PiezasVivas, lado: String, clave_mano: Array, arma: Basis, talla: float) -> Transform3D:
	var a: Dictionary = arsenal.manejo._agarres[p.clave][clave_mano[1]]
	var de_pose: Dictionary = a[lado]
	var t: Transform3D
	if a.has("bas"):   # sitios que se miran de frente: la mano se orienta con el cuerpo, no con el arma
		var bas: Basis = arma.inverse() * (a["bas"] as Basis)
		var c: Vector3 = de_pose.get(clave_mano[2], de_pose[""])
		return Transform3D(bas, p.donde(a["pieza"]) * (a["punto"] as Vector3) - bas * c * talla + (clave_mano[3] if clave_mano.size() > 3 else Vector3.ZERO))
	t = p.donde(a["pieza"]) * (de_pose.get(clave_mano[2], de_pose[""]) as Transform3D)
	t = t.orthonormalized()
	var palma: Vector3 = t.basis * (arsenal._der.agarre_en_muneca("pala") as Transform3D).origin
	t.origin += palma * (1.0 - talla)
	if clave_mano.size() > 3:
		t.origin += clave_mano[3]
	return t


## Pone un brazo: hombro y codo hasta la muñeca, la mano girada como agarra el arma y los dedos de la pista.
## Devuelve lo que el brazo no alcanzó. Todo va en el espacio de su padre: el esqueleto se copia más tarde.
func _llevar(j: Node3D, p: PiezasVivas, cual: String, pista: Array, arma: Transform3D, peso := 1.0) -> Vector3:
	var der := cual == "der"
	var b := _brazo(j, cual)
	if b == null:
		return Vector3.ZERO
	var modelo := (j.modelo as Node3D).global_transform
	var talla: float = (_base[cual] as Transform3D).basis.get_scale().x
	var lado := "Der" if der else "Izq"
	var tramo := ArmasAnimacion.tramo(pista, p.k)
	var t := _muneca(p, lado, tramo[0], arma.basis, talla)
	if tramo[2] > 0.0:
		t = t.interpolate_with(_muneca(p, lado, tramo[1], arma.basis, talla), tramo[2])
	if p.cambio and _mano.has(cual):
		_mano_antes[cual] = _mano[cual]
		b.congelar()
	var suelta := smoothstep(0.0, 1.0, p.mezcla)
	if suelta < 1.0 and _mano_antes.has(cual):
		t = (_mano_antes[cual] as Transform3D).interpolate_with(t, suelta)
	else:
		suelta = 1.0
	_mano[cual] = t
	b.mezclar(arsenal.manejo._pose(b, tramo[0][2]), arsenal.manejo._pose(b, tramo[1][2]), tramo[2], suelta)
	var hombro: Node3D = j.hombro_der if der else j.hombro_izq
	var codo: Node3D = j.codo_der if der else j.codo_izq
	var mano: Node3D = j._rig["mano_der" if der else "mano_izq"]
	var meta := arma * t
	var suelto := [hombro.quaternion, codo.quaternion]
	var hasta: Vector3 = mano.position.normalized() * float(_largo[cual])
	_doblar(hombro, codo, hasta, modelo * meta.origin)
	var hacia := (CODO_BAJO as Vector3).lerp(CODO_ALTO, _alta) * Vector3(1.0 if der else -1.0, 1, 1)
	_abrir_codo(hombro, codo, hasta, hacia, j.modelo)
	_descansar_muneca(hombro, codo, hasta, (modelo * meta).basis.orthonormalized() * b.antebrazo_natural(), cual, modelo)
	var llega: Vector3 = modelo.affine_inverse() * (codo.global_transform * hasta)
	var falta := llega - meta.origin
	meta.origin = llega
	var global := modelo * meta
	global.basis = global.basis.orthonormalized().scaled(Vector3.ONE * talla)
	b.colocar_muneca(global, codo.global_position, MUNECA_TOPE)
	b.transform = codo.global_transform.affine_inverse() * b.global_transform
	if peso < 1.0:   # a medio camino entre el brazo que anda y la mano en el arma
		hombro.quaternion = (suelto[0] as Quaternion).slerp(hombro.quaternion, peso)
		codo.quaternion = (suelto[1] as Quaternion).slerp(codo.quaternion, peso)
		b.transform = (_base[cual] as Transform3D).interpolate_with(b.transform, peso)
	j.manos_de_arma[cual] = true
	if der:   # el arma cuelga de esa mano, pero apunta a donde dice la postura
		var puesta := modelo.orthonormalized() * Transform3D(arma.basis, arma.origin + falta)
		var palma := global * (b.agarre_en_muneca("pistola") as Transform3D)
		_en_palma = palma.affine_inverse() * puesta
		p.nodo.transform = _en_palma * p.vuelo
	return falta


## Dobla el codo y orienta el hombro para que "hasta" (la muñeca, vista desde el codo) caiga en un punto global.
static func _doblar(hombro: Node3D, codo: Node3D, hasta: Vector3, punto: Vector3) -> void:
	var meta: Vector3 = (hombro.get_parent() as Node3D).global_transform.affine_inverse() * punto - hombro.position
	var a := codo.position
	var largo := clampf(meta.length(), 0.12, a.length() + hasta.length() - 0.004)
	var c := a.y * hasta.y + a.z * hasta.z
	var s := a.z * hasta.y - a.y * hasta.z
	var pide := (largo * largo - a.length_squared() - hasta.length_squared()) * 0.5 - a.x * hasta.x
	codo.rotation = Vector3(atan2(s, c) + acos(clampf(pide / maxf(0.0001, sqrt(c * c + s * s)), -1.0, 1.0)), 0, 0)
	var va := a + codo.basis * hasta
	var previo := Basis.from_euler(Vector3(0.2, 0, 0))
	hombro.basis = Basis(Quaternion((previo * va).normalized(), meta.normalized())) * previo


## Gira el brazo alrededor de la línea hombro-muñeca para que el codo caiga hacia afuera y no dentro de la panza.
static func _abrir_codo(hombro: Node3D, codo: Node3D, hasta: Vector3, hacia: Vector3, modelo: Node3D) -> void:
	var eje := (codo.global_transform * hasta - hombro.global_position).normalized()
	var ahora := codo.global_position - hombro.global_position
	ahora -= eje * ahora.dot(eje)
	var va := modelo.global_basis.orthonormalized() * hacia
	va -= eje * va.dot(eje)
	if ahora.length() < 0.005 or va.length() < 0.05:
		return
	hombro.global_basis = Basis(eje, ahora.normalized().signed_angle_to(va.normalized(), eje)) * hombro.global_basis


## Corre el codo (sin mover la mano) hacia donde la muñeca se dobla menos: es lo que hace el cuerpo solo.
func _descansar_muneca(hombro: Node3D, codo: Node3D, hasta: Vector3, natural: Vector3, cual: String, modelo: Transform3D) -> void:
	var muneca := codo.global_transform * hasta
	var eje := (muneca - hombro.global_position).normalized()
	var brazo := codo.global_position - muneca
	var afuera := modelo.basis.x.normalized() * (1.0 if cual == "der" else -1.0)
	var costilla := (hombro.global_position - modelo.origin).dot(afuera) + 0.07   # más adentro está la panza
	var mejor := INF
	var elegido := 0.0
	for i in range(-8, 9):
		var a := i * 0.15
		var doblez := (brazo.rotated(eje, a)).angle_to(natural)
		var sitio := muneca + brazo.rotated(eje, a) - modelo.origin
		var adentro := maxf(0.0, costilla - sitio.dot(afuera)) * smoothstep(0.32, 0.18, -sitio.dot(modelo.basis.z.normalized()))
		var cuesta := doblez * doblez + a * a * 0.2 + adentro * adentro * 250.0
		if cuesta < mejor:
			mejor = cuesta
			elegido = a
	_giro_codo[cual] = lerpf(_giro_codo[cual], elegido, 0.2)
	hombro.global_basis = Basis(eje, _giro_codo[cual]) * hombro.global_basis


## Devuelve un brazo a la animación de siempre.
func _soltar_mano(cual: String) -> void:
	_mano.erase(cual)
	_mano_antes.erase(cual)
	var j: Node3D = mundo.jugador
	if not j.manos_de_arma.get(cual, false):
		return
	j.manos_de_arma[cual] = false
	var b: Variant = _brazos.get(cual)
	if is_instance_valid(b):
		b.transform = _base[cual]
		b.soltar_muneca()
		b.poner_pose("relajada")


func _soltar() -> void:
	if _vista != "":   # si la recarga la tenía por el aire, vuelve a la mano ya
		var p := _piezas(_vista)
		if p.vuelo != Transform3D.IDENTITY:
			p.vuelo = Transform3D.IDENTITY
			p.nodo.transform = _en_palma
	_soltar_mano("der")
	_soltar_mano("izq")
