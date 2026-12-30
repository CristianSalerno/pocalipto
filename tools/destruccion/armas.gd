extends SceneTree
## Prueba sin ventana de las armas que rompen paredes (DT-03):
##   godot --headless --path . -s res://tools/destruccion/armas.gd -- [casa 0..4]
## Dispara el lanzamisiles de verdad (gatillo, recarga), tira dinamita, granada y carga, y pega con la maza.

const Casa := preload("res://tools/destruccion/casa.gd")

var a
var fallos := 0
var d: Node3D
var explotaron := []


func _initialize() -> void:
	_todo()
	await create_timer(90.0, true, false, true).timeout
	print("FALLOS se acabó el tiempo")
	OS.kill(OS.get_process_id())


func dice(bien: bool, que: String) -> void:
	print(("  bien  " if bien else "  MAL   ") + que)
	if not bien:
		fallos += 1


func _pasos(n: int) -> void:
	for i in n:
		await physics_frame


func _espera_explosion(clase: String, tope: int) -> Variant:
	for i in tope:
		await physics_frame
		for x in explotaron:
			if x[1] == clase:
				return x[0]
	return null


func _todo() -> void:
	await process_frame
	a = load("res://tools/pruebas_casas/ayuda.gd").new()
	await a.cargar(self)
	var m: Node3D = a.m
	d = m.modulo("destruccion")
	d.exploto.connect(func(p, c): explotaron.append([p, c]))
	var u := OS.get_cmdline_user_args()
	var e := Casa.elegir(a, int(u[0]) if u.size() else 4)
	await a.montar(e)
	var w := Casa.pared(a, e)
	var c: Vector3 = e.global_transform * (w[0] as Vector3)
	var n: Vector3 = (e.global_basis * (w[1] as Vector3)).normalized()
	var ar: Node3D = m.arsenal
	var j: Node3D = m.jugador
	print("--- ", e.nombre, " ", e.obra.piel["muro"])
	for clave in ["lanzacohetes", "dinamita", "granada", "carga", "maza"]:
		dice(load("res://datos/armas.gd").ARMAS.has(clave) or load("res://datos/armas.gd").GOLPE.has(clave) or load("res://datos/armas.gd").TIRAR.has(clave), "datos de " + clave)
		m.mochila.contenido[ar._nombre_objeto(clave)] = 2
		dice(ar.tiene(clave), "se puede tener " + clave)
		ar.equipar(clave, true)
		await _pasos(2)
		dice(ar.en_mano == clave, "en la mano: " + clave)
	# 1) lanzamisiles
	ar.equipar("lanzacohetes", true)
	j.global_position = c + n * 9.0
	j.global_position.y = a.suelo(j.global_position)
	j.mirando = atan2(n.x, n.z)
	await _pasos(3)
	var arma = m.disparos.arma
	print("  balas ", arma.balas, " clave ", arma.clave)
	arma.balas = 1
	var boca: Vector3 = ar.boca_tp()
	print("  boca a ", boca - j.global_position)
	ar.explosivos.lanzar(boca, (c - boca).normalized())
	var p = await _espera_explosion("cohete", 120)
	dice(p != null and p.distance_to(c) < 1.2, "el cohete revienta en la pared (%s)" % (p.distance_to(c) if p != null else "nunca"))
	d.terminar_ya()
	dice(e.rotura != null and e.rotura.hoyos.size() > 0, "y la abre")
	# el gatillo de verdad
	await _pasos(60)
	explotaron.clear()
	arma.balas = 1
	var tiro = m.disparos.gatillo()
	print("  gatillo: ", tiro, " balas ", arma.balas)
	dice(arma.balas == 0, "el gatillo gasta el cohete")
	dice(await _espera_explosion("cohete", 240) != null, "el cohete del gatillo revienta")
	m.mochila.contenido["Rocket"] = 2
	m.disparos.recargar()
	await _pasos(240)
	dice(arma.balas == 1, "se recarga (balas %d)" % arma.balas)
	# 2) lo que se tira
	for clave in ["dinamita", "granada", "carga"]:
		explotaron.clear()
		var antes: int = e.rotura.hoyos.size() if e.rotura else 0
		var lado: Vector3 = n.cross(Vector3.UP) * {"dinamita": 0.0, "granada": 3.0, "carga": -3.0}[clave]
		j.global_position = c + n * 14.0
		j.global_position.y = a.suelo(j.global_position)
		var desde: Vector3 = c + lado + n * 3.0
		ar.explosivos.tirar(clave, desde, -n * 6.0 + Vector3.UP)
		p = await _espera_explosion(load("res://datos/armas.gd").TIRAR[clave]["clase"], 60 * 8)
		d.terminar_ya()
		dice(p != null, "%s revienta a %s m de la pared; hoyos %d -> %d" % [clave, snappedf(absf((p - c).dot(n)), 0.01) if p != null else -1.0, antes, e.rotura.hoyos.size()])
	# dos dinamitas juntas: una prende a la otra
	explotaron.clear()
	ar.explosivos.tirar("dinamita", c + n * 6.0 + Vector3.UP, Vector3.ZERO)
	await _pasos(60)
	ar.explosivos.tirar("dinamita", c + n * 7.0 + Vector3.UP, Vector3.ZERO)
	await _pasos(60 * 4 - 10)
	dice(explotaron.size() == 2, "la reacción en cadena (%d)" % explotaron.size())
	# 3) la maza, en otra pared o casa
	explotaron.clear()
	ar.equipar("maza", true)
	var otra := Casa.elegir(a, 1)
	await a.montar(otra)
	w = Casa.pared(a, otra)
	c = otra.global_transform * (w[0] as Vector3)
	n = (otra.global_basis * (w[1] as Vector3)).normalized()
	j.global_position = c + n * 1.0
	j.global_position.y = a.suelo(j.global_position)
	j.mirando = atan2(n.x, n.z)
	await _pasos(2)
	for i in 4:
		j.global_position = Vector3((c + n).x, a.suelo(c + n), (c + n).z)
		j.mirando = atan2(n.x, n.z)
		ar._pegar()
		await _pasos(4)
	d.terminar_ya()
	dice(explotaron.size() >= 1, "la maza pega en la pared (%d)" % explotaron.size())
	dice(otra.rotura != null and otra.rotura.hoyos.size() > 0, "y abre un hueco")
	print("FALLOS ", fallos)
	OS.kill(OS.get_process_id())
