extends SceneTree
## Plano en letras de lo que se pisa andando en un edificio: '.' se llega, '#' choca, 'o' libre pero sin acceso.
## Uso (sin ventana): -- indice:piso [indice:piso ...]
var a


func _initialize() -> void:
	await process_frame
	a = load("res://tools/pruebas_casas/ayuda.gd").new()
	await a.cargar(self)
	a.empujando = true
	for t in OS.get_cmdline_user_args():
		var e: Node3D = a.casas.edificios[int(t.split(":")[0])]
		var piso := int(t.split(":")[1])
		await a.montar(e)
		for q in e.puertas:
			if not q.abierta and not q.rota:
				q.romper(false)
		var per = a.m.modulo("tiendas")._persiana_de(e)
		if per:
			a.m.modulo("tiendas")._poner_persiana(per, 1.0)
			a.m.modulo("tiendas")._trabar(per, false, e)
		await a.cuadros(30)
		var fuera := []
		for i in e.puertas.size():
			if e.obra.puertas[i]["fuera"] and e.obra.puertas[i]["piso"] == 0:
				for s in [1.6, -1.6]:
					var p: Vector3 = e.puertas[i].global_position + e.puertas[i].global_basis.z.normalized() * s
					if not e.dentro(p):
						fuera.append(p)
		var caidas := []
		var visto: Dictionary = a.inundar(e, fuera, caidas)
		print("== ", t, " ", e.nombre, " ", e.obra.ancho, "x", e.obra.fondo)
		for i in e.puertas.size():
			if e.obra.puertas[i]["piso"] == piso:
				print("puerta ", i, " ", e.obra.puertas[i]["pos"], " fuera=", e.obra.puertas[i]["fuera"], " rota=", e.puertas[i].rota)
		for h in e.cuartos:
			if h["piso"] == piso:
				print("cuarto ", h["tipo"], " ", h["rect"])
		for c in caidas.slice(0, 6):
			print("caida ", e.a_local(c[0]), " -> ", e.a_local(c[1]))
		var quienes := {}
		var z := -1.0
		while z < e.obra.fondo + 1.0:
			var f := ""
			var x := -1.0
			while x < e.obra.ancho + 1.0:
				var p: Vector3 = e.global_transform * Vector3(x, piso * 3.0, z)
				var c: Array = a.choca(p)
				if not c.is_empty():
					var n: String = a.quien(p)
					for k in n.split(","):
						if not quienes.has(k):
							quienes[k] = Vector2(x, z)
					f += "#"
				else:
					f += "." if a.cerca(visto, p, 0.16) else "o"
				x += 0.2
			print("%5.1f %s" % [z, f])
			z += 0.2
		print("chocan ", quienes)
	OS.kill(OS.get_process_id())
