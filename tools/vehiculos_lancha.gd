extends "res://tools/vehiculos_remolque.gd"
## Prueba de tirar la lancha al agua (VR-04), sin ventana, en una orilla de mentira que baja hacia +z:
## godot --headless --path . --fixed-fps 60 -s res://tools/vehiculos_lancha.gd

class Orilla:
	extends RefCounted
	var g := 0.14  # cuánto baja por metro
	func pisable(_x: float, z: float) -> float: return maxf(-maxf(z - 20.0, 0.0) * g, -3.5)
	func altura(x: float, z: float) -> float: return pisable(x, z)
	func normal(_x: float, z: float) -> Vector3: return Vector3(0.0, 1.0, g).normalized() if z > 20.0 and pisable(0, z) > -3.5 else Vector3.UP

class Mapa:
	extends Node
	var costa = null
	func agua_y() -> float: return 0.03
	func en_carretera(_x: float, _z: float, _m := 0.0) -> bool: return false
	func agua_en(_x: float, z: float) -> Vector2:
		var f := maxf(-maxf(z - 20.0, 0.0) * 0.14, -3.5)
		return Vector2(0.03 - f, f) if z > 20.3 else Vector2.ZERO

class MundoFalso:
	extends Node3D
	var mundo_grande: Object

var orilla := Orilla.new()


func _initialize() -> void:
	mundo = MundoFalso.new()
	mundo.mundo_grande = Mapa.new()
	mundo.add_child(mundo.mundo_grande)
	root.add_child(mundo)
	await process_frame
	root.get_node("MundoVivo").relieve = orilla
	REM = load("res://scripts/3d/vehiculos/remolque_vehiculo.gd")
	await _hondo()
	await _bascula()
	await _ahogado()
	await _suelto()
	quit()


func _di(que: String, a, t, b) -> void:
	print("%-26s auto z %5.1f agua %4.2f · tráiler z %5.1f agua %4.2f %4.0f km/h · lancha z %5.1f y %5.2f %s cabeceo %3.0f° %4.1f m/s" % [que,
		a.position.z if a else 0.0, a.hondo_agua if a else 0.0, t.position.z, t.hondo_agua, t.velocidad * 3.6, b.position.z, b.position.y,
		"ARRIBA" if String(b.extra.get("sobre", "")) != "" else "suelta", rad_to_deg(b.rotation.x), b.vel.length()])


func _tren(z: float, con_auto := true) -> Array:
	var a = _pon("suv", z) if con_auto else null
	var t = _pon("trailer", z + 6.0)
	var b = _pon("lancha", z + 6.0)
	for v in [t, b]:
		v.conducido = false
		v.motor_encendido = false
	b.poner_extra("sobre", String(t.name))
	t.poner_extra("carga", String(b.name))
	if a:
		a.poner_extra("remolque", String(t.name))
		t.poner_extra("tira", String(a.name))
	await _espera(60)
	return [a, t, b]


func _espera(n: int) -> void:
	for i in n:
		await physics_frame


func _borra(l: Array) -> void:
	for v in l:
		if v:
			v.queue_free()
	await process_frame


func _hondo() -> void:
	print("-- de culata hasta que flote")
	var l := await _tren(8.0)
	var a = l[0]; var t = l[1]; var b = l[2]
	_di("quieto", a, t, b)
	for i in 900:
		a.gas = -0.4 if a.velocidad > -2.5 else 0.0
		await physics_frame
		if b.has_meta("cuna") and b.get_meta("cuna").vs > 0.0:
			break
	_di("empieza a flotar", a, t, b)
	for i in 300:
		a.gas = 1.0 if a.velocidad < -0.1 else 0.0
		await physics_frame
		if String(b.extra.get("sobre", "")) == "":
			break
	_di("la lancha se fue", a, t, b)
	for i in 120:
		a.gas = 1.0 if a.velocidad < 0.0 else 0.0
		await physics_frame
	_di("2 s después", a, t, b)
	await _corre(a, 5.0, 0.6, 0.0)
	_di("el auto sale 5 s", a, t, b)
	# volver a cargarla
	for i in 900:
		a.gas = -0.4 if a.velocidad > -2.5 else 0.0
		await physics_frame
		if t.hondo_agua > 0.75:
			break
	b.global_position = t.global_position + Vector3(0.6, 0.0, 3.0)
	b.global_position.y = 0.03
	await _espera(5)
	print("alcanza el malacate: ", REM._alcanza_barco(t, b))
	b.poner_extra("sobre", String(t.name))
	t.poner_extra("carga", String(b.name))
	for i in 240:
		a.gas = 1.0 if a.velocidad < -0.1 else 0.0
		await physics_frame
	_di("cargada de nuevo", a, t, b)
	await _corre(a, 6.0, 0.6, 0.0)
	_di("afuera, 6 s", a, t, b)
	await _borra(l)


func _bascula() -> void:
	print("-- poco hondo, levantando la cama")
	var l := await _tren(18.5)
	var a = l[0]; var t = l[1]; var b = l[2]
	_di("quieto", a, t, b)
	t.poner_extra("cama", true)
	for i in 5:
		await _espera(75)
		_di("%.1f s" % ((i + 1) * 1.25), a, t, b)
	await _borra(l)


func _suelto() -> void:
	print("-- tráiler suelto en la bajada")
	var l := await _tren(16.0, false)
	for i in 5:
		await _espera(120)
		_di("%d s" % ((i + 1) * 2 + 1), null, l[1], l[2])
	await _borra(l)


func _ahogado() -> void:
	print("-- el auto se metió de más")
	var a = _pon("suv", 26.2)
	await _espera(30)
	print("motor ", a.motor_encendido, " agua ", a.hondo_agua)
	await _corre(a, 5.0, 0.6, 0.0)
	print("a los 5 s z ", a.position.z, " motor ", a.motor_encendido, " vel ", a.velocidad)
	await _borra([a])
