extends Node3D
## HABITACIÓN AMUEBLADA (módulo "muebles"): un nodo por cuarto. No cuesta nada hasta que te acercas:
##   a menos de CERCA   se decide qué lleva (decorador) y se funden los muebles quietos en una sola malla, en otro hilo
##   a menos de SUELTOS se ponen las cosas que se empujan
##   a más de LEJOS     se borra todo (lo registrado, lo roto y lo movido lo recuerda el módulo)

const CERCA := 38.0
const LEJOS := 62.0
const SUELTOS := 15.0
const SIN_SUELTOS := 24.0
const CAPA_SUELO := 32
const CAPA_BAJO_TECHO := 1 << 2  # capa de dibujo 3

var modulo: Node3D
var hab: Dictionary
var centro := Vector3.ZERO  # en el espacio del edificio
var fase := "nada"  # nada, pensando, montando, puesta
var trabajo: Trabajo
var contenido: Node3D
var cosas: Node3D  # lo suelto
var lampara: Node3D
var _pendientes := 0


## Lo que se hace en otro hilo: solo cuentas y mallas, ningún nodo.
class Trabajo:
	extends RefCounted
	var hab: Dictionary
	var puestos: Array[Dictionary] = []
	var malla: ArrayMesh
	var cajas: Array = []  # [Transform3D, tamaño]

	func hacer() -> void:
		if hab.has("puestos"):  # (patios de los pueblos: ya viene pensado, scripts/3d/pueblos/vestir_barrio.gd)
			puestos.assign(hab["puestos"])
		else:
			puestos = DecoradorMuebles.new().planear(hab)
		var f := ModelosMuebles.Fundidor.new()
		for p in puestos:
			if p["suelto"]:
				continue
			var id: String = p["id"]
			var t: Transform3D = p["t"]
			f.sumar(ModelosMuebles.cpu(id), t)
			if not MueblesNuevos.vive(id):  # sin nada que tocar: sus partes van también en la malla
				var partes: Dictionary = ModelosMuebles.dar(id).get("partes", {})
				for n in partes:
					f.sumar(ModelosMuebles.cpu(id, n), t * Transform3D(Basis(), partes[n][1]))
			if not p.get("colgado", false) and not p["chico"]:
				cajas.append_array(MueblesNuevos.cajas(id, t))
		malla = f.malla()


func configurar(p_modulo: Node3D, p_hab: Dictionary) -> void:
	modulo = p_modulo
	hab = p_hab
	var r: Rect2 = hab["rect"]
	centro = Vector3(r.get_center().x, hab.get("y", 0.0), r.get_center().y)
	name = "Muebles_" + String(hab.get("tipo", "x"))
	set_meta("piso", hab.get("piso", 0))


func _enter_tree() -> void:
	modulo.recordar(self)


func _exit_tree() -> void:
	modulo.olvidar(self)


## ¿Está este punto (mundo) dentro del cuarto? (así no se usa un mueble a través de la pared)
func dentro(p: Vector3) -> bool:
	var q := to_local(p)
	return (hab["rect"] as Rect2).grow(0.35).has_point(Vector2(q.x, q.z))


## La llama el módulo de vez en cuando con la distancia al jugador.
func mirar(d: float) -> void:
	d -= float(hab.get("mas_lejos", 0.0))  # (al aire libre se ve de más lejos que en un cuarto)
	if fase == "nada" and d < CERCA:
		fase = "pensando"
		trabajo = Trabajo.new()
		trabajo.hab = hab.duplicate()
		trabajo.hab.erase("edificio")
		trabajo.hab.erase("padre")  # (los nodos no se tocan desde otro hilo)
		modulo.en_otro_hilo(trabajo.hacer, _montar)
	elif fase == "puesta":
		if d > LEJOS:
			vaciar()
		elif d < SUELTOS and cosas == null:
			_poner_sueltos()
		elif d > SIN_SUELTOS and cosas != null:
			Reparto.borrar(cosas)
			cosas = null


## Todo ya, sin esperar (fotos y pruebas).
func ya() -> void:
	if fase == "nada":
		trabajo = Trabajo.new()
		trabajo.hab = hab
		trabajo.hacer()
		_montar()
		Reparto.terminar_todo()
	if cosas == null:
		_poner_sueltos()
		Reparto.terminar_todo()


func vaciar() -> void:
	if contenido:
		Reparto.borrar(contenido)
	if cosas:
		Reparto.borrar(cosas)
	contenido = null
	cosas = null
	lampara = null
	trabajo = null
	fase = "nada"


func _montar() -> void:
	if not is_inside_tree():
		return
	fase = "montando"
	contenido = Node3D.new()
	add_child(contenido)
	_encargar(_poner_fijo.bind(contenido))
	var grupo: Array = []
	for i in trabajo.puestos.size():
		var p := trabajo.puestos[i]
		if not p["suelto"] and MueblesNuevos.vive(p["id"]):
			grupo.append(p)
			if grupo.size() == 3:
				_encargar(_poner_vivos.bind(contenido, grupo))
				grupo = []
	_encargar(_poner_vivos.bind(contenido, grupo))
	_encargar(_listo)


func _listo() -> void:
	if fase != "montando":
		return
	fase = "puesta"
	await get_tree().physics_frame  # (los choques nuevos tardan un paso en contar)
	await get_tree().physics_frame
	var e = hab.get("edificio")
	if is_inside_tree() and fase == "puesta" and is_instance_valid(e):
		e.cuarto_amueblado(hab)


func _encargar(c: Callable) -> void:
	Reparto.encargar(c, Reparto.por_distancia(Reparto.NORMAL, to_global(centro), modulo.mundo.jugador))


func _poner_fijo(donde: Node3D) -> void:
	if not is_instance_valid(donde) or donde != contenido:
		return
	if trabajo.malla:
		var mi := MeshInstance3D.new()
		mi.mesh = trabajo.malla
		mi.visibility_range_end = 48.0 + float(hab.get("mas_lejos", 0.0))
		donde.add_child(mi)
	var cuerpo := StaticBody3D.new()
	cuerpo.collision_layer = 1
	cuerpo.collision_mask = 0
	cuerpo.set_meta("mueble", true)
	for c in trabajo.cajas:
		cuerpo.add_child(MueblesNuevos.forma(c[0], c[1]))
	donde.add_child(cuerpo)  # (al final: con el cuerpo ya puesto, la física se rehace con cada forma)
	# Suelo fino que solo tocan las cosas sueltas (el dibujo del suelo está un poco por encima del de verdad)
	var r: Rect2 = hab["rect"]
	var suelo := StaticBody3D.new()
	suelo.collision_layer = CAPA_SUELO
	suelo.collision_mask = 0
	suelo.add_child(MueblesNuevos.forma(Transform3D(Basis(), centro - Vector3(0, 0.1, 0)), Vector3(r.size.x + 0.3, 0.2, r.size.y + 0.3)))
	donde.add_child(suelo)


## Bajo techo, los muebles van en la capa 3: el sol y la luna no los cuentan en su sombra
## (no les llega la luz), y las lámparas y la linterna sí. Al aire, en la capa 1, como todo.
func poner_sombra() -> void:
	var e = hab.get("edificio")
	if not is_instance_valid(e):
		return
	var capa := 1 if e.al_aire(int(hab.get("piso", 0))) else CAPA_BAJO_TECHO
	for raiz in [contenido, cosas]:
		if is_instance_valid(raiz):
			for g in raiz.find_children("*", "GeometryInstance3D", true, false):
				if g.layers == 1 or g.layers == CAPA_BAJO_TECHO:
					g.layers = capa


func _poner_vivos(donde: Node3D, lista: Array) -> void:
	if not is_instance_valid(donde) or donde != contenido:
		return
	for p in lista:
		var v: Node3D = modulo.nuevo_vivo(p["id"], self)
		v.semilla = int(hab.get("semilla", 0)) + trabajo.puestos.find(p)
		v.abierto = p["abierto"]
		v.transform = p["t"]
		donde.add_child(v)
		if v.uso == "techo":
			lampara = v
		elif v.id == "piramide_latas" and v._tiendas():
			v._tiendas().pila_montada(v)
	poner_sombra()


func _poner_sueltos() -> void:
	cosas = Node3D.new()
	add_child(cosas)
	var grupo: Array = []
	var por_vez := 1 if Ajustes.con_ahorro("creacion_fina") else 4
	for i in trabajo.puestos.size():
		if trabajo.puestos[i]["suelto"]:
			grupo.append(i)
			if grupo.size() == por_vez:
				_encargar(_poner_grupo.bind(cosas, grupo))
				grupo = []
	_encargar(_poner_grupo.bind(cosas, grupo))


func _poner_grupo(donde: Node3D, lista: Array) -> void:
	if not is_instance_valid(donde) or donde != cosas:
		return
	for i in lista:
		var p := trabajo.puestos[i]
		modulo.nuevo_suelto(p["id"], donde, p["t"], self, int(hab.get("semilla", 0)) + i)
	poner_sombra()
