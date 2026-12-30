extends "res://tools/personajes/vitrina.gd"
## La pose al hombro sin cargar el mundo (CG-01): rápido para ajustarla.
##   QUIETO_MAX=60 tools/capturas_luz/godot_quieto.sh --path . -s res://tools/cargar/estudio.gd -- estudio CARPETA


class Muneco extends Node3D:
	var modelo: Node3D
	var _rig := {}
	var mirando := 0.0
	var herido := false


func _armar() -> void:
	carpeta = OS.get_cmdline_user_args()[1]
	super()


func _nuevo(cuerpo: String) -> Muneco:
	var m := Muneco.new()
	m.modelo = Node3D.new()
	m.add_child(m.modelo)
	mundo.add_child(m)
	m._rig = PersonajeDetalle.construir(m.modelo, {"cuerpo": cuerpo})
	return m


func _estudio() -> void:
	var c: Node3D = load("res://scripts/modulos/cargar.gd").new()
	c.set_physics_process(false)
	mundo.add_child(c)
	var yo := _nuevo("gordo")
	var n := _nuevo("flaco")
	await _frames(6)
	for pelea in [false, true]:
		var antes := {}
		for p in c.PARTES:
			if n._rig.get(p) is Node3D:
				antes[p] = Vector3.ZERO
		var f := {"nodo": n, "t": 1.0, "pelea": pelea, "desde": n.modelo.global_transform, "escala": Vector3.ONE, "antes": antes}
		c._reloj = 0.35
		for i in 6:
			c._colocar(f, yo)
			await process_frame
		if not pelea:
			for p in ["cadera", "tronco", "pecho", "cabeza", "muslo_izq"]:
				print(p, " eje Y ", (n._rig[p].global_basis.y as Vector3).snappedf(0.01), " en ", n._rig[p].global_position.snappedf(0.01), " rot ", n._rig[p].rotation.snappedf(0.01), " padre ", n._rig[p].get_parent().name)
		var vistas := {"izq": Vector3(-2.7, 1.6, -0.9), "atras": Vector3(-1.2, 1.7, 2.6), "frente": Vector3(0.3, 1.6, -2.9), "der": Vector3(2.7, 1.6, -0.9)}
		for vista in vistas:
			await _foto_a("est_%s_%s" % ["pelea" if pelea else "quieto", vista], vistas[vista], Vector3(0, 1.05, 0), 45)


func _foto_a(nombre: String, desde: Vector3, a: Vector3, fov: float) -> void:
	camara.fov = fov
	camara.look_at_from_position(desde, a)
	await _guardar(nombre)


func _guardar(nombre: String) -> void:
	await _frames(2)
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	im.save_jpg("%s/%s.jpg" % [carpeta, nombre], 0.9)
	print("FOTO ", nombre)
