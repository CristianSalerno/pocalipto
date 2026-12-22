extends CharacterBody3D
## COCHE: con E te subes y te bajas; W/S aceleran y frenan, A/D giran.
## Hay 6 modelos (de los 80 a 2026, ver datos/coches.gd), cada uno con su velocidad,
## su ruido y su aguante. Los coches se ABOLLAN al chocar: la chapa se hunde donde das,
## los cristales se rajan y luego revientan, sale humo del motor y al final no arranca.
## Algunos coches abandonados están AVERIADOS (rueda pinchada, batería, motor): con R
## y algo de chatarra se arreglan. R también arregla la chapa de un coche golpeado.
## Si atropella a un infectado le hace daño según la velocidad. De noche enciende los faros.
## Se puede BLINDAR en el modo construcción (estilo Mad Max): nivel 1 tablas y chapas,
## nivel 2 ariete con pinchos delante.

const MARCHA_ATRAS_MAX := 5.0
const FRENADA := 16.0
const ROCE := 3.0  # lo que frena solo si no aceleras
const GIRO := 2.0  # lo rápido que gira el volante
const DANO_POR_VELOCIDAD := 9.0  # daño al atropellar = velocidad × esto

const Atrezo = preload("res://scripts/3d/atrezo.gd")
const Coches = preload("res://datos/coches.gd")
const EstiloLuces = preload("res://scripts/3d/estilo_luces.gd")
const EfectosFisica = preload("res://scripts/3d/efectos_fisica.gd")
const SuavizadoVisual = preload("res://scripts/3d/suavizado_visual.gd")

var modelo := "berlina"  # lo pone el mundo antes de añadirlo (ver datos/coches.gd)
var semilla := 1  # para el color y los detalles
var datos: Dictionary
var VELOCIDAD_MAX := 14.0
var ACELERACION := 7.0
var vida_max := 100.0
var salud := -1.0  # 0 = destrozado (no arranca); -1 = aún sin poner
var fraccion_inicial := 1.0  # con cuánta vida aparece (los abandonados, menos)
var averia := ""  # "" = funciona; si no, "rueda", "bateria" o "motor" (ver datos/coches.gd)
var celdas_bloqueadas: Array = []  # casillas que tapa estando aparcado (para los caminos)
var origen := Vector3.ZERO

var conducido := false  # alguien lo conduce
var velocidad := 0.0  # positiva hacia delante, negativa marcha atrás
var giro_volante := 0.0
var factor_luz := 0.0  # 1 de noche (faros encendidos)
var ruedas_delanteras: Array[Node3D] = []
var ruedas: Array[Node3D] = []
var faros: Array[SpotLight3D] = []
var luz_faros: StandardMaterial3D
var blindaje := 0  # 0 = normal, 1 = tablas y chapas, 2 = además ariete con pinchos
var piezas_blindaje: Node3D
var volante: Node3D  # gira con giro_volante (se ve en primera persona)
var aguja: Node3D  # aguja del velocímetro
var luz_relojes: StandardMaterial3D
var luz_cabina: OmniLight3D
var ojos := Vector3(-0.36, 1.27, 0.45)  # dónde van los ojos del conductor (lo calcula cada modelo)
var cuerpo: Node3D
var chapa: MeshInstance3D  # la carrocería (se abolla)
var techo: MeshInstance3D
var cristales: MeshInstance3D
var mat_cristal: StandardMaterial3D
var desde_dentro := false  # conduces en primera persona: los cristales casi transparentes para ver fuera
var humo: GPUParticles3D
var rueda_pinchada: Node3D = null
var _mallas_limpias := {}  # copia de la chapa sin golpes (para arreglarla)
var _espera_golpe := 0.0

# ---- Física nueva (ver Fisica.on("auto")): el coche tiene inercia de verdad
const MASA_BASE := 900.0  # kg; cada modelo suma según lo que aguanta (los grandes pesan más)
const AGARRE := 9.0  # lo rápido que las ruedas matan el deslizamiento de lado (1/s)
const AGARRE_DERRAPE := 1.3  # con freno de mano: el culo se va
const ACEL_LATERAL_MAX := 9.5  # m/s²: más allá, el coche "subvira" (no gira más aunque gires el volante)
const RESTITUCION := 0.15  # cuánto rebota contra una pared (0 = nada, 1 = pelota)
const MARCHAS := [0.0, 0.24, 0.46, 0.7, 1.05]  # límites de cada marcha (fracción de la velocidad máxima)
var vel := Vector3.ZERO  # velocidad real en el mundo (adelante + de lado)
var giro_vel := 0.0  # velocidad de giro (rad/s): el coche no gira de golpe
var angulo_ruedas := 0.0  # ángulo real de las ruedas de delante (rad)
var masa := 1300.0
var batalla := 2.6  # distancia entre ejes (m)
var deslizamiento := 0.0  # 0..1: cuánto patinan las ruedas (sonido, humo, marcas)
var rpm := 0.0  # 0..1 dentro de la marcha
var marcha := 1
var _cambio := 0.0  # segundos que quedan del cambio de marcha (el motor "corta")
var _resbala := 0.0  # 0..1: tras freno de mano o frenazo, las ruedas agarran menos un rato
var _presion_freno := 0.0
var _vlon_antes := 0.0
var _acel_lon := 0.0
var _cab := Vector2.ZERO  # cabeceo de la carrocería: (ángulo, velocidad)
var _bal := Vector2.ZERO  # balanceo de la carrocería: (ángulo, velocidad)
var _ladeo_averia := 0.0
var _ejes_traseros: Array[Node3D] = []
var _usaba_vieja := true
var _espera_chispa := 0.0
var _espera_polvo := 0.0
const CORTE_FUERA := 9000.0
const CORTE_DENTRO := 1500.0
const VUELTA_VOLANTE := 6.5      # cuánto gira el volante por cada grado de las ruedas
const GIRO_VOLANTE_MAX := 8.0    # rad/s
const CANAL := &"Vehiculo"       # canal de sonido con filtro: desde dentro se apagan los agudos
const HZ_CAPAS: Array[float] = [28.0, 70.0, 140.0]  # explosiones por segundo de cada grabación del motor
var _snd_motor: AudioStreamPlayer3D      # la capa grave (o la única, si es eléctrico)
var _capas_motor: Array[AudioStreamPlayer3D] = []
var _hz_motor := 28.0            # revoluciones que suenan (con inercia: nunca saltan)
var _gas_motor := 0.0            # acelerador que suena (suavizado)
var _tiempo_motor := 0.0
var _snd_ruedas: AudioStreamPlayer3D
var _snd_derrape: AudioStreamPlayer3D
var _snd_viento: AudioStreamPlayer3D
var _snd_roce: AudioStreamPlayer3D
## Lo pone subir_bajar.gd: el coche frena solo para que el conductor se baje.
var freno_forzado := false
var _rozando_ahora := false  # rozando una pared de lado en este paso (suena la chapa)
var _roce_madera := false  # lo que roza es un árbol

# --- Infectados trepados al coche (interruptor "infectados_trepan"; lo demás está en enemigo_3d.gd)
const TREPADOS_MAX := 2  # como mucho dos colgados a la vez
const ALCANCE_TREPAR := 1.6  # metros desde la chapa a los que un infectado llega a agarrarse
const VELOCIDAD_TREPAR_MAX := 7.0  # m/s: más rápido que esto no consiguen agarrarse
var trepados := {}  # hueco ("capo", "izq", "der" o "atras") → el infectado que lo ocupa
var vel_medida := Vector3.ZERO  # velocidad del coche en el mundo, en el último paso
var acel_local := Vector3.ZERO  # aceleración medida y suavizada, vista desde el coche (x = derecha, -z = adelante)
var tiron := Vector3.ZERO  # cambio brusco de velocidad en este paso (un choque); cero si no lo hubo
var _anclas := {}  # hueco → punto de la carrocería donde apoya el pecho


func _ready() -> void:
	SuavizadoVisual.poner(self)  # sin tirones en pantallas de 120 Hz
	add_to_group("interactuables")
	add_to_group("vehiculos")
	collision_mask |= 64  # la orilla del agua: los coches no se meten en fuentes ni lagos
	datos = Coches.MODELOS.get(modelo, Coches.MODELOS["berlina"])
	VELOCIDAD_MAX = datos["velocidad"]
	ACELERACION = datos["aceleracion"]
	vida_max = datos["vida"]
	if salud < 0.0:
		salud = vida_max * fraccion_inicial
	origen = global_position
	var forma := CollisionShape3D.new()
	var caja := BoxShape3D.new()
	var alto: float = _techo_y() - datos["suelo"] * 0.5
	caja.size = Vector3(datos["ancho"], alto, datos["largo"])  # el coche mira hacia -Z
	forma.shape = caja
	forma.position.y = datos["suelo"] * 0.5 + alto / 2.0
	add_child(forma)
	_construir()
	_preparar_fisica_nueva()
	_actualizar_estado()


func _techo_y() -> float:
	var m := 0.0
	for p in datos["cristales"]:
		m = maxf(m, p.y)
	return m


func texto_accion() -> String:
	var t := "get in the " + String(datos["nombre"]).to_lower()
	if averia != "":
		var av: Dictionary = Coches.AVERIAS[averia]
		t += "  ·  BROKEN: %s (R: fix with %s)" % [av["texto"], _texto_coste(av["coste"])]
	elif salud < vida_max - 1.0:
		t += "  ·  R: fix the bodywork (%s)" % _texto_coste(Coches.ARREGLO_CHAPA["coste"])
	return t


## Lo mismo, partido en pistas de teclas para el HUD nuevo (scripts/hud/pistas_teclas.gd).
func pistas_accion() -> Array:
	var subir := {"accion": "interactuar", "texto": "Get in", "detalle": String(datos["nombre"]).to_lower()}
	if averia != "":
		var av: Dictionary = Coches.AVERIAS[averia]
		subir["detalle"] = "broken: " + av["texto"]
		return [subir, {"accion": "reparar", "texto": "Fix", "detalle": _coste_en_ingles(av["coste"])}]
	if salud < vida_max - 1.0:
		return [subir, {"accion": "reparar", "texto": "Fix bodywork", "detalle": _coste_en_ingles(Coches.ARREGLO_CHAPA["coste"])}]
	return [subir]


func _coste_en_ingles(coste: Dictionary) -> String:
	var nombres := {"h": "scrap", "t": "rag", "c": "nails", "m": "wood"}
	var partes := []
	for k in coste:
		partes.append("%d %s" % [coste[k], nombres.get(k, k)])
	return ", ".join(partes)


func _texto_coste(coste: Dictionary) -> String:
	var nombres := {"h": "chatarra", "t": "trapo", "c": "clavos", "m": "madera"}
	var partes := []
	for k in coste:
		partes.append("%d %s" % [coste[k], nombres.get(k, k)])
	return ", ".join(partes)


func usar(principal) -> void:
	principal.subir_bajar.subir_al_coche(self)


## ¿Se puede conducir? (con la rueda pinchada sí, pero muy despacio)
func puede_arrancar() -> bool:
	return salud > 0.0 and averia in ["", "rueda"]


func _physics_process(delta: float) -> void:
	_espera_golpe -= delta
	_medir_movimiento(delta)
	if Fisica.on("auto"):
		_fisica_nueva(delta)
		return
	if not _usaba_vieja:
		_usaba_vieja = true
		velocidad = vel.dot(-global_transform.basis.z)
		motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
		cuerpo.rotation = Vector3(0, 0, _ladeo_averia)
		cuerpo.position.y = 0.0
	_fisica_vieja(delta)
	_sonidos(delta, 0.0)


## FÍSICA VIEJA (la de antes, para comparar con U): el coche va como sobre raíles.
func _fisica_vieja(delta: float) -> void:
	var acelerar := 0.0
	var girar := 0.0
	if conducido:
		acelerar = Input.get_axis("mover_abajo", "mover_arriba")
		girar = Input.get_axis("mover_derecha", "mover_izquierda")
		if not puede_arrancar():
			acelerar = 0.0
		if freno_forzado:
			acelerar = -signf(velocidad) if absf(velocidad) > 0.3 else 0.0
	var tope := VELOCIDAD_MAX * (0.3 if averia == "rueda" else 1.0) * (0.6 if salud < vida_max * 0.2 else 1.0)

	if acelerar > 0.0:
		velocidad += ACELERACION * acelerar * delta * (0.5 if Fisica.on("vehiculos_suaves") else 1.0) if velocidad >= 0.0 else FRENADA * delta
	elif acelerar < 0.0:
		velocidad -= FRENADA * delta if velocidad > 0.0 else ACELERACION * 0.6 * delta
	else:
		velocidad = move_toward(velocidad, 0.0, ROCE * delta)
	velocidad = clampf(velocidad, -MARCHA_ATRAS_MAX, tope)

	# El volante gira las ruedas de delante; el coche solo gira si se mueve
	giro_volante = lerpf(giro_volante, girar * 0.5, 1.0 - exp(-8.0 * delta))
	rotation.y += giro_volante * GIRO * clampf(velocidad / 4.0, -1.0, 1.0) * delta

	var delante := -global_transform.basis.z
	velocity = delante * velocidad
	velocity.y = 0.0
	var antes := velocidad
	move_and_slide()
	global_position.y = MundoVivo.altura(global_position)
	MundoVivo.inclinar(self, delta)
	if not celdas_bloqueadas.is_empty() and global_position.distance_to(origen) > 1.5:
		get_parent().liberar_celdas(celdas_bloqueadas)  # ya no está aparcado ahí
		celdas_bloqueadas = []

	# Choques: contra paredes frena de golpe y se abolla; contra infectados, los atropella
	for i in get_slide_collision_count():
		var choque := get_slide_collision(i)
		var otro := choque.get_collider()
		if otro and otro.is_in_group("enemigos"):
			if absf(antes) > 2.0:
				var dano := absf(antes) * DANO_POR_VELOCIDAD * (2.0 if blindaje >= 2 else 1.0)
				otro.recibir_golpe(dano, global_position)
				if blindaje >= 2:  # el ariete los aparta a un lado
					var lado: Vector3 = (otro.global_position - global_position).normalized()
					otro.velocity += Vector3(lado.x, 0, lado.z) * 6.0
				if _espera_golpe <= 0.0:
					_espera_golpe = 0.3
					recibir_dano(absf(antes) * (0.3 if blindaje >= 1 else 0.7), choque.get_position())
			velocidad *= 0.92 if blindaje >= 1 else 0.7
		else:
			if absf(antes) > 3.0 and _espera_golpe <= 0.0:
				_espera_golpe = 0.5
				recibir_dano((absf(antes) - 2.0) * (2.5 if blindaje >= 1 else 5.0), choque.get_position())
			velocidad *= 0.4

	_animar(delta)


## Ruido del motor (para que los infectados lo oigan): 0 parado, hasta 3 a tope.
## Cada modelo suena distinto: el eléctrico casi no se oye.
func nivel_ruido() -> float:
	if not conducido or not puede_arrancar():
		return 0.0
	return (1.5 + absf(velocidad) / VELOCIDAD_MAX * 1.5) * datos["ruido"]


# ---------------------------------------------------------------- golpes y averías

# ---------------------------------------------------------------- infectados trepados

## Mide lo que hace el coche (sirva la física nueva o la vieja): velocidad, aceleración (frenazos,
## acelerones, curvas) y tirones (choques contra algo duro). Con esto los infectados colgados saben
## cuándo se sueltan y hacia dónde salen volando. Usa la velocidad del coche y no "cuánto se movió":
## al empujar a un infectado la física lo recoloca a saltitos y eso parecería un choque.
func _medir_movimiento(delta: float) -> void:
	if delta <= 0.0:
		return
	var v := vel if Fisica.on("auto") else -global_transform.basis.z * velocidad
	v.y = 0.0
	var cambio := v - vel_medida
	vel_medida = v
	tiron = cambio if cambio.length() > 1.0 else Vector3.ZERO
	var a := (global_transform.basis.orthonormalized().inverse() * (cambio / delta)).limit_length(40.0)
	acel_local = acel_local.lerp(a, 1.0 - exp(-10.0 * delta))


## ¿En qué hueco se agarraría un infectado que está en ese punto del mundo? "" si no llega,
## si ya hay dos colgados o si su hueco está ocupado. Los que vienen por delante van al capó.
func hueco_para(punto: Vector3) -> String:
	for h in trepados.keys():
		if not is_instance_valid(trepados[h]):
			trepados.erase(h)
	if trepados.size() >= TREPADOS_MAX:
		return ""
	var p := to_local(punto)
	var medio_ancho: float = datos["ancho"] / 2.0
	var medio_largo: float = datos["largo"] / 2.0
	var fuera := Vector2(maxf(absf(p.x) - medio_ancho, 0.0), maxf(absf(p.z) - medio_largo, 0.0))
	if fuera.length() > ALCANCE_TREPAR or absf(p.y) > 1.5:
		return ""
	var lado := "izq" if p.x < 0.0 else "der"
	var orden: Array = [lado]
	if p.z < 0.0:
		orden = ["capo", lado] if absf(p.x) > medio_ancho else ["capo"]
	elif p.z > medio_largo and absf(p.x) < medio_ancho:
		orden = ["atras"]
	for h in orden:
		if not trepados.has(h):
			return h
	return ""


## Dónde apoya el pecho el infectado de ese hueco (coordenadas de la carrocería).
func ancla_trepar(hueco: String) -> Vector3:
	if _anclas.is_empty():
		var cristal: Array = datos["cristales"]
		var cintura: float = cristal[0].y
		var medio_ancho: float = datos["ancho"] / 2.0
		_anclas = {
			"capo": Vector3(ojos.x * 0.55, cintura + 0.2, cristal[0].x - 0.1),  # tirado en el capó, delante del conductor
			"izq": Vector3(-medio_ancho - 0.2, maxf(cintura + 0.2, 1.15), ojos.z - 0.15),
			"der": Vector3(medio_ancho + 0.2, maxf(cintura + 0.2, 1.15), ojos.z - 0.15),
			"atras": Vector3(0.0, cintura + 0.2, datos["largo"] / 2.0 - 0.15),
		}
	return _anclas[hueco]


## Todos los colgados se sueltan sin salir volando (te bajaste, o el coche desaparece).
func soltar_trepados() -> void:
	for inf in trepados.values():
		if is_instance_valid(inf) and inf.has_method("soltarse_del_coche"):
			inf.soltarse_del_coche(Vector3.ZERO, true)
	trepados.clear()


func _exit_tree() -> void:
	trepados.clear()  # los colgados notan solos que ya no hay coche y se bajan (ver _fisica_trepado)


## Un golpe: quita vida y hunde la chapa donde ha sido (punto en coordenadas del mundo).
func recibir_dano(cantidad: float, punto: Vector3) -> void:
	if cantidad <= 0.5:
		return
	salud = maxf(0.0, salud - cantidad)
	abollar(to_local(punto), clampf(cantidad / 25.0, 0.05, 0.22))
	_actualizar_estado()


## Hunde la chapa alrededor de un punto (coordenadas del coche) hacia el centro del coche.
func abollar(punto: Vector3, fuerza: float) -> void:
	if chapa == null:
		return
	var malla := chapa.mesh as ArrayMesh
	var nueva := ArrayMesh.new()
	var centro := Vector3(0, punto.y * 0.5 + 0.3, 0)
	var hacia_dentro := (centro - punto)
	hacia_dentro.y *= 0.4
	hacia_dentro = hacia_dentro.normalized()
	for s in malla.get_surface_count():
		var arrays := malla.surface_get_arrays(s)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in vertices.size():
			var d := vertices[i].distance_to(punto)
			if d < 0.75:
				var k := 1.0 - d / 0.75
				vertices[i] += hacia_dentro * fuerza * k * k
		arrays[Mesh.ARRAY_VERTEX] = vertices
		nueva.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		nueva.surface_set_material(s, malla.surface_get_material(s))
	chapa.mesh = nueva


## Golpes al azar según lo dañado que esté (para los coches abandonados y al cargar partida).
func abollar_al_azar() -> void:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = semilla * 31 + 7
	var golpes := int((1.0 - salud / vida_max) * 8.0)
	for i in golpes:
		var z: float = rnd.randf_range(-datos["largo"] / 2.0, datos["largo"] / 2.0)
		var lado := -1.0 if rnd.randf() < 0.5 else 1.0
		var punto := Vector3(lado * datos["ancho"] / 2.0, rnd.randf_range(datos["suelo"] + 0.1, 0.9), z)
		if rnd.randf() < 0.35:
			punto = Vector3(rnd.randf_range(-0.6, 0.6), 0.6, sign(z) * datos["largo"] / 2.0)
		abollar(punto, rnd.randf_range(0.06, 0.16))


## Cristales rajados o rotos, humo y rueda pinchada según la vida y la avería.
func _actualizar_estado() -> void:
	if mat_cristal == null:
		return
	var f := salud / vida_max
	if desde_dentro:
		# Desde el asiento: se ve la calle a través del cristal (solo un leve tinte y reflejo)
		mat_cristal.albedo_color = Color(0.8, 0.83, 0.85, 0.3) if f < 0.55 else Color(0.75, 0.85, 0.92, 0.08)
		mat_cristal.metallic = 0.0
		mat_cristal.roughness = 0.1
	elif f < 0.55:
		mat_cristal.metallic = 0.4
		mat_cristal.albedo_color = Color(0.5, 0.55, 0.58, 0.8)  # rajados: blanquecinos
		mat_cristal.roughness = 0.7
	else:
		mat_cristal.metallic = 0.4
		mat_cristal.albedo_color = Color(0.1, 0.13, 0.16, 0.92)
		mat_cristal.roughness = 0.08
	cristales.visible = f >= 0.25  # muy golpeado: los cristales han reventado
	humo.emitting = f < 0.4 or averia == "motor"
	var proceso := humo.process_material as ParticleProcessMaterial
	proceso.color = Color(0.12, 0.12, 0.12, 0.7) if f < 0.15 or averia == "motor" else Color(0.55, 0.55, 0.55, 0.45)
	if rueda_pinchada:
		rueda_pinchada.scale = Vector3(1, 0.78, 1) if averia == "rueda" else Vector3.ONE
	_ladeo_averia = 0.035 if averia == "rueda" else 0.0
	cuerpo.rotation.z = _ladeo_averia
	if salud <= 0.0 and averia == "":
		averia = "motor"


## Arreglos (los llama el mundo cuando terminas de reparar con R).
func arreglar_averia() -> void:
	averia = ""
	salud = maxf(salud, vida_max * 0.3)
	_actualizar_estado()


func arreglar_chapa() -> void:
	salud = vida_max
	if _mallas_limpias.has("chapa"):
		chapa.mesh = _mallas_limpias["chapa"]
	_actualizar_estado()


# ---------------------------------------------------------------- física nueva
## Prepara lo que necesita la física nueva: peso, distancia entre ejes, sonidos y
## las ruedas fuera de la carrocería (así la chapa se puede balancear sin mover las ruedas).
func _preparar_fisica_nueva() -> void:
	masa = MASA_BASE + vida_max * 3.5
	batalla = absf(datos["ruedas"][0] - datos["ruedas"][1])
	for r in ruedas:
		var eje: Node3D = r.get_parent()
		eje.reparent(self)
		if eje.position.z > 0.0:
			_ejes_traseros.append(eje)
	var electrico: bool = datos["ruido"] < 0.6
	EfectosFisica.canal_con_filtro(CANAL, CORTE_FUERA)
	for nombre in (["motor_electrico_largo"] if electrico else ["motor_bajo", "motor_medio", "motor_alto"]):
		_capas_motor.append(EfectosFisica.crear_bucle(self, nombre, 45.0, CANAL))
	_snd_motor = _capas_motor[0]
	_snd_ruedas = EfectosFisica.crear_bucle(self, "rodadura", 30.0, CANAL)
	_snd_derrape = EfectosFisica.crear_bucle(self, "derrape", 45.0, CANAL)
	_snd_viento = EfectosFisica.crear_bucle(self, "viento", 10.0, CANAL)
	_snd_roce = EfectosFisica.crear_bucle(self, "roce_metal", 30.0, CANAL)


## Lo llama otro coche al empujarlo (impulso = cambio de velocidad en m/s).
func recibir_empujon(impulso: Vector3, _punto: Vector3) -> void:
	vel += Vector3(impulso.x, 0, impulso.z)


## Cámara en primera persona: sigue a la carrocería (se nota el cabeceo y el balanceo).
func transform_camara() -> Transform3D:
	return cuerpo.global_transform if Fisica.on("auto") else global_transform


## FÍSICA NUEVA. Basada en técnicas públicas de coches "arcade con peso":
##  - Velocidad separada en adelante y de lado; las ruedas matan el deslizamiento lateral
##    con un agarre que baja con el freno de mano o un frenazo (ArcadeCarPhysics, KidsCanCode).
##  - Giro con el "modelo de bicicleta": giro = velocidad · tan(ángulo de ruedas) / distancia
##    entre ejes; el ángulo máximo baja con la velocidad (Marco Monster, Car Physics for Games).
##  - Motor con curva de fuerza y marchas, rozamiento del aire (crece con v²) y de rodadura.
##  - Choques: rebote según el ángulo, se desliza a lo largo de la pared, el golpe de lado
##    hace girar el coche y el daño depende solo de la velocidad CONTRA la pared.
func _fisica_nueva(delta: float) -> void:
	if _usaba_vieja:
		_usaba_vieja = false
		vel = -global_transform.basis.z * velocidad
		giro_vel = 0.0
		motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
		wall_min_slide_angle = 0.0
	var acelerar := 0.0
	var girar := 0.0
	var freno_mano := false
	if conducido:
		acelerar = Input.get_axis("mover_abajo", "mover_arriba")
		girar = Input.get_axis("mover_derecha", "mover_izquierda")
		freno_mano = Input.is_action_pressed("rodar")
		if not puede_arrancar():
			acelerar = minf(acelerar, 0.0) if absf(velocidad) > 0.5 else 0.0
		if freno_forzado:  # frenando para bajarse (subir_bajar.gd): firme pero sin clavarlo
			acelerar = -signf(velocidad) * 0.55 if absf(velocidad) > 0.3 else 0.0
			freno_mano = false
	var tope := VELOCIDAD_MAX * (0.3 if averia == "rueda" else 1.0) * (0.6 if salud < vida_max * 0.2 else 1.0)
	var adelante := -global_transform.basis.z
	var derecha := global_transform.basis.x
	var v_lon := vel.dot(adelante)
	var v_lat := vel.dot(derecha)
	var rapidez := absf(v_lon)

	# --- Motor, frenos y rozamientos (aceleración a lo largo del coche)
	var a_lon := 0.0
	var frenando := false
	if acelerar > 0.0:
		if v_lon < -0.5:
			frenando = true
		else:
			var x := clampf(v_lon / tope, 0.0, 1.2)
			var par := (1.15 - 0.45 * x) * clampf(1.0 - pow(x, 6.0), 0.0, 1.0)  # fuerte al salir, se apaga cerca del tope
			if _cambio > 0.0:
				par *= 0.2  # cambio de marcha: un instante sin empuje
			a_lon += ACELERACION * 1.25 * acelerar * par * Fisica.suavidad_arranque(x)  # (interruptor vehiculos_suaves)
	elif acelerar < 0.0:
		if v_lon > 0.5:
			frenando = true
		else:
			var hacia_atras := clampf(1.0 - (-v_lon) / MARCHA_ATRAS_MAX, 0.0, 1.0)
			a_lon -= ACELERACION * 0.7 * -acelerar * hacia_atras
	_presion_freno = move_toward(_presion_freno, 1.0 if frenando else 0.0, (7.0 if frenando else 12.0) * delta)
	if _presion_freno > 0.0:
		a_lon -= signf(v_lon) * FRENADA * _presion_freno * absf(acelerar)
	var resistencia := 0.3 + 0.0065 * v_lon * v_lon  # rodadura + aire
	if acelerar == 0.0:
		resistencia += 0.8 * clampf(rapidez / 3.0, 0.0, 1.0)  # freno motor (suave: el coche sigue rodando)
	if not conducido:
		resistencia += 6.0  # aparcado: freno de mano puesto
	if freno_mano:
		resistencia += 5.0 * clampf(rapidez, 0.0, 1.0)
	var antes_signo := signf(v_lon)
	v_lon += a_lon * delta
	v_lon -= signf(v_lon) * minf(resistencia * delta, absf(v_lon))
	if frenando and signf(v_lon) != antes_signo:
		v_lon = 0.0  # el freno para, no te lleva marcha atrás
	v_lon = clampf(v_lon, -MARCHA_ATRAS_MAX - 0.5, tope + 0.5)
	if v_lon > tope:
		v_lon = move_toward(v_lon, tope, 3.0 * delta)

	# --- Dirección: las ruedas giran con su tiempo y menos cuanto más rápido vas
	var max_angulo := deg_to_rad(lerpf(33.0, 8.0, clampf(rapidez / 26.0, 0.0, 1.0)))
	var objetivo_ruedas := girar * max_angulo * (1.15 if freno_mano else 1.0)
	angulo_ruedas = move_toward(angulo_ruedas, objetivo_ruedas, (2.6 if girar != 0.0 else 3.4) * delta)
	giro_volante = angulo_ruedas  # lo usan las ruedas, el volante y la cámara
	var giro_objetivo := v_lon * tan(angulo_ruedas) / batalla
	var acel_lateral_max := ACEL_LATERAL_MAX * (0.55 if averia == "rueda" else 1.0)
	if absf(v_lon * giro_objetivo) > acel_lateral_max and rapidez > 0.1:
		giro_objetivo = signf(giro_objetivo) * acel_lateral_max / rapidez  # subviraje: no da más de sí
	if freno_mano and rapidez > 3.0:
		giro_objetivo *= 1.3  # el culo se suelta y el coche cierra la curva
	var respuesta := lerpf(7.0, 2.2, _resbala)  # derrapando cuesta más controlar el giro
	giro_vel = lerpf(giro_vel, giro_objetivo, 1.0 - exp(-respuesta * delta))
	rotation.y += giro_vel * delta

	# --- Agarre lateral: el coche ha girado pero la velocidad no; las ruedas la corrigen
	var en_mundo := adelante * v_lon + derecha * v_lat
	adelante = -global_transform.basis.z
	derecha = global_transform.basis.x
	v_lon = en_mundo.dot(adelante)
	v_lat = en_mundo.dot(derecha)
	var resbalar_obj := 0.0
	if freno_mano and rapidez > 2.0:
		resbalar_obj = 1.0
	elif frenando and rapidez > 6.0 and _presion_freno > 0.8:
		resbalar_obj = 0.3
	_resbala = move_toward(_resbala, resbalar_obj, (5.0 if resbalar_obj > _resbala else 0.8) * delta)
	var agarre := lerpf(AGARRE, AGARRE_DERRAPE, _resbala) * lerpf(1.0, 0.8, clampf((rapidez - 12.0) / 8.0, 0.0, 1.0))
	if not conducido:
		agarre = AGARRE * 1.5
	var v_lat_nueva := v_lat * exp(-agarre * delta)
	v_lon -= signf(v_lon) * minf(absf(v_lat - v_lat_nueva) * 0.18, absf(v_lon))  # al derrapar se pierde velocidad
	v_lat = v_lat_nueva
	vel = adelante * v_lon + derecha * v_lat
	vel.y = 0.0

	# --- Marchas y revoluciones (para el sonido y el tirón del cambio)
	_cambio -= delta
	var fr := clampf(absf(v_lon) / VELOCIDAD_MAX, 0.0, 1.05)
	var nueva := 1
	for i in range(1, MARCHAS.size() - 1):
		if fr > MARCHAS[i]:
			nueva = i + 1
	if nueva > marcha and acelerar > 0.0 and datos["ruido"] >= 0.6:
		_cambio = 0.16
		_cab.y -= 0.35  # el morro cae un poco al cambiar
	marcha = nueva
	var bajo: float = MARCHAS[marcha - 1]
	var alto: float = MARCHAS[marcha]
	rpm = clampf((fr - bajo) / (alto - bajo), 0.0, 1.0)

	# --- Mover y chocar
	if not conducido and vel.length() < 0.03 and absf(giro_vel) < 0.01:
		vel = Vector3.ZERO
		giro_vel = 0.0
		velocidad = 0.0
		deslizamiento = 0.0
		_animar(delta)
		_carroceria(delta, 0.0)
		_sonidos(delta, 0.0)
		return
	var previa := vel
	velocity = vel
	move_and_slide()
	global_position.y = MundoVivo.altura(global_position)
	MundoVivo.inclinar(self, delta)
	if not celdas_bloqueadas.is_empty() and global_position.distance_to(origen) > 1.5:
		get_parent().liberar_celdas(celdas_bloqueadas)
		celdas_bloqueadas = []
	_choques_nuevos(previa, delta)
	velocidad = vel.dot(-global_transform.basis.z)

	# --- Cuánto patinan las ruedas: sonido, marcas y polvo
	var patina := smoothstep(1.4, 5.0, absf(v_lat))
	if freno_mano and rapidez > 2.0:
		patina = maxf(patina, 0.75)
	if _presion_freno > 0.9 and rapidez > 7.0:
		patina = maxf(patina, 0.45)
	if acelerar > 0.8 and v_lon < 3.5 and v_lon > 0.2 and ACELERACION >= 6.5:
		patina = maxf(patina, 0.25)  # sale "quemando rueda"
	deslizamiento = patina
	_marcas_y_polvo(delta, patina)
	# Aceleración real (para el cabeceo): se suaviza un poco
	_acel_lon = lerpf(_acel_lon, (velocidad - _vlon_antes) / maxf(delta, 0.001), 1.0 - exp(-12.0 * delta))
	_vlon_antes = velocidad
	_carroceria(delta, acelerar)
	_animar(delta)
	_sonidos(delta, acelerar)
	if conducido:
		var ef := EfectosFisica.de(self)
		if ef:
			ef.pedir_fov(clampf((rapidez - 3.0) / 15.0, 0.0, 1.0) * 7.0)
			if patina > 0.6 and rapidez > 6.0:
				ef.sacudir(0.25 * delta)  # el volante vibra al derrapar


func _choques_nuevos(previa: Vector3, delta: float) -> void:
	var ef := EfectosFisica.de(self)
	var pared_hecha := false
	var rozando := false
	for i in get_slide_collision_count():
		var choque := get_slide_collision(i)
		var otro := choque.get_collider()
		var n := choque.get_normal()
		n.y = 0.0
		if n.length() < 0.01:
			continue
		n = n.normalized()
		var vn := previa.dot(n)  # negativa: vamos contra el obstáculo
		var punto := choque.get_position()
		if otro and otro.is_in_group("enemigos"):
			var imp := maxf(-vn, previa.length() * 0.5)
			if imp > 2.0:
				var dano := imp * DANO_POR_VELOCIDAD * (2.0 if blindaje >= 2 else 1.0)
				otro.recibir_golpe(dano, global_position)
				var lanzar := previa * 0.75 + (-n) * imp * 0.3
				if blindaje >= 2:
					var lado: Vector3 = (otro.global_position - global_position).normalized()
					lanzar += Vector3(lado.x, 0, lado.z) * 6.0
				otro.velocity += Vector3(lanzar.x, 0, lanzar.z)
				if _espera_golpe <= 0.0:
					_espera_golpe = 0.3
					recibir_dano(imp * (0.3 if blindaje >= 1 else 0.7), punto)
					if ef:
						ef.choque_vehiculo("auto", "cuerpo", imp, punto)
						ef.sacudir(clampf(imp / 30.0, 0.08, 0.35))
						if imp > 7.0:
							ef.pausa_impacto(0.045)
					_cab.y -= imp * 0.05
			# Un infectado pesa poco al lado de un coche: casi no te frena
			vel = previa - n * minf(vn, 0.0) * (0.06 if blindaje >= 1 else 0.14)
			continue
		if otro is RigidBody3D and Fisica.on("objetos"):
			var cuerpo_r: RigidBody3D = otro
			var reparto := cuerpo_r.mass / (cuerpo_r.mass + masa)
			var golpe := maxf(-vn, 0.0)
			cuerpo_r.freeze = false
			cuerpo_r.sleeping = false
			var impulso := -n * golpe * cuerpo_r.mass * 1.6 + Vector3.UP * golpe * cuerpo_r.mass * 0.25
			cuerpo_r.apply_impulse(impulso, punto - cuerpo_r.global_position + Vector3.UP * 0.25)
			if cuerpo_r.has_method("al_golpe"):
				cuerpo_r.al_golpe(golpe, punto)
			vel = previa - n * minf(vn, 0.0) * reparto * 1.6
			if ef and golpe > 2.0:
				ef.sacudir(clampf(golpe * reparto * 0.6, 0.03, 0.2))
			continue
		if otro and otro.has_method("recibir_empujon") and otro != self:
			# Otro coche: se reparten el golpe según lo que pesa cada uno
			var su_masa: float = otro.masa if "masa" in otro else masa
			var golpe2 := maxf(-vn, 0.0)
			otro.recibir_empujon(-n * golpe2 * masa / (masa + su_masa) * 1.25, punto)
			if otro.has_method("recibir_dano") and golpe2 > 3.0:
				otro.recibir_dano((golpe2 - 2.0) * 3.0, punto)
		if pared_hecha:
			continue
		if vn < -0.6:
			pared_hecha = true
			var impacto := -vn
			var tangente := previa - n * vn
			var friccion := clampf(0.1 + impacto * 0.025, 0.1, 0.45)
			vel = tangente * (1.0 - friccion) - n * vn * RESTITUCION
			# El golpe de lado (lejos del centro) hace girar el coche
			var r := punto - global_position
			r.y = 0.0
			giro_vel += r.cross(n * impacto).y * 0.35 / batalla
			# Carrocería: el golpe la sacude
			var local_n := global_transform.basis.inverse() * n
			_cab.y += local_n.z * impacto * 0.06
			_bal.y -= local_n.x * impacto * 0.06
			if impacto > 3.0 and _espera_golpe <= 0.0:
				_espera_golpe = 0.4
				recibir_dano((impacto - 2.0) * (1.8 if blindaje >= 1 else 3.5), punto)  # solo cuenta la velocidad CONTRA la pared
			if ef:
				var material := EfectosFisica.material_de(otro)
				ef.choque_vehiculo("auto", material, impacto, punto)
				ef.sacudir(clampf(impacto / 13.0, 0.06, 0.85))
				if material != "arbol" and (impacto > 3.5 or tangente.length() > 4.0):
					ef.chispas(punto + Vector3.UP * 0.4, n, clampf(impacto / 8.0, 0.2, 1.0))
				if impacto > 8.0:
					ef.pausa_impacto(0.03 + clampf((impacto - 8.0) * 0.01, 0.0, 0.07))
		else:
			rozando = true
			_roce_madera = EfectosFisica.material_de(otro) == "arbol"
	# Rozando una pared de lado: se frena poco a poco y salen chispas
	_rozando_ahora = rozando and not pared_hecha
	if rozando and not pared_hecha:
		vel *= 1.0 - 0.9 * delta
		_espera_chispa -= delta
		if ef and vel.length() > 3.0 and _espera_chispa <= 0.0 and get_slide_collision_count() > 0:
			_espera_chispa = 0.07
			var c := get_slide_collision(0)
			if not _roce_madera:
				ef.chispas(c.get_position() + Vector3.UP * 0.4, c.get_normal(), 0.25)
			ef.sacudir(0.04)


## Cabeceo (al acelerar y frenar) y balanceo (en las curvas) con un muelle amortiguado:
## la carrocería se pasa un poco y vuelve, como en un coche de verdad.
func _carroceria(delta: float, acelerar: float) -> void:
	var a_lat := velocidad * giro_vel
	var cab_obj := clampf(_acel_lon * 0.0075, -0.055, 0.05)
	var bal_obj := clampf(-a_lat * 0.0065, -0.065, 0.065)
	if _cambio > 0.0:
		cab_obj -= 0.012
	var k := 120.0  # rigidez (≈ 1.75 Hz)
	var c := 2.0 * sqrt(k) * 0.42  # amortiguación (se pasa un poco)
	_cab.y += (k * (cab_obj - _cab.x) - c * _cab.y) * delta
	_cab.x += _cab.y * delta
	_bal.y += (k * (bal_obj - _bal.x) - c * _bal.y) * delta
	_bal.x += _bal.y * delta
	_cab.x = clampf(_cab.x, -0.09, 0.09)
	_bal.x = clampf(_bal.x, -0.1, 0.1)
	var bache := 0.0
	if absf(velocidad) > 0.5:
		var t := Time.get_ticks_msec() * 0.001
		bache = (sin(t * 23.0) * 0.5 + sin(t * 37.0 + 1.3) * 0.3) * 0.0035 * clampf(absf(velocidad) / 10.0, 0.0, 1.0)
	if conducido and puede_arrancar() and acelerar == 0.0 and absf(velocidad) < 0.3:
		bache += sin(Time.get_ticks_msec() * 0.09) * 0.0012  # ralentí: el motor hace temblar la chapa
	cuerpo.rotation = Vector3(_cab.x, 0.0, _bal.x + _ladeo_averia)
	cuerpo.position.y = bache - absf(_cab.x) * 0.25


func _marcas_y_polvo(delta: float, patina: float) -> void:
	if patina < 0.2 or absf(velocidad) < 1.5 and vel.length() < 1.5:
		return
	var ef := EfectosFisica.de(self)
	if ef == null:
		return
	var derecha := global_transform.basis.x
	var i := 0
	for eje in _ejes_traseros:
		var p := eje.global_position
		ef.marcar(get_instance_id() * 8 + i, p, derecha, 0.24, patina)
		i += 1
	_espera_polvo -= delta
	if _espera_polvo <= 0.0 and not _ejes_traseros.is_empty():
		_espera_polvo = 0.09
		var eje: Node3D = _ejes_traseros[randi() % _ejes_traseros.size()]
		ef.polvo(eje.global_position - Vector3(0, 0.2, 0), patina)


## Motor (tono según las revoluciones), ruedas, chirrido al derrapar y viento a toda velocidad.
func _sonidos(delta: float, acelerar: float) -> void:
	if _snd_motor == null:
		return
	var en_marcha := conducido and puede_arrancar()
	var rapidez := absf(velocidad)
	_sonido_motor(delta, absf(acelerar), rapidez, en_marcha)
	var dentro := 0.6 if desde_dentro else 1.0
	EfectosFisica.ajustar_bucle(_snd_ruedas, clampf(rapidez / 12.0, 0.0, 1.0) * 0.42 * dentro, 0.7 + rapidez / 25.0, delta)
	var chirrido := deslizamiento if Fisica.on("auto") else 0.0
	EfectosFisica.ajustar_bucle(_snd_derrape, chirrido * 0.55, 0.9 + chirrido * 0.15 + rapidez * 0.005, delta)
	EfectosFisica.ajustar_bucle(_snd_viento, clampf((rapidez - 7.0) / 10.0, 0.0, 1.0) * 0.32 * dentro if conducido else 0.0, 0.8 + rapidez / 40.0, delta)
	# Chapa que roza la pared (no contra un árbol: ahí solo la madera del choque)
	var roce := clampf(rapidez / 8.0, 0.0, 1.0) * 0.6 if _rozando_ahora and not _roce_madera and Fisica.on("auto") else 0.0
	EfectosFisica.ajustar_bucle(_snd_roce, roce, 0.85 + rapidez / 30.0, delta)


## El motor: tres grabaciones (grave, media y aguda) que se funden según las revoluciones. Las vueltas
## suben y bajan con inercia, así un cambio de marcha se oye como una caída suave y no como un salto.
func _sonido_motor(delta: float, gas: float, rapidez: float, en_marcha: bool) -> void:
	_tiempo_motor += delta
	_gas_motor = lerpf(_gas_motor, gas * (0.35 if _cambio > 0.0 else 1.0), 1.0 - exp(-5.0 * delta))
	var parte := clampf(rapidez / VELOCIDAD_MAX, 0.0, 1.0)
	var vol := (0.2 + 0.24 * _gas_motor + 0.1 * parte) * (0.8 if desde_dentro else 1.0) if en_marcha else 0.0
	# Un motor nunca suena clavado: vaivén chiquito, más notable en ralentí
	var vaiven := sin(_tiempo_motor * 1.7) * 0.5 + sin(_tiempo_motor * 4.3 + 1.0) * 0.3 + sin(_tiempo_motor * 0.61) * 0.4
	if _capas_motor.size() == 1:
		_hz_motor = lerpf(_hz_motor, 28.0 * (0.45 + parte * 1.5 + _gas_motor * 0.08), 1.0 - exp(-4.0 * delta))
		EfectosFisica.ajustar_bucle(_snd_motor, vol * 0.5, _hz_motor / 28.0 * (1.0 + vaiven * 0.006), delta)
		return
	var hz := 28.0 + 12.0 * _gas_motor
	if rapidez > 0.4:
		var r := rpm if Fisica.on("auto") else parte
		hz = maxf(hz, lerpf(28.0, lerpf(45.0, 120.0, r) + float(marcha) * 5.0, clampf(rapidez / 2.5, 0.0, 1.0)))
	_hz_motor = lerpf(_hz_motor, hz, 1.0 - exp(-(4.0 if hz > _hz_motor else 3.0) * delta))
	var suena := _hz_motor * (1.0 + vaiven * lerpf(0.02, 0.005, clampf(rapidez / 4.0, 0.0, 1.0)))
	# Entre dos capas vecinas se reparte la fuerza (seno y coseno: el volumen total no cambia)
	var donde := 0.0
	if suena > HZ_CAPAS[1]:
		donde = 1.0 + clampf(log(suena / HZ_CAPAS[1]) / log(HZ_CAPAS[2] / HZ_CAPAS[1]), 0.0, 1.0)
	else:
		donde = clampf(log(suena / HZ_CAPAS[0]) / log(HZ_CAPAS[1] / HZ_CAPAS[0]), 0.0, 1.0)
	for i in _capas_motor.size():
		var peso := cos(minf(absf(donde - i), 1.0) * PI * 0.5)
		EfectosFisica.ajustar_bucle(_capas_motor[i], vol * peso, suena / HZ_CAPAS[i], delta)


func _animar(delta: float) -> void:
	for r in ruedas:
		r.rotate_object_local(Vector3.UP, velocidad * delta / datos["ruedas"][2])  # giran al avanzar
	for r in ruedas_delanteras:
		r.get_parent().rotation.y = giro_volante
	var encendidos := conducido and factor_luz > 0.1 and puede_arrancar()
	for f in faros:
		f.visible = encendidos
	luz_faros.emission_energy_multiplier = 3.0 if encendidos else (0.6 if datos.get("barra_luz", false) and conducido else 0.0)
	# El volante gira mucho más que las ruedas (como en un coche de verdad: casi dos tercios de vuelta por
	# lado) y a la velocidad que dan los brazos, no de golpe. Las manos lo siguen: manos_conducir.gd
	var meta := giro_volante * VUELTA_VOLANTE
	var falta := meta - volante.rotation.y
	volante.rotation.y += clampf(falta * (1.0 - exp(-9.0 * delta)), -GIRO_VOLANTE_MAX * delta, GIRO_VOLANTE_MAX * delta)
	aguja.rotation.z = 1.9 - absf(velocidad) / VELOCIDAD_MAX * 3.4
	luz_relojes.emission_energy_multiplier = 0.25 if conducido and averia != "bateria" else 0.0
	luz_cabina.visible = conducido
	luz_cabina.light_energy = 0.5 - factor_luz * 0.4


# ---------------------------------------------------------------- la carrocería

## Estira una silueta de perfil (z, y) a lo ancho. "estrechar": cuánto se mete hacia dentro arriba.
func _extruir(perfil: PackedVector2Array, medio_ancho: float, estrechar := 0.0, desde_y := 0.0) -> ArrayMesh:
	# La silueta siempre en el mismo sentido (para que las caras miren hacia fuera)
	var area := 0.0
	for i in perfil.size():
		var a := perfil[i]
		var b := perfil[(i + 1) % perfil.size()]
		area += a.x * b.y - b.x * a.y
	if area < 0.0:
		perfil.reverse()
	var ancho_en := func(y: float) -> float:
		return medio_ancho - estrechar * clampf((y - desde_y) / 0.6, 0.0, 1.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Lados (izquierdo y derecho): la silueta rellena
	var tri := Geometry2D.triangulate_polygon(perfil)
	st.set_smooth_group(-1)
	for lado in [1.0, -1.0]:
		var k := 0
		while k < tri.size():
			var orden := [tri[k], tri[k + 1], tri[k + 2]] if lado > 0 else [tri[k], tri[k + 2], tri[k + 1]]
			for idx in orden:
				var p := perfil[idx]
				st.set_uv(Vector2(p.x, p.y))
				st.add_vertex(Vector3(lado * ancho_en.call(p.y), p.y, p.x))
			k += 3
	# El contorno: capó, techo, maletero... (con las esquinas suavizadas)
	st.set_smooth_group(1)
	for i in perfil.size():
		var a := perfil[i]
		var b := perfil[(i + 1) % perfil.size()]
		var ra := Vector3(ancho_en.call(a.y), a.y, a.x)
		var rb := Vector3(ancho_en.call(b.y), b.y, b.x)
		var la := Vector3(-ra.x, a.y, a.x)
		var lb := Vector3(-rb.x, b.y, b.x)
		for v in [ra, rb, la, rb, lb, la]:
			st.set_uv(Vector2(v.x, v.z))
			st.add_vertex(v)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


func _silueta_con_ruedas() -> PackedVector2Array:
	var p := PackedVector2Array(datos["perfil"])
	var suelo: float = datos["suelo"]
	var radio: float = datos["ruedas"][2]
	var hueco := radio + 0.07
	# De detrás hacia delante por abajo, recortando el hueco de cada rueda
	for zr in [datos["ruedas"][1], datos["ruedas"][0]]:
		p.append(Vector2(zr + hueco, suelo))
		for k in 13:
			var a := k * PI / 12.0
			p.append(Vector2(zr + cos(a) * hueco, maxf(radio + sin(a) * hueco, suelo + 0.001 * k)))
		p.append(Vector2(zr - hueco, suelo))
	return p


func _construir() -> void:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = semilla
	var colores: Array = datos["colores"]
	var color_coche: Color = colores[rnd.randi() % colores.size()]
	var pintura := StandardMaterial3D.new()
	pintura.albedo_color = color_coche
	pintura.metallic = 0.45
	pintura.roughness = 0.38
	pintura.clearcoat_enabled = true
	pintura.clearcoat = 0.6
	mat_cristal = StandardMaterial3D.new()
	mat_cristal.albedo_color = Color(0.1, 0.13, 0.16, 0.92)
	mat_cristal.metallic = 0.4
	mat_cristal.roughness = 0.08
	mat_cristal.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var negro := Atrezo.color(Color(0.05, 0.05, 0.05), 0.8)
	var plastico := Atrezo.color(Color(0.1, 0.1, 0.1), 0.65)
	var cromo := Atrezo.color(Color(0.7, 0.7, 0.72), 0.25, 0.9)
	var adorno: Material = cromo if datos.get("cromo", false) else plastico
	var largo: float = datos["largo"]
	var ancho: float = datos["ancho"]
	var suelo: float = datos["suelo"]
	var cristal: Array = datos["cristales"]
	var cintura: float = cristal[0].y
	var techo_y := _techo_y()
	var medio_cristal: float = ancho / 2.0 * datos["ancho_cristal"]
	cuerpo = Node3D.new()
	add_child(cuerpo)
	# Carrocería (con los huecos de las ruedas)
	chapa = MeshInstance3D.new()
	chapa.mesh = _extruir(_silueta_con_ruedas(), ancho / 2.0, 0.05, cintura - 0.4)
	chapa.material_override = pintura
	cuerpo.add_child(chapa)
	_mallas_limpias["chapa"] = chapa.mesh
	# Ventanas. En la furgoneta solo hay cristal delante; detrás es chapa.
	var silueta_cristal := PackedVector2Array(cristal)
	cristales = MeshInstance3D.new()
	cuerpo.add_child(cristales)
	if datos.has("ventanas_delante"):
		var corte: float = datos["ventanas_delante"]
		var delante := PackedVector2Array([Vector2(-9, -1), Vector2(corte, -1), Vector2(corte, 9), Vector2(-9, 9)])
		var parte_cristal := Geometry2D.intersect_polygons(silueta_cristal, delante)
		var parte_chapa := Geometry2D.clip_polygons(silueta_cristal, delante)
		if not parte_cristal.is_empty():
			cristales.mesh = _extruir(parte_cristal[0], medio_cristal, 0.05, cintura)
		if not parte_chapa.is_empty():
			var trasera := MeshInstance3D.new()
			trasera.mesh = _extruir(parte_chapa[0], medio_cristal + 0.01, 0.05, cintura)
			trasera.material_override = pintura
			cuerpo.add_child(trasera)
	else:
		cristales.mesh = _extruir(silueta_cristal, medio_cristal, 0.06, cintura)
	cristales.material_override = mat_cristal
	# Marco de las ventanas (pilares y techo) del color del coche
	var n := silueta_cristal.size()
	var centro_cristal := Vector2.ZERO
	for p in silueta_cristal:
		centro_cristal += p / n
	for i in range(n - 1):
		var a: Vector2 = silueta_cristal[i]
		var b: Vector2 = silueta_cristal[i + 1]
		var dir := (b - a).normalized()
		var fuera := Vector2(-dir.y, dir.x)
		if ((a + b) / 2.0 - centro_cristal).dot(fuera) < 0.0:
			fuera = -fuera  # siempre hacia fuera de la ventana
		var grosor := 0.045 if absf(dir.y) < 0.3 else 0.07  # el techo más fino, los pilares más anchos
		var banda := PackedVector2Array([a - fuera * 0.01, b - fuera * 0.01, b + fuera * grosor, a + fuera * grosor])
		if absf(dir.y) < 0.3:
			# Techo: una plancha de lado a lado
			var marco := MeshInstance3D.new()
			marco.mesh = _extruir(banda, medio_cristal + 0.012, 0.06, cintura)
			marco.material_override = pintura
			cuerpo.add_child(marco)
			techo = marco
		else:
			# Parabrisas y luneta: solo los pilares de los lados (el cristal queda libre)
			for lado in [-1.0, 1.0]:
				var pilar_lado := MeshInstance3D.new()
				pilar_lado.mesh = _extruir(banda, 0.045)
				pilar_lado.position.x = lado * (medio_cristal - 0.05)
				pilar_lado.material_override = pintura
				cuerpo.add_child(pilar_lado)
	# Pilar del medio (entre puertas)
	var z_medio: float = (cristal[1].x + cristal[cristal.size() - 2].x) / 2.0
	if not datos.has("ventanas_delante"):
		var pilar := PackedVector2Array([Vector2(z_medio - 0.05, cintura), Vector2(z_medio + 0.05, cintura), Vector2(z_medio + 0.05, techo_y), Vector2(z_medio - 0.05, techo_y)])
		var mi := MeshInstance3D.new()
		mi.mesh = _extruir(pilar, medio_cristal + 0.008, 0.06, cintura)
		mi.material_override = pintura
		cuerpo.add_child(mi)
	# Parachoques, rejilla, puertas, retrovisores
	for lado in [-1.0, 1.0]:
		Atrezo.caja(cuerpo, Vector3(ancho + 0.04, 0.16, 0.14), Vector3(0, suelo + 0.12, lado * (largo / 2.0 + 0.02)), adorno)
		Atrezo.caja(cuerpo, Vector3(0.12, 0.07, 0.05), Vector3(lado * (medio_cristal + 0.08), cintura + 0.06, cristal[0].x + 0.12), plastico)  # retrovisor
		for z in [cristal[0].x + 0.05, z_medio]:  # rayas de las puertas
			Atrezo.caja(cuerpo, Vector3(0.012, cintura - suelo - 0.12, 0.012), Vector3(lado * (ancho / 2.0 + 0.002), (cintura + suelo) / 2.0 + 0.03, z), negro)
		Atrezo.caja(cuerpo, Vector3(0.02, 0.025, 0.14), Vector3(lado * (ancho / 2.0 + 0.01), cintura - 0.1, z_medio - 0.25), adorno)  # manilla
	var frente: float = -largo / 2.0
	var y_faros: float = suelo + (datos["perfil"][2].y - suelo) * 0.62
	Atrezo.caja(cuerpo, Vector3(ancho * 0.45, 0.14, 0.03), Vector3(0, y_faros - 0.02, frente - 0.015), negro)  # rejilla
	# Faros (se encienden de noche) y pilotos rojos
	luz_faros = StandardMaterial3D.new()
	luz_faros.albedo_color = Color(1, 0.97, 0.85)
	luz_faros.emission_enabled = true
	luz_faros.emission = Color(1, 0.95, 0.8)
	var rojo := Atrezo.color(Color(0.7, 0.05, 0.05), 0.3)
	if datos.get("barra_luz", false):
		Atrezo.caja(cuerpo, Vector3(ancho * 0.9, 0.035, 0.03), Vector3(0, y_faros + 0.05, frente - 0.01), luz_faros)
		Atrezo.caja(cuerpo, Vector3(ancho * 0.9, 0.04, 0.03), Vector3(0, y_faros + 0.08, largo / 2.0 + 0.01), rojo)
	for lado in [-1.0, 1.0]:
		var x: float = lado * (ancho / 2.0 - 0.24)
		if not datos.get("barra_luz", false):
			Atrezo.caja(cuerpo, Vector3(0.3, 0.12, 0.04), Vector3(x, y_faros, frente - 0.01), luz_faros)
			Atrezo.caja(cuerpo, Vector3(0.24, 0.12, 0.04), Vector3(x, y_faros + 0.04, largo / 2.0 + 0.01), rojo)
		var faro := SpotLight3D.new()
		faro.position = Vector3(x, y_faros, frente - 0.1)
		faro.spot_range = 26.0  # que de noche se vea la carretera de lejos
		faro.spot_angle = 32.0
		faro.light_energy = 6.0
		faro.light_color = Color(1, 0.95, 0.85)
		faro.rotation.x = -0.12
		faro.visible = false
		EstiloLuces.faro_coche(faro)  # alcance, fuerza y bruma según "luces nuevas"
		Atrezo.luz_cercana(faro, 50.0, 25.0)
		cuerpo.add_child(faro)
		faros.append(faro)
	if datos.get("caja_abierta", false):  # pickup: lona sobre la caja de carga
		var z0: float = cristal[cristal.size() - 1].x + 0.08
		Atrezo.caja(cuerpo, Vector3(ancho - 0.1, 0.04, largo / 2.0 - z0 - 0.08), Vector3(0, datos["perfil"][4].y + 0.01, (z0 + largo / 2.0) / 2.0), Atrezo.color(Color(0.12, 0.12, 0.11), 0.9))
	if datos.get("rueda_atras", false):  # todoterreno: rueda de repuesto en la puerta de atrás
		var rueda := Atrezo.cilindro(cuerpo, 0.34, 0.34, 0.22, Vector3(0, cintura - 0.05, largo / 2.0 + 0.12), negro, Vector3(PI / 2, 0, 0))
		Atrezo.cilindro(rueda, 0.18, 0.18, 0.23, Vector3.ZERO, cromo)
	# Óxido en los coches viejos
	if modelo in ["berlina", "compacto"] and rnd.randf() < 0.7:
		var oxido := Atrezo.color(Color(0.42, 0.24, 0.12), 0.95)
		for i in 3:
			var lado := -1.0 if rnd.randf() < 0.5 else 1.0
			Atrezo.caja(cuerpo, Vector3(0.01, rnd.randf_range(0.12, 0.25), rnd.randf_range(0.3, 0.6)),
				Vector3(lado * (ancho / 2.0 + 0.004), rnd.randf_range(suelo + 0.12, cintura - 0.15), rnd.randf_range(-largo / 3.0, largo / 3.0)), oxido)
	_construir_interior()
	_crear_humo(frente + 0.7, cintura + 0.05)
	# Ruedas (las de delante giran con el volante)
	var radio: float = datos["ruedas"][2]
	var x_rueda := ancho / 2.0 - 0.13
	for p in [Vector3(-x_rueda, radio, datos["ruedas"][0]), Vector3(x_rueda, radio, datos["ruedas"][0]),
			Vector3(-x_rueda, radio, datos["ruedas"][1]), Vector3(x_rueda, radio, datos["ruedas"][1])]:
		var eje := Node3D.new()
		eje.position = p
		cuerpo.add_child(eje)
		var rueda := Node3D.new()
		rueda.rotation.z = PI / 2
		eje.add_child(rueda)
		Atrezo.cilindro(rueda, radio, radio, 0.24, Vector3.ZERO, negro, Vector3.ZERO, 20)
		Atrezo.cilindro(rueda, radio * 0.55, radio * 0.55, 0.25, Vector3.ZERO, cromo if datos.get("cromo", false) else Atrezo.color(Color(0.35, 0.36, 0.38), 0.35, 0.8), Vector3.ZERO, 10)
		ruedas.append(rueda)
		if p.z < 0:
			ruedas_delanteras.append(rueda)
		elif p.x > 0:
			rueda_pinchada = eje


func _crear_humo(z: float, y: float) -> void:
	humo = GPUParticles3D.new()
	humo.position = Vector3(0, y, z)
	humo.amount = 26
	humo.lifetime = 2.2
	humo.emitting = false
	humo.local_coords = false
	var proceso := ParticleProcessMaterial.new()
	proceso.direction = Vector3(0, 1, 0)
	proceso.spread = 25.0
	proceso.initial_velocity_min = 0.4
	proceso.initial_velocity_max = 0.9
	proceso.gravity = Vector3(0, 0.5, 0)
	proceso.scale_min = 0.5
	proceso.scale_max = 1.0
	var curva := Curve.new()
	curva.add_point(Vector2(0, 0.3))
	curva.add_point(Vector2(1, 1.6))
	var tex := CurveTexture.new()
	tex.curve = curva
	proceso.scale_curve = tex
	proceso.color = Color(0.55, 0.55, 0.55, 0.45)
	humo.process_material = proceso
	var quad := QuadMesh.new()
	quad.size = Vector2(0.7, 0.7)
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	var g2 := GradientTexture2D.new()
	g2.gradient = grad
	g2.fill = GradientTexture2D.FILL_RADIAL
	g2.fill_from = Vector2(0.5, 0.5)
	g2.fill_to = Vector2(0.5, 0.0)
	m.albedo_texture = g2
	quad.material = m
	humo.draw_pass_1 = quad
	cuerpo.add_child(humo)


## Pone el blindaje de un nivel (y los anteriores). Estilo Mad Max: madera, chapa oxidada y pinchos.
## Se adapta al tamaño de cada modelo.
func blindar(nivel: int) -> void:
	blindaje = nivel
	if piezas_blindaje:
		piezas_blindaje.queue_free()
	piezas_blindaje = Node3D.new()
	add_child(piezas_blindaje)
	if nivel <= 0:
		return
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 99
	var madera := Atrezo.mat("madera_mueble", Color(0.85, 0.75, 0.62), 2.0)
	var oxido := Atrezo.color(Color(0.45, 0.27, 0.15), 0.85, 0.35)
	var hierro := Atrezo.color(Color(0.5, 0.5, 0.48), 0.6, 0.6)
	var clavo := Atrezo.color(Color(0.3, 0.3, 0.3), 0.5, 0.7)
	var largo: float = datos["largo"]
	var ancho: float = datos["ancho"]
	var suelo: float = datos["suelo"]
	var cristal: Array = datos["cristales"]
	var cintura: float = cristal[0].y
	var techo_y := _techo_y()
	var z_parabrisas: float = cristal[0].x
	var z_luneta: float = cristal[cristal.size() - 1].x
	var medio: float = ancho / 2.0 * datos["ancho_cristal"]
	# Tablas cruzadas en las ventanas de los lados y la de atrás
	var z_ini: float = cristal[1].x
	var z_fin: float = cristal[cristal.size() - 2].x
	for x in [-medio - 0.04, medio + 0.04]:
		for i in 3:
			var y := cintura + 0.1 + i * (techo_y - cintura - 0.15) / 3.0
			var t := Atrezo.caja(piezas_blindaje, Vector3(0.03, 0.09, z_fin - z_ini + 0.3), Vector3(x, y, (z_ini + z_fin) / 2.0), madera)
			t.rotation.x = rnd.randf_range(-0.12, 0.12)
	for i in 3:
		var t := Atrezo.caja(piezas_blindaje, Vector3(medio * 2.0 - 0.1, 0.09, 0.03), Vector3(0, cintura + 0.1 + i * 0.13, z_luneta + 0.04), madera)
		t.rotation.z = rnd.randf_range(-0.1, 0.1)
	# Rejilla de chapa con agujeros en el parabrisas (se ve a través)
	var arriba: Vector2 = cristal[1]
	var largo_parabrisas := Vector2(z_parabrisas, cintura).distance_to(arriba)
	var inclinacion := atan2(arriba.x - z_parabrisas, arriba.y - cintura)
	for i in 4:
		var barra := Atrezo.caja(piezas_blindaje, Vector3(0.03, largo_parabrisas, 0.02),
			Vector3(-medio * 0.7 + i * medio * 0.47, (cintura + arriba.y) / 2.0, (z_parabrisas + arriba.x) / 2.0 - 0.04), hierro)
		barra.rotation.x = inclinacion
	# Chapas oxidadas atornilladas en las puertas
	var alto_puerta := cintura - suelo - 0.1
	for x in [-ancho / 2.0 - 0.015, ancho / 2.0 + 0.015]:
		for z in [z_parabrisas + 0.45, (z_parabrisas + z_luneta) / 2.0 + 0.5]:
			var c := Atrezo.caja(piezas_blindaje, Vector3(0.03, alto_puerta, 0.9), Vector3(x, suelo + 0.05 + alto_puerta / 2.0, z), oxido)
			c.rotation.x = rnd.randf_range(-0.05, 0.05)
			for k in 4:
				Atrezo.caja(piezas_blindaje, Vector3(0.02, 0.025, 0.025), Vector3(x * 1.01, suelo + 0.12 + (k % 2) * (alto_puerta - 0.15), z - 0.38 + int(k / 2) * 0.76), clavo)
	# Rueda de repuesto en el techo
	Atrezo.cilindro(piezas_blindaje, 0.3, 0.3, 0.18, Vector3(0, techo_y + 0.14, (z_ini + z_fin) / 2.0), Atrezo.color(Color(0.05, 0.05, 0.05), 0.8))
	if nivel >= 2:
		# Ariete: tablones en cuña delante del coche, forrados de chapa y con pinchos
		var frente := -largo / 2.0
		for lado in [-1, 1]:
			var a := Atrezo.caja(piezas_blindaje, Vector3(ancho * 0.62, 0.35, 0.08), Vector3(lado * ancho * 0.25, suelo + 0.15, frente - 0.3), oxido)
			a.rotation.y = -lado * 0.55
		Atrezo.caja(piezas_blindaje, Vector3(ancho + 0.1, 0.12, 0.12), Vector3(0, suelo + 0.32, frente - 0.15), madera)
		for i in 7:
			var x := -ancho * 0.44 + i * ancho * 0.147
			var z := frente - 0.25 - (0.35 - absf(x) * 0.45)
			Atrezo.cilindro(piezas_blindaje, 0.0, 0.035, 0.28, Vector3(x, suelo + 0.15, z - 0.12), hierro, Vector3(-PI / 2, 0, 0), 6)


func _construir_interior() -> void:
	var interior := Node3D.new()
	cuerpo.add_child(interior)
	# Todo el interior está pensado para un coche "de referencia"; se mueve según el modelo
	# (el parabrisas de referencia empieza en z = -0.6 y a 0.85 de altura)
	var cristal: Array = datos["cristales"]
	var escala_ancho: float = datos["ancho"] / 1.7
	interior.position = Vector3(0, cristal[0].y - 0.85, cristal[0].x + 0.6)
	interior.scale = Vector3(escala_ancho, 1, 1)
	ojos = Vector3(-0.36 * escala_ancho, 1.27, 0.45) + interior.position
	var plastico := Atrezo.color(Color(0.13, 0.12, 0.11), 0.7)
	var tela := Atrezo.color(Color(0.22, 0.2, 0.18), 0.95)
	var cromo := Atrezo.color(Color(0.7, 0.7, 0.72), 0.25, 0.9)
	# Suelo y laterales por dentro (que no se vea la pintura de fuera)
	Atrezo.caja(interior, Vector3(1.5, 0.03, 1.55), Vector3(0, 0.84, 0.2), Atrezo.color(Color(0.12, 0.11, 0.1), 0.95))
	for x in [-0.72, 0.72]:
		Atrezo.caja(interior, Vector3(0.05, 0.2, 1.5), Vector3(x, 0.93, 0.2), plastico)
	# Asientos: conductor y copiloto
	for x in [-0.36, 0.36]:
		Atrezo.caja(interior, Vector3(0.5, 0.12, 0.5), Vector3(x, 0.92, 0.6), tela)
		Atrezo.caja(interior, Vector3(0.5, 0.42, 0.1), Vector3(x, 1.17, 0.86), tela, Vector3(-0.18, 0, 0))
		Atrezo.caja(interior, Vector3(0.26, 0.14, 0.08), Vector3(x, 1.35, 0.9), tela, Vector3(-0.18, 0, 0))
	# Salpicadero
	Atrezo.caja(interior, Vector3(1.42, 0.2, 0.38), Vector3(0, 0.96, -0.42), plastico)
	Atrezo.caja(interior, Vector3(1.42, 0.05, 0.3), Vector3(0, 1.07, -0.48), plastico, Vector3(-0.25, 0, 0))
	# Relojes (se iluminan al conducir) con la aguja del velocímetro
	luz_relojes = StandardMaterial3D.new()
	luz_relojes.albedo_color = Color(0.85, 0.83, 0.75)
	luz_relojes.emission_enabled = true
	luz_relojes.emission = Color(0.45, 0.85, 0.55)
	luz_relojes.emission_energy_multiplier = 0.0
	var relojes := Node3D.new()
	relojes.position = Vector3(-0.36, 1.03, -0.23)
	relojes.rotation.x = 0.35
	interior.add_child(relojes)
	Atrezo.caja(relojes, Vector3(0.36, 0.14, 0.04), Vector3(0, 0, -0.01), plastico)
	for x in [-0.08, 0.08]:
		Atrezo.cilindro(relojes, 0.055, 0.055, 0.01, Vector3(x, 0, 0.012), luz_relojes, Vector3(PI / 2, 0, 0))
	aguja = Node3D.new()
	aguja.position = Vector3(-0.08, 0, 0.02)
	relojes.add_child(aguja)
	Atrezo.caja(aguja, Vector3(0.005, 0.045, 0.004), Vector3(0, 0.022, 0), Atrezo.color(Color(0.9, 0.25, 0.1), 0.5))
	# Columna y volante (un aro con tres radios)
	var soporte := Node3D.new()
	soporte.position = Vector3(-0.36, 0.99, -0.16)
	soporte.rotation.x = 1.1  # inclinado hacia el conductor
	interior.add_child(soporte)
	Atrezo.cilindro(soporte, 0.03, 0.035, 0.25, Vector3(0, -0.13, 0), plastico)
	volante = Node3D.new()
	soporte.add_child(volante)
	var aro := MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = 0.15
	toro.outer_radius = 0.178
	toro.rings = 32
	toro.ring_segments = 10
	aro.mesh = toro
	aro.material_override = Atrezo.color(Color(0.05, 0.05, 0.05), 0.55)
	volante.add_child(aro)
	Atrezo.cilindro(volante, 0.045, 0.05, 0.04, Vector3.ZERO, plastico)
	for angulo in [0.0, 2.2, -2.2]:
		var radio := Node3D.new()
		radio.rotation.y = angulo
		volante.add_child(radio)
		Atrezo.caja(radio, Vector3(0.03, 0.015, 0.12), Vector3(0, 0, 0.09), plastico)
	Atrezo.caja(volante, Vector3(0.02, 0.012, 0.03), Vector3(0, 0.01, -0.15), cromo)  # marca de arriba
	# Retrovisor
	Atrezo.caja(interior, Vector3(0.22, 0.07, 0.03), Vector3(0, 1.34, -0.5), plastico, Vector3(0.1, 0, 0))
	Atrezo.caja(interior, Vector3(0.2, 0.055, 0.005), Vector3(0, 1.34, -0.484), cromo, Vector3(0.1, 0, 0))
	# Palanca de cambios
	Atrezo.cilindro(interior, 0.01, 0.012, 0.14, Vector3(0, 0.92, 0.1), cromo)
	Atrezo.caja(interior, Vector3(0.04, 0.045, 0.04), Vector3(0, 0.99, 0.1), plastico)
	# Techo por dentro (tapizado claro)
	var techo_a: Vector2 = cristal[1]
	var techo_b: Vector2 = cristal[cristal.size() - 2]
	var ancho_techo: float = datos["ancho"] * datos["ancho_cristal"] / escala_ancho - 0.2
	Atrezo.caja(interior, Vector3(ancho_techo, 0.02, absf(techo_b.x - techo_a.x) - 0.15), Vector3(0, _techo_y() - 0.05 - interior.position.y, (techo_a.x + techo_b.x) / 2.0 - interior.position.z), Atrezo.color(Color(0.55, 0.52, 0.47), 0.95))
	# Luz suave de cabina para que por dentro no se vea todo negro
	luz_cabina = OmniLight3D.new()
	luz_cabina.position = Vector3(0, 1.2, 0.1)
	luz_cabina.omni_range = 1.3
	luz_cabina.light_color = Color(1.0, 0.95, 0.88)
	luz_cabina.light_specular = 0.1
	luz_cabina.visible = false
	interior.add_child(luz_cabina)


## Al conducir en primera persona los cristales se vuelven casi transparentes (desde fuera, oscuros).
func vista_interior(si: bool) -> void:
	if desde_dentro == si:
		return
	desde_dentro = si
	_actualizar_estado()
	# Con las puertas cerradas el motor llega apagado: sin agudos (y el cambio es suave)
	if _snd_motor and is_inside_tree():
		create_tween().tween_method(func(c: float) -> void: EfectosFisica.corte_de_canal(CANAL, c),
			CORTE_FUERA if si else CORTE_DENTRO, CORTE_DENTRO if si else CORTE_FUERA, 0.35)
