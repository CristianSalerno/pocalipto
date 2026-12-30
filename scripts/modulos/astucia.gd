extends Node3D
## ZOMBIS ASTUTOS (30/12/2026, ver PLAN_ZOMBIES.md): emboscadas, falsos muertos, rodeo, abrazos por la
## espalda, agarrones de pierna y ladrones de armas. Y, a cambio, perderlos de vista es fácil.
##
## Este módulo decide y mueve; enemigo_3d.gd solo lo llama en cinco sitios:
##   lleva(e, delta)   -> mientras su estado sea uno de ESTADOS, lo mueve este módulo
##   agarra(e)         -> le toca pegarte: ¿en vez de pegar, te agarra o te roba? (true = sí)
##   destino(e)        -> a qué punto va al perseguirte (de frente, por el costado o por atrás)
##   golpeado(e, desde) y limpiar(e) -> le han dado, o le pasa otra cosa (cae, muere): deja lo que hacía
##
## Un zombi que está "puesto" (tumbado, colgado o agachado) tiene el muñeco movido y el choque apagado.
## `_puestos` recuerda a cuáles hay que devolver a su sitio, aunque otro sistema les cambie el estado.
##
## Interruptores: "zombis_astutos" (todo) y uno por truco, "astucia_...". Solo agarra y roba al jugador de
## esta computadora (en una partida online, al anfitrión).

const SIGILO = preload("res://scripts/3d/sigilo.gd")
const BarraForcejeo = preload("res://scripts/barra_forcejeo.gd")
const ModeloArma = preload("res://scripts/3d/armas/modelo_arma.gd")
const Arsenal = preload("res://scripts/3d/armas/arsenal.gd")
const Mando = preload("res://scripts/mando.gd")
const ESTADOS := ["esconderse", "escondido", "falso_muerto", "abrazo", "pierna", "ladron"]

const MAX_ESCONDIDOS := 3
const CADA_EMBOSCADA := 6.0       # segundos entre un zombi que se esconde y el siguiente
const SALTA_A := 3.5              # metros a los que salta sobre ti
const SALTA_AGACHADO := 1.6       # si pasas agachado, tienes que casi pisarlo
const AGARRA_TOBILLO := 1.1       # el falso muerto
const VEL_EMBESTIDA := 5.5
const T_EMBESTIDA := 1.2
const ESPERA_SUSTO := 25.0        # el golpe de sonido no se repite antes

const ESPERA_AGARRE := 9.0        # respiro después de soltarte
const T_ABRAZO := 7.0             # se suelta solo
const T_PIERNA := 9.0
const FUERZA_GOLPE := 0.16        # lo que suma cada F (con 1 te sueltas)
const FUERZA_ESPACIO := 0.4
const AFLOJA := 0.12              # lo que baja por segundo si no haces nada

const ESPERA_ROBO := 90.0
const VEL_LADRON := 4.2
const T_LADRON := 14.0            # la tira solo
const RECOGE_A := 1.3

var mundo: Node3D

var abrazado: Node3D = null       # el que llevas en la espalda
var en_pierna: Node3D = null      # el que llevas del tobillo
var esfuerzo_abrazo := 0.0        # 0 a 1
var esfuerzo_pierna := 0.0
var ladron: Node3D = null
var robada := ""                  # clave del arma robada ("" = ninguna)
var suelta := false               # la robada ya está en el suelo, esperándote
var suelta_en := Vector3.ZERO
var pistola_robada := false       # la de siempre no es un objeto de la mochila: se guarda aparte

var _puestos := {}                # zombi -> estado con el que se le puso la postura
var _datos := {}                  # zombi -> lo que hace falta recordar de él mientras está en ESTADOS
var _espera_agarre := 0.0
var _espera_robo := 20.0
var _espera_emboscada := 8.0
var _espera_susto := 0.0
var _t_abrazo := 0.0
var _t_pierna := 0.0
var _muerde_abrazo := 0.0
var _muerde_pierna := 0.0
var _roba_al_abrazar := false
var _cola := Vector3.ZERO         # por dónde van los pies del que arrastras
var _arma: Node3D = null
var _letrero: Label3D = null
var _aviso_llena := 0.0
var _barra: Control
var _puesto_en_rodeo := {}        # zombi -> 0 (de frente), 1 o -1 (costados), 2 (atrás)
var _espera_rodeo := 0.0
var _me_seguian: Array = []
var _t_seguido := 0.0


func empezar(_nueva: bool) -> void:
	_preparar()


func _ready() -> void:
	process_priority = 40  # después de que se mueva el jugador
	var capa := CanvasLayer.new()
	capa.layer = 5
	add_child(capa)
	_barra = BarraForcejeo.new()
	_barra.astucia = self
	capa.add_child(_barra)
	_letrero = Label3D.new()
	_letrero.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_letrero.no_depth_test = true
	_letrero.fixed_size = true
	_letrero.pixel_size = 0.0011
	_letrero.font_size = 28
	_letrero.outline_size = 8
	_letrero.modulate = Color(1.0, 0.85, 0.35)
	_letrero.visible = false
	add_child(_letrero)


func _preparar() -> void:
	if mundo and mundo.get("jugador"):
		mundo.jugador.forcejeo = _forcejeo


static func hay(cual := "") -> bool:
	return Fisica.on("zombis_astutos") and (cual == "" or Fisica.on("astucia_" + cual))


# ---------------------------------------------------------------- lo que pregunta enemigo_3d.gd

## Mueve al zombi si está en uno de sus estados. false = que siga con lo suyo.
func lleva(e: Node3D, delta: float) -> bool:
	if not hay():
		limpiar(e)
		e.estado = "deambular"
		return false
	e.espera_ruta -= delta
	e.espera_golpe = maxf(0.0, e.espera_golpe - delta)
	match e.estado:
		"esconderse": _yendo_a_esconderse(e, delta)
		"escondido": _escondido(e, delta)
		"falso_muerto": _falso_muerto(e, delta)
		"ladron": _huye(e, delta)
		"abrazo":
			if abrazado != e:
				_vuelve_a_perseguir(e)
		"pierna":
			if en_pierna != e:
				_vuelve_a_perseguir(e)
	return true


## Está a tiro de pegarte. ¿Hace algo peor?
func agarra(e: Node3D) -> bool:
	if not hay() or e.jugador != mundo.jugador or not _se_puede_agarrar():
		return false
	var j: Node3D = mundo.jugador
	var hacia := e.global_position - j.global_position
	hacia.y = 0.0
	var detras: bool = hacia.length() > 0.05 and _delante(j).dot(hacia.normalized()) < -0.3
	if detras and hay("abrazo") and abrazado == null and _espera_agarre <= 0.0:
		_abrazar(e)
		return true
	if hay("robo") and _espera_robo <= 0.0 and randf() < 0.25 and robar(e):
		return true
	if not detras and hay("pierna") and en_pierna == null and _espera_agarre <= 0.0 and randf() < 0.25:
		agarrar_pierna(e)
		return true
	return false


## Punto al que va al perseguirte. El más cercano viene de frente; los demás te rodean.
func destino(e: Node3D) -> Vector3:
	var j: Node3D = e.jugador
	if not hay("rodeo") or j != mundo.jugador:
		return j.global_position
	var lado: int = _puesto_en_rodeo.get(e, 0)
	var d := _plano(e.global_position - j.global_position).length()
	if lado == 0 or d < 2.5 or d > 14.0:
		return j.global_position
	var delante := _delante(j)
	var derecha := Vector3(-delante.z, 0, delante.x)
	var corre := Vector3(j.velocity.x, 0, j.velocity.z)
	var punto := j.global_position
	if lado == 2:
		punto -= delante * 2.2
	else:
		punto += derecha * lado * 2.8
	if corre.length() > 3.0:
		punto += corre * 1.1  # te corta el paso en vez de seguirte
	return j.global_position if _ocupado(punto) else punto


## Cuánto corre al perseguirte: un arranque corto si acaba de saltar de su escondite.
func velocidad(e: Node3D, normal: float) -> float:
	var hasta: int = _datos.get(e, {}).get("embiste_hasta", 0)
	return maxf(normal, VEL_EMBESTIDA) if Time.get_ticks_msec() < hasta else normal


## Segundos sin verte hasta que te olvida.
func olvida_tras(e: Node3D, antes: float) -> float:
	if not hay("perder"):
		return antes
	return 2.0 if SIGILO.de(mundo).visibilidad_de(e.jugador) < 0.3 else 4.0


## Le han pegado o disparado (y sigue vivo). true = ya está resuelto, que no cambie de estado.
func golpeado(e: Node3D) -> bool:
	match e.estado:
		"abrazo":
			esfuerzo_abrazo += 0.35
			return true
		"pierna":
			esfuerzo_pierna += 0.35
			return true
	_vuelve_a_perseguir(e)
	return false


func al_morir(e: Node3D) -> void:
	limpiar(e)
	_datos.erase(e)
	_puesto_en_rodeo.erase(e)


## Deja lo que estuviera haciendo: suelta al jugador, suelta el arma y se pone derecho.
func limpiar(e: Node3D) -> void:
	if e == abrazado:
		abrazado = null
		_espera_agarre = ESPERA_AGARRE
	if e == en_pierna:
		en_pierna = null
		_espera_agarre = ESPERA_AGARRE
	if e == ladron:
		_soltar_arma(e.global_position)
	_quitar_postura(e)
	_frenar_al_jugador()


# ---------------------------------------------------------------- cada fotograma

func _process(delta: float) -> void:
	if mundo == null or mundo.get("jugador") == null:
		return
	if not mundo.jugador.forcejeo.is_valid():
		_preparar()
	_espera_agarre = maxf(0.0, _espera_agarre - delta)
	_espera_robo = maxf(0.0, _espera_robo - delta)
	_espera_susto = maxf(0.0, _espera_susto - delta)
	_revisar_puestos()
	if abrazado:
		_llevar_abrazado(delta)
	if en_pierna:
		_llevar_en_pierna(delta)
	_mirar_arma(delta)
	if not hay():
		return
	_repartir_rodeo(delta)
	_mirar_si_los_perdiste(delta)
	if hay("emboscada"):
		_espera_emboscada -= delta
		if _espera_emboscada <= 0.0:
			_espera_emboscada = CADA_EMBOSCADA
			_preparar_emboscada()


## Si a uno lo borraron, o otro sistema le cambió el estado, se le quita la postura y suelta lo que tenga.
func _revisar_puestos() -> void:
	for e in _puestos.keys():
		if not is_instance_valid(e):
			_puestos.erase(e)
		elif e.estado != _puestos[e]:
			limpiar(e)
	for e in _datos.keys():
		if not is_instance_valid(e):
			_datos.erase(e)
	if abrazado != null and not is_instance_valid(abrazado):
		abrazado = null
		_frenar_al_jugador()
	if en_pierna != null and not is_instance_valid(en_pierna):
		en_pierna = null
		_frenar_al_jugador()
	if robada != "" and not suelta:
		if ladron == null or not is_instance_valid(ladron):
			_soltar_arma(suelta_en)
		elif ladron.estado != "ladron":
			_soltar_arma(ladron.global_position)
		else:
			suelta_en = ladron.global_position


func _se_puede_agarrar() -> bool:
	var j: Node3D = mundo.jugador
	return not mundo.supervivencia.esta_muerto and not mundo.coche_actual and j.get("vehiculo") == null \
			and j.trepando == null and j.tiempo_rodando <= 0.0 and j.tiempo_saltando <= 0.0 and j.puede_moverse


static func _delante(j: Node3D) -> Vector3:
	return Vector3(-sin(j.mirando), 0, -cos(j.mirando))


static func _plano(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


## ¿Hay algo ahí (pared, mueble, árbol)? En el barrio lo dice la rejilla; en el campo, un toque de física.
func _ocupado(p: Vector3) -> bool:
	var c := Vector2i(floori(p.x), floori(p.z))
	if mundo.rejilla.is_in_boundsv(c):
		return mundo.rejilla.is_point_solid(c)
	var bola := SphereShape3D.new()
	bola.radius = 0.3
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = bola
	q.transform.origin = p + Vector3(0, 0.9, 0)
	q.collision_mask = 1
	return not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## El sitio libre más cercano a ese punto. INF = no hay.
func _sitio(p: Vector3, radio: int) -> Vector3:
	if mundo.rejilla.is_in_boundsv(Vector2i(floori(p.x), floori(p.z))):
		var c: Vector2i = mundo.casilla_libre(mundo.rejilla, p, radio)
		return Vector3.INF if c == Vector2i.MAX else Vector3(c.x + 0.5, p.y, c.y + 0.5)
	return Vector3.INF if _ocupado(p) else p


# ---------------------------------------------------------------- posturas

## Lo prepara para que el muñeco lo mueva este módulo. choca = se le puede disparar y tropezar con él.
func _poner_postura(e: Node3D, estado: String, choca: bool) -> void:
	_quitar_postura(e)
	GestosAccion.cortar(e._rig)
	e._escala = e.modelo.scale
	e.estado = estado
	e.velocity = Vector3.ZERO
	e.ruta.clear()
	e.obstaculo = null
	if not choca:
		e.forma.set_deferred("disabled", true)
	_puestos[e] = estado


func _quitar_postura(e: Node3D) -> void:
	if not _puestos.has(e):
		return
	var era: String = _puestos[e]
	_puestos.erase(e)
	e.modelo.transform = Transform3D(Basis(Vector3.UP, e.mirando) * Basis.from_scale(e._escala), Vector3.ZERO)
	for m in e.hombros:
		m.rotation.z = 0.0
	if not e.muriendo:
		e.forma.set_deferred("disabled", false)
		_ojos(e, true)
	if era in ["abrazo", "pierna"]:
		# Vuelve al suelo en un sitio donde quepa (te seguía pegado, quizá junto a una pared)
		if _ocupado(e.global_position):
			var libre := _sitio(e.global_position, 1)
			e.global_position = libre if libre != Vector3.INF else mundo.jugador.global_position
	e._pos_pasos = Vector3.INF
	e.rumbo = Vector3.ZERO


func _ojos(e: Node3D, encendidos: bool) -> void:
	if e._rig.has("personaje"):
		if encendidos:
			OjosBrillantes.poner(e._rig)
		else:
			OjosBrillantes.apagar(e._rig)


func _vuelve_a_perseguir(e: Node3D) -> void:
	limpiar(e)
	var sigilo: Node = SIGILO.de(mundo)
	e.estado = "perseguir" if sigilo.pedir_persecucion(e) else "acechar"
	e.sospecha = 100.0
	e.tiempo_sin_ver = 0.0
	e._ir_a(e.jugador.global_position, true)


## Lo lanza lejos: vuela, rueda y se queda un momento en el suelo.
func _tirar(e: Node3D, hacia: Vector3, salto: float) -> void:
	limpiar(e)
	e.caer(hacia, salto, false)


# ---------------------------------------------------------------- emboscadas y falsos muertos

func _preparar_emboscada() -> void:
	var j: Node3D = mundo.jugador
	if mundo.supervivencia.esta_muerto or mundo.coche_actual or absf(j.global_position.y) > 2.0:
		return
	var escondidos := 0
	var candidatos: Array = []
	for e in get_tree().get_nodes_in_group("enemigos"):
		if e.remoto or e.muriendo:
			continue
		if e.estado in ["esconderse", "escondido", "falso_muerto"]:
			escondidos += 1
			continue
		if e.estado != "deambular" or e.encargo != null or e.presa != null or e.jugador != j:
			continue
		var d := _plano(e.global_position - j.global_position).length()
		if d > 14.0 and d < 45.0 and absf(e.global_position.y - j.global_position.y) < 2.0 and _tapado(e.global_position, d):
			candidatos.append(e)
	if escondidos >= MAX_ESCONDIDOS or candidatos.is_empty():
		return
	var e: Node3D = candidatos.pick_random()
	if hay("pierna") and randf() < 0.3:
		hacerse_el_muerto(e)
		return
	var punto := _buscar_escondite(e)
	if punto != Vector3.INF:
		mandar_a_esconderse(e, punto)


## ¿Desde donde estás no se ve ese punto? (algo en medio, o lejos y a oscuras)
func _tapado(p: Vector3, distancia: float) -> bool:
	var j: Node3D = mundo.jugador
	var rayo := PhysicsRayQueryParameters3D.create(j.global_position + Vector3(0, 1.5, 0), p + Vector3(0, 0.9, 0), 1)
	rayo.exclude = [j.get_rid()]
	var choque := get_world_3d().direct_space_state.intersect_ray(rayo)
	if not choque.is_empty() and not (choque.collider is Node and choque.collider.is_in_group("enemigos")):
		return true
	return distancia > 12.0 and mundo.reloj.luz_del_dia() < 0.3


## Un sitio tapado por delante de por donde vas. INF = no hay.
func _buscar_escondite(e: Node3D) -> Vector3:
	var j: Node3D = mundo.jugador
	var va := Vector3(j.velocity.x, 0, j.velocity.z)
	va = va.normalized() if va.length() > 0.5 else _delante(j)
	for i in 8:
		var p := j.global_position + va.rotated(Vector3.UP, randf_range(-0.9, 0.9)) * randf_range(9.0, 18.0)
		p.y = e.global_position.y
		p = _sitio(p, 1)
		if p != Vector3.INF and _tapado(p, _plano(p - j.global_position).length()):
			return p
	return Vector3.INF


func mandar_a_esconderse(e: Node3D, punto: Vector3) -> void:
	e.estado = "esconderse"
	_datos[e] = {"hasta": 40.0}
	e._ir_a(punto, true)


func hacerse_el_muerto(e: Node3D) -> void:
	_poner_postura(e, "falso_muerto", true)
	_ojos(e, false)
	_datos[e] = {"hasta": 90.0, "giro": randf_range(-0.4, 0.4)}


func _yendo_a_esconderse(e: Node3D, delta: float) -> void:
	var d := _plano(e.global_position - e.jugador.global_position).length()
	_datos[e]["hasta"] -= delta
	if d < 4.0 and e._parte_visible() > 0.0:
		_vuelve_a_perseguir(e)  # lo pillaste por el camino
		return
	if _datos[e]["hasta"] <= 0.0 or d > 60.0:
		_a_pasear(e)
		return
	if e._llego():
		_poner_postura(e, "escondido", true)
		_ojos(e, false)
		_datos[e] = {"hasta": 60.0}
		return
	e._moverse(minf(2.6, e.velocidad_perseguir), delta)
	e._animar(delta)


func _escondido(e: Node3D, delta: float) -> void:
	var j: Node3D = e.jugador
	var d := _plano(e.global_position - j.global_position).length()
	_datos[e]["hasta"] -= delta
	if _datos[e]["hasta"] <= 0.0 or d > 60.0:
		_a_pasear(e)
		return
	# Agachado y asomado hacia ti, sin hacer ruido
	e._mirar_hacia(j.global_position - e.global_position, delta, 3.0)
	var k := 1.0 - exp(-7.0 * delta)
	var tiembla := sin(Time.get_ticks_msec() * 0.004 + e.fase_paso) * 0.03
	e.modelo.transform = Transform3D(Basis(Vector3.UP, e.mirando) * Basis.from_scale(e._escala),
			Vector3(0, lerpf(e.modelo.position.y, -0.38 * e._escala.y, k), 0))
	for i in 2:
		e.muslos[i].rotation.x = lerpf(e.muslos[i].rotation.x, 1.45, k)
		e.rodillas[i].rotation.x = lerpf(e.rodillas[i].rotation.x, -2.0, k)
		e.hombros[i].rotation.x = lerpf(e.hombros[i].rotation.x, 0.9 + tiembla, k)
		e.codos[i].rotation.x = lerpf(e.codos[i].rotation.x, 1.1, k)
	e.tronco.rotation.x = lerpf(e.tronco.rotation.x, -0.45 + tiembla, k)
	e.cabeza.rotation.x = lerpf(e.cabeza.rotation.x, 0.35, k)
	if mundo.coche_actual and j == mundo.jugador:
		return
	var salta := SALTA_AGACHADO if j.get("modo") == "agachado" else SALTA_A
	if d < salta and e._mismo_piso() and e._parte_visible() > 0.0:
		saltar(e)


## ¡Bu!
func saltar(e: Node3D) -> void:
	_vuelve_a_perseguir(e)
	e.estado = "perseguir"
	_datos[e] = {"embiste_hasta": Time.get_ticks_msec() + int(T_EMBESTIDA * 1000.0)}
	e.espera_golpe = 0.25  # un instante para reaccionar
	_susto(e, 0.5)


func _susto(e: Node3D, sacudida: float) -> void:
	SonidoVivo.emitir("zombi/te_vio", e.global_position + Vector3.UP * 1.5, &"Zombis", 2.0, 1.0, 40.0)
	if e.jugador != mundo.jugador:
		return
	mundo.camara_arriba.sacudir(sacudida)
	Mando.vibrar(0.6, 0.9, 0.3)
	if _espera_susto <= 0.0:
		_espera_susto = ESPERA_SUSTO
		SonidoVivo.emitir("entorno/susto", e.global_position + Vector3.UP, &"Tension", -3.0, 1.0, 40.0)


func _falso_muerto(e: Node3D, delta: float) -> void:
	var j: Node3D = e.jugador
	var d := _plano(e.global_position - j.global_position).length()
	_datos[e]["hasta"] -= delta
	var b: Basis = Basis(Vector3.UP, e.mirando) * Basis(Vector3.RIGHT, PI / 2.0) * Basis(Vector3.UP, _datos[e]["giro"])
	e.modelo.transform = Transform3D(b * Basis.from_scale(e._escala), -b.y * 0.85 * e._escala.y + Vector3.UP * 0.24)
	# La pista: de vez en cuando le tiembla una mano
	var tic := maxf(0.0, sin(Time.get_ticks_msec() * 0.0011 + e.fase_paso * 7.0) - 0.93) * 14.0
	for i in 2:
		e.muslos[i].rotation.x = 0.1 - i * 0.2
		e.rodillas[i].rotation.x = -0.25 * i
		e.hombros[i].rotation.x = 0.3 + (sin(Time.get_ticks_msec() * 0.05) * 0.2 * tic if i == 1 else 0.0)
	if _datos[e]["hasta"] <= 0.0 or d > 60.0:
		_tirar(e, Vector3.ZERO, 0.0)  # se levanta como cualquiera que se cayó
		return
	if d < AGARRA_TOBILLO and e._mismo_piso():
		if j == mundo.jugador and en_pierna == null and _espera_agarre <= 0.0 and _se_puede_agarrar():
			_susto(e, 0.45)
			agarrar_pierna(e)


func _a_pasear(e: Node3D) -> void:
	limpiar(e)
	e.estado = "deambular"
	e.origen = e.global_position
	e.pausa = 1.0
	e.sospecha = 0.0


# ---------------------------------------------------------------- agarres

func _abrazar(e: Node3D) -> void:
	_poner_postura(e, "abrazo", false)
	abrazado = e
	esfuerzo_abrazo = 0.0
	_t_abrazo = 0.0
	_muerde_abrazo = 1.0
	_roba_al_abrazar = hay("robo") and _espera_robo <= 0.0 and randf() < 0.35
	_susto(e, 0.4)
	_frenar_al_jugador()


func agarrar_pierna(e: Node3D) -> void:
	var j: Node3D = mundo.jugador
	_cola = e.global_position
	if _plano(_cola - j.global_position).length() < 0.3:
		_cola = j.global_position - _delante(j)
	_poner_postura(e, "pierna", false)
	en_pierna = e
	esfuerzo_pierna = 0.0
	_t_pierna = 0.0
	_muerde_pierna = 1.2
	Mando.vibrar(0.4, 0.6, 0.2)
	mundo.camara_arriba.sacudir(0.25)
	_frenar_al_jugador()


## Con uno en la espalda no corres; con uno en la pierna corres, pero menos.
func _frenar_al_jugador() -> void:
	if mundo == null or mundo.get("jugador") == null:
		return
	var ef: Dictionary = mundo.jugador.efectos
	if abrazado:
		ef["astucia"] = {"vel": 0.45, "correr": 0.25}
	elif en_pierna:
		ef["astucia"] = {"vel": 0.7, "correr": 0.62}
	else:
		ef.erase("astucia")


## Lo llama el jugador al pulsar golpear o rodar. true = la tecla ya se usó en sacudirse.
func _forcejeo(accion: String) -> bool:
	if abrazado == null and en_pierna == null:
		return false
	var j: Node3D = mundo.jugador
	if accion == "rodar":
		if abrazado:
			mundo.supervivencia.gastar_energia(8.0)
			esfuerzo_abrazo += FUERZA_ESPACIO
			mundo.camara_arriba.sacudir(0.15)
			return true
		_soltar_pierna()
		return false  # y rueda de verdad
	j.tiempo_golpe = 0.3
	if abrazado:
		esfuerzo_abrazo += FUERZA_GOLPE
	else:
		esfuerzo_pierna += FUERZA_GOLPE * 1.4
	mundo.camara_arriba.sacudir(0.08)
	return true


func _llevar_abrazado(delta: float) -> void:
	var e := abrazado
	var j: Node3D = mundo.jugador
	_t_abrazo += delta
	esfuerzo_abrazo = maxf(0.0, esfuerzo_abrazo - AFLOJA * delta)
	if mundo.supervivencia.esta_muerto or mundo.coche_actual or not hay("abrazo"):
		_vuelve_a_perseguir(e)
		return
	if esfuerzo_abrazo >= 1.0 or _t_abrazo >= T_ABRAZO:
		var fuerte := esfuerzo_abrazo >= 1.0
		_tirar(e, -_delante(j) * (4.0 if fuerte else 2.0), 2.0 if fuerte else 0.8)
		e.recibir_golpe(15.0 if fuerte else 0.0, j.global_position)
		return
	if _roba_al_abrazar and _t_abrazo > 2.5:
		_roba_al_abrazar = false
		if robar(e):
			return
	_muerde_abrazo -= delta
	if _muerde_abrazo <= 0.0:
		_muerde_abrazo = 1.4
		mundo.jugador_herido(7.0, e.global_position)
	# Pegado a tu espalda, con los brazos por encima de tus hombros
	var reloj := Time.get_ticks_msec() * 0.001
	var base: Vector3 = j.modelo.global_position
	var delante := _delante(j)
	e.global_position = Vector3(base.x, j.global_position.y, base.z) - delante * 0.36
	e.mirando = j.mirando
	var vaiven := sin(reloj * 9.0) * (0.03 + 0.12 * esfuerzo_abrazo)
	e.modelo.transform = Transform3D(Basis(Vector3.UP, e.mirando) * Basis(Vector3.FORWARD, vaiven)
			* Basis.from_scale(e._escala), Vector3(0, 0.05, 0))
	var k := 1.0 - exp(-16.0 * delta)
	var anda := clampf(_plano(j.velocity).length(), 0.0, 1.0)
	for i in 2:
		var lado := 1.0 if i == 0 else -1.0
		e.hombros[i].rotation.x = lerpf(e.hombros[i].rotation.x, 1.55 + vaiven, k)
		e.hombros[i].rotation.z = lerpf(e.hombros[i].rotation.z, 0.3 * lado, k)
		e.codos[i].rotation.x = lerpf(e.codos[i].rotation.x, 0.7, k)
		e.muslos[i].rotation.x = lerpf(e.muslos[i].rotation.x, sin(reloj * 6.0 + i * PI) * 0.35 * anda, k)
		e.rodillas[i].rotation.x = lerpf(e.rodillas[i].rotation.x, -0.25, k)
	e.tronco.rotation.x = lerpf(e.tronco.rotation.x, -0.2, k)
	e.cabeza.rotation.x = lerpf(e.cabeza.rotation.x, -0.3 + 0.25 * maxf(0.0, sin(reloj * 4.5)), k)


func _llevar_en_pierna(delta: float) -> void:
	var e := en_pierna
	var j: Node3D = mundo.jugador
	_t_pierna += delta
	esfuerzo_pierna = maxf(0.0, esfuerzo_pierna - AFLOJA * delta)
	if mundo.supervivencia.esta_muerto or mundo.coche_actual or not hay("pierna"):
		_vuelve_a_perseguir(e)
		return
	if esfuerzo_pierna >= 1.0 or _t_pierna >= T_PIERNA:
		_soltar_pierna()
		return
	_muerde_pierna -= delta
	if _muerde_pierna <= 0.0:
		_muerde_pierna = 1.6
		mundo.jugador_herido(4.0, e.global_position)
	# Boca abajo, arrastrado: los pies siguen por donde pasaste, como una soga
	var tobillo: Vector3 = j.modelo.global_position
	tobillo.y = j.global_position.y
	var tira := tobillo - _cola
	tira.y = 0.0
	var largo: float = 2.1 * e._escala.y
	if tira.length() > largo or tira.length() < 0.05:
		_cola = tobillo - (tira.normalized() if tira.length() > 0.05 else _delante(j)) * largo
		tira = tobillo - _cola
		tira.y = 0.0
	var dir := tira.normalized()
	e.mirando = atan2(-dir.x, -dir.z)
	e.global_position = tobillo - dir * largo * 0.5
	var reloj := Time.get_ticks_msec() * 0.001
	var rapidez := clampf(_plano(j.velocity).length() / 3.0, 0.0, 1.0)
	var b := Basis(Vector3.UP, e.mirando + sin(reloj * 7.0) * 0.08 * rapidez) * Basis(Vector3.RIGHT, -(PI / 2.0 - 0.12))
	e.modelo.transform = Transform3D(b * Basis.from_scale(e._escala), -dir * largo * 0.5 + Vector3.UP * 0.16)
	var k := 1.0 - exp(-16.0 * delta)
	for i in 2:
		e.hombros[i].rotation.x = lerpf(e.hombros[i].rotation.x, 2.85, k)
		e.codos[i].rotation.x = lerpf(e.codos[i].rotation.x, 0.15, k)
		e.muslos[i].rotation.x = lerpf(e.muslos[i].rotation.x, sin(reloj * 8.0 + i * PI) * 0.2 * rapidez, k)
		e.rodillas[i].rotation.x = lerpf(e.rodillas[i].rotation.x, -0.2 - 0.2 * rapidez, k)
	e.tronco.rotation.x = lerpf(e.tronco.rotation.x, 0.1, k)
	e.cabeza.rotation.x = lerpf(e.cabeza.rotation.x, 0.6, k)


func _soltar_pierna() -> void:
	var e := en_pierna
	var hacia: Vector3 = e.global_position - mundo.jugador.global_position
	hacia.y = 0.0
	_tirar(e, hacia.normalized() * 2.5, 0.6)


# ---------------------------------------------------------------- el ladrón

## Te quita lo que llevas en la mano y sale corriendo. false = no llevas nada (o ya te robaron algo).
func robar(e: Node3D) -> bool:
	if robada != "" or not hay("robo") or mundo.mochila.infinito:
		return false
	var clave := ""
	if mundo.arsenal and mundo.arsenal.en_mano != "":
		clave = mundo.arsenal.en_mano
		if clave == "hozymartillo":
			clave = "hoz"
	elif mundo.lleva_pala:
		clave = "p"
	elif mundo.lleva_pistola:
		clave = "pistola"
	if clave == "":
		return false
	if clave == "pistola":
		mundo.alternar_pistola()  # la guarda, y mientras esté robada no se puede volver a sacar
		pistola_robada = true
	else:
		if clave == "p":
			mundo.alternar_pala()
		if mundo.mochila.quitar(_nombre(clave), 1) < 1:
			return false
	limpiar(e)
	robada = clave
	suelta = false
	suelta_en = e.global_position
	ladron = e
	e.estado = "ladron"
	_datos[e] = {"hasta": T_LADRON}
	_espera_robo = ESPERA_ROBO
	_poner_modelo()
	Arsenal.enganchar_en_mano(e.modelo.get_child(0) if e.modelo.get_child_count() > 0 else e.modelo, e._rig, _arma)
	SIGILO.de(mundo).dejar_persecucion(e)
	_susto(e, 0.3)
	mundo.mostrar_mensaje("It stole your %s! Hit it to get it back" % _nombre(clave).to_lower(), 3.0)
	return true


func _nombre(clave: String) -> String:
	return "Pistol" if clave == "pistola" else String(mundo.mochila.datos_de_tipo(clave)["nombre"])


func _poner_modelo() -> void:
	if is_instance_valid(_arma):
		_arma.queue_free()
	_arma = ModeloArma.crear("zapador" if robada == "p" else robada, 1, true, true)


func _huye(e: Node3D, delta: float) -> void:
	var j: Node3D = mundo.jugador
	_datos[e]["hasta"] -= delta
	var lejos := _plano(e.global_position - j.global_position)
	if _datos[e]["hasta"] <= 0.0 or lejos.length() > 35.0:
		_a_pasear(e)  # se aburre: la suelta ahí
		return
	if e.espera_ruta <= 0.0 or e._llego():
		var dir := lejos.normalized() if lejos.length() > 0.1 else Vector2.RIGHT
		for giro in [0.0, 0.7, -0.7, 1.4, -1.4]:
			var hacia := dir.rotated(giro + randf_range(-0.2, 0.2)) * 10.0
			var p := _sitio(e.global_position + Vector3(hacia.x, 0, hacia.y), 1)
			if p == Vector3.INF:
				continue
			e._ir_a(p, true)
			if not e.ruta.is_empty():
				break
	e._moverse(VEL_LADRON, delta)
	e._animar(delta)


func _soltar_arma(donde: Vector3) -> void:
	ladron = null
	if robada == "" or suelta:
		return
	suelta = true
	suelta_en = donde
	if not is_instance_valid(_arma):
		_poner_modelo()
	if _arma.get_parent():
		_arma.get_parent().remove_child(_arma)
	add_child(_arma)
	_arma.global_transform = Transform3D(Basis(Vector3.UP, randf() * TAU) * Basis(Vector3.FORWARD, PI / 2.0), donde + Vector3.UP * 0.06)
	_letrero.text = "Your " + _nombre(robada).to_lower()
	mundo.mostrar_mensaje("It dropped your %s. Go pick it up" % _nombre(robada).to_lower(), 2.5)


func _mirar_arma(delta: float) -> void:
	_letrero.visible = robada != "" and suelta
	if not _letrero.visible:
		return
	_letrero.global_position = suelta_en + Vector3.UP * 0.8
	_aviso_llena -= delta
	var j: Node3D = mundo.jugador
	if mundo.supervivencia.esta_muerto or mundo.coche_actual or j.global_position.distance_to(suelta_en) > RECOGE_A:
		return
	if robada == "pistola":
		pistola_robada = false
		if not mundo.lleva_pistola and (mundo.arsenal == null or mundo.arsenal.en_mano == "") and not mundo.lleva_pala:
			mundo.alternar_pistola()
	else:
		if mundo.mochila.anadir(robada, 1) < 1:
			if _aviso_llena <= 0.0:
				_aviso_llena = 4.0
				mundo.mostrar_mensaje("No room in the backpack for your %s" % _nombre(robada).to_lower(), 2.0)
			return
		if robada != "p" and mundo.arsenal and mundo.arsenal.en_mano == "" and not mundo.lleva_pistola and not mundo.lleva_pala:
			mundo.arsenal.equipar(robada, true)
	mundo.mostrar_mensaje("You got your %s back" % _nombre(robada).to_lower(), 2.0)
	robada = ""
	suelta = false
	_arma.queue_free()
	_arma = null


# ---------------------------------------------------------------- rodeo y perderlos

func _repartir_rodeo(delta: float) -> void:
	_espera_rodeo -= delta
	if _espera_rodeo > 0.0:
		return
	_espera_rodeo = 0.5
	_puesto_en_rodeo.clear()
	if not hay("rodeo"):
		return
	var j: Node3D = mundo.jugador
	var van: Array = _persiguen()
	van.sort_custom(func(a, b): return a.global_position.distance_squared_to(j.global_position) < b.global_position.distance_squared_to(j.global_position))
	var delante := _delante(j)
	var derecha := Vector3(-delante.z, 0, delante.x)
	var atras := false
	for i in range(1, van.size()):
		if not atras and i >= 2:
			_puesto_en_rodeo[van[i]] = 2
			atras = true
		else:  # por el costado que ya le queda más a mano: así no se cruzan
			_puesto_en_rodeo[van[i]] = 1 if derecha.dot(van[i].global_position - j.global_position) >= 0.0 else -1


func _persiguen() -> Array:
	return get_tree().get_nodes_in_group("enemigos").filter(func(e):
		return not e.remoto and not e.muriendo and e.jugador == mundo.jugador and e.estado in ["perseguir", "atacar"])


## Te perseguían, ya no te persigue ninguno y alguno sigue vivo buscándote: los perdiste.
func _mirar_si_los_perdiste(delta: float) -> void:
	if not hay("perder"):
		return
	var van := _persiguen()
	if not van.is_empty():
		_me_seguian = van
		_t_seguido += delta
		return
	if _me_seguian.is_empty():
		return
	var buscando := _me_seguian.any(func(e): return is_instance_valid(e) and not e.muriendo and e.estado in ["investigar", "deambular"])
	if buscando and _t_seguido > 1.5 and abrazado == null and en_pierna == null and not mundo.supervivencia.esta_muerto:
		mundo.mostrar_mensaje("You lost them", 2.0)
	_me_seguian = []
	_t_seguido = 0.0


# ---------------------------------------------------------------- pistas y partida guardada

func pistas() -> Array:
	if abrazado:
		return [{"accion": "golpear", "texto": "Shake it off", "detalle": "press it fast"}, {"accion": "rodar", "texto": "Throw it off"}]
	if en_pierna:
		return [{"accion": "golpear", "texto": "Kick it off", "detalle": "press it fast"}, {"accion": "rodar", "texto": "Roll free"}]
	return []


func guardar() -> Dictionary:
	return {"robada": robada, "x": suelta_en.x, "y": suelta_en.y, "z": suelta_en.z}


func cargar(d: Dictionary) -> void:
	_preparar()
	robada = String(d.get("robada", ""))
	pistola_robada = robada == "pistola"
	suelta = false
	if robada != "":
		_soltar_arma(Vector3(d.get("x", 0.0), d.get("y", 0.0), d.get("z", 0.0)))
