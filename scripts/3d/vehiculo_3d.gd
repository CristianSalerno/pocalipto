class_name Vehiculo
extends "res://scripts/3d/vehiculos/danos_vehiculo.gd"
## Un vehículo cualquiera, del auto al cisne a pedal. El mismo script sirve para los 32: lo que
## cambia está en datos/vehiculos.gd y en su modelo de Blender (assets/vehiculos/nuevos/).
##   fisica_vehiculo.gd  → cómo se mueve, choca y suena
##   danos_vehiculo.gd   → repuestos, nafta, vidrios, humo, fuego y explosión
##   este                → asientos, motor, luces, bocina, puertas, baúl, capó y online
##   especial_vehiculo.gd → la rareza de cada uno (sirena, cuchillas, acoplado, ataúd...)
## Antes de meterlo en el mundo: `modelo`, `semilla`, `mundo` y `name`.

const Especial := preload("res://scripts/3d/vehiculos/especial_vehiculo.gd")
const Genio := preload("res://scripts/3d/vehiculos/genio_vehiculo.gd")
const Blindaje := preload("res://scripts/3d/vehiculos/blindaje_vehiculo.gd")
const DatosObjetos := preload("res://datos/objetos.gd")
const ENVIOS := 1.0 / 15.0
const OJO := Vector3(0.0, 0.64, -0.26)  # del asiento (cadera) a los ojos
## Cajas de choque a mano donde el modelo tiene antenas, remos, chimeneas... (ancho, alto, largo; 0 = lo que mida)
const CAJAS := {
	"salchicha": Vector3(1.7, 1.5, 3.5), "golf": Vector3(0, 1.98, 0), "chocador": Vector3(0, 0.95, 0),
	"bus": Vector3(2.4, 0, 0), "blindado": Vector3(2.45, 2.5, 0), "bote": Vector3(1.5, 1.0, 4.06),
	"tractor": Vector3(0, 1.9, 0), "acoplado": Vector3(0, 1.86, 0), "trailer": Vector3(0, 1.0, 0), "buggy": Vector3(0, 1.75, 0),
	"silla": Vector3(0, 1.2, 0), "supermercado": Vector3(0, 1.1, 0), "cisne": Vector3(0, 1.4, 0),
	"lancha": Vector3(0, 1.4, 0), "cama": Vector3(0, 1.1, 0), "patrullero": Vector3(0, 1.6, 0),
	"lata_cargada": Vector3(0, 1.6, 0),
	"fm_golf": Vector3(0, 1.98, 0), "fm_buggy": Vector3(0, 1.75, 0), "fm_micro": Vector3(2.4, 2.75, 0),
	"fm_ahumadora": Vector3(0, 2.0, 0), "fm_bertha": Vector3(0, 2.7, 0),
	"helicoptero": Vector3(1.7, 2.3, 3.4),
}

var mi_asiento := 0  # dónde va sentada la persona de esta computadora (0 = no va)
var conduzco := false
var volante: Node3D
var factor_luz := 0.0:
	set(v):
		factor_luz = v
		if _luz_cabina:
			_luz_cabina.light_energy = 0.5 - v * 0.42
		_fuerza_faros()
var empujan := {}  # quién lo empuja → [segundos que le quedan, sentido]
var t_empuje := 0.0
var _t_envio_empuje := 0
var extra := {}  # lo propio de cada rareza: sirena prendida, sidecar suelto...
var maletero := {}  # letra → cantidad
var maletero_listo := false  # ya se sorteó lo que traía
var bocina := false
var tomado := false  # alguien lo usó: hay que guardarlo aunque sea de los de la calle
var piezas_blindaje: Node3D
var opticas: LucesVehiculo  # ruedas con detalle, bombitas, giros y halos (VR-01)

var _ang_volante := 0.0
var _arrancando := 0.0
var _giro_ruedas := {}  # rueda → [radio, ángulo]
var _quieto := 0.0
var _t_envio := 0.0
var _t_estado := 0.0
var _snd_bocina: AudioStreamPlayer3D
var _espera_bocina := 0.0
var _luz_cabina: OmniLight3D
var _pedal := 0.0
var _cop_pos := Vector3.ZERO
var _cop_giro := 0.0
var _cop_vel := Vector3.ZERO
var _cop_vieja := 9.0
var _abriendo := {}
var _snd_sirena: AudioStreamPlayer3D  # estas tres las usa especial_vehiculo.gd
var _t_bobada := 0.0
var _vuelta := 0.0


func _ready() -> void:
	SuavizadoVisual.poner(self)
	add_to_group("interactuables")
	add_to_group("vehiculos")
	datos = DATOS.de(modelo)
	origen = global_position
	cuerpo = Node3D.new()
	cuerpo.name = "Cuerpo"
	add_child(cuerpo)
	dibujo = ModeloVehiculo.new()
	cuerpo.add_child(dibujo)
	dibujo.armar(modelo, semilla)
	_medidas()
	if datos.agua:
		add_to_group("barcos")
	_preparar_fisica()
	for p in DATOS.partes_de(modelo):
		partes[p] = true
	energia_max = float(datos.tanque) if datos.energia != "" else 0.0
	energia = energia_max * 0.5
	if salud < 0.0:
		salud = vida_max * fraccion_inicial
	ruedas = dibujo.ruedas()
	for r in ruedas:
		_giro_ruedas[r] = [maxf(r.get_aabb().size.y * 0.5, 0.05), 0.0]
		if String(r.name).contains("_t"):
			_ejes_traseros.append(r)
	batalla = _medir_batalla()
	peso = PesoVehiculo.new(self)
	peso.preparar(ruedas)
	opticas = LucesVehiculo.new(self)
	Fisica.cambiada.connect(_cambio_interruptor)
	volante = dibujo.pieza("volante") if not datos.vuela else null  # la palanca no se agarra como un aro
	ojos = ojos_de(1)
	var boca := Node3D.new()  # donde se enchufa el cable o se mete el pico del bidón
	boca.name = "tanque_boca"
	boca.position = dibujo.marca("tanque", Vector3(medio_ancho, 0.8, medio_largo * 0.5))
	cuerpo.add_child(boca)
	_actualizar_estado()
	preload("res://scripts/3d/vehiculos/lluvia_vidrio.gd").poner_en(self)  # gotas en los vidrios y limpiaparabrisas


func _cambio_interruptor(clave: String, _valor: bool) -> void:
	if clave.begins_with("vr_") or clave == "vehiculos_reales" or clave == "":
		opticas.repasar()
		Especial.Remolque.repasar(self)
		_actualizar_estado()
		despertar()


func _medidas() -> void:
	_caja = dibujo.caja
	if datos.vuela:  # solo la cabina y el motor: ni las palas ni la cola
		_caja = AABB(Vector3(-0.85, 0.0, -2.1), Vector3(1.7, 2.3, 3.6))
	var c: Vector3 = CAJAS.get(modelo, Vector3.ZERO)
	var ancho := c.x if c.x > 0.0 else (_caja.size.x - (0.25 if dibujo.piezas.has("espejo_i") else 0.0))
	var alto := c.y if c.y > 0.0 else _caja.end.y
	var largo := c.z if c.z > 0.0 else _caja.size.z
	medio_ancho = ancho * 0.5
	medio_largo = largo * 0.5
	alto_choque = alto
	var abajo := 0.05 if datos.vuela else (0.2 if not datos.agua else -0.2)
	var forma := BoxShape3D.new()
	forma.size = Vector3(ancho, alto - abajo, largo)
	var choque := CollisionShape3D.new()
	choque.shape = forma
	choque.position = Vector3(0.0, abajo + (alto - abajo) * 0.5, _caja.get_center().z)
	add_child(choque)


func _medir_batalla() -> float:
	var a := INF
	var b := -INF
	for r in ruedas:
		var z: float = dibujo.to_local(r.global_position).z
		a = minf(a, z)
		b = maxf(b, z)
	return clampf(b - a, 0.6, 5.0) if b > a + 0.3 else maxf(medio_largo * 1.1, 0.6)


## Cómo aparece tirado en la calle (viene de DATOS.estado_al_azar).
func empezar_en_la_calle(e: Dictionary) -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla + 77
	salud = vida_max * float(e.salud)
	energia = energia_max * float(e.energia)
	for p in e.faltan:
		partes[p] = false
	var roto: float = e.roto
	dibujo.desgaste(clampf(roto * 0.9 + azar.randf() * 0.15, 0.0, 1.0), clampf(0.35 + roto * 0.6, 0.0, 1.0))
	match String(e.estado):
		"explotado", "quemado":
			explotado = true
			_quemado_de_antes(azar)
		_:
			for i in int(roundf(roto * 5.0)):
				_golpe_al_azar(azar)
			for n in dibujo.piezas.keys():
				if _minimo(n) < 10.0 and not String(n).begins_with("puerta") and azar.randf() < roto * 0.3:
					dibujo.quitar(n)
			for v in dibujo.vidrios():
				if dibujo.tiene(v) and azar.randf() < roto * 0.35:
					dibujo.rajar(v, azar.randf_range(0.2, 0.7))
			if e.estado == "ardiendo":  # arde desde hace rato: ya no explota, solo queda el fuego
				explotado = true
				_quemado_de_antes(azar)
				ardiendo = true
	if not e.get("cuidado", false):  # (los de una aldea tienen quien los cuide: sin averías)
		Averias.sortear(self, String(e.estado))
	_repasar_averia()
	Especial.mostrar(self)
	_actualizar_estado()


func _quemado_de_antes(azar: RandomNumberGenerator) -> void:
	salud = 0.0
	energia = 0.0
	for p in partes:
		partes[p] = false
	dibujo.quemar(azar)
	for v in dibujo.vidrios():
		dibujo.quitar(v)
	for n in ["capo", "baul", "puerta_1i", "puerta_1d", "paragolpes_del", "paragolpes_tras", "lente_di", "lente_dd", "salchicha"]:
		if dibujo.tiene(n) and azar.randf() < 0.55:
			dibujo.quitar(n)


func _golpe_al_azar(azar: RandomNumberGenerator) -> void:
	var lado := azar.randi() % 4
	var p := Vector3(azar.randf_range(-0.8, 0.8) * medio_ancho, azar.randf_range(0.4, 0.8) * minf(alto_choque, 1.4), 0)
	p.z = azar.randf_range(-0.9, 0.9) * medio_largo
	match lado:
		0: p.z = -medio_largo
		1: p.z = medio_largo
		2: p.x = -medio_ancho
		3: p.x = medio_ancho
	dibujo.abollar(p, azar.randf_range(0.05, 0.14))


func abollar_al_azar() -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla + 5
	for i in 3:
		_golpe_al_azar(azar)


# --- Asientos ----------------------------------------------------------------

func asientos() -> int:
	return 1 if va_de_pie() else dibujo.asientos()


func va_de_pie() -> bool:
	return modelo in ["monopatin", "segway"]


## Lugar de la cadera de quien va en ese asiento (dentro del cuerpo del vehículo).
func sitio(asiento: int) -> Transform3D:
	if va_de_pie():
		var pies: Transform3D = dibujo.marcas.get("asiento_1_pie", Transform3D.IDENTITY)
		return Transform3D(Basis.IDENTITY, pies.origin + Vector3(0, 0.95, 0))
	var t: Transform3D = dibujo.marcas.get("asiento_%d" % asiento, Transform3D(Basis.IDENTITY, Vector3(0, 0.6, 0)))
	if asiento == 5 and modelo == "blindado":
		t = _con_pieza("torreta", t)
	elif asiento == 3 and modelo == "sidecar":
		t = _con_pieza("sidecar", t)
	return t


## Mueve un punto fijo del modelo junto con la pieza que lo lleva.
func _con_pieza(nombre: String, t: Transform3D) -> Transform3D:
	var p := dibujo.pieza(nombre)
	if p == null:
		return t
	return p.transform * dibujo.reposo(nombre).affine_inverse() * t


func ojos_de(asiento: int) -> Vector3:
	var t := sitio(asiento)
	if va_de_pie():
		return t.origin + Vector3(0, 0.62, 0.16)  # un poco atrás: se ven el manillar y las manos
	var ojo := t.origin + t.basis * OJO
	var vidrio := dibujo.pieza("vidrio_parabrisas")
	if vidrio and t.basis.z.z > 0.9 and asiento <= 2:
		# Los de adelante miran por el medio del parabrisas, sin tener el techo encima
		var caja := dibujo.reposo("vidrio_parabrisas") * vidrio.get_aabb()
		ojo.y = clampf(caja.position.y + caja.size.y * 0.66, ojo.y - 0.08, ojo.y + 0.16)
		ojo.z = clampf(caja.end.z + 0.30, ojo.z - 0.24, ojo.z)
		if asiento == 1 and volante:
			ojo.z = maxf(ojo.z, dibujo.reposo("volante").origin.z + 0.36)
	elif asiento == 1 and volante:
		# Sin parabrisas: cerca del volante, que si no los brazos no llegan y se les ve el corte
		ojo.z = minf(ojo.z, dibujo.reposo("volante").origin.z + 0.46)
	return ojo


## Cuánto baja la mirada en reposo: lo justo para ver el volante o el manillar con las manos.
func cabeceo_de(asiento: int) -> float:
	if asiento != 1:
		return -0.15
	if volante:
		# Volantes muy bajos (carrito de golf, cortadora): se mira un poco más abajo para verlos
		var v := dibujo.reposo("volante").origin - ojos_de(1)
		return clampf(0.50 - atan2(-v.y, maxf(-v.z, 0.05)), -0.42, -0.15)
	var a = agarre(-1.0)
	var b = agarre(1.0)
	if a == null or b == null:
		return -0.15
	var d: Vector3 = (a + b) * 0.5 - ojos_de(1)
	return clampf(0.46 - atan2(-d.y, maxf(-d.z, 0.05)), -0.58, -0.15)


func radio_volante() -> float:
	return volante.get_aabb().size.x * 0.48


## Dónde agarra cada mano (-1 izquierda, 1 derecha), dentro del cuerpo. null = no agarra nada.
func agarre(lado: float) -> Variant:
	if datos.vuela:
		var mano: Transform3D = dibujo.marcas["mano_i" if lado < 0.0 else "mano_d"]
		return mano.origin
	if volante and dibujo.tiene("volante"):
		var r: float = volante.get_aabb().size.x * 0.48
		var a := clampf(_ang_volante, -0.8, 0.8)
		return dibujo.reposo("volante") * (Basis(Vector3.UP, a) * Vector3(lado * r * 0.97, 0.0, -r * 0.22))
	var remo := dibujo.pieza("remo_i" if lado < 0.0 else "remo_d")
	if remo:
		var caja := remo.get_aabb()
		return remo.transform * Vector3(caja.end.x - 0.09 if lado < 0.0 else caja.position.x + 0.09, 0.0, 0.0)
	var m := "mano_i" if lado < 0.0 else "mano_d"
	if not dibujo.marcas.has(m):
		var barra := dibujo.pieza("manillar")
		if barra == null:
			return null
		var c := barra.get_aabb()
		return barra.transform * (c.get_center() + Vector3(lado * c.size.x * 0.22, 0, 0))
	var t: Transform3D = dibujo.marcas[m]
	return _con_pieza("manillar", t).origin


func fase_pedal() -> float:
	return _pedal


func asiento_libre() -> int:
	if not ocupantes.has(1):
		return 1
	var cerca := 0
	var d := INF
	for i in range(2, asientos() + 1):
		if ocupantes.has(i):
			continue
		if modelo == "sidecar" and i == 3 and extra.get("suelto", false):
			continue
		var dd := 0.0
		if mundo:
			dd = (global_transform * sitio(i).origin).distance_to(mundo.jugador.global_position)
		if dd < d:
			d = dd
			cerca = i
	return cerca


## La persona de esta computadora se sienta (o cambia de asiento).
func sentarse(asiento: int) -> void:
	var yo: int = Red.mi_id()
	for i in ocupantes.keys():
		if ocupantes[i] == yo:
			ocupantes.erase(i)
	ocupantes[asiento] = yo
	mi_asiento = asiento
	tomado = true
	_asientos_cambiaron()
	if asiento == 1:
		dueno = yo
		if factor_luz > 0.35 and datos.luz > 0.0 and not explotado:
			luces_on = true
		avisar()
	_crear_sonidos()
	_actualizar_estado()
	Red.vehiculo_sentarse(String(name), asiento)


## (anfitrión) El que lo manejaba se cayó de la partida: rueda hasta pararse, con el motor y las luces apagados.
func sin_conductor() -> void:
	motor_encendido = false
	luces_on = false
	bocina = false
	gas = 0.0
	giro_pedido = 0.0
	pide_adelante = 0.0
	pide_lado = 0.0
	_actualizar_estado()
	avisar()


## Alguien lo empuja a mano (1 hacia delante, -1 hacia atrás). Se llama seguido mientras empuja: cada
## llamada vale 0,4 s. `quien`: un número por persona (el id de red del jugador, el de la instancia si no).
func empujar_con(quien: int, sentido: float) -> void:
	if not mio():
		if Time.get_ticks_msec() - _t_envio_empuje < 120:
			return
		_t_envio_empuje = Time.get_ticks_msec()
	if _delego("empujar_con", [quien, sentido]):
		return
	empujan[quien] = [Averias.CADUCA, signf(sentido)]
	despertar()


## La función simple del empuje: un paso de `quienes` personas empujando a la vez.
func empujar_entre(quienes: int, sentido: float, delta: float) -> void:
	Averias.empujar_entre(self, quienes, sentido, delta)


func levantarse() -> void:
	var yo: int = Red.mi_id()
	for i in ocupantes.keys():
		if ocupantes[i] == yo:
			ocupantes.erase(i)
	if conduzco:
		extra.erase("empujado")  # sin batería hay que volver a empujarlo
		motor_encendido = false
		luces_on = false
		bocina = false
		gas = 0.0
		giro_pedido = 0.0
		pide_adelante = 0.0
		pide_lado = 0.0
		freno_forzado = false
		avisar()
	mi_asiento = 0
	_asientos_cambiaron()
	Red.vehiculo_sentarse(String(name), 0)
	_actualizar_estado()


## Lo dice el anfitrión: quién va en cada lugar y quién lo maneja.
func poner_asientos(quienes: Dictionary, quien_manda: int) -> void:
	ocupantes = quienes.duplicate()
	dueno = quien_manda
	var yo: int = Red.mi_id()
	var antes := mi_asiento
	mi_asiento = 0
	for i in ocupantes:
		if ocupantes[i] == yo:
			mi_asiento = i
	_asientos_cambiaron()
	if ocupantes.has(1):
		_crear_sonidos()
	if antes > 0 and mi_asiento == 0 and mundo and mundo.coche_actual == self:
		mundo.bajar_del_coche(true)
		mundo.mostrar_mensaje("Somebody got that seat first", 2.0)
	elif mi_asiento > 0 and mundo and mundo.coche_actual == self:
		mundo.mi_asiento = mi_asiento  # (el anfitrión puede haberte dado otro)


func _asientos_cambiaron() -> void:
	conduzco = mi_asiento == 1
	conducido = ocupantes.has(1)
	despertar()


func es_mio_el_viaje() -> bool:
	return conduzco


func _viaja_alguien_de_aca() -> bool:
	return mi_asiento > 0


# --- Motor -------------------------------------------------------------------

## Por qué no anda ("" = anda). Es lo que se le dice a quien pisa el acelerador.
func porque_no_arranca() -> String:
	if explotado:
		return "It's a wreck"
	if datos.velocidad <= 0.0:
		return "It has no engine: hitch it to a tractor"
	if volcado:
		return "It's on its side"
	if le_falta("bateria") and not (extra.get("empujado", false) and datos.energia != "electrica"):
		return "Dead: there's no battery"
	if le_falta("motor"):
		return "The engine is broken"
	if salud <= 0.0:
		return "Too smashed up: use a mechanic kit"
	if datos.energia != "" and energia <= 0.0:
		return "Flat battery: plug it in" if datos.energia == "electrica" else "Out of fuel"
	if hondo_agua > 0.8 and not datos.agua:
		return "The engine is under water"
	return ""


func puede_arrancar() -> bool:
	return porque_no_arranca() == ""


func motor_andando() -> bool:
	if datos.energia == "":
		return conducido and salud > 0.0 and not explotado
	return motor_encendido


func _paso_motor(delta: float) -> void:
	if datos.energia == "" or explotado:
		return
	if motor_encendido:
		var gasto := absf(velocidad) * delta / (float(datos.alcance) * DATOS.RINDE) * energia_max
		if datos.desventaja == "carga_pesa":
			gasto *= 1.0 + 0.35 * maxf(ocupantes.size() - 1, 0) + minf(maletero_usados() * 0.03, 1.0)
		if datos.vuela:
			gasto = Vuelo.gasto(self, delta)
		energia = maxf(energia - gasto - energia_max / (1800.0 * DATOS.RINDE) * delta, 0.0)
		if le_falta("radiador") and absf(gas) > 0.1:  # sin radiador se recalienta
			salud = maxf(salud - vida_max * 0.006 * delta, vida_max * 0.04)
		if datos.desventaja == "se_moja":
			_mojar_bateria(delta)
		if conduzco:
			Genio.paso(self, delta)
		var falla := porque_no_arranca()
		if falla != "":
			motor_encendido = false
			_arrancando = -1.5
			_sonar("arranque_falla", 0.8)
			if _viaja_alguien_de_aca():
				mundo.mostrar_mensaje(falla, 3.0)
			_actualizar_estado()
			avisar()
	elif conduzco:
		if _arrancando < 0.0:
			_arrancando = minf(_arrancando + delta, 0.0)
		elif absf(gas) > 0.1:
			if _arrancando == 0.0:
				var falla := porque_no_arranca()
				if falla != "":
					_arrancando = -1.4
					if datos.energia == "nafta" and not le_falta("bateria"):
						_sonar("arranque_falla", 0.8, datos.tono)
					else:
						_sonar("luz_clic", 0.8)
					mundo.mostrar_mensaje(falla, 2.5)
					return
				if datos.energia == "nafta":
					_sonar("arranque", 0.8, clampf(datos.tono, 0.7, 1.5))
			_arrancando += delta
			if _arrancando > (0.55 if datos.energia == "nafta" else 0.1):
				if Genio.no_quiso(self):
					_arrancando = -0.9
					return
				_arrancando = 0.0
				motor_encendido = true
				_actualizar_estado()
				avisar()
		else:
			_arrancando = 0.0


## Los que se llevan mal con el agua: charco hondo, o lluvia fuerte con el vidrio roto.
func _mojar_bateria(delta: float) -> void:
	var moja := hondo_agua > 0.25
	if not moja and mundo and mundo.get("clima") and mundo.clima.valor("lluvia") > 0.55:
		for v in dibujo.vidrios():
			if not dibujo.tiene(v):
				moja = true
				break
	extra["agua"] = clampf(float(extra.get("agua", 0.0)) + (delta if moja else -delta * 0.5), 0.0, 12.0)
	if extra["agua"] > (2.0 if hondo_agua > 0.25 else 11.0) and not le_falta("bateria"):
		extra["agua"] = 0.0
		partes["bateria"] = false
		_sonar_uno("luz_chispazo", 3, global_position, 1.0)
		_repasar_averia()
		if _viaja_alguien_de_aca():
			mundo.mostrar_mensaje("Water got in: the battery is fried", 3.5)


func nivel_ruido() -> float:
	if not motor_encendido and datos.energia != "":
		return 0.2
	return (1.5 + absf(velocidad) / VELOCIDAD_MAX * 1.5) * float(datos.ruido)


# --- Luces y bocina ----------------------------------------------------------

func alternar_luces() -> void:
	if datos.luz <= 0.0:
		mundo.mostrar_mensaje("No lights on this one", 1.5)
		return
	if le_falta("bateria"):
		mundo.mostrar_mensaje("No battery, no lights", 1.5)
		return
	luces_on = not luces_on
	_sonar("luz_clic", 0.8)
	_actualizar_estado()
	avisar()


func _crear_faros() -> void:
	for lado in ["i", "d"]:
		var m := "faro_" + String(lado)
		if not dibujo.marcas.has(m):
			continue
		var f := SpotLight3D.new()
		f.name = m
		EstiloLuces.faro_coche(f)
		cuerpo.add_child(f)
		# un poco por delante de la chapa: así el propio vehículo no se ilumina ni se hace sombra
		f.position = dibujo.marca(m) + Vector3(0, 0, -0.18)
		f.rotation = Vector3(deg_to_rad(-7.0), deg_to_rad(3.0 if lado == "i" else -3.0), 0)
		f.set_meta("lente", "lente_d" + String(lado))
		f.set_meta("energia", f.light_energy)
		faros.append(f)
		if opticas:
			opticas._haz(f)
	if not faros.is_empty():
		_luz_cabina = OmniLight3D.new()
		_luz_cabina.light_color = Color(0.75, 0.95, 0.85)
		_luz_cabina.omni_range = 1.3
		_luz_cabina.light_volumetric_fog_energy = 0.0
		_luz_cabina.light_energy = 0.5 - factor_luz * 0.42
		_luz_cabina.position = ojos_de(1) + Vector3(0, -0.1, -0.35)
		cuerpo.add_child(_luz_cabina)


func _actualizar_estado() -> void:
	super()
	var con_luz := luces_on and not explotado and not le_falta("bateria")
	if con_luz and faros.is_empty():
		_crear_faros()
	for f in faros:
		var lente: String = f.get_meta("lente")
		var sana := not dibujo.piezas.has(lente) or dibujo.tiene(lente)
		f.visible = con_luz and sana
	_fuerza_faros()
	if _luz_cabina:
		_luz_cabina.visible = con_luz and desde_dentro and not datos.abierto
	if opticas == null or not PesoVehiculo.on("opticas"):
		dibujo.poner("luces", 1.0 if con_luz else 0.0)
	elif opticas.despiertas():
		despertar()  # la bombita calienta o se enfría de a poco
	dibujo.poner("tablero", 1.0 if (motor_encendido or con_luz) else 0.0)
	dibujo.poner("dentro", 1.0 if desde_dentro else 0.0)
	dibujo.poner("techado", 1.0 if desde_dentro and not datos.abierto else 0.0)
	dibujo.poner("sirena", 1.0 if extra.get("sirena", false) and not explotado else 0.0)


## De día los faros casi no se notan: a plena fuerza quemaban el suelo de blanco.
func _fuerza_faros() -> void:
	for f in faros:
		f.light_energy = float(f.get_meta("energia")) * float(datos.luz) * lerpf(0.06, 1.0, clampf(factor_luz * 1.4, 0.0, 1.0))


func _luces_de_freno(delta: float) -> void:
	opticas.paso(delta)


## ¿Los faros le dan en la cara a quien está ahí?
func deslumbra(pos: Vector3) -> bool:
	if not luces_on or explotado or faros.is_empty():
		return false
	var a := pos - global_position
	a.y = 0.0
	var d := a.length()
	return d < 13.0 and d > 0.5 and (a / d).dot(-global_transform.basis.z) > 0.9


func poner_bocina(si: bool) -> void:
	if datos.bocina <= 0.0 or si == bocina:
		return
	bocina = si and not explotado
	_espera_bocina = 0.0
	despertar()


func _paso_bocina(delta: float) -> void:
	if bocina and _snd_bocina == null:
		_snd_bocina = EfectosFisica.crear_bucle(self, "bocina", 90.0)
	if _snd_bocina:
		EfectosFisica.ajustar_bucle(_snd_bocina, 1.0 if bocina else 0.0, datos.bocina, delta * 3.0)
	if bocina and mio():
		_espera_bocina -= delta
		if _espera_bocina <= 0.0:
			_espera_bocina = 1.0
			if mundo and mundo.energia_mundo:
				mundo.energia_mundo.ruido(global_position, 60.0 if datos.bocina < 1.9 else 35.0)


# --- Cada paso ---------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_espera_golpe = maxf(_espera_golpe - delta, 0.0)
	if datos.agua and not conducido and String(extra.get("sobre", "")) == "" and _lejos_de_todo():
		return
	if _descansa_lejos(delta):
		return
	if Especial.mueve(self, delta):  # lo arrastra otro (acoplado) o lo llevan plegado
		_medir_movimiento(delta)
		if mio():
			_enviar(delta)
	elif mio():
		if conduzco:
			_leer_teclas()
		elif not conducido:
			gas = 0.0
			if remolcado <= 0.0:  # de la cuerda, las ruedas miran hacia donde tiran
				giro_pedido = 0.0
		_paso_motor(delta)
		_mover(delta)
		_medir_movimiento(delta)
		_paso_fuego(delta)
		_enviar(delta)
	else:
		_seguir_copia(delta)
	Especial.paso(self, delta)
	_paso_bocina(delta)
	_luces_de_freno(delta)
	_dormir_si_puede(delta)


var _calma_lejos := 0.0

## (31/12, "autos_dormidos") Enganchado o cargado sobre otro no se duerme nunca (tiene que seguirlo), pero si está
## a más de 60 m y el que lo lleva también está quieto, no hay nada que calcular.
func _descansa_lejos(delta: float) -> bool:
	if conducido or bocina or _avisar or ardiendo or empujado > 0.0 or remolcado > 0.0 or vel.length_squared() > 0.01 or Red.activa() \
			or int(extra.get("mano", 0)) != 0 or extra.get("cuerda") is Array or extra.get("punta") is Array \
			or not Ajustes.con_ahorro("autos_dormidos") or not _lejos_de_todo(3600.0):
		_calma_lejos = 0.0
		return false
	var otro := String(extra.get("tira", ""))
	if otro == "":
		otro = String(extra.get("sobre", ""))
	if otro == "":
		return false  # (el suelto se duerme del todo: _dormir_si_puede)
	var lleva := get_parent().get_node_or_null(NodePath(otro))
	if lleva == null or not "vel" in lleva or lleva.conducido or lleva.vel.length_squared() > 0.01:
		_calma_lejos = 0.0
		return false
	_calma_lejos += delta
	return _calma_lejos > 0.5


func _lejos_de_todo(tope := 2500.0) -> bool:
	var cam := get_viewport().get_camera_3d()
	return cam != null and cam.global_position.distance_squared_to(global_position) > tope


var _espacio_es_caballito := false


func _leer_teclas() -> void:
	if mundo and (mundo.get_tree().get_first_node_in_group("dialogo_abierto") or not mundo.jugador.puede_moverse):
		gas = 0.0
		giro_pedido = 0.0
		pide_caballito = false
		pide_adelante = 0.0
		pide_lado = 0.0
		return
	if datos.vuela:
		Vuelo.leer_teclas(self)
		return
	gas = Input.get_axis("mover_abajo", "mover_arriba")
	giro_pedido = Input.get_axis("mover_derecha", "mover_izquierda")
	freno_mano = Input.is_action_pressed("rodar")
	if datos.caballito > 0.0 and Fisica.on("moto_nueva"):
		# Con gas, el espacio levanta la rueda; sin gas, frena. Si venías en caballito y aflojas el gas
		# con el espacio apretado, no se clava: hay que soltarlo y volver a apretar.
		_espacio_es_caballito = freno_mano and (gas > 0.1 or _espacio_es_caballito)
		pide_caballito = _espacio_es_caballito and gas > 0.1
		freno_mano = freno_mano and not _espacio_es_caballito
	else:
		pide_caballito = false


func _dormir_si_puede(delta: float) -> void:
	if conducido or absf(velocidad) > 0.05 or vel.length_squared() > 0.01 or bocina or _avisar \
			or (ardiendo and not explotado) or datos.agua or Especial.despierto(self) or Vuelo.despierto(self) or opticas.despiertas() \
			or (_tumbo > 0.0 and _tumbo < 1.0) or (volcado and _tumbo < 1.0):
		_quieto = 0.0
		return
	_quieto += delta
	# (31/12: recién creado y lejos, con un cuarto de segundo quieto alcanza: cada uno costaba medio milisegundo por paso)
	if _quieto > 1.5 or _quieto > 0.25 and Ajustes.con_ahorro("autos_dormidos") and _lejos_de_todo(3600.0):
		_quieto = 0.0
		set_physics_process(false)


func recibir_empujon(impulso: Vector3, punto: Vector3) -> void:
	if _delego("recibir_empujon", [impulso, punto]):
		return
	super(impulso, punto)
	despertar()


func al_volcar() -> void:
	motor_encendido = false
	_actualizar_estado()
	avisar()
	_caer_los_de_adentro()


func _caer_los_de_adentro() -> void:
	if _viaja_alguien_de_aca() and mundo:
		mundo.herir_en_vehiculo(12.0)
		mundo.mostrar_mensaje("You rolled it!", 2.5)
		mundo.bajar_del_coche(true)


func enderezar() -> void:
	if _delego("enderezar", []):
		return
	volcado = false
	_sonar_uno("golpe_metal", 3, global_position, 0.9)
	avisar()


# --- Lo que se mueve a la vista ------------------------------------------------

func _animar(delta: float) -> void:
	var nueva := peso != null and peso.usa_suspension()
	if nueva:
		if mio() and not peso.usa_peso():
			peso.rodar(freno_mano, delta)
		peso.poner_ruedas(delta, _giro_ruedas)
	for r in _giro_ruedas:
		if nueva and r.get_parent() == dibujo:
			continue
		var g: Array = _giro_ruedas[r]
		g[1] = fposmod(g[1] - velocidad * delta / g[0], TAU)
		var nombre := String(r.name)
		var rep := dibujo.reposo(nombre)
		var dobla := nombre in ["rueda_di", "rueda_dd", "rueda_d"] and r.get_parent() is ModeloVehiculo
		var b := Basis(Vector3.UP, angulo_ruedas) if dobla else Basis.IDENTITY
		r.transform = Transform3D(b * rep.basis * Basis(Vector3.RIGHT, g[1]), rep.origin)
	for n in ["manillar", "horquilla"]:
		var m := dibujo.pieza(n)
		if m:
			var rep2 := dibujo.reposo(n)
			var acostado := Basis(Vector3.BACK, -angulo_ruedas * 0.5) if modelo == "segway" else Basis(Vector3.UP, clampf(angulo_ruedas, -0.32, 0.32) if n == "manillar" else angulo_ruedas)
			m.transform = Transform3D(rep2.basis * acostado, rep2.origin)
	if volante:
		var falta := giro_volante * VUELTA_VOLANTE - _ang_volante
		_ang_volante += clampf(falta * (1.0 - exp(-9.0 * delta)), -GIRO_VOLANTE_MAX * delta, GIRO_VOLANTE_MAX * delta)
		var rep3 := dibujo.reposo("volante")
		volante.transform = Transform3D(rep3.basis * Basis(Vector3.UP, _ang_volante), rep3.origin)
	if dibujo.piezas.has("pedales"):
		_pedal = fposmod(_pedal - velocidad * delta * 1.9, TAU)
		var ped := dibujo.pieza("pedales")
		var rep4 := dibujo.reposo("pedales")
		ped.transform = Transform3D(rep4.basis * Basis(Vector3.RIGHT, _pedal), rep4.origin)
	Especial.animar(self, delta)


## Abre o cierra despacio una puerta, el capó o el baúl.
func alto_caja() -> float:
	return _caja.end.y


func mover_pieza(n: String, hasta: float, segundos := 0.35) -> void:
	if not dibujo.tiene(n) or is_equal_approx(dibujo.abierto(n), hasta):
		return
	var viejo: Tween = _abriendo.get(n)
	if viejo:
		viejo.kill()
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_BACK if hasta > 0.5 else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(c: float) -> void: dibujo.abrir(n, c), dibujo.abierto(n), hasta, segundos)
	_abriendo[n] = tw
	Red.vehiculo_puerta(String(name), n, hasta)


## De qué modelo copia las puertas y los asientos (él mismo, salvo los de las aldeas).
func familia() -> String:
	return modelo if datos.familia == "" else String(datos.familia)


## La puerta por la que se entra a ese asiento ("" = se salta adentro).
func puerta_de(asiento: int) -> String:
	if datos.abierto:
		return ""
	if familia() == "bus":
		return "puerta_1d"
	var s := sitio(asiento).origin
	var mejor := ""
	var d := 1.6
	for n in ["puerta_1i", "puerta_1d", "puerta_2i", "puerta_2d", "puerta_tras_i", "puerta_tras_d"]:
		if not dibujo.tiene(n):
			continue
		var dd := absf(_centro_de(n).z - s.z) + (0.0 if signf(_centro_de(n).x) == signf(s.x) or absf(s.x) < 0.1 else 0.8)
		if dd < d:
			d = dd
			mejor = n
	return mejor


## Dónde se para quien va a subir o acaba de bajar de ese asiento (dentro del vehículo).
func lado_de(asiento: int) -> Vector3:
	if familia() == "bus":
		return Vector3(medio_ancho + 0.55, 0, -1.6)
	var s := sitio(asiento).origin
	if familia() == "camioneta" and asiento > 2 or modelo == "ambulancia" and asiento > 2 or modelo == "blindado" and asiento > 2:
		return Vector3(0, 0, _caja.end.z + 0.6)
	var lado := 1.0 if s.x > 0.05 else -1.0
	return Vector3(lado * (medio_ancho + 0.5), 0, clampf(s.z, _caja.position.z, _caja.end.z) + 0.05)


func vista_interior(si: bool) -> void:
	if desde_dentro == si:
		return
	desde_dentro = si
	_actualizar_estado()
	if _snd_motor and is_inside_tree():
		create_tween().tween_method(func(c: float) -> void: EfectosFisica.corte_de_canal(CANAL, c),
			CORTE_FUERA if si else CORTE_DENTRO, CORTE_DENTRO if si else CORTE_FUERA, 0.35)


# --- Con qué se encuentra quien se acerca a pie ----------------------------------

var alcance_tarea: float:
	get:
		return maxf(medio_largo, medio_ancho) + 2.0


## Lo cerca que está un punto de la chapa (los largos no se miden desde el medio).
func distancia_a(pos: Vector3) -> float:
	var p := to_local(pos)
	var dx := maxf(absf(p.x) - medio_ancho, 0.0)
	var dz := maxf(maxf(_caja.position.z - p.z, p.z - _caja.end.z), 0.0)
	return Vector2(dx, dz).length()


func _zona() -> String:
	var p := to_local(mundo.jugador.global_position)
	if va_de_pie() or medio_largo < 1.3 or medio_ancho < 0.5:  # los chicos y los angostos (bici de carga): al lado es siempre al lado
		if p.z < _caja.position.z + 0.1 and absf(p.x) < medio_ancho:
			return "frente"
		if p.z > _caja.end.z - 0.1 and absf(p.x) < medio_ancho:
			return "atras"
		return "lado"
	if p.z < _caja.position.z + 0.25:
		return "frente"
	if p.z > _caja.end.z - 0.25:
		return "atras"
	return "lado"


func _accion() -> String:
	if volcado and not explotado:
		return "enderezar"
	var z := _zona()
	if datos.vuela and z != "lado":  # el motor va atrás y el cajón de la carga en el morro
		z = "atras" if z == "frente" else "frente"
	if explotado:
		return "baul" if huecos_maletero() > 0 else ""
	if modelo == "trailer":  # nadie viaja arriba: lo único que se abre es el cajón de la lanza
		return "baul"
	if z == "frente" and not partes.is_empty():
		return "capo"
	if z == "atras" and huecos_maletero() > 0:
		return "baul"
	if z == "lado" and to_local(mundo.jugador.global_position).x > 0.0 and hay_cabina():
		return "cabina"
	if datos.velocidad <= 0.0 and huecos_maletero() > 0 and z == "lado":
		return "subir"
	return "subir"


func texto_accion() -> String:
	match _accion():
		"enderezar": return "Flip it back"
		"baul": return "Search the wreck" if explotado else ("Open the tool box" if modelo == "trailer" else "Open the trunk")
		"capo": return "Open the hood" if dibujo.piezas.has("capo") else "Check the parts"
		"cabina": return "Search the glovebox and seats"
		"subir": return "Get in" if not datos.abierto else "Hop on"
	return ""


func pistas_accion() -> Array:
	var l: Array = []
	var a := _accion()
	if a != "":
		var detalle := ""
		if a == "subir" and not explotado:
			detalle = resumen()
		l.append({"accion": "interactuar", "texto": texto_accion(), "detalle": detalle})
	if ardiendo and not explotado:
		l.append({"accion": "reparar", "texto": "Put the fire out", "detalle": "1 Water" if not inapagable else "Battery fire: run!"})
	elif not explotado and necesita_chapa() and mundo.mochila.cantidad(DatosObjetos.OBJETOS["x"].nombre) > 0:
		l.append({"accion": "reparar", "texto": Averias.que_arreglar(self), "detalle": "1 Mechanic kit"})
	var esp := Especial.texto(self, false)
	if esp != "":
		l.append({"accion": "fabricar", "texto": esp, "detalle": ""})
	return l


## Una línea con lo que hay que saber: qué le falta y cuánta nafta tiene.
func resumen() -> String:
	if explotado:
		return "Wreck"
	var faltas: PackedStringArray = []
	for p in partes:
		if not partes[p]:
			faltas.append(String(DATOS.PARTES[p].texto))
	if not faltas.is_empty():
		return ", ".join(faltas).capitalize()
	if datos.energia == "":
		return ""
	var pega := (" · worn brakes" if Averias.frenos_gastados(self) else "") + (" · leaking fuel" if Averias.pierde(self) else "")
	if energia <= 0.0:
		return "Flat battery" if datos.energia == "electrica" else "Empty tank"
	var pc := int(ceilf(energia / energia_max * 100.0))
	return ("Charge %d%%" if datos.energia == "electrica" else "Fuel %d%%") % pc + pega


func usar(principal: Node) -> void:
	mundo = principal
	tomado = true
	match _accion():
		"enderezar":
			principal.empezar_tarea(self, "Flipping it back...", 4.0, enderezar)
		"capo":
			principal.abrir_capo(self)
		"baul":
			if Especial.antes_de_abrir(self):
				return
			principal.abrir_maletero(self)
		"cabina":
			if Especial.antes_de_abrir(self):
				return
			for p in puertas_del_acompanante():
				mover_pieza(p, 1.0, 0.4)
			_sonar("puerta_abre", 1.0)
			principal.empezar_tarea(self, "Searching the glovebox...", 1.6, revisar_cabina)
			principal.tarea["gesto"] = func(): principal.jugador.gesto_mano = 0.4
		"subir":
			if Especial.antes_de_abrir(self):
				return
			if asiento_libre() == 0:
				principal.mostrar_mensaje("It's full", 1.5)
				return
			principal.subir_bajar.subir_al_coche(self)


func arreglar_averia() -> void:
	for p in partes:
		partes[p] = true
	salud = maxf(salud, vida_max * 0.3)
	_repasar_averia()
	_actualizar_estado()


## Cambia algo propio de este vehículo, acá y en las demás computadoras.
func poner_extra(clave: String, valor: Variant) -> void:
	if not mio():
		Red.vehiculo_pedir(String(name), "poner_extra", [clave, valor])
	extra[clave] = valor
	tomado = true
	Especial.mostrar(self)
	_actualizar_estado()
	despertar()
	if mio():
		avisar()


func blindar(nivel: int) -> void:
	blindaje = nivel
	if is_instance_valid(piezas_blindaje):
		piezas_blindaje.queue_free()
	piezas_blindaje = Blindaje.armar(self, nivel)
	avisar()


# --- Baúl --------------------------------------------------------------------

func huecos_maletero() -> int:
	return int(datos.maletero)


func partes_del_baul() -> Array:
	var l: Array = []
	for n in ["baul", "puerta_tras_i", "puerta_tras_d"]:
		if dibujo.piezas.has(n):
			l.append(n)
	return l


## ¿Queda algo en la guantera y los asientos? Se mira desde el lado del acompañante; del otro se sube siempre.
func hay_cabina() -> bool:
	if datos.abierto or explotado or huecos_maletero() < 2 or extra.get("cabina", false) or not Botin.CABINA.has(_clase_cabina()):
		return false
	if absf(velocidad) > 0.5 or asiento_libre() != 1:
		return false
	return true


func _clase_cabina() -> String:
	var c := Botin.clase_de_vehiculo(modelo)
	return "auto" if c in ["lata", "golosinas", "funebre"] else c


func puertas_del_acompanante() -> Array:
	return ["puerta_1d"].filter(func(n): return dibujo.piezas.has(n))


func revisar_cabina() -> void:
	if extra.get("cabina", false):
		return
	for p in puertas_del_acompanante():
		mover_pieza(p, 0.0, 0.5)
	if mio():
		pedir_cabina(Red.mi_id())
	else:
		Red.vehiculo_pedir(String(name), "pedir_cabina", [Red.mi_id()])


## (el dueño) Alguien ha revisado la guantera: lo que hay es para el primero.
func pedir_cabina(quien: int) -> void:
	var queda: bool = not extra.get("cabina", false)
	if queda:
		poner_extra("cabina", true)
	Red.cabina_para(quien, String(name), queda)


func dar_cabina(queda: bool) -> void:
	extra["cabina"] = true
	if queda:
		Botin.dar(mundo, Botin.cabina(modelo, semilla), "Nothing but the smell of a previous owner.")
	else:
		mundo.mostrar_mensaje("A comrade was faster.", 2.0)


## La primera vez que se abre se sortea lo que había dentro (siempre lo mismo para la misma partida).
func preparar_maletero(callado := false) -> void:
	if maletero_listo:
		return
	_sortear_maletero()
	if not callado and not explotado and not maletero.is_empty():
		var h := String(Botin.HISTORIAS[Botin.historia(modelo, semilla)][1])
		if h != "":
			mundo.mostrar_mensaje(h, 3.5)
	avisar()


func _sortear_maletero() -> void:
	maletero_listo = true
	# (datos/botin.gd) según el modelo y de quién era; quemado, solo chatarra
	for b in Botin.baul(modelo, semilla, int(datos.bultos), explotado) if not datos.botin.is_empty() else []:
		if maletero_usados() + _huecos_de(b[0], b[1]) <= huecos_maletero():
			maletero[b[0]] = int(maletero.get(b[0], 0)) + b[1]


static func _huecos_de(tipo: String, n: int) -> int:
	return ceili(float(n) / maxf(float(DatosObjetos.OBJETOS[tipo].get("pila", 1)), 1.0))


func maletero_usados() -> int:
	var t := 0
	for k in maletero:
		t += _huecos_de(k, maletero[k])
	return t


func maletero_cabe(tipo: String) -> int:
	var pila: int = maxi(int(DatosObjetos.OBJETOS[tipo].get("pila", 1)), 1)
	var hay: int = maletero.get(tipo, 0)
	var libres := huecos_maletero() - maletero_usados()
	return libres * pila + (_huecos_de(tipo, hay) * pila - hay)


func maletero_cambia(tipo: String, cuanto: int) -> void:
	if tipo == "" or not DatosObjetos.OBJETOS.has(tipo):
		return
	preparar_maletero(true)  # (si lo abrió otro, aquí todavía no se había sorteado lo de dentro)
	if not mio():
		Red.vehiculo_pedir(String(name), "maletero_cambia", [tipo, cuanto])
	maletero[tipo] = maxi(int(maletero.get(tipo, 0)) + cuanto, 0)
	if maletero[tipo] == 0:
		maletero.erase(tipo)
	tomado = true
	if mio():
		avisar()


# --- Online y guardado ---------------------------------------------------------

func _enviar(delta: float) -> void:
	_t_estado -= delta
	if not Red.activa():
		_avisar = false
		return
	if _avisar and _t_estado <= 0.0:
		_t_estado = 0.2
		_avisar = false
		Red.vehiculo_estado(String(name), estado())
	elif motor_encendido and _t_estado < -2.0:
		_avisar = true  # la nafta y la vida, cada tanto
	_t_envio -= delta
	if _t_envio <= 0.0 and (conducido or vel.length_squared() > 0.02 or bocina or _quieto < 0.4):
		_t_envio = ENVIOS
		Red.vehiculo_mueve(String(name), global_position, rotation.y, vel, giro_volante, giro_vel, gas, _banderas())


func _banderas() -> int:
	return int(motor_encendido) | int(luces_on) << 1 | int(bocina) << 2 | int(extra.get("sirena", false)) << 3 \
		| int(frenando_ahora) << 4 | int(extra.get("activo", false)) << 5 \
		| int(caballito > 0.05 and _vel_caballito > -0.8) << 6


func recibir_movimiento(pos: Vector3, giro: float, v: Vector3, volante_: float, giro_vel_: float, gas_: float, b: int) -> void:
	_cop_pos = pos
	_cop_giro = giro
	_cop_vel = v
	_cop_vieja = 0.0
	giro_volante = volante_
	giro_vel = giro_vel_
	gas = gas_
	frenando_ahora = b & 16 != 0
	_copia_en_caballito = b & 64 != 0
	if bool(b & 4) != bocina:
		bocina = b & 4 != 0
	var cambia: bool = motor_encendido != (b & 1 != 0) or luces_on != (b & 2 != 0) or extra.get("sirena", false) != (b & 8 != 0)
	motor_encendido = b & 1 != 0
	luces_on = b & 2 != 0
	if b & 8 or extra.has("sirena"):
		extra["sirena"] = b & 8 != 0
	if b & 32 or extra.has("activo"):
		extra["activo"] = b & 32 != 0
	if cambia:
		_actualizar_estado()
	if global_position.distance_to(pos) > 12.0:
		global_position = pos
		rotation.y = giro
		reset_physics_interpolation()
	despertar()


var _copia_en_caballito := false


func _seguir_copia(delta: float) -> void:
	_cop_vieja += delta
	if _cop_vieja < 0.4:
		_cop_pos += _cop_vel * delta
		_cop_giro += giro_vel * delta
	elif _cop_vieja < 3.0:
		_cop_vel = _cop_vel.lerp(Vector3.ZERO, 1.0 - exp(-4.0 * delta))
	else:
		_cop_vel = Vector3.ZERO
	if _cop_vieja < 5.0:
		var k := 1.0 - exp(-10.0 * delta)
		global_position.x = lerpf(global_position.x, _cop_pos.x, k)
		global_position.z = lerpf(global_position.z, _cop_pos.z, k)
		rotation.y = lerp_angle(rotation.y, _cop_giro, k)
	vel = _cop_vel
	velocidad = vel.dot(-global_transform.basis.z)
	if datos.vuela:
		if _cop_vieja < 5.0:
			global_position.y = lerpf(global_position.y, _cop_pos.y, 1.0 - exp(-10.0 * delta))
		Vuelo.copia(self, delta)
		_medir_movimiento(delta)
		_animar(delta)
		_carroceria(delta, gas)
		if _snd_ruedas:
			_sonidos(delta, gas)
		return
	angulo_ruedas = giro_volante * deg_to_rad(datos.giro) * (1.0 - 0.6 * clampf(absf(velocidad) / VELOCIDAD_MAX, 0.0, 1.0))
	_paso_caballito(delta, _copia_en_caballito and _cop_vieja < 1.0)
	if es_moto() and conducido:
		angulo_ruedas = giro_volante
		_ladeo = lerpf(_ladeo, clampf(atan(giro_vel * velocidad / GRAVEDAD_CURVA), -INCLINADA_MAX, INCLINADA_MAX), 1.0 - exp(-9.0 * delta))
	_agua_debajo(delta)
	_apoyar(delta)
	_medir_movimiento(delta)
	if peso:
		_acel_lon = -acel_local.z
		peso.copiar(frenando_ahora and freno_mano, delta)
	_animar(delta)
	_carroceria(delta, gas)
	if _snd_ruedas:
		_sonidos(delta, gas)


## Todo lo que hay que saber para que otra computadora (o la partida guardada) lo vea igual.
func estado() -> Dictionary:
	var faltan: Array = []
	for p in partes:
		if not partes[p]:
			faltan.append(p)
	return {
		"m": modelo, "s": semilla, "p": global_position, "g": rotation.y, "sa": salud, "pa": faltan, "en": energia,
		"bl": blindaje, "fu": ardiendo, "in": inapagable, "ex": explotado, "fe": dibujo.perdidas.keys(), "vo": volcado,
		"go": dibujo.golpes.duplicate(), "lu": luces_on, "mo": motor_encendido,
		"bo": maletero.duplicate() if maletero_listo else null, "xt": extra.duplicate(), "ra": golpes_vidrio.duplicate(),
		"de": [dibujo.mat.get_shader_parameter("oxido"), dibujo.mat.get_shader_parameter("suciedad")], "to": tomado,
	}


func aplicar_estado(d: Dictionary, de_golpe := true) -> void:
	if de_golpe:
		global_position = d.p
		rotation.y = d.g
		_cop_pos = d.p
		_cop_giro = d.g
	salud = d.sa
	energia = d.en
	tomado = d.to
	for p in partes:
		partes[p] = not (p in d.pa)
	extra = d.xt.duplicate()
	golpes_vidrio = d.ra.duplicate()
	luces_on = d.lu
	motor_encendido = d.mo and (not de_golpe or Red.activa())  # al cargar tu partida no hay nadie al volante
	inapagable = d.in
	if d.bo != null:
		maletero = d.bo.duplicate()
		maletero_listo = true
	if d.de[0] != null:
		dibujo.desgaste(d.de[0], d.de[1])
	if d.ex and not explotado:
		if de_golpe:
			explotado = true
			var azar := RandomNumberGenerator.new()
			azar.seed = semilla
			dibujo.quemar(azar)
		else:
			_reventar(false)
	if d.fu and not ardiendo:
		_t_fuego = TIEMPO_FUEGO  # (sin esto, un coche guardado en llamas explotaba al cargar)
	ardiendo = d.fu
	for n in d.fe:  # lo que se rompió: sale volando si acaba de pasar
		if dibujo.tiene(n):
			if not de_golpe and n != _rueda_falta:
				_soltar_pedazo(n, vel * 0.5 + Vector3(randf_range(-1, 1), 2.0, randf_range(-1, 1)))
			dibujo.quitar(n)
	for n in dibujo.perdidas.keys():
		if not (n in d.fe):
			dibujo.devolver(n)
	if le_falta("rueda"):  # la misma rueda que se había perdido, no siempre la de atrás a la izquierda
		for n in d.fe:
			if String(n).begins_with("rueda_"):
				_rueda_falta = n
	dibujo.golpes.assign(d.go)
	dibujo._pasar_golpes()
	for v in golpes_vidrio:
		if dibujo.tiene(v) and datos.golpes_vidrio > 0:
			dibujo.rajar(v, clampf(float(golpes_vidrio[v]) / float(datos.golpes_vidrio), 0.0, 1.0))
	if d.vo and not volcado:
		volcado = true
		if not de_golpe:
			_caer_los_de_adentro()
	volcado = d.vo
	if int(d.bl) != blindaje:
		blindar(d.bl)
	_repasar_averia()
	if de_golpe and extra.get("cajon", false):  # el coche fúnebre con el cajón ya abierto sigue abierto
		for n in partes_del_baul() + ["cajon", "cajon_tapa"]:
			if dibujo.tiene(n):
				dibujo.abrir(n, 1.0)
	Especial.mostrar(self)
	_actualizar_estado()
	if de_golpe:
		_avisar = false
	despertar()
