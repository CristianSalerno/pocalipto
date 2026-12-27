extends RefCounted
## AGARRADO A UNA ESCALERA. W sube, S baja, quieto se queda; correr = más rápido (cansa); espacio = soltarse.
## Las manos van a los largueros y los pies a los peldaños, de verdad (IK), y cada peldaño suena.

const SUBE := 1.35  # m/s
const BAJA := 1.8
const PELDANO := 0.3

var j: CharacterBody3D
var techo: Node3D
var e: Dictionary
var pie: Vector3  # todo en el mundo
var cima: Vector3
var salida: Vector3
var sobre := Vector3.INF
var n: Vector3  # hacia fuera de la escalera
var h := 0.0  # metros subidos (a lo alto)
var alto := 0.0
var tope := 0.0
var fase := "entrar"
var t := 0.0
var _de: Vector3
var _mascara := 0
var _peldano := 0
var _modo_antes := ""
var _arriba := false


static func agarrar(jugador: CharacterBody3D, p_techo: Node3D, escala: Dictionary, desde_arriba: bool) -> void:
	if jugador.trepando != null or jugador.muerto:
		return
	var s = load("res://scripts/3d/techos/trepar.gd").new()
	s._empezar(jugador, p_techo, escala, desde_arriba)


func _empezar(jugador: CharacterBody3D, p_techo: Node3D, escala: Dictionary, desde_arriba: bool) -> void:
	j = jugador
	techo = p_techo
	e = escala
	var tr: Transform3D = techo.edificio.global_transform
	pie = tr * (e["pie"] as Vector3)
	cima = tr * (e["cima"] as Vector3)
	salida = tr * (e["salida"] as Vector3)
	n = (tr.basis * (e["n"] as Vector3)).normalized()
	if e.has("sobre"):
		sobre = tr * (e["sobre"] as Vector3)
	alto = cima.y - pie.y
	tope = (maxf(salida.y - 0.5, sobre.y - 0.8) if sobre != Vector3.INF else salida.y - 0.5) - pie.y
	_arriba = desde_arriba
	h = tope if desde_arriba else 0.15
	_de = j.global_position
	_mascara = j.collision_mask
	j.collision_mask = 0
	j.velocity = Vector3.ZERO
	j.trepando = self
	j.tiempo_golpe = 0.0
	j._inclinar_cuerpo(Vector3.ZERO, 1.0)
	fase = "arriba" if desde_arriba else "entrar"
	t = 0.0
	if desde_arriba and e["paso"] >= 0:
		techo.abrir_para(e["paso"])


func _punto(alt: float) -> Vector3:
	var k := clampf(alt / alto, 0.0, 1.0)
	var p := pie.lerp(cima, k)
	return Vector3(p.x, pie.y + alt, p.z) + n * 0.38


func seguir(delta: float, entrada: Vector2) -> void:
	if j.muerto or not is_instance_valid(techo):
		soltar(false)
		return
	t += delta
	j.modo = "trepar"
	match fase:
		"entrar":
			var k := smoothstep(0.0, 1.0, minf(t / 0.35, 1.0))
			j.global_position = _de.lerp(_punto(h), k)
			if t >= 0.35:
				fase = "subir"
		"subir":
			_subir(delta, entrada)
		"salir":
			_paso_borde(minf(t / 0.75, 1.0), _punto(tope), salida)
			if t >= 0.75:
				j.global_position = salida
				j.borde_trepado = (Vector3(cima.x, 0, cima.z) - Vector3(salida.x, 0, salida.z)).normalized()
				soltar(false)
				return
		"arriba":
			_paso_borde(1.0 - minf(t / 0.75, 1.0), _punto(tope), _de)
			if t >= 0.75:
				fase = "subir"
	if j.trepando != null:
		_postura(delta)


## De la escalera al borde (o al revés) por encima del pretil o del alféizar, sin saltos.
func _paso_borde(k: float, a: Vector3, b: Vector3) -> void:
	var medio := sobre if sobre != Vector3.INF else Vector3((a.x + b.x) / 2, b.y + 0.05, (a.z + b.z) / 2)
	var q := k * k * (3.0 - 2.0 * k)
	if q < 0.5:
		var u := q * 2.0
		j.global_position = Vector3(lerpf(a.x, medio.x, u * u), lerpf(a.y, medio.y, 1.0 - (1.0 - u) * (1.0 - u)), lerpf(a.z, medio.z, u * u))
	else:
		j.global_position = medio.lerp(b, q * 2.0 - 1.0)


func _subir(delta: float, entrada: Vector2) -> void:
	if j.puede_moverse and Input.is_action_just_pressed("rodar"):
		soltar(true)
		return
	var v := -entrada.y
	if absf(v) < 0.2:
		if j.supervivencia:
			j.supervivencia.recuperar_energia(delta * 0.5)
		_mover_a(h)
		return
	var rapido := 1.0
	if Input.is_action_pressed("correr") and not j.agotado and j._energia() > 0.0:
		rapido = 1.55
		if j.supervivencia:
			j.supervivencia.gastar_energia(j.ENERGIA_POR_SEGUNDO * 1.3 * delta)
			if j._energia() <= 0.0:
				j.agotado = true
	var nueva := h + (SUBE if v > 0.0 else BAJA) * v * rapido * delta
	if nueva >= tope:
		nueva = tope
		if e["paso"] >= 0 and not techo.abrir_para(e["paso"], true):
			_mover_a(nueva)
			return
		fase = "salir"
		t = 0.0
		_suena(j.global_position + Vector3(0, 1.2, 0), 0.0, 0.8, 25.0)
	elif nueva <= 0.0:
		j.global_position = _punto(0.0) + n * 0.12
		soltar(false)
		return
	_mover_a(nueva)


func _mover_a(nueva: float) -> void:
	h = nueva
	j.global_position = _punto(h)
	var p := floori(h / PELDANO)
	if p != _peldano:
		_peldano = p
		_suena(j.global_position, -5.0, randf_range(0.92, 1.08), 18.0)


## Un peldaño: con las pisadas nuevas, bajito y sin el "boing" del metal viejo.
func _suena(p: Vector3, db: float, tono: float, alcance: float) -> void:
	if SonidoVivo.on("pasos_nuevos"):
		Red.extra.hogar.emitir("pisadas/metal" if e["tipo"] == "metal" else "pisadas/madera_hueca", p, &"Pisadas", -9.0, 1.0, 12.0)
	else:
		Red.extra.hogar.emitir("techos/peldano_" + e["tipo"], p, &"Pasos", db, tono, alcance)


## Deja la escalera. cae = se soltó a propósito (la caída y el golpe los pone jugador_3d).
func soltar(cae: bool) -> void:
	j.trepando = null
	j.collision_mask = _mascara
	j.velocity = Vector3.ZERO
	j.modo = "parado"
	if j.primera_persona:
		j.modelo.rotation.y = j.mirando
	else:
		j.mirando = j.modelo.rotation.y
	if cae:
		j.global_position += n * 0.25


# ---------------------------------------------------------------- el cuerpo

static func _escalonado(x: float) -> float:
	return floorf(x) + smoothstep(0.5, 1.0, x - floorf(x))


func _postura(delta: float) -> void:
	var hacia := atan2(n.x, n.z)
	j.modelo.rotation.y = lerp_angle(j.modelo.rotation.y, hacia, 1.0 - exp(-14.0 * delta))
	if not j.primera_persona:
		j.mirando = j.modelo.rotation.y
	j._animar(delta, 0.0)
	var k := 1.0
	if fase == "entrar":
		k = clampf(t / 0.3, 0.0, 1.0)
	elif fase == "salir":
		k = clampf(1.0 - t / 0.55, 0.0, 1.0)
	elif fase == "arriba":
		k = clampf((t - 0.3) / 0.4, 0.0, 1.0)
	if k <= 0.0:
		return
	var alt := j.global_position.y - pie.y
	var lado := Vector3.UP.cross(n).normalized() * -1.0  # la izquierda del que sube
	lado = -j.modelo.global_transform.basis.x.normalized() if absf(lado.dot(j.modelo.global_transform.basis.x)) < 0.5 else (lado if lado.dot(j.modelo.global_transform.basis.x) < 0.0 else -lado)
	var x := alt / 0.6
	var a := _escalonado(x) * 0.6
	var b := (_escalonado(x + 0.5) - 0.5) * 0.6
	var tronco: Node3D = j.tronco
	tronco.rotation.x = lerpf(tronco.rotation.x, -0.1, k)
	j.cabeza.rotation.x = lerpf(j.cabeza.rotation.x, 0.22, k)
	j._ik_miembro(j.hombro_izq, j.codo_izq, j._mano_local(-1.0), _en(minf(a + 1.38, alto + 0.5)) + lado * 0.19, Vector3(-1.0, -0.6, 0.35), 1.0, k)
	j._ik_miembro(j.hombro_der, j.codo_der, j._mano_local(1.0), _en(minf(b + 1.38, alto + 0.5)) - lado * 0.19, Vector3(1.0, -0.6, 0.35), 1.0, k)
	var planta := Vector3(0, -j._pantorrilla, -0.04)
	j._ik_miembro(j.muslo_der, j.rodilla_der, planta, _en(maxf(a + 0.06, 0.04)) - lado * 0.11 + n * 0.09, Vector3(0.45, 0.25, -1.0), -1.0, k)
	j._ik_miembro(j.muslo_izq, j.rodilla_izq, planta, _en(maxf(b + 0.06, 0.04)) + lado * 0.11 + n * 0.09, Vector3(-0.45, 0.25, -1.0), -1.0, k)


## Punto de la escalera a esa altura.
func _en(alt: float) -> Vector3:
	var p := pie.lerp(cima, alt / alto)
	return Vector3(p.x, pie.y + alt, p.z)
