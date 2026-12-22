extends RefCounted
## El blindaje casero que se le clava a cualquier vehículo en el modo construcción:
## nivel 1, tablas, barrotes y chapas; nivel 2, además una cuña con pinchos adelante.

const Atrezo := preload("res://scripts/3d/atrezo.gd")


static func armar(v: Node3D, nivel: int) -> Node3D:
	var p := Node3D.new()
	p.name = "Blindaje"
	v.cuerpo.add_child(p)
	if nivel <= 0:
		return p
	var azar := RandomNumberGenerator.new()
	azar.seed = 99
	var madera := Atrezo.mat("madera_mueble", Color(0.85, 0.75, 0.62), 2.0)
	var oxido := Atrezo.color(Color(0.45, 0.27, 0.15), 0.85, 0.35)
	var hierro := Atrezo.color(Color(0.5, 0.5, 0.48), 0.6, 0.6)
	var clavo := Atrezo.color(Color(0.3, 0.3, 0.3), 0.5, 0.7)
	var medio: float = v.medio_ancho
	var d: ModeloVehiculo = v.dibujo

	# tablas sobre las ventanillas de cada lado
	for lado in ["i", "d"]:
		var s := -1.0 if lado == "i" else 1.0
		var a := INF
		var b := -INF
		var y := 0.0
		var x := 0.0
		var cuantas := 0
		for n in ["vidrio_1", "vidrio_2", "vidrio_3"]:
			if not d.piezas.has(n + String(lado)):
				continue
			var c: AABB = _caja_de(v, n + String(lado))
			a = minf(a, c.position.z)
			b = maxf(b, c.end.z)
			y += c.get_center().y
			x = maxf(x, absf(c.get_center().x))
			cuantas += 1
		if cuantas == 0:
			continue
		y /= cuantas
		for i in 3:
			var t := Atrezo.caja(p, Vector3(0.03, 0.09, b - a + 0.3),
				Vector3(s * (x + 0.07), y - 0.15 + i * 0.15, (a + b) * 0.5), madera)
			t.rotation.x = azar.randf_range(-0.06, 0.06)
		if d.piezas.has("puerta_1" + String(lado)):
			var puerta: AABB = _caja_de(v, "puerta_1" + String(lado))
			var alto := maxf(puerta.size.y * 0.45, 0.3)
			var centro := Vector3(s * (medio + 0.03), puerta.position.y + alto * 0.5 + 0.08, puerta.get_center().z)
			Atrezo.caja(p, Vector3(0.03, alto, 0.9), centro, oxido)
			for k in 4:
				Atrezo.caja(p, Vector3(0.03, 0.035, 0.035), centro + Vector3(s * 0.02,
					(alto * 0.5 - 0.06) * (1 if k < 2 else -1), 0.38 * (1 if k % 2 == 0 else -1)), clavo)

	# barrotes delante del parabrisas y tablas en la luneta
	if d.piezas.has("vidrio_parabrisas"):
		var c: AABB = _caja_de(v, "vidrio_parabrisas")
		var caida := atan2(c.size.z, c.size.y)
		for i in 4:
			var barra := Atrezo.caja(p, Vector3(0.025, Vector2(c.size.y, c.size.z).length() + 0.1, 0.025),
				c.get_center() + Vector3(lerpf(-0.38, 0.38, i / 3.0) * c.size.x, 0.03, -0.07), hierro)
			barra.rotation.x = caida
	if d.piezas.has("vidrio_luneta") and _caja_de(v, "vidrio_luneta").get_center().z > v.medio_largo * 0.3:
		var c: AABB = _caja_de(v, "vidrio_luneta")
		for i in 3:
			Atrezo.caja(p, Vector3(c.size.x + 0.15, 0.09, 0.03),
				Vector3(0, c.position.y + c.size.y * (0.2 + 0.3 * i), c.end.z + 0.05), madera)

	# rueda de auxilio en el techo
	if not v.datos.abierto:
		Atrezo.cilindro(p, 0.3, 0.3, 0.18, Vector3(0.1, d.caja.end.y + 0.05, 0.35),
			Atrezo.color(Color(0.07, 0.07, 0.07), 0.95, 0.0), Vector3.ZERO, 14)

	if nivel >= 2:
		var z: float = d.caja.position.z - 0.12
		var ancho := medio * 2.0
		for s in [-1.0, 1.0]:
			var chapa := Atrezo.caja(p, Vector3(ancho * 0.62, 0.35, 0.05), Vector3(s * ancho * 0.24, 0.45, z), oxido)
			chapa.rotation.y = -s * 0.45
		Atrezo.caja(p, Vector3(ancho + 0.1, 0.12, 0.12), Vector3(0, 0.66, z + 0.05), madera)
		for i in 7:
			Atrezo.cilindro(p, 0.0, 0.035, 0.28, Vector3(lerpf(-0.45, 0.45, i / 6.0) * ancho, 0.66, z - 0.14), hierro,
				Vector3(-PI / 2, 0, 0), 6)
	return p


## La caja de una pieza en reposo, medida dentro del vehículo.
static func _caja_de(v: Node3D, n: String) -> AABB:
	var d: ModeloVehiculo = v.dibujo
	var m: MeshInstance3D = d.pieza(n)
	var t: Transform3D = d.reposo(n)
	var padre := m.get_parent()
	while padre is MeshInstance3D:
		t = d.reposo(padre.name) * t
		padre = padre.get_parent()
	return t * m.get_aabb()
