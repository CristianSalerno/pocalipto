extends RefCounted
## CHOQUES SUAVES (30/12/2026, pedido por Pablo: "en bici todo te frena de golpe"). Interruptor F2 "choques_suaves".
##  - De refilón: sigues a lo largo del obstáculo, perdiendo solo un poco, y el morro se endereza solo.
##  - Contra algo fino (un poste, un árbol, una esquina): te corre hacia el lado que está libre.
##  - De frente contra una pared: frena un poco antes en vez de clavarse.
##  - Lo bajito (bordillos, escalones, maderas): la rueda lo sube.
## Nada de esto deja entrar en los objetos: el cuerpo sigue chocando con move_and_slide y, si aun así
## algo te aprisiona, "sacar_de_dentro" te devuelve al último sitio libre.

const DE_FRENTE := 0.82  # coseno: a partir de aquí es un choque de frente
const SUBE := 0.32  # lo más alto que sube la rueda (m)


## Forma de la bici: lados rectos y puntas en cuña (resbala en las esquinas), y por debajo deja pasar lo bajito.
static func forma_bici() -> ConvexPolygonShape3D:
	var puntos := PackedVector3Array()
	for y in [SUBE, 1.15]:
		for p in [Vector2(0.09, 0.88), Vector2(0.24, 0.62)]:
			for x in [-1.0, 1.0]:
				for z in [-1.0, 1.0]:
					puntos.append(Vector3(p.x * x, y, p.y * z))
	var f := ConvexPolygonShape3D.new()
	f.points = puntos
	return f


static func es_firme(otro: Object) -> bool:
	if otro is CharacterBody3D:
		return otro.is_in_group("vehiculos") or otro.is_in_group("bicis")  # (un coche parado es tan firme como una pared)
	return otro != null and not (otro is RigidBody3D)


## Lado libre para esquivar algo fino: el vector hacia ese lado, o ZERO si es una pared.
static func hueco(cuerpo: CharacterBody3D, rumbo: Vector3, paso: float, avance: float) -> Vector3:
	var lado := rumbo.cross(Vector3.UP).normalized()
	# (se mide un pelo más atrás: apoyado en el obstáculo, el propio roce contaría como "no hay lugar")
	var desde := cuerpo.global_transform
	desde.origin -= rumbo * 0.08
	for cuanto: float in [paso * 0.35, paso * 0.7, paso]:
		for s: float in [1.0, -1.0]:
			var corrido: Vector3 = lado * s * cuanto
			if cuerpo.test_move(desde, corrido):
				continue
			var t := desde
			t.origin += corrido
			if not cuerpo.test_move(t, rumbo * (avance + 0.08)):
				return lado * s
	return Vector3.ZERO


## Velocidad después de tocar algo firme. n: normal en el plano; previa: la que llevaba.
static func tras_golpe(cuerpo: CharacterBody3D, previa: Vector3, n: Vector3, paso: float) -> Vector3:
	var rapidez := previa.length()
	var vn := previa.dot(n)
	if rapidez < 0.05 or vn >= 0.0:
		return previa
	var rumbo := previa / rapidez
	var frontal := -vn / rapidez
	var tangente := previa - n * vn
	if frontal < DE_FRENTE:
		# Conserva casi toda la rapidez, solo que a lo largo del obstáculo
		return tangente.normalized() * rapidez * lerpf(0.995, 0.86, frontal / DE_FRENTE)
	var lado := hueco(cuerpo, rumbo, paso, 0.6)
	if lado != Vector3.ZERO:
		return rumbo * rapidez * 0.9 * (1.0 - frontal * 0.35) + lado * maxf(1.8, rapidez * 0.35)
	return tangente * 0.9 + n * minf(-vn * 0.08, 0.35)


## Pone el morro (o la cola, marcha atrás) a lo largo de la pared que toca: si no, las ruedas vuelven a meterlo contra ella.
## Devuelve la velocidad: lo que gira el morro no se pierde en las cubiertas.
static func enderezar(coche: CharacterBody3D, n: Vector3, delta: float) -> Vector3:
	var v: Vector3 = coche.vel
	var morro := -coche.global_transform.basis.z
	morro.y = 0.0
	if morro.dot(v) < 0.0:
		morro = -morro
	var tangente := v - n * v.dot(n)
	# (si el morro ya mira para afuera es que el que maneja se está yendo: no se lo trae de vuelta)
	if tangente.length() < 0.8 or morro.dot(n) >= 0.0 or morro.dot(tangente) <= 0.0:
		return v
	var falta := morro.signed_angle_to(tangente, Vector3.UP)
	if absf(falta) < 0.01:
		return v
	var tope := clampf(v.length() * 0.9, 1.0, 5.5) * delta
	coche.rotation.y += clampf(falta, -tope, tope)
	if coche.giro_vel * falta < 0.0:
		coche.giro_vel = 0.0
	# Mientras gira, la velocidad ya va a lo largo de la pared
	var recta := tangente.normalized() * v.length()
	return v.lerp(recta, 1.0 - exp(-14.0 * delta))


## Mira un poco adelante. Devuelve {} o {"tope": rapidez máxima, "giro": hacia dónde enderezar (rad)}.
static func adelante(cuerpo: CharacterBody3D, v: Vector3, paso: float, frenada: float) -> Dictionary:
	var rapidez := v.length()
	if rapidez < 1.0:
		return {}
	var rumbo := v / rapidez
	var c := KinematicCollision3D.new()
	var lejos := rapidez * rapidez / (2.0 * frenada) + 0.35
	if not cuerpo.test_move(cuerpo.global_transform, rumbo * lejos, c) or not es_firme(c.get_collider()):
		return {}
	var n := c.get_normal()
	n.y = 0.0
	if n.length() < 0.3:
		return {}
	n = n.normalized()
	var frontal := -rumbo.dot(n)
	var falta := c.get_travel().length()
	var hacia := rumbo - n * rumbo.dot(n)
	if frontal >= DE_FRENTE:
		var lado := hueco(cuerpo, rumbo, paso, falta + 0.8)
		if lado == Vector3.ZERO:
			return {"tope": sqrt(1.4 + 2.0 * frenada * falta), "giro": 0.0}
		hacia = rumbo + lado * 0.6
	if falta > rapidez * 0.25:
		return {}
	return {"tope": INF, "giro": rumbo.signed_angle_to(hacia, Vector3.UP)}


## Cuánto hay que subir para pasar por encima de lo bajito que hay en "puntos" (ruedas). suelo: altura del suelo.
static func escalon(cuerpo: CharacterBody3D, puntos: Array, suelo: float) -> float:
	var alto := 0.0
	var espacio := cuerpo.get_world_3d().direct_space_state
	for p: Vector3 in puntos:
		var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, suelo + SUBE + 0.06, p.z), Vector3(p.x, suelo + 0.02, p.z), 1, [cuerpo.get_rid()])
		var r := espacio.intersect_ray(q)
		if not r.is_empty() and es_firme(r.collider) and r.normal.y > 0.6:
			alto = maxf(alto, r.position.y - suelo)
	return alto


## Red de seguridad. "memoria" la guarda quien llama: {"sitio": Transform3D, "t": segundos metido}.
static func sacar_de_dentro(cuerpo: CharacterBody3D, memoria: Dictionary, delta: float) -> void:
	var c := KinematicCollision3D.new()
	var metido := cuerpo.test_move(cuerpo.global_transform, Vector3.ZERO, c, 0.001, true) \
			and es_firme(c.get_collider()) and c.get_depth() > 0.08
	if not metido:
		memoria.sitio = cuerpo.global_transform
		memoria.t = 0.0
		return
	memoria.t = memoria.get("t", 0.0) + delta
	if memoria.t > 0.35 and memoria.has("sitio") and memoria.sitio.origin.distance_to(cuerpo.global_position) < 3.0:
		cuerpo.global_transform = memoria.sitio
		memoria.t = 0.0
