extends "res://tools/vehiculos_manejo.gd"
## Banco de trepar y derrapar (VR-01), sin ventana:
## godot --headless --path . -s res://tools/vehiculos_trepar.gd -- [claves…]
## trepa = la rampa más empinada (grados) que sube desde parado, en el camino y en el pasto · derrape = segundos
## que aguanta de costado (más de 12°) tras un toque de freno de mano, con gas y contravolante · mayor ángulo.

class Rampa:
	var g := 0.0
	func pisable(_x: float, z: float) -> float: return -z * tan(g)
	func altura(x: float, z: float) -> float: return pisable(x, z)
	func normal(_x: float, _z: float) -> Vector3: return Vector3(0.0, cos(g), sin(g))

var rampa := Rampa.new()


func _initialize() -> void:
	mundo = Node3D.new()
	root.add_child(mundo)
	await process_frame
	var mv := root.get_node("MundoVivo")
	mv.relieve = rampa
	var claves := Array(OS.get_cmdline_user_args())
	if claves.is_empty():
		claves = load("res://datos/manejo.gd").LISTA.keys()
	print("%-14s %8s %6s %8s %7s %7s" % ["", "camino", "pasto", "derrapa", "ángulo", "sale a"])
	for c in claves:
		if load("res://datos/vehiculos.gd").de(c).agua:
			continue
		var v = _nuevo(c)
		await process_frame
		if not v.peso.usa_peso():
			v.queue_free()
			continue
		var t := [0, 0]
		for pasto in 2:
			v.peso.prueba_campo = pasto
			for grados in range(6, 50, 3):
				if not _sube(v, grados):
					break
				t[pasto] = grados
		v.peso.prueba_campo = -1
		rampa.g = 0.0
		_reponer(v)
		_pasos(v, 7.0, 1.0, 0.0)
		_pasos(v, 0.75, 0.0, 1.0, true)
		var m := {"t": 0.0, "a": 0.0, "va": true}
		for i in 360:
			var b := _derrape(v)
			m.a = maxf(m.a, b)
			var lado: float = signf(v.giro_vel)
			_pasos(v, DT * 1.01, 1.0, lado * (0.2 if b < 25.0 else -0.6))
			if b < 12.0 and i > 15:
				break
			m.t += DT
		print("%-14s %7d° %5d° %7.1fs %6.0f° %7.1f" % [c, t[0], t[1], m.t, m.a, v.vel.length() * 3.6])
		v.queue_free()
		await process_frame
	quit()


func _reponer(v) -> void:
	v.global_position = Vector3.ZERO
	v.rotation = Vector3.ZERO
	v.vel = Vector3.ZERO
	v.giro_vel = 0.0
	v.velocidad = 0.0
	v.peso.giran = PackedFloat32Array([0.0, 0.0])


func _sube(v, grados: float) -> bool:
	rampa.g = deg_to_rad(grados)
	_reponer(v)
	_pasos(v, 5.0, 1.0, 0.0)
	return v.vel.dot(-v.global_transform.basis.z) > 0.9
