extends CharacterBody3D
## BICI ELÉCTRICA (con la que empieza la historia): ruedas gordas, cuadro verde oliva y batería.
## Con E te subes y te bajas; W acelera (pedaleas con ayuda del motor), S frena, A/D giran.
## La batería se gasta con los metros que recorres. Sin batería se para y hay que bajarse.
## Hace muy poco ruido (los infectados casi no la oyen).

const VELOCIDAD_MAX := 8.5  # m/s (unos 30 km/h)
const ACELERACION := 4.0
const FRENADA := 9.0
const ROCE := 1.5
const GIRO := 2.4
## Una batería llena dura unos 21 minutos pedaleando (solo gasta mientras pedaleas con el motor)
const SEGUNDOS_BATERIA := 21.0 * 60.0
## Sin motor (la clásica siempre, la eléctrica sin batería) se va a pierna: unos 15 km/h como mucho
const VELOCIDAD_PIERNAS := 4.2
## Colores de cuadro creíbles (cada bici elige uno al azar con su semilla, y lo varía un poco)
const COLORES := [
	Color(0.35, 0.39, 0.2), Color(0.17, 0.17, 0.18), Color(0.78, 0.76, 0.7), Color(0.14, 0.2, 0.36),
	Color(0.55, 0.12, 0.1), Color(0.12, 0.38, 0.38), Color(0.75, 0.38, 0.1), Color(0.6, 0.62, 0.64),
	Color(0.72, 0.58, 0.18), Color(0.38, 0.1, 0.14), Color(0.42, 0.6, 0.74), Color(0.13, 0.28, 0.17),
]

const Atrezo = preload("res://scripts/3d/atrezo.gd")
const EstiloLuces = preload("res://scripts/3d/estilo_luces.gd")
const EfectosFisica = preload("res://scripts/3d/efectos_fisica.gd")
const SuavizadoVisual = preload("res://scripts/3d/suavizado_visual.gd")
const Atropello := preload("res://scripts/3d/vehiculos/atropello.gd")
const ChoqueSuave := preload("res://scripts/3d/vehiculos/choque_suave.gd")
const MASA_BICI := 20.0
const BiciHD = preload("res://scripts/3d/bici_hd.gd")
const BiciPanel = preload("res://scripts/3d/bici_panel.gd")
const BiciJunta = preload("res://scripts/3d/bici_junta.gd")

# ---- Física nueva (ver Fisica.on("bici"))
const BATALLA := 1.13  # distancia entre ruedas (m)
const AGARRE := 11.0  # ruedas gordas: agarran bastante
const G := 9.8
const Agua = preload("res://scripts/3d/agua.gd")
const AGUA_TOPE := 0.4  # más honda que esto (m), la bici no entra
var _reloj_agua := 0.0  # para no salpicar en cada fotograma
var vel := Vector3.ZERO  # velocidad real en el mundo
var giro_vel := 0.0
var angulo_ruedas := 0.0
var inclinacion := Vector2.ZERO  # (ángulo, velocidad) de la inclinación lateral (muelle)
var cabeceo := Vector2.ZERO
var deslizamiento := 0.0
var _girar_antes := 0.0
var _contra := 0.0  # contramanillar: al empezar a girar, la bici se va un instante al otro lado
var _tambaleo := 0.0  # tras un golpe, la bici se tambalea un poco
var _usaba_vieja := true
var _espera_golpe := 0.0
var _vlon_antes := 0.0
var _snd_rueda_libre: AudioStreamPlayer3D
var _snd_cadena: AudioStreamPlayer3D
var _snd_motor: AudioStreamPlayer3D
var _snd_ruedas: AudioStreamPlayer3D
var _snd_viento: AudioStreamPlayer3D
var _snd_derrape: AudioStreamPlayer3D
var _frenaba := false
## Lo pone subir_bajar.gd: la bici frena sola para que te bajes.
var freno_forzado := false
## 0: de pie · 1 o -1: tirada en el suelo hacia un lado (si te tiras en marcha)
var tumbada := 0.0
var _caida_vel := 0.0
var _sono_caida := false

var conducido := false
var remota := false  # (online) la lleva otro jugador: aquí solo se dibuja por donde él dice
var _meta := Vector3.ZERO
var _meta_giro := Vector3.ZERO
var _meta_t := 0.0  # segundos desde su último aviso
var _pedalea_otro := 0.0
var _montada_otro := false
var velocidad := 0.0
var giro_manillar := 0.0
var bateria := 100.0
## "ebike" (eléctrica) o "clasica" (sin motor ni batería). Se pone antes de añadirla al mundo.
var tipo := "ebike"
## Color del cuadro y cuánto desgaste tiene (0 nueva, 1 muy gastada). Ver bici_hd.gd.
var color_cuadro := Color(0.35, 0.39, 0.2)
var desgaste := 0.6
## Apoyada contra una pared o valla: ángulo de inclinación (+ = hacia la izquierda). 0 = de pie.
var apoyada := 0.0
var factor_luz := 0.0
var manillar: Node3D
var ruedas: Array[Node3D] = []
var bielas: Node3D  # pedales (giran al pedalear)
var faro: SpotLight3D
var luz_faro: StandardMaterial3D
var fase_pedal := 0.0
var cadena_salida := false  # en falso: los pedales giran y no empujan (tecla R: ponerla)
var _cadena_caida: Node3D
## Centro del puño derecho en coordenadas de "manillar" (el izquierdo, con x negativa).
## Lo usan la pose del ciclista (jugador_3d.gd) y los brazos en primera persona (mundo_3d.gd).
var puno_manillar := Vector3(0.3, 0.14, 0.06)
## Pedal derecho en coordenadas de su biela (el izquierdo, con x negativa).
var pedal_biela := Vector3(0.16, -0.17, 0)
var _cuerpo: Node3D
var _pedales: Array[Node3D] = []  # (solo bici nueva) se quedan planos mientras giran las bielas
var _panel := {}  # (solo la eléctrica) pantalla de batería, LED y batería trasera: ver bici_panel.gd
var ojos := Vector3(0, 1.5, 0.02)  # dónde van los ojos del ciclista (primera persona)
var sin_bateria_avisado := false

# ---- Suelo (interruptor "bici_suelo"): qué pisa la bici cambia el traqueteo y el ruido de las ruedas
## Rugosidad del suelo, suavizada: 0 liso (asfalto, vereda, piso de casa) · 1 áspero (pasto, tierra, grava).
## La usa la cámara en primera persona (mundo_3d.gd) para temblar menos en lo liso.
var rugosidad := 1.0
var _rugosidad_obj := 1.0
var _suelo := "tierra"  # "asfalto", "tierra", "grava" o "pasto" (para el sonido)
var _suelo_tono := 1.0  # barro más grave, arena un poco más aguda
var _espera_suelo := 0.0
var _a_lon_suave := 0.0
const SUELOS_RUEDA := ["asfalto", "tierra", "grava", "pasto"]
## Volumen de cada suelo (el pasto y la grava suenan un poco más que el siseo del asfalto) y tono base.
const VOL_SUELO := {"asfalto": 0.75, "tierra": 1.0, "grava": 0.9, "pasto": 0.85}
const TONO_SUELO := {"asfalto": 1.0, "tierra": 1.0, "grava": 1.15, "pasto": 1.05}
var _snd_suelo := {}  # suelo → bucle (se crean al subirse, con los demás)
var _peso_suelo := {"asfalto": 0.0, "tierra": 1.0, "grava": 0.0, "pasto": 0.0}
var _vaiven_vol := 1.0
var _vaiven_tono := 1.0
var _vaiven_vol_obj := 1.0
var _vaiven_tono_obj := 1.0
var _espera_vaiven := 0.0
var _espera_piedrita := 3.0


func _ready() -> void:
	SuavizadoVisual.poner(self)  # sin tirones en pantallas de 120 Hz
	add_to_group("interactuables")
	add_to_group("bicis")
	collision_layer = 1
	collision_mask = 1 | 4 | 16 | 64  # (4: vallas y ventanas, antes las atravesaba; 64: la orilla del agua)
	_forma = CollisionShape3D.new()
	add_child(_forma)
	_poner_forma()
	if tipo == "clasica":
		bateria = 0.0
	_construir_modelo()
	bielas.rotation.x = -fase_pedal
	_nivelar_pedales()


## La caja de siempre o la forma que resbala (interruptor "choques_suaves").
var _forma: CollisionShape3D
var _alza := 0.0  # lo que sube por encima de un bordillo
var _encajada := {}  # último sitio libre (choque_suave.gd)


func _poner_forma() -> void:
	var suave := Fisica.on("choques_suaves")
	if _forma.shape != null and (_forma.shape is ConvexPolygonShape3D) == suave:
		return
	if suave:
		_forma.shape = ChoqueSuave.forma_bici()
		_forma.position.y = 0.0
	else:
		var caja := BoxShape3D.new()
		caja.size = Vector3(0.55, 1.1, 1.8)
		_forma.shape = caja
		_forma.position.y = 0.6


## Altura del suelo bajo la bici, más el bordillo o la madera que esté pisando alguna rueda.
func _altura_ruedas(delta: float) -> float:
	var suelo: float = MundoVivo.altura(global_position - Vector3.UP * _alza)
	var sube := 0.0
	if Fisica.on("choques_suaves") and (conducido or _alza > 0.0):
		var atras := global_transform.basis.z
		sube = ChoqueSuave.escalon(self, [global_position - atras * 0.8, global_position, global_position + atras * 0.6], suelo)
	_alza = lerpf(_alza, sube, 1.0 - exp(-(18.0 if sube > _alza else 9.0) * delta))
	if _alza < 0.004 and sube == 0.0:
		_alza = 0.0
	return suelo + _alza


## Los sonidos se crean la primera vez que alguien se sube (hay muchas bicis tiradas por el mapa).
func _crear_sonidos() -> void:
	# Todo va por un canal propio, sin agudos y más bajo: la bici se oye de fondo
	var canal := EfectosFisica.canal_con_filtro(&"Bici", 3000.0, -3.0)
	_snd_rueda_libre = EfectosFisica.crear_bucle(self, "rueda_libre", 15.0, canal)
	_snd_cadena = EfectosFisica.crear_bucle(self, "cadena", 12.0, canal)
	_snd_motor = EfectosFisica.crear_bucle(self, "motor_ebike", 12.0, canal)
	_snd_ruedas = EfectosFisica.crear_bucle(self, "rodadura_bici", 15.0, canal)
	_snd_viento = EfectosFisica.crear_bucle(self, "viento", 8.0, canal)
	_snd_derrape = EfectosFisica.crear_bucle(self, "derrape", 25.0, canal)
	for nombre in SUELOS_RUEDA:
		_snd_suelo[nombre] = EfectosFisica.crear_bucle_de(self, "res://assets/audio/mundo/bici/rueda_%s.wav" % nombre, 12.0, canal)


## ¿Empuja el motor? (la clásica nunca; la eléctrica mientras le quede batería)
func tiene_motor() -> bool:
	return tipo == "ebike" and bateria > 0.0


# Lo mismo que ofrecen los vehículos, para enchufes y paneles (scripts/3d/energia/)
var energia: float:
	get:
		return bateria
	set(v):
		bateria = clampf(v, 0.0, 100.0)
var energia_max := 100.0


func tipo_energia() -> String:
	return "electrica" if tipo == "ebike" else ""


## Mete carga. Devuelve la que ha entrado.
func cargar_energia(cuanto: float) -> float:
	if tipo != "ebike":
		return 0.0
	var entra := clampf(cuanto, 0.0, 100.0 - bateria)
	bateria += entra
	if bateria > 1.0:
		sin_bateria_avisado = false
	return entra


## Un color de cuadro al azar de la paleta, variado un poco (mismo rnd = mismo color).
static func color_al_azar(rnd: RandomNumberGenerator) -> Color:
	var c: Color = COLORES[rnd.randi() % COLORES.size()]
	c = Color.from_hsv(wrapf(c.h + rnd.randf_range(-0.02, 0.02), 0.0, 1.0), clampf(c.s * rnd.randf_range(0.85, 1.1), 0.0, 1.0), clampf(c.v * rnd.randf_range(0.88, 1.08), 0.1, 0.9))
	return c


## Apoyarla contra una pared (ángulo en radianes, + = se apoya por su izquierda).
func apoyar(angulo: float) -> void:
	apoyada = angulo
	rotation.z = angulo
	inclinacion = Vector2(angulo, 0.0)


## Dejarla tirada en el suelo ya caída (sin ruido). lado: 1 izquierda, -1 derecha.
func tirar_quieta(lado: float) -> void:
	tumbada = signf(lado) if lado != 0.0 else 1.0
	rotation.z = tumbada * 1.38
	_caida_vel = 0.0
	_sono_caida = true


func texto_accion() -> String:
	if tipo == "clasica":
		return "get on the bike"
	return "get on the bike (battery %d%%)" % roundi(bateria) if bateria > 0.5 else "get on the bike (no battery: it won't go)"


## Para las pistas de teclas del HUD nuevo (scripts/hud/pistas_teclas.gd).
func pistas_accion() -> Array:
	var p := {"accion": "interactuar", "texto": "Get on bike"}
	if tipo != "clasica":
		p["detalle"] = "battery %d%%" % roundi(bateria) if bateria > 0.5 else "no battery · slow"
	if not cadena_salida:
		return [p]
	return [p, {"accion": "reparar", "texto": "Put the chain back"}]


# --- La cadena (VH-08) ----------------------------------------------------------

## Se sale por un golpe o por gastada. callada: ya estaba así (abandonada o al cargar).
func sacar_cadena(callada := false) -> void:
	if cadena_salida or not Fisica.on("cadena"):
		return
	cadena_salida = true
	_ver_cadena()
	if callada:
		return
	EfectosFisica.de(self).sonar("cadena_salta", global_position + Vector3(0, 0.4, 0), 0.9, randf_range(0.95, 1.05))
	if conducido:
		get_tree().current_scene.mostrar_mensaje("The chain came off! Get off and put it back [%s]" % _tecla("reparar"), 3.5)


func poner_cadena() -> void:
	cadena_salida = false
	_ver_cadena()


func _tecla(accion: String) -> String:
	for e in InputMap.action_get_events(accion):
		if e is InputEventKey:
			return OS.get_keycode_string(e.physical_keycode if e.physical_keycode else e.keycode)
	return "R"


## Tecla R junto a la bici (mundo_3d.gd). true = había algo que hacer.
func usar_segundo(mundo: Node3D) -> bool:
	if not cadena_salida or conducido:
		return false
	mundo.empezar_tarea(self, "PUTTING THE CHAIN BACK", 3.0, func():
		poner_cadena()
		Red.extra.bicis.cadena_puesta(self)
		EfectosFisica.de(self).sonar("cadena_pone", global_position, 0.9, 1.0)
		mundo.mostrar_mensaje("Chain's back on. Greasy hands, free wheels", 2.5))
	mundo.tarea["gesto"] = func():
		mundo.jugador.gesto_mano = 0.5
		EfectosFisica.de(self).sonar("cadena_salta", global_position, 0.3, randf_range(1.2, 1.4))
	return true


## Oculta la cadena puesta y muestra la que cuelga del plato (solo en la bici nueva).
func _ver_cadena() -> void:
	if _cuerpo == null or not (Ajustes.bici_hd and ResourceLoader.exists(BiciHD.ruta(tipo))):
		return
	BiciJunta.despertar(self)  # (aparcada se dibuja una copia unida, con la cadena puesta)
	BiciHD.ocultar_cadena(_cuerpo, cadena_salida, desgaste)
	if cadena_salida and _cadena_caida == null:
		_cadena_caida = (load("res://assets/vehiculos/averias/cadena_caida.glb") as PackedScene).instantiate()
		_cuerpo.add_child(_cadena_caida)
		for mi in _cadena_caida.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = BiciHD.material_cadena(desgaste)
			mi.visibility_range_end = 40.0
	if not cadena_salida:
		if _cadena_caida:
			_cuerpo.remove_child(_cadena_caida)
			_cadena_caida.queue_free()
			_cadena_caida = null
		if _dormida:
			BiciJunta.dormir(self)


## Para elegir qué usar con E (mundo_3d.gd): la distancia al BORDE de la bici, no a su centro. Si no,
## por delante o por detrás (o con la bici tirada, del lado del sillín) nunca te acercabas lo bastante:
## la bici mide 1,8 m de largo y solo dejaba subirse de costado. (+0,3: que no le gane a lo que está al lado)
func distancia_uso(p: Vector3) -> float:
	var centro := Vector2(global_position.x, global_position.z)
	if not Fisica.on("bici_suelo"):
		return Vector2(p.x, p.z).distance_to(centro)
	var l := to_local(p)
	var dentro := Vector3(clampf(l.x, -0.3, 0.3), clampf(l.y, 0.0, 1.15), clampf(l.z, -0.9, 0.9))
	var borde := to_global(dentro)
	return Vector2(p.x - borde.x, p.z - borde.z).length() + 0.3


func usar(principal) -> void:
	principal.subir_bajar.subir_a_bici(self)


var _dormida := false
var _quieta := 0.0  # segundos seguidos parada y sin nadie
var _como_estaba := []

## Estacionada (interruptor "calculo_fino"): a los 3 s quieta deja de calcular. Si la montan, la empujan,
## la tumban, la mueven, la cargan o le cambian algo, despierta en ese mismo paso.
func _duerme(delta: float) -> bool:
	if conducido or freno_forzado or vel != Vector3.ZERO or velocidad != 0.0 or not Fisica.on("bici") \
			or not Ajustes.con_ahorro("calculo_fino"):
		_quieta = 0.0
	else:
		_quieta += delta
	if _dormida:
		if _quieta > 0.0 and _como_estaba == [global_transform, tumbada, apoyada, bateria]:
			return true
		_quieta = 0.0
	var toca := _quieta > 3.0
	if toca:
		_como_estaba = [global_transform, tumbada, apoyada, bateria]
	if toca != _dormida:
		_dormida = toca
		SuavizadoVisual.de(self).descansar(toca)
		if toca:
			BiciJunta.dormir(self)  # aparcada: se dibuja de una pieza
		else:
			BiciJunta.despertar(self)
	return toca


# ------------------------------------------------------------------ la lleva otro (scripts/red/red_bicis.gd)

func llevar_otro(si: bool) -> void:
	if si == remota:
		return
	remota = si
	_montada_otro = false
	vel = Vector3.ZERO
	velocidad = 0.0
	inclinacion = Vector2.ZERO
	cabeceo = Vector2.ZERO
	giro_manillar = 0.0
	factor_luz = 0.0
	if si:
		remove_from_group("interactuables")
		tumbada = 0.0
		apoyada = 0.0
		_quieta = 0.0
		if _dormida:
			_dormida = false
			SuavizadoVisual.de(self).descansar(false)
		BiciJunta.despertar(self)  # aparcada se dibuja de una pieza: rodando hacen falta las sueltas
	else:
		add_to_group("interactuables")
		faro.visible = false
		luz_faro.emission_energy_multiplier = 0.0
		BiciPanel.actualizar(_panel, false, bateria)


func de_red(pos: Vector3, giro: Vector3, v: Vector3, rapidez: float, manillar_: float, fase: float, luz: float,
		carga: float, pedalea: bool, frena: bool, montada: bool) -> void:
	if not remota:
		return
	_meta = pos
	_meta_giro = giro
	_meta_t = 0.0
	vel = v
	velocidad = rapidez
	giro_manillar = manillar_
	fase_pedal = lerp_angle(fase_pedal, fase, 0.5)
	factor_luz = luz
	bateria = carga
	_pedalea_otro = 1.0 if pedalea else (-1.0 if frena else 0.0)
	_montada_otro = montada


func _ajena(delta: float) -> void:
	_meta_t += delta
	var va := _meta + vel * minf(_meta_t, 0.3)
	var k := 1.0 - exp(-14.0 * delta)
	global_position = va if global_position.distance_to(va) > 6.0 else global_position.lerp(va, k)
	rotation = Vector3(lerp_angle(rotation.x, _meta_giro.x, k), lerp_angle(rotation.y, _meta_giro.y, k),
			lerp_angle(rotation.z, _meta_giro.z, k))
	for r in ruedas:
		r.rotate_object_local(Vector3.UP, velocidad * delta / 0.36)
	manillar.rotation.y = lerpf(manillar.rotation.y, giro_manillar, k)
	if _pedalea_otro > 0.0:
		fase_pedal += delta * 11.0 if cadena_salida else absf(velocidad) * delta * 1.6
	bielas.rotation.x = -fase_pedal
	_nivelar_pedales()
	var encendido := _montada_otro and factor_luz > 0.1 and (bateria > 0.0 or tipo == "clasica")
	faro.visible = encendido
	luz_faro.emission_energy_multiplier = 3.0 if encendido else 0.0
	BiciPanel.actualizar(_panel, _montada_otro, bateria)
	# Los sonidos y el suelo miran "conducido": aquí la conduce otro, así que se lo presto solo para esa cuenta
	conducido = _montada_otro
	_mirar_suelo(delta)
	_sonidos(delta, 0.0 if cadena_salida and _pedalea_otro > 0.0 else _pedalea_otro)
	conducido = false


func _physics_process(delta: float) -> void:
	if remota:
		_ajena(delta)
		return
	if _duerme(delta):
		return
	_espera_golpe -= delta
	_mirar_suelo(delta)
	if Fisica.on("bici"):
		_fisica_nueva(delta)
		return
	if not _usaba_vieja:
		_usaba_vieja = true
		velocidad = vel.dot(-global_transform.basis.z)
		motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
		rotation.x = 0.0
	_fisica_vieja(delta)
	_sonidos(delta, 0.0)


## AGUA (26/12/2026): la bici no anda por debajo del agua. En lo bajito frena y salpica; donde el agua
## pasa de AGUA_TOPE no avanza más (volver hacia la orilla sí se puede siempre).
func _agua_para(antes: Vector3, delta: float) -> void:
	var agua := Agua.de(self)
	if agua == null:
		return
	var sitio: Vector2 = agua.en(global_position)
	var hondo := sitio.x
	if hondo <= 0.03:
		return
	var rapidez := vel.length() if Fisica.on("bici") else absf(velocidad)
	if hondo > AGUA_TOPE and hondo > agua.en(antes).x:
		global_position.x = antes.x
		global_position.z = antes.z
		if rapidez > 1.5:
			agua.salpicar(antes, 1.0, sitio.x + sitio.y, true)
		vel = Vector3.ZERO
		velocidad = 0.0
		return
	# El agua frena más cuanto más honda
	var freno := maxf(1.0 - hondo * 5.0 * delta, 0.0)
	vel *= freno
	velocidad *= freno
	_reloj_agua -= delta
	if rapidez > 0.8 and _reloj_agua <= 0.0:
		_reloj_agua = 0.35
		agua.salpicar(global_position, clampf(rapidez / 7.0, 0.2, 0.8), sitio.x + sitio.y, rapidez > 2.0)


## FÍSICA VIEJA (la de antes, para comparar con U).
func _fisica_vieja(delta: float) -> void:
	var acelerar := 0.0
	var girar := 0.0
	if conducido:
		acelerar = Input.get_axis("mover_abajo", "mover_arriba")
		girar = Input.get_axis("mover_derecha", "mover_izquierda")
	if freno_forzado:
		acelerar = -1.0 if velocidad > 0.3 else 0.0
	var tope := VELOCIDAD_MAX if tiene_motor() else VELOCIDAD_PIERNAS
	if not tiene_motor():
		acelerar = minf(acelerar, 0.0) if acelerar < 0.0 else acelerar * 0.5  # a pierna: cuesta más
	if cadena_salida and acelerar > 0.0:
		acelerar = 0.0
	if acelerar > 0.0:
		velocidad += ACELERACION * acelerar * delta * (0.5 if Fisica.on("vehiculos_suaves") else 1.0)
	elif acelerar < 0.0:
		velocidad -= FRENADA * delta if velocidad > 0.0 else 1.5 * delta
	else:
		velocidad = move_toward(velocidad, 0.0, ROCE * delta)
	velocidad = clampf(velocidad, -1.5, tope)
	giro_manillar = lerpf(giro_manillar, girar * 0.45, 1.0 - exp(-8.0 * delta))
	rotation.y += giro_manillar * GIRO * clampf(velocidad / 3.0, -1.0, 1.0) * delta
	velocity = -global_transform.basis.z * velocidad
	velocity.y = 0.0
	var antes_del_agua := global_position
	move_and_slide()
	_agua_para(antes_del_agua, delta)
	global_position.y = MundoVivo.altura(global_position)
	MundoVivo.inclinar(self, delta)
	for i in get_slide_collision_count():
		var otro := get_slide_collision(i).get_collider()
		if otro and otro.is_in_group("enemigos") and absf(velocidad) > 3.0:
			otro.recibir_golpe(absf(velocidad) * 3.0, global_position)
		velocidad *= 0.5
	_gastar_bateria(delta, acelerar)
	_animar(delta)


## FÍSICA NUEVA de la bici:
##  - Mismo "modelo de bicicleta" que el coche: giro = v · tan(manillar) / distancia entre ruedas.
##  - Inclinación de verdad: la que equilibra la curva, ángulo = atan(v · giro / g),
##    con un muelle (se pasa un poquito) y un contramanillar al empezar a girar.
##  - Las pedaladas empujan a golpes (dos por vuelta de bielas) con ayuda del motor.
##  - Inercia: rueda sola cuesta abajo... y en llano se para poco a poco.
##  - Roces: contra una pared de lado se desliza; de frente rebota y se tambalea.
func _fisica_nueva(delta: float) -> void:
	if _usaba_vieja:
		_usaba_vieja = false
		vel = -global_transform.basis.z * velocidad
		motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
		wall_min_slide_angle = 0.0
	var acelerar := 0.0
	var girar := 0.0
	if conducido:
		acelerar = Input.get_axis("mover_abajo", "mover_arriba")
		girar = Input.get_axis("mover_derecha", "mover_izquierda")
	if freno_forzado:  # frenando para bajarse (subir_bajar.gd): firme pero sin clavarlo
		acelerar = -0.6 if velocidad > 0.3 else 0.0
		girar *= 0.5
	var tope := VELOCIDAD_MAX if tiene_motor() else VELOCIDAD_PIERNAS
	if not tiene_motor():
		acelerar = minf(acelerar, 0.0) if acelerar < 0.0 else acelerar * 0.6  # sin motor: solo piernas
	if acelerar > 0.0:
		if cadena_salida:
			acelerar = 0.0
		elif Fisica.on("cadena") and velocidad > 2.0 and randf() < desgaste * maxf(rugosidad, 0.3) * 0.004 * delta:
			sacar_cadena()
	var adelante := -global_transform.basis.z
	var derecha := global_transform.basis.x
	var v_lon := vel.dot(adelante)
	var v_lat := vel.dot(derecha)
	var rapidez := absf(v_lon)
	# Pedaladas: dos empujones por vuelta de bielas
	var a_lon := 0.0
	if acelerar > 0.0:
		var x := clampf(v_lon / tope, 0.0, 1.1)
		var empujon := 0.75 + 0.5 * absf(sin(fase_pedal))
		var lenta := 0.6 if Fisica.on("vehiculos_suaves") else 1.0  # tarda mucho más en agarrar velocidad
		a_lon += ACELERACION * 1.25 * acelerar * empujon * clampf(1.0 - x * x, 0.0, 1.0) * Fisica.suavidad_arranque(x) * lenta
	elif acelerar < 0.0:
		if v_lon > 0.3:
			a_lon -= FRENADA * -acelerar
		else:
			a_lon -= 1.2 * -acelerar * clampf(1.0 + v_lon / 1.5, 0.0, 1.0)  # empujar hacia atrás con los pies
	var resistencia := 0.18 + 0.006 * v_lon * v_lon  # rueda gorda + aire
	if not conducido:
		resistencia += 4.0
	if tumbada != 0.0:
		resistencia += 5.0  # tirada, se arrastra por el suelo
	var signo := signf(v_lon)
	v_lon += a_lon * delta
	v_lon -= signf(v_lon) * minf(resistencia * delta, absf(v_lon))
	if acelerar < 0.0 and signo > 0.0 and v_lon < 0.0:
		v_lon = 0.0
	v_lon = clampf(v_lon, -1.5, maxf(tope, absf(v_lon) * 0.98) + 0.5)  # (si se acaba la batería, frena poco a poco)
	# Manillar: más giro despacio, menos deprisa
	var max_angulo := deg_to_rad(lerpf(30.0, 9.0, clampf(rapidez / VELOCIDAD_MAX, 0.0, 1.0)))
	if Fisica.on("vehiculos_suaves"):
		# Muy despacio dobla muchísimo; rápido, poquito (la curva baja rápido al principio)
		max_angulo = deg_to_rad(lerpf(42.0, 4.5, pow(clampf(rapidez / VELOCIDAD_MAX, 0.0, 1.0), 0.6)))
	angulo_ruedas = move_toward(angulo_ruedas, girar * max_angulo, 3.2 * delta)
	if girar != 0.0 and _girar_antes == 0.0 and rapidez > 2.0:
		_contra = -signf(girar) * 0.05  # contramanillar
	_girar_antes = girar
	_contra = move_toward(_contra, 0.0, 0.5 * delta)
	var giro_obj := v_lon * tan(angulo_ruedas) / BATALLA
	var hielo := Nevada.agarre(global_position + Vector3.UP * 0.1)  # nieve y hielo
	var a_lat_max := 4.5 if Fisica.on("vehiculos_suaves") else 7.5  # rápido no se puede cerrar tanto la curva
	if absf(v_lon * giro_obj) > a_lat_max and rapidez > 0.1:
		giro_obj = signf(giro_obj) * a_lat_max / rapidez
	giro_vel = lerpf(giro_vel, giro_obj, 1.0 - exp(-9.0 * delta))
	rotation.y += giro_vel * delta
	giro_manillar = angulo_ruedas  # se ve en el manillar y en la cámara
	var suave := Fisica.on("choques_suaves")
	_poner_forma()
	if suave and conducido and v_lon > 1.0:
		var ve := ChoqueSuave.adelante(self, -global_transform.basis.z * v_lon, 0.7, 13.0)
		if not ve.is_empty():
			v_lon = minf(v_lon, maxf(ve.tope, v_lon - 13.0 * delta))
			# El morro se endereza solo, salvo que estés girando para el otro lado
			if ve.giro != 0.0 and (girar == 0.0 or signf(girar) == signf(ve.giro)):
				rotation.y += clampf(ve.giro, -2.6 * delta, 2.6 * delta)
	# Agarre lateral
	var en_mundo := adelante * v_lon + derecha * v_lat
	adelante = -global_transform.basis.z
	derecha = global_transform.basis.x
	v_lon = en_mundo.dot(adelante)
	v_lat = en_mundo.dot(derecha) * exp(-AGARRE * hielo * delta)
	vel = adelante * v_lon + derecha * v_lat
	vel.y = 0.0
	if not conducido and vel.length() < 0.03:
		vel = Vector3.ZERO
		velocidad = 0.0
		_postura(delta, 0.0)
		_animar_nueva(delta)
		_sonidos(delta, 0.0)
		return
	var previa := vel
	velocity = vel
	var antes_del_agua := global_position
	move_and_slide()
	_agua_para(antes_del_agua, delta)
	global_position.y = _altura_ruedas(delta)
	MundoVivo.inclinar(self, delta)
	_choques_nuevos(previa)
	if suave and conducido:
		ChoqueSuave.sacar_de_dentro(self, _encajada, delta)
	velocidad = vel.dot(-global_transform.basis.z)
	deslizamiento = smoothstep(0.8, 3.0, absf(v_lat))
	if deslizamiento > 0.2:
		var ef := EfectosFisica.de(self)
		if ef:
			ef.marcar(get_instance_id() * 8, global_position + global_transform.basis.z * 0.55, derecha, 0.12, deslizamiento * 0.7)
	_gastar_bateria(delta, acelerar)
	var a_lon_real := (velocidad - _vlon_antes) / maxf(delta, 0.001)
	_vlon_antes = velocidad
	_postura(delta, a_lon_real)
	_animar_nueva(delta)
	_sonidos(delta, acelerar)
	if conducido:
		var ef2 := EfectosFisica.de(self)
		if ef2:
			ef2.pedir_fov(clampf((rapidez - 2.0) / 7.0, 0.0, 1.0) * 6.0)


func _choques_nuevos(previa: Vector3) -> void:
	var ef := EfectosFisica.de(self)
	var hecho := false
	for i in get_slide_collision_count():
		var choque := get_slide_collision(i)
		var otro := choque.get_collider()
		var n := choque.get_normal()
		n.y = 0.0
		if n.length() < 0.01:
			continue
		n = n.normalized()
		var vn := previa.dot(n)
		var punto := choque.get_position()
		if otro and (otro.is_in_group("enemigos") and Fisica.on("atropellos") or otro.is_in_group("animales")):
			if vn > 0.1:
				continue
			var golpe_i := Atropello.golpe(previa, vn, MASA_BICI, 1.0)
			var nivel: String = otro.atropellado(previa, n, golpe_i, self, punto)
			vel -= n * minf(vn, 0.0) * Atropello.frena(MASA_BICI, nivel)
			if nivel == "medio" or nivel == "fuerte":
				_tambaleo = 1.0
				if ef and conducido:
					ef.sacudir(clampf(golpe_i / 12.0, 0.15, 0.45))
			elif nivel == "suave":
				_tambaleo = maxf(_tambaleo, 0.4)
			continue
		if otro and otro.is_in_group("enemigos"):
			var imp := maxf(-vn, 0.0)
			if imp > 2.5 and _espera_golpe <= 0.0:
				_espera_golpe = 0.4
				otro.recibir_golpe(imp * 3.0, global_position)
				otro.velocity += previa * 0.4
				_tambaleo = 1.0
				if ef:
					ef.choque_vehiculo("bici", "cuerpo", imp, punto)
					ef.sacudir(clampf(imp / 15.0, 0.1, 0.4))
			# Un infectado pesa casi como tú con la bici: te frena bastante
			vel = previa - n * minf(vn, 0.0) * 0.75
			continue
		if otro is RigidBody3D and Fisica.on("objetos"):
			var r: RigidBody3D = otro
			var golpe := maxf(-vn, 0.0)
			r.freeze = false
			r.sleeping = false
			r.apply_impulse(-n * golpe * r.mass * 0.9, punto - r.global_position + Vector3.UP * 0.2)
			if r.has_method("al_golpe"):
				r.al_golpe(golpe * 0.6, punto)
			vel = previa - n * minf(vn, 0.0) * r.mass / (r.mass + 100.0) * 1.5
			continue
		if hecho:
			continue
		hecho = true
		if Fisica.on("choques_suaves"):
			if absf(choque.get_normal().y) > 0.7:
				hecho = false  # es el suelo, no una pared
				continue
			vel = ChoqueSuave.tras_golpe(self, previa, n, 0.7)
			if vn < -1.5 and _espera_golpe <= 0.0:
				_espera_golpe = 0.4
				_tambaleo = maxf(_tambaleo, clampf(-vn / 9.0, 0.1, 0.6))
				if vn < -5.0 and Fisica.on("cadena") and randf() < 0.2:
					sacar_cadena()
				if ef:
					ef.choque_vehiculo("bici", EfectosFisica.material_de(otro), -vn, punto)
					ef.sacudir(clampf(-vn / 18.0, 0.04, 0.3))
			continue
		if vn < -1.0:
			# De frente: rebota un poco y se tambalea
			var impacto := -vn
			vel = (previa - n * vn) * 0.75 - n * vn * 0.2
			giro_vel += (punto - global_position).cross(n * impacto).y * 0.5
			_tambaleo = clampf(impacto / 5.0, 0.3, 1.0)
			if impacto > 4.0 and _espera_golpe <= 0.0 and Fisica.on("cadena") and randf() < 0.35:
				sacar_cadena()
			if ef and _espera_golpe <= 0.0:
				_espera_golpe = 0.3
				ef.choque_vehiculo("bici", EfectosFisica.material_de(otro), impacto, punto)
				ef.sacudir(clampf(impacto / 10.0, 0.1, 0.6))
				if impacto > 5.0:
					ef.pausa_impacto(0.04)
		else:
			# Rozando de lado: sigue deslizando (pierde un poco)
			vel = previa - n * minf(vn, 0.0)
			vel *= 0.985


## La batería solo se gasta mientras pedaleas con el motor empujando (llena: SEGUNDOS_BATERIA).
func _gastar_bateria(delta: float, acelerar: float) -> void:
	if conducido and tiene_motor() and acelerar > 0.0 and velocidad > 0.1:
		bateria = maxf(0.0, bateria - delta * 100.0 / SEGUNDOS_BATERIA)


## Inclinación en las curvas (la física de verdad), cabeceo al frenar y tambaleo tras un golpe.
## Se cae de lado (cuando te tiras en marcha). lado: 1 izquierda, -1 derecha.
func tumbar(lado: float) -> void:
	tumbada = signf(lado) if lado != 0.0 else 1.0
	_caida_vel = 0.5
	_sono_caida = false


## La levantas del suelo (al subirte otra vez).
func levantar() -> void:
	if tumbada == 0.0 and apoyada == 0.0:
		return
	tumbada = 0.0
	apoyada = 0.0
	inclinacion = Vector2(rotation.z, 0.0)
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "rotation:z", 0.0, 0.4)
	tw.tween_callback(func(): inclinacion = Vector2.ZERO)


func _postura(delta: float, a_lon: float) -> void:
	if tumbada != 0.0:
		# Cae como un palo: cada vez más rápido, hasta tocar el suelo (y ahí suena)
		var tope := 1.38
		if absf(rotation.z) < tope:
			_caida_vel += 9.0 * delta
			rotation.z = clampf(rotation.z + tumbada * _caida_vel * delta, -tope, tope)
		elif not _sono_caida:
			_sono_caida = true
			var ef := EfectosFisica.de(self)
			if ef:
				ef.sonar_uno("bici_cae", 2, global_position, clampf(0.5 + absf(velocidad) / 8.0, 0.5, 1.0))
				ef.polvo(global_position, 0.6)
		rotation.x = 0.0
		return
	if apoyada != 0.0 and not conducido:  # apoyada contra la pared, quieta
		rotation.z = apoyada
		rotation.x = 0.0
		return
	# El ángulo que equilibra la curva. rotation.z positivo = inclinada a la izquierda
	# (girar a la izquierda da giro_vel positivo), así que se inclina HACIA DENTRO de la curva.
	# Al 70 % del ángulo físico (el 100 % queda exagerado visto desde fuera) y como mucho 24°.
	var lean_obj := atan(velocidad * giro_vel / G) * 0.7
	lean_obj = clampf(lean_obj, -0.42, 0.42) + _contra
	if absf(velocidad) < 1.2 and conducido:
		lean_obj += sin(Time.get_ticks_msec() * 0.0021) * 0.035 * (1.2 - absf(velocidad))  # despacio cuesta equilibrar
	_tambaleo = move_toward(_tambaleo, 0.0, 1.6 * delta)
	lean_obj += sin(Time.get_ticks_msec() * 0.018) * 0.12 * _tambaleo
	var k := 150.0
	var c := 2.0 * sqrt(k) * 0.6
	inclinacion.y += (k * (lean_obj - inclinacion.x) - c * inclinacion.y) * delta
	inclinacion.x += inclinacion.y * delta
	# En lo liso, los tirones de cada pedalada casi no cabecean la bici (en lo áspero, como siempre)
	_a_lon_suave = lerpf(_a_lon_suave, a_lon, 1.0 - exp(-4.0 * delta))
	var a_cab := lerpf(_a_lon_suave, a_lon, rugosidad)
	var cab_obj := clampf(a_cab * 0.006, -0.05, 0.03)
	cabeceo.y += (k * (cab_obj - cabeceo.x) - c * cabeceo.y) * delta
	cabeceo.x += cabeceo.y * delta
	rotation.z = inclinacion.x
	rotation.x = cabeceo.x


func _animar_nueva(delta: float) -> void:
	for r in ruedas:
		r.rotate_object_local(Vector3.UP, velocidad * delta / 0.36)
	manillar.rotation.y = giro_manillar + _contra * 2.0
	if conducido and velocidad > 0.2 and Input.is_action_pressed("mover_arriba"):
		fase_pedal += velocidad * delta * 1.6 + delta * 1.5
	elif cadena_salida and conducido and Input.is_action_pressed("mover_arriba"):
		fase_pedal += delta * 11.0  # pedaleando en el aire
	bielas.rotation.x = -fase_pedal
	_nivelar_pedales()
	var encendido := conducido and factor_luz > 0.1 and (bateria > 0.0 or tipo == "clasica")
	faro.visible = encendido
	luz_faro.emission_energy_multiplier = 3.0 if encendido else 0.0
	BiciPanel.actualizar(_panel, conducido, bateria)


## Qué pisa la bici (5 veces por segundo, solo si alguien la lleva o aún rueda): pone la rugosidad
## (suavizada, para que no salte justo en el borde entre la calle y el pasto) y el sonido de las ruedas.
func _mirar_suelo(delta: float) -> void:
	if not Fisica.on("bici_suelo"):
		rugosidad = 1.0
		return
	if not conducido and absf(velocidad) < 0.2:
		return
	_espera_suelo -= delta
	if _espera_suelo <= 0.0:
		_espera_suelo = 0.2
		var nombre: String = SonidoVivo.suelo(global_position)
		_suelo_tono = 1.0
		match nombre:
			"piedra", "madera":  # calle, vereda, cemento, piso de casa
				_suelo = "asfalto"
				_rugosidad_obj = 0.08
			"grava":
				_suelo = "grava"
				_rugosidad_obj = 1.0
			"pasto":
				_suelo = "pasto"
				_rugosidad_obj = 1.0
			"arena":
				_suelo = "tierra"
				_suelo_tono = 1.12
				_rugosidad_obj = 0.6
			"barro":
				_suelo = "tierra"
				_suelo_tono = 0.82
				_rugosidad_obj = 0.8
			_:  # tierra, agua
				_suelo = "tierra"
				_rugosidad_obj = 1.0
	rugosidad = lerpf(rugosidad, _rugosidad_obj, 1.0 - exp(-3.0 * delta))


## Ruedas según el suelo: un bucle por suelo, que se cruzan despacio al cambiar de piso, con el volumen y
## el tono que varían un poco solos (para que no sea monótono). Muy bajito: apenas se oye.
## Y de vez en cuando una piedrita o un clic (más seguido en grava y tierra; en pasto, a veces una ramita).
func _sonidos_suelo(delta: float, rapidez: float) -> void:
	var k := 1.0 - exp(-2.5 * delta)
	for nombre in SUELOS_RUEDA:
		var obj := 1.0 if nombre == _suelo else 0.0
		if _suelo == "pasto" and nombre == "tierra":
			obj = 0.3  # bajo el pasto también hay tierra
		_peso_suelo[nombre] = lerpf(_peso_suelo[nombre], obj, k)
	_espera_vaiven -= delta
	if _espera_vaiven <= 0.0:
		_espera_vaiven = randf_range(0.6, 1.8)
		_vaiven_vol_obj = randf_range(0.75, 1.1)
		_vaiven_tono_obj = randf_range(0.95, 1.05)
	var kv := 1.0 - exp(-1.5 * delta)
	_vaiven_vol = lerpf(_vaiven_vol, _vaiven_vol_obj, kv)
	_vaiven_tono = lerpf(_vaiven_tono, _vaiven_tono_obj, kv)
	var base := clampf(rapidez / 7.0, 0.0, 1.0) * 0.1 * _vaiven_vol  # (antes 0,5 y luego 0,16: se oía demasiado)
	var tono := (0.85 + rapidez / 18.0) * _vaiven_tono * _suelo_tono
	for nombre in SUELOS_RUEDA:
		EfectosFisica.ajustar_bucle(_snd_suelo[nombre], base * _peso_suelo[nombre] * VOL_SUELO[nombre], tono * TONO_SUELO[nombre], delta)
	# Piedritas sueltas
	if rapidez < 1.2 or not Fisica.on("sonido"):
		return
	_espera_piedrita -= delta * clampf(rapidez / 5.0, 0.3, 1.5)
	if _espera_piedrita > 0.0:
		return
	var donde := global_position - global_transform.basis.z * 0.45 + Vector3(0, 0.05, 0)
	var vol_db := -24.0 + randf_range(-4.0, 2.0)
	match _suelo:
		"grava":
			_espera_piedrita = randf_range(1.5, 4.5)
			vol_db += 2.0
		"tierra":
			_espera_piedrita = randf_range(3.0, 8.0)
		"pasto":
			_espera_piedrita = randf_range(5.0, 12.0)
		_:
			_espera_piedrita = randf_range(9.0, 22.0)
			vol_db -= 3.0
	var cual := "suspenso/ramita" if _suelo == "pasto" and randf() < 0.5 else "bici/piedrita"
	SonidoVivo.emitir(cual, donde, &"Pasos", vol_db - (4.0 if cual == "suspenso/ramita" else 0.0), randf_range(0.85, 1.35), 6.0)


## Rueda libre (tic-tic cuando no pedaleas), cadena, motor, ruedas, viento y derrape.
func _sonidos(delta: float, acelerar: float) -> void:
	if _snd_rueda_libre == null:
		if not conducido:
			return
		_crear_sonidos()
	var rapidez := absf(velocidad)
	var pedalea := acelerar > 0.0 and conducido
	var con_motor := pedalea and tiene_motor()
	# Rueda libre: el tic-tic al dejar de pedalear (más rápido cuanto más rápido vas)
	EfectosFisica.ajustar_bucle(_snd_rueda_libre, (0.0 if pedalea else clampf(rapidez / 3.0, 0.0, 1.0) * 0.09 * _vaiven_vol), (0.55 + rapidez / 12.0) * _vaiven_tono, delta)
	# Con batería: el motor eléctrico zumba y la cadena casi no se oye (el motor hace la fuerza).
	# Sin batería (pedaleas tú solo): la cadena suena fuerte, más lenta y a tirones con cada pedalada.
	var tiron := 0.7 + 0.3 * absf(sin(fase_pedal))
	var vol_cadena := (0.02 if con_motor else 0.1 * tiron) if pedalea else 0.0
	EfectosFisica.ajustar_bucle(_snd_cadena, vol_cadena, (0.95 if con_motor else 0.8) + rapidez / 14.0, delta)
	# Motor: un zumbido suave por debajo del viento (21/12: antes 0,22-0,42, era demasiado). Sube
	# solo un poco con el esfuerzo y la velocidad, y el tono es más grave (el agudo molestaba).
	var vol_motor := (0.015 + 0.02 * acelerar + 0.012 * clampf(rapidez / VELOCIDAD_MAX, 0.0, 1.0)) * _vaiven_vol
	EfectosFisica.ajustar_bucle(_snd_motor, (vol_motor if con_motor else 0.0), (0.72 + rapidez / VELOCIDAD_MAX * 0.35) * _vaiven_tono, delta)
	if Fisica.on("bici_suelo"):
		EfectosFisica.ajustar_bucle(_snd_ruedas, 0.0, 1.0, delta)
		_sonidos_suelo(delta, rapidez)
	else:
		EfectosFisica.ajustar_bucle(_snd_ruedas, clampf(rapidez / 7.0, 0.0, 1.0) * 0.12, 0.85 + rapidez / 18.0, delta)
		for nombre in _snd_suelo:
			EfectosFisica.ajustar_bucle(_snd_suelo[nombre], 0.0, 1.0, delta)
	# Frenazo: al clavar el freno yendo rápido, un derrape de goma sobre la grava
	var frena := conducido and acelerar < -0.5 and rapidez > 3.0
	if frena and not _frenaba and Fisica.on("sonido"):
		var ef := EfectosFisica.de(self)
		if ef:
			ef.sonar("bici_frenazo", global_position, clampf(rapidez / 7.0, 0.3, 0.9))
	_frenaba = frena
	EfectosFisica.ajustar_bucle(_snd_viento, clampf((rapidez - 4.0) / 5.0, 0.0, 1.0) * 0.13 * _vaiven_vol if conducido else 0.0, 0.9 + rapidez / 20.0, delta)
	EfectosFisica.ajustar_bucle(_snd_derrape, deslizamiento * 0.2 if Fisica.on("bici") else 0.0, 1.35, delta)


func nivel_ruido() -> float:
	return 0.3 + absf(velocidad) / VELOCIDAD_MAX * 0.4 if conducido else 0.0


func _animar(delta: float) -> void:
	for r in ruedas:
		r.rotate_object_local(Vector3.UP, velocidad * delta / 0.36)
	manillar.rotation.y = giro_manillar
	if conducido and velocidad > 0.2:
		fase_pedal += velocidad * delta * 1.6
	bielas.rotation.x = -fase_pedal
	_nivelar_pedales()
	# Se inclina un poco al girar
	if tumbada == 0.0 and apoyada == 0.0:
		rotation.z = lerpf(rotation.z, -giro_manillar * clampf(velocidad / VELOCIDAD_MAX, 0.0, 1.0) * 0.35, 1.0 - exp(-6.0 * delta))
	var encendido := conducido and factor_luz > 0.1 and (bateria > 0.0 or tipo == "clasica")
	faro.visible = encendido
	luz_faro.emission_energy_multiplier = 3.0 if encendido else 0.0
	BiciPanel.actualizar(_panel, conducido, bateria)


## Arma el dibujo de la bici: la nueva (Blender) o la de antes (cajas y tubos), según Ajustes.bici_hd.
func _construir_modelo() -> void:
	ruedas.clear()
	_pedales.clear()
	_cuerpo = Node3D.new()
	_cuerpo.name = "Cuerpo"
	add_child(_cuerpo)
	if Ajustes.bici_hd and ResourceLoader.exists(BiciHD.ruta(tipo)):
		BiciHD.construir(self, _cuerpo)
	else:
		_construir()
		puno_manillar = Vector3(0.3, 0.14, 0.06)
		pedal_biela = Vector3(0.16, -0.17, 0)
	_panel = BiciPanel.construir(self, _cuerpo) if tipo == "ebike" else {}
	_cadena_caida = null
	if cadena_salida:
		_ver_cadena()


## Cambia entre la bici nueva y la de antes (menú F2) sin tocar la física.
func rehacer_modelo() -> void:
	var vis_faro := faro.visible if faro else false
	BiciJunta.despertar(self)
	if _cuerpo:
		remove_child(_cuerpo)
		_cuerpo.queue_free()
	_construir_modelo()
	faro.visible = vis_faro
	bielas.rotation.x = -fase_pedal
	_nivelar_pedales()
	if _dormida:
		BiciJunta.dormir(self)


## Bici nueva: los pedales se quedan planos aunque giren las bielas (como en una bici de verdad).
func _nivelar_pedales() -> void:
	for p in _pedales:
		p.rotation.x = fase_pedal


## Un tubo del cuadro entre dos puntos.
func _tubo(padre: Node3D, a: Vector3, b: Vector3, radio: float, material: Material) -> void:
	var mi := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = radio
	cil.bottom_radius = radio
	cil.height = a.distance_to(b)
	cil.radial_segments = 10
	mi.mesh = cil
	mi.material_override = material
	padre.add_child(mi)
	mi.position = (a + b) / 2.0
	var dir := (b - a).normalized()
	mi.basis = Basis(Quaternion(Vector3.UP, dir)) if absf(dir.dot(Vector3.UP)) < 0.999 else Basis()


func _rueda(padre: Node3D, pos: Vector3, negro: Material, gris: Material) -> Node3D:
	var eje := Node3D.new()
	eje.position = pos
	padre.add_child(eje)
	var rueda := Node3D.new()
	rueda.rotation.z = PI / 2.0
	eje.add_child(rueda)
	var cubierta := MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = 0.25
	toro.outer_radius = 0.36  # ruedas gordas (fat bike)
	toro.rings = 28
	toro.ring_segments = 10
	cubierta.mesh = toro
	cubierta.material_override = negro
	cubierta.scale = Vector3(1, 1.25, 1)
	rueda.add_child(cubierta)
	Atrezo.cilindro(rueda, 0.24, 0.24, 0.05, Vector3.ZERO, gris, Vector3.ZERO, 20)
	Atrezo.cilindro(rueda, 0.05, 0.05, 0.14, Vector3.ZERO, negro, Vector3.ZERO, 8)
	ruedas.append(rueda)
	return eje


## La bici de antes (cajas y tubos): se queda para comparar desde el menú F2.
func _construir() -> void:
	var oliva := Atrezo.color(Color(0.33, 0.33, 0.17), 0.45, 0.4)
	var negro := Atrezo.color(Color(0.13, 0.13, 0.12), 0.8)  # gris muy oscuro: negro puro no se veía de noche
	var gris := Atrezo.color(Color(0.35, 0.35, 0.36), 0.4, 0.7)
	var cuerpo := _cuerpo
	# La bici mira hacia -Z
	var trasera := Vector3(0, 0.36, 0.55)
	var delantera := Vector3(0, 0.36, -0.58)
	_rueda(cuerpo, trasera, negro, gris)
	var direccion := Node3D.new()
	direccion.position = Vector3(0, 0.95, -0.42)
	cuerpo.add_child(direccion)
	manillar = direccion
	var eje_delantero := _rueda(direccion, delantera - direccion.position, negro, gris)
	eje_delantero.position = delantera - direccion.position
	# Cuadro
	var pedalier := Vector3(0, 0.33, 0.0)
	var sillin := Vector3(0, 0.92, 0.22)
	var cabeza := Vector3(0, 0.9, -0.42)
	_tubo(cuerpo, pedalier, cabeza, 0.045, oliva)  # tubo inferior (con la batería)
	_tubo(cuerpo, pedalier, sillin, 0.038, oliva)  # tubo del sillín
	_tubo(cuerpo, sillin + Vector3(0, -0.12, 0), cabeza + Vector3(0, -0.02, 0), 0.035, oliva)  # barra de arriba
	_tubo(cuerpo, pedalier, trasera, 0.025, oliva)
	_tubo(cuerpo, sillin + Vector3(0, -0.1, 0), trasera, 0.022, oliva)
	_tubo(direccion, Vector3.ZERO, delantera - direccion.position, 0.035, gris)  # horquilla
	# Batería en el tubo de abajo
	var bat := Atrezo.caja(cuerpo, Vector3(0.11, 0.11, 0.5), (pedalier + cabeza) / 2.0 + Vector3(0, 0.06, 0), negro)
	bat.basis = Basis.looking_at(cabeza - pedalier, Vector3.UP)
	# Motor en el pedalier, bielas y pedales
	Atrezo.cilindro(cuerpo, 0.1, 0.1, 0.14, pedalier, negro, Vector3(0, 0, PI / 2.0), 14)
	bielas = Node3D.new()
	bielas.position = pedalier
	cuerpo.add_child(bielas)
	for lado in [-1.0, 1.0]:
		var biela := Node3D.new()
		biela.rotation.x = 0.0 if lado > 0 else PI
		bielas.add_child(biela)
		Atrezo.caja(biela, Vector3(0.025, 0.17, 0.03), Vector3(lado * 0.1, -0.08, 0), gris)
		Atrezo.caja(biela, Vector3(0.1, 0.025, 0.07), Vector3(lado * 0.16, -0.17, 0), negro)
	# Sillín, manillar y faro
	Atrezo.caja(cuerpo, Vector3(0.14, 0.05, 0.26), sillin + Vector3(0, 0.03, 0.02), negro)
	_tubo(direccion, Vector3(0, 0, 0), Vector3(0, 0.12, 0.04), 0.03, gris)
	_tubo(direccion, Vector3(-0.34, 0.14, 0.06), Vector3(0.34, 0.14, 0.06), 0.018, negro)
	for lado in [-1.0, 1.0]:
		Atrezo.cilindro(direccion, 0.022, 0.022, 0.12, Vector3(lado * 0.3, 0.14, 0.06), negro, Vector3(0, 0, PI / 2.0), 8)
	luz_faro = StandardMaterial3D.new()
	luz_faro.albedo_color = Color(1, 0.97, 0.85)
	luz_faro.emission_enabled = true
	luz_faro.emission = Color(1, 0.95, 0.8)
	Atrezo.cilindro(direccion, 0.035, 0.035, 0.05, Vector3(0, 0.02, -0.06), luz_faro, Vector3(PI / 2.0, 0, 0), 10)
	faro = SpotLight3D.new()
	faro.position = Vector3(0, 0.02, -0.1)
	faro.spot_range = 14.0
	faro.spot_angle = 26.0
	faro.light_energy = 3.5
	faro.rotation.x = -0.15
	faro.visible = false
	EstiloLuces.faro_bici(faro)
	direccion.add_child(faro)
	# Guardabarros
	for p in [trasera, delantera]:
		var g := Atrezo.caja(cuerpo if p == trasera else direccion, Vector3(0.14, 0.02, 0.45), (p if p == trasera else p - direccion.position) + Vector3(0, 0.42, 0), negro)
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
