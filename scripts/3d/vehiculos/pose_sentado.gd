extends RefCounted
## CÓMO SE SIENTA LA GENTE en los vehículos. Vale para tu personaje y para los demás jugadores:
## recibe las articulaciones del muñeco y las lleva al asiento: la cadera a "asiento_N", los pies a
## "asiento_N_pie" y, si conduce, las manos al volante o al manillar.

## Las articulaciones de tu personaje (jugador_3d.gd), con los mismos nombres que las de los demás.
static func piezas_de(j: Node) -> Dictionary:
	var r := {}
	for n in ["cadera", "tronco", "cabeza", "hombro_izq", "hombro_der", "codo_izq", "codo_der",
			"muslo_izq", "muslo_der", "rodilla_izq", "rodilla_der"]:
		r[n] = j.get(n)
	r["mano_der"] = j.get("_mano_der")
	r["pantorrilla"] = j.get("_pantorrilla")
	return r


## Lo que ocupa una persona sentada, de la cadera a la punta del pelo (metros).
const CABE_SENTADO := 0.97


## Dónde va la cadera. En los autos bajos te hundes un poco en el asiento para no asomar por el techo.
static func sitio(coche: Node3D, asiento: int) -> Transform3D:
	var s: Transform3D = coche.sitio(asiento)
	if not coche.datos.abierto and not coche.va_de_pie():
		s.origin.y -= clampf(CABE_SENTADO - (coche.alto_caja() - s.origin.y), 0.0, 0.14)
	return s


## donde: cómo se ve el vehículo ahora (mundo). asiento: número de asiento.
## mira: hacia dónde mira la cabeza respecto al asiento (radianes). delta: para que no dé saltos.
static func sentar(modelo: Node3D, rig: Dictionary, coche: Node3D, donde: Transform3D, asiento: int, delta: float, mira := 0.0) -> void:
	var d: ModeloVehiculo = coche.dibujo
	var local := sitio(coche, asiento)
	var de_pie: bool = coche.va_de_pie()
	var conduce := asiento == 1
	var moto: bool = conduce and (d.tiene("manillar") and not de_pie)
	var cadera: Node3D = rig["cadera"]
	var base := (donde * local).orthonormalized()
	# El cuerpo entero se pone de forma que la cadera caiga justo en el asiento
	modelo.global_transform = Transform3D(base.basis, base.origin - base.basis.y * cadera.position.y)
	cadera.position.x = 0.0
	cadera.position.z = 0.0
	modelo.global_position += base.origin - cadera.global_position
	var k := 1.0 - exp(-14.0 * delta)
	var curva := clampf(coche.acel_local.x * 0.018, -0.2, 0.2)
	var empuje := clampf(coche.acel_local.z * 0.02, -0.25, 0.25)
	var echado := -0.05 if de_pie else (-0.24 if moto else 0.1)
	var en_moto: bool = moto and coche.datos.motor == "moto" and Fisica.on("moto_nueva")
	if en_moto:
		# Va con la moto: echado hacia el manubrio, metido un poco en la curva y con la cabeza derecha.
		# En caballito se cuelga hacia atrás con los brazos estirados y mira al frente.
		var arriba: float = coche.parte_caballito()
		empuje = clampf(coche.acel_local.z * 0.01, -0.08, 0.08)
		echado = lerpf(-0.36, -0.2, arriba)
		curva = coche.ladeo() * 0.12
		_girar(rig["tronco"], Vector3(echado - empuje, 0.0, curva), k * 0.6)
		_girar(rig["cabeza"], Vector3(-echado * 0.75 - coche.caballito * 0.75, clampf(mira + coche.ladeo() * 0.45, -1.2, 1.2), -coche.ladeo() * 0.6), k * 0.6)
	else:
		_girar(rig["tronco"], Vector3(echado - empuje, 0.0, curva), k)
		_girar(rig["cabeza"], Vector3(-echado * 0.6 + empuje * 0.5, clampf(mira, -1.2, 1.2), -curva * 0.8), k)
	# --- Pies
	var pie_c: Vector3 = d.marca("asiento_%d_pie" % asiento, local * Vector3(0, -0.45, -0.45))
	if asiento == 1 and coche.modelo == "bici_carga" and d.pieza("pedales"):
		pie_c = d.pieza("pedales").transform.origin
	var ancho := 0.1
	var lado := local.basis.x * ancho
	var fase: float = coche.fase_pedal() if coche.has_method("fase_pedal") else 0.0
	var sube := Vector3(0, sin(fase), cos(fase)) * (0.15 if fase != 0.0 else 0.0)
	var pierna: float = rig.get("pantorrilla") if rig.get("pantorrilla") != null else 0.42
	var pie := Vector3(0, -pierna, -0.04)
	var abre := 0.55 if moto else 0.3
	var alto := Vector3.UP * 0.05
	if de_pie:
		lado = local.basis.x * 0.07
	ik(rig["muslo_izq"], rig["rodilla_izq"], pie, donde * (pie_c - lado + sube + alto), Vector3(-abre, 0.35, -1.0), -1.0, k)
	ik(rig["muslo_der"], rig["rodilla_der"], pie, donde * (pie_c + lado - sube + alto), Vector3(abre, 0.35, -1.0), -1.0, k)
	# --- Manos
	for s in [-1.0, 1.0]:
		var suf := "izq" if s < 0.0 else "der"
		var hombro: Node3D = rig["hombro_" + suf]
		var codo: Node3D = rig["codo_" + suf]
		var m := Vector3(0.0, -0.245, -0.01)
		if rig.get("mano_der") != null:
			m = (rig["mano_der"] as Node3D).position
		m.x *= s
		var agarre: Variant = coche.agarre(s) if conduce else null
		if agarre == null:
			# Los pasajeros llevan las manos en las rodillas
			var rodilla: Node3D = rig["rodilla_" + suf]
			ik(hombro, codo, m, rodilla.global_position + base.basis.y * 0.1 + base.basis.z * 0.1, Vector3(s, -0.4, 0.5), 1.0, k)
		else:
			ik(hombro, codo, m, donde * (agarre as Vector3), Vector3(s, -0.4, 0.4) if en_moto else Vector3(s, -0.55, 0.3), 1.0, 1.0 if en_moto else 1.0 - exp(-25.0 * delta))


## Deja el muñeco como estaba para volver a andar.
static func soltar(modelo: Node3D, rig: Dictionary) -> void:
	modelo.transform = Transform3D(Basis(Vector3.UP, modelo.global_rotation.y), Vector3.ZERO)
	for n in ["tronco", "cabeza", "hombro_izq", "hombro_der", "codo_izq", "codo_der",
			"muslo_izq", "muslo_der", "rodilla_izq", "rodilla_der"]:
		if rig.get(n) != null:
			(rig[n] as Node3D).rotation = Vector3.ZERO


static func _girar(pieza: Node3D, meta: Vector3, k: float) -> void:
	pieza.quaternion = pieza.quaternion.slerp(Quaternion.from_euler(meta), k).normalized()


## Brazo o pierna que llega a un punto (la misma cuenta que jugador_3d.gd, _ik_miembro).
static func ik(raiz: Node3D, medio: Node3D, punta: Vector3, objetivo: Vector3, polo: Vector3, signo: float, k: float) -> void:
	var padre := raiz.get_parent() as Node3D
	var v := padre.global_transform.affine_inverse() * objetivo - raiz.position
	var u := medio.position * raiz.scale
	var f := punta * medio.scale
	var d := v.length()
	if d < 0.02:
		return
	var lo := 0.05
	var hi := 2.6
	var ang := lo
	if d <= (u + Basis(Vector3.RIGHT, signo * hi) * f).length():
		ang = hi
	elif d < (u + Basis(Vector3.RIGHT, signo * lo) * f).length():
		for i in 14:
			ang = (lo + hi) * 0.5
			if (u + Basis(Vector3.RIGHT, signo * ang) * f).length() > d:
				lo = ang
			else:
				hi = ang
	var w := u + Basis(Vector3.RIGHT, signo * ang) * f
	var a1 := w.normalized()
	var b1 := (u - a1 * u.dot(a1)).normalized()
	var a2 := v.normalized()
	var b2 := (polo - a2 * polo.dot(a2)).normalized()
	var q := (Basis(a2, b2, a2.cross(b2)) * Basis(a1, b1, a1.cross(b1)).transposed()).get_rotation_quaternion()
	raiz.quaternion = raiz.quaternion.slerp(q, k).normalized()
	medio.rotation = Vector3(lerp_angle(medio.rotation.x, signo * ang, k), lerp_angle(medio.rotation.y, 0.0, k), lerp_angle(medio.rotation.z, 0.0, k))
