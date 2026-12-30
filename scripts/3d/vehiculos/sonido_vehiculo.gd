class_name SonidoVehiculo
extends RefCounted
## EL SONIDO NUEVO DE LOS VEHÍCULOS (VR-01, interruptor F2 "Vehicles new: engine, gearbox and rolling sounds").
## Cada tipo de motor (datos/manejo.gd, "sonido") tiene 8 bucles hechos por tools/sonido_motores/: cuatro alturas de
## vueltas, cada una con gas y sin gas. Suenan todos a la vez, con las mismas vueltas, y acá se decide cuánto de cada uno.
## Apagado (o en las lanchas y los eléctricos) suenan las grabaciones de antes, desde fisica_vehiculo.gd.

const EfectosFisica := preload("res://scripts/3d/efectos_fisica.gd")
const MANEJO := preload("res://datos/manejo.gd")
const MOTORES := preload("res://datos/motores.gd")
const CARPETA := "res://assets/audio/motores/"
const PETARDEAN := ["v8", "dos_tiempos", "moto", "boxer"]

var v: FisicaVehiculo
var tipo := ""
var _gas: Array[AudioStreamPlayer3D] = []
var _suelto: Array[AudioStreamPlayer3D] = []
var _tierra: AudioStreamPlayer3D
var _vol := 0.0
var _carga := 0.0
var _rpm := 0.0
var _t := 0.0
var _espera_golpe := 0.0
var _espera_petardo := 0.0
var _antes := 0.0


func _init(vehiculo: FisicaVehiculo, canal: StringName) -> void:
	v = vehiculo
	tipo = String(MANEJO.de(v.modelo).get("sonido", "cuatro"))
	_tierra = EfectosFisica.crear_bucle(v, "rodar_tierra", 30.0, canal)
	if not MOTORES.VUELTAS.has(tipo) or v.datos.motor in ["electrico", "ninguno"]:
		return
	for i in MOTORES.VUELTAS[tipo].size():
		_gas.append(EfectosFisica.crear_bucle_de(v, "%s%s_%dg.wav" % [CARPETA, tipo, i], 55.0, canal))
		_suelto.append(EfectosFisica.crear_bucle_de(v, "%s%s_%ds.wav" % [CARPETA, tipo, i], 55.0, canal))
	_rpm = MOTORES.VUELTAS[tipo][0]


func tiene_motor() -> bool:
	return not _gas.is_empty()


func motor(delta: float, prendido: bool, en_marcha: bool) -> void:
	if _gas.is_empty():
		return
	_vol = lerpf(_vol, 1.0 if prendido and en_marcha and Fisica.on("sonido") else 0.0, 1.0 - exp(-9.0 * delta))
	if _vol < 0.004:
		_vol = 0.0
		if _gas[0].playing:
			for p in _gas + _suelto:
				p.stop()
		return
	_t += delta
	var peso: PesoVehiculo = v.peso
	var tabla: Array = MOTORES.VUELTAS[tipo]
	var ultimo := tabla.size() - 1
	var minimo: float = tabla[0]
	var maximo: float = tabla[ultimo]
	var pisa := clampf(absf(peso.gas_real) if v.conducido else 0.0, 0.0, 1.0)
	_carga = lerpf(_carga, clampf(peso.carga, 0.0, 1.0) if v.conducido else 0.0, 1.0 - exp(-11.0 * delta))
	# Vueltas de verdad: las de la caja, más el vaivén del ralentí y la rueda en el aire que se acelera sola
	var x := clampf((peso.vueltas - 0.1) / 0.9 + 0.22 * v.parte_caballito() + (0.12 * pisa if peso.en_aire else 0.0), 0.0, 1.1)
	var quiere := lerpf(minimo, maximo, pow(x, 0.9))
	var quieto := 1.0 - clampf(x * 5.0, 0.0, 1.0)
	quiere *= 1.0 + quieto * 0.03 * (sin(_t * 1.7) + 0.6 * sin(_t * 4.3 + 1.0))
	_rpm = lerpf(_rpm, quiere, 1.0 - exp(-16.0 * delta))
	var corte := 1.0
	if x > 1.03 and pisa > 0.5:
		corte = 0.55 + 0.45 * signf(sin(_t * 75.0))  # el limitador corta la chispa
	var fuerza := (0.2 + 0.13 * _carga + 0.16 * minf(x, 1.0)) * (0.8 if v.desde_dentro else 1.0) * _vol
	var donde := clampf(log(maxf(_rpm, 1.0) / minimo) / log(maximo / minimo) * ultimo, 0.0, float(ultimo))
	var con := sin(_carga * PI * 0.5) * corte
	var sin_gas := cos(_carga * PI * 0.5)
	var propio := pow(float(v.datos.tono), 0.6)  # dos autos con el mismo motor no suenan calcados
	var arranca := not _gas[0].playing
	for i in tabla.size():
		var parte := cos(minf(absf(donde - i), 1.0) * PI * 0.5) * fuerza
		var tono := clampf(_rpm / float(tabla[i]) * propio, 0.1, 8.0)
		_poner(_gas[i], parte * con, tono, arranca)
		_poner(_suelto[i], parte * sin_gas, tono, arranca)
	# Al soltar el acelerador a muchas vueltas, los escapes ruidosos petardean
	_espera_petardo -= delta
	if _antes > 0.6 and pisa < 0.2 and x > 0.55 and _espera_petardo <= 0.0 and tipo in PETARDEAN:
		_espera_petardo = randf_range(1.5, 4.0)
		v._sonar("lata_petardeo_%d" % randi_range(1, 2), 0.35, randf_range(0.85, 1.15))
	_antes = move_toward(_antes, pisa, delta * 5.0) if pisa < _antes else pisa


func _poner(p: AudioStreamPlayer3D, volumen: float, tono: float, arranca: bool) -> void:
	p.volume_db = linear_to_db(maxf(volumen, 0.0001))
	p.pitch_scale = tono
	if arranca:
		p.play()  # todos juntos desde el principio: así las explosiones de cada capa coinciden


## Lo que no es motor: la tierra bajo las ruedas, los topes de la suspensión y la caja de cambios.
## Devuelve cuánto se oye el rodar de asfalto (0 en el pasto, 1 en la ruta).
func rodar(delta: float, rapidez: float, prendido: bool) -> float:
	var peso: PesoVehiculo = v.peso
	var campo := prendido and peso.campo_abierto()
	var en_piso := 0.0 if peso.en_aire else 1.0
	var patina := maxf(peso.patina[0], peso.patina[1])
	EfectosFisica.ajustar_bucle(_tierra, (clampf(rapidez / 11.0, 0.0, 1.0) * 0.5 + patina * 0.3) * en_piso * (0.6 if v.desde_dentro else 1.0) if campo else 0.0,
		0.75 + rapidez / 32.0 + patina * 0.15, delta)
	_espera_golpe -= delta
	if prendido and peso.golpe > 0.22 and _espera_golpe <= 0.0:
		_espera_golpe = 0.16
		v._sonar("amortiguador_%d" % randi_range(1, 3), clampf(peso.golpe, 0.0, 1.0) * 0.6, clampf(1.25 - v.medio_largo * 0.11, 0.6, 1.2))
	peso.golpe = 0.0
	if prendido and peso.hubo_cambio and tiene_motor() and v.motor_andando():
		v._sonar("caja_%d" % randi_range(1, 2), 0.22, clampf(1.3 - v.medio_largo * 0.13, 0.6, 1.2))
	peso.hubo_cambio = false
	return (0.12 if campo else 1.0) * (en_piso if prendido else 1.0)
