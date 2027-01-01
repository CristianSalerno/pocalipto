class_name FisicaVehiculo
extends CharacterBody3D
## CÓMO SE MUEVE CUALQUIER VEHÍCULO (la física es una sola y la comparten todos). Lo que cambia de uno
## a otro sale de datos/vehiculos.gd: velocidad, empuje, frenos, agarre, giro, peso, rebote, campo…
## Aquí van también los choques, el balanceo, las marcas en el piso y el sonido del motor.
## Quién va sentado, la nafta, las roturas y el fuego están en scripts/3d/vehiculo_3d.gd.

const DATOS := preload("res://datos/vehiculos.gd")
const Atrezo = preload("res://scripts/3d/atrezo.gd")
const EstiloLuces = preload("res://scripts/3d/estilo_luces.gd")
const EfectosFisica = preload("res://scripts/3d/efectos_fisica.gd")
const SuavizadoVisual = preload("res://scripts/3d/suavizado_visual.gd")
const Agua_de_mar = preload("res://scripts/3d/agua.gd")
const Vuelo = preload("res://scripts/3d/vehiculos/vuelo_vehiculo.gd")

const MARCHAS := [0.0, 0.24, 0.46, 0.7, 1.05]
const CORTE_FUERA := 9000.0
const CORTE_DENTRO := 1500.0
const VUELTA_VOLANTE := 6.5
const GIRO_VOLANTE_MAX := 8.0
const CANAL := &"Vehiculo"
const HZ_CAPAS := [28.0, 70.0, 140.0]
const TREPADOS_MAX := 2
const ALCANCE_TREPAR := 1.6
const VELOCIDAD_TREPAR_MAX := 7.0

var modelo := "hatch"
var datos: Dictionary = {}
var dibujo: ModeloVehiculo
var cuerpo: Node3D  # lo que cabecea y se inclina (lleva el dibujo)
var medio_ancho := 0.9  # medidas del choque
const MOJADO_MINIMO := 0.55  # (barcos) lo menos que puede quedar en el agua al arrimarse a la orilla
var medio_largo := 2.1
var _caja := AABB()  # la caja del dibujo
var alto_choque := 1.4

var VELOCIDAD_MAX := 14.0
var ACELERACION := 6.5
var vida_max := 100.0
var salud := -1.0
var averia := ""
var blindaje := 0
var celdas_bloqueadas: Array = []
var origen := Vector3.ZERO
var ojos := Vector3(-0.4, 1.15, 0.0)
var desde_dentro := false

## Mandos de este momento (los llena quien maneja)
var gas := 0.0
var giro_pedido := 0.0
var freno_mano := false
var freno_forzado := false
var frenos_flojos := false  # gastados: muerden tarde y poco (averias_vehiculo.gd)
var empujado := 0.0         # > 0: lo están empujando a mano, va sin freno de aparcado
var remolcado := 0.0        # > 0: lo llevan de la cuerda, va en punto muerto

var conducido := false  # hay alguien en el asiento 1
var velocidad := 0.0
var vel := Vector3.ZERO
var giro_vel := 0.0
var _normal_pared := Vector3.ZERO  # la pared que se está rozando, y por cuánto más se endereza
var _sigue_pared := 0.0
var _esquiva := Vector3.ZERO  # hacia dónde se corre para pasar un poste o una esquina, y por cuánto más
var _sigue_esquiva := 0.0
var angulo_ruedas := 0.0
var giro_volante := 0.0
var masa := 1000.0
var batalla := 2.5
var deslizamiento := 0.0
var rpm := 0.0
var marcha := 1
var frenando_ahora := false
var volcado := false
const AGUA_TOPE := 0.9  # más honda que esto (m), un vehículo de tierra no avanza
var hondo_agua := 0.0  # cuánta agua hay debajo (m)
var _cambio := 0.0
var _resbala := 0.0
var _presion_freno := 0.0
var _vlon_antes := 0.0
var _acel_lon := 0.0
var _cab := Vector2.ZERO
var _bal := Vector2.ZERO
var _ladeo := 0.0  # motos y monopatines se acuestan en las curvas
var _ladeo_averia := 0.0
var peso: PesoVehiculo  # cubiertas, tracción y suspensión (VR-01, ver peso_vehiculo.gd)
# --- Motos (interruptor "moto_nueva")
const CABALLITO_MAX := 0.62  # radianes que levanta la trompa (≈ 35 grados)
const INCLINADA_MAX := 0.62  # lo más que se acuesta en una curva
const GRAVEDAD_CURVA := 12.25  # la de verdad, un poco exagerada: dobla más cerrado con la misma inclinación
var pide_caballito := false  # gas + espacio
var caballito := 0.0  # radianes que tiene levantada la rueda de adelante
var _vel_caballito := 0.0
var _caballito_minimo := 0.0  # un toque corto también levanta la rueda
var _pedia_caballito := false
var _vel_ladeo := 0.0
var _manubrio := 0.0  # lo que dobla el manubrio yendo despacio
var _eje_caballito := Vector3.INF  # el centro de la rueda de atrás: sobre él gira la moto al levantarse
var _tumbo := 0.0  # 0 derecho, 1 volcado
var _por_volcar := 0.0
var _ejes_traseros: Array[Node3D] = []
var _espera_golpe := 0.0
var _espera_chispa := 0.0
var _espera_polvo := 0.0
var _espera_agua := 0.0
var _rozando_ahora := false
var _roce_madera := false
var _remada := 0.0
var _agua_puntas := Vector2.ZERO  # (barcos) agua debajo de la proa y de la popa
var _fondo := 0.0  # (barcos) altura del fondo debajo
var _mojado := 1.0  # (barcos) qué parte del casco tiene agua debajo (0..1)
var _saliendo := 0.0  # (barcos) 0..1: el envión para volver al agua desde la orilla
var _hacia_agua := Vector3.ZERO
# --- Lo que vuela (vuelo_vehiculo.gd)
var pide_adelante := 0.0  # palanca: 1 adelante, -1 atrás
var pide_lado := 0.0  # 1 derecha, -1 izquierda
var posado := true
var potencia := 0.0  # 0..1; con 0,5 se sostiene
var rotor_vel := 0.0  # 0 parado, 1 lanzado
var cabeceo := 0.0  # radianes, positivo = morro abajo
var alabeo := 0.0  # radianes, positivo = a la derecha
var giro_rotor := 0.0
var giro_cola := 0.0
var _hondos := {}  # (barcos) los cuerpos de agua honda que ya no me frenan

var _snd_motor: AudioStreamPlayer3D
var _capas_motor: Array[AudioStreamPlayer3D] = []
var sonido: SonidoVehiculo  # motores y rodar nuevos (VR-01, interruptor vr_sonido)
var _hz_motor := 28.0
var _gas_motor := 0.0
var _tiempo_motor := 0.0
var _snd_ruedas: AudioStreamPlayer3D
var _snd_derrape: AudioStreamPlayer3D
var _snd_viento: AudioStreamPlayer3D
var _snd_roce: AudioStreamPlayer3D

var trepados := {}
var vel_medida := Vector3.ZERO
var acel_local := Vector3.ZERO
var tiron := Vector3.ZERO
var _anclas := {}
var _anclas_fuera := false  # calculadas con "trepados_sueltan"
var capo_plano := false  # frente plano, sin capó (lo mira enemigo_3d.gd)

# --- Lo que completa vehiculo_3d.gd -------------------------------------------------

func le_falta(_parte: String) -> bool:
	return false


func puede_arrancar() -> bool:
	return true


func motor_andando() -> bool:
	return conducido and puede_arrancar()


func _animar(_delta: float) -> void:
	pass


func mio() -> bool:  # danos_vehiculo.gd dice quién lo mueve en línea
	return true


func recibir_dano(_cantidad: float, _punto: Vector3) -> void:
	pass


func romper_por_golpe(_impacto: float, _punto: Vector3) -> void:
	pass


func al_volcar() -> void:
	pass


## Lo maneja la persona de esta computadora: sacude la cámara y abre el campo de visión
func es_mio_el_viaje() -> bool:
	return conducido


func _preparar_fisica() -> void:
	VELOCIDAD_MAX = maxf(datos.velocidad, 0.1)
	ACELERACION = datos.aceleracion
	vida_max = datos.vida
	masa = datos.masa
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	wall_min_slide_angle = 0.0
	if not datos.agua and not datos.vuela:
		collision_mask |= 128  # las piscinas cavadas (los infectados sí se caen)
		if modelo != "trailer":  # el de la lancha entra marcha atrás al agua (VR-04)
			collision_mask |= 64  # la orilla para a los de tierra


## Los sonidos se crean la primera vez que alguien se sube: los parados no gastan nada.
func _crear_sonidos() -> void:
	if _snd_ruedas:
		return
	EfectosFisica.canal_con_filtro(CANAL, CORTE_FUERA)
	var capas: Array = []
	match datos.motor:
		"electrico":
			capas = ["motor_electrico_largo"]
		"ninguno":
			capas = []
		_:
			capas = ["motor_bajo", "motor_medio", "motor_alto"]
	if datos.vuela and Vuelo.crear_sonidos(self, CANAL):
		capas = []
	for nombre in capas:
		_capas_motor.append(EfectosFisica.crear_bucle(self, nombre, 45.0, CANAL))
	if not _capas_motor.is_empty():
		_snd_motor = _capas_motor[0]
	_snd_ruedas = EfectosFisica.crear_bucle(self, "rodadura" if not datos.agua else "agua_andar", 30.0, CANAL)
	_snd_derrape = EfectosFisica.crear_bucle(self, "derrape", 45.0, CANAL)
	_snd_viento = EfectosFisica.crear_bucle(self, "viento", 10.0, CANAL)
	_snd_roce = EfectosFisica.crear_bucle(self, "roce_metal", 30.0, CANAL)
	if peso and peso.sirve and PesoVehiculo.on("sonido"):
		sonido = SonidoVehiculo.new(self, CANAL)


## Mide lo que hace el coche: velocidad, aceleración (frenazos,
## acelerones, curvas) y tirones (choques contra algo duro). Con esto los infectados colgados saben
## cuándo se sueltan y hacia dónde salen volando. Usa la velocidad del coche y no "cuánto se movió":
## al empujar a un infectado la física lo recoloca a saltitos y eso parecería un choque.
func _medir_movimiento(delta: float) -> void:
	if delta <= 0.0:
		return
	var v := vel
	v.y = 0.0
	var cambio := v - vel_medida
	vel_medida = v
	tiron = cambio if cambio.length() > 1.0 else Vector3.ZERO
	var a := (global_transform.basis.orthonormalized().inverse() * (cambio / delta)).limit_length(40.0)
	acel_local = acel_local.lerp(a, 1.0 - exp(-10.0 * delta))




func hueco_para(punto: Vector3) -> String:
	for h in trepados.keys():
		if not is_instance_valid(trepados[h]):
			trepados.erase(h)
	if trepados.size() >= TREPADOS_MAX:
		return ""
	var p := to_local(punto)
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
	var por_fuera := Fisica.on("trepados_sueltan")
	if _anclas.is_empty() or _anclas_fuera != por_fuera:
		_anclas_fuera = por_fuera
		var cintura := clampf(ojos.y - 0.25, 0.8, 1.7)
		var frente := -medio_largo * 0.6 if datos.abierto else minf(ojos.z - 0.95, -0.3)
		_anclas = {
			"capo": Vector3(ojos.x * 0.55, cintura + 0.15, frente),  # tirado en el capó, delante del conductor
			"izq": Vector3(-medio_ancho - 0.2, maxf(cintura + 0.2, 1.15), ojos.z - 0.15),
			"der": Vector3(medio_ancho + 0.2, maxf(cintura + 0.2, 1.15), ojos.z - 0.15),
			"atras": Vector3(0.0, cintura + 0.2, medio_largo - 0.15),
		}
		if por_fuera and not datos.abierto:
			_sacar_anclas(cintura)
	return _anclas[hueco]


## Con el cristal sano nadie entra en la cabina: el del capó se queda delante del parabrisas y los de los
## lados, por fuera de la puerta. Si el frente es plano (bus, furgón) no hay capó donde echarse: se cuelga
## de pie por delante del parabrisas.
func _sacar_anclas(cintura: float) -> void:
	for lado in ["izq", "der"]:
		_anclas[lado].x = signf(_anclas[lado].x) * (medio_ancho + 0.36)
	var m = dibujo.piezas.get("vidrio_parabrisas") if dibujo else null
	if m == null or not is_instance_valid(m):
		return
	var caja: AABB = (dibujo.global_transform.affine_inverse() * m.global_transform) * m.get_aabb()
	capo_plano = caja.position.z + medio_largo < 0.75
	if capo_plano:
		_anclas["capo"] = Vector3(ojos.x * 0.55, maxf(cintura + 0.2, 1.15), -medio_largo - 0.36)
	else:
		_anclas["capo"].z = minf(_anclas["capo"].z, caja.position.z - 0.62)


## Todos los colgados se sueltan sin salir volando (te bajaste, o el coche desaparece).
func soltar_trepados() -> void:
	for inf in trepados.values():
		if is_instance_valid(inf) and inf.has_method("soltarse_del_coche"):
			inf.soltarse_del_coche(Vector3.ZERO, true)
	trepados.clear()


func _exit_tree() -> void:
	trepados.clear()  # los colgados notan solos que ya no hay coche y se bajan (ver _fisica_trepado)


var _lado_vuelco := 1.0

func _sacudir(ef: Node, cuanto: float) -> void:
	if es_mio_el_viaje() or _viaja_alguien_de_aca():
		ef.sacudir(cuanto)


func _pausa(ef: Node, cuanto: float) -> void:
	if es_mio_el_viaje() and not Red.activa():
		ef.pausa_impacto(cuanto)


func _viaja_alguien_de_aca() -> bool:
	return false


## Fuera de la carretera cada vehículo pierde lo suyo (un tractor casi nada, un cupé muchísimo).
func _factor_suelo() -> float:
	if datos.agua:
		return 1.0 if not encallado() else 0.12
	var m := get_parent()
	if m and "mundo_grande" in m and m.mundo_grande:
		var p := global_position
		if p.x > 0.0 and p.z > 0.0 and p.x < m.tamano_mapa.x and p.z < m.tamano_mapa.y:
			return 1.0  # el barrio
		if not m.mundo_grande.en_carretera(p.x, p.z, 1.0):
			return datos.campo
		if m.mundo_grande.red and m.mundo_grande.red.distancias(p.x, p.z).x > 1.0 and m.mundo_grande.red.tunel(p.x, p.z) == -INF:
			return lerpf(datos.campo, 1.0, 0.6)  # camino de tierra: ni el campo ni el asfalto
	return 1.0


func _agua_debajo(delta: float) -> void:
	_espera_agua -= delta
	if _espera_agua > 0.0:
		return
	_espera_agua = 0.15
	hondo_agua = 0.0
	var m := get_parent()
	if m and "mundo_grande" in m and m.mundo_grande:
		var aqui: Vector2 = m.mundo_grande.agua_en(global_position.x, global_position.z)
		if m.mundo_grande.costa and _por_encima():
			aqui = Vector2.ZERO  # por encima del agua: un puente o un muelle
		hondo_agua = aqui.x
		if datos.agua:
			_fondo = aqui.y if aqui.x > 0.0 else MundoVivo.altura(global_position)
			var punta := -global_transform.basis.z * medio_largo * 0.8
			_agua_puntas = Vector2(m.mundo_grande.agua_en(global_position.x + punta.x, global_position.z + punta.z).x,
					m.mundo_grande.agua_en(global_position.x - punta.x, global_position.z - punta.z).x)
			_mojado = _parte_mojada(global_position)
			if _mojado < 1.0 or _saliendo > 0.0:
				_hacia_agua = _buscar_agua()
	if datos.agua or modelo == "trailer":  # lo hondo es un muro para los demás, no para un barco (ni para su tráiler)
		for c in get_tree().get_nodes_in_group("agua_honda"):
			if not _hondos.has(c.get_instance_id()):
				_hondos[c.get_instance_id()] = true
				add_collision_exception_with(c)


## Va por un puente o un muelle, por encima del agua (las montañas también son altas: se mira el fondo).
func _por_encima() -> bool:
	var relieve = MundoVivo.relieve
	var fondo: float = relieve.pisable(global_position.x, global_position.z) if relieve != null else 0.0
	return global_position.y > maxf(fondo, 0.0) + 0.6


## (coches y motos) ¿Se está metiendo en agua más honda que AGUA_TOPE? Salir hacia la orilla sí se puede.
func _demasiada_agua(antes: Vector3) -> bool:
	var m := get_parent()
	if not (m and "mundo_grande" in m and m.mundo_grande) or (m.mundo_grande.costa and _por_encima()):
		return false
	var ahora: float = m.mundo_grande.agua_en(global_position.x, global_position.z).x
	return ahora > AGUA_TOPE and ahora > m.mundo_grande.agua_en(antes.x, antes.z).x


## (barcos) ¿Toca fondo? Con la quilla en la arena no se navega.
func encallado() -> bool:
	return datos.agua and hondo_agua < 0.25


## (barcos) Qué parte del casco tendría agua debajo si estuviera en "donde": 7 puntos de proa a popa.
func _parte_mojada(donde: Vector3) -> float:
	var mg: Node = get_parent().mundo_grande
	var largo := global_transform.basis.z * medio_largo * 0.95
	var n := 0
	for i in 7:
		var p := donde + largo * (i / 3.0 - 1.0)
		if mg.agua_en(p.x, p.z).x > 0.08:
			n += 1
	return n / 7.0


## (barcos) Desde el agua se puede apoyar la punta en la orilla, pero no sacar el barco entero:
## si el próximo paso lo deja con menos de la mitad larga en el agua, la arena lo para.
func _no_salir_del_agua() -> void:
	if _mojado >= 1.0 or _mojado < MOJADO_MINIMO or vel.length_squared() < 0.0001:
		return
	var luego := _parte_mojada(global_position + vel * 0.12)
	if luego >= MOJADO_MINIMO:
		return
	if _hacia_agua != Vector3.ZERO:
		vel -= _hacia_agua * minf(vel.dot(_hacia_agua), 0.0)  # solo se quita lo que va hacia tierra
	if _parte_mojada(global_position + vel * 0.12) < MOJADO_MINIMO:
		vel = Vector3.ZERO


## (barcos) Hacia dónde está lo hondo: mira en 12 direcciones, cada vez más lejos.
func _buscar_agua() -> Vector3:
	var mg: Node = get_parent().mundo_grande
	for lejos: float in [3.0, 6.0, 12.0, 24.0]:
		var suma := Vector3.ZERO
		for i in 12:
			var d := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 12.0)
			suma += d * minf(mg.agua_en(global_position.x + d.x * lejos, global_position.z + d.z * lejos).x, 1.5)
		if suma.length() > 0.4:
			return suma.normalized()
	return Vector3.ZERO


## (barcos) Trabado en la orilla pero con la mayor parte en el agua, y acelerando (para adelante o
## para atrás): se arrastra despacio hacia el agua y va girando la punta, hasta que flota de verdad.
## Si está en tierra (menos de la mitad mojado), no vuelve solo.
func _desencallar(delta: float) -> void:
	var empuja := conducido and _mojado >= 0.5 and absf(gas) > 0.1 and not volcado and _hacia_agua != Vector3.ZERO
	var flota := hondo_agua > 0.55 and minf(_agua_puntas.x, _agua_puntas.y) > 0.12
	if not empuja or flota or not (_mojado < 0.95 or encallado() or _saliendo > 0.0):
		_saliendo = move_toward(_saliendo, 0.0, delta * 2.0)
		return
	_saliendo = move_toward(_saliendo, 1.0, delta * 0.6)
	vel = vel.move_toward(_hacia_agua * 1.3 * _saliendo, 3.0 * delta)
	var punta := _hacia_agua if gas > 0.0 else -_hacia_agua
	var falta := angle_difference(rotation.y, atan2(-punta.x, -punta.z))
	rotation.y += clampf(falta, -0.45 * delta, 0.45 * delta) * _saliendo


## Al suelo (o al agua, si flota)
func _apoyar(delta: float) -> void:
	if peso and peso.usa_peso() and mio():
		peso.apoyar(delta)
		return
	if datos.agua and get_parent().mundo_grande:
		# Flota, o descansa la quilla en la arena: lo que esté más alto. Siempre de a poco.
		var quilla := maxf(-_caja.position.y, 0.0) * 0.7
		var agua: float = get_parent().mundo_grande.agua_y()
		var mar: RefCounted = get_parent().mundo_grande.costa
		var olas := Vector3.ZERO  # (en el mar) altura de la ola y cuánto cabecea y se balancea
		if mar and hondo_agua > 1.0:
			olas = mar.ola_barco(global_transform, medio_largo, medio_ancho, Agua_de_mar.de(self))
			agua += olas.x
		var y := maxf(agua, _fondo + quilla) if hondo_agua > 0.0 else _fondo + quilla
		global_position.y = lerpf(global_position.y, y, 1.0 - exp(-4.0 * delta))
		if y > agua + 0.03:
			MundoVivo.inclinar(self, delta)
		else:
			rotation.x = lerpf(rotation.x, olas.y, 1.0 - exp(-3.0 * delta))
			rotation.z = lerpf(rotation.z, olas.z, 1.0 - exp(-3.0 * delta))
		return
	global_position.y = MundoVivo.altura(global_position)
	var antes := rotation.z
	MundoVivo.inclinar(self, delta)
	if es_moto():  # en dos ruedas el piso torcido casi no la tumba: el equilibrio lo pone el que maneja
		rotation.z = antes * (1.0 - 0.7 * (1.0 - exp(-9.0 * delta))) + 0.3 * (rotation.z - antes)


## Los altos o inestables (datos.vuelca) se acuestan si doblas a fondo demasiado rato.
func _mirar_vuelco(a_lat: float, delta: float) -> void:
	if not datos.vuelca or volcado:
		return
	# con peso de verdad las ruedas ya se van de costado antes de llegar al tope: vuelca un poco antes
	var tope: float = datos.lateral * (0.8 if peso and peso.usa_peso() else 0.93)
	var solo: bool = String(get("extra").get("remolque", "")) == ""  # el remolque lo sujeta: se cierra en tijera, no vuelca
	if solo and absf(a_lat) > tope and absf(velocidad) > VELOCIDAD_MAX * 0.62:
		_por_volcar += delta
		if _por_volcar > 0.9:
			_por_volcar = 0.0
			_lado_vuelco = -signf(a_lat)
			volcado = true
			al_volcar()
	else:
		_por_volcar = maxf(_por_volcar - delta * 2.0, 0.0)


func recibir_empujon(impulso: Vector3, _punto: Vector3) -> void:
	vel += Vector3(impulso.x, 0.0, impulso.z)


func transform_camara() -> Transform3D:
	return cuerpo.global_transform


## ¿Dobla acostándose, como una moto?
func es_moto() -> bool:
	return datos.inclina and datos.motor == "moto" and Fisica.on("moto_nueva")


## 0 = las dos ruedas en el piso · 1 = caballito entero
func parte_caballito() -> float:
	return clampf(caballito / (CABALLITO_MAX * maxf(datos.caballito, 0.01)), 0.0, 1.0)


## Cuánto está acostada ahora (radianes, + = a la izquierda)
func ladeo() -> float:
	return _ladeo


## La rueda de adelante: con gas y espacio sube y se mantiene en equilibrio; si aflojas, cae y rebota.
func _paso_caballito(delta: float, quiere: bool) -> void:
	if datos.caballito <= 0.0:
		return
	if quiere:
		var meta := CABALLITO_MAX * float(datos.caballito) * (1.0 + sin(Time.get_ticks_msec() * 0.0023) * 0.07)
		_vel_caballito += (26.0 * (meta - caballito) - 7.4 * _vel_caballito) * delta
	elif caballito > 0.0 or _vel_caballito != 0.0:
		_vel_caballito -= 7.0 * delta
	caballito += _vel_caballito * delta
	if caballito <= 0.0:
		var golpe := -_vel_caballito
		caballito = 0.0
		_vel_caballito = 0.0
		if golpe > 0.8:
			_vel_caballito = golpe * 0.2
			_cab.y -= golpe * 0.25  # la horquilla se hunde
			var ef := EfectosFisica.de(self)
			if ef:
				ef.sonar("golpe_seco", global_position - global_transform.basis.z * medio_largo * 0.7, clampf(golpe * 0.16, 0.1, 0.5), 1.25)
				_sacudir(ef, clampf(golpe * 0.05, 0.03, 0.16))


## La moto dobla porque se acuesta: las teclas piden inclinación y la inclinación hace la curva. Yendo
## despacio no se puede acostar, así que dobla con el manubrio. Devuelve la velocidad de giro que toca.
func _direccion_moto(girar: float, v_lon: float, hielo: float, delta: float) -> float:
	var rapidez := absf(v_lon)
	var tope_inc := lerpf(0.1, INCLINADA_MAX, smoothstep(1.5, 9.0, rapidez)) * (1.0 - 0.55 * parte_caballito()) * lerpf(0.5, 1.0, hielo)
	var w := 6.5 if girar != 0.0 else 8.0
	_vel_ladeo += (w * w * (girar * tope_inc - _ladeo) - 2.0 * w * _vel_ladeo) * delta
	_ladeo += _vel_ladeo * delta
	_manubrio = move_toward(_manubrio, girar * deg_to_rad(datos.giro), 1.6 * delta)
	var lento := v_lon * tan(_manubrio) / batalla
	var rapido := GRAVEDAD_CURVA * tan(_ladeo) / maxf(rapidez, 1.0)
	var mezcla := smoothstep(3.0, 7.0, rapidez)
	# El manubrio que se ve: la curva que de verdad hace, con el toquecito al revés que la hace caer
	var se_ve := atan(giro_vel * batalla / maxf(rapidez, 1.0)) - _vel_ladeo * 0.05
	angulo_ruedas = clampf(lerpf(_manubrio, se_ve, mezcla), -0.6, 0.6)
	giro_volante = angulo_ruedas
	return lerpf(lento, rapido, mezcla)


func _mover(delta: float) -> void:
	if datos.vuela:
		Vuelo.mover(self, delta)
		return
	var hielo := 1.0 if datos.agua else Nevada.agarre(global_position + Vector3.UP * 0.1)  # nieve y hielo (MS-06)
	_agua_debajo(delta)
	var acelerar := gas if conducido else 0.0
	var girar := giro_pedido if conducido or remolcado > 0.0 else 0.0
	if not conducido or datos.agua:
		freno_mano = false
	if conducido:
		if not motor_andando() or volcado:
			acelerar = minf(acelerar, 0.0) if absf(velocidad) > 0.5 else 0.0
		if freno_forzado:  # frenando para bajarse (subir_bajar.gd): firme pero sin clavarlo
			acelerar = -signf(velocidad) * 0.55 if absf(velocidad) > 0.3 else 0.0
			freno_mano = false
	var tope := maxf(VELOCIDAD_MAX * (0.55 if le_falta("rueda") else 1.0) * (0.6 if salud < vida_max * 0.2 else 1.0) * _factor_suelo(), 0.1)
	var en_moto := es_moto()
	if pide_caballito and not _pedia_caballito:
		_caballito_minimo = 0.9
	_pedia_caballito = pide_caballito
	_caballito_minimo -= delta
	_paso_caballito(delta, (pide_caballito or _caballito_minimo > 0.0) and acelerar > 0.1 and absf(velocidad) > 1.2 and motor_andando() and not volcado)
	var levantada := parte_caballito()
	tope *= 1.0 + 0.28 * levantada  # en una rueda va más rápido
	var atras_max := maxf(datos.atras, 0.1)
	var adelante := -global_transform.basis.z
	var derecha := global_transform.basis.x
	var v_lon := vel.dot(adelante)
	var v_lat := vel.dot(derecha)
	var rapidez := absf(v_lon)

	if peso and peso.usa_peso():
		var frena := peso.mover(delta, acelerar, girar, tope, hielo)
		derecha = global_transform.basis.x
		rpm = clampf(peso.vueltas, 0.0, 1.0)
		_mover_y_chocar(delta, acelerar, frena, vel.dot(-global_transform.basis.z), vel.dot(derecha), levantada)
		return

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
			if datos.agua and datos.energia == "":  # a remo o a pedal: empuja a tirones
				_remada += delta * 3.4
				par *= 0.35 + 1.1 * maxf(sin(_remada), 0.0)
			a_lon += ACELERACION * 1.25 * acelerar * par * Fisica.suavidad_arranque(x) * (1.0 + 0.45 * levantada)  # (interruptor vehiculos_suaves)
	elif acelerar < 0.0:
		if v_lon > 0.5:
			frenando = true
		else:
			var hacia_atras := clampf(1.0 - (-v_lon) / atras_max, 0.0, 1.0)
			a_lon -= ACELERACION * 0.7 * -acelerar * hacia_atras
	_presion_freno = move_toward(_presion_freno, 1.0 if frenando else 0.0, ((1.8 if frenos_flojos else 7.0) if frenando else 12.0) * delta)
	if _presion_freno > 0.0:
		a_lon -= signf(v_lon) * float(datos.frenada) * _presion_freno * absf(acelerar) * lerpf(0.35, 1.0, hielo) * (0.42 if frenos_flojos else 1.0)
	var resistencia := 0.3 + 0.0065 * v_lon * v_lon  # rodadura + aire
	if acelerar == 0.0:
		resistencia += 0.8 * clampf(rapidez / 3.0, 0.0, 1.0)  # freno motor (suave: el coche sigue rodando)
	if not conducido:
		resistencia += 0.15 if empujado > 0.0 or remolcado > 0.0 or datos.agua or modelo == "supermercado" and rapidez > 0.4 else (1.2 if VELOCIDAD_MAX < 0.2 else 6.0)  # aparcado: freno de mano (un bote queda a la deriva)
	if volcado:
		resistencia += 7.0
	if not datos.agua and hondo_agua > 0.25:
		resistencia += hondo_agua * 9.0 * clampf(rapidez / 3.0, 0.0, 1.0)  # el agua frena
	elif encallado():
		resistencia += 5.0  # la arena lo frena; para volver al agua, _desencallar
	elif datos.agua and rapidez > 1.5 and (_agua_puntas.x if v_lon > 0.0 else _agua_puntas.y) < 0.15:
		resistencia += 4.0  # la punta ya toca la orilla
	if freno_mano:
		resistencia += 5.0 * clampf(rapidez, 0.0, 1.0)
	var antes_signo := signf(v_lon)
	v_lon += a_lon * delta
	v_lon -= signf(v_lon) * minf(resistencia * delta, absf(v_lon))
	if frenando and signf(v_lon) != antes_signo:
		v_lon = 0.0  # el freno para, no te lleva marcha atrás
	v_lon = clampf(v_lon, -atras_max - 0.5, tope * 1.35 if datos.caballito > 0.0 else tope + 0.5)  # (al bajar la rueda pierde la ventaja de a poco)
	if v_lon > tope:
		v_lon = move_toward(v_lon, tope, 3.0 * delta)

	# --- Dirección: las ruedas giran con su tiempo y menos cuanto más rápido vas
	var max_angulo := deg_to_rad(lerpf(datos.giro, minf(8.0, datos.giro), clampf(rapidez / 26.0, 0.0, 1.0)))
	var objetivo_ruedas := girar * max_angulo * (1.15 if freno_mano else 1.0)
	angulo_ruedas = move_toward(angulo_ruedas, objetivo_ruedas, (2.6 if girar != 0.0 else 3.4) * delta)
	giro_volante = angulo_ruedas  # lo usan las ruedas, el volante y la cámara
	var giro_objetivo := v_lon * tan(angulo_ruedas) / batalla
	if en_moto:
		giro_objetivo = _direccion_moto(girar, v_lon, hielo, delta) if conducido else 0.0
	if datos.gira_en_el_lugar:
		var solo := 1.0 - clampf(rapidez / 4.0, 0.0, 1.0)
		giro_objetivo = lerpf(giro_objetivo, girar * 2.1, maxf(solo, 0.25)) if puede_arrancar() else 0.0
	elif datos.agua:
		giro_objetivo = girar * datos.giro / 33.0 * (0.35 + 0.5 * clampf(rapidez / 3.0, 0.0, 1.0)) * (-1.0 if v_lon < -0.4 else 1.0)
		if not puede_arrancar() or absf(acelerar) < 0.1 and rapidez < 0.4:
			giro_objetivo *= 0.25
	var acel_lateral_max := float(datos.lateral) * (0.55 if le_falta("rueda") else 1.0) * lerpf(0.45, 1.0, hielo)
	if absf(v_lon * giro_objetivo) > acel_lateral_max and rapidez > 0.1:
		giro_objetivo = signf(giro_objetivo) * acel_lateral_max / rapidez  # subviraje: no da más de sí
	_mirar_vuelco(giro_objetivo * v_lon, delta)
	if freno_mano and rapidez > 3.0:
		giro_objetivo *= 1.3  # el culo se suelta y el coche cierra la curva
	var respuesta := lerpf(14.0 if en_moto else 7.0, 2.2, _resbala)  # derrapando cuesta más controlar el giro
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
	var agarre := lerpf(9.0 * datos.agarre, 1.3 * datos.derrape, _resbala) * lerpf(1.0, 0.8, clampf((rapidez - 12.0) / 8.0, 0.0, 1.0))
	if not conducido:
		agarre = 13.5 * datos.agarre
	agarre *= hielo  # nieve y hielo
	if datos.agua:
		agarre = 1.1  # el agua deja resbalar de costado
	var v_lat_nueva := v_lat * exp(-agarre * delta)
	v_lon -= signf(v_lon) * minf(absf(v_lat - v_lat_nueva) * 0.18, absf(v_lon))  # al derrapar se pierde velocidad
	v_lat = v_lat_nueva
	vel = adelante * v_lon + derecha * v_lat
	vel.y = 0.0
	if datos.agua:
		if _mojado < 0.5 and encallado():
			vel = Vector3.ZERO  # en tierra firme: de ahí no sale solo
		_desencallar(delta)
		_no_salir_del_agua()

	# --- Marchas y revoluciones (para el sonido y el tirón del cambio)
	_cambio -= delta
	var fr := clampf(absf(v_lon) / VELOCIDAD_MAX, 0.0, 1.05)
	var nueva := 1
	for i in range(1, MARCHAS.size() - 1):
		if fr > MARCHAS[i]:
			nueva = i + 1
	if nueva > marcha and acelerar > 0.0 and _capas_motor.size() > 1:
		_cambio = 0.16
		_cab.y -= 0.35  # el morro cae un poco al cambiar
	marcha = nueva
	var bajo: float = MARCHAS[marcha - 1]
	var alto: float = MARCHAS[marcha]
	rpm = clampf((fr - bajo) / (alto - bajo), 0.0, 1.0)

	_mover_y_chocar(delta, acelerar, frenando, v_lon, v_lat, levantada)


## Corriéndose al costado de un poste o una esquina: las cubiertas matarían ese movimiento en el acto, así que
## se sostiene hasta que adelante queda libre.
func _seguir_esquiva(delta: float) -> void:
	if _sigue_esquiva <= 0.0:
		return
	_sigue_esquiva -= delta
	var rumbo := vel - _esquiva * vel.dot(_esquiva)
	if not conducido or rumbo.length() < 0.4 or not test_move(global_transform.translated(-rumbo.normalized() * 0.08), rumbo.normalized() * 0.7):
		_sigue_esquiva = 0.0
		return
	vel = rumbo + _esquiva * clampf(rumbo.length() * 0.8, 1.8, 3.5)


## La segunda mitad de _mover, común a las dos físicas: moverse, chocar, apoyar en el suelo, marcas y sonido.
func _mover_y_chocar(delta: float, acelerar: float, frenando: bool, v_lon: float, v_lat: float, levantada: float) -> void:
	var rapidez := absf(v_lon)
	var con_peso := peso != null and peso.usa_peso()
	if not conducido and empujado <= 0.0 and remolcado <= 0.0 and vel.length() < 0.03 and absf(giro_vel) < 0.01:
		vel = Vector3.ZERO
		giro_vel = 0.0
		velocidad = 0.0
		deslizamiento = 0.0
		_animar(delta)
		_carroceria(delta, 0.0)
		_sonidos(delta, 0.0)
		if datos.agua:
			_apoyar(delta)
		return
	_seguir_esquiva(delta)
	var previa := vel
	velocity = vel
	var antes_del_agua := global_position
	move_and_slide()
	if not datos.agua and hondo_agua > 0.5 and _demasiada_agua(antes_del_agua):
		global_position.x = antes_del_agua.x
		global_position.z = antes_del_agua.z
		vel = Vector3.ZERO
		previa = Vector3.ZERO
	if not datos.agua and not _por_encima():
		var llega := MundoVivo.sin_trepar(antes_del_agua, global_position, MundoVivo.CUESTA_TOPE_RUEDAS)
		if not llega.is_equal_approx(global_position):  # ladera de montaña: las ruedas no agarran
			vel = (llega - antes_del_agua) / maxf(delta, 0.001)
			vel.y = 0.0
			previa = vel
			global_position = llega
	_apoyar(delta)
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
	if datos.agua:
		patina = 0.0
	if con_peso:
		patina = maxf(peso.patina[0], peso.patina[1])
	deslizamiento = patina
	frenando_ahora = frenando or freno_mano
	_marcas_y_polvo(delta, patina)
	# Aceleración real (para el cabeceo): se suaviza un poco
	_acel_lon = lerpf(_acel_lon, (velocidad - _vlon_antes) / maxf(delta, 0.001), 1.0 - exp(-12.0 * delta))
	_vlon_antes = velocidad
	_carroceria(delta, acelerar)
	_animar(delta)
	_sonidos(delta, acelerar)
	if es_mio_el_viaje():
		var ef := EfectosFisica.de(self)
		if ef:
			ef.pedir_fov(clampf((rapidez - 3.0) / 15.0, 0.0, 1.0) * 7.0 + levantada * 5.0)
			if patina > 0.6 and rapidez > 6.0:
				ef.sacudir(0.25 * delta)  # el volante vibra al derrapar



const Atropello := preload("res://scripts/3d/vehiculos/atropello.gd")
const ChoqueSuave := preload("res://scripts/3d/vehiculos/choque_suave.gd")


## Choca a un infectado: él decide si se aparta, cae o sale volando; el vehículo pierde algo de velocidad.
func _atropellar(otro: Node3D, n: Vector3, vn: float, previa: Vector3, punto: Vector3, ef: Node) -> void:
	if vn > 0.1:
		return  # ya se aleja de él
	var golpe := Atropello.golpe(previa, vn, masa, datos.atropello)
	var nivel: String = otro.atropellado(previa, n, golpe, self, punto)
	vel -= n * minf(vn, 0.0) * Atropello.frena(masa, nivel)
	if nivel == "medio" or nivel == "fuerte":
		if ef:
			_sacudir(ef, clampf(golpe / 24.0, 0.12, 0.5))
			if nivel == "fuerte":
				_pausa(ef, 0.045)
		_cab.y -= golpe * 0.05
		if _espera_golpe <= 0.0:
			_espera_golpe = 0.3
			recibir_dano(golpe * (0.3 if blindaje >= 1 else 0.7) * datos.fragil, punto)
			if nivel == "fuerte":
				romper_por_golpe(golpe * 0.55, punto)
	elif nivel == "suave" and ef:
		_sacudir(ef, 0.05)


## Las ruedas pasan por encima de uno tirado en el suelo: un bote.
func pisar_cuerpo(rapidez: float) -> void:
	var bote := clampf(rapidez * 0.05, 0.08, 0.4) * clampf(1000.0 / maxf(masa, 1.0), 0.15, 1.2)
	_cab.y += bote
	_bal.y += bote * (0.6 if randf() < 0.5 else -0.6)
	var ef := EfectosFisica.de(self)
	if ef:
		_sacudir(ef, clampf(bote * 0.6, 0.04, 0.2))


## Las ruedas gigantes le pasan por arriba a otro coche: lo destrozan y ella apenas se frena.
func _aplastar(otro: Node3D, n: Vector3, vn: float, previa: Vector3, golpe: float, punto: Vector3, ef: Node) -> void:
	vel = previa - n * vn * 0.3
	if golpe < 2.0 or _espera_golpe > 0.0:
		return
	_espera_golpe = 0.35
	otro.recibir_dano(golpe * 9.0 * datos.aplasta, punto)
	otro.romper_por_golpe(golpe * 1.8, punto)
	_bal.x += golpe * 0.03
	if ef:
		ef.choque_vehiculo("auto", EfectosFisica.material_de(otro), golpe, punto)
		ef.chispas(punto + Vector3.UP * 0.4, n, clampf(golpe / 8.0, 0.2, 1.0))
		_sacudir(ef, clampf(golpe / 13.0, 0.06, 0.5))


## ¿Rompe esa pared? (módulo destruccion) Devuelve qué parte de la velocidad le queda, o -1.
func _atravesar(previa: Vector3, n: Vector3, punto: Vector3, otro: Object) -> float:
	var m: Node = get_tree().get_first_node_in_group("destruccion")
	return -1.0 if m == null or -previa.dot(n) < 2.0 else m.chocar(self, previa, n, punto, otro, masa)


func _choques_nuevos(previa: Vector3, delta: float) -> void:
	var ef := EfectosFisica.de(self)
	var pared_hecha := false
	var rozando := false
	var enderezar := Vector3.ZERO  # normal de la pared a la que hay que ponerse paralelo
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
		if otro and (otro.is_in_group("enemigos") and Fisica.on("atropellos") or otro.is_in_group("animales")):
			_atropellar(otro, n, vn, previa, punto, ef)
			continue
		if otro and otro.is_in_group("enemigos"):
			var imp := maxf(-vn, previa.length() * 0.5)
			if imp > 2.0:
				var dano: float = imp * 9.0 * datos.atropello * (2.0 if blindaje >= 2 else 1.0)
				otro.recibir_golpe(dano, global_position)
				var lanzar := previa * 0.75 + (-n) * imp * 0.3
				if blindaje >= 2:
					var lado: Vector3 = (otro.global_position - global_position).normalized()
					lanzar += Vector3(lado.x, 0, lado.z) * 6.0
				otro.velocity += Vector3(lanzar.x, 0, lanzar.z)
				if _espera_golpe <= 0.0:
					_espera_golpe = 0.3
					recibir_dano(imp * (0.3 if blindaje >= 1 else 0.7) * datos.fragil, punto)
					if imp > 8.0:
						romper_por_golpe(imp * 0.55, punto)
					if ef:
						ef.choque_vehiculo("auto", "cuerpo", imp, punto)
						_sacudir(ef, clampf(imp / 30.0, 0.08, 0.35))
						if imp > 7.0:
							_pausa(ef, 0.045)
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
				_sacudir(ef, clampf(golpe * reparto * 0.6, 0.03, 0.2))
			continue
		if _sigue_esquiva > 0.0 and ChoqueSuave.es_firme(otro):
			continue  # ya se está corriendo al lado libre: el golpe ya se contó
		if otro and otro.has_method("recibir_empujon") and otro != self:
			# Otro coche: se reparten el golpe según lo que pesa cada uno
			var su_masa: float = otro.masa if "masa" in otro else masa
			var golpe2 := maxf(-vn, 0.0)
			otro.recibir_empujon(-n * golpe2 * masa / (masa + su_masa) * 1.25, punto)
			if otro.has_method("recibir_dano") and golpe2 > 3.0:
				otro.recibir_dano((golpe2 - 2.0) * 3.0, punto)
				if otro.has_method("romper_por_golpe"):
					otro.romper_por_golpe(golpe2, punto)
			if datos.aplasta > 0.0 and otro.has_method("recibir_dano") and su_masa < masa * 0.6 and vn < -0.6:
				_aplastar(otro, n, vn, previa, golpe2, punto, ef)
				continue
		if pared_hecha:
			continue
		if vn < -0.6:
			pared_hecha = true
			var impacto := -vn
			var queda := _atravesar(previa, n, punto, otro)
			if queda > 0.0:  # la pared cedió: sigue de largo, más lento
				vel = previa * queda
				_espera_golpe = 0.4
				romper_por_golpe(impacto * 0.6, punto)
				recibir_dano((impacto - 2.0) * (0.7 if blindaje >= 1 else 1.6) * datos.fragil, punto)
				_cab.y -= impacto * 0.05
				if ef:
					ef.choque_vehiculo("auto", EfectosFisica.material_de(otro), impacto, punto)
					_sacudir(ef, clampf(impacto / 11.0, 0.35, 0.95))
					_pausa(ef, 0.05)
				continue
			var tangente := previa - n * vn
			var friccion := clampf(0.1 + impacto * 0.025, 0.1, 0.45)
			vel = tangente * (1.0 - friccion) - n * vn * datos.rebote
			if Fisica.on("choques_suaves") and conducido and ChoqueSuave.es_firme(otro):
				# De refilón sigue de largo y se endereza; contra algo fino o una esquina, se corre al lado libre
				var frontal := impacto / maxf(previa.length(), 0.1)
				if frontal < ChoqueSuave.DE_FRENTE:
					vel = tangente.normalized() * previa.length() * lerpf(0.98, 0.72, frontal / ChoqueSuave.DE_FRENTE)
					enderezar = n
				elif impacto < 9.0:
					var lado := ChoqueSuave.hueco(self, previa.normalized(), 1.2, 0.8)
					if lado != Vector3.ZERO:
						vel = previa * 0.6
						_esquiva = lado
						_sigue_esquiva = 0.8
			# El golpe de lado (lejos del centro) hace girar el coche
			var r := punto - global_position
			r.y = 0.0
			if enderezar == Vector3.ZERO and _sigue_esquiva <= 0.0:
				giro_vel += r.cross(n * impacto).y * 0.35 / batalla
			# Carrocería: el golpe la sacude
			var local_n := global_transform.basis.inverse() * n
			_cab.y += local_n.z * impacto * 0.06
			_bal.y -= local_n.x * impacto * 0.06
			if impacto > 3.0 and _espera_golpe <= 0.0:
				_espera_golpe = 0.4
				romper_por_golpe(impacto, punto)
				recibir_dano((impacto - 2.0) * (1.8 if blindaje >= 1 else 3.5) * datos.fragil, punto)  # solo cuenta la velocidad CONTRA la pared
			if ef:
				var material := EfectosFisica.material_de(otro)
				ef.choque_vehiculo("auto", material, impacto, punto)
				_sacudir(ef, clampf(impacto / 13.0, 0.06, 0.85))
				if material != "arbol" and (impacto > 3.5 or tangente.length() > 4.0):
					ef.chispas(punto + Vector3.UP * 0.4, n, clampf(impacto / 8.0, 0.2, 1.0))
				if impacto > 8.0:
					_pausa(ef, 0.03 + clampf((impacto - 8.0) * 0.01, 0.0, 0.07))
		else:
			rozando = true
			_roce_madera = EfectosFisica.material_de(otro) == "arbol"
			if vn < 0.0 and Fisica.on("choques_suaves") and conducido and ChoqueSuave.es_firme(otro):
				enderezar = n
	if enderezar != Vector3.ZERO:
		_normal_pared = enderezar
		_sigue_pared = 0.3
	if _sigue_pared > 0.0:  # (toca, se despega y vuelve a tocar: el morro sigue girando entre toque y toque)
		_sigue_pared -= delta
		vel = ChoqueSuave.enderezar(self, _normal_pared, delta)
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
			_sacudir(ef, 0.04)


## Cabeceo (al acelerar y frenar) y balanceo (en las curvas) con un muelle amortiguado:
## la carrocería se pasa un poco y vuelve, como en un coche de verdad.
func _carroceria(delta: float, acelerar: float) -> void:
	if datos.vuela:
		Vuelo.carroceria(self)
		return
	var a_lat := velocidad * giro_vel
	if peso and peso.usa_suspension():
		peso.carroceria(delta, _acel_lon, a_lat)
		_tumbo = move_toward(_tumbo, 1.0 if volcado else 0.0, delta * 1.6)
		var tirado := _tumbo * _tumbo * (3.0 - 2.0 * _tumbo)
		var tiembla := 0.0
		if _capas_motor.size() > 1 and motor_andando() and conducido and absf(velocidad) < 0.3:
			tiembla = sin(Time.get_ticks_msec() * 0.09) * 0.0014  # ralentí
		cuerpo.rotation = Vector3(_cab.x, 0.0, _bal.x + tiembla + _ladeo_averia + tirado * 1.5 * _lado_vuelco)
		cuerpo.position = Vector3(0.0, peso.alto_carroceria() + tirado * medio_ancho * 0.92, 0.0)
		return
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
	if _capas_motor.size() > 1 and motor_andando() and acelerar == 0.0 and absf(velocidad) < 0.3:
		bache += sin(Time.get_ticks_msec() * 0.09) * 0.0012  # ralentí: el motor hace temblar la chapa
	if es_moto():
		_bal = Vector2.ZERO  # el balanceo de coche (hacia afuera) no va: se acuesta en _direccion_moto
		if not conducido:
			_vel_ladeo = 0.0
			_ladeo = lerpf(_ladeo, 0.13, 1.0 - exp(-5.0 * delta))  # apoyada en la pata
	elif datos.inclina:  # dos ruedas: se acuesta hacia adentro de la curva
		var acostar := clampf(atan(a_lat / 9.8), -0.6, 0.6) if conducido else (0.13 if not datos.gira_en_el_lugar else 0.0)
		_ladeo = lerpf(_ladeo, acostar, 1.0 - exp(-7.0 * delta))
	if datos.agua:  # mecerse en el agua
		var t2 := Time.get_ticks_msec() * 0.001 + float(get_instance_id() % 97)
		var ola := clampf((hondo_agua - 0.1) * 4.0, 0.0, 1.0)
		bache = (sin(t2 * 1.1) * 0.035 + sin(t2 * 1.9) * 0.015) * ola
		_ladeo = lerpf(_ladeo, (sin(t2 * 0.8) * 0.02 + a_lat * 0.02) * ola, 1.0 - exp(-3.0 * delta))
	_tumbo = move_toward(_tumbo, 1.0 if volcado else 0.0, delta * 1.6)
	var caido := _tumbo * _tumbo * (3.0 - 2.0 * _tumbo)
	var m: float = datos.altura
	cuerpo.rotation = Vector3(_cab.x * m, 0.0, _bal.x * m + _ladeo + _ladeo_averia + caido * 1.5 * _lado_vuelco)
	cuerpo.position = Vector3(0.0, bache - absf(_cab.x) * 0.25 + caido * medio_ancho * 0.92, 0.0)
	if caballito > 0.0:
		if _eje_caballito == Vector3.INF:
			_eje_caballito = Vector3(0.0, 0.3, medio_largo * 0.6)
			for r in _ejes_traseros:
				var p := cuerpo.global_transform.affine_inverse() * r.global_position
				if p.z > _eje_caballito.z or _eje_caballito.x == 0.0:
					_eje_caballito = p
		var ladeada := Basis(Vector3.BACK, cuerpo.rotation.z)
		var subida := Basis(Vector3.RIGHT, cuerpo.rotation.x + caballito)
		cuerpo.basis = ladeada * subida
		cuerpo.position += ladeada * (_eje_caballito - subida * _eje_caballito)



func _marcas_y_polvo(delta: float, patina: float) -> void:
	if patina < 0.2 or absf(velocidad) < 1.5 and vel.length() < 1.5:
		return
	var ef := EfectosFisica.de(self)
	if ef == null:
		return
	var derecha := global_transform.basis.x
	var i := 0
	if peso and peso.usa_peso():  # marca la rueda que de verdad patina, también adelante
		peso.marcar(ef, derecha, delta)
		return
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
	if _snd_ruedas == null:
		return
	if datos.vuela:
		Vuelo.sonidos(self, delta)
		return
	var en_marcha := motor_andando()
	var rapidez := absf(velocidad)
	if sonido == null and peso and peso.usa_peso() and PesoVehiculo.on("sonido"):
		sonido = SonidoVehiculo.new(self, CANAL)  # (lo prendieron desde F2 ya andando)
	var nuevo := sonido != null and peso.usa_peso() and PesoVehiculo.on("sonido")
	var asfalto := 1.0
	if sonido:
		sonido.motor(delta, nuevo, en_marcha)
		asfalto = sonido.rodar(delta, rapidez, nuevo)
	if _snd_motor:
		_sonido_motor(delta, absf(acelerar), rapidez, en_marcha and not (nuevo and sonido.tiene_motor()))
	var dentro := 0.6 if desde_dentro else 1.0
	EfectosFisica.ajustar_bucle(_snd_ruedas, clampf(rapidez / 12.0, 0.0, 1.0) * 0.42 * dentro * asfalto, 0.7 + rapidez / 25.0, delta)
	var chirrido := deslizamiento
	EfectosFisica.ajustar_bucle(_snd_derrape, chirrido * 0.55 * asfalto, 0.9 + chirrido * 0.15 + rapidez * 0.005, delta)
	EfectosFisica.ajustar_bucle(_snd_viento, clampf((rapidez - 7.0) / 10.0, 0.0, 1.0) * 0.32 * dentro if conducido else 0.0, 0.8 + rapidez / 40.0, delta)
	# Chapa que roza la pared (no contra un árbol: ahí solo la madera del choque)
	var roce := clampf(rapidez / 8.0, 0.0, 1.0) * 0.6 if _rozando_ahora and not _roce_madera else 0.0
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
		EfectosFisica.ajustar_bucle(_snd_motor, vol * 0.5, _hz_motor / 28.0 * datos.tono * (1.0 + vaiven * 0.006), delta)
		return
	var hz := 28.0 + 12.0 * _gas_motor
	if rapidez > 0.4:
		var r := rpm
		hz = maxf(hz, lerpf(28.0, lerpf(45.0, 120.0, r) + float(marcha) * 5.0, clampf(rapidez / 2.5, 0.0, 1.0)))
	hz *= 1.0 + 0.22 * parte_caballito()  # en una rueda el motor va más arriba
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
		EfectosFisica.ajustar_bucle(_capas_motor[i], vol * peso, suena / HZ_CAPAS[i] * datos.tono, delta)

