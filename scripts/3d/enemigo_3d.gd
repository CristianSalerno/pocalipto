extends CharacterBody3D
## INFECTADO: deambula, te persigue si te ve u oye, y te golpea si te alcanza.
##
## Cómo decide qué hacer (estados):
##   - "deambular": pasea despacio hacia puntos al azar cerca de donde apareció.
##   - "investigar": ha oído algo y va a ver qué era (le sale un "?" encima).
##   - "perseguir": te ha visto y va a por ti (le sale un "!" encima).
##   - "atacar": está pegado a ti y te golpea.
##   - "horda": de noche, va en grupo hacia tu refugio (la casa donde empezaste).
##   - "romper": golpea una puerta cerrada, una valla, un muro o una barricada que le corta el paso.
##     Solo lo hace si te persigue o va en horda (paseando no rompe nada).
##     En el barrio lo sabe por su camino; fuera del barrio, porque se choca con ello de frente.
## Te VE si estás delante de él, a la distancia de visión y sin paredes en medio.
## Te OYE según el ruido que hagas: correr se oye de lejos, andar menos y agachado casi nada.
## No sabe abrir puertas ni saltar vallas: las echa abajo a golpes.
##
## MONSTRUO RADIACTIVO (radiactivo = true): un infectado mutado por la radiación. Más grande,
## con bultos verdes que brillan, aguanta mucho más (260), pega más fuerte (22) y cada golpe te da
## radiación. Estar cerca de él también te la sube (el medidor Geiger chasquea). Va algo más lento.
## Viven en las zonas radiactivas y a veces salen con la lluvia ácida.

const VELOCIDAD_PASEO := 1.1  # metros por segundo
const VELOCIDAD_INVESTIGAR := 2.0
const VELOCIDAD_PERSEGUIR := 3.3  # más lento que tú andando rápido o corriendo
const VISION_DIA := 11.0  # metros
const VISION_NOCHE := 6.0  # de noche ve menos... salvo que lleves la linterna encendida cerca
const ANGULO_VISION := 120.0  # grados
const OIDO_POR_RUIDO := 5.0  # metros que oye por cada nivel de ruido (correr = 2 → 10 m)
const DISTANCIA_GOLPE := 1.05
const DANO_GOLPE := 12.0
const ESPERA_GOLPE := 1.3  # segundos entre golpes
const OLVIDA_TRAS := 6.0  # segundos sin verte antes de rendirse
const RADIO := 0.3
const DANO_OBRA := 10.0  # lo que quita cada golpe a una puerta o a lo que construyes
const ESPERA_GOLPE_OBRA := 1.2

var mundo: Node  # lo pone el mundo (para pedir rutas y saber la hora)
var radiactivo := false  # lo pone el mundo antes de añadirlo (ver arriba)
var velocidad_perseguir := VELOCIDAD_PERSEGUIR
var dano_golpe := DANO_GOLPE
var jugador: Node3D
var salud := 100.0
var estado := "deambular"
var origen := Vector3.ZERO  # donde apareció (pasea cerca)
var objetivo := Vector3.ZERO  # a dónde va ahora
var ruta := PackedVector3Array()
var espera_ruta := 0.0
var espera_golpe := 0.0
var tiempo_sin_ver := 0.0
var pausa := 0.0  # se queda quieto un rato al llegar a un sitio
var fase_paso := 0.0
var mirando := 0.0
var obstaculo: Node3D = null  # lo que está rompiendo
var estado_antes := ""  # lo que hacía antes de ponerse a romper

var modelo: Node3D
var cadera: Node3D
var tronco: Node3D
var cabeza: Node3D
var muslos := []
var rodillas := []
var hombros := []
var codos := []
var aviso: Label3D  # "!" o "?" encima de la cabeza
var forma: CollisionShape3D


func _ready() -> void:
	add_to_group("enemigos")
	collision_mask = 1 | 16  # paredes y cristales (los alféizares rotos los trepa)
	origen = global_position
	objetivo = origen
	mirando = randf() * TAU
	if radiactivo:
		add_to_group("radiactivos")
		salud = 260.0
		velocidad_perseguir = 2.9
		dano_golpe = 22.0
	fase_paso = randf() * TAU
	forma = CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = RADIO
	capsula.height = 1.7
	forma.shape = capsula
	forma.position.y = 0.85
	add_child(forma)
	_construir()


func _physics_process(delta: float) -> void:
	if jugador == null or mundo == null:
		return
	espera_golpe = max(0.0, espera_golpe - delta)
	espera_ruta -= delta
	var ve := _ve_al_jugador()
	var distancia := _plano(global_position).distance_to(_plano(jugador.global_position))

	# --- Rompiendo algo: sigue hasta romperlo (salvo que te tenga al alcance)
	if estado == "romper":
		var roto: bool = not is_instance_valid(obstaculo) or obstaculo.get("roto") == true or obstaculo.get("rota") == true \
				or (obstaculo.get("abierta") == true)
		if ve and distancia < DISTANCIA_GOLPE and not mundo.supervivencia.esta_muerto:
			estado = "atacar"
		elif roto:
			estado = estado_antes
			obstaculo = null
			_ir_a(jugador.global_position if estado == "perseguir" else objetivo, true)
		else:
			_mirar_hacia(obstaculo.global_position - global_position, delta, 8.0)
			if espera_golpe <= 0.0:
				_golpear_obstaculo()
			_moverse(0.0, delta)
			_animar(delta)
			_actualizar_aviso()
			return

	# --- Decidir el estado
	if ve and not mundo.supervivencia.esta_muerto:
		if estado != "perseguir" and estado != "atacar":
			estado = "perseguir"
			_ir_a(jugador.global_position, true)
		estado = "atacar" if distancia < DISTANCIA_GOLPE else "perseguir"
		tiempo_sin_ver = 0.0
	elif estado == "perseguir" or estado == "atacar":
		tiempo_sin_ver += delta
		estado = "perseguir"
		if tiempo_sin_ver > OLVIDA_TRAS:
			estado = "investigar"  # va al último sitio donde te vio
	else:
		_escuchar()

	# --- Actuar
	var velocidad := 0.0
	match estado:
		"deambular":
			velocidad = VELOCIDAD_PASEO
			if _llego():
				pausa -= delta
				velocidad = 0.0
				if pausa <= 0.0:
					pausa = randf_range(1.5, 4.0)
					var al_azar := origen + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))
					_ir_a(al_azar, true)
		"investigar":
			velocidad = VELOCIDAD_INVESTIGAR
			if _llego():
				estado = "deambular"
				origen = global_position
				pausa = 2.5
		"horda":
			velocidad = VELOCIDAD_INVESTIGAR
			if espera_ruta <= 0.0 and ruta.is_empty() and _plano(global_position).distance_to(_plano(objetivo)) > 2.0:
				_ir_a(objetivo, true)  # vuelve a buscar camino (por si algo le cortó el paso)
			elif _llego():
				# Ya está en el refugio: se queda rondando la puerta
				estado = "deambular"
				origen = objetivo
		"perseguir":
			velocidad = velocidad_perseguir
			if espera_ruta <= 0.0 and tiempo_sin_ver < OLVIDA_TRAS:
				_ir_a(jugador.global_position if ve else objetivo, false)
		"atacar":
			velocidad = 0.0
			_mirar_hacia(jugador.global_position - global_position, delta, 10.0)
			if espera_golpe <= 0.0:
				_golpear()

	_buscar_obstaculo()
	_moverse(velocidad, delta)
	_buscar_obstaculo_fuera()
	_trepar(delta)
	_animar(delta)
	_actualizar_aviso()


# ---------------------------------------------------------------- sentidos

func _plano(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


## ¿Ve al jugador? (delante, cerca y sin nada en medio)
func _ve_al_jugador() -> bool:
	if absf(jugador.global_position.y - global_position.y) > 3.0:
		return false  # está en el búnker (o tú arriba y él abajo)
	var hacia := jugador.global_position - global_position
	var distancia := _plano(hacia).length()
	var dia: float = mundo.reloj.luz_del_dia()
	var alcance := lerpf(VISION_NOCHE, VISION_DIA, dia)
	# De noche la linterna te delata: se te ve más
	if dia < 0.5 and jugador.factor_luz > 0.5:
		alcance = maxf(alcance, 8.0)
	# De noche, en una habitación con la luz encendida, se te ve desde lejos (por las ventanas)
	if mundo.get("jugador_iluminado"):
		alcance = maxf(alcance, VISION_DIA * 0.85)
	if jugador.modo == "agachado":
		alcance *= 0.6
	if distancia > alcance:
		return false
	if distancia > 1.6:  # muy cerca te nota aunque esté de espaldas
		var delante := Vector3(-sin(mirando), 0, -cos(mirando))
		var angulo := rad_to_deg(delante.angle_to(Vector3(hacia.x, 0, hacia.z).normalized()))
		if angulo > ANGULO_VISION / 2.0:
			return false
	# ¿Hay una pared o una puerta cerrada en medio?
	var rayo := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.5, 0), jugador.global_position + Vector3(0, 1.2, 0))
	rayo.exclude = [get_rid(), jugador.get_rid()]
	rayo.collision_mask = 1  # a través del cristal de una ventana sí te ve
	return get_world_3d().direct_space_state.intersect_ray(rayo).is_empty()


## Si el jugador hace ruido cerca, va a ver qué ha sido.
## La horda: ir hacia el refugio del jugador.
func ir_al_refugio(refugio: Vector3) -> void:
	estado = "horda"
	_ir_a(refugio, true)


func _escuchar() -> void:
	var ruido: float = jugador.nivel_ruido()
	if absf(jugador.global_position.y - global_position.y) > 3.0:
		ruido *= 0.25  # bajo tierra casi no se te oye
	if ruido <= 0.0:
		return
	var distancia := _plano(global_position).distance_to(_plano(jugador.global_position))
	# Con lluvia oye menos (el ruido de la lluvia te tapa)
	var lluvia: float = mundo.clima.valor("lluvia") if mundo.get("clima") else 0.0
	if distancia < ruido * OIDO_POR_RUIDO * (1.0 - 0.35 * lluvia):
		if estado != "investigar" or espera_ruta <= 0.0:
			estado = "investigar"
			_ir_a(jugador.global_position, false)


# ---------------------------------------------------------------- moverse

func _ir_a(destino: Vector3, ya := false) -> void:
	objetivo = destino
	# Si te persigue o va en horda, su camino puede pasar rompiendo puertas y construcciones
	ruta = mundo.ruta(global_position, destino, estado in ["perseguir", "atacar", "horda"])
	espera_ruta = 0.5 if not ya else 1.0


func _llego() -> bool:
	if not ruta.is_empty():
		return false
	# Fuera del barrio no hay rejilla de caminos: va en línea recta hasta el objetivo
	var casilla := Vector2i(floori(global_position.x), floori(global_position.z))
	if not mundo.rejilla.is_in_boundsv(casilla):
		return _plano(global_position).distance_to(_plano(objetivo)) < 1.0
	return true


func _moverse(velocidad: float, delta: float) -> void:
	var direccion := Vector3.ZERO
	while not ruta.is_empty() and _plano(global_position).distance_to(_plano(ruta[0])) < 0.35:
		ruta.remove_at(0)
	if velocidad > 0.0:
		var siguiente := ruta[0] if not ruta.is_empty() else objetivo
		var hacia := siguiente - global_position
		hacia.y = 0
		if hacia.length() > 0.2:
			direccion = hacia.normalized()
	var deseada := direccion * velocidad
	velocity = velocity.move_toward(Vector3(deseada.x, 0, deseada.z), 12.0 * delta)
	move_and_slide()
	global_position.y = 0.0
	if direccion != Vector3.ZERO:
		_mirar_hacia(direccion, delta, 6.0)


## Al pasar por una ventana rota, el muñeco sube como si trepara por el alféizar.
func _trepar(delta: float) -> void:
	var casilla := Vector2i(floori(global_position.x), floori(global_position.z))
	var en_ventana: bool = mundo.ventanas.has(casilla)
	modelo.position.y = lerpf(modelo.position.y, 0.55 if en_ventana else 0.0, 1.0 - exp(-10.0 * delta))


func _mirar_hacia(direccion: Vector3, delta: float, rapidez: float) -> void:
	if Vector2(direccion.x, direccion.z).length() < 0.01:
		return
	mirando = lerp_angle(mirando, atan2(-direccion.x, -direccion.z), 1.0 - exp(-rapidez * delta))
	modelo.rotation.y = mirando


# ---------------------------------------------------------------- atacar y recibir daño

## Si lo siguiente de su camino es algo que hay que romper y ya está pegado, se pone a romperlo.
func _buscar_obstaculo() -> void:
	if ruta.is_empty() or not estado in ["perseguir", "horda"]:
		return
	var casilla := Vector2i(floori(ruta[0].x), floori(ruta[0].z))
	if not mundo.rejilla_romper.is_in_boundsv(casilla) or mundo.rejilla_romper.get_point_weight_scale(casilla) <= 1.0:
		return  # ahí no hay nada que romper (comprobación rápida)
	var cosa: Node3D = mundo.obstaculo_en(casilla)
	if cosa and _plano(global_position).distance_to(Vector2(casilla.x + 0.5, casilla.y + 0.5)) < 1.0:
		estado_antes = estado
		estado = "romper"
		obstaculo = cosa
		espera_golpe = maxf(espera_golpe, 0.4)


## Fuera del barrio no hay rejilla de caminos: el infectado va en línea recta hacia ti.
## Si al andar choca con algo que has construido (valla, muro, puerta cerrada...) y lo tiene
## delante, en vez de quedarse empujando se pone a romperlo.
func _buscar_obstaculo_fuera() -> void:
	if not ruta.is_empty() or not estado in ["perseguir", "horda"]:
		return  # dentro del barrio ya lo decide _buscar_obstaculo (con la rejilla)
	var hacia := objetivo - global_position
	hacia.y = 0.0
	if hacia.length() < 0.3:
		return
	hacia = hacia.normalized()
	for i in get_slide_collision_count():
		var cosa := get_slide_collision(i).get_collider() as Node3D
		if cosa == null or not cosa.is_in_group("construcciones") or cosa.is_queued_for_deletion():
			continue
		if cosa.get("roto") == true or not cosa.bloquea() or absf(cosa.global_position.y - global_position.y) > 1.0:
			continue
		# Solo si se choca de frente (si solo la roza de lado, sigue resbalando por ella)
		var normal := get_slide_collision(i).get_normal()
		normal.y = 0.0
		if normal.length() < 0.01 or hacia.dot(-normal.normalized()) < 0.7:
			continue
		# Si la toca por una punta y al lado hay un hueco (otra pieza rota, por ejemplo), cabe por ahí
		var eje := Vector3.RIGHT if cosa.a_lo_largo_x else Vector3.BACK
		var lado := (get_slide_collision(i).get_position() - cosa.global_position).dot(eje)
		if absf(lado) > 0.38:
			var paso := (Vector2i(1, 0) if cosa.a_lo_largo_x else Vector2i(0, 1)) * (1 if lado > 0.0 else -1)
			var vecina: Node3D = mundo.construccion_en(cosa.casilla + paso, cosa.nivel)
			if vecina == null or not vecina.bloquea():
				continue
		estado_antes = estado
		estado = "romper"
		obstaculo = cosa
		espera_golpe = maxf(espera_golpe, 0.4)
		return


func _golpear_obstaculo() -> void:
	espera_golpe = ESPERA_GOLPE_OBRA
	var t := create_tween().set_parallel(true)
	for h in hombros:
		t.tween_property(h, "rotation:x", 2.2, 0.15)
	t.chain().tween_interval(0.05)
	for h in hombros:
		t.chain().tween_property(h, "rotation:x", 1.0, 0.2)
	obstaculo.recibir_dano(DANO_OBRA)


func _golpear() -> void:
	espera_golpe = ESPERA_GOLPE
	# Animación de zarpazo: los brazos bajan de golpe
	var t := create_tween().set_parallel(true)
	for h in hombros:
		t.tween_property(h, "rotation:x", 0.2, 0.12)
	t.chain().tween_interval(0.05)
	for h in hombros:
		t.chain().tween_property(h, "rotation:x", 1.35, 0.3)
	mundo.jugador_herido(dano_golpe, global_position)
	if radiactivo and absf(global_position.y - jugador.global_position.y) < 3.0:
		mundo.supervivencia.sumar("radiacion", 8.0)


## Para el combate (tarea P2-06): resta salud y lo empuja un poco hacia atrás.
func recibir_golpe(dano: float, desde: Vector3) -> void:
	salud -= dano
	_parpadeo_rojo()
	var empuje := global_position - desde
	empuje.y = 0
	velocity += empuje.normalized() * 4.0
	if estado != "atacar":
		estado = "perseguir"
		tiempo_sin_ver = 0.0
	if salud <= 0.0:
		morir()


## Parpadea en rojo un momento al recibir un golpe.
func _parpadeo_rojo() -> void:
	var rojo := StandardMaterial3D.new()
	rojo.albedo_color = Color(1, 0.1, 0.05, 0.6)
	rojo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rojo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var piezas := modelo.find_children("*", "MeshInstance3D", true, false)
	for p in piezas:
		p.material_overlay = rojo
	await get_tree().create_timer(0.12).timeout
	for p in piezas:
		if is_instance_valid(p):
			p.material_overlay = null


func morir() -> void:
	set_physics_process(false)
	remove_from_group("enemigos")
	forma.set_deferred("disabled", true)
	aviso.visible = false
	var t := create_tween()
	t.tween_property(modelo, "rotation:x", PI / 2.0, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(modelo, "position:y", 0.2, 0.6)
	t.tween_interval(20.0)
	t.tween_callback(queue_free)


# ---------------------------------------------------------------- aspecto

func _actualizar_aviso() -> void:
	match estado:
		"horda", "romper":
			aviso.visible = false
		"perseguir", "atacar":
			aviso.text = "!"
			aviso.modulate = Color(1, 0.25, 0.2)
			aviso.visible = true
		"investigar":
			aviso.text = "?"
			aviso.modulate = Color(1, 0.85, 0.3)
			aviso.visible = true
		_:
			aviso.visible = false


func _animar(delta: float) -> void:
	var rapidez := _plano(velocity).length()
	fase_paso += rapidez * delta * 2.4
	var s := sin(fase_paso)
	var amplitud := clampf(rapidez / 2.0, 0.0, 1.2)
	var k := 1.0 - exp(-12.0 * delta)
	# Andar torpe: rodillas rígidas, una pierna arrastra, cuerpo que se balancea
	muslos[0].rotation.x = lerpf(muslos[0].rotation.x, s * 0.45 * amplitud, k)
	muslos[1].rotation.x = lerpf(muslos[1].rotation.x, -s * 0.3 * amplitud, k)
	rodillas[0].rotation.x = lerpf(rodillas[0].rotation.x, -amplitud * 0.3 * maxf(0.0, cos(fase_paso)), k)
	tronco.rotation.z = lerpf(tronco.rotation.z, s * 0.12 * amplitud + 0.06, k)
	tronco.rotation.x = lerpf(tronco.rotation.x, -0.25 if estado == "perseguir" else -0.12, k)
	cabeza.rotation.z = 0.35 + sin(Time.get_ticks_msec() / 700.0) * 0.08
	# Brazos estirados hacia delante cuando te busca; caídos cuando pasea
	if espera_golpe < ESPERA_GOLPE - 0.5:
		var alto_brazos := 1.35 if estado in ["perseguir", "atacar", "investigar", "horda", "romper"] else 0.25
		for i in hombros.size():
			hombros[i].rotation.x = lerpf(hombros[i].rotation.x, alto_brazos + sin(fase_paso + i) * 0.1, k)


func _material(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	return m


func _pieza(malla: Mesh, c: Color, pos: Vector3, padre: Node3D, escala := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malla
	mi.material_override = _material(c)
	mi.position = pos
	mi.scale = escala
	padre.add_child(mi)
	return mi


func _capsula(r: float, h: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	m.radial_segments = 12
	m.rings = 4
	return m


func _nodo(pos: Vector3, padre: Node3D) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	padre.add_child(n)
	return n


## El monstruo radiactivo: más grande y encorvado, con bultos verdes que brillan por todo el cuerpo,
## un brazo enorme, ojos verdes, una luz verde alrededor y motas que se le desprenden.
func _mutar(rnd: RandomNumberGenerator) -> void:
	modelo.scale = Vector3(1.32, 1.3, 1.32)
	tronco.rotation.x = 0.28  # encorvado
	var brillo := StandardMaterial3D.new()
	brillo.albedo_color = Color(0.45, 1.0, 0.25)
	brillo.emission_enabled = true
	brillo.emission = Color(0.4, 1.0, 0.2)
	brillo.emission_energy_multiplier = 2.2
	brillo.roughness = 0.2
	var sitios := [[tronco, Vector3(0.12, 0.45, 0.12)], [tronco, Vector3(-0.15, 0.3, 0.14)], [tronco, Vector3(0.05, 0.55, -0.12)],
		[tronco, Vector3(-0.1, 0.18, -0.15)], [cabeza, Vector3(0.09, 0.2, 0.04)], [cabeza, Vector3(-0.07, 0.08, 0.1)],
		[hombros[1], Vector3(0.04, -0.1, 0.03)], [codos[1], Vector3(-0.03, -0.12, 0.04)], [muslos[0], Vector3(0.05, -0.2, -0.06)]]
	for s in sitios:
		var bulto := MeshInstance3D.new()
		var esfera := SphereMesh.new()
		var r := rnd.randf_range(0.045, 0.085)
		esfera.radius = r
		esfera.height = r * 2.0
		esfera.radial_segments = 10
		esfera.rings = 6
		bulto.mesh = esfera
		bulto.material_override = brillo
		bulto.position = s[1]
		s[0].add_child(bulto)
	# Brazo derecho enorme (deformado)
	hombros[1].scale = Vector3(1.6, 1.15, 1.6)
	for ojo in cabeza.get_children():
		var mi := ojo as MeshInstance3D
		if mi and mi.material_override and mi.material_override.emission_enabled:
			mi.material_override.emission = Color(0.4, 1.0, 0.2)
			mi.material_override.emission_energy_multiplier = 3.0
	var luz := OmniLight3D.new()
	luz.position = Vector3(0, 1.3, 0)
	luz.omni_range = 4.5
	luz.light_energy = 1.3
	luz.light_color = Color(0.45, 1.0, 0.3)
	add_child(luz)
	var motas := CPUParticles3D.new()
	motas.amount = 16
	motas.lifetime = 1.6
	motas.position = Vector3(0, 1.2, 0)
	motas.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	motas.emission_sphere_radius = 0.4
	motas.direction = Vector3.UP
	motas.gravity = Vector3(0, 0.4, 0)
	motas.initial_velocity_min = 0.1
	motas.initial_velocity_max = 0.3
	var punto := SphereMesh.new()
	punto.radius = 0.025
	punto.height = 0.05
	punto.radial_segments = 6
	punto.rings = 3
	punto.material = brillo
	motas.mesh = punto
	add_child(motas)


func _construir() -> void:
	var rnd := RandomNumberGenerator.new()
	rnd.randomize()
	var piel := Color(0.55, 0.62, 0.5).darkened(rnd.randf_range(0.0, 0.15))  # piel verdosa
	if radiactivo:
		piel = Color(0.42, 0.55, 0.3)  # piel podrida, más verde
	var ropa: Color = [Color(0.35, 0.3, 0.45), Color(0.45, 0.35, 0.25), Color(0.5, 0.5, 0.48), Color(0.3, 0.38, 0.45)][rnd.randi() % 4]
	var pantalon: Color = [Color(0.2, 0.22, 0.28), Color(0.3, 0.27, 0.22)][rnd.randi() % 2]
	var sangre := Color(0.35, 0.05, 0.04)
	var pelo := Color(0.15, 0.13, 0.12).lightened(rnd.randf_range(0.0, 0.4))

	modelo = _nodo(Vector3.ZERO, self)
	modelo.rotation.y = mirando
	cadera = _nodo(Vector3(0, 0.93, 0), modelo)
	for lado in [-1, 1]:
		var muslo := _nodo(Vector3(lado * 0.1, 0, 0), cadera)
		_pieza(_capsula(0.08, 0.5), pantalon, Vector3(0, -0.22, 0), muslo)
		var rodilla := _nodo(Vector3(0, -0.45, 0), muslo)
		_pieza(_capsula(0.068, 0.46), pantalon if lado < 0 else piel, Vector3(0, -0.21, 0), rodilla)  # una pernera rota
		_pieza(_capsula(0.07, 0.22), Color(0.15, 0.13, 0.12), Vector3(0, -0.44, -0.04), rodilla, Vector3(1, 0.6, 1.3))
		muslos.append(muslo)
		rodillas.append(rodilla)
	tronco = _nodo(Vector3(0, 0.02, 0), cadera)
	_pieza(_capsula(0.19, 0.6), ropa, Vector3(0, 0.3, 0), tronco, Vector3(1.1, 1, 0.8))
	# Manchas de sangre y desgarrones en la ropa
	for i in 3:
		_pieza(SphereMesh.new(), sangre, Vector3(rnd.randf_range(-0.12, 0.12), rnd.randf_range(0.15, 0.45), -0.15), tronco, Vector3(0.12, 0.1, 0.04))
	cabeza = _nodo(Vector3(0, 0.65, 0), tronco)
	_pieza(SphereMesh.new(), piel, Vector3(0, 0.1, 0), cabeza, Vector3(0.22, 0.26, 0.23))
	_pieza(SphereMesh.new(), pelo, Vector3(0, 0.17, 0.02), cabeza, Vector3(0.235, 0.16, 0.235))
	for lado in [-1, 1]:  # ojos blancos sin pupila
		var ojo := _pieza(SphereMesh.new(), Color(0.95, 0.95, 0.85), Vector3(lado * 0.045, 0.12, -0.1), cabeza, Vector3(0.035, 0.03, 0.03))
		ojo.material_override.emission_enabled = true
		ojo.material_override.emission = Color(0.6, 0.65, 0.5)
		ojo.material_override.emission_energy_multiplier = 0.6
	_pieza(SphereMesh.new(), sangre, Vector3(0, 0.03, -0.1), cabeza, Vector3(0.08, 0.04, 0.03))  # boca
	for lado in [-1, 1]:
		var hombro := _nodo(Vector3(lado * 0.24, 0.5, 0), tronco)
		_pieza(_capsula(0.058, 0.34), ropa, Vector3(0, -0.15, 0), hombro)
		var codo := _nodo(Vector3(0, -0.29, 0), hombro)
		_pieza(_capsula(0.05, 0.3), piel, Vector3(0, -0.13, 0), codo)
		_pieza(SphereMesh.new(), piel.darkened(0.1), Vector3(0, -0.3, 0), codo, Vector3(0.09, 0.11, 0.07))
		hombro.rotation.x = 0.25
		codo.rotation.x = 0.3
		hombros.append(hombro)
		codos.append(codo)

	if radiactivo:
		_mutar(rnd)

	aviso = Label3D.new()
	aviso.text = "!"
	aviso.font_size = 96
	aviso.outline_size = 18
	aviso.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	aviso.no_depth_test = true
	aviso.position = Vector3(0, 3.0 if radiactivo else 2.5, 0)
	aviso.visible = false
	add_child(aviso)
