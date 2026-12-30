extends SceneTree
## Banco de pruebas del manejo (VR-01): maneja cada vehículo sin ventana y escribe sus tiempos. Uso:
## godot --headless --path . -s res://tools/vehiculos_manejo.gd -- [viejo] [claves…]
## Columnas: segundos a 30 y 60 km/h (0 = no llega), máxima, metros de frenada desde la máxima, en curva a
## fondo: m/s² de costado, giro (°/s) y ángulo de derrape; freno de mano 1 s: derrape máximo; marcha atrás;
## y cuánto se mueve la carrocería al frenar (cabeceo °) y al doblar (balanceo °).

const DT := 1.0 / 60.0
var mundo: Node3D


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	mundo = Node3D.new()
	root.add_child(mundo)
	await process_frame
	var fisica := root.get_node("Fisica")
	if a.has("viejo"):
		fisica.activas["vehiculos_reales"] = false
	var claves := Array(a).filter(func(c: String) -> bool: return c != "viejo")
	if claves.is_empty():
		claves = load("res://datos/manejo.gd").LISTA.keys()
	print("%-14s %4s %5s %5s %5s %6s %5s %6s %6s %6s %5s %5s %5s" % ["", "usa", "30", "60", "max", "frena", "lat", "giro", "derr", "mano", "atras", "cab", "bal"])
	for c in claves:
		if load("res://datos/vehiculos.gd").de(c).agua:
			continue
		await _probar(c)
	quit()


func _nuevo(c: String) -> Node3D:
	var v = load("res://scripts/3d/vehiculo_3d.gd").new()
	v.modelo = c
	mundo.add_child(v)
	v.set_physics_process(false)
	v.conducido = true
	v.motor_encendido = true
	v.salud = v.vida_max
	v.energia = v.energia_max
	for p in v.partes:
		v.partes[p] = true
	return v


func _pasos(v, seg: float, gas: float, giro: float, mano := false, cada := Callable()) -> void:
	for i in int(seg / DT):
		v.gas = gas
		v.giro_pedido = giro
		v.freno_mano = mano
		v._mover(DT)
		if cada.is_valid():
			cada.call(i * DT)


func _derrape(v) -> float:
	var f: float = v.vel.dot(-v.global_transform.basis.z)
	return rad_to_deg(absf(atan2(v.vel.dot(v.global_transform.basis.x), maxf(absf(f), 0.5)))) if v.vel.length() > 1.5 else 0.0


func _probar(c: String) -> void:
	var v = _nuevo(c)
	await process_frame
	var m := {"t30": 0.0, "t60": 0.0, "der": 0.0, "mano": 0.0, "cab": 0.0, "bal": 0.0}
	_pasos(v, 14.0, 1.0, 0.0, false, func(t: float) -> void:
		if m.t30 == 0.0 and v.velocidad * 3.6 >= 30.0: m.t30 = t
		if m.t60 == 0.0 and v.velocidad * 3.6 >= 60.0: m.t60 = t)
	var maxima: float = v.velocidad
	var frena := 0.0
	var n := 0
	while v.velocidad > 0.2 and n < 600:
		_pasos(v, DT * 1.01, -1.0, 0.0)
		m.cab = maxf(m.cab, rad_to_deg(absf(v.cuerpo.rotation.x)))
		n += 1
		frena += absf(v.velocidad) * DT
	_pasos(v, 1.0, 0.0, 0.0)
	_pasos(v, 5.0, 1.0, 0.0)
	_pasos(v, 1.5, 1.0, 1.0, false, func(_t: float) -> void: m.bal = maxf(m.bal, rad_to_deg(absf(v.cuerpo.rotation.z))))
	_pasos(v, 1.5, 1.0, 1.0, false, func(_t: float) -> void: m.der = maxf(m.der, _derrape(v)))
	var giro: float = rad_to_deg(v.giro_vel)
	var lat: float = absf(v.giro_vel * v.velocidad)
	_pasos(v, 3.0, 0.0, 0.0)
	_pasos(v, 4.0, 1.0, 0.0)
	_pasos(v, 1.0, 0.0, 1.0, true, func(_t: float) -> void: m.mano = maxf(m.mano, _derrape(v)))
	_pasos(v, 8.0, 0.0, 0.0, true)
	var quieto: float = v.vel.length()
	_pasos(v, 5.0, -1.0, 0.0)
	print("%-14s %4s %5.1f %5.1f %5.1f %6.1f %5.1f %6.1f %6.1f %6.1f %5.1f %5.1f %5.1f %s" % [c, "si" if v.peso.usa_peso() else "no", m.t30, m.t60, maxima * 3.6, frena, lat, giro, m.der, m.mano, v.velocidad, m.cab, m.bal, "" if quieto < 0.05 else "NO PARA %.2f" % quieto])
	v.queue_free()
	await process_frame
