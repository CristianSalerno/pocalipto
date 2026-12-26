extends "res://tools/rendimiento/ordenes.gd"
## PRUEBA de la sombra junta (MS-25): abre y rompe puertas, desmonta y mueve muebles, empuja barriles,
## esconde y transparenta piezas, y prende y apaga el interruptor. Después de cada cosa lee las mallas
## de vuelta y comprueba, pieza por pieza, que su sombra está donde está la pieza (o que no está, si
## la pieza la hace por su cuenta). Con FOTOS saca pares al final.
##   tools/capturas_luz/godot_quieto.sh --path . -s res://tools/rendimiento/probar_sombra_junta.gd -- noche x.json casa

var fallos := 0


func _ok(si: bool, que: String) -> void:
	print("PRUEBA ", "bien" if si else "MAL ", " · ", que)
	if not si:
		fallos += 1


func _esperar(s: float) -> void:
	await create_timer(s).timeout


## Cuántas piezas tienen la sombra donde no toca. [mal, juntas, sueltas]
func _revisar_todo(sj: Node) -> Array:
	var leidas := {}
	for t in sj.trozos:
		leidas[t] = t.malla.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var mal := 0
	var juntas := 0
	var sueltas := 0
	for p in sj.piezas:
		var vive: bool = is_instance_valid(p.mi) and p.mi.is_inside_tree()
		if p.junto:
			juntas += 1
		else:
			sueltas += 1
		if p.junto and not vive:
			mal += 1
			continue
		for parte in p.partes:
			var v: PackedVector3Array = leidas[parte[0]].slice(parte[1], parte[1] + parte[2])
			var debe: PackedVector3Array = (p.mi.global_transform * p.base_inv) * parte[0].vertices.slice(parte[1], parte[1] + parte[2]) if p.junto else PackedVector3Array()
			var bien := true
			for i in range(0, v.size(), 7):
				if v[i].distance_to(debe[i] if p.junto else Vector3.ZERO) > 0.02:
					bien = false
			if not bien:
				mal += 1
				if mal < 6:
					print("   mal: ", p.mi.get_path() if vive else "(ya no está)", " junto=", p.junto)
				break
	return [mal, juntas, sueltas]


func _mirar(sj: Node, que: String) -> Array:
	var r := _revisar_todo(sj)
	_ok(r[0] == 0, "%s → juntas %d, sueltas %d, mal puestas %d" % [que, r[1], r[2], r[0]])
	return r


func _de(sj: Node, raiz: Node) -> Array:
	return sj.piezas.filter(func(p): return is_instance_valid(p.mi) and (p.mi == raiz or raiz.is_ancestor_of(p.mi)))


func _todo() -> void:
	var m = mundo
	m.reloj.minutos_por_segundo = 0.0
	var sj: Node = m.find_child("SombraJunta", true, false)
	for e in get_nodes_in_group("enemigos"):
		e.queue_free()
	await _esperar(6.0)
	_mirar(sj, "al empezar")
	# Puertas
	var puertas := get_nodes_in_group("puertas").filter(func(d): return not _de(sj, d).is_empty() and not d.rota)
	print("puertas con sombra junta: ", puertas.size())
	if puertas.size() > 1:
		var d: Node = puertas[0]
		d.alternar()
		for i in 3: await process_frame
		_ok(_de(sj, d).any(func(p): return not p.junto), "la puerta que se abre se suelta enseguida")
		_mirar(sj, "puerta abriéndose")
		await _esperar(8.0)
		_mirar(sj, "puerta ya abierta")
		_ok(_de(sj, d).all(func(p): return p.junto), "la puerta quieta vuelve a la sombra junta")
		puertas[1].romper()
		await _esperar(0.2)
		_mirar(sj, "puerta cayendo")
		await _esperar(6.0)
		_mirar(sj, "puerta en el suelo")
	# Muebles
	var muebles := get_nodes_in_group("muebles").filter(func(d): return not _de(sj, d).is_empty())
	print("muebles con sombra junta: ", muebles.size())
	if muebles.size() > 2:
		var suyas := _de(sj, muebles[0])
		if muebles[0].has_meta("letra"):
			m.desmontar_mueble(muebles[0])
		else:
			muebles[0].queue_free()
		await _esperar(0.3)
		_ok(suyas.all(func(p): return not p.junto), "el mueble quitado se lleva su sombra (%d piezas)" % suyas.size())
		_mirar(sj, "mueble desmontado")
		muebles[1].global_position += Vector3(0.7, 0, 0.4)
		await process_frame
		_mirar(sj, "mueble movido, mismo momento")
		await _esperar(5.0)
		_mirar(sj, "mueble movido, rato después")
		var papa: Node = muebles[2].get_parent()
		papa.remove_child(muebles[2])
		await process_frame
		_mirar(sj, "mueble agarrado (sale del mundo)")
		papa.add_child(muebles[2])
		await _esperar(4.0)
		_mirar(sj, "mueble devuelto")
	# Barriles y sueltos
	for grupo in ["empujables", "sueltos_mueble"]:
		var cosas := get_nodes_in_group(grupo).filter(func(d): return d is RigidBody3D and not _de(sj, d).is_empty())
		print(grupo, " con sombra junta: ", cosas.size())
		if cosas.is_empty():
			continue
		cosas[0].freeze = false
		cosas[0].apply_central_impulse(Vector3(3, 2, 1) * cosas[0].mass)
		await _esperar(0.4)
		_mirar(sj, grupo + " empujado")
		await _esperar(6.0)
		_mirar(sj, grupo + " quieto otra vez")
	# Transparentar y esconder
	var p: RefCounted = sj.piezas.filter(func(x): return x.junto)[10]
	p.mi.transparency = 0.6
	sj.get_script().revisar(p.mi)
	_ok(not p.junto, "pieza transparente se suelta")
	p.mi.transparency = 0.0
	var q: RefCounted = sj.piezas.filter(func(x): return x.junto)[50]
	q.mi.visible = false
	_ok(not q.junto, "pieza escondida se suelta")
	q.mi.visible = true
	# Interruptor
	await _esperar(5.0)
	var antes := _mirar(sj, "antes de tocar el interruptor")  # (las escondidas o transparentes siguen sueltas)
	var aj = root.get_node("Ajustes")
	aj.ahorro["sombra_junta"] = false
	await _esperar(0.3)
	var r := _mirar(sj, "interruptor apagado")
	_ok(r[1] == 0, "apagado no queda ninguna junta")
	aj.ahorro["sombra_junta"] = true
	await _esperar(8.0)
	r = _mirar(sj, "interruptor prendido otra vez")
	_ok(r[2] <= antes[2] + 3, "vuelven las mismas (%d sueltas, antes %d)" % [r[2], antes[2]])
	print("FIN PRUEBA: ", fallos, " fallos")
	quit(1 if fallos else 0)
