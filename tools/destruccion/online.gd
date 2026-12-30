extends "res://tools/pruebas_online_casas/probar.gd"
## Edificios rotos entre dos jugadores (DT-07). Se lanza con:
##   GUION=res://tools/destruccion/online.gd tools/pruebas_online_casas/probar.sh entrar CARPETA
## El anfitrión rompe y derrumba antes de que entre el invitado; después rompen los dos. En cada paso se comparan
## TODOS los agujeros y derrumbes de las dos máquinas: tienen que ser idénticos.

var a
var d: Node3D
var casas := []  # [edificio, centro de la pared, hacia afuera]
var pasos := 0


func _guion() -> void:
	m.depuracion.inmortal = true
	a = load("res://tools/pruebas_casas/ayuda.gd").new()
	a.t = self
	a.m = m
	a.casas = m.modulo("casas")
	a.ventanas = m.modulo("hogar").ventanas
	var c := CapsuleShape3D.new()
	c.radius = 0.29
	c.height = 1.4
	a._forma.shape = c
	a._forma.collision_mask = 1 | 4 | 16
	while m.precalentando():
		await process_frame
	await q(1.0)
	d = m.modulo("destruccion")
	var Casa = load("res://tools/destruccion/casa.gd")
	for i in 3:
		var e: Node3D = Casa.elegir(a, i)
		var w: Array = Casa.pared(a, e)
		casas.append([e, e.global_transform * (w[0] as Vector3), (e.global_basis * (w[1] as Vector3)).normalized()])
		print("[%s] casa %d: %s (%s)" % [rol, e.indice, e.nombre, e.obra.piel["muro"]])
	var suelto := _suelto()
	if rol == "host":
		d.explotar(casas[0][1], "cohete")
		d.explotar(suelto[0], "cohete")
		var x := {"indice": casas[2][0].indice, "piso": 0, "semilla": 1234}
		d._red("derrumbe", x)
		d.derrumbar(x)
		dar("empezada")
	dar("listo_" + rol)
	await senal("listo_" + ("cliente" if rol == "host" else "host"), 60.0)
	ok(await hasta(func(): return not red.remotos.is_empty(), 15.0), "nos vemos")
	await compara("lo roto antes de entrar", 1)
	# El anfitrión dispara
	if rol == "host":
		d.explotar(casas[1][1] , "dinamita")
	await compara("dinamita del anfitrión", 1)
	# El invitado, con sus propias manos y armas
	acercar(1, 2.0)
	await q(1.5)
	if rol == "cliente":
		d.explotar(casas[1][1] + casas[1][2].cross(Vector3.UP) * 2.2, "mazazo")
	await compara("mazazo del invitado", 1)
	acercar(0, 12.0)
	await q(1.5)
	var vistas := []
	d.exploto.connect(func(p, c): vistas.append(c); print("[%s] %s estalla a %.1f m de la pared 0, a %.1f del jugador" % [rol, c, p.distance_to(casas[0][1]), p.distance_to(j.global_position)]))
	if rol == "cliente":
		var fin: Vector3 = casas[0][1] + casas[0][2].cross(Vector3.UP) * 1.5
		var arma = m.arsenal
		m.mochila.contenido[arma._nombre_objeto("lanzacohetes")] = 1
		arma.equipar("lanzacohetes", true)
		await q(0.8)
		var boca: Vector3 = arma.boca_tp()
		m.disparos.arma.balas = 1
		arma.explosivos.lanzar(boca, (fin - boca).normalized())
		red.contar_disparo("lanzacohetes", boca, PackedVector3Array([fin]))
	await hasta(func(): return "cohete" in vistas, 8.0)
	await q(1.0)
	ok(vistas.count("cohete") == 1, "el cohete del invitado estalla una sola vez (%s)" % [vistas])
	await compara("cohete del invitado", 1)
	await auto()
	# Un invitado no puede inventarse una carga: el anfitrión no le hace caso
	var antes := firma().size()
	if rol == "cliente":
		red.extra.destruccion._pasa.rpc("explosion", {"punto": casas[0][1], "clase": "carga", "semilla": 1, "factor": 1.0, "golpes": {casas[0][0].indice: []}, "sueltos": []})
		red.extra.destruccion._pasa.rpc("derrumbe", {"indice": casas[0][0].indice, "piso": 0, "semilla": 5})
	await q(1.5)
	if rol == "host":
		ok(firma().size() == antes and vistas.count("carga") == 0, "el anfitrión rechaza lo que un invitado no puede hacer")
	dar("fin_" + rol)
	await senal("fin_" + ("cliente" if rol == "host" else "host"), 20.0)
	await q(0.5)
	print("[%s] FIN" % rol)
	_fin = true


## El invitado maneja contra una pared: la rompe él, y al anfitrión le llega (sin romperla otra vez por su cuenta).
func auto() -> void:
	var c: Vector3 = casas[1][1] - casas[1][2].cross(Vector3.UP) * 0.5
	var n: Vector3 = casas[1][2]
	var p := c + n * 7.0
	p.y = a.suelo(p) + 0.3
	if rol == "host":
		var v: Node3D = m.crear_coche(p, 0.0, Vector2i.ZERO, true, "blanco", "sedan", {"estado": "sano", "salud": 1.0, "faltan": [], "energia": 0.5, "roto": 0.0})
		v.name = "auto_destruccion"
		v.global_transform = Transform3D(Basis.looking_at(-n, Vector3.UP), p)
		red.vehiculo_nuevo(v)
	var ve := func(): return m.vehiculo_llamado("auto_destruccion")
	if rol == "cliente":
		j.global_position = p + n.cross(Vector3.UP) * 2.5
	ok(await hasta(func(): return ve.call() != null, 12.0), "el auto existe en las dos")
	dar("auto_" + rol)
	await senal("auto_" + ("cliente" if rol == "host" else "host"), 20.0)
	var v: Node3D = ve.call()
	if v == null:
		return
	if rol == "cliente":
		m.subir_al_coche(v)
		await q(1.5)
		v.global_transform = Transform3D(Basis.looking_at(-n, Vector3.UP), p)
		var antes := firma().size()
		for i in 120:
			if firma().size() == antes:
				v.vel = -n * 13.0
			await physics_frame
		ok(firma().size() > antes, "el invitado rompe con el auto (%d)" % (firma().size() - antes))
		m.bajar_del_coche(true)
	else:
		await senal("mide_%d_cliente" % (pasos + 1), 25.0)
	await q(1.0)
	await compara("choque del invitado", 1)


func acercar(cual: int, lejos: float) -> void:
	var p: Vector3 = casas[cual][1] + casas[cual][2] * lejos + casas[cual][2].cross(Vector3.UP) * (0.0 if rol == "cliente" else 2.0)
	p.y = a.suelo(p) + 0.1
	j.global_position = p
	j.velocity = Vector3.ZERO


## Una pared que no es del módulo casas, igual en las dos máquinas.
func _suelto() -> Array:
	for n in m.find_children("*", "StaticBody3D", true, false):
		if n.get_parent().get_script() == null or not "garage" in str(n.get_parent().get_script().resource_path) or not d.suelta.vale(n):
			continue
		for c: Array in d.suelta.enteras(n):
			if c[1].y > 1.9 and maxf(c[1].x, c[1].z) > 2.0 and minf(c[1].x, c[1].z) < 0.7:
				return [c[0].origin]
	print("[%s] (sin garage: uso la casa 1)" % rol)
	return [casas[1][1]]


## Todos los agujeros y derrumbes, en un orden fijo.
func firma() -> Array:
	var l := []
	for i in d.rotas:
		for g in d.rotas[i].golpes:
			l.append("%s %s %s %.3f %s" % [i, g.get("tipo"), g["p"].snappedf(0.01), g["r"], g["s"]])
		if d.rotas[i].caido < 90:
			l.append("%s caido %s" % [i, d.rotas[i].caido])
		for b in d.rotas[i].barridos:
			l.append("%s barrido %s" % [i, b])
	for g in d.suelta.golpes:
		l.append("suelto %s %.3f %s" % [g["p"].snappedf(0.01), g["r"], g["s"]])
	for r in d.suelta.edificios:
		if r["caido"]:
			l.append("suelto caido %s" % r["id"])
	l.sort()
	return l


func compara(que: String, minimo: int) -> void:
	pasos += 1
	await q(3.0)
	var f := firma()
	var w := FileAccess.open(carpeta + "/firma_%d_%s" % [pasos, rol], FileAccess.WRITE)
	w.store_string("\n".join(f))
	w.close()
	dar("mide_%d_%s" % [pasos, rol])
	var ella := "cliente" if rol == "host" else "host"
	await senal("mide_%d_%s" % [pasos, ella], 30.0)
	var suya := FileAccess.get_file_as_string(carpeta + "/firma_%d_%s" % [pasos, ella])
	ok(suya == "\n".join(f) and f.size() >= minimo, "%s: igual en las dos (%d cosas)" % [que, f.size()])
	d.terminar_ya()
	dar("sigue_%d_%s" % [pasos, rol])
	await senal("sigue_%d_%s" % [pasos, ella], 30.0)
