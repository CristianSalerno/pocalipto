extends CharacterBody3D
## SUPERVIVIENTE: una persona viva (no infectada) que anda por el mapa buscando comida.
##
## Qué hace (estados):
##   - "pasear": va andando a un sitio al azar de fuera, no muy lejos de donde empezó.
##   - "rebuscar": al llegar se queda un rato buscando comida (agachándose a mirar).
##   - "huir": si ve un infectado cerca, sale corriendo en dirección contraria.
##   - "mirar": si te acercas, se para y te mira (con E puedes hablarle).
##   - "esconderse": de noche busca un sitio y se queda quieto, sin hacer ruido.
##   - "hablando": estás hablando con él (E); se queda quieto mirándote (PS-02).
## Si se fía de ti, puede venirse contigo (PS-03, "¿Quieres venir conmigo?"). Entonces es un ALIADO:
##   - "seguir"/"acercarse": va detrás de ti. Si se queda muy atrás o atascado, aparece a tu lado.
##   - "pelear": ataca a los infectados que se te acercan (o que se acercan al sitio que vigila).
##   - "vigilar": se queda en un sitio (tu base) y lo defiende. Si tú estás lejos, te avisa.
##   - "esperar": vas en coche, en bici o en el búnker; te espera donde está.
##   Los infectados que tiene pegados le hacen daño; si está muy herido se aparta, y puede morir.
## La conversación está en scripts/3d/conversacion.gd y sus textos en datos/supervivientes.gd.
## Si no es tu aliado, no ataca a nadie y los infectados no van a por él.
## Usa el mismo modelo que el protagonista, con otra ropa y otra cara.

const VELOCIDAD_PASEO := 1.3
const VELOCIDAD_HUIDA := 4.2
const DISTANCIA_PELIGRO := 7.0  # si un infectado está más cerca, huye
const DISTANCIA_MIRAR := 3.0  # si te acercas más, se para a mirarte
const RADIO_PASEO := 14  # casillas alrededor de donde apareció
const MODELO := "res://assets/personaje/personaje.glb"
## ALIADOS (PS-03). Cambia estos números para hacerlos más fuertes o más débiles.
const CONFIANZA_ALIARSE := 40  # cuánto tiene que fiarse de ti para venir contigo (40 = "Amistoso")
const MAX_ALIADOS := 2  # cuántas personas pueden ir contigo a la vez
const VELOCIDAD_ANDAR_ALIADO := 3.8
const VELOCIDAD_CORRER_ALIADO := 6.6
const DISTANCIA_SEGUIR := 2.6  # se queda a esta distancia de ti
const DISTANCIA_TELETRANSPORTE := 40.0  # si se queda más lejos, aparece a tu lado
const RADIO_AYUDA := 10.0  # ataca a los infectados que estén a esta distancia de ti
const RADIO_VIGILAR := 14.0  # ...o a esta distancia del sitio que vigila
const DANO_ALIADO := 20.0  # un infectado tiene 100 de salud: 5 golpes
const ESPERA_GOLPE_ALIADO := 0.9  # segundos entre golpes
const ALCANCE_GOLPE := 1.6
const DANO_MORDISCO := 7.0  # lo que le quita cada golpe de un infectado pegado a él
const SALUD_HUIR := 25.0  # con menos salud, se aparta de los infectados
const RECUPERA_POR_SEGUNDO := 1.5  # se cura solo si no hay infectados cerca

var mundo: Node
var jugador: Node3D
var nombre := "Superviviente"
var ropa := Color(0.5, 0.3, 0.3)
var pantalon := Color(0.3, 0.3, 0.35)
var sin_gafas := true
var frases: Array = []
# Conversación (PS-02): los datos se leen de datos/supervivientes.gd según el nombre
var caracter := "amable"  # "amable", "desconfiado" u "hostil"
var presentacion := "..."
var pide := "a"  # letra del objeto que necesita (ver datos/objetos.gd)
var pide_frase := "Me vendría bien un poco de agua."
var gracias := "Gracias."
var regalo := {}  # lo que te da si le ayudas: {"tipo": letra, "cuantos": n}
var confianza := 0  # de -100 a 100: cuánto se fía de ti
var ayudado := false
var enfadado := false  # le has amenazado: ya no quiere hablar contigo
var conversacion  # scripts/3d/conversacion.gd
# Aliado (PS-03)
var aliado := false
var orden := "seguir"  # "seguir" o "vigilar"
var punto_guardia := Vector3.ZERO
var salud := 100.0
var muerto := false
var enemigo_objetivo: Node3D = null
var espera_golpe := 0.0
var espera_mordisco := 0.0
var espera_aviso := 0.0
var atascado := 0.0

var estado := "pasear"
var origen := Vector3.ZERO
var objetivo := Vector3.ZERO
var ruta := PackedVector3Array()
var pausa := 0.0
var mirando := 0.0
var espera_ruta := 0.0
var frase_siguiente := 0
var modelo: Node3D
var animacion: AnimationPlayer
var etiqueta: Label3D


func _ready() -> void:
	add_to_group("supervivientes")
	add_to_group("interactuables")
	collision_layer = 0  # no estorba a nadie (ni tapa la vista a los infectados)
	collision_mask = 1 | 16
	origen = global_position
	objetivo = origen
	_leer_datos()
	mirando = randf() * TAU
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.3
	capsula.height = 1.7
	forma.shape = capsula
	forma.position.y = 0.85
	add_child(forma)
	_crear_modelo()
	etiqueta = Label3D.new()
	etiqueta.text = nombre
	etiqueta.position.y = 2.15
	etiqueta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	etiqueta.font_size = 40
	etiqueta.outline_size = 10
	etiqueta.pixel_size = 0.004
	etiqueta.modulate = Color(0.85, 1.0, 0.8)
	etiqueta.no_depth_test = true
	etiqueta.visible = false
	add_child(etiqueta)


func _crear_modelo() -> void:
	modelo = Node3D.new()
	add_child(modelo)
	if not ResourceLoader.exists(MODELO):
		return
	var pj: Node3D = load(MODELO).instantiate()
	pj.rotation.y = PI  # el modelo mira hacia +Z y el juego hacia -Z
	modelo.add_child(pj)
	# Otra ropa: cada superviviente tiene sus propios materiales (si no, cambiaría también los tuyos)
	var cosas_del_protagonista := ["Dibujo", "Montura", "Montura_001", "Puente", "Patilla", "Patilla_001", "Lateral", "Lateral_001", "Esfera"]
	for n in pj.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		mi.layers = 2
		mi.extra_cull_margin = 1.0
		if str(mi.name) in cosas_del_protagonista and (sin_gafas or str(mi.name) == "Dibujo"):
			mi.visible = false
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if m == null:
				continue
			if m.resource_name in ["Piel", "Camiseta", "Pantalon", "PantalonLiso", "Cristal"]:
				m = m.duplicate()
				if m.resource_name in ["Piel", "Camiseta", "Pantalon"]:
					m.vertex_color_use_as_albedo = true
					m.vertex_color_is_srgb = false
				if m.resource_name == "Camiseta":
					m.albedo_color = ropa
				elif m.resource_name in ["Pantalon", "PantalonLiso"]:
					m.albedo_color = pantalon
				elif m.resource_name == "Cristal":
					m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					m.albedo_color.a = 0.15
				mi.set_surface_override_material(i, m)
	var reproductores := pj.find_children("*", "AnimationPlayer", true, false)
	if not reproductores.is_empty():
		animacion = reproductores[0]
		for nombre_anim in ["Andar", "Correr", "Quieto"]:
			if animacion.has_animation(nombre_anim):
				animacion.get_animation(nombre_anim).loop_mode = Animation.LOOP_LINEAR
		animacion.play("Quieto")


## Busca sus textos de conversación en datos/supervivientes.gd (por su nombre).
func _leer_datos() -> void:
	var datos = load("res://datos/supervivientes.gd")
	for p in datos.LISTA:
		if p["nombre"] != nombre:
			continue
		caracter = p.get("caracter", caracter)
		presentacion = p.get("presentacion", presentacion)
		pide = p.get("pide", pide)
		pide_frase = p.get("pide_frase", pide_frase)
		gracias = p.get("gracias", gracias)
		regalo = p.get("regalo", regalo)
	confianza = load("res://scripts/3d/conversacion.gd").CONFIANZA_INICIAL.get(caracter, 0)
	conversacion = load("res://scripts/3d/conversacion.gd").new(self, mundo)


func texto_accion() -> String:
	return "hablar con " + nombre + (" (va contigo)" if aliado else "")


## Hablar (E): abre la ventana de conversación con opciones (PS-02).
func usar(principal) -> void:
	if enfadado:
		var frase := "Aléjate de mí." if caracter != "hostil" else "No tengo nada que hablar contigo."
		decir(frase, 2.5)
		if caracter != "hostil":
			huir_de_ti()
		return
	if estado == "huir":
		return
	estado = "hablando"
	ruta.clear()
	var ventana: CanvasLayer = load("res://scripts/ventana_dialogo.gd").new()
	principal.add_child(ventana)
	ventana.abrir(principal, self)


## Dice una frase suelta (sale abajo, como los mensajes del juego).
func decir(frase: String, segundos := 3.0) -> void:
	if mundo:
		mundo.mostrar_mensaje(nombre.to_upper() + ": «" + frase + "»", segundos)


## Se acaba la conversación: vuelve a lo suyo (se queda un momento mirándote).
func terminar_charla() -> void:
	if estado == "hablando":
		estado = "mirar"
		pausa = 1.5


## Sale corriendo lejos de ti (si le has amenazado).
func huir_de_ti() -> void:
	estado = "huir"
	var lejos := global_position + (global_position - jugador.global_position).normalized() * 12.0
	_ir_a(_sitio_libre_cerca(lejos, 3))
	espera_ruta = 4.0


func _physics_process(delta: float) -> void:
	if mundo == null or muerto:
		return
	if aliado:
		_pensar_aliado(delta)
		return
	espera_ruta -= delta
	var cerca_jugador := global_position.distance_to(jugador.global_position)
	etiqueta.visible = cerca_jugador < 7.0
	var infectado := _infectado_cerca()

	if infectado:
		if estado != "huir" or espera_ruta <= 0.0:
			estado = "huir"
			var lejos := global_position + (global_position - infectado.global_position).normalized() * 9.0
			_ir_a(_sitio_libre_cerca(lejos, 3))
	elif estado == "hablando":
		pass  # quieto mientras habláis (la ventana se cierra sola si te alejas)
	elif estado == "huir" and espera_ruta <= 0.0:
		estado = "rebuscar"
		pausa = 2.0
	elif cerca_jugador < DISTANCIA_MIRAR and not jugador.get("vehiculo"):
		if estado != "mirar":
			estado = "mirar"
			pausa = 2.5
	elif mundo.reloj.fase() == "Noche" and estado != "esconderse":
		estado = "esconderse"
		_ir_a(_sitio_libre_cerca(origen, 2))

	var velocidad := 0.0
	match estado:
		"pasear":
			velocidad = VELOCIDAD_PASEO
			if ruta.is_empty():
				estado = "rebuscar"
				pausa = randf_range(3.0, 7.0)
		"rebuscar":
			pausa -= delta
			if pausa <= 0.0:
				estado = "pasear"
				_ir_a(_sitio_libre_cerca(origen, RADIO_PASEO))
		"huir":
			velocidad = VELOCIDAD_HUIDA
		"mirar":
			pausa -= delta
			var hacia := jugador.global_position - global_position
			_mirar_hacia(hacia, delta, 5.0)
			if pausa <= 0.0 and cerca_jugador >= DISTANCIA_MIRAR:
				estado = "rebuscar"
				pausa = 1.0
		"hablando":
			_mirar_hacia(jugador.global_position - global_position, delta, 5.0)
		"esconderse":
			velocidad = VELOCIDAD_PASEO if not ruta.is_empty() else 0.0
			if mundo.reloj.fase() != "Noche":
				estado = "rebuscar"
				pausa = 1.0
	_moverse(velocidad, delta)
	_animar(velocidad)


func _infectado_cerca() -> Node3D:
	var mejor: Node3D = null
	var dist := DISTANCIA_PELIGRO
	for e in get_tree().get_nodes_in_group("enemigos"):
		var d := global_position.distance_to(e.global_position)
		if d < dist:
			dist = d
			mejor = e
	return mejor


func _ir_a(destino: Vector3) -> void:
	objetivo = destino
	ruta = mundo.ruta(global_position, destino, false)
	if ruta.is_empty() and (aliado or not _en_el_barrio(global_position)):
		ruta = PackedVector3Array([destino])  # en el campo: en línea recta
	espera_ruta = 1.0


## Un sitio de fuera por donde se puede andar, a "radio" casillas como mucho de "centro".
func _sitio_libre_cerca(centro: Vector3, radio: int) -> Vector3:
	if not _en_el_barrio(centro):
		# En el campo: cualquier sitio que no sea agua
		for intento in 10:
			var p := centro + Vector3(randf_range(-radio, radio), 0, randf_range(-radio, radio))
			if mundo.mundo_grande == null or mundo.mundo_grande.bioma(p.x, p.z) != "lago":
				return p
		return global_position
	for intento in 20:
		var x := floori(centro.x) + randi_range(-radio, radio)
		var y := floori(centro.z) + randi_range(-radio, radio)
		if mundo.casilla_de_fuera_libre(Vector2i(x, y)):
			return Vector3(x + 0.5, 0, y + 0.5)
	return global_position


func _moverse(velocidad: float, delta: float) -> void:
	while not ruta.is_empty() and Vector2(global_position.x, global_position.z).distance_to(Vector2(ruta[0].x, ruta[0].z)) < 0.35:
		ruta.remove_at(0)
	var direccion := Vector3.ZERO
	if velocidad > 0.0 and not ruta.is_empty():
		var hacia := ruta[0] - global_position
		hacia.y = 0
		if hacia.length() > 0.05:
			direccion = hacia.normalized()
	var deseada := direccion * velocidad
	velocity = velocity.move_toward(Vector3(deseada.x, 0, deseada.z), 10.0 * delta)
	move_and_slide()
	global_position.y = 0.0
	if direccion != Vector3.ZERO:
		_mirar_hacia(direccion, delta, 7.0)


func _mirar_hacia(direccion: Vector3, delta: float, rapidez: float) -> void:
	if Vector2(direccion.x, direccion.z).length() < 0.01:
		return
	mirando = lerp_angle(mirando, atan2(-direccion.x, -direccion.z), 1.0 - exp(-rapidez * delta))
	modelo.rotation.y = mirando


func _animar(velocidad: float) -> void:
	if animacion == null:
		return
	var real := Vector2(velocity.x, velocity.z).length()
	var quiero := "Quieto"
	if real > 2.5:
		quiero = "Correr"
	elif real > 0.3:
		quiero = "Andar"
	if animacion.current_animation != quiero:
		animacion.play(quiero, 0.25)
	animacion.speed_scale = clampf(real / (3.6 if quiero == "Correr" else 1.3), 0.6, 1.6) if quiero != "Quieto" else 1.0



func _en_el_barrio(p: Vector3) -> bool:
	return mundo.rejilla.is_in_boundsv(Vector2i(floori(p.x), floori(p.z)))


# ---------------------------------------------------------------- aliado (PS-03)

## Ahora va contigo: te sigue, te ayuda a pelear y, si se lo pides, vigila un sitio.
func hacerse_aliado() -> void:
	aliado = true
	orden = "seguir"
	estado = "seguir"
	ruta.clear()
	etiqueta.text = nombre + " · contigo"
	etiqueta.modulate = Color(0.6, 0.85, 1.0)
	# En el campo, el mundo borra a la gente de las parcelas que quedan lejos: a un aliado no
	if mundo.get("mundo_grande") != null:
		for c in mundo.mundo_grande.gente:
			(mundo.mundo_grande.gente[c] as Array).erase(self)


## Deja de ir contigo y vuelve a buscarse la vida por aquí cerca.
func dejar_de_ser_aliado() -> void:
	aliado = false
	estado = "rebuscar"
	pausa = 2.0
	origen = global_position
	ruta.clear()
	etiqueta.text = nombre
	etiqueta.modulate = Color(0.85, 1.0, 0.8)


func seguirte() -> void:
	orden = "seguir"
	estado = "seguir"
	ruta.clear()


## Se queda vigilando el sitio donde está ahora (por ejemplo, tu base).
func vigilar_aqui() -> void:
	orden = "vigilar"
	punto_guardia = Vector3(global_position.x, 0, global_position.z)
	estado = "vigilar"
	pausa = 2.0
	ruta.clear()


func _pensar_aliado(delta: float) -> void:
	espera_ruta -= delta
	espera_golpe -= delta
	espera_aviso -= delta
	var dist_jugador := _plano(global_position).distance_to(_plano(jugador.global_position))
	etiqueta.visible = dist_jugador < 25.0
	_recibir_mordiscos(delta)
	if muerto:
		return
	var peligro := _infectado_cerca()
	if salud < 100.0 and peligro == null:
		salud = minf(100.0, salud + RECUPERA_POR_SEGUNDO * delta)
	var velocidad := 0.0
	if estado == "hablando":
		ruta.clear()
		_mirar_hacia(jugador.global_position - global_position, delta, 5.0)
	elif salud < SALUD_HUIR and peligro:
		# Muy herido: se aparta de los infectados hasta recuperarse un poco
		if estado != "huir" or espera_ruta <= 0.0:
			estado = "huir"
			var lejos := global_position + (global_position - peligro.global_position).normalized() * 8.0
			_ir_a(_sitio_libre_cerca(lejos, 2))
			espera_ruta = 1.5
		velocidad = VELOCIDAD_CORRER_ALIADO
	else:
		var centro := punto_guardia if orden == "vigilar" else jugador.global_position
		var radio := RADIO_VIGILAR if orden == "vigilar" else RADIO_AYUDA
		var enemigo := _enemigo_a_por_el(centro, radio)
		if enemigo:
			velocidad = _pelear(enemigo, delta)
		elif orden == "vigilar":
			velocidad = _vigilar(delta)
		else:
			velocidad = _seguir(dist_jugador, delta)
	_moverse(velocidad, delta)
	_animar(velocidad)


## El infectado al que va a atacar: el más cercano a ti (o al sitio que vigila), si está a tiro.
func _enemigo_a_por_el(centro: Vector3, radio: float) -> Node3D:
	if is_instance_valid(enemigo_objetivo) and enemigo_objetivo.is_in_group("enemigos") \
			and _plano(enemigo_objetivo.global_position).distance_to(_plano(centro)) < radio + 4.0:
		return enemigo_objetivo
	enemigo_objetivo = null
	var mejor := radio
	for e in get_tree().get_nodes_in_group("enemigos"):
		if absf(e.global_position.y - global_position.y) > 3.0:
			continue  # está en el búnker (o él está arriba)
		var d := _plano(e.global_position).distance_to(_plano(centro))
		if d < mejor and _plano(e.global_position).distance_to(_plano(global_position)) < radio + 8.0:
			mejor = d
			enemigo_objetivo = e
	return enemigo_objetivo


func _pelear(enemigo: Node3D, delta: float) -> float:
	if estado != "pelear":
		estado = "pelear"
		# Si vigila y tú estás lejos, te avisa
		if orden == "vigilar" and espera_aviso <= 0.0 and global_position.distance_to(jugador.global_position) > 15.0:
			decir("¡Vienen infectados! ¡Los estoy conteniendo!", 3.5)
			espera_aviso = 40.0
	var d := _plano(global_position).distance_to(_plano(enemigo.global_position))
	if d > ALCANCE_GOLPE:
		if d < 4.0:
			ruta = PackedVector3Array([enemigo.global_position])  # ya está al lado: va derecho
		elif espera_ruta <= 0.0 or ruta.is_empty():
			_ir_a(enemigo.global_position)
			espera_ruta = 0.5
		return VELOCIDAD_CORRER_ALIADO if d > 4.0 else VELOCIDAD_ANDAR_ALIADO
	ruta.clear()
	_mirar_hacia(enemigo.global_position - global_position, delta, 12.0)
	if espera_golpe <= 0.0:
		espera_golpe = ESPERA_GOLPE_ALIADO
		_animar_golpe()
		enemigo.recibir_golpe(DANO_ALIADO, global_position)
	return 0.0


func _seguir(dist: float, delta: float) -> float:
	# Si vas en coche o en bici, o estás en el búnker, te espera donde está
	if mundo.get("coche_actual") or mundo.get("bici_actual") or absf(jugador.global_position.y - global_position.y) > 3.0:
		estado = "esperar"
		ruta.clear()
		return 0.0
	if dist > DISTANCIA_TELETRANSPORTE or (atascado > 4.0 and dist > 6.0):
		_ponerse_junto_a_ti()
		return 0.0
	if estado != "acercarse" and dist > DISTANCIA_SEGUIR + 1.0:
		estado = "acercarse"
	if estado == "acercarse":
		if dist <= DISTANCIA_SEGUIR:
			estado = "seguir"
			ruta.clear()
			atascado = 0.0
			return 0.0
		if Vector2(velocity.x, velocity.z).length() < 0.4:
			atascado += delta
		else:
			atascado = 0.0
		if espera_ruta <= 0.0 or ruta.is_empty():
			_ir_a(jugador.global_position)
			espera_ruta = 0.6
		return VELOCIDAD_CORRER_ALIADO if dist > 7.0 else VELOCIDAD_ANDAR_ALIADO
	estado = "seguir"
	_mirar_hacia(jugador.global_position - global_position, delta, 3.0)
	return 0.0


func _vigilar(delta: float) -> float:
	var d := _plano(global_position).distance_to(_plano(punto_guardia))
	if d > 5.0:
		if estado != "volver" or espera_ruta <= 0.0 or ruta.is_empty():
			estado = "volver"
			_ir_a(punto_guardia)
			espera_ruta = 1.5
		return VELOCIDAD_ANDAR_ALIADO
	if estado == "vigilar_paseo":
		if ruta.is_empty():
			estado = "vigilar"
			pausa = randf_range(3.0, 7.0)
		return VELOCIDAD_PASEO
	if estado != "vigilar":
		estado = "vigilar"
		pausa = randf_range(2.0, 5.0)
	pausa -= delta
	if pausa <= 0.0:
		estado = "vigilar_paseo"
		_ir_a(punto_guardia + Vector3(randf_range(-3.0, 3.0), 0, randf_range(-3.0, 3.0)))
	return 0.0


## Se pone a tu lado de golpe (si se ha quedado muy atrás o atascado).
func _ponerse_junto_a_ti() -> void:
	var j := jugador.global_position
	var m: float = jugador.mirando
	var detras := Vector3(sin(m), 0, cos(m))
	for lado in [detras, detras.rotated(Vector3.UP, 1.2), detras.rotated(Vector3.UP, -1.2), -detras]:
		var p: Vector3 = j + lado * 1.6
		p.y = 0.0
		var casilla := Vector2i(floori(p.x), floori(p.z))
		if mundo.rejilla.is_in_boundsv(casilla) and mundo.rejilla.is_point_solid(casilla):
			continue
		global_position = p
		break
	ruta.clear()
	velocity = Vector3.ZERO
	atascado = 0.0
	estado = "seguir"


## Los infectados que tiene pegados le hacen daño.
func _recibir_mordiscos(delta: float) -> void:
	espera_mordisco -= delta
	if espera_mordisco > 0.0:
		return
	var cuantos := 0
	for e in get_tree().get_nodes_in_group("enemigos"):
		if absf(e.global_position.y - global_position.y) < 3.0 and _plano(e.global_position).distance_to(_plano(global_position)) < 1.3:
			cuantos += 1
	if cuantos == 0:
		return
	espera_mordisco = 1.1
	salud -= DANO_MORDISCO * cuantos
	_parpadeo_rojo()
	if salud <= 0.0:
		_morir()


func _morir() -> void:
	muerto = true
	aliado = false
	set_physics_process(false)
	remove_from_group("supervivientes")
	remove_from_group("interactuables")
	etiqueta.visible = false
	if animacion:
		animacion.play("Quieto", 0.2)
	if mundo:
		mundo.mostrar_mensaje("%s ha muerto." % nombre, 4.0)
	var t := create_tween()
	t.tween_property(modelo, "rotation:x", -PI / 2.0, 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(modelo, "position:y", 0.25, 0.7)
	t.tween_interval(30.0)
	t.tween_callback(queue_free)


## Un empujón hacia delante (el golpe).
func _animar_golpe() -> void:
	var delante := Vector3(-sin(mirando), 0, -cos(mirando)) * 0.3
	var t := create_tween()
	t.tween_property(modelo, "position", delante, 0.1)
	t.tween_property(modelo, "position", Vector3.ZERO, 0.25)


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


func _plano(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


## Para guardar la partida.
func datos_aliado() -> Dictionary:
	return {"nombre": nombre, "pos": global_position, "orden": orden, "guardia": punto_guardia,
		"salud": salud, "confianza": confianza, "ayudado": ayudado}


## Al cargar la partida: vuelve a poner a un aliado (lo busca por su nombre o lo crea).
static func poner_aliado(el_mundo: Node, d: Dictionary) -> void:
	var s = null
	for otro in el_mundo.get_tree().get_nodes_in_group("supervivientes"):
		if otro.nombre == d["nombre"]:
			s = otro
	if s == null:
		var persona := {}
		for p in load("res://datos/supervivientes.gd").LISTA:
			if p["nombre"] == d["nombre"]:
				persona = p
		if persona.is_empty():
			return
		s = CharacterBody3D.new()
		s.set_script(load("res://scripts/3d/superviviente_3d.gd"))
		s.position = d["pos"]
		s.mundo = el_mundo
		s.jugador = el_mundo.jugador
		s.nombre = persona["nombre"]
		s.ropa = persona["ropa"]
		s.pantalon = persona["pantalon"]
		s.sin_gafas = not persona["gafas"]
		s.frases = persona["frases"]
		el_mundo.add_child(s)
	s.global_position = d["pos"]
	s.confianza = d.get("confianza", 50)
	s.ayudado = d.get("ayudado", true)
	s.salud = d.get("salud", 100.0)
	s.hacerse_aliado()
	if d.get("orden", "seguir") == "vigilar":
		s.orden = "vigilar"
		s.punto_guardia = d["guardia"]
		s.estado = "volver"
