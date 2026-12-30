extends Node
## SUBIR Y BAJAR DEL COCHE Y DE LA BICI, CON ANIMACIÓN (interruptor "subir_bajar" del menú F9).
## Antes: con E aparecías dentro o fuera al instante, y si ibas rápido el vehículo se paraba en seco.
## Ahora (como en los juegos de mundo abierto):
##   - Subir al coche: lo rodeas caminando hasta la puerta, agarras la manija, abres, metes un pie, te
##     agachas, te sientas mirando al frente, metes el otro pie y cierras. Si tocas una tecla de moverte
##     mientras caminas, se cancela. Las posturas están en vehiculos/pose_entrar.gd.
##   - Subir a la bici: te acercas, la levantas si estaba tirada y pasas la pierna por encima de la
##     rueda de atrás, siempre mirando hacia adelante.
##   - Bajar (E) en marcha: primero FRENA solo hasta casi pararse y después te bajas (abres la puerta
##     y te pones de pie / bajas de la bici y le pones la pata).
##   - E OTRA VEZ mientras frena, si aún va rápido: te TIRAS en marcha y ruedas por el suelo. El
##     vehículo sigue solo hasta pararse (la bici cae de lado y se arrastra).
## Lo crea mundo_3d.gd ("SubirBajar"). Las funciones de siempre (subir_al_coche, bajar_de_bici...)
## siguen siendo las que hacen el cambio de verdad; esto solo pone la animación alrededor.

const EfectosFisica = preload("res://scripts/3d/efectos_fisica.gd")
const PoseSentado = preload("res://scripts/3d/vehiculos/pose_sentado.gd")
const PoseEntrar = preload("res://scripts/3d/vehiculos/pose_entrar.gd")

const VEL_FRENAR_ANTES := 1.2  # m/s: más rápido que esto, primero frena
const VEL_TIRARSE := 3.0  # m/s: más rápido que esto, la segunda E te tira en marcha
const ESPERA_MAX_FRENADA := 3.0  # s: si no consigue frenar (cuesta abajo, atascado...), baja igual

var mundo: Node
## Mientras dura una animación, el mundo no hace caso a las teclas del jugador.
var ocupado := false
var _frenando: Node3D = null  # vehículo que está frenando para que bajes
var _tiempo_frenando := 0.0


func _ready() -> void:
	mundo = get_parent()


func _activo() -> bool:
	return Fisica.on("subir_bajar")


func _ef() -> Node:
	return EfectosFisica.de(mundo)


func _sonar(nombre: String, punto: Vector3, volumen := 1.0) -> void:
	var ef := _ef()
	if ef:
		ef.sonar(nombre, punto, volumen)


func _esperar(seg: float) -> void:
	await get_tree().create_timer(seg, false).timeout


# ================================================================== subir
## El jugador ha pulsado E delante del coche.
func subir_al_coche(coche: Node3D) -> void:
	if not _activo():
		mundo.subir_al_coche(coche)
		return
	if ocupado:
		return
	var n: int = coche.asiento_libre()
	if n == 0:
		mundo.mostrar_mensaje("It's full", 1.5)
		return
	ocupado = true
	var j: CharacterBody3D = mundo.jugador
	_quieto(j)
	var hoja: String = coche.puerta_de(n)  # "" = sin puerta (carrito, bote, segway...)
	var al_lado: Vector3 = coche.lado_de(n)
	# 1) Rodear el vehículo hasta la manija (si tocas una tecla de moverte, se cancela)
	var parada := al_lado
	if hoja != "" and al_lado.x != 0.0 and coche.familia() != "bus":
		# Un paso por detrás de la manija: así la puerta se abre por delante de ti y no a través de ti
		parada.z = _manija(coche, hoja).z + 0.32
		parada.x -= signf(parada.x) * 0.06
	if not await _ir(j, coche, parada):
		_soltar(j)
		ocupado = false
		return
	var rig := PoseSentado.piezas_de(j)
	# 2) Agarra la manija y abre
	if hoja != "":
		await _animar(0.16, func(u: float, k: float) -> void:
			_encarar(j, coche.global_transform * _manija(coche, hoja), k)
			_mano_en(j, rig, coche, hoja, lerpf(0.2, 1.0, u)))
		if not _sigue(coche):
			_abortar(j)
			return
		coche.mover_pieza(hoja, 1.0, 0.38)
		_sonar("puerta_abre", j.global_position, 0.8)
		await _animar(0.24, func(_u: float, _k: float) -> void: _mano_en(j, rig, coche, hoja, 0.7))
		if _sigue(coche) and not await _ir(j, coche, al_lado, false):
			_soltar(j)
			coche.mover_pieza(hoja, 0.0, 0.3)
			ocupado = false
			return
	if not _sigue(coche):
		_abortar(j)
		return
	# 3) Se mete: pie de adentro, se sienta, pie de afuera
	_sin_choque(j)
	mundo._pegar_dibujo(coche, true)
	var desde := j.global_position
	var fp: bool = mundo.primera_persona
	var inicio: Transform3D = mundo._visual(coche, coche.global_transform).affine_inverse() * j.modelo.global_transform
	var datos := PoseEntrar.preparar(coche, n, coche.global_transform.affine_inverse() * desde, j._alto_cadera, false, inicio)
	var giro_ini: float = j.mirando
	var largo: float = clampf(0.6 + desde.distance_to(coche.global_transform * coche.sitio(n).origin) * 0.32, 0.8, 1.15)
	await _animar(largo, func(u: float, k: float) -> void:
		if not is_instance_valid(coche):
			return
		var donde: Transform3D = mundo._visual(coche, coche.global_transform)
		var hasta: Vector3 = coche.global_transform * coche.sitio(n).origin if fp else coche.global_position
		j.global_position = Vector3(lerpf(desde.x, hasta.x, u), lerpf(desde.y, coche.global_position.y, u), lerpf(desde.z, hasta.z, u))
		var frente: Vector3 = donde.basis * -coche.sitio(n).basis.z
		j.mirando = lerp_angle(giro_ini, atan2(-frente.x, -frente.z), smoothstep(0.1, 0.8, u))
		PoseEntrar.poner(j.modelo, rig, coche, donde, datos, u, _punto_puerta(coche, hoja, donde), lerpf(k, 1.0, u)))
	if is_instance_valid(coche) and not mundo.supervivencia.esta_muerto:
		mundo.subir_al_coche(coche)
	if mundo.coche_actual == null:  # voló, se llenó...: te quedas a pie
		_a_pie(j, rig, desde)
		ocupado = false
		return
	# Se hunde un poco hacia tu lado con tu peso
	coche._bal.y += 0.35 * signf(coche.sitio(n).origin.x)
	coche._cab.y += 0.08
	# 4) Ya sentado, cierra la puerta
	if hoja != "":
		coche.mover_pieza(hoja, 0.0, 0.32)
		await _animar(0.32, func(_u: float, k: float) -> void: _sentado(j, rig, coche, n, k, hoja))
		_sonar("puerta_cierra_%d" % (randi() % 2 + 1), j.global_position, 0.75)
	ocupado = false


## El jugador ha pulsado E delante de la bici.
func subir_a_bici(b: Node3D) -> void:
	if not _activo():
		mundo.subir_a_bici(b)
		return
	if ocupado:
		return
	ocupado = true
	var j: CharacterBody3D = mundo.jugador
	_quieto(j)
	var eje: Vector3 = b.global_transform.basis.x
	eje.y = 0.0
	eje = eje.normalized() if eje.length() > 0.1 else Vector3.RIGHT
	var lado := 1.0  # te subes por el lado en el que estás
	if Fisica.on("bici_suelo") and (j.global_position - b.global_position).dot(eje) < 0.0:
		lado = -1.0
	var al_lado: Vector3 = b.global_position + eje * lado * 0.55
	if not await _andar_hasta(j, al_lado):
		_soltar(j)
		ocupado = false
		return
	# Si estaba tirada, la levantas
	if b.has_method("levantar") and b.tumbada != 0.0:
		_encarar(j, b.global_position, 1.0)
		b.levantar()
		await _esperar(0.45)
	if not is_instance_valid(b):
		_abortar(j)
		return
	_sonar("bici_pata", b.global_position, 0.6)
	# Pasar la pierna por encima, mirando hacia adelante
	_sin_choque(j)
	mundo._pegar_dibujo(b, true)
	var rig := PoseSentado.piezas_de(j)
	var desde := j.global_position
	var giro_ini: float = j.mirando
	await _animar(0.6, func(u: float, k: float) -> void:
		if not is_instance_valid(b):
			return
		j.global_position = desde.lerp(b.global_position, smoothstep(0.0, 1.0, u))
		j.mirando = lerp_angle(giro_ini, b.rotation.y, smoothstep(0.0, 0.35, u))
		PoseEntrar.montar(j.modelo, rig, b, mundo._visual(b, b.global_transform), lado, j._alto_cadera, j.SILLIN_ATRAS, u, lerpf(k, 1.0, u)))
	if not is_instance_valid(b) or mundo.supervivencia.esta_muerto:
		_a_pie(j, rig, desde)
		ocupado = false
		return
	j.modelo.position = Vector3.ZERO
	mundo.subir_a_bici(b)
	if mundo.bici_actual != b:  # (online) se la llevó otro mientras te subías
		_a_pie(j, rig, desde)
		ocupado = false
		return
	if "inclinacion" in b:
		b.inclinacion.y += 0.5 * lado  # se mece con tu peso
	ocupado = false


# ================================================================== bajar
## E dentro del coche o de la bici.
func pedir_bajar(vehiculo: Node3D) -> void:
	if vehiculo.is_in_group("vehiculos") and vehiculo.datos.vuela and not vehiculo.posado and vehiculo.Vuelo.altura(vehiculo) > 1.2:
		mundo.mostrar_mensaje("Land first. The People's Air Taxi has no stairs", 2.0)
		return
	if not _activo():
		_bajar_ya(vehiculo)
		return
	if ocupado and _frenando == null:
		return
	var rapidez := absf(vehiculo.velocidad)
	if vehiculo.is_in_group("vehiculos") and not vehiculo.conduzco:  # de acompañante no puedes frenar
		if rapidez > VEL_TIRARSE:
			_tirarse(vehiculo)
		else:
			_bajar_con_animacion(vehiculo)
		return
	if _frenando == vehiculo:
		# Segunda E mientras frena: si aún va rápido, te tiras
		if rapidez > VEL_TIRARSE:
			_tirarse(vehiculo)
		return
	if rapidez > VEL_FRENAR_ANTES:
		_frenando = vehiculo
		_tiempo_frenando = 0.0
		ocupado = true
		vehiculo.freno_forzado = true
		mundo.mostrar_mensaje("Braking to get off...  (E again: bail out while moving)", 1.5)
		return
	_bajar_con_animacion(vehiculo)


func _process(delta: float) -> void:
	if _frenando == null:
		return
	if not is_instance_valid(_frenando):
		_frenando = null
		ocupado = false
		return
	_tiempo_frenando += delta
	if absf(_frenando.velocidad) < 0.6 or _tiempo_frenando > ESPERA_MAX_FRENADA:
		var v := _frenando
		_dejar_de_frenar()
		_bajar_con_animacion(v)


func _dejar_de_frenar() -> void:
	if _frenando and is_instance_valid(_frenando):
		_frenando.freno_forzado = false
	_frenando = null
	ocupado = false


func _bajar_ya(vehiculo: Node3D) -> void:
	if vehiculo == mundo.coche_actual:
		mundo.bajar_del_coche()
	elif vehiculo == mundo.bici_actual:
		mundo.bajar_de_bici()


func _bajar_con_animacion(vehiculo: Node3D) -> void:
	# Mientras frenaba ya te sacaron de ahí (volcó, explotó...): no hay nada de donde bajar
	if vehiculo != mundo.coche_actual and vehiculo != mundo.bici_actual:
		if "freno_forzado" in vehiculo:
			vehiculo.freno_forzado = false
		ocupado = false
		return
	ocupado = true
	if vehiculo == mundo.coche_actual:
		await _bajar_del_coche(vehiculo)
	else:
		await _bajar_de_la_bici(vehiculo)
	ocupado = false


func _bajar_del_coche(coche: Node3D) -> void:
	var j: CharacterBody3D = mundo.jugador
	var n: int = mundo.mi_asiento
	var hoja: String = coche.puerta_de(n)
	var fuera: Vector3 = mundo.pie_al_bajar(coche, coche.lado_de(n))
	# Contra una pared, dado vuelta o en primera persona: el cambio de verdad primero (elige otro lado)
	if not mundo._hay_sitio(fuera) or coche.global_basis.y.y < 0.6 or mundo.primera_persona:
		await _bajar_simple(coche, n, hoja)
		return
	if "freno_forzado" in coche:
		coche.freno_forzado = true
	var rig := PoseSentado.piezas_de(j)
	# 1) Abre la puerta sentado
	if hoja != "":
		coche.mover_pieza(hoja, 1.0, 0.32)
		_sonar("puerta_abre", j.global_position, 0.8)
		await _animar(0.26, func(_u: float, k: float) -> void: _sentado(j, rig, coche, n, k, hoja))
	# 2) Saca el pie, se gira hacia afuera y se pone de pie
	if is_instance_valid(coche) and mundo.coche_actual == coche:
		if "_bal" in coche:
			coche._bal.y += 0.3  # el coche se alivia de tu peso
		var datos := PoseEntrar.preparar(coche, n, coche.global_transform.affine_inverse() * fuera, j._alto_cadera, true)
		await _animar(0.95, func(v: float, k: float) -> void:
			if not is_instance_valid(coche) or mundo.coche_actual != coche:
				return
			var donde: Transform3D = mundo._visual(coche, coche.global_transform)
			var frente: Vector3 = donde.basis * -(datos.de_pie as Basis).z
			j.mirando = lerp_angle(coche.rotation.y, atan2(-frente.x, -frente.z), smoothstep(0.0, 0.9, v))
			j.global_position = coche.global_position.lerp(fuera, v)
			PoseEntrar.poner(j.modelo, rig, coche, donde, datos, 1.0 - v, _punto_puerta(coche, hoja, donde), k))
	if mundo.coche_actual == null:  # te echaron o explotó mientras salías
		_soltar(j)
		return
	if is_instance_valid(coche) and "freno_forzado" in coche:
		coche.freno_forzado = false
	_bajar_ya(coche)
	if mundo.coche_actual != null:  # se tapó el sitio justo ahora: te quedas adentro
		return
	j.cadera.position.y = j._alto_cadera  # ya de pie: que no dé un bajón al cerrar la puerta
	if hoja != "" and is_instance_valid(coche):
		await _cerrar_desde_afuera(j, rig, coche, hoja)


## Un paso atrás para dejar pasar la puerta y la empuja con la mano.
func _cerrar_desde_afuera(j: CharacterBody3D, rig: Dictionary, coche: Node3D, hoja: String) -> void:
	_quieto(j)
	coche.mover_pieza(hoja, 0.0, 0.34)
	await _animar(0.3, func(_u: float, k: float) -> void:
		if is_instance_valid(coche):
			_encarar(j, coche.global_transform * _manija(coche, hoja), k * 0.6)
			_mano_en(j, rig, coche, hoja, k))
	if is_instance_valid(coche):
		_sonar("puerta_cierra_%d" % (randi() % 2 + 1), coche.global_position, 0.75)
	_soltar(j)


## Sin pose completa: aparece donde haya sitio y la cámara sube desde la altura del asiento.
func _bajar_simple(coche: Node3D, n: int, hoja: String) -> void:
	var j: CharacterBody3D = mundo.jugador
	var asiento: Vector3 = coche.global_transform * coche.sitio(n).origin
	if hoja != "":
		coche.mover_pieza(hoja, 1.0, 0.25)
		_sonar("puerta_abre", asiento, 0.8)
		await _esperar(0.2)
	if not is_instance_valid(coche) or mundo.coche_actual != coche:
		return
	_bajar_ya(coche)
	if mundo.coche_actual == null:
		_quieto(j)
		if "_bal" in coche:
			coche._bal.y += 0.3
		var hasta := j.global_position
		var desde := Vector3(asiento.x, hasta.y, asiento.z)
		if not mundo.primera_persona or desde.distance_to(hasta) > 2.5:
			desde = hasta
		await _animar(0.35, func(u: float, _k: float) -> void:
			j.global_position = desde.lerp(hasta, smoothstep(0.0, 1.0, u))
			j.modelo.position.y = lerpf(-0.45, 0.0, smoothstep(0.0, 1.0, u)))
		_soltar(j)
	if hoja != "" and is_instance_valid(coche):
		coche.mover_pieza(hoja, 0.0, 0.3)
		_sonar("puerta_cierra_%d" % (randi() % 2 + 1), coche.global_position, 0.75)


func _bajar_de_la_bici(b: Node3D) -> void:
	var j: CharacterBody3D = mundo.jugador
	_bajar_ya(b)  # (elige el lado que esté libre)
	_quieto(j)
	var hasta := j.global_position
	var lado := 1.0 if (hasta - b.global_position).dot(b.global_transform.basis.x) > 0.0 else -1.0
	if not mundo.primera_persona:
		var rig := PoseSentado.piezas_de(j)
		mundo._pegar_dibujo(b, true)
		await _animar(0.5, func(v: float, k: float) -> void:
			if not is_instance_valid(b):
				return
			j.global_position = b.global_position.lerp(hasta, smoothstep(0.0, 1.0, v))
			j.mirando = b.rotation.y
			PoseEntrar.montar(j.modelo, rig, b, mundo._visual(b, b.global_transform), lado, j._alto_cadera, j.SILLIN_ATRAS, 1.0 - v, k))
		_a_pie(j, {}, hasta)
	if is_instance_valid(b):
		_sonar("bici_pata", b.global_position, 0.6)
	_soltar(j)


## Tirarse en marcha: sales despedido hacia delante y a un lado y ruedas por el suelo.
func _tirarse(vehiculo: Node3D) -> void:
	var vel: Vector3 = vehiculo.vel
	var rapidez := vel.length()
	_dejar_de_frenar()
	ocupado = true
	var j: CharacterBody3D = mundo.jugador
	var es_bici: bool = vehiculo == mundo.bici_actual
	_bajar_ya(vehiculo)
	if vehiculo == mundo.coche_actual:  # no había sitio
		ocupado = false
		return
	if es_bici:
		# bajar_de_bici la para del todo: aquí sigue sola y se cae de lado
		vehiculo.vel = vel * 0.85
		vehiculo.velocidad = vel.length() * 0.85
		if vehiculo.has_method("tumbar"):
			vehiculo.tumbar(1.0 if randf() < 0.5 else -1.0)
	var adelante := vel.normalized() if rapidez > 0.1 else -vehiculo.global_transform.basis.z
	var lado: Vector3 = (j.global_position - vehiculo.global_position)
	lado.y = 0.0
	lado = lado.normalized() if lado.length() > 0.1 else vehiculo.global_transform.basis.x
	var direccion := (adelante * 0.75 + lado * 0.45).normalized()
	j.caer_rodando(direccion, minf(rapidez * 0.75, 10.0))
	var ef := _ef()
	if ef:
		ef.sonar_uno("caida", 2, j.global_position, clampf(rapidez / 8.0, 0.5, 1.0))
		ef.sonar("rodar_ropa", j.global_position, 0.6)
		ef.sacudir(clampf(rapidez / 14.0, 0.2, 0.6))
		ef.polvo(j.global_position + Vector3(0, 0.05, 0), 0.8)
	# Duele un poco (más cuanto más rápido)
	if mundo.supervivencia and rapidez > 6.0:
		mundo.supervivencia.sumar("salud", -(rapidez - 6.0) * 1.5)
		mundo.modulos.llamar("al_caer", [rapidez])  # tobillo torcido (MS-05)
		mundo.hud.destello_dano()
	await _esperar(0.8)
	ocupado = false


# ================================================================== ayudas
func _quieto(j: CharacterBody3D) -> void:
	j.puede_moverse = false
	j.set_physics_process(false)
	j.velocity = Vector3.ZERO


func _soltar(j: CharacterBody3D) -> void:
	j.puede_moverse = true
	j.set_physics_process(true)


## Se acabó a mitad de camino (explotó, se fue, te moriste): vuelves a mandar tú.
func _abortar(j: CharacterBody3D) -> void:
	_soltar(j)
	ocupado = false


func _sigue(coche: Node3D) -> bool:
	return is_instance_valid(coche) and not coche.explotado and absf(coche.velocidad) < 1.5 and not mundo.supervivencia.esta_muerto


## Mientras se mete no choca con el vehículo (si no, lo empujaría).
func _sin_choque(j: CharacterBody3D) -> void:
	j.collision_layer = 0
	j.collision_mask = 0


## De vuelta de pie en ese punto, con el muñeco en su sitio.
func _a_pie(j: CharacterBody3D, rig: Dictionary, punto: Vector3) -> void:
	mundo._pegar_dibujo(null, false)
	if not rig.is_empty():
		PoseSentado.soltar(j.modelo, rig)
	j.modelo.position = Vector3.ZERO
	j.modelo.rotation = Vector3(0, j.mirando, 0)
	j.global_position = punto
	j.collision_layer = 1
	j.collision_mask = j.MASCARA
	_soltar(j)


## Llama a cada_cuadro(u de 0 a 1, k de suavizado) hasta que pasen esos segundos.
func _animar(segundos: float, cada_cuadro: Callable) -> void:
	var t := 0.0
	while t < segundos:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var delta := get_process_delta_time()
		t += delta
		cada_cuadro.call(minf(t / segundos, 1.0), 1.0 - exp(-20.0 * delta))


## Gira hacia un punto (k = 1: de una vez).
func _encarar(j: CharacterBody3D, punto: Vector3, k: float) -> void:
	var d := punto - j.global_position
	if Vector2(d.x, d.z).length() < 0.05:
		return
	j.mirando = lerp_angle(j.mirando, atan2(-d.x, -d.z), k)
	j.modelo.rotation.y = j.mirando


## La manija: el borde de la puerta más lejos de la bisagra (coordenadas del vehículo, se mueve con ella).
func _manija(coche: Node3D, hoja: String, metida := 0.0) -> Vector3:
	var pieza: Node3D = coche.dibujo.pieza(hoja)
	var c: AABB = (pieza as MeshInstance3D).get_aabb() if pieza is MeshInstance3D else AABB(Vector3(-0.05, 0, 0), Vector3(0.1, 1, 0.9))
	var p := c.get_center()
	p.y = lerpf(c.position.y, c.end.y, 0.55)
	var eje := 2 if c.size.z > c.size.x else 0
	p[eje] = (c.end[eje] - 0.1 - metida) if absf(c.end[eje]) > absf(c.position[eje]) else (c.position[eje] + 0.1 + metida)
	return pieza.transform * p


## Donde apoya la mano en la puerta mientras entra, sale o cierra desde adentro (mundo), o null.
func _punto_puerta(coche: Node3D, hoja: String, donde: Transform3D) -> Variant:
	if hoja == "" or not is_instance_valid(coche):
		return null
	return donde * _manija(coche, hoja, 0.25)


func _mano_en(j: CharacterBody3D, rig: Dictionary, coche: Node3D, hoja: String, k: float) -> void:
	if not is_instance_valid(coche):
		return
	var punto: Vector3 = coche.global_transform * _manija(coche, hoja)
	# La mano del lado de la bisagra (así la puerta no le pega en el cuerpo)
	var bisagra: Vector3 = coche.global_transform * coche.dibujo.reposo(hoja).origin
	var suf := "der" if j.modelo.global_basis.x.dot(bisagra - j.global_position) > 0.0 else "izq"
	PoseSentado._girar(rig["tronco"], Vector3(-0.22, 0.0, 0.0), k * 0.5)  # se inclina un poco hacia la manija
	_mano(rig, suf, punto, k)


func _mano(rig: Dictionary, suf: String, punto: Vector3, k: float) -> void:
	var q := -1.0 if suf == "izq" else 1.0
	var m := (rig["mano_der"] as Node3D).position if rig.get("mano_der") != null else Vector3(0.0, -0.245, -0.01)
	m.x *= q
	PoseSentado.ik(rig["hombro_" + suf], rig["codo_" + suf], m, punto, Vector3(q, -0.55, 0.3), 1.0, k)


## Ya sentado (o todavía), con la mano de afuera en la puerta.
func _sentado(j: CharacterBody3D, rig: Dictionary, coche: Node3D, n: int, k: float, hoja: String) -> void:
	if not is_instance_valid(coche) or mundo.coche_actual != coche:
		return
	j.global_position = coche.global_position
	var donde: Transform3D = mundo._visual(coche, coche.global_transform)
	PoseSentado.sentar(j.modelo, rig, coche, donde, n, get_process_delta_time(), 0.0)
	var punto: Variant = _punto_puerta(coche, hoja, donde)
	if punto != null and coche.familia() != "bus":
		_mano(rig, "der" if coche.sitio(n).basis.x.dot(coche.lado_de(n)) > 0.0 else "izq", punto, k)


## Va caminando hasta un punto del vehículo (coordenadas del vehículo), rodeándolo si está del otro lado.
func _ir(j: CharacterBody3D, coche: Node3D, meta: Vector3, cancela := true) -> bool:
	var ruta := _rodear(coche, coche.global_transform.affine_inverse() * j.global_position, meta)
	for i in ruta.size():
		if not _sigue(coche):
			return false
		if not await _andar_hasta(j, coche.global_transform * ruta[i], cancela, i == ruta.size() - 1):
			return false
	return true


## El camino más corto por fuera del vehículo (por las esquinas que estén libres).
func _rodear(coche: Node3D, a: Vector3, b: Vector3) -> Array[Vector3]:
	var w: float = coche.medio_ancho + 0.5
	var l: float = coche.medio_largo + 0.5
	var chico := Rect2(-w + 0.22, -l + 0.22, (w - 0.22) * 2.0, (l - 0.22) * 2.0)
	var directo: Array[Vector3] = [b]
	if not _corta(chico, a, b):
		return directo
	var esquinas: Array[Vector3] = [Vector3(-w, 0, -l), Vector3(w, 0, -l), Vector3(w, 0, l), Vector3(-w, 0, l)]
	var libre: Array[bool] = []
	for e in esquinas:
		var p: Vector3 = coche.global_transform * e
		p.y = mundo.jugador.global_position.y
		libre.append(mundo._hay_sitio(p))
	var mejor := directo
	var corto := INF
	for i in 4:
		for largo in 3:  # una, dos o (casos raros) tres esquinas seguidas, para los dos lados
			for paso in [1, 3]:
				var ruta: Array[Vector3] = []
				var bien := true
				for m in largo + 1:
					var e: int = (i + m * paso) % 4
					bien = bien and libre[e]
					ruta.append(esquinas[e])
				ruta.append(b)
				var d := 0.0
				var antes := a
				for p in ruta:
					bien = bien and not _corta(chico, antes, p)
					d += antes.distance_to(p)
					antes = p
				if bien and d < corto:
					corto = d
					mejor = ruta
	return mejor


func _corta(r: Rect2, a: Vector3, b: Vector3) -> bool:
	var p := Vector2(a.x, a.z)
	var q := Vector2(b.x, b.z)
	for i in range(1, 16):
		if r.has_point(p.lerp(q, i / 16.0)):
			return true
	return false


## Camina de verdad (con sus piernas y chocando con las cosas) hasta ese punto. false: lo cancelaste.
func _andar_hasta(j: CharacterBody3D, destino: Vector3, cancela := true, ultimo := true) -> bool:
	var falta := Vector2(destino.x - j.global_position.x, destino.z - j.global_position.z).length()
	var rapidez: float = j.vel_andar() * 1.15 if falta < 1.6 else j.vel_correr() * 0.8
	j.modo = "andar" if falta < 1.6 else "correr"
	var tope := falta / rapidez + 0.5
	while falta > (0.06 if ultimo else 0.25) and tope > 0.0:
		await get_tree().physics_frame
		var delta := get_physics_process_delta_time()
		tope -= delta
		if mundo.supervivencia.esta_muerto:
			return false
		if cancela:
			for tecla in ["mover_arriba", "mover_abajo", "mover_izquierda", "mover_derecha"]:
				if Input.is_action_just_pressed(tecla):
					j.modo = "parado"
					return false
		var d := Vector3(destino.x - j.global_position.x, 0, destino.z - j.global_position.z)
		falta = d.length()
		var v := minf(rapidez, falta / delta)
		j.velocity = d.normalized() * v
		j.move_and_slide()
		j.global_position.y = j._altura_suelo()
		if falta > 0.1:
			_encarar(j, destino, 1.0 - exp(-16.0 * delta))
		j._animar(delta, v)
	j.velocity = Vector3.ZERO
	j.modo = "parado"
	# Algo le tapó el paso: el último tramo se acomoda solo
	if ultimo and falta > 0.06:
		var desde := j.global_position
		var hasta := Vector3(destino.x, desde.y, destino.z)
		await _animar(0.2, func(u: float, _k: float) -> void: j.global_position = desde.lerp(hasta, u))
	return true
