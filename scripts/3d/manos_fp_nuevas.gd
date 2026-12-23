extends Node3D
## MANOS NUEVAS EN PRIMERA PERSONA (P3-90): los mismos brazos de Guido que se ven en tercera persona
## (scripts/3d/brazo_guido.gd), agarrando los objetos de siempre de primera persona (la pistola, la
## linterna, el móvil y la pala de assets/personaje/manos_fp.glb, sin sus manos viejas).
##
## Da los mismos nodos que usaba el mundo con las manos viejas (Pose_Pistola, Pose_Linterna, Pose_Movil,
## Pose_Pala con sus anclas, y dos brazos sueltos para el puñetazo, el volante y el manillar), así las
## animaciones de sacar, apuntar, culatazo o cavar siguen igual. Lo prende y apaga Ajustes.manos_nuevas
## (menú F2); con las manos viejas este nodo no se crea y nada cambia.
##
## Cada mano se pone una sola vez, al crearla: el punto de agarre de su pose sobre el objeto, y la muñeca
## se dobla lo justo para que el codo vaya hacia abajo y afuera (CODOS). En las cosas redondas (linterna,
## pala) se prueba girando la mano alrededor del mango y se queda el giro que menos dobla la muñeca.

const BrazoGuido := preload("res://scripts/3d/brazo_guido.gd")
const AgarreCelular := preload("res://scripts/celular/agarre_celular.gd")
const OBJETOS := "res://assets/personaje/manos_fp.glb"
const QUITAR := ["Mano", "Una_", "CorreaReloj"]   # las manos viejas de manos_fp.glb
## Hacia dónde va cada codo (espacio de la cámara: X derecha, Y arriba, -Z delante)
const CODOS := {
	"Pose_Pistola": {"Der": Vector3(0.24, -0.45, -0.05), "Izq": Vector3(-0.22, -0.45, -0.06)},
	"Pose_Linterna": {"Izq": Vector3(-0.34, -0.42, 0.02)},
	"Pose_Movil": {"Izq": Vector3(-0.22, -0.42, -0.08)},
	"Pose_Pala": {"Der": Vector3(0.32, -0.55, -0.02), "Izq": Vector3(-0.2, -0.6, 0.0)},
}

const LUZ_TIEMPO := 0.35   # segundos en bajar el celular a alumbrar (y en volver)
var _luz_movil := 0.0      # 0 leyendo, 1 alumbrando con la linterna del celular
var poses := {}       # "Pose_X" -> Node3D
var manos := {}       # "Pose_X/Lado" -> brazo
var brazo_der: Node3D # puñetazo, volante y manillar: mismo encuadre que los brazos viejos (_poner_brazo)
var brazo_izq: Node3D
var mano_der: Node3D  # el brazo de Guido dentro de brazo_der
var mano_izq: Node3D
var _capa := 1
var _aspecto := {}


func montar(capa: int, aspecto: Dictionary) -> void:
	_capa = capa
	_aspecto = aspecto
	var raiz: Node3D = (load(OBJETOS) as PackedScene).instantiate()
	raiz.name = "ObjetosFP"
	add_child(raiz)
	for n in raiz.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var nombre := String(mi.name)
		if QUITAR.any(func(q): return nombre.begins_with(q)):
			mi.get_parent().remove_child(mi)
			mi.free()
			continue
		mi.layers = capa
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s) as BaseMaterial3D
			if m and m.resource_name == "CristalLinterna":
				m.emission_enabled = true
				m.emission = Color(1, 0.95, 0.8)
				m.emission_energy_multiplier = 3.0
	for p in ["Pose_Pistola", "Pose_Linterna", "Pose_Movil", "Pose_Pala"]:
		poses[p] = raiz.find_child(p, true, false)
	_colocar_manos()
	brazo_der = _brazo_suelto("Der")
	brazo_izq = _brazo_suelto("Izq")
	mano_der = brazo_der.get_child(0)
	mano_izq = brazo_izq.get_child(0)


## Otra ropa en los mismos brazos (guantes y mangas: scripts/3d/invierno/ropero.gd). No toca poses ni ángulos.
func vestir(aspecto: Dictionary) -> void:
	_aspecto = aspecto
	for b in manos.values() + [mano_der, mano_izq]:
		for m in b.encima:
			m.queue_free()
		b.encima.clear()
		RopaInvierno.vestir_brazo(b, aspecto.get("receta", {}), true)
		b.poner_capa(_capa, false)


func _nodo(pose: String, nombre: String) -> Node3D:
	return (poses[pose] as Node3D).find_child(nombre, false, false)


func _colocar_manos() -> void:
	# Pistola: la derecha en la culata; la izquierda envuelve el puño de la derecha
	var culata: Transform3D = _nodo("Pose_Pistola", "Empunadura").transform
	culata.basis = culata.basis.orthonormalized()
	_mano("Pose_Pistola", "Der", "pistola", [culata])
	var apoyo := culata * Transform3D(Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)), Vector3(-0.004, -0.012, -0.012))
	_mano("Pose_Pistola", "Izq", "apoyo", [apoyo])
	# Linterna: la izquierda en el cuerpo (el pulgar hacia la luz); se prueba el giro alrededor del tubo
	var cuerpo: Transform3D = _nodo("Pose_Linterna", "CuerpoLinterna").transform
	cuerpo.basis = cuerpo.basis.orthonormalized()
	_mano("Pose_Linterna", "Izq", "linterna", _giros(cuerpo * Transform3D(Basis(), Vector3(0, -0.012, 0)), false))
	# Móvil: la izquierda lo sostiene (cuatro dedos detrás, el pulgar sobre las teclas)
	# (el celular, su pantalla y los dedos como los dejó Pablo: scripts/celular/agarre_celular.gd)
	var cuerpo_m := _nodo("Pose_Movil", "CuerpoMovil")
	var ancla_m := _nodo("Pose_Movil", "Ancla_Movil")
	cuerpo_m.set_meta("original", cuerpo_m.transform)
	ancla_m.set_meta("original", ancla_m.transform)
	_mano("Pose_Movil", "Izq", AgarreCelular.POSE, [_poner_movil(0.0)])
	# Pala: las dos manos en el palo (la derecha cerca del mango en T)
	var palo: Transform3D = _nodo("Pose_Pala", "PaloPala").transform
	palo.basis = palo.basis.orthonormalized()
	_mano("Pose_Pala", "Der", "pala", _giros(palo * Transform3D(Basis(), Vector3(0, -0.075, 0)), true))
	_mano("Pose_Pala", "Izq", "pala", _giros(palo * Transform3D(Basis(), Vector3(0, -0.295, 0)), true))


## Coloca el celular de la mano (0 = leyendo, 1 = alumbrando con su linterna) y devuelve dónde va el agarre
## de la mano (en el espacio de la pose).
func _poner_movil(luz: float) -> Transform3D:
	var cuerpo_m := _nodo("Pose_Movil", "CuerpoMovil")
	var ancla_m := _nodo("Pose_Movil", "Ancla_Movil")
	var o: Transform3D = cuerpo_m.get_meta("original")
	cuerpo_m.transform = AgarreCelular.celular_fp(o, luz)
	ancla_m.transform = cuerpo_m.transform * o.affine_inverse() * (ancla_m.get_meta("original") as Transform3D)
	var movil := Transform3D(cuerpo_m.transform.basis.orthonormalized(), cuerpo_m.transform.origin)
	return movil * AgarreCelular.mano_en_celular()


## Cada fotograma (lo llama el mundo): si la linterna del celular está prendida, el teléfono baja suave
## a la postura de alumbrar; al apagarla vuelve a la de leer. La mano lo sigue.
func movil_con_luz(prendida: bool, delta: float) -> void:
	var antes := _luz_movil
	_luz_movil = move_toward(_luz_movil, 1.0 if prendida else 0.0, delta / LUZ_TIEMPO)
	if is_equal_approx(antes, _luz_movil):
		return
	var k := smoothstep(0.0, 1.0, _luz_movil)
	var agarre := _poner_movil(k)
	var p: Node3D = poses["Pose_Movil"]
	var codo: Vector3 = global_transform * (CODOS["Pose_Movil"]["Izq"] as Vector3)
	(manos["Pose_Movil/Izq"] as Node3D).colocar_agarre(p.global_transform * agarre, codo)


## Varias formas de agarrar algo redondo: girando la mano alrededor del eje Y (y dada vuelta, si "voltear").
func _giros(t: Transform3D, voltear: bool) -> Array:
	var res := []
	for v in ([false, true] if voltear else [false]):
		var base := t * Transform3D(Basis(Vector3.RIGHT, PI), Vector3.ZERO) if v else t
		for k in 24:
			res.append(base * Transform3D(Basis(Vector3.UP, TAU * k / 24.0), Vector3.ZERO))
	return res


## Pone una mano en una pose agarrando el objeto (en el espacio de la pose); de las opciones, la que menos
## dobla la muñeca para que el codo vaya hacia CODOS.
func _mano(pose: String, lado: String, nombre_pose: String, opciones: Array) -> void:
	var p: Node3D = poses[pose]
	var b: Node3D = BrazoGuido.crear(lado, _capa, _aspecto)
	RopaInvierno.vestir_brazo(b, _aspecto.get("receta", {}), true)
	b.poner_capa(_capa, false)
	p.add_child(b)
	if nombre_pose == AgarreCelular.POSE:
		AgarreCelular.preparar(b)
	b.poner_pose(nombre_pose, true)
	var codo: Vector3 = global_transform * (CODOS[pose][lado] as Vector3)
	var mejor: Transform3D = opciones[0]
	var menos := INF
	if opciones.size() > 1:
		for o in opciones:
			b.colocar_agarre(p.global_transform * (o as Transform3D), codo)
			if b.doblez_pedido < menos:
				menos = b.doblez_pedido
				mejor = o
	b.colocar_agarre(p.global_transform * mejor, codo)
	manos[pose + "/" + lado] = b


## Brazo suelto para _poner_brazo del mundo: el centro del puño en (0, -0.03, -0.335) y el antebrazo
## hacia -Z (como los brazos viejos). Con giro 0 la palma mira hacia dentro (el pulgar arriba).
func _brazo_suelto(lado: String) -> Node3D:
	var brazo := Node3D.new()
	brazo.name = "Brazo" + lado + "Suelto"
	add_child(brazo)
	var b: Node3D = BrazoGuido.crear(lado, _capa, _aspecto)
	RopaInvierno.vestir_brazo(b, _aspecto.get("receta", {}), true)
	b.poner_capa(_capa, false)
	brazo.add_child(b)
	b.poner_pose("puno", true)
	var f: Transform3D = b.agarre_en_brazo("puno")
	var codo: Vector3 = b.codo_en_brazo()
	var centro: Vector3 = f.origin + f.basis.z.normalized() * 0.02
	var a := (centro - codo).normalized()
	var n: Vector3 = f.basis.z.normalized()
	n = (n - a * n.dot(a)).normalized()
	var x := -n if lado == "Der" else n
	var z := -a
	var s := Transform3D(Basis(x, z.cross(x), z), centro)
	b.transform = Transform3D(Basis(), Vector3(0, -0.03, -0.335)) * s.affine_inverse()
	return brazo
