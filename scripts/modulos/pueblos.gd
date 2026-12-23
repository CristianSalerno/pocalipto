extends Node3D
## MÓDULO PUEBLOS (23/12/2026): lo que hace que un sitio parezca habitado.
##   - GARAGES (scripts/3d/pueblos/garage.gd): al lado de las casas, cooperativas en fila y galpones de campo,
##     con portón que se abre, vehículo dentro y un armario donde el jugador guarda lo que quiera.
##   - VESTIDO de patios, veredas y plazas (scripts/3d/pueblos/vestir_barrio.gd).
##   - ESCENAS de carretera (scripts/3d/pueblos/escenas_ruta.gd).
## Todo sale de la semilla del mapa. Se guarda: portones, armarios y qué autos de garage ya aparecieron.

const Datos = preload("res://datos/pueblos.gd")
const Garage = preload("res://scripts/3d/pueblos/garage.gd")
const CERCA_AUTO := 120.0

var mundo: Node3D
var garages := {}  # clave -> nodo
var depositos := {}  # clave -> {tipo: cuántos}
var portones := {}  # clave -> 0 cerrado, 1 abierto, 2 arrancado (solo los que alguien tocó)
var autos_puestos := {}
var ocupados: Array[Rect2] = []  # todo lo puesto en patios y calles, en metros del mundo
var pedidos: Array = []  # vehículos y bicis que aparecen al acercarse: {clave, pos, giro, modelo, como} (bici: apoyo, tirada)
var _espera := 0.0
var _cerca: Array = []


## Un garage. pos: centro del portón en el mundo; giro: 0 = el portón mira al sur (+Z).
func poner_garage(clase: String, pos: Vector3, giro: float, opciones := {}) -> Node3D:
	var clave := "%d_%d" % [roundi(pos.x), roundi(pos.z)]
	if garages.has(clave):
		return garages[clave]
	var g := Node3D.new()
	g.set_script(Garage)
	g.position = pos
	g.rotation.y = giro
	g.configurar(self, clave, clase, hash("%d_garage_%s" % [mundo.semilla_mapa, clave]) & 0xffffff, opciones)
	add_child(g)
	garages[clave] = g
	return g


## Una fila de garages iguales con sus números (cooperativa). pos: portón del primero.
func poner_cooperativa(pos: Vector3, giro: float, cuantos: int, primero := 1) -> void:
	var dir := Basis(Vector3.UP, giro) * Vector3.RIGHT
	for i in cuantos:
		poner_garage("coop", pos + dir * (i * Datos.PASO_COOP), giro, {"numero": primero + i})


## ¿Hay algo de los pueblos (garage, trasto, auto, entrada de autos) en este rectángulo? x, z del mundo en metros.
func ocupado(rect: Rect2) -> bool:
	for o in ocupados:
		if o.intersects(rect):
			return true
	return false


func anotar_ocupado(rect: Rect2) -> void:
	ocupados.append(rect)


## como: "sano", "calle" (seis de cada diez andan), "roto"
func pedir_auto(pos: Vector3, giro: float, modelo: String, como := "calle") -> void:
	pedidos.append({"clave": "pueblo_auto_%d_%d" % [roundi(pos.x), roundi(pos.z)], "pos": pos, "giro": giro, "modelo": modelo, "como": como})


func pedir_bici(pos: Vector3, giro: float, apoyo: float, tirada: float) -> void:
	pedidos.append({"clave": "bici_%d_%d" % [roundi(pos.x), roundi(pos.z)], "pos": pos, "giro": giro, "apoyo": apoyo, "tirada": tirada})


func _poner_pedido(q: Dictionary) -> void:
	var clave: String = q["clave"]
	if autos_puestos.has(clave):
		return
	autos_puestos[clave] = true
	if mundo.has_node(clave):
		return
	var pos: Vector3 = mundo.mundo_grande._en_el_suelo(q["pos"]) if mundo.mundo_grande else q["pos"]
	if not q.has("modelo"):
		var b: Node3D = mundo.crear_bici(pos, q["giro"], clave)
		if q["tirada"] != 0.0:
			b.tirar_quieta(q["tirada"])
		elif q["apoyo"] != 0.0:
			b.apoyar(q["apoyo"])
		return
	var casilla := Vector2i(roundi(pos.x), roundi(pos.z))
	if q["como"] == "calle":
		mundo.crear_coche(pos, q["giro"], casilla, true, clave, q["modelo"])
		return
	var r := RandomNumberGenerator.new()
	r.seed = hash("%d_%s" % [mundo.semilla_mapa, clave])
	var v: Node3D = mundo._vehiculo_vacio(q["modelo"], r.randi() & 0xffff, pos, q["giro"], clave)
	mundo.add_child(v)
	if q["como"] == "sano":
		v.empezar_en_la_calle({"estado": "sano", "salud": r.randf_range(0.75, 1.0), "faltan": [], "energia": r.randf_range(0.15, 0.6), "roto": 0.05})
	else:
		var partes := Array(mundo.DatosVehiculos.partes_de(q["modelo"]))
		v.empezar_en_la_calle({"estado": "golpeado", "salud": r.randf_range(0.3, 0.6), "faltan": partes.slice(0, 1) if r.randf() < 0.6 else [], "energia": r.randf_range(0.0, 0.3), "roto": r.randf_range(0.4, 0.8)})
	v.reset_physics_interpolation()
	get_node("/root/Red").vehiculo_creado(v)


## Lo más cerca que está alguien (también los invitados: los vehículos los crea el anfitrión para todos).
func _lejos(p: Vector3) -> float:
	var d: float = mundo.jugador.global_position.distance_to(p)
	for q in get_node("/root/Red").remotos.values():
		if is_instance_valid(q):
			d = minf(d, q.global_position.distance_to(p))
	return d


func _process(delta: float) -> void:
	if mundo == null or mundo.get("jugador") == null:
		return
	var j: Vector3 = mundo.jugador.global_position
	_espera -= delta
	if _espera <= 0.0:
		_espera = 0.3
		_cerca.clear()
		for g in garages.values():
			var lejos: float = g.global_position.distance_to(j)
			if lejos < 45.0:
				_cerca.append(g)
			if not g.auto_puesto and not _es_invitado() and _lejos(g.global_position) < CERCA_AUTO:
				g.auto_puesto = true
				_encargar(g.poner_auto, g.global_position)
		if not _es_invitado():
			for i in range(pedidos.size() - 1, -1, -1):
				var q: Dictionary = pedidos[i]
				if _lejos(q["pos"]) < CERCA_AUTO:
					pedidos.remove_at(i)
					_encargar(_poner_pedido.bind(q), q["pos"])
	if _cerca.is_empty():
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var primera: bool = cam.global_position.distance_to(j) < 3.0
	for g in _cerca:
		g.mirar(j, cam.global_position, primera, delta)
		if mundo.coche_actual and is_instance_valid(mundo.coche_actual):
			g.porton.mirar_embestida(mundo.coche_actual)


func _encargar(que: Callable, pos: Vector3) -> void:
	if Reparto.activo():
		Reparto.encargar(que, Reparto.por_distancia(Reparto.NORMAL, pos, mundo.jugador))
	else:
		que.call()


func _es_invitado() -> bool:
	var red := get_node("/root/Red")
	return red.activa() and not red.es_anfitrion()


# ---------------------------------------------------------------- a cubierto (lluvia, frío, nieve)

func a_cubierto(p: Vector3) -> bool:
	for g in _cerca:
		if g.dentro(p):
			return true
	return false


func hay_cerca() -> bool:
	return not _cerca.is_empty()


func alto_cobijo(p: Vector3) -> float:
	for g in _cerca:
		if g.dentro(p):
			return g.d["cobija"]
	return 2.4


# ---------------------------------------------------------------- lo que cambia

func porton_cambiado(clave: String, estado: int) -> void:
	portones[clave] = estado
	get_node("/root/Red").pueblo_cambiado("porton", clave, "", estado)


func deposito_cambia(clave: String, tipo: String, cuanto: int, avisar := true) -> void:
	if not depositos.has(clave):
		depositos[clave] = {}
	var n: int = int(depositos[clave].get(tipo, 0)) + cuanto
	if n > 0:
		depositos[clave][tipo] = n
	else:
		depositos[clave].erase(tipo)
	if avisar:
		get_node("/root/Red").pueblo_cambiado("deposito", clave, tipo, cuanto)


## Lo que hizo otro jugador.
func recibir(que: String, clave: String, tipo: String, valor: int) -> void:
	if que == "porton":
		portones[clave] = valor
		_aplicar_porton(clave, valor, false)
	else:
		deposito_cambia(clave, tipo, valor, false)


func _aplicar_porton(clave: String, estado: int, de_golpe: bool) -> void:
	if not garages.has(clave):
		return
	var p: Node3D = garages[clave].porton
	if estado == 2:
		p.romper(not de_golpe)
	else:
		p.poner(estado == 1, de_golpe)


func guardar() -> Dictionary:
	return {"portones": portones.duplicate(), "depositos": depositos.duplicate(true), "autos": autos_puestos.keys()}


func cargar(d: Dictionary) -> void:
	portones = d.get("portones", {}).duplicate()
	depositos = d.get("depositos", {}).duplicate(true)
	for c in d.get("autos", []):
		autos_puestos[c] = true
	for c in portones:
		_aplicar_porton(c, int(portones[c]), true)
