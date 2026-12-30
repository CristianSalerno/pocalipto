class_name PesoVehiculo
extends RefCounted
## EL PESO DE LOS VEHÍCULOS (VR-01): cubiertas, tracción, caja de cambios y suspensión. Reemplaza el "motor,
## frenos y agarre" de fisica_vehiculo.gd en los vehículos de tres ruedas o más (ver `sirve`).
##
## Cómo funciona, en simple: el auto tiene un eje adelante y otro atrás. Cada cubierta agarra según cuánto peso
## tiene encima y cuánto resbala: agarra más y más hasta un punto, y pasado ese punto PATINA y agarra menos. El
## peso se corre: al frenar va a las ruedas de adelante, al acelerar a las de atrás. De ahí salen solas las
## cosas que se sienten: un tracción delantera se abre en la curva, uno trasero colea, un 4x4 sale sin patinar.
##
## De dónde salen las ideas (código abierto con licencia MIT, adaptado y reescrito; avisos en CREDITOS.md):
##   - Curva de agarre con pico (Pacejka), reparto entre empujar y doblar, sensibilidad al peso y caja
##     automática: Godot-Advanced-Vehicle, © 2021 Dechode.
##   - Ruedas con giro propio, topes de fuerza para que no tiemble a baja velocidad, ayudas de dirección y de
##     tracción, y ruedas que bajan con retraso: Godot Easy Vehicle Physics, © 2024 David Shoemaker, © 2021 Dechode.
##
## Interruptores (F2): "vehiculos_reales" (todo junto) y uno por parte: "vr_peso", "vr_suspension", "vr_ruedas",
## "vr_opticas" y "vr_sonido". Apagados, queda lo de antes.

const MANEJO := preload("res://datos/manejo.gd")
const G := 9.8
const PASOS := 4  # veces por fotograma que se calculan las cubiertas
const EMPUJE := 1.15  # la fuerza en primera, comparada con la aceleración de datos/vehiculos.gd
const RESBALA_LADO := 0.14  # ángulo (rad) en el que la cubierta agarra más
const RESBALA_LARGO := 0.13  # diferencia entre lo que gira y lo que avanza en la que agarra más
const CURVA_C := 1.5
const CURVA_B := 1.732  # con esto el pico cae justo en 1 y patinando del todo queda en 0,71

static var _ruido: FastNoiseLite

var v: FisicaVehiculo
var man: Dictionary
var sirve := false  # este vehículo usa las cubiertas nuevas
var giran := PackedFloat32Array([0.0, 0.0])  # a qué velocidad gira cada eje (m/s en la cubierta)
var patina := PackedFloat32Array([0.0, 0.0])  # cuánto patina cada eje (0 a 1)
var gas_real := 0.0  # el acelerador con su recorrido
var vueltas := 0.0  # revoluciones del motor: 0 = ralentí · 1 = corte
var carga := 0.0  # cuánta fuerza está haciendo el motor (para el sonido)
var en_aire := false
var golpe := 0.0  # el último golpe de suspensión, para el sonido (lo lee y lo borra _sonidos)
var derrapa := 0.0  # 0 a 1: viene derrapando con gas
var hubo_cambio := false  # lo mismo con el "clac" del cambio

var prueba_campo := -1  # solo para tools/vehiculos_trepar.gd: 0 camino, 1 pasto

var _ax := 0.0
var _adel := 0.0  # posición de cada eje y del centro de peso, hacia adelante (m)
var _atr := 0.0
var _largo := 2.5
var _a := 1.2
var _b := 1.2
var _entre := 0.0  # tiempo desde el último cambio
var _trepando := 0.0
var _caida := 0.0
var _piso := INF
var _alto := Vector2.ZERO  # muelle de subir y bajar (x = altura, y = velocidad)
var _ruedas: Array = []  # {nodo, sitio, lado, atras, y, vy, piso, fase}
var _sin_mover := 0.0


static func on(parte: String) -> bool:
	return Fisica.on("vehiculos_reales") and Fisica.on("vr_" + parte)


func _init(vehiculo: FisicaVehiculo) -> void:
	v = vehiculo
	man = MANEJO.de(v.modelo)


## Se llama cuando el dibujo ya está armado y se conocen las ruedas.
func preparar(ruedas: Array) -> void:
	var d := Vector2.ZERO
	var t := Vector2.ZERO
	for r in ruedas:
		var p: Vector3 = v.dibujo.reposo(String(r.name)).origin
		if not (r.get_parent() is ModeloVehiculo):
			if v.modelo != "sidecar":  # la de adelante cuelga de la horquilla
				continue
			p = _en_dibujo(r)
		var atras := String(r.name).contains("_t")
		if atras:
			t += Vector2(-p.z, 1.0)
		else:
			d += Vector2(-p.z, 1.0)
		_ruedas.append({"nodo": r, "sitio": p, "atras": atras, "y": 0.0, "vy": 0.0, "piso": 0.0})
	sirve = d.y > 0.0 and t.y > 0.0 and not (v.datos.agua or v.datos.vuela or v.datos.inclina or v.datos.gira_en_el_lugar) and v.modelo != "supermercado" and v.VELOCIDAD_MAX > 0.5
	if d.y > 0.0 and t.y > 0.0:
		_adel = d.x / d.y
		_atr = t.x / t.y
	_largo = maxf(_adel - _atr, 0.6)
	_a = _largo * (1.0 - man.adelante)
	_b = _largo * man.adelante


func _en_dibujo(n: Node3D) -> Vector3:
	var t := n.transform
	var padre := n.get_parent() as Node3D
	while padre and padre != v.dibujo:
		t = padre.transform * t
		padre = padre.get_parent() as Node3D
	return t.origin


func usa_peso() -> bool:
	return sirve and on("peso")


func usa_suspension() -> bool:
	return sirve and on("suspension")


static func _curva(x: float) -> float:
	return sin(CURVA_C * atan(CURVA_B * x))


# --- El movimiento ----------------------------------------------------------------

## Un fotograma de motor, frenos, dirección y cubiertas. Deja puestos v.vel, v.giro_vel y el rumbo.
func mover(delta: float, acelerar: float, girar: float, tope: float, hielo: float) -> bool:
	var giro := v.rotation.y
	var adelante := Vector3(-sin(giro), 0.0, -cos(giro))
	var derecha := Vector3(cos(giro), 0.0, -sin(giro))
	var cg := _adel - _a
	var u := v.vel.dot(adelante)
	var r := v.giro_vel
	var s := v.vel.dot(derecha) - r * cg
	var d: Dictionary = v.datos
	var fuera := campo_abierto()
	# Cuánto agarra el suelo
	var mu := float(d.lateral) / G * (0.55 if v.le_falta("rueda") else 1.0) * lerpf(0.4, 1.0, hielo)
	if fuera:
		mu *= lerpf(0.7, 0.92, man.tacos)
	if v.volcado:
		mu = 0.0
	var agarre_aire := 0.0 if en_aire else 1.0

	# Pedales: el pie tarda un poco en llegar al fondo
	var frenando := acelerar < 0.0 and u > 0.5 or acelerar > 0.0 and u < -0.5
	var pide := 0.0 if frenando else acelerar
	gas_real = move_toward(gas_real, pide, (3.0 if absf(pide) > absf(gas_real) else 6.0) * delta)
	if pide == 0.0 and absf(gas_real) < 0.02 or gas_real * pide < 0.0:
		gas_real = 0.0
	v._presion_freno = move_toward(v._presion_freno, 1.0 if frenando else 0.0, ((1.8 if v.frenos_flojos else 5.0) if frenando else 12.0) * delta)
	var freno := float(d.frenada) * 0.8 * v._presion_freno * absf(acelerar) * (0.42 if v.frenos_flojos else 1.0)

	# Motor y caja
	var empuje := _motor(delta, u, tope)
	var parte_adel := 0.0
	match man.traccion:
		"delantera": parte_adel = 1.0
		"4x4": parte_adel = 0.5

	# Dirección
	_direccion(delta, girar, u, s, mu)
	var ang: float = v.angulo_ruedas
	var ca := cos(ang)
	var sa := sin(ang)

	# Lo que frena sin pasar por las cubiertas: aire, barro, agua
	var fuerza1 := float(v.ACELERACION) * EMPUJE
	var resist := 0.13 + 0.45 * minf(fuerza1 / 5.0, 1.0) * u * u / maxf(v.VELOCIDAD_MAX * v.VELOCIDAD_MAX, 1.0)
	if fuera:
		resist += 0.35 * (1.0 - 0.5 * float(man.tacos))
	if absf(u) > tope:
		resist += minf((absf(u) - tope) * 1.6, 3.5)
	var suelto := false
	if not v.conducido:
		suelto = v.empujado > 0.0 or v.remolcado > 0.0 or v.VELOCIDAD_MAX < 0.2
		resist += 0.05 if suelto else 0.0
	if v.volcado:
		resist += 7.0
	if v.hondo_agua > 0.25:
		resist += v.hondo_agua * 9.0 * clampf(absf(u) / 3.0, 0.0, 1.0)
	# Cuesta: el peso tira hacia abajo (y de costado en una ladera). Si el motor no alcanza o las cubiertas no
	# agarran, no sube: un 4x4 con tacos trepa lo que un auto de calle ni sueña.
	var normal := MundoVivo.normal(v.global_position)
	var cuesta := G * normal.dot(adelante)
	var ladera := G * normal.dot(derecha)
	var trepa := smoothstep(0.6, 2.5, -cuesta * signf(gas_real)) * (1.0 - smoothstep(4.0, 9.0, absf(u)))
	_trepando = trepa
	var tacos: float = man.tacos
	var fuerza_ref := maxf(fuerza1, 3.4)  # hasta el motor más flojo tiene una primera corta
	empuje *= 1.0 + ((0.35 + 1.1 * tacos + (0.35 if man.traccion == "4x4" else 0.0)) * fuerza_ref / fuerza1) * trepa
	mu *= 1.0 + (0.12 + 0.45 * tacos) * trepa  # la cubierta se clava en el suelo
	var pie := lerpf(1.1, 0.97, trepa)  # y el pie va fino para no quedarse patinando
	var quieto := absf(u) < 0.35 and gas_real == 0.0
	if quieto or not v.conducido and not suelto or en_aire:
		cuesta = 0.0
		ladera = 0.0
	var estacionado := not v.conducido and not suelto
	var peso_a := G * normal.y * _b / _largo
	var peso_t := G * normal.y * _a / _largo
	var paso := delta / PASOS
	var k2 := _a * _b * float(man.inercia)  # lo que cuesta hacerlo girar
	var u_antes := u
	# Venir de costado con el acelerador puesto es derrapar a propósito: la ayuda contra trompos afloja
	derrapa = 0.0
	if gas_real > 0.3 and u > 4.0 and man.traccion != "delantera" and not man.control:
		derrapa = smoothstep(0.12, 0.3, absf(atan2(s, u))) * smoothstep(0.3, 0.7, gas_real)
	var pat := [0.0, 0.0]
	for _i in PASOS:
		# El peso se corre según lo que está acelerando o frenando
		var corre := _ax * float(man.centro) / _largo
		var cargas := [maxf(peso_a - corre, 0.6) * agarre_aire, maxf(peso_t + corre, 0.6) * agarre_aire]
		var fx := 0.0
		var fy := 0.0
		var par := 0.0
		for eje in 2:
			var n: float = cargas[eje]
			var base_n := peso_a if eje == 0 else peso_t
			# Con mucho peso encima la cubierta rinde un poco menos por kilo
			var m: float = mu * clampf(1.12 - 0.12 * n / base_n, 0.85, 1.12) * (float(man.cola) * (1.0 - 0.14 * derrapa) if eje == 1 else 1.0)
			var lado := s - r * _a if eje == 0 else s + r * _b
			var vx := u * ca - lado * sa if eje == 0 else u
			var vy := lado * ca + u * sa if eje == 0 else lado
			var gira: float = giran[eje]
			var den := maxf(absf(vx), 1.2)
			var rx := (gira - vx) / maxf(den, minf(absf(gira), 6.0)) / RESBALA_LARGO
			var ry := atan2(vy, maxf(absf(vx), 2.2)) / RESBALA_LADO
			var rho := maxf(sqrt(rx * rx + ry * ry), 0.0001)
			var tope_f := m * n
			var rigidez := tope_f * _curva(rho) / rho
			# A lo largo: motor y freno contra la cubierta (resuelto "hacia adelante" para que no tiemble)
			var motriz: float = empuje * (parte_adel if eje == 0 else 1.0 - parte_adel)
			if man.traccion == "4x4":  # el 4x4 manda más fuerza al eje que tiene peso encima
				motriz = empuje * n / maxf(cargas[0] + cargas[1], 0.1)
			if man.control:
				motriz = clampf(motriz, -tope_f * 0.92, tope_f * 0.92)
			else:  # con teclado el pie es todo o nada: patina, pero sin quedarse girando en el lugar
				motriz = clampf(motriz, -tope_f * pie, tope_f * pie)
			var f_freno := freno * (0.64 if eje == 0 else 0.36)
			if man.abs:
				f_freno = minf(f_freno, tope_f * 0.93)
			if estacionado:
				f_freno += 4.0
			if v.freno_mano and eje == 1:
				f_freno += 14.0
			var kx := rigidez / (RESBALA_LARGO * maxf(den, minf(absf(gira), 6.0)))
			var masa_r := 0.035 + (0.05 if motriz != 0.0 else 0.0)
			var junta := masa_r + paso * kx
			var nueva := (masa_r * gira + paso * (motriz + kx * vx)) / junta
			nueva = move_toward(nueva, 0.0, paso * f_freno / junta)
			giran[eje] = clampf(nueva, -60.0, 60.0)
			var largo := clampf(kx * (nueva - vx), -tope_f, tope_f)
			# De costado: nunca más de lo que hace falta para dejar de resbalar
			var maximo := n / G * absf(vy) / paso * 0.55
			var costado := -clampf(rigidez * ry, -maximo, maximo)
			if eje == 0:
				fx += largo * ca + costado * sa
				var fl := costado * ca - largo * sa
				fy += fl
				par -= fl * _a
			else:
				fx += largo
				fy += costado
				par += costado * _b
			pat[eje] = maxf(pat[eje], smoothstep(1.15, 3.2, rho) * clampf(Vector2(gira - vx, vy).length() / 2.2, 0.0, 1.0) * agarre_aire)
		_ax = lerpf(_ax, fx, 1.0 - exp(-9.0 * paso))
		# Girar el auto cambia hacia dónde apunta, no hacia dónde va
		var gira_ref := s * r
		s += (fy + r * u + ladera) * paso
		u += (fx - gira_ref) * paso + cuesta * paso
		u -= signf(u) * minf(resist * paso, absf(u))
		if v.volcado:
			s = move_toward(s, 0.0, 7.0 * paso)
			r = lerpf(r, 0.0, 1.0 - exp(-3.0 * paso))
		r += par / k2 * paso
		if not en_aire and not v.volcado:
			# Ayuda para no hacer trompos con el teclado; se apaga con el freno de mano
			if not v.freno_mano:
				var quiere := u * tan(ang) / _largo
				var lim := mu * G / maxf(absf(u), 1.0)
				quiere = clampf(quiere, -lim, lim)
				r = lerpf(r, quiere, 1.0 - exp(-float(man.estabilidad) * (1.0 - 0.85 * derrapa) * paso))
			# De costado de más: frena el trompo sin sacarle el derrape
			var beta := atan2(s, maxf(absf(u), 0.5)) * signf(u)
			var pasado := smoothstep(0.35, 0.9, absf(beta)) * (0.35 if v.freno_mano else 1.0)
			if beta * r > 0.0 and absf(u) + absf(s) > 3.0:
				r *= exp(-7.0 * pasado * paso)
			# Muy despacio las ruedas mandan del todo (estacionar)
			var lento := 1.0 - smoothstep(0.8, 2.6, absf(u))
			if lento > 0.0 and absf(s) < 2.0:
				var c := 1.0 - exp(-22.0 * lento * paso)
				var r_ruedas := u * tan(ang) / _largo
				r = lerpf(r, r_ruedas, c)
				s = lerpf(s, -r_ruedas * _b, c)
	# Parado del todo
	if (frenando or estacionado or gas_real == 0.0 and not suelto) and absf(u) < 0.12 and absf(s) < 0.4:
		u = 0.0
		s *= 0.6
	if frenando and u * u_antes < 0.0:
		u = 0.0
	r = clampf(r, -3.2, 3.2)
	for eje in 2:
		patina[eje] = lerpf(patina[eje], pat[eje], 1.0 - exp(-14.0 * delta))

	v.giro_vel = r
	# La velocidad del origen del modelo (el centro de peso puede estar un poco más adelante o atrás)
	v.vel = adelante * u + derecha * (s + r * cg)
	# El rumbo gira alrededor del centro de peso; el origen acompaña porque su velocidad lo incluye
	v.rotation.y += r * delta
	# Se pasó de la rotación a mitad de paso: la velocidad está escrita con el rumbo viejo más el giro
	v.vel = v.vel.rotated(Vector3.UP, r * delta)
	v._mirar_vuelco(clampf(r * u, -float(d.lateral), float(d.lateral)), delta)
	return frenando


## Vuelve la fuerza del motor en las ruedas (m/s²) y maneja la caja.
func _motor(delta: float, u: float, tope: float) -> float:
	var fuerza1 := float(v.ACELERACION) * EMPUJE
	var max_v: float = v.VELOCIDAD_MAX
	var gira := _gira_motriz()
	v._cambio -= delta
	_entre += delta
	if gas_real < 0.0 or u < -0.5:  # marcha atrás
		v.marcha = 1
		var parte := absf(gira) / maxf(v.datos.atras, 0.1)
		vueltas = _acercar_vueltas(clampf(parte * 0.8, 0.12, 1.0), delta)
		carga = absf(gas_real)
		return fuerza1 * 0.75 * gas_real * clampf((1.0 - parte) * 5.0, 0.0, 1.0)
	var n: int = man.marchas
	var ref := maxf(absf(u), (absf(u) + absf(gira)) * 0.5)
	var empuje := 0.0
	var limite := 1.0 - smoothstep(0.94, 1.02, absf(u) / tope)
	if n <= 1:  # eléctricos y de una sola marcha: toda la fuerza de entrada
		v.marcha = 1
		vueltas = _acercar_vueltas(clampf(absf(gira) / max_v, 0.0, 1.1), delta)
		empuje = fuerza1 * gas_real * minf(1.0, 0.5 * max_v / maxf(absf(u), 0.1)) * limite
		carga = gas_real
		if gas_real == 0.0 and absf(u) > 0.5 and v.conducido:
			empuje = -signf(u) * 0.55
		return empuje
	v.marcha = clampi(v.marcha, 1, n)
	var alto := _tope_marcha(v.marcha, n, max_v)
	var bajo := _tope_marcha(v.marcha - 1, n, max_v) if v.marcha > 1 else 0.0
	if _entre > 0.55:
		if ref > alto * 0.93 and v.marcha < n and gas_real > 0.1 and _trepando < 0.3:  # en plena trepada no suelta la corta
			_cambiar(1)
		elif v.marcha > 1 and ref < bajo * (0.72 if gas_real > 0.85 else 0.5) or v.marcha > 1 and _trepando > 0.6:
			_cambiar(-1)
	alto = _tope_marcha(v.marcha, n, max_v)
	var rev := absf(gira) / alto
	var embrague := 0.22 + 0.2 * gas_real if v.marcha == 1 and gas_real > 0.0 else 0.1  # al salir patina el embrague
	vueltas = _acercar_vueltas(clampf(maxf(rev, embrague), 0.0, 1.08), delta)
	if v._cambio > 0.0:
		carga = 0.0
		return 0.0
	carga = gas_real
	if gas_real > 0.0:
		var x := maxf(rev, embrague)
		var par := clampf(0.66 + 1.3 * x - 1.05 * x * x, 0.0, 1.1)
		if rev > 1.03:
			par = 0.0  # corte de vueltas
		empuje = fuerza1 * gas_real * par * _tope_marcha(1, n, max_v) / alto * limite
		empuje = maxf(empuje, fuerza1 * 0.16 * gas_real * limite)
	elif absf(u) > 1.0 and v.conducido:  # freno motor: más fuerte en las marchas bajas
		empuje = -signf(u) * lerpf(0.3, 1.1, clampf(rev, 0.0, 1.0)) * clampf(1.5 / v.marcha, 0.4, 1.0)
	return empuje


func _acercar_vueltas(a: float, delta: float) -> float:
	return lerpf(vueltas, a, 1.0 - exp(-(14.0 if a > vueltas else 8.0) * delta))


func _tope_marcha(i: int, n: int, max_v: float) -> float:
	return max_v * 1.1 * pow(0.3, 1.0 - float(i - 1) / (n - 1))


func _cambiar(sentido: int) -> void:
	v.marcha += sentido
	_entre = 0.0
	v._cambio = float(man.cambio) * (1.0 if sentido > 0 else 0.7)
	hubo_cambio = true


func _gira_motriz() -> float:
	match man.traccion:
		"delantera": return giran[0]
		"trasera": return giran[1]
	return (giran[0] + giran[1]) * 0.5


## Las ruedas doblan hasta donde la cubierta todavía agarra; al colear, el volante acompaña solo un poco.
func _direccion(delta: float, girar: float, u: float, s: float, mu: float) -> void:
	var maximo := deg_to_rad(v.datos.giro)
	var vel2 := maxf(u * u, 1.0)
	var util := _largo * mu * G * 1.1 / vel2 + RESBALA_LADO * 1.05
	var lim := minf(maximo, maxf(util, 0.09))
	var quiere := girar * lim
	var peso := clampf(pow(1100.0 / maxf(v.masa, 100.0), 0.22), 0.6, 1.2)
	var rapidez := lerpf(2.6, 1.15, clampf(absf(u) / 18.0, 0.0, 1.0)) * peso
	if u > 3.0:
		var beta := atan2(s, u)
		var ayuda := 0.2 if v.freno_mano else 0.35 + 0.4 * (1.0 - absf(girar))
		quiere = clampf(quiere - beta * ayuda, -maximo, maximo)
		if girar * v.giro_vel < 0.0 or absf(beta) > 0.15:
			rapidez *= 1.9  # contravolante: más rápido
	elif girar == 0.0:
		rapidez *= 1.3
	v.angulo_ruedas = move_toward(v.angulo_ruedas, quiere, rapidez * delta)
	v.giro_volante = v.angulo_ruedas


func campo_abierto() -> bool:
	if prueba_campo >= 0:
		return prueba_campo == 1
	return v._factor_suelo() < 0.999


## Pega el auto al suelo, o lo deja volar si el suelo se le va de abajo (una loma a fondo).
func apoyar(delta: float) -> void:
	var h := MundoVivo.altura(v.global_position)
	if _piso == INF or absf(h - _piso) > 1.5 or delta <= 0.0:
		_piso = h
		_caida = 0.0
		en_aire = false
	var sube := clampf((h - _piso) / delta, -5.0, 5.0)
	_piso = h
	if en_aire:
		_caida -= G * delta
		v.global_position.y += _caida * delta
		if v.global_position.y <= h:
			en_aire = false
			v.global_position.y = h
			var choque := clampf(sube - _caida, 0.0, 6.0)
			_alto.y -= choque * 0.5
			v._cab.y -= choque * 0.06
			golpe = maxf(golpe, choque / 4.0)
			_caida = 0.0
	else:
		if absf(v.velocidad) > 7.0 and _caida - G * delta > sube + 0.45 and _caida > 0.4:
			en_aire = true
			_caida = minf(_caida, 4.0)
			v.global_position.y = maxf(v.global_position.y + _caida * delta, h)
		else:
			v.global_position.y = h
			_caida = lerpf(_caida, sube, 1.0 - exp(-20.0 * delta))
	if not en_aire:
		MundoVivo.inclinar(v, delta)


# --- La suspensión (lo que se ve) -------------------------------------------------

## Mueve la carrocería sobre las ruedas. Usa los mismos muelles _cab y _bal que el resto del código empuja
## con los golpes, así todo golpe se ve también acá. `ax` y `ay` en m/s² (ay: + hacia la izquierda).
func carroceria(delta: float, ax: float, ay: float) -> void:
	var rapidez := v.vel.length()
	var movida := absf(_alto.y) + absf(v._cab.y) + absf(v._bal.y)
	_sin_mover = 0.0 if v.conducido or rapidez > 0.05 or movida > 0.004 else _sin_mover + delta
	if _sin_mover > 0.5:
		return
	delta = minf(delta, 0.034)
	_pisos(delta, rapidez)
	# Lo que piden las cuatro ruedas: subir, cabecear, inclinarse
	var alto := 0.0
	var cab := 0.0
	var bal := 0.0
	var ancho2 := 0.0
	for w in _ruedas:
		alto += w.y
		cab += w.y * (-1.0 if w.atras else 1.0)
		bal += w.y * w.sitio.x
		ancho2 += w.sitio.x * w.sitio.x
	var n := maxf(_ruedas.size(), 1.0)
	alto /= n
	cab = cab / n * 2.0 / _largo
	bal = bal / maxf(ancho2, 0.05)
	var omega := TAU * float(man.hz)
	var o2 := omega * omega
	var h: float = man.centro
	var viaje: float = man.viaje
	var lim_cab := minf(viaje * 1.1 / (_largo * 0.5), 0.085)
	var lim_bal := minf(viaje * 1.1 / maxf(v.medio_ancho, 0.3), 0.115)
	cab += clampf(ax * h * 1.5 * float(man.cabeceo) / (o2 * 1.25 * maxf(_a * _b, 0.4)), -lim_cab, lim_cab)
	bal += clampf(-ay * h * 0.75 * float(man.balanceo) / (o2 * 1.5 * maxf(v.medio_ancho * v.medio_ancho * 0.55, 0.12)), -lim_bal, lim_bal)
	var z: float = man.amort
	_alto = _muelle(_alto, alto, o2, z, delta)
	v._cab = _muelle(v._cab, cab, o2 * 1.25, z, delta)
	v._bal = _muelle(v._bal, bal, o2 * 1.5, z * 1.1, delta)
	# Tope de goma: llegó al final del recorrido
	if absf(_alto.x) > viaje:
		if absf(_alto.y) > 0.35:
			golpe = maxf(golpe, clampf(absf(_alto.y) * 0.6, 0.0, 1.0))
		_alto.x = clampf(_alto.x, -viaje, viaje)
		_alto.y *= -0.25
	v._cab.x = clampf(v._cab.x, -lim_cab * 1.25, lim_cab * 1.25)
	v._bal.x = clampf(v._bal.x, -lim_bal * 1.25, lim_bal * 1.25)


func alto_carroceria() -> float:
	return _alto.x


static func _muelle(m: Vector2, a: float, o2: float, z: float, delta: float) -> Vector2:
	m.y += (o2 * (a - m.x) - 2.0 * sqrt(o2) * z * m.y) * delta
	m.x += m.y * delta
	return m


## A qué altura está el suelo debajo de cada rueda, comparado con el plano en el que apoya el auto.
func _pisos(delta: float, rapidez: float) -> void:
	if _ruido == null:
		_ruido = FastNoiseLite.new()
		_ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_ruido.frequency = 0.5
		_ruido.fractal_octaves = 2
	var base := v.global_transform
	var rugoso := (0.035 if campo_abierto() else 0.007) * clampf(rapidez / 3.0, 0.0, 1.0)
	var viaje: float = man.viaje
	for w in _ruedas:
		var obj := 0.0
		if en_aire:
			obj = -viaje  # sin suelo abajo, la rueda cuelga
		else:
			var p: Vector3 = base * Vector3(w.sitio.x, 0.0, w.sitio.z)
			obj = clampf(MundoVivo.altura(p) - p.y, -viaje * 1.6, viaje * 1.6)
			obj += _ruido.get_noise_2d(p.x, p.z) * rugoso * 1.6
		# La rueda también pesa: sube de golpe, baja con un poco de retraso
		w.vy = (obj - w.y) * (45.0 if obj > w.y else 22.0)
		w.y += clampf(w.vy * delta, -absf(obj - w.y), absf(obj - w.y))


## Pone cada rueda en el suelo aunque la carrocería se mueva. `giros`: rueda → [radio, ángulo].
func poner_ruedas(delta: float, giros: Dictionary) -> void:
	var caja := v.cuerpo.transform
	var inversa := caja.affine_inverse()
	var viaje: float = man.viaje
	var suelta := clampf(v._tumbo * 4.0, 0.0, 1.0)  # volcado: las ruedas van con la carrocería
	var barra := 0.0
	if man.eje_rigido:
		var iz := 0.0
		var de := 0.0
		var sep := 0.0
		for w in _ruedas:
			if w.atras:
				if w.sitio.x < 0.0: iz = w.y
				else: de = w.y
				sep += absf(w.sitio.x)
		barra = atan2(de - iz, maxf(sep, 0.3))
	for w in _ruedas:
		var r: Node3D = w.nodo
		if not is_instance_valid(r) or not giros.has(r) or r.get_parent() != v.dibujo:
			continue
		var g: Array = giros[r]
		g[1] = fposmod(g[1] - giran[1 if w.atras else 0] * delta / g[0], TAU)
		var rep := v.dibujo.reposo(String(r.name))
		var local: Vector3 = inversa * Vector3(w.sitio.x, w.sitio.y + w.y, w.sitio.z)
		var dy := clampf(local.y - w.sitio.y, -viaje, viaje) * (1.0 - suelta)
		var dobla := Basis(Vector3.UP, v.angulo_ruedas) if not w.atras else Basis.IDENTITY
		var parada := Basis(Vector3.BACK, -caja.basis.get_euler().z * (1.0 - suelta) + (barra if w.atras else 0.0))
		r.transform = Transform3D(parada * dobla * rep.basis * Basis(Vector3.RIGHT, g[1]), rep.origin + Vector3(0.0, dy, 0.0))


## En la copia que ve otro jugador no se calculan cubiertas: giran con lo que avanza, o quedan clavadas.
func copiar(clavadas: bool, delta: float) -> void:
	rodar(clavadas, delta)
	if not usa_peso():
		return
	var parte := clampf(absf(v.velocidad) / v.VELOCIDAD_MAX, 0.0, 1.0)
	var n: int = man.marchas
	var m := 1
	while m < n and absf(v.velocidad) > _tope_marcha(m, n, v.VELOCIDAD_MAX) * 0.93:
		m += 1
	if m != v.marcha:
		hubo_cambio = true
	v.marcha = m
	vueltas = _acercar_vueltas(maxf(parte if n <= 1 else absf(v.velocidad) / _tope_marcha(m, n, v.VELOCIDAD_MAX), 0.1), delta)
	carga = absf(v.gas)
	v.rpm = clampf(vueltas, 0.0, 1.0)


func rodar(clavadas: bool, delta: float) -> void:
	giran[0] = v.velocidad
	giran[1] = lerpf(giran[1], 0.0 if clavadas else v.velocidad, 1.0 - exp(-12.0 * delta))


## Marcas negras y polvo en las ruedas del eje que patina.
func marcar(ef: Node, derecha: Vector3, delta: float) -> void:
	v._espera_polvo -= delta
	var echa := v._espera_polvo <= 0.0
	if echa:
		v._espera_polvo = 0.07
	var i := 0
	for w in _ruedas:
		i += 1
		var fuerza := patina[1 if w.atras else 0]
		if fuerza < 0.25 or not is_instance_valid(w.nodo) or w.nodo.get_parent() != v.dibujo:
			continue
		var p: Vector3 = w.nodo.global_position
		ef.marcar(v.get_instance_id() * 8 + i, p, derecha, 0.2, fuerza)
		if echa and randf() < 0.6:
			ef.polvo(p - Vector3(0.0, 0.2, 0.0), fuerza)
