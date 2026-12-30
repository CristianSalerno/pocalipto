## LA MANO IZQUIERDA EN EL MANGO (tercera persona, armas de golpe a dos manos): el muñeco propio y los de los demás.
## Lleva la muñeca al sitio, cierra los dedos y gira el puño sobre el mango hasta donde la muñeca se dobla menos.
## Se suelta sola: si nadie la vuelve a pedir en un momento, el muñeco la devuelve a su sitio (ver "sigue").
extends RefCounted

const Muneco := preload("res://scripts/3d/armas/postura_muneco.gd")
const POSE := "pala"
const CLAVE := &"en_mango"
const VALE_MS := 150        # cuánto dura el agarre sin que lo renueven
const TARDA := 0.12         # segundos que tarda la mano en llegar al mango
const ENTRE_MANOS := 0.1    # las dos manos nunca se pisan (m)
const CODO := Vector3(-0.6, -0.65, 0.3)   # hacia dónde cae el codo


## Agarra. "arma" cuelga de la mano derecha, "base" es su giro global y "apoyo" el sitio de la mano (espacio del arma).
## Devuelve false si este muñeco no tiene manos con dedos.
static func agarrar(cuerpo: Node3D, rig: Dictionary, arma: Node3D, base: Basis, apoyo: Vector3, delta: float) -> bool:
	var hd := Personajes.con_manos(cuerpo)
	var b: Node3D = hd.get("brazo_izq") if hd else null
	var d: Node3D = hd.get("brazo_der") if hd else null
	if b == null or d == null or not d.is_ancestor_of(arma):
		return false
	var e: Dictionary = b.get_meta(CLAVE, {})
	if e.is_empty():
		e = {"reposo": b.transform, "peso": 0.0, "giro": 0.0}
		b.set_meta(CLAVE, e)
	e["ms"] = Time.get_ticks_msec()
	e["peso"] = minf(1.0, float(e["peso"]) + delta / TARDA)
	b.poner_pose(POSE)

	var hombro: Node3D = rig["hombro_izq"]
	var codo: Node3D = rig["codo_izq"]
	var talla: float = (e["reposo"] as Transform3D).basis.get_scale().x
	var largo: float = b.esqueleto.get_bone_rest(b._indice["Muneca"]).origin.length() * talla
	var hasta: Vector3 = (rig["mano_izq"] as Node3D).position.normalized() * largo
	# el arma, donde la deja la mano derecha (el esqueleto se copia más tarde: se cuenta desde el codo)
	var en_brazo := d.global_transform.affine_inverse() * arma.global_position
	var palma: Vector3 = (rig["codo_der"] as Node3D).global_transform * (d.transform * en_brazo)

	var agarre: Transform3D = b.agarre_en_muneca(POSE)
	agarre.origin *= talla
	var al_reves := agarre.affine_inverse()
	var alcance := codo.position.length() + largo - 0.01
	var sitio := apoyo
	var meta := Transform3D()
	for i in 8:   # si el brazo no llega, la mano se corre por el mango hacia la otra
		meta = _muneca(palma + base * sitio, base, float(e["giro"]), al_reves)
		var corta := apoyo * (1.0 - 0.1 * (i + 1))
		if meta.origin.distance_to(hombro.global_position) <= alcance or corta.length() < ENTRE_MANOS:
			break
		sitio = corta
	var punto := palma + base * sitio

	var suelto := [hombro.quaternion, codo.quaternion]
	Muneco._doblar(hombro, codo, hasta, meta.origin)
	Muneco._abrir_codo(hombro, codo, hasta, CODO, cuerpo)
	var natural: Vector3 = b.antebrazo_natural()
	var mejor: float = e["giro"]
	var menos := INF
	for i in 24:
		var g := i * TAU / 24.0
		var m := _muneca(punto, base, g, al_reves)
		var cuesta := (m.basis.inverse() * (codo.global_position - m.origin)).angle_to(natural) \
				+ absf(angle_difference(float(e["giro"]), g)) * 0.12
		if cuesta < menos:
			menos = cuesta
			mejor = g
	e["giro"] = mejor if float(e["peso"]) < 0.5 else lerp_angle(float(e["giro"]), mejor, 1.0 - exp(-20.0 * delta))
	meta = _muneca(punto, base, float(e["giro"]), al_reves)
	Muneco._doblar(hombro, codo, hasta, meta.origin)
	Muneco._abrir_codo(hombro, codo, hasta, CODO, cuerpo)
	meta.origin = codo.global_transform * hasta
	meta.basis = meta.basis.scaled(Vector3.ONE * talla)
	b.colocar_muneca(meta, codo.global_position, Muneco.MUNECA_TOPE)
	b.transform = codo.global_transform.affine_inverse() * b.global_transform
	var peso := smoothstep(0.0, 1.0, float(e["peso"]))
	if peso < 1.0:
		hombro.quaternion = (suelto[0] as Quaternion).slerp(hombro.quaternion, peso)
		codo.quaternion = (suelto[1] as Quaternion).slerp(codo.quaternion, peso)
		b.transform = (e["reposo"] as Transform3D).interpolate_with(b.transform, peso)
	return true


## La muñeca (global) para cerrar la mano en ese punto del mango, con el puño girado "g" alrededor del palo.
static func _muneca(punto: Vector3, base: Basis, g: float, agarre_al_reves: Transform3D) -> Transform3D:
	return Transform3D(base * Basis(Vector3.UP, g), punto) * agarre_al_reves


## ¿Esta mano sigue en el mango? Si ya nadie la pide, la devuelve a su sitio. Lo preguntan los muñecos al poner los dedos.
static func sigue(b: Node3D) -> bool:
	if not b.has_meta(CLAVE):
		return false
	var e: Dictionary = b.get_meta(CLAVE)
	if Time.get_ticks_msec() - int(e["ms"]) <= VALE_MS:
		return true
	b.transform = e["reposo"]
	b.soltar_muneca()
	b.remove_meta(CLAVE)
	return false


## El brazo como estaba antes de agarrar (para quien tenga que medirlo).
static func reposo(b: Node3D) -> Transform3D:
	return (b.get_meta(CLAVE) as Dictionary)["reposo"] if b.has_meta(CLAVE) else b.transform
