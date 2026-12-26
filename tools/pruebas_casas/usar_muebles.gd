extends SceneTree
## Todos los muebles del catálogo que se usan: E, E otra vez y R. Apunta texto, avisos y sonidos.
## -- salida.tsv [desde] [cuantos]   (los "MUDO" no dieron ni aviso ni sonido ni cambio)
class Enchufe extends Node3D:
	func con_corriente() -> bool: return true
	func pasar(_a = null, _b = null) -> void: pass

var m: Node3D


func _initialize() -> void:
	await process_frame
	var a = load("res://tools/pruebas_casas/ayuda.gd").new()
	await a.cargar(self)
	m = a.m
	var arg := OS.get_cmdline_user_args()
	var f := FileAccess.open(arg[0], FileAccess.READ_WRITE if FileAccess.file_exists(arg[0]) else FileAccess.WRITE)
	f.seek_end()
	var mod = m.modulo("muebles")
	var enchufe := Enchufe.new()
	m.add_child(enchufe)
	enchufe.add_to_group("enchufes")
	var ids := []
	for id in MueblesMedidas.M:
		if MueblesNuevos.vive(id):
			ids.append(id)
	ids.sort()
	var desde := int(arg[1]) if arg.size() > 1 else 0
	var hasta := mini(ids.size(), desde + (int(arg[2]) if arg.size() > 2 else 999))
	var sitio: Vector3 = m.jugador.global_position
	m.recoger("fosforos", 3)
	var t0 := Time.get_ticks_msec()
	var i := desde
	while i < hasta and Time.get_ticks_msec() - t0 < (maxi(int(OS.get_environment("TOPE_S")), 60) * 1000):
		var id: String = ids[i]
		i += 1
		mod.registrados.clear()  # (todos se ponen en el mismo sitio: comparten clave)
		for e in get_nodes_in_group("enemigos"):
			e.free()
		var c = mod.crear(id, m, Transform3D(Basis(), sitio + Vector3(0, 0, -1.2)))
		enchufe.global_position = sitio
		await process_frame
		var v = null
		for n in get_nodes_in_group("vivos_mueble"):
			if n.cuerpo == c or c.is_ancestor_of(n):
				v = n
		if v == null:
			f.store_line("%s\tSIN VIVO" % id)
		elif v.is_in_group("interactuables"):
			for vez in 3:
				if not is_instance_valid(v) or not v.is_in_group("interactuables"):
					break
				while is_instance_valid(v) and v._ocupado > v._ahora():
					await process_frame
				var txt: String = v.texto_accion()
				var r: Array = await _accion(func(): v.usar(m), v)
				f.store_line("%s\t%s\tE%d\t%s\t%s" % [id, v.uso, vez, txt, "\t".join(r)])
				if txt == "sleep":
					break
			if is_instance_valid(v) and v.has_method("pistas_accion"):
				for p in v.pistas_accion():
					if p.get("accion", "") == "reparar":
						var r: Array = await _accion(func(): v.usar_segundo(m), v)
						f.store_line("%s\t%s\tR\t%s\t%s" % [id, v.uso, p["texto"], "\t".join(r)])
		else:
			f.store_line("%s\t%s\t-\tno se usa" % [id, v.uso])
		mod.levantarse()
		if is_instance_valid(c):
			c.queue_free()
		m.jugador.global_position = sitio
		await a.cuadros(2)
	f.close()
	print("HECHOS %d..%d de %d" % [desde, i, ids.size()])
	quit()


func _sonidos() -> Dictionary:
	var s := {}
	for clase in ["AudioStreamPlayer3D", "AudioStreamPlayer"]:
		for p in root.find_children("*", clase, true, false):
			if p.playing and p.stream:
				s[str(p.get_instance_id()) + p.stream.resource_path.get_file()] = p.get_playback_position()
	return s


func _estado(v) -> String:
	return "%s %s %s" % [v.encendido, v.registrado, m.modulo("muebles").sentado_en == v] if is_instance_valid(v) else "ido"


func _accion(que: Callable, v) -> Array:
	for h in m.hud.avisos.get_children():
		h.free()
	var antes := _sonidos()
	var e0 := _estado(v)
	que.call()
	var nuevos := {}
	for k in 3:
		for q in 8:
			await process_frame
		var s := _sonidos()
		for x in s:
			if not antes.has(x) or s[x] < antes[x]:
				nuevos[x.lstrip("0123456789-")] = true
	await create_timer(0.45).timeout
	var avisos := []
	for h in m.hud.avisos.get_children():
		avisos.append(h.get_meta("texto", "?"))
	var extra := []
	for n in m.get_children():
		if n is CanvasLayer and n.has_method("cerrar") and n.get("nota") != null:
			extra.append("PAGINA:" + str(n.nota).left(60).replace("\n", " "))
			n.cerrar()
	var e1 := _estado(v)
	var mudo := avisos.is_empty() and nuevos.is_empty() and extra.is_empty()
	return ["MUDO" if mudo else "ok", "%s->%s" % [e0, e1] if e0 != e1 else "=", " | ".join(avisos).left(110), ",".join(nuevos.keys()).left(90), " ".join(extra)]
