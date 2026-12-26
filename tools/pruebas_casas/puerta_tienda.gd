extends SceneTree
## Puerta de tienda detrás de la persiana: se abre, se guarda y se vuelve a cargar. ¿Vuelve abierta?
var a
var m: Node3D


func _initialize() -> void:
	await process_frame
	a = load("res://tools/pruebas_casas/ayuda.gd").new()
	await a.cargar(self)
	m = a.m
	var casos := {}
	for i in a.casas.edificios.size():
		if casos.size() >= 3:
			break
		var e = a.casas.edificios[i]
		if not e.nombre in ["tienda", "carniceria", "panaderia", "farmacia", "univermag", "supermercado", "kiosco", "gastronom"]:
			continue
		await a.montar(e)
		await a.cuadros(5)
		var per = m.modulo("tiendas")._persiana_de(e)
		if per == null:
			continue
		for n in e.puertas.size():
			var q = e.puertas[n]
			if q.rota or q.global_position.distance_to(per.global_position) > 1.6:
				continue
			m.modulo("tiendas")._mover_persiana(per, false)
			await a.cuadros(90)
			if not q.abierta:
				q.usar(m)
			await a.cuadros(120)
			casos[i] = n
			decir("ANTES ", i, n)
			break
	print("GUARDAR '", m.guardar_partida(), "'")
	root.get_node("Ajustes").cargar_partida = true
	reload_current_scene()
	await a.cuadros(60)
	m = current_scene
	while m.precalentando():
		await process_frame
	a.m = m
	a.casas = m.modulo("casas")
	for i in casos:
		await a.montar(a.casas.edificios[i])
		await a.cuadros(30)
		decir("DESPUES", i, casos[i])
	print("FIN")
	quit()


func decir(que: String, i: int, n: int) -> void:
	var e = a.casas.edificios[i]
	var t = m.modulo("tiendas")
	print("PUERTA %s %s: abierta=%s choca=%s persiana_abierta=%s" % [que, e.nombre, e.puertas[n].abierta, not e.puertas[n].forma.disabled, t._abierta(t._persiana_de(e))])
