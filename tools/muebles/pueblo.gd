extends RefCounted
# PRUEBA: fotos de Thornville amueblado (plaza, patios y casas por dentro). Con el lanzador invisible (tools/capturas_luz/godot_quieto.sh).
var t


func correr(m) -> void:
	m.hud.visible = false
	var p: Node3D
	for l in m.get_tree().get_nodes_in_group("lugares"):
		if l.tipo == "pueblo":
			p = l
	m.jugador.set_physics_process(false)
	m.jugador.visible = false
	var cam := Camera3D.new()
	m.add_child(cam)
	cam.fov = 70
	cam.near = 0.05
	cam.current = true
	m.jugador.global_position = p.to_global(Vector3(0, 0.1, 12))
	for _i in 12:
		await t.q(20)
	for v in [["plaza1", Vector3(1.5, 1.7, 4.0), Vector3(-2.5, 0.9, 12)], ["plaza2", Vector3(-5, 5.5, 26), Vector3(-6, 0, 13)], ["plaza3", Vector3(-7.5, 1.7, 13), Vector3(-13, 0.6, 17)], ["plaza4", Vector3(0, 1.7, 11), Vector3(8, 0.8, 14)], ["patio", Vector3(-22, 4.5, 24), Vector3(-21, 0.5, 16)]]:
		cam.global_position = p.to_global(v[1])
		cam.look_at(p.to_global(v[2]))
		await t.q(8)
		await t.foto(v[0])
	for i in p.casas.size():
		var c: Array = p.casas[i]
		var casa: Node3D = c[0]
		m.jugador.global_position = casa.to_global(Vector3(-c[1] / 4.0, 0.1, c[2] / 2.0 - 1.0))
		var t0 := Time.get_ticks_msec()
		var peor := 0.0
		for _k in 60:
			await t.q(1)
			peor = maxf(peor, m.get_process_delta_time())
		var n := 0
		for h in m.modulo("muebles").habitaciones:
			if casa.is_ancestor_of(h):
				n += h.trabajo.puestos.size() if h.trabajo else 0
		print("# casa %d: %d piezas, peor fotograma %.0f ms" % [i, n, peor * 1000.0])
		for v in [["a", Vector3(-c[1] / 4.0, 1.65, c[2] / 2.0 - 0.5), Vector3(0.6, 0.9, -c[2] / 2.0)], ["b", Vector3(-c[1] / 2.0 + 0.6, 1.8, 0.2), Vector3(c[1] / 2.0, 0.7, -0.5)]]:
			cam.global_position = casa.to_global(v[1])
			cam.look_at(casa.to_global(v[2]))
			await t.q(5)
			await t.foto("c%d%s" % [i, v[0]])
