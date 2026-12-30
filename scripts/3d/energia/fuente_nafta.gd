extends StaticBody3D
## De dónde sale nafta: la base de los surtidores (surtidor_3d.gd) y de los barriles (barril_nafta.gd).
## Mantén E: llena el vehículo de nafta que haya a mano; si no hay, llena tus bidones vacíos.
## Solo trabaja (_process) mientras alguien está cargando.

const Piezas = preload("res://scripts/3d/energia/piezas_energia.gd")
const EfectosFisica = preload("res://scripts/3d/efectos_fisica.gd")
const BIDON := 10.0  # litros de un bidón
const ALCANCE_VEHICULO := 5.0  # metros hasta el centro del vehículo (4 hasta la chapa)

var gestor: Node  # energia_mundo.gd
var clave := ""  # igual en todas las máquinas
var litros := 0.0
var rota := false
var _espera_ruido := 0.0
var _espera_aviso := 0.0
var _sin_avisar := 0.0  # litros sacados que los demás aún no saben


func _ready() -> void:
	add_to_group("interactuables")
	add_to_group("fuentes_nafta")
	set_process(false)


# ---------------------------------------------------------------- lo que cambia en cada tipo

func nombre_fuente() -> String:
	return "pump"


func litros_por_segundo() -> float:
	return 0.8


func radio_ruido() -> float:
	return 9.0


# ---------------------------------------------------------------- usar

func distancia_uso(p: Vector3) -> float:
	return Vector2(global_position.x - p.x, global_position.z - p.z).length() - 0.45


func texto_accion() -> String:
	if litros <= 0.05:
		return "%s (empty)" % nombre_fuente()
	return "take fuel (hold)"


func pistas_accion() -> Array:
	if litros <= 0.05:
		return [{"accion": "interactuar", "texto": "Check " + nombre_fuente(), "detalle": "empty"}]
	var para := "nothing to fill"
	if _vehiculo():
		para = "into the vehicle"
	elif gestor.mundo.mochila.cantidad("Empty Canski") > 0:
		para = "into the can"
	return [{"accion": "interactuar", "texto": "Hold to take fuel", "detalle": "%s · %d L left" % [para, ceili(litros)]}]


func usar(_principal: Node) -> void:
	if rota:
		return
	if litros <= 0.05:
		gestor.mundo.mostrar_mensaje("Bone dry. Not a drop left.", 2.0)
		return
	if _vehiculo() == null and gestor.mundo.mochila.cantidad("Empty Canski") <= 0:
		gestor.mundo.mostrar_mensaje("You need an empty can, or a fuel vehicle parked close", 2.5)
		return
	_espera_ruido = 0.0
	_espera_aviso = 1.0
	set_process(true)


## El vehículo de nafta más cercano al que le quepa algo (o null).
func _vehiculo() -> Node3D:
	return gestor.vehiculo_cerca(global_position, ALCANCE_VEHICULO, "nafta")


func _process(delta: float) -> void:
	var mundo: Node = gestor.mundo
	var sigue: bool = Input.is_action_pressed("interactuar") and not rota and litros > 0.0 \
			and distancia_uso(mundo.jugador.global_position) < 1.6 and mundo.coche_actual == null \
			and not mundo.supervivencia.esta_muerto
	var quiero := minf(litros_por_segundo() * delta, litros)
	var sacado := 0.0
	if sigue:
		var v := _vehiculo()
		if v:
			sacado = v.cargar_energia(quiero)
			mundo.hud.poner_construccion("Filling the tank   %d / %d L" % [roundi(v.energia), roundi(v.energia_max)])
		elif mundo.mochila.cantidad("Empty Canski") > 0:
			sacado = minf(quiero, BIDON - gestor.bidon_a_medias)
			gestor.bidon_a_medias += sacado
			mundo.hud.poner_construccion("Filling the can   %.1f / %d L" % [gestor.bidon_a_medias, int(BIDON)])
			if gestor.bidon_a_medias >= BIDON - 0.001:
				_bidon_lleno()
		if sacado <= 0.0:
			sigue = false
	litros = maxf(0.0, litros - sacado)
	_sin_avisar += sacado
	gestor.sonar_manguera(global_position, sigue, delta)
	if not sigue:
		_terminar()
		return
	_espera_ruido -= delta
	if _espera_ruido <= 0.0:
		_espera_ruido = 2.5
		gestor.ruido(global_position, radio_ruido())
	_espera_aviso -= delta
	if _espera_aviso <= 0.0:
		_espera_aviso = 1.0
		_avisar()


func _bidon_lleno() -> void:
	var mundo: Node = gestor.mundo
	gestor.bidon_a_medias = 0.0
	mundo.mochila.quitar("Empty Canski", 1)
	if mundo.mochila.anadir("n", 1) < 1:  # lleno pesa más: si no cabe, se queda en el suelo
		mundo.soltar_en_suelo("n", 1)
		mundo.mostrar_mensaje("The can is full, but too heavy for your bag: it's on the ground", 3.0)
	else:
		mundo.mostrar_mensaje("Fuel can full (10 L)", 2.0)


func _terminar() -> void:
	set_process(false)
	gestor.mundo.hud.poner_construccion("")
	_avisar()
	if litros <= 0.05 and not rota:
		gestor.mundo.mostrar_mensaje("That was the last of the fuel here", 2.5)


func _avisar() -> void:
	if _sin_avisar > 0.0:
		_sin_avisar = 0.0
		gestor.cambiado(self)


# ---------------------------------------------------------------- guardar y online

func estado() -> Variant:
	return [litros, rota]


func poner_estado(v: Variant, _de_golpe := false) -> void:
	litros = v[0]
	rota = v[1]
