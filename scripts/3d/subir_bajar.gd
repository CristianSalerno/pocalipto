extends Node
## SUBIR Y BAJAR DEL COCHE Y DE LA BICI, CON ANIMACIÓN (interruptor "subir_bajar" del menú F9).
## Antes: con E aparecías dentro o fuera al instante, y si ibas rápido el vehículo se paraba en seco.
## Ahora:
##   - Subir al coche: vas hasta la puerta del conductor, se abre, te sientas (el coche se hunde
##     un poco hacia tu lado) y se cierra la puerta.
##   - Subir a la bici: te acercas, la levantas si estaba tirada, pasas la pierna y te montas (la
##     bici se mece un poco con tu peso).
##   - Bajar (E) en marcha: primero FRENA solo hasta casi pararse y después te bajas (abres la puerta
##     y te pones de pie / bajas de la bici y le pones la pata).
##   - E OTRA VEZ mientras frena, si aún va rápido: te TIRAS en marcha y ruedas por el suelo. El
##     vehículo sigue solo hasta pararse (la bici cae de lado y se arrastra).
## Lo crea mundo_3d.gd ("SubirBajar"). Las funciones de siempre (subir_al_coche, bajar_de_bici...)
## siguen siendo las que hacen el cambio de verdad; esto solo pone la animación alrededor.

const EfectosFisica = preload("res://scripts/3d/efectos_fisica.gd")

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
	var t: Transform3D = coche.global_transform
	var asiento: Vector3 = t * coche.sitio(n).origin
	var puerta: Vector3 = t * coche.lado_de(n)
	puerta.y = j.global_position.y
	var hoja: String = coche.puerta_de(n)  # "" = sin puerta (carrito, bote, segway...)
	# 1) Ir hasta la puerta (mirando al coche)
	await _caminar(j, puerta, 0.32)
	_mirar(j, asiento)
	# 2) Se abre la puerta
	if hoja != "" and is_instance_valid(coche):
		coche.mover_pieza(hoja, 1.0, 0.25)
		_sonar("puerta_abre", puerta, 0.8)
		await _esperar(0.18)
	# 3) Agacharse y entrar (sin puerta: un saltito para subirse)
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw.tween_property(j, "global_position", Vector3(asiento.x, j.global_position.y, asiento.z), 0.32)
	tw.tween_property(j.modelo, "position:y", -0.45 if hoja != "" else 0.3, 0.32)
	await tw.finished
	j.modelo.position.y = 0.0
	if is_instance_valid(coche) and not mundo.supervivencia.esta_muerto:
		mundo.subir_al_coche(coche)
	if mundo.coche_actual == null:  # voló, se llenó...: te quedas a pie
		j.global_position = puerta
		_soltar(j)
		ocupado = false
		return
	# Se hunde un poco hacia tu lado con tu peso
	coche._bal.y += 0.35 * signf(coche.sitio(n).origin.x)
	coche._cab.y += 0.08
	await _esperar(0.2)
	if hoja != "" and is_instance_valid(coche):
		coche.mover_pieza(hoja, 0.0, 0.3)
		_sonar("puerta_cierra_%d" % (randi() % 2 + 1), puerta, 0.75)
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
	var lado: Vector3 = b.global_transform.basis.x
	lado.y = 0.0
	lado = lado.normalized() if lado.length() > 0.1 else Vector3.RIGHT
	if Fisica.on("bici_suelo") and (j.global_position - b.global_position).dot(lado) < 0.0:
		lado = -lado  # te subes por el lado en el que estás (antes, siempre por la derecha)
	var al_lado: Vector3 = b.global_position + lado * 0.7
	al_lado.y = j.global_position.y
	await _caminar(j, al_lado, 0.25)
	_mirar(j, b.global_position)
	# Si estaba tirada, la levantas
	if b.has_method("levantar") and b.tumbada != 0.0:
		b.levantar()
		await _esperar(0.45)
	_sonar("bici_pata", b.global_position, 0.6)
	# Pasar la pierna por encima: un saltito hasta el sillín
	var tw := create_tween().set_parallel()
	tw.tween_property(j, "global_position", Vector3(b.global_position.x, j.global_position.y, b.global_position.z), 0.3).set_trans(Tween.TRANS_SINE)
	tw.tween_property(j.modelo, "position:y", 0.22, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(j.modelo, "position:y", 0.0, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	mundo.subir_a_bici(b)
	if "inclinacion" in b:
		b.inclinacion.y += 0.5  # se mece con tu peso
	ocupado = false


# ================================================================== bajar
## E dentro del coche o de la bici.
func pedir_bajar(vehiculo: Node3D) -> void:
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
	ocupado = true
	var j: CharacterBody3D = mundo.jugador
	if vehiculo == mundo.coche_actual:
		var hoja: String = vehiculo.puerta_de(mundo.mi_asiento)
		_bajar_ya(vehiculo)
		if mundo.coche_actual != null:  # no había sitio para bajar
			ocupado = false
			return
		if hoja != "":
			vehiculo.mover_pieza(hoja, 1.0, 0.2)
			_sonar("puerta_abre", j.global_position, 0.8)
		if "_bal" in vehiculo:
			vehiculo._bal.y += 0.3  # el coche se alivia de tu peso
		# Sales agachado y te pones de pie
		_quieto(j)
		_mirar(j, j.global_position + (j.global_position - vehiculo.global_position))
		j.modelo.position.y = -0.4
		var tw := create_tween().set_trans(Tween.TRANS_SINE)
		tw.tween_property(j.modelo, "position:y", 0.0, 0.35)
		await tw.finished
		_soltar(j)
		await _esperar(0.15)
		if hoja != "" and is_instance_valid(vehiculo):
			vehiculo.mover_pieza(hoja, 0.0, 0.3)
			_sonar("puerta_cierra_%d" % (randi() % 2 + 1), vehiculo.global_position, 0.75)
	else:
		_bajar_ya(vehiculo)
		_quieto(j)
		# Bajas la pierna (un pasito hacia abajo) y le pones la pata a la bici
		j.modelo.position.y = 0.18
		var tw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(j.modelo, "position:y", 0.0, 0.22)
		await tw.finished
		_sonar("bici_pata", vehiculo.global_position, 0.6)
		_soltar(j)
	ocupado = false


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


func _mirar(j: CharacterBody3D, punto: Vector3) -> void:
	var d := punto - j.global_position
	if Vector2(d.x, d.z).length() < 0.05:
		return
	j.mirando = atan2(-d.x, -d.z)
	j.modelo.rotation.y = j.mirando


func _caminar(j: CharacterBody3D, destino: Vector3, segundos: float) -> void:
	_mirar(j, destino)
	var distancia := j.global_position.distance_to(destino)
	if distancia < 0.05:
		return
	if distancia > 3.5:  # muy lejos (o al otro lado): no se anima, aparece al lado
		j.global_position = destino
		return
	j.modo = "andar"
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(j, "global_position", destino, segundos * clampf(distancia / 1.2, 0.6, 2.0))
	await tw.finished
	j.modo = "parado"
