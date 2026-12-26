extends RefCounted
## CÓMO SE METE LA GENTE en los vehículos: de pie al lado de la puerta (u = 0) → sentada (u = 1).
## Para bajar es lo mismo al revés (u de 1 a 0), pero girando el cuerpo hacia afuera.
## Todo va en las coordenadas del vehículo, así que sirve para cualquiera: auto, bus, bote, moto...
##   - Da un paso hasta el borde, entra el pie de adentro, se sienta de lado y por último mete el de afuera,
##     que hasta entonces se queda APOYADO en el suelo (si no, parece que flota).
##   - En los que tienen techo, a mitad de camino agacha la espalda y la cabeza para no pegarse.
## Lo usa scripts/3d/subir_bajar.gd.

const Pose = preload("res://scripts/3d/vehiculos/pose_sentado.gd")


## Junta lo que hace falta. pies: dónde está parado (vehículo). alto: altura de su cadera de pie.
## inicio: cómo estaba el muñeco al empezar (vehículo), para salir de esa postura sin dar un salto, o null.
static func preparar(coche: Node3D, asiento: int, pies: Vector3, alto: float, baja: bool, inicio: Variant = null) -> Dictionary:
	var d: ModeloVehiculo = coche.dibujo
	var s: Transform3D = Pose.sitio(coche, asiento).orthonormalized()
	var fuera := pies - s.origin
	fuera.y = 0.0
	fuera = fuera.normalized() if fuera.length() > 0.05 else Vector3.LEFT
	var frente := -s.basis.z
	frente.y = 0.0
	frente = frente.normalized()
	# Al subir ya mira casi hacia adelante: entra de lado, no de cabeza. Al bajar, sale mirando hacia afuera.
	var mira := (fuera + frente * 0.5) if baja else (-fuera * 0.45 + frente)
	var de_pie := Basis.looking_at(mira.normalized(), Vector3.UP)
	var lado := 1.0 if s.basis.x.dot(fuera) > 0.0 else -1.0  # de qué lado del cuerpo queda la puerta
	var techo: bool = not coche.datos.abierto
	return {
		"asiento": s, "pies": pies, "alto": alto, "fuera": fuera, "de_pie": de_pie, "lado": lado,
		"techo": techo, "parado": coche.va_de_pie(),
		"pie": d.marca("asiento_%d_pie" % asiento, s * Vector3(0, -0.45, -0.45)),
		"apoyo": pies - fuera * minf(absf((pies - s.origin).dot(fuera)) * 0.35, 0.28),
		"inicio": inicio,
	}


## Pone el muñeco en el punto u del recorrido. donde: cómo se ve el vehículo ahora (mundo).
## mano: punto (mundo) donde agarra la mano de afuera, o null. k: cuánto se acerca en este cuadro (1 = ya).
static func poner(modelo: Node3D, rig: Dictionary, coche: Node3D, donde: Transform3D, p: Dictionary, u: float, mano: Variant, k: float) -> void:
	var s: Transform3D = p.asiento
	var fuera: Vector3 = p.fuera
	var lado: float = p.lado
	# --- Cadera: primero se mete de lado y, algo después, baja hasta el asiento
	var a: Vector3 = p.pies + Vector3.UP * float(p.alto)
	var c := s.origin
	var h := a.lerp(c, smoothstep(0.12, 0.8, u))
	h.y = lerpf(a.y, c.y, smoothstep(0.2, 0.88, u))
	if not p.techo:
		h.y += sin(PI * smoothstep(0.12, 0.88, u)) * 0.1  # pasa por encima del borde
	var giro := Quaternion(p.de_pie as Basis).slerp(Quaternion(s.basis), smoothstep(0.1, 0.75, u))
	var cadera: Node3D = rig["cadera"]
	cadera.position.x = lerpf(cadera.position.x, 0.0, k)
	cadera.position.z = lerpf(cadera.position.z, 0.0, k)
	var base := (donde * Transform3D(Basis(giro), h)).orthonormalized()
	modelo.global_transform = base
	modelo.global_position += base.origin - cadera.global_position
	if p.inicio != null:
		modelo.global_transform = (donde * (p.inicio as Transform3D)).interpolate_with(modelo.global_transform, smoothstep(0.0, 0.25, u))
	# --- Espalda y cabeza: se agacha al pasar por debajo del techo (y ya está derecho antes de acabar)
	var agacha := smoothstep(0.12, 0.5, u) * (1.0 - smoothstep(0.62, 0.97, u)) * (0.7 if p.techo else 0.25)
	Pose._girar(rig["tronco"], Vector3(-agacha + 0.1 * u, 0.0, lado * agacha * 0.4), k)
	Pose._girar(rig["cabeza"], Vector3(agacha * 0.45, 0.0, 0.0), k)
	# --- Pies: el de afuera da un paso y aguanta el peso, entra el de adentro y al final el de afuera
	var pierna: float = rig.get("pantorrilla") if rig.get("pantorrilla") != null else 0.42
	var ancho := 0.07 if p.parado else 0.1
	for q in [-1.0, 1.0]:
		var suf := "izq" if q < 0.0 else "der"
		var adentro: bool = q != lado
		var t := smoothstep(0.16, 0.5, u) if adentro else smoothstep(0.64, 0.97, u)
		var desde: Vector3 = p.pies + (p.de_pie as Basis).x * q * 0.11
		if not adentro:
			var paso := smoothstep(0.0, 0.2, u)
			desde = desde.lerp(p.apoyo, paso) + Vector3.UP * sin(PI * paso) * 0.07
		var hasta: Vector3 = (p.pie as Vector3) + s.basis.x * q * ancho
		var pie := desde.lerp(hasta, t) + Vector3.UP * (0.05 + sin(PI * t) * 0.22)
		Pose.ik(rig["muslo_" + suf], rig["rodilla_" + suf], Vector3(0, -pierna, -0.04), donde * pie,
			Vector3(q * 0.3, 0.35, -1.0), -1.0, k)
	# --- Manos: la de adentro va al volante. La de afuera se apoya en la puerta al empezar, se suelta
	# mientras se sienta (si no, el codo queda por encima de la cabeza) y la vuelve a buscar para cerrarla
	var en_puerta := 1.0 - smoothstep(0.22, 0.42, u) + smoothstep(0.82, 1.0, u)
	var tronco: Node3D = rig["tronco"]
	for q in [-1.0, 1.0]:
		var suf := "izq" if q < 0.0 else "der"
		var m := Vector3(0.0, -0.245, -0.01)
		if rig.get("mano_der") != null:
			m = (rig["mano_der"] as Node3D).position
		m.x *= q
		var suelta := base * Vector3(q * 0.3, -0.05, -0.14).lerp(Vector3(q * 0.2, 0.14, -0.32), smoothstep(0.2, 0.6, u))
		var meta := suelta
		if q == lado and mano != null:
			meta = suelta.lerp(mano, en_puerta)
		elif q != lado and coche.agarre(q) != null and (s.origin - Pose.sitio(coche, 1).origin).length() < 0.05:
			meta = suelta.lerp(donde * (coche.agarre(q) as Vector3), smoothstep(0.25, 0.8, u))
		# El codo siempre hacia abajo y hacia afuera, aunque la espalda esté agachada
		var polo := tronco.global_basis.orthonormalized().inverse() * (base.basis * Vector3(q, -0.8, 0.3))
		Pose.ik(rig["hombro_" + suf], rig["codo_" + suf], m, meta, polo, 1.0, k)


## Montarse en la bici: parado al lado (u = 0) → en el sillín (u = 1), siempre mirando hacia adelante.
## La pierna de afuera pasa por encima de la rueda de atrás. lado: de qué lado de la bici está (+1 derecha).
static func montar(modelo: Node3D, rig: Dictionary, bici: Node3D, donde: Transform3D, lado: float, alto: float, atras: float, u: float, k: float) -> void:
	var cadera: Node3D = rig["cadera"]
	var t := smoothstep(0.15, 1.0, u)
	var h := Vector3(lado * 0.42, alto, 0.0).lerp(Vector3(0.0, 0.99, atras), t) + Vector3.UP * sin(PI * t) * 0.05
	cadera.position.x = lerpf(cadera.position.x, 0.0, k)
	cadera.position.z = lerpf(cadera.position.z, 0.0, k)
	var base := (donde * Transform3D(Basis.IDENTITY, h)).orthonormalized()
	modelo.global_transform = base
	modelo.global_position += base.origin - cadera.global_position
	var arco := sin(PI * t)
	Pose._girar(rig["tronco"], Vector3(-0.22 - arco * 0.3, 0.0, -lado * arco * 0.12), k)
	Pose._girar(rig["cabeza"], Vector3(0.12 + arco * 0.2, 0.0, 0.0), k)
	var pierna: float = rig.get("pantorrilla") if rig.get("pantorrilla") != null else 0.42
	for q in [-1.0, 1.0]:
		var suf := "izq" if q < 0.0 else "der"
		var pie := Vector3(lado * 0.42 + q * 0.1, 0.05, 0.02)
		if q == lado:  # el del lado donde estás: se queda en el suelo
			pie = pie.lerp(Vector3(lado * 0.3, 0.05, 0.02), t)
		else:  # el otro pasa por atrás, por encima de la rueda
			pie = pie.lerp(Vector3(-lado * 0.24, 0.12, 0.05), t) + Vector3(0.0, arco * 0.85, arco * 0.62)
		Pose.ik(rig["muslo_" + suf], rig["rodilla_" + suf], Vector3(0, -pierna, -0.04), donde * pie,
			Vector3(q * 0.3, 0.25, -1.0), -1.0, k)
		var m := Vector3(0.0, -0.245, -0.01)
		if rig.get("mano_der") != null:
			m = (rig["mano_der"] as Node3D).position
		m.x *= q
		var puno: Vector3 = bici.get("puno_manillar") if bici.get("puno_manillar") != null else Vector3(0.3, 0.14, 0.06)
		var meta: Vector3 = (bici.manillar as Node3D).global_transform * (puno * Vector3(q, 1, 1))
		Pose.ik(rig["hombro_" + suf], rig["codo_" + suf], m, meta, Vector3(q, -0.35, 0.45), 1.0, k)
