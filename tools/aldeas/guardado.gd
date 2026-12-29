extends SceneTree
## PRUEBA de guardar y volver a abrir una partida con la aldea: te uniste, moviste un vehículo y murió un vecino.
## Usa el archivo de las pruebas (scripts/partida.gd), nunca la partida de verdad, y lo borra al terminar.
##   POCALIPTO_SEMILLA=11 POCALIPTO_ALDEA=fort_mullet godot --headless --path . -s res://tools/aldeas/guardado.gd

var fallos := 0


func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var a := root.get_node("Ajustes")
	a.mapa_aleatorio = true
	a.intro = false
	a.hora_inicio = 13
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	_probar.call_deferred()
	create_timer(280.0).timeout.connect(func():
		print("FALLA la prueba no terminó")
		quit(1))


func _esperar(n: int) -> void:
	for i in n:
		await physics_frame


func _ver(que: String, bien: bool, dato = "") -> void:
	print("  ok  " if bien else "FALLA ", que, "  ", dato)
	if not bien:
		fallos += 1


func _probar() -> void:
	await _esperar(150)
	var partida: GDScript = load("res://scripts/partida.gd")
	if not partida.es_prueba():
		quit(1)
		return
	var mundo: Node = current_scene
	mundo.depuracion.inmortal = true
	var a: Node3D = mundo.modulo("aldeas").aldeas.values()[0]
	var pos: Vector3 = a.global_position
	a.union.encontrada = true
	a.union.unirse()
	a._muertos.append("Skeeter")
	var v: Node3D = a.vehiculos[0]
	var nombre := str(v.name)
	var cuantos: int = a.vehiculos.size()
	v.global_position += Vector3(0, 0.3, 0) + a.global_basis.z * 60.0
	await _esperar(60)
	var donde: Vector3 = v.global_position
	var mensaje: String = mundo.guardar_partida()
	_ver("guarda", mensaje == "", mensaje)

	root.get_node("Ajustes").cargar_partida = true
	change_scene_to_file("res://escenas/mundo_3d.tscn")
	await _esperar(200)
	mundo = current_scene
	mundo.depuracion.inmortal = true
	var m: Node = mundo.modulo("aldeas")
	_ver("la aldea sigue", m.aldeas.size() == 1, m.aldeas.size())
	if m.aldeas.is_empty():
		quit(1)
		return
	a = m.aldeas.values()[0]
	_ver("en el mismo sitio", a.global_position.distance_to(pos) < 0.5, a.global_position)
	_ver("sigues unido", a.union.unido)
	_ver("las tiendas del Estado siguen cerradas", m.tienda_cerrada())
	_ver("los muertos no vuelven", "Skeeter" in a._muertos and not a.gente.has("Skeeter"), a._muertos)
	_ver("los vehículos, sin repetirse", a.vehiculos.size() == cuantos, a.vehiculos.size())
	var iguales := get_nodes_in_group("vehiculos").filter(func(c): return str(c.name) == nombre)
	_ver("el que moviste está donde lo dejaste", iguales.size() == 1 and iguales[0].global_position.distance_to(donde) < 3.0,
		iguales[0].global_position.distance_to(donde) if iguales else "no está")
	_ver("hay rastros", a.rastros != null and a.rastros.camino.size() > 7)
	partida.borrar()
	print("FALLOS: ", fallos)
	quit(1 if fallos else 0)
