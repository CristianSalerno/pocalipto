## El arma en la mano de OTRO jugador (online, AR-03): la que lleva, la postura con que la sostiene, el brazo que
## sube al tirar y el golpe cuerpo a cuerpo. Es la misma postura del jugador propio (scripts/3d/armas/arsenal.gd),
## movida con lo poco que llega por la red. La usa scripts/3d/jugador_remoto.gd, uno por muñeco: al cambiar de
## ropa se tira y se hace otro.
extends RefCounted

const Arsenal := preload("res://scripts/3d/armas/arsenal.gd")
const ManoEnMango := preload("res://scripts/3d/armas/mano_en_mango.gd")
const ModeloArma := preload("res://scripts/3d/armas/modelo_arma.gd")
const DURA_TIRO := 0.6
const DURA_GOLPE := 0.45
const GolpesEstilo := preload("res://datos/golpes_estilo.gd")
const CAPA := 2
const ROTACION_PALA := Vector3(2.64, 0, 0)

static var _mat_gris: StandardMaterial3D
static var _mat_madera: StandardMaterial3D

var arma := ""                 # la clave que lleva ("" = manos vacías)
var _cuerpo: Node3D            # el jugador_remoto
var _modelos := {}             # clave (o clave_izq) -> nodo
var apuntando := false         # llegan por la red
var recarga := 0.0             # por dónde va (0 = no recarga)
var estilo := 0                # cuál recarga con estilo hace (0 = la normal, datos/armas_estilo.gd)
var _paso := 0.0               # `recarga`, pero suave entre un mensaje y otro
var _llego := 0.0
var _ritmo := 0.0
var _hace := 0.0
var _obra := 0.0               # 0 → 1 al bajar el arma para recargar
var _tiro := 0.0
var _patada := 0.0
var _golpe := 0.0
var _estilo := ""
var _dura := DURA_GOLPE
var _apunta := 0.0
var _lado := 1.0


func _init(cuerpo: Node3D) -> void:
	_cuerpo = cuerpo


## ¿Lleva algo en la derecha? (Entonces el celular va en la izquierda.)
func ocupada() -> bool:
	return arma != ""


func poner(clave: String) -> void:
	if clave == arma:
		return
	arma = clave if _vale(clave) else ""
	for c in _modelos:
		_modelos[c].visible = false


static func _vale(clave: String) -> bool:
	return clave in ["pala", "balde"] or Armas.ARMAS.has(clave) or Armas.GOLPE.has(clave) or Armas.TIRAR.has(clave)


func tiro() -> void:
	_tiro = DURA_TIRO
	_patada = 1.0


## "cual" es el número de golpe de su dueño: con él sale el mismo movimiento que ve quien pega (-1: el de siempre).
func golpe(cual := -1) -> void:
	_estilo = GolpesEstilo.cual(Armas.GOLPE[arma], cual) if cual >= 0 and Armas.GOLPE.has(arma) else ""
	_dura = DURA_GOLPE if _estilo == "" else GolpesEstilo.dura(Armas.GOLPE[arma])
	_golpe = _dura
	_lado = -_lado


## La punta del arma que se ve (para que el fogonazo salga de ahí y no del aire). INF si no se sabe.
func boca() -> Vector3:
	var n: Node3D = _modelos.get(arma)
	if n == null or not n.is_visible_in_tree():
		return Vector3.INF
	var b := n.find_child("boca", true, false) as Node3D
	return b.global_position if b else n.global_position


func _modelo(clave: String, izquierda := false) -> Node3D:
	var id := clave + ("_izq" if izquierda else "")
	if not _modelos.has(id):
		var n: Node3D
		if clave == "pala":
			n = _pala()
		elif clave == "balde":
			n = _balde()
		else:
			n = ModeloArma.crear(clave, CAPA, true, true)
		Arsenal.enganchar_en_mano(_cuerpo.modelo, _cuerpo.rig, n, izquierda)
		if clave in ["pistola", "pala"]:
			var hd := Personajes.con_manos(_cuerpo.modelo)
			if hd and hd.get("brazo_der"):
				n.transform = Transform3D(Basis(), Vector3(0, 0.035, -0.01) if clave == "pistola" else Vector3(0, -0.13, 0))
				if clave == "pala":
					n.reparent(hd.brazo_der.agarre("pala_t"), false)
			else:
				n.position = Vector3(0, 0.09, 0.03)
				n.rotation = Vector3(PI / 2, 0, 0) if clave == "pistola" else ROTACION_PALA
		_modelos[id] = n
	return _modelos[id]


## Cada paso, después de la postura de andar. mano_libre: la derecha no está con el teléfono.
func posar(delta: float, mano_libre: bool, izquierda_libre: bool) -> void:
	_tiro = maxf(_tiro - delta, 0.0)
	_patada = move_toward(_patada, 0.0, delta * 5.0)
	_golpe = maxf(_golpe - delta, 0.0)
	_obra = move_toward(_obra, 1.0 if recarga > 0.0 else 0.0, delta * 6.0)
	if _adornada:
		_adornar("", 0.0)   # el arma vuelve a la mano; si sigue por el aire, se la suelta al final
	if arma == "":
		return
	_postura(delta, mano_libre, izquierda_libre)
	if estilo > 0 and recarga > 0.0 and mano_libre and ArmasAnimacion.tiene(arma):
		var cual := ArmasEstilo.nombre_de(arma, estilo)
		if cual != "":
			_seguir_paso(delta)
			_adornar(cual, _paso)
	elif recarga <= 0.0:
		_paso = 0.0
		_llego = 0.0


## Los mensajes llegan unas pocas veces por segundo: entre uno y otro la recarga sigue a su ritmo.
func _seguir_paso(delta: float) -> void:
	_hace += delta
	if recarga != _llego:
		if _llego <= 0.0 or recarga < _llego:   # empieza (u otra nueva)
			_paso = recarga
			_ritmo = 0.45
		else:
			_ritmo = clampf((recarga - _llego) / maxf(_hace, 0.02), 0.1, 1.2)
		_llego = recarga
		_hace = 0.0
	var va := recarga + _ritmo * minf(_hace, 0.3)
	_paso = minf(lerpf(_paso + _ritmo * delta, va, 1.0 - exp(-8.0 * delta)), 1.0)


var _adornada: Node3D          # el arma que está haciendo la recarga con estilo
var _en_mano := Transform3D()  # cómo estaba en la mano
var _quietas := {}             # pieza -> [nodo, su sitio, se veía]


## La recarga con estilo encima de la postura: el arma suelta por el aire y sus piezas. "" = todo a su sitio.
func _adornar(cual: String, k: float) -> void:
	if cual == "":
		if is_instance_valid(_adornada):
			_adornada.transform = _en_mano
			for p in _quietas:
				_quietas[p][0].transform = _quietas[p][1]
				_quietas[p][0].visible = _quietas[p][2]
		_adornada = null
		return
	var n := _modelo(arma)
	var sec := ArmasAnimacion.secuencia(arma, cual)
	if not n.has_meta("quietas"):
		var q := {}
		for p in ["cargador", "corredera", "cerrojo", "canos", "cartucho_1", "cartucho_2", "peine"]:
			var nd := n.find_child(p, true, false) as Node3D
			if nd:
				q[p] = [nd, nd.transform, nd.visible]
		n.set_meta("quietas", q)
	_adornada = n
	_en_mano = n.transform
	_quietas = n.get_meta("quietas")
	var v := ArmasAnimacion.valor(sec["arma"], k)
	var g: Vector3 = v[1] * (PI / 180.0)
	var gatillo := n.find_child("gatillo", true, false) as Node3D
	var eje := Arsenal._dentro(n, gatillo) if gatillo else Vector3(0, 0.03, -0.04)
	n.transform = _en_mano * Transform3D(Basis.from_euler(g * 0.7), v[0] * 0.5) * ArmasAnimacion.vuelo(sec, k, eje, 1.4)
	for p in _quietas:
		var nd: Node3D = _quietas[p][0]
		var r: Transform3D = _quietas[p][1]
		if sec["piezas"].has(p):
			var m := ArmasAnimacion.valor(sec["piezas"][p], k)
			nd.transform = Transform3D(Basis.from_euler(m[1] * (PI / 180.0)) * r.basis, r.origin + m[0])
		if sec.get("ve", {}).has(p):
			nd.visible = ArmasAnimacion.se_ve(sec["ve"][p], k)


func _postura(delta: float, mano_libre: bool, izquierda_libre: bool) -> void:
	var doble := arma == "hozymartillo"
	var n := _modelo("hoz" if doble else arma)
	n.visible = mano_libre
	if doble:
		_modelo("martillo", true).visible = mano_libre and izquierda_libre
	if not mano_libre:
		return
	var rig: Dictionary = _cuerpo.rig
	if arma == "balde":  # colgando del brazo casi recto, siempre derecho (como scripts/3d/hogar/balde.gd)
		var lado := signf(rig["hombro_der"].position.x)
		rig["hombro_der"].rotation = Vector3(rig["hombro_der"].rotation.x * 0.3, 0, 0.2 * lado)
		rig["codo_der"].rotation.x = 0.12
		rig["tronco"].rotation.y = 0.0
		n.global_transform = Transform3D((_cuerpo.modelo as Node3D).global_basis.orthonormalized(),
				(rig["codo_der"] as Node3D).to_global(Vector3(0, -0.27, -0.02)))
		return
	var fuego := Armas.es_fuego(arma) or arma == "pistola"
	var larga := arma not in ["pistola", "pala"] and not doble and Armas.dos_manos(arma)
	if not larga and _golpe <= 0.0:
		if n.has_meta("suelta"):
			n.basis = n.get_meta("suelta")
		_apunta = move_toward(_apunta, 1.0 if (_tiro > 0.0 or apuntando) and recarga <= 0.0 else 0.0, delta * 9.0)
		if fuego and _obra > 0.0:   # recarga: el arma al pecho y la izquierda va y viene del cinturón
			var s := smoothstep(0.0, 1.0, _obra)
			rig["hombro_der"].rotation = Vector3(lerpf(rig["hombro_der"].rotation.x, 0.75, s), 0, -0.25 * s)
			rig["codo_der"].rotation.x = lerpf(rig["codo_der"].rotation.x, 1.25, s)
			if izquierda_libre:
				rig["hombro_izq"].rotation.x = lerpf(rig["hombro_izq"].rotation.x, lerpf(0.75, 0.05, _busca()), s)
				rig["codo_izq"].rotation.x = lerpf(rig["codo_izq"].rotation.x, lerpf(1.35, 0.8, _busca()), s)
			rig["tronco"].rotation.y = 0.0
		elif fuego and (_tiro > 0.0 or apuntando):   # una mano: el brazo estirado, como el propio
			var patea := _patada * _patada
			rig["hombro_der"].rotation = Vector3(1.5 + patea * 0.22, 0, 0)
			rig["codo_der"].rotation.x = 0.05 + patea * 0.3
			if izquierda_libre:
				rig["hombro_izq"].rotation.x = 1.25 + patea * 0.18
				rig["codo_izq"].rotation.x = 0.35 + patea * 0.2
			rig["tronco"].rotation.y = -0.25 + patea * 0.09
		else:
			rig["hombro_der"].rotation = Vector3(rig["hombro_der"].rotation.x, 0, 0)
			rig["tronco"].rotation.y = 0.0
		return
	if not n.has_meta("suelta"):
		n.set_meta("suelta", n.basis)
	_apunta = move_toward(_apunta, 1.0 if (_tiro > 0.0 or apuntando) and recarga <= 0.0 else 0.0, delta * 9.0)
	var palma := Vector3(0.24, 1.0, -0.3)
	var giro := Vector3(-0.35, 0.55, 0.0)
	if fuego:
		palma = palma.lerp(Vector3(0.2, 1.36, -0.34), _apunta) + Vector3(0, 0.02, 0.07) * _patada * _apunta
		giro = giro.lerp(Vector3.ZERO, _apunta)
		giro.x += 0.12 * _patada * _apunta
		palma = palma.lerp(Vector3(0.18, 1.14, -0.3), _obra)
		giro = giro.lerp(Vector3(0.21, 0.35, -0.17), _obra)
	else:
		giro = GolpesEstilo.REPOSO_LARGA[1] if larga else Vector3(-0.2, 0, 0)
		palma = GolpesEstilo.REPOSO_LARGA[0] if larga else palma
		if arma == "maza":  # (el mango es largo: va por delante de la panza)
			palma = Arsenal.PALMA_MAZA
			giro = Arsenal.GIRO_MAZA
	var k := clampf(1.0 - _golpe / _dura, 0.0, 1.0)
	if _golpe > 0.0 and _estilo == "":
		var s := smoothstep(0.15, 0.6, k)
		var fin := smoothstep(0.75, 1.0, k)
		palma = palma.lerp(Vector3(0.3, 1.6, -0.12).lerp(Vector3(0.02, 1.1, -0.62), s), 1.0 - fin)
		giro = giro.lerp(Vector3(0.9, 0.0, -0.3 * _lado).lerp(Vector3(-1.5, 0.2 * _lado, 0.35 * _lado), s), 1.0 - fin)
	var base := Basis.from_euler(giro)
	if _golpe > 0.0 and _estilo != "":
		var p := GolpesEstilo.pose(_estilo, k, Transform3D(base, palma), false)
		palma = p.origin
		base = p.basis
	Arsenal._alcanzar(rig["hombro_der"], rig["codo_der"], rig["mano_der"], palma, _cuerpo)
	if arma not in ["pistola", "pala"]:
		n.global_basis = (_cuerpo.modelo as Node3D).global_basis.orthonormalized() * base
	if larga and izquierda_libre and rig.has("mano_izq"):
		if not fuego and ManoEnMango.agarrar(_cuerpo.modelo, rig, n, (_cuerpo.modelo as Node3D).global_basis.orthonormalized() * base, _apoyo(n), delta):
			return
		Arsenal._alcanzar(rig["hombro_izq"], rig["codo_izq"], rig["mano_izq"], (palma + base * _apoyo(n)).lerp(Vector3(-0.16, 0.92, -0.12), _busca() * _obra), _cuerpo)


## La izquierda mientras recarga: 0 en el arma, 1 en el cinturón buscando el cargador.
func _busca() -> float:
	return smoothstep(0.12, 0.3, recarga) * (1.0 - smoothstep(0.42, 0.6, recarga))


func _apoyo(n: Node3D) -> Vector3:
	var izq := n.find_child("mano_izq", true, false) as Node3D
	if izq:
		return Arsenal._dentro(n, izq)
	return Vector3(0, -0.17, 0) if arma == "hacha" else Vector3(0, -0.13, 0)


func _balde() -> Node3D:
	var h: Node3D = Red.mundo.modulo("hogar") if Red.mundo else null
	return h.balde.para_otro() if h else Node3D.new()


# ------------------------------------------------------------------ la pala, que no tiene modelo aparte

static func _materiales() -> void:
	if _mat_gris:
		return
	_mat_gris = _material(Color(0.36, 0.37, 0.4), 0.45, 0.6)
	_mat_madera = _material(Color(0.5, 0.35, 0.2), 0.7, 0.0)


static func _material(color: Color, rugoso: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rugoso
	m.metallic = metal
	return m


static func _de_cajas(cajas: Array) -> Node3D:
	var raiz := Node3D.new()
	for p in cajas:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = p[0]
		mi.mesh = b
		mi.position = p[1]
		mi.material_override = p[2]
		mi.layers = CAPA
		raiz.add_child(mi)
	return raiz


static func _pala() -> Node3D:
	_materiales()
	return _de_cajas([[Vector3(0.036, 0.75, 0.036), Vector3(0, -0.255, 0), _mat_madera],
			[Vector3(0.12, 0.03, 0.03), Vector3(0, 0.13, 0), _mat_madera],
			[Vector3(0.05, 0.1, 0.05), Vector3(0, -0.64, 0), _mat_gris],
			[Vector3(0.2, 0.25, 0.012), Vector3(0, -0.8, 0), _mat_gris],
			[Vector3(0.21, 0.025, 0.03), Vector3(0, -0.685, 0), _mat_gris]])
