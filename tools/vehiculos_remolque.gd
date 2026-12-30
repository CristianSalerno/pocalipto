extends "res://tools/vehiculos_manejo.gd"
## Banco de remolcar (VR-03 y VR-04), sin ventana y más rápido que el reloj:
## godot --headless --path . --fixed-fps 60 -s res://tools/vehiculos_remolque.gd
## Ata, engancha y lleva a la rastra; escribe velocidades, cuánto se estira la cuerda y cuánto dobla el remolque.

var REM: GDScript  # se carga tarde: usa autoloads


func _initialize() -> void:
	mundo = Node3D.new()
	root.add_child(mundo)
	await process_frame
	REM = load("res://scripts/3d/vehiculos/remolque_vehiculo.gd")
	var solo := OS.get_cmdline_user_args()  # con "trailer" prueba solo el tráiler
	for par in ([["sedan", "lata"], ["lata", "camioneta"], ["tractor", "bus"]] if solo.is_empty() else []):
		await _cuerda(par[0], par[1])
	for par in [["camioneta", "acoplado"], ["tractor", "acoplado"], ["lata", "acoplado"], ["suv", "trailer"]]:
		if solo.is_empty() or solo[0] == par[1]:
			await _lanza(par[0], par[1])
	quit()


func _pon(c: String, z: float, x := 0.0) -> Node3D:
	var v = _nuevo(c)
	v.name = "%s_%d" % [c, v.get_instance_id() % 1000]
	v.global_position = Vector3(x, 0, z)
	v.set_physics_process(true)
	return v


func _corre(a, seg: float, gas: float, giro: float, cada := Callable()) -> void:
	for i in int(seg * 60):
		a.gas = gas
		a.giro_pedido = giro
		await physics_frame
		if cada.is_valid():
			cada.call()


func _cuerda(ca: String, cb: String) -> void:
	var a = _pon(ca, 0.0)
	var b = _pon(cb, 9.0)
	b.conducido = false
	b.motor_encendido = false
	await process_frame
	print("-- cuerda: %s lleva a %s" % [ca, cb])
	a.poner_extra("cuerda", [String(b.name), 1.0, -1.0])
	b.poner_extra("atado", [String(a.name), -1.0, 1.0])
	var m := {"max": 0.0, "min": 99.0}
	var mide := func() -> void:
		var d: float = REM.gancho(a, 1.0).distance_to(REM.gancho(b, -1.0))
		m.max = maxf(m.max, d)
		m.min = minf(m.min, d)
	for t in [["recta 8 s", 8.0, 1.0, 0.0], ["curva 6 s", 6.0, 0.5, 0.6], ["otra curva 6 s", 6.0, 0.5, -0.6], ["recta 4 s", 4.0, 0.6, 0.0], ["frena 4 s", 4.0, -1.0 , 0.0]]:
		m.max = 0.0
		m.min = 99.0
		if t[2] < 0.0:
			for i in 240:
				a.gas = -1.0 if a.velocidad > 0.5 else 0.0
				a.giro_pedido = 0.0
				await physics_frame
				mide.call()
		else:
			await _corre(a, t[1], t[2], t[3], mide)
		print("%-15s van %5.1f y %5.1f km/h · cuerda %4.1f a %4.1f m · ángulo entre los dos %4.0f°%s" % [t[0], a.velocidad * 3.6, b.vel.length() * 3.6,
			m.min, m.max, rad_to_deg(wrapf(b.rotation.y - a.rotation.y, -PI, PI)), "" if a.extra.get("cuerda") is Array else "  (CORTADA)"])
	a.queue_free()
	b.queue_free()
	await process_frame


func _lanza(ca: String, cb: String) -> void:
	var a = _pon(ca, 0.0)
	var b = _pon(cb, 7.0, 0.5)
	b.conducido = false
	await process_frame
	print("-- lanza: %s lleva a %s" % [ca, cb])
	a.poner_extra("remolque", String(b.name))
	b.poner_extra("tira", String(a.name))
	var m := {"lejos": 0.0, "ang": 0.0}
	var mide := func() -> void:
		m.lejos = maxf(m.lejos, REM._plano(REM.gancho(a, 1.0)).distance_to(REM._plano(REM.gancho(b, -1.0))))
		m.ang = maxf(m.ang, absf(rad_to_deg(wrapf(b.rotation.y - a.rotation.y, -PI, PI))))
	for t in [["arrima 1 s", 1.0, 0.0, 0.0], ["recta 8 s", 8.0, 1.0, 0.0], ["curva 6 s", 6.0, 0.5, 0.7], ["recta 4 s", 4.0, 0.7, 0.0], ["volantazo 2 s", 2.0, 1.0, -1.0], ["frena 5 s", 5.0, 0.0, 0.0], ["atrás recto 3 s", 3.0, -0.5, 0.0], ["atrás doblando", 5.0, -0.5, 0.4]]:
		m.lejos = 0.0
		m.ang = 0.0
		if String(t[0]).begins_with("frena"):
			for i in 300:
				a.gas = -1.0 if a.velocidad > 0.5 else 0.0
				a.giro_pedido = 0.0
				await physics_frame
				mide.call()
		else:
			await _corre(a, t[1], t[2], t[3], mide)
		print("%-16s va a %5.1f km/h (remolque %5.1f) · gancho separado %4.2f m · ángulo máx %4.0f°, final %4.0f°" % [t[0], a.velocidad * 3.6, b.velocidad * 3.6, m.lejos, m.ang,
			rad_to_deg(wrapf(b.rotation.y - a.rotation.y, -PI, PI))])
	a.queue_free()
	b.queue_free()
	await process_frame
