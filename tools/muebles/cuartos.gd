extends RefCounted
# PRUEBA: arma un cuarto de cada tipo sobre una plataforma en el aire y les saca fotos desde arriba y desde dentro.
# Se corre con el lanzador invisible (tools/capturas_luz/godot_quieto.sh). Variables: TIPOS=cocina,sala ESTADO=0.2 RIQUEZA=0.6 SEMILLA=5 VISTA=arriba|dentro|todo
var t
const TIPOS := {"cocina": Vector2(3.6, 3.4), "sala": Vector2(5, 4.4), "dormitorio": Vector2(4, 3.6), "dormitorio_ninos": Vector2(3.8, 3.4), "bano": Vector2(2.4, 2.4),
	"recibidor": Vector2(2.6, 2.6), "pasillo": Vector2(1.8, 5), "comedor": Vector2(4.4, 3.8), "despacho": Vector2(3.6, 3.4), "deposito": Vector2(3.4, 3.4), "garaje": Vector2(4.4, 6),
	"taller": Vector2(5, 4.4), "lavadero": Vector2(2.8, 2.6), "altillo": Vector2(5, 4), "aula": Vector2(7, 6), "consultorio": Vector2(4.4, 4), "oficina": Vector2(6, 5),
	"tienda": Vector2(6, 5), "farmacia": Vector2(5, 4.4), "supermercado": Vector2(9, 7), "bar": Vector2(6, 5), "cuartel": Vector2(6, 5), "establo": Vector2(6, 5), "escalera": Vector2(2.6, 4.5)}
const Y := 60.0


func _caja(padre: Node3D, centro: Vector3, tam: Vector3, color: Color) -> void:
	var c := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = tam
	f.shape = b
	c.add_child(f)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	bm.material = mat
	mi.mesh = bm
	c.add_child(mi)
	c.position = centro
	padre.add_child(c)


func correr(m) -> void:
	var mod = m.modulo("muebles")
	var lista: Array = Array(OS.get_environment("TIPOS").split(",", false))
	if lista.is_empty():
		lista = TIPOS.keys()
	var estado := float(OS.get_environment("ESTADO")) if OS.has_environment("ESTADO") else 0.1
	var riqueza := float(OS.get_environment("RIQUEZA")) if OS.has_environment("RIQUEZA") else 0.6
	var semilla := int(OS.get_environment("SEMILLA")) if OS.has_environment("SEMILLA") else 5
	var vista := OS.get_environment("VISTA") if OS.has_environment("VISTA") else "arriba"
	m.hud.visible = false
	var base := Node3D.new()
	m.add_child(base)
	base.position = Vector3(0, Y, 0)
	var cuartos := {}
	var i := 0
	for tipo in lista:
		var tam: Vector2 = TIPOS[tipo]
		var casa := Node3D.new()
		base.add_child(casa)
		casa.position = Vector3((i % 6) * 12.0, 0, (i / 6) * 10.0)
		i += 1
		var x := tam.x / 2
		var z := tam.y / 2
		_caja(casa, Vector3(0, -0.1, 0), Vector3(tam.x + 0.3, 0.2, tam.y + 0.3), Color(0.42, 0.33, 0.24))
		var pared := Color(0.62, 0.66, 0.55)
		# sur con puerta en -x/3; norte con ventana en el medio; este y oeste enteras
		var p := -x / 3.0
		_caja(casa, Vector3((-x + p - 0.5) / 2, 1.3, z + 0.08), Vector3(maxf(p - 0.5 + x, 0.02), 2.6, 0.16), pared)
		_caja(casa, Vector3((x + p + 0.5) / 2, 1.3, z + 0.08), Vector3(x - p - 0.5, 2.6, 0.16), pared)
		_caja(casa, Vector3(0, 0.45, -z - 0.08), Vector3(tam.x, 0.9, 0.16), pared)
		for s in [-1, 1]:
			_caja(casa, Vector3(s * (x + 0.6) / 2, 1.75, -z - 0.08), Vector3(x - 0.6, 1.7, 0.16), pared)
			_caja(casa, Vector3(s * (x + 0.08), 1.3, 0), Vector3(0.16, 2.6, tam.y + 0.3), pared)
		var hab := {"padre": casa, "tipo": tipo, "rect": Rect2(-x, -z, tam.x, tam.y), "y": 0.0, "alto": 2.6, "piso": 0, "puertas": [{"pos": Vector2(p, z), "lado": "s", "ancho": 1.0}],
			"ventanas": [{"pos": Vector2(0, -z), "lado": "n", "ancho": 1.2, "alfeizar": 0.9}], "huecos": [], "semilla": semilla, "riqueza": riqueza, "estado": estado, "lampara": true}
		cuartos[tipo] = mod.amueblar(hab)[0]
	m.jugador.set_physics_process(false)
	m.jugador.global_position = Vector3(-3.5, Y + 0.1, -4)
	var t0 := Time.get_ticks_msec()
	for tipo in cuartos:
		cuartos[tipo].ya()
	print("# %d cuartos en %d ms" % [cuartos.size(), Time.get_ticks_msec() - t0])
	var cam := Camera3D.new()
	m.add_child(cam)
	cam.current = true
	for tipo in cuartos:
		var h = cuartos[tipo]
		var tam: Vector2 = TIPOS[tipo]
		var o: Vector3 = h.global_position
		m.jugador.global_position = o + Vector3(-tam.x / 6, 0.1, tam.y / 2 + 1.0)
		var sueltos := 0
		for p in h.trabajo.puestos:
			if p["suelto"]:
				sueltos += 1
		print("# %s: %d piezas, %d sueltas, %d superficies" % [tipo, h.trabajo.puestos.size(), sueltos, h.trabajo.malla.get_surface_count() if h.trabajo.malla else 0])
		if vista != "dentro":
			cam.fov = 45
			cam.near = 0.05
			var alto := maxf(tam.x / 1.55, tam.y) * 1.35 + 1.6
			cam.global_position = o + Vector3(0, alto, tam.y * 0.42)
			cam.look_at(o + Vector3(0, 0.3, 0))
			m.jugador.visible = false
			await t.q(4)
			await t.foto("a_" + tipo)
		if h.lampara:
			h.lampara.encender(true)
		if vista != "arriba":
			cam.fov = 78
			cam.global_position = o + Vector3(-tam.x / 6, 1.6, tam.y / 2 - 0.15)
			cam.look_at(o + Vector3(tam.x * 0.14, 0.85, -tam.y / 2))
			m.jugador.visible = false
			await t.q(4)
			await t.foto("d_" + tipo)
