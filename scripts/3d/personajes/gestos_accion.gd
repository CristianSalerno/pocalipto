class_name GestosAccion
## Qué movimiento de la biblioteca (gestos_clip.gd) toca en cada acción de zombies, gente y jugadores.
## Los personajes solo llaman aquí con una línea; con el interruptor "gestos_clip" apagado todo devuelve
## "no" y ellos siguen con su animación de antes. Solo hay clips donde antes no había nada o una pose fija:
## andar, puñetazos, armas, celular, vehículos y charla siguen siendo los de siempre.

const ZARPAZO := {"desde": 0.17, "entra": 0.07, "sale": 0.32, "cola": true, "fuerza": 0.85, "parte": GestosClip.SUPERIOR}
const CAMARA_LENTA := 1.5    # la muerte del clip dura 2,4 s: así se queda en 1,6

static var mundo: Node3D     # la partida (lo pone scripts/modulos/gestos.gd)


## Al empezar a animar: quita el clip del fotograma anterior para que el código parta de su propia postura.
static func antes(rig: Dictionary) -> void:
	if rig.has("gestos_clip"):
		rig["gestos_clip"].antes()


## De golpe (se sube a un vehículo, lo atropellan...).
static func cortar(rig: Dictionary) -> void:
	if not rig.has("gestos_clip"):
		return
	rig["gestos_clip"].cortar()
	if rig.has("gestos_alza"):
		rig["cadera"].transform = rig["gestos_alza"]["cadera"]
		rig.erase("gestos_alza")


## Recibe un golpe: el tronco se sacude. Las piernas siguen a lo suyo, así que no frena a nadie.
static func golpeado(rig: Dictionary, fuerza := 0.9) -> void:
	var g := GestosClip.de(rig)
	if g == null or rig.has("gestos_alza") or (g.activo() and not g.cede()):
		return
	g.tocar("Hit_Head" if randf() < 0.4 else "Hit_Chest", {"entra": 0.05, "sale": 0.22, "cola": true,
			"fuerza": fuerza, "espejo": randf() < 0.5, "parte": GestosClip.SUPERIOR})


# ---------------------------------------------------------------- morir y levantarse

## Se desploma y queda boca arriba. "espalda" es dónde acaba el centro del cuerpo, en metros por detrás de los pies
## (el botín se busca ahí); negativo = donde caiga. "al_tocar" se llama cuando el cuerpo da contra el suelo.
static func morir(quien: Node3D, modelo: Node3D, rig: Dictionary, variado := true, espalda := -1.0, al_tocar := Callable()) -> bool:
	var g := GestosClip.de(rig)
	if g == null:
		return false
	var golpazo := variado and randf() < 0.4
	var clip := "Hit_Knockback" if golpazo else "Death01"
	var velocidad := 1.0 if golpazo else CAMARA_LENTA
	if rig.has("gestos_alza"):
		rig.erase("gestos_alza")
	g.tocar(clip, {"entra": 0.12, "velocidad": velocidad, "quieto": true, "espejo": variado and randf() < 0.5})
	var dura := g.dura(clip) / velocidad
	var va := [0.0]
	var t := quien.create_tween()
	t.tween_method(func(s: float):
		g.aplicar(s - va[0])
		va[0] = s, 0.0, dura + 0.2, dura + 0.2)
	if espalda >= 0.0:
		var centro := g.centro(clip, g.dura(clip))
		var falta := Basis(Vector3.UP, modelo.rotation.y) * (Vector3(0, 0, espalda) - Vector3(0, 0, centro.z * modelo.scale.z))
		quien.create_tween().tween_property(modelo, "position", Vector3(falta.x, 0, falta.z), dura * 0.8)
	if al_tocar.is_valid():
		quien.create_tween().tween_callback(al_tocar).set_delay(dura * (0.55 if golpazo else 0.6))
	return true


## El zombie que rodó por el suelo se pone de pie con el clip, en los mismos segundos que antes.
## Se llama en cada fotograma mientras se levanta; false = que lo haga el código de siempre.
static func levantarse(modelo: Node3D, rig: Dictionary, mirando: float, segundos: float, dura: float, delta: float) -> bool:
	var g := GestosClip.de(rig)
	if g == null:
		return false
	var alza: Dictionary = rig.get("gestos_alza", {})
	if alza.is_empty():
		if segundos >= dura or modelo.global_basis.z.y * -1.0 < 0.3 * modelo.scale.z:
			return false   # quedó boca abajo o de lado: no hay clip para eso
		g.cortar()
		var cadera: Node3D = rig["cadera"]
		var cabeza := modelo.basis.y
		var antes_t := modelo.transform
		var escala := modelo.scale
		alza = {"cadera": cadera.transform, "rumbo": atan2(cabeza.x, cabeza.z)}
		var centro := g.centro("LayToIdle", 0.0)
		var base := Basis(Vector3.UP, alza["rumbo"]) * Basis.from_scale(escala)
		alza["sitio"] = Vector3(antes_t.origin.x, 0, antes_t.origin.z) \
				+ antes_t.basis.y * Vector3(1, 0, 1) * 0.95 - base * Vector3(centro.x, 0, centro.z)
		alza["escala"] = escala
		modelo.transform = Transform3D(base, alza["sitio"])
		cadera.transform = modelo.transform.affine_inverse() * antes_t * cadera.transform
		rig["gestos_alza"] = alza
		g.tocar("LayToIdle", {"entra": 0.2, "velocidad": g.dura("LayToIdle") / dura, "quieto": true})
	var k := smoothstep(0.35, 1.0, segundos / dura)
	modelo.transform = Transform3D(Basis(Vector3.UP, lerp_angle(alza["rumbo"], mirando, k)) * Basis.from_scale(alza["escala"]),
			(alza["sitio"] as Vector3) * (1.0 - k))
	g.aplicar(delta)
	if segundos >= dura:
		g.dejar(alza["cadera"])
		rig.erase("gestos_alza")
	return true


# ---------------------------------------------------------------- infectados

static func zarpazo(rig: Dictionary) -> bool:
	var g := GestosClip.de(rig)
	if g == null:
		return false
	var op := ZARPAZO.duplicate()
	op["espejo"] = randf() < 0.5
	g.tocar("Melee_Hook", op)
	return true


## Al terminar de animarse.
static func infectado(e: Node3D, rig: Dictionary, delta: float) -> void:
	if e.remoto and e.estado == "atacar":   # (invitado) los zarpazos de los muñecos: al mismo ritmo que en el anfitrión
		rig["gestos_zarpa"] = rig.get("gestos_zarpa", 0.0) - delta
		if rig["gestos_zarpa"] <= 0.0:
			rig["gestos_zarpa"] = e.ESPERA_GOLPE
			zarpazo(rig)
	if rig.has("gestos_clip"):
		rig["gestos_clip"].aplicar(delta)


# ---------------------------------------------------------------- supervivientes y aliados

static func superviviente(s: Node3D, rig: Dictionary, delta: float) -> void:
	var clip := ""
	var op := {}
	var quieto: bool = s.velocity.length_squared() < 0.02
	if s._t_empuja > 0.0:
		clip = "Push_Loop"
		op = {"parte": GestosClip.SUPERIOR}
	elif quieto and s.estado == "rebuscar" and s._agachado > 0.3:
		clip = "Farm_Harvest"
		op = {"entra": 0.35}
	elif quieto and s.estado == "construyendo":   # los martillazos del brazo son los suyos: aquí solo se arrodilla
		clip = "Fixing_Kneeling"
		op = {"entra": 0.35, "parte": GestosClip.PIERNAS}
	elif rig.get("gestos_cruza", -9) >= Engine.get_physics_frames() - 1:
		clip = "Idle_FoldArms_Loop"
		op = {"entra": 0.3, "parte": GestosClip.SUPERIOR}
	_seguido(rig, clip, op, delta, 0.25)


## Un movimiento que dura lo que dure la acción. clip = "" lo va soltando. Un golpe recibido pasa por delante.
static func _seguido(rig: Dictionary, clip: String, op: Dictionary, delta: float, sale: float) -> void:
	if clip == "":
		if not rig.has("gestos_clip"):
			return
		var ya: GestosClip = rig["gestos_clip"]
		if ya.seguido():
			ya.soltar(sale)
		ya.aplicar(delta)
		return
	var g := GestosClip.de(rig)
	if g == null:
		cortar(rig)
		return
	if not g.activo() or g.cede():
		op["bucle"] = true
		g.tocar(clip, op)
	g.aplicar(delta)


# ---------------------------------------------------------------- jugador (tercera persona)

## Va después de sus propios gestos y antes de las armas y el celular, que mandan sobre los brazos.
static func jugador(j: Node3D, rig: Dictionary, delta: float) -> void:
	if j.primera_persona:
		cortar(rig)
		return
	if rig.has("gestos_clip") and rig["gestos_clip"].nombre in ["Death01", "Hit_Knockback"]:
		_incorporarse(rig["gestos_clip"])
	var que := _que_hace(j, rig)
	_seguido(rig, que[0], que[1], delta, 0.18)
	# El hachazo cae justo cuando saltan las astillas (cada 0,6 s)
	if que[0] == "TreeChopping_Loop" and j.tiempo_golpe > rig.get("gestos_tala", 0.0) + 0.05 and rig.has("gestos_clip"):
		rig["gestos_clip"].tiempo = 0.3
	rig["gestos_tala"] = j.tiempo_golpe


static func _que_hace(j: Node3D, rig: Dictionary) -> Array:
	if rig.get("gestos_nada", [-9])[0] >= Engine.get_physics_frames() - 2:
		return ["Swim_Fwd_Loop" if rig["gestos_nada"][1] > 0.5 else "Swim_Idle_Loop", {"entra": 0.35, "parte": GestosClip.MIEMBROS}]
	if j.empuja_a != null:
		return ["Push_Loop", {"parte": GestosClip.SUPERIOR}]
	if not j.modo in ["parado", "agachado"]:
		return ["", {}]
	if is_instance_valid(mundo) and mundo.jugador == j and is_instance_valid(mundo.talando) and not mundo.tarea.has("gesto"):
		return _tarea(String(mundo.tarea.get("titulo", "")).to_upper(), j.pose_arma != "")
	if (j.gesto_mano > 0.0 or j._gesto_k > 0.4) and j.tiempo_golpe <= 0.0:
		if j.gesto_abajo:
			return ["Fixing_Kneeling", {"entra": 0.25}]
		if rig.has("gestos_clip") and rig["gestos_clip"].nombre in ["Interact", "PickUp_Table"]:
			return [rig["gestos_clip"].nombre, {"parte": GestosClip.SUPERIOR, "espejo": true}]
		return ["Interact" if j.gesto_mano > 1.0 else "PickUp_Table", {"entra": 0.15, "parte": GestosClip.SUPERIOR, "espejo": true}]
	return ["", {}]


## Los trabajos con barra de progreso. Lo que no está aquí sigue con el gesto de siempre.
static func _tarea(titulo: String, armado: bool) -> Array:
	for p in ["CHOPPING", "BREAKING THE ICE"]:
		if titulo.begins_with(p):
			return ["", {}] if armado else ["TreeChopping_Loop", {"velocidad": 0.967 / 0.6, "desde": 0.0, "entra": 0.15}]
	for p in ["PUTTING THE FIRE", "FILLING", "POURING"]:
		if titulo.begins_with(p):
			return ["Farm_Watering", {"entra": 0.25}]
	if titulo.begins_with("FLIPPING"):
		return ["Push_Loop", {"entra": 0.2}]
	for p in ["PLUGGING", "FIXING", "REPAIRING", "PUTTING THE CHAIN", "BUTCHERING", "SEARCHING"]:
		if titulo.begins_with(p):
			return ["Fixing_Kneeling", {"entra": 0.25}]
	return ["", {}]


static func comer(j: Node3D, rig: Dictionary) -> void:
	if j.primera_persona or j.muerto or not j.is_physics_processing() or not j.modo in ["parado", "andar", "agachado"]:
		return
	var g := GestosClip.de(rig)
	if g and (not g.activo() or g.cede()):
		g.tocar("Consume", {"entra": 0.15, "sale": 0.25, "parte": GestosClip.SUPERIOR})


## Después de caer, en línea, vuelve a ponerse de pie.
static func _incorporarse(g: GestosClip) -> void:
	g.tocar("LayToIdle", {"entra": 0.2, "sale": 0.2, "velocidad": 2.0})


# ---------------------------------------------------------------- jugador de otra copia (solo con lo que ya viaja)

static func remoto(j: Node3D, rig: Dictionary, delta: float) -> void:
	if not rig.has("gestos_clip") and j.modo != "rodar" and j.modo != "saltar":
		return
	var g := GestosClip.de(rig)
	if g == null:
		cortar(rig)
		return
	if g.nombre in ["Death01", "Hit_Knockback"]:
		_incorporarse(g)
	var nuevo: bool = rig.get("gestos_modo", "") != j.modo
	rig["gestos_modo"] = j.modo
	if nuevo and j.modo == "rodar":
		g.tocar("Roll", {"entra": 0.08, "sale": 0.15, "desde": 0.15, "hasta": 1.2, "velocidad": 1.05 / 0.5})
	elif nuevo and j.modo == "saltar":
		g.tocar("Jump_Loop", {"entra": 0.12, "bucle": true, "parte": GestosClip.MIEMBROS})
	elif j.modo != "saltar" and g.seguido():
		g.soltar(0.15)
	g.aplicar(delta)
