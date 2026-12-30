extends Node
## ENTRAR POR LAS VENTANAS (interruptor "ventanas_entrar" del menú F9).
##   - Probarla con E: si no tiene el pestillo echado se abre sin ruido. Desde dentro se abre siempre.
##   - Golpearla: con la mano son dos golpes (y te puedes cortar); con herramienta, uno.
##   - Rota: Espacio = pasar ya (puedes cortarte) · E = quitar antes los cristales del marco (tarda, casi no suena).
##   - Limpia o abierta: E o Espacio para trepar. Agachado + E la cierra.
## Lo crea el módulo "hogar". El aspecto y los choques los lleva cada ventana (scripts/3d/ventana_3d.gd).

const PoseSentado = preload("res://scripts/3d/vehiculos/pose_sentado.gd")
const Mando = preload("res://scripts/mando.gd")

# ---------------------------------------------------------------- NÚMEROS (todo lo que se puede ajustar)
## Metros a los que lo oyen los infectados (un disparo son 40 o más; con lluvia, un 30 % menos).
const RUIDO := {"romper_mano": 26.0, "romper_herramienta": 22.0, "golpe": 9.0, "limpiar": 4.0, "abrir": 2.0, "trabada": 4.0, "trepar": 3.0}
## Probabilidad de cortarte (0 a 1).
const RIESGO := {"romper_mano": 0.55, "romper_herramienta": 0.03, "pasar_con_vidrios": 0.55, "pasar_rota_a_mano": 0.7, "pasar_limpia": 0.02, "limpiar_mano": 0.08, "limpiar_herramienta": 0.0}
## Salud que quita cada corte: [mínimo, máximo].
const CORTE := {"romper": [4.0, 9.0], "pasar": [6.0, 14.0], "limpiar": [2.0, 4.0]}
const DANO_MANO := 18.0  # el cristal tiene 30: dos golpes
const DANO_HERRAMIENTA := 60.0
const SIN_PESTILLO := 0.22  # parte de las ventanas que nadie cerró del todo
const YA_ABIERTAS := 0.05  # y parte de las casas que se quedaron abiertas de par en par
const SEG_LIMPIAR := 2.4
const SEG_TREPAR := 1.25
const ALCANCE := 1.15

var mundo: Node3D
var hogar: Node3D
var delante: Node3D  # la ventana que tienes justo delante (o null)
var _golpe_antes := 0.0
var _probadas := {}
var _a_mano := {}  # ventanas que se rompieron de un puñetazo: quedan peor
var _espera := 0.0


func _activo() -> bool:
	return Fisica.on("ventanas_entrar")


func _process(delta: float) -> void:
	var j: CharacterBody3D = mundo.jugador
	if j == null or get_tree().paused:
		return
	j.trepador = saltar
	_espera -= delta
	if _espera <= 0.0:
		_espera = 0.08
		delante = _buscar() if _activo() and mundo.coche_actual == null else null
	if delante != null and not is_instance_valid(delante):
		delante = null
	j.ventana_delante = delante != null
	if j.tiempo_golpe > _golpe_antes + 0.05 and _activo():
		var v := _buscar(1.35)
		if v != null and not v.pasable():
			_dar_golpe(v)
	_golpe_antes = j.tiempo_golpe


## Distancia de p a la ventana si la tiene delante; 99 si no.
func distancia(v: Node3D, p: Vector3, alcance := ALCANCE) -> float:
	if not _activo() or absf(p.y - v.global_position.y) > 1.3:
		return 99.0
	var l: Vector3 = v.global_transform.affine_inverse() * p
	if absf(l.x) > v.ancho * 0.5 + 0.12 or absf(l.z) > alcance:
		return 99.0
	var m: float = mundo.jugador.mirando
	var hacia: Vector3 = v.global_basis.z * -signf(l.z)
	if Vector3(-sin(m), 0, -cos(m)).dot(hacia.normalized()) < 0.55:
		return 99.0
	return absf(l.z)


func _buscar(alcance := ALCANCE) -> Node3D:
	var p: Vector3 = mundo.jugador.global_position
	var mejor := 98.0
	var cual: Node3D = null
	for v in get_tree().get_nodes_in_group("ventanas"):
		if absf(v.global_position.x - p.x) > 3.0 or absf(v.global_position.z - p.z) > 3.0:
			continue
		var d := distancia(v, p, alcance)
		if d < mejor:
			mejor = d
			cual = v
	return cual


func _desde_fuera(v: Node3D) -> bool:
	return (mundo.jugador.global_position - v.global_position).dot(v.fuera()) > 0.0


## ¿Lleva algo con lo que dar un golpe sin poner la mano?
func con_herramienta() -> bool:
	return mundo.jugador.lleva_pala or mundo.jugador.lleva_pistola or (mundo.get("arsenal") != null and mundo.arsenal.en_mano != "")


# ---------------------------------------------------------------- pistas y teclas

func texto(v: Node3D) -> String:
	if not _activo():
		return ""
	if v.get("tapa") == "postigos":
		if v.postigos_cerrados:
			return "Open the shutters" if v.piso == 0 or not _desde_fuera(v) else ""
		if Input.is_action_pressed("agacharse"):
			return "Close the shutters"
	if v.get("tapa") == "reja" or (v.get("clase") and v.clase.get("no_abre", false) and not v.pasable()) or v.get("modelo_marco") == "ventana_escaparate" and not v.pasable():
		return ""  # con reja, de bloques o de tienda: no se abre (a golpes, el cristal sí se rompe)
	if v.pasable():
		if v.rota and not v.limpia:
			return "Clear the glass"
		return "Climb through" if v.trepable() else ("Close window" if v.abierta else "")
	if _probadas.has(v) and _desde_fuera(v):
		return ""  # ya sabes que tiene el pestillo
	return "Try the window" if _desde_fuera(v) else "Open window"


func pistas_de(v: Node3D) -> Array:
	var t := texto(v)
	if t == "":
		return []
	var p := {"accion": "interactuar", "texto": t}
	if t == "Clear the glass":
		p["detalle"] = "slow · quiet"
	elif t == "Climb through" and v.abierta:
		p["detalle"] = "crouch: close it"
	elif v.get("tapa") == "postigos" and not v.postigos_cerrados and t != "Close the shutters":
		p["detalle"] = "crouch: shutters"
	return [p]


## Las otras teclas de la ventana que tienes delante.
func pistas() -> Array:
	if delante == null or not is_instance_valid(delante) or mundo.subir_bajar.ocupado:
		return []
	if delante.pasable():
		if delante.trepable() and delante.rota and not delante.limpia:
			return [{"accion": "rodar", "texto": "Climb through", "detalle": "glass in the frame"}]
		return []
	if delante.rota:  # (con reja o con los postigos echados)
		return []
	return [{"accion": "golpear", "texto": "Break the glass", "detalle": "loud" if con_herramienta() else "loud · bare hands"}]


func usar(v: Node3D) -> void:
	if mundo.subir_bajar.ocupado:
		return
	if v.get("tapa") == "postigos" and (v.postigos_cerrados or Input.is_action_pressed("agacharse")):
		_encarar_ya(v)
		_sonar("hogar/ventana_abre", v, -4.0, 0.7)
		_ruido(v, "abrir")
		v.alternar_postigos()
		return
	if v.get("tapa") == "reja":
		return
	if v.rota and not v.limpia:
		_limpiar(v)
	elif v.pasable():
		if v.abierta and (Input.is_action_pressed("agacharse") or not v.trepable()):
			_sonar("hogar/ventana_abre", v, -6.0, 0.85)
			_ruido(v, "abrir")
			v.abrir(false)
		else:
			_intentar(v)
	else:
		_probar(v)


## Espacio delante de una ventana. true = ya se encarga esto (ni rodar ni saltar vallas).
func saltar() -> bool:
	if not _activo() or mundo.subir_bajar.ocupado:
		return false
	var v := _buscar(0.95)
	if v == null or not v.pasable() or not v.trepable():
		return false
	_intentar(v)
	return true


# ---------------------------------------------------------------- abrir, romper, limpiar

func _probar(v: Node3D) -> void:
	var j: Node3D = mundo.jugador
	_encarar_ya(v)
	if v.get_meta("sin_pestillo", false) or not _desde_fuera(v):
		v.abrir(true)
		_sonar("hogar/ventana_abre", v, -5.0)
		_ruido(v, "abrir")
		return
	_probadas[v] = true
	_sonar("hogar/ventana_trabada", v, -2.0)
	_ruido(v, "trabada")
	var t := create_tween()
	for x in [0.012, -0.012, 0.008, 0.0]:
		t.tween_property(v.marco, "position:z", x, 0.05)
	mundo.mostrar_mensaje("Latched from the inside", 1.6)
	j.gesto_mano = 0.35
	j.gesto_abajo = false


func _dar_golpe(v: Node3D) -> void:
	var con := con_herramienta()
	_encarar_ya(v)
	await get_tree().create_timer(0.12, false).timeout
	if not is_instance_valid(v) or v.pasable():
		return
	v.recibir_dano(DANO_HERRAMIENTA if con else DANO_MANO)
	mundo.camara_arriba.sacudir(0.16)
	if not v.rota:
		SonidoVivo.emitir("casas/cristal", v.centro(), &"Suspenso", -14.0, 1.7, 14.0)
		_ruido(v, "golpe")
		Mando.vibrar(0.2, 0.1, 0.08)
		return
	Mando.vibrar(0.35, 0.3, 0.15)
	if not con:
		_a_mano[v] = true
	_ruido(v, "romper_herramienta" if con else "romper_mano")
	if randf() < RIESGO["romper_herramienta" if con else "romper_mano"]:
		cortar("romper", v.centro(), "You cut your knuckles on the glass")


## Quita los cristales del marco uno a uno. Si te mueves, lo dejas para luego.
func _limpiar(v: Node3D) -> void:
	var sb: Node = mundo.subir_bajar
	var j: CharacterBody3D = mundo.jugador
	var con := con_herramienta()
	sb.ocupado = true
	sb._quieto(j)
	var rig := PoseSentado.piezas_de(j)
	var hecho := [true, 0]
	var eje: Vector3 = v.global_basis.x.normalized()
	await sb._animar(SEG_LIMPIAR, func(u: float, k: float) -> void:
		if not hecho[0] or not is_instance_valid(v):
			return
		if Input.get_vector("mover_izquierda", "mover_derecha", "mover_arriba", "mover_abajo").length() > 0.5:
			hecho[0] = false
		var c: Vector3 = Vector3(v.global_position.x, j.global_position.y, v.global_position.z)
		sb._encarar(j, c, k)
		# la mano recorre el marco: abajo de lado a lado y luego los costados
		var a := u * TAU * 1.5
		var punto: Vector3 = v.global_position + eje * sin(a) * v.ancho * 0.38 + Vector3(0, lerpf(v.bajo + 0.12, v.bajo + 0.55, u) + sin(u * 40.0) * 0.03, 0)
		PoseSentado._girar(rig.tronco, Vector3(-0.28, sin(a) * 0.2, 0), k)
		_mano(rig, "der", punto, k)
		if int(u * 6.0) > hecho[1]:
			hecho[1] = int(u * 6.0)
			_sonar("hogar/vidrio_limpia", v, -4.0)
			_ruido(v, "limpiar"))
	PoseSentado.soltar(j.modelo, rig)
	sb._soltar(j)
	sb.ocupado = false
	if hecho[0] and is_instance_valid(v):
		v.limpiar()
		_a_mano.erase(v)
		if randf() < RIESGO["limpiar_herramienta" if con else "limpiar_mano"]:
			cortar("limpiar", v.centro(), "A splinter of glass got you")


# ---------------------------------------------------------------- pasar

func _intentar(v: Node3D) -> void:
	var j: CharacterBody3D = mundo.jugador
	if mundo.supervivencia.energia < j.ENERGIA_SALTO:
		mundo.mostrar_mensaje("Too tired to climb", 1.4)
		return
	var hasta := sitio_al_otro_lado(v, j.global_position)
	if hasta == Vector3.INF:
		mundo.mostrar_mensaje("Something is blocking the way", 1.4)
		return
	mundo.supervivencia.gastar_energia(j.ENERGIA_SALTO * Personajes.rasgo("cansancio"))
	_trepar(v, hasta)


func suelo(p: Vector3, cerca_de: float) -> float:
	return MundoVivo.altura(Vector3(p.x, cerca_de, p.z))  # (ya cuenta las casas y los techos)


## Dónde caes: el primer hueco libre detrás de la ventana (esquivando la mesa que haya debajo).
func sitio_al_otro_lado(v: Node3D, desde: Vector3) -> Vector3:
	var j: CharacterBody3D = mundo.jugador
	var n: Vector3 = v.global_basis.z.normalized() * -signf((v.global_transform.affine_inverse() * desde).z)
	var eje: Vector3 = v.global_basis.x.normalized()
	var de_lado := clampf((desde - v.global_position).dot(eje), -(v.ancho * 0.5 - 0.42), v.ancho * 0.5 - 0.42) if v.ancho > 0.9 else 0.0
	var espacio := j.get_world_3d().direct_space_state
	var capsula := CapsuleShape3D.new()
	capsula.radius = j.RADIO
	capsula.height = 1.5
	var forma := PhysicsShapeQueryParameters3D.new()
	forma.shape = capsula
	forma.collision_mask = 1 | 4
	var fuera_de := [j.get_rid(), v.cuerpo_bajo.get_rid()]
	forma.exclude = fuera_de
	for lejos in [0.62, 0.8, 1.0, 1.25, 1.5, 1.8, 2.1]:
		for x in [de_lado, de_lado - 0.3, de_lado + 0.3, de_lado - 0.6, de_lado + 0.6]:
			var p: Vector3 = v.global_position + n * lejos + eje * x
			p.y = suelo(p, v.global_position.y)
			var alto_paso: Vector3 = Vector3(0, v.global_position.y + v.bajo + 0.4, 0)
			var rayo := PhysicsRayQueryParameters3D.create(Vector3(v.global_position.x, 0, v.global_position.z) + eje * de_lado - n * 0.5 + alto_paso,
				Vector3(p.x, 0, p.z) + alto_paso, 1 | 4, fuera_de)
			if not espacio.intersect_ray(rayo).is_empty():
				continue  # una barricada, o un armario
			forma.transform = Transform3D(Basis(), p + Vector3(0, 0.85, 0))
			if espacio.intersect_shape(forma, 1).is_empty():
				return p
	return Vector3.INF


## Se apoya en el alféizar, pasa una pierna, se agacha bajo el dintel, pasa la otra y cae al otro lado.
func _trepar(v: Node3D, hasta: Vector3) -> void:
	var sb: Node = mundo.subir_bajar
	var j: CharacterBody3D = mundo.jugador
	sb.ocupado = true
	sb._quieto(j)
	j.modo = "saltar"
	var rig := PoseSentado.piezas_de(j)
	var base: Vector3 = v.global_position
	var n: Vector3 = v.global_basis.z.normalized() * -signf((v.global_transform.affine_inverse() * j.global_position).z)
	var eje: Vector3 = v.global_basis.x.normalized()
	var x: float = clampf((j.global_position - base).dot(eje), -(v.ancho * 0.5 - 0.42), v.ancho * 0.5 - 0.42) if v.ancho > 0.9 else 0.0
	var desde: Vector3 = base + eje * x - n * 0.46
	desde.y = suelo(desde, base.y)
	var medio: Vector3 = base + eje * x
	var repisa: float = base.y + v.bajo
	var derecha := n.cross(Vector3.UP).normalized()
	_sonar("hogar/trepar", v, -3.0)
	_ruido(v, "trepar")
	sb._sin_choque(j)
	var antes := j.global_position
	await sb._animar(0.24, func(u: float, k: float) -> void:
		j.global_position = antes.lerp(desde, smoothstep(0.0, 1.0, u))
		sb._encarar(j, j.global_position + n, k)
		PoseSentado._girar(rig.tronco, Vector3(-0.3, 0, 0), k)
		for s in ["izq", "der"]:
			_mano(rig, s, _apoyo(medio, repisa, derecha, n, s), k * 0.8))
	var con_vidrios: bool = is_instance_valid(v) and v.rota and not v.limpia
	var corta: bool = randf() < (RIESGO["pasar_rota_a_mano" if _a_mano.has(v) else "pasar_con_vidrios"] if con_vidrios else (RIESGO.pasar_limpia if is_instance_valid(v) and v.rota else 0.0))
	var cuando := [corta, con_vidrios]
	await sb._animar(SEG_TREPAR, func(u: float, k: float) -> void:
		var av := smoothstep(0.1, 0.94, u)
		var q := desde.lerp(hasta, av)
		j.global_position = q
		sb._encarar(j, q + n, k)
		var campana := smoothstep(0.02, 0.36, u) * (1.0 - smoothstep(0.66, 0.97, u))
		var subir := maxf(repisa + 0.3 - j._alto_cadera - q.y, 0.0)
		j.modelo.position.y = subir * campana - 0.1 * sin(clampf((u - 0.86) / 0.14, 0.0, 1.0) * PI)
		PoseSentado._girar(rig.tronco, Vector3(-0.25 - 0.8 * campana, 0.25 * sin(u * TAU), 0), k)
		PoseSentado._girar(rig.cabeza, Vector3(0.45 * campana, 0, 0), k)
		# primero una pierna, luego la otra: cada pie sube por encima del alféizar y baja detrás
		for lado in [["der", 1.0, 0.06, 0.6], ["izq", -1.0, 0.36, 0.96]]:
			var t := smoothstep(lado[2], lado[3], u)
			var pie: Vector3 = (desde + n * 0.02).lerp(hasta, t) + derecha * lado[1] * 0.13
			pie.y = lerpf(desde.y, hasta.y, t) + (repisa + 0.16 - minf(desde.y, hasta.y)) * pow(4.0 * t * (1.0 - t), 0.55)
			PoseSentado.ik(rig["muslo_" + lado[0]], rig["rodilla_" + lado[0]], Vector3(0, -rig.pantorrilla, -0.04), pie, Vector3(lado[1] * 0.45, 0.35, -1), -1.0, k)
			if u < 0.7:
				_mano(rig, lado[0], _apoyo(medio, repisa, derecha, n, lado[0]), k)
			else:
				PoseSentado._girar(rig["hombro_" + lado[0]], Vector3(0.5, 0, lado[1] * 0.35), k)
				PoseSentado._girar(rig["codo_" + lado[0]], Vector3(0.7, 0, 0), k)
		if u > 0.42 and cuando[1]:
			cuando[1] = false
			_sonar("hogar/vidrio_limpia", j, -2.0)
		if u > 0.46 and cuando[0]:
			cuando[0] = false
			cortar("pasar", medio + Vector3(0, v.bajo + 0.1, 0) if is_instance_valid(v) else q, "The glass in the frame cut you"))
	sb._a_pie(j, rig, hasta)
	j.modo = "andar"
	sb.ocupado = false
	if mundo.efectos:
		mundo.efectos.polvo(hasta + Vector3(0, 0.05, 0), 0.25, Color(0.5, 0.45, 0.38))


func _apoyo(medio: Vector3, repisa: float, derecha: Vector3, n: Vector3, s: String) -> Vector3:
	return Vector3(medio.x, repisa + 0.06, medio.z) + derecha * (0.27 if s == "der" else -0.27) - n * 0.03


func _mano(rig: Dictionary, s: String, punto: Vector3, k: float) -> void:
	var x := 1.0 if s == "der" else -1.0
	PoseSentado.ik(rig["hombro_" + s], rig["codo_" + s], Vector3(0, -0.245, -0.01), punto, Vector3(x, -0.55, 0.3), 1.0, k)


# ---------------------------------------------------------------- cortes, ruido y sonido

## Un corte: quita salud (el juego no tiene heridas que sangren), se ve, se oye y se siente.
func cortar(como: String, punto: Vector3, aviso: String) -> void:
	if mundo.supervivencia.esta_muerto:
		return
	var n: float = randf_range(CORTE[como][0], CORTE[como][1]) * Personajes.rasgo("dano")
	mundo.supervivencia.sumar("salud", -n)
	mundo.modulos.llamar("al_herir", [n])
	mundo.hud.destello_dano()
	mundo.camara_arriba.sacudir(0.3)
	Mando.vibrar(0.5, 0.6, 0.25)
	Red.extra.hogar.emitir("hogar/corte", punto, &"Suspenso", 0.0, randf_range(0.95, 1.05), 14.0)
	if mundo.efectos:
		mundo.efectos.sangre(punto, Vector3(0, -0.4, 0), clampf(n / 14.0, 0.25, 0.8))
	mundo.mostrar_mensaje("%s  −%d" % [aviso, roundi(n)], 2.6)
	if mundo.supervivencia.salud <= 0.0 and not mundo.supervivencia.esta_muerto:
		mundo.supervivencia.esta_muerto = true
		mundo.supervivencia.muerto.emit()


func _ruido(v: Node3D, cual: String) -> void:
	if mundo.energia_mundo:
		mundo.energia_mundo.ruido(v.global_position, RUIDO[cual])


func _sonar(nombre: String, v: Node3D, db := 0.0, tono := 1.0) -> void:
	SonidoVivo.emitir(nombre, v.global_position + Vector3(0, 1.2, 0), &"Suspenso", db, tono * randf_range(0.95, 1.06), 18.0)


func _encarar_ya(v: Node3D) -> void:
	var j: CharacterBody3D = mundo.jugador
	var d: Vector3 = v.global_position - j.global_position
	var n: Vector3 = v.global_basis.z * signf(d.dot(v.global_basis.z))
	j.mirando = atan2(-n.x, -n.z)
	var a: float = j.modelo.rotation.y
	create_tween().tween_property(j.modelo, "rotation:y", a + wrapf(j.mirando - a, -PI, PI), 0.12)
