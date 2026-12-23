extends RefCounted
## GUIDO SACA EL CELULAR (P3-84), visto desde fuera (tercera persona, y los otros jugadores online).
## Al abrir el celular con la M, la mano derecha baja al bolsillo, saca el teléfono y lo sube delante
## del pecho, cerca de la cara, con la pantalla hacia los ojos; la cabeza se inclina a mirarlo.
## Al guardarlo hace lo mismo al revés.
## Lo usan scripts/3d/jugador_3d.gd (tu muñeco) y scripts/3d/jugador_remoto.gd (el de los demás),
## con el Guido nuevo (HD) y con el de caricatura.
##
## CÓMO AGARRA: en el Guido nuevo el teléfono va apoyado en la palma (delante de ella), con los dedos
## por los costados; en el viejo (mano de bloque) va metido en el puño con la pantalla asomando por
## encima de los nudillos. El brazo se coloca con cinemática inversa (se elige dónde va la mano, delante
## del pecho y cerca de la cara, y el codo se acomoda doblado y pegado al cuerpo) y luego se gira la
## muñeca (el antebrazo sobre sí mismo) hasta que la pantalla mira a los ojos.
## Fotos desde varios ángulos: tools/pruebas_celular/capturar_agarre.gd.
##
##   t = 0 guardado · 0..0.3 la mano va al bolsillo · 0.3..1 sube el teléfono.

const TIEMPO := 0.5  # segundos en sacarlo (y en guardarlo)
const BOLSILLO := 0.3  # a partir de aquí el teléfono está en la mano

## Postura de "buscar en el bolsillo" (ángulos de las articulaciones)
const POSE_BOLSILLO := {"hombro_der": Vector3(-0.25, 0.0, 0.12), "codo_der": Vector3(0.35, 0, 0)}
## Dónde va la mano (el puño) leyendo: en coordenadas del pecho (X derecha, Y arriba, -Z delante)
static var MANO_LEYENDO := Vector3(0.095, 0.28, -0.38)
## El Guido viejo tiene los hombros más anchos y el puño más grande: la mano va más cerca del pecho
const MANO_LEYENDO_VIEJO := Vector3(0.1, 0.16, -0.36)
## Hacia dónde apunta el codo: abajo y hacia fuera (pegado al costado)
const POLO_CODO := Vector3(1.0, -1.2, 0.3)
## Los ojos, en coordenadas de la cabeza (a dónde mira la pantalla)
const OJOS := Vector3(0.0, 0.12, -0.1)
static var CABEZA_LEYENDO := -0.6196  # cuánto baja la cabeza (radianes)
## Modo linterna (celular cerrado con la luz prendida): la mano un poco hacia delante, a la altura
## del pecho, alumbrando el camino; la cabeza no baja. Mismo espacio que MANO_LEYENDO (del pecho).
static var MANO_ALUMBRANDO := Vector3(0.13, 0.12, -0.44)

## Con qué cuerpo se ajustaron esos números (el Guido de siempre): dónde tenía la cabeza y cuánto le medía el
## antebrazo. Los personajes nuevos guardan la misma distancia a la cara, a la medida de su brazo.
const CABEZA_GUIDO := Vector3(0.0, 0.376, 0.0)
const ANTEBRAZO_GUIDO := 0.3407
const LEJOS_DE_CARA := Vector3(0.0, -0.05, -0.03)  # y un poco más, que no se tapen la cara

## El teléfono en la palma (coordenadas de la mano: Y hacia los dedos, -X hacia donde mira la palma)
const AGARRE := Vector3(-0.05, 0.035, 0.0)  # centro del teléfono: delante de la palma
const LARGO := 0.198
const ANCHO := 0.088
const GRUESO := 0.025
## El Guido viejo tiene la mano como un bloque (una manopla): ahí el teléfono va metido en el puño,
## con la parte de las teclas dentro y la pantalla asomando por encima de los nudillos.
const AGARRE_VIEJO := Vector3(0.0, 0.085, 0.0)
## Teléfono enderezado: cuánto va delante de la palma (hacia los ojos) y cuánto más arriba que la mano
static var DELANTE_PALMA := 0.055
static var ARRIBA_PALMA := 0.03
## y cuánto se corre hacia la punta de los dedos (así queda entre el pulgar y las yemas, no pegado al pulgar)
static var HACIA_DEDOS := 0.045
## 1 = la pantalla apunta derecho a los ojos (inclinada); menos = el teléfono más de pie
static var VERTICAL := 0.405
## Ajustes finos del teléfono enderezado (se tocan con tools/pruebas_celular/ajustar_celular.sh):
## giro extra (grados: inclinar, girar, ladear) y tamaño (1 = el de LARGO/ANCHO/GRUESO)
static var GIRO := Vector3.ZERO
static var TAMANO := 1.0
## Manos nuevas: dónde va el teléfono respecto al agarre de la mano (metros) y cuánto se gira la muñeca (grados)
static var EN_AGARRE := Vector3.ZERO
static var GIRO_MUNECA := 51.5
const PANTALLA := Vector3(-1, 0, 0)  # la pantalla mira para el mismo lado que la palma (la espalda, contra la palma)

const AgarreCelular := preload("res://scripts/celular/agarre_celular.gd")

static var _materiales := {}  # compartidos por todos los muñecos (se crean una vez, al cargar)


static func _material(nombre: String) -> StandardMaterial3D:
	if _materiales.has(nombre):
		return _materiales[nombre]
	var m := StandardMaterial3D.new()
	match nombre:
		"carcasa":
			m.albedo_color = Color(0.17, 0.2, 0.24)
			m.roughness = 0.75
		"pantalla":
			# La luz verde de la pantalla (de noche se ve que alguien está mirando el teléfono)
			m.albedo_color = Color(0.64, 0.74, 0.5)
			m.emission_enabled = true
			m.emission = Color(0.55, 0.72, 0.4)
			m.emission_energy_multiplier = 1.6
			m.roughness = 0.3
		"teclas":
			m.albedo_color = Color(0.7, 0.73, 0.76)
			m.roughness = 0.6
	_materiales[nombre] = m
	return m


## El teléfono en la mano derecha (escondido hasta que se saca).
## ¿Este muñeco lleva el Guido nuevo (mano con dedos)? Lo pone guido_hd.gd como hijo "GuidoHD" de la raíz.
## Manos nuevas (P3-90): si el muñeco las tiene, el teléfono se cuelga del agarre "telefono" de la mano
## derecha (los dedos lo rodean). Se busca una vez, la primera vez que se saca.
static func _pasar_a_mano_nueva(tel: Node3D, mano: Node, lado := "Der") -> void:
	tel.set_meta("buscado", true)
	var n := mano.get_parent()
	while n != null:
		var hd := Personajes.con_manos(n)
		if hd != null:
			var b = hd.get("brazo_" + lado.to_lower())
			if b != null and b.agarre("telefono") != null:
				tel.reparent(b.agarre("telefono"), false)
				tel.set_meta("agarre_nuevo", true)
			return
		n = n.get_parent()


static func _es_hd(mano: Node) -> bool:
	var n := mano.get_parent()
	while n != null:
		if Personajes.con_manos(n) != null:
			return true
		n = n.get_parent()
	return false


static func crear(mano: Node3D, capa: int, lado := "Der") -> Node3D:
	var tel := Node3D.new()
	tel.name = "CelularEnMano"
	tel.visible = false
	mano.add_child(tel)
	var hd := _es_hd(mano)
	tel.set_meta("hd", hd)
	tel.position = (AGARRE if hd else AGARRE_VIEJO) * Vector3(-1.0 if lado == "Izq" else 1.0, 1, 1)
	tel.set_meta("sitio", tel.position)
	# Medidas del teléfono en los ejes de la mano: largo en Y (hacia los dedos), ancho en Z, grueso en X
	var cara := PANTALLA.x * (GRUESO / 2.0 + 0.001)
	for p in [[Vector3(GRUESO, LARGO, ANCHO), Vector3.ZERO, "carcasa"],
			[Vector3(0.002, LARGO * 0.42, ANCHO * 0.78), Vector3(cara, LARGO * 0.2, 0), "pantalla"],
			[Vector3(0.002, LARGO * 0.3, ANCHO * 0.75), Vector3(cara, -LARGO * 0.25, 0), "teclas"]]:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = p[0]
		mi.mesh = b
		mi.position = p[1]
		mi.material_override = _material(p[2])
		mi.layers = capa
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tel.add_child(mi)
	return tel


## Avanza "t" hacia 1 (sacarlo) o 0 (guardarlo).
static func avanzar(t: float, sacado: bool, delta: float) -> float:
	return move_toward(t, 1.0 if sacado else 0.0, delta / TIEMPO)


## Pone la postura encima de la de andar (después de animar el resto). "rig": nombre -> articulación.
## "lado": "Der" (de siempre) o "Izq": alumbrando con la izquierda mientras la derecha lleva la pistola.
## "alumbra" 0..1: modo linterna en vez de leer; "corre" 0..1 y "fase" (el paso): corriendo, el brazo se balancea.
static func posar(rig: Dictionary, t: float, telefono: Node3D, alumbra := 0.0, fase := 0.0, corre := 0.0, lado := "Der") -> void:
	if telefono:
		telefono.visible = t > BOLSILLO
	if t <= 0.0:
		return
	var l := lado.to_lower()
	var signo := -1.0 if lado == "Izq" else 1.0   # la izquierda es el espejo de la derecha
	var bolsillo_hombro: Vector3 = POSE_BOLSILLO["hombro_der"] * Vector3(1, signo, signo)
	var bolsillo_codo: Vector3 = POSE_BOLSILLO["codo_der"]
	var hombro: Node3D = rig.get("hombro_" + l)
	var codo: Node3D = rig.get("codo_" + l)
	var mano: Node3D = rig.get("mano_" + l)
	if hombro == null or codo == null or mano == null:
		return
	if t < BOLSILLO:
		var k := smoothstep(0.0, 1.0, t / BOLSILLO)
		_mezclar(rig, "hombro_" + l, bolsillo_hombro, k)
		_mezclar(rig, "codo_" + l, bolsillo_codo, k)
		return
	var k2 := smoothstep(0.0, 1.0, (t - BOLSILLO) / (1.0 - BOLSILLO))
	# Desde el bolsillo...
	hombro.rotation = bolsillo_hombro
	var q_bolsillo := hombro.quaternion
	# ...hasta leer: cinemática inversa del brazo y giro de la muñeca
	var pecho := hombro.get_parent() as Node3D
	var hd: bool = telefono == null or telefono.get_meta("hd", true)
	var en_pecho: Vector3 = (MANO_LEYENDO if hd else MANO_LEYENDO_VIEJO).lerp(MANO_ALUMBRANDO, alumbra)
	en_pecho.x *= signo
	if rig.has("personaje") and rig.get("cabeza"):   # personajes nuevos: cada cuerpo tiene la cabeza y el brazo en otro lado
		en_pecho = (rig["cabeza"] as Node3D).position + (en_pecho - CABEZA_GUIDO) * (mano.position.length() / ANTEBRAZO_GUIDO) + LEJOS_DE_CARA * (1.0 - alumbra)
	if corre > 0.0:   # corriendo con la luz: el brazo va y viene con el paso (la luz baila)
		en_pecho += Vector3(sin(fase) * 0.06, absf(cos(fase)) * 0.07 - 0.03, cos(fase) * 0.09) * corre
	var objetivo := pecho.global_transform * en_pecho
	var r := _ik(hombro, codo, mano.position, objetivo, POLO_CODO * Vector3(signo, 1, 1))
	hombro.quaternion = q_bolsillo.slerp(r[0], k2)
	var eje := mano.position.normalized()  # el antebrazo (del codo a la mano): la muñeca gira sobre él
	if telefono and not telefono.get_meta("buscado", false):
		_pasar_a_mano_nueva(telefono, mano, lado)
	var nueva: bool = telefono != null and telefono.get_meta("agarre_nuevo", false)
	var giro := deg_to_rad(GIRO_MUNECA) * signo if nueva else _giro_muneca(codo, mano, eje, rig.get("cabeza"), float(r[1]), signo)
	codo.quaternion = Quaternion(Vector3.RIGHT, lerpf(bolsillo_codo.x, float(r[1]), k2)) * Quaternion(eje, giro * k2)
	# La cabeza baja a mirar el teléfono
	_mezclar(rig, "cabeza", Vector3(CABEZA_LEYENDO, 0, 0), k2 * (1.0 - alumbra))
	# El teléfono se endereza: de pie, con la pantalla hacia los ojos, delante de la palma
	if nueva:
		# En el agarre de la mano nueva: Y = arriba del teléfono, Z = sale de la pantalla (la nuestra es -X)
		# Igual que en primera persona (scripts/celular/agarre_celular.gd), a tamaño normal
		var en_mano := AgarreCelular.celular_en_mano(lado)
		telefono.transform = en_mano * Transform3D(Basis(Vector3.UP, PI / 2) * Basis.from_scale(Vector3.ONE * TAMANO), Vector3.ZERO)
	elif telefono and telefono.visible and rig.get("cabeza"):
		_enderezar(telefono, mano, rig["cabeza"], k2)


## Pone el teléfono vertical delante de la mano (entre la palma y los ojos), con la pantalla mirando a los ojos.
static func _enderezar(tel: Node3D, mano: Node3D, cabeza: Node3D, k: float) -> void:
	var s := mano.global_basis.get_scale().x
	var pegado := mano.global_transform * Transform3D(Basis(), tel.get_meta("sitio", AGARRE))
	var ojos := cabeza.global_transform * OJOS
	var p := mano.global_position
	var n := (ojos - p).normalized()
	# Más vertical: la pantalla mira a los ojos pero inclinada solo un poco hacia arriba
	n = Vector3(n.x, n.y * VERTICAL, n.z).normalized()
	var y := (Vector3.UP - n * Vector3.UP.dot(n)).normalized()
	var x := -n  # la pantalla está en la cara -X
	var z := x.cross(y)
	var dedos := mano.global_basis.y.normalized()
	dedos = (dedos - n * dedos.dot(n)).normalized()
	var centro := p + n * DELANTE_PALMA * s + y * ARRIBA_PALMA * s + dedos * HACIA_DEDOS * s
	var giro := Basis.from_euler(Vector3(deg_to_rad(GIRO.x), deg_to_rad(GIRO.y), deg_to_rad(GIRO.z)))
	var derecho := Transform3D(Basis(x, y, z) * giro * Basis.from_scale(Vector3.ONE * s * TAMANO), centro)
	tel.global_transform = pegado.interpolate_with(derecho, k)


## Cinemática inversa de un brazo de dos piezas (la misma idea que _ik_miembro de jugador_3d.gd):
## devuelve [giro del hombro (Quaternion), doblez del codo (radianes)] para que la mano llegue a "objetivo".
static func _ik(raiz: Node3D, medio: Node3D, punta: Vector3, objetivo: Vector3, polo: Vector3) -> Array:
	var padre := raiz.get_parent() as Node3D
	var obj := padre.global_transform.affine_inverse() * objetivo
	var u := medio.position * raiz.scale
	var f := punta * medio.scale
	var v := obj - raiz.position
	var d := v.length()
	var lo := 0.05
	var hi := 2.6
	var ang := lo
	if d <= (u + Basis(Vector3.RIGHT, hi) * f).length():
		ang = hi
	elif d < (u + Basis(Vector3.RIGHT, lo) * f).length():
		for i in 18:
			ang = (lo + hi) * 0.5
			if (u + Basis(Vector3.RIGHT, ang) * f).length() > d:
				lo = ang
			else:
				hi = ang
	var w: Vector3 = u + Basis(Vector3.RIGHT, ang) * f
	var a1 := w.normalized()
	var b1 := (u - a1 * u.dot(a1)).normalized()
	var a2 := v.normalized()
	var b2 := (polo - a2 * polo.dot(a2)).normalized()
	var origen := Basis(a1, b1, a1.cross(b1))
	var destino := Basis(a2, b2, a2.cross(b2))
	return [(destino * origen.transposed()).get_rotation_quaternion(), ang]


## Cuánto girar el antebrazo sobre sí mismo para que la pantalla mire a los ojos (se prueba cada 15°).
static func _giro_muneca(codo: Node3D, mano: Node3D, eje: Vector3, cabeza: Node3D, doblez: float, signo := 1.0) -> float:
	if cabeza == null:
		return 0.0
	var ojos := cabeza.global_transform * OJOS
	var mejor := 0.0
	var puntos := -INF
	for i in 24:
		var g := -PI + TAU * i / 24.0
		codo.quaternion = Quaternion(Vector3.RIGHT, doblez) * Quaternion(eje, g)
		var m := mano.global_transform
		var centro := m * (AGARRE * Vector3(signo, 1, 1))
		var normal := (m.basis * PANTALLA * signo).normalized()
		var p := normal.dot((ojos - centro).normalized())
		if p > puntos:
			puntos = p
			mejor = g
	return mejor


static func _mezclar(rig: Dictionary, nombre: String, pose: Vector3, k: float) -> void:
	var n: Node3D = rig.get(nombre)
	if n == null:
		return
	var r := n.rotation
	n.rotation = Vector3(lerp_angle(r.x, pose.x, k), lerp_angle(r.y, pose.y, k), lerp_angle(r.z, pose.z, k))
