extends Node3D
## KOLJÓS "UBRE BRILLANTE": granja colectiva con establo, tres corrales, potrero, gallinero y animales de verdad.
## Coordenadas propias: +Z es la entrada. Los animales se crean al acercarte y recuerdan quién murió.

const PIEZAS := "res://assets/animales/objetos/"
const CORRALES := {  # x, z, ancho, fondo, lado de la tranquera, qué tramo
	"vacas": [Rect2(-21, -17, 15, 15), 2], "ovejas": [Rect2(-6, -17, 15, 15), 2],
	"cerdos": [Rect2(9, -17, 12, 12), 1], "caballos": [Rect2(-21, 3, 15, 15), 3]}
const GENTE := [  # especie, pelaje, corral, cuántos
	["vaca", 0, "vacas", 2], ["vaca", 1, "vacas", 1], ["oveja", 0, "ovejas", 4], ["cabra", 0, "ovejas", 2],
	["cerdo", 0, "cerdos", 3], ["caballo", 0, "caballos", 1], ["caballo", 1, "caballos", 1], ["gallina", 0, "gallinas", 4], ["gallina", 1, "gallinas", 2]]
const GALLINAS := Rect2(-4, 1, 23, 16)
const TARDAN := 3  # días hasta que el Estado manda otro animal

static var _mat_agua: StandardMaterial3D

var mundo: Node3D
var modulo: Node3D
var animales: Array = []
var muertos := {}  # clave: día en que murió
var ordenos := {}
var huevos := [true, true, true]
var _nidos: Array = []
var _dentro := false
var _saludado := false
var _on := true


func construir() -> void:
	for n in CORRALES:
		_vallar(n)
	_pieza("establo", -13.5, -14.2, 0.0)
	_pieza("comedero", -9.5, -5.5, PI / 2)
	_pieza("comedero", 1.5, -14.5, 0.0)
	_pieza("comedero", -13.0, 15.8, 0.0)
	_banera(-19.4, -7.5, PI / 2)
	_banera(7.0, -9.0, PI / 2)
	_banera(15.0, -15.6, 0.0)
	_banera(-19.2, 8.0, PI / 2)
	var g := _pieza("gallinero", 11.0, 6.0, 0.0)
	for i in 3:
		var marca: Node3D = g.find_child("nido%d*" % i, true, false)
		var nido := Nido.new()
		nido.koljos = self
		nido.numero = i
		(marca if marca else g).add_child(nido)
		nido.montar()
		_nidos.append(nido)
	for f in [[-7.2, 0.6, 0.3], [-8.5, 0.2, 1.4], [16.8, -2.6, 0.1], [18.2, -2.2, 0.9], [17.4, -3.4, 2.0], [-10.4, -15.4, 0.7]]:
		_pieza("fardo", f[0], f[1], f[2])
	_pieza("cartel_koljos", 0.6, 19.0, 0.0)


func _y(x: float, z: float) -> float:
	return MundoVivo.altura(global_position + Vector3(x, 0, z))


func _pieza(nombre: String, x: float, z: float, giro: float) -> Node3D:
	var n: Node3D = load(PIEZAS + nombre + ".glb").instantiate()
	add_child(n)
	n.position = Vector3(x, _y(x, z), z)
	n.rotation.y = giro
	for m in n.find_children("*", "GeometryInstance3D", true, false):
		m.visibility_range_end = 190.0
	return n


func _banera(x: float, z: float, giro: float) -> void:
	var b := _pieza("banera", x, z, giro)
	if _mat_agua == null:
		_mat_agua = StandardMaterial3D.new()
		_mat_agua.albedo_color = Color(0.1, 0.13, 0.1, 0.88)
		_mat_agua.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_agua.roughness = 0.06
		_mat_agua.metallic_specular = 0.7
	var m := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(1.3, 0.5)
	p.material = _mat_agua
	m.mesh = p
	m.position = Vector3(0, 0.45, 0)
	m.visibility_range_end = 60.0
	b.add_child(m)


## Los tramos de un corral van en un solo MultiMesh (uno por corral) y cada lado es un solo choque.
func _vallar(nombre: String) -> void:
	var r: Rect2 = CORRALES[nombre][0]
	var hueco: int = CORRALES[nombre][1]
	var modelo: Node3D = load(PIEZAS + "cerca.glb").instantiate()
	var malla: MeshInstance3D = modelo.find_children("*", "MeshInstance3D", true, false)[0]
	var sitios: Array[Transform3D] = []
	var cuerpo := StaticBody3D.new()
	add_child(cuerpo)
	var nx := int(r.size.x / 3.0)
	var nz := int(r.size.y / 3.0)
	# el lado de delante (+Z) lleva la tranquera; el que comparten vacas y ovejas se pone una vez
	for i in nx:
		var x := r.position.x + 1.5 + i * 3.0
		_tramo(sitios, cuerpo, Vector3(x, 0, r.position.y), 0.0)
		if nombre == "caballos":
			continue
		if i == hueco:
			_tranquera(Vector3(x - 1.5, 0, r.end.y))
		else:
			_tramo(sitios, cuerpo, Vector3(x, 0, r.end.y), 0.0)
	if nombre == "caballos":
		for i in nx:
			_tramo(sitios, cuerpo, Vector3(r.position.x + 1.5 + i * 3.0, 0, r.end.y), 0.0)
	for i in nz:
		var z := r.position.y + 1.5 + i * 3.0
		if nombre in ["vacas", "caballos"]:
			_tramo(sitios, cuerpo, Vector3(r.position.x, 0, z), PI / 2)
		elif nombre == "ovejas":
			_tramo(sitios, cuerpo, Vector3(r.position.x, 0, z), PI / 2)
		if nombre == "caballos" and i == hueco:
			_tranquera(Vector3(r.end.x, 0, z + 1.5), PI / 2)
		elif nombre in ["ovejas", "cerdos", "caballos"]:
			_tramo(sitios, cuerpo, Vector3(r.end.x, 0, z), PI / 2)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malla.mesh
	mm.instance_count = sitios.size()
	for i in sitios.size():
		mm.set_instance_transform(i, sitios[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = malla.material_override
	mi.visibility_range_end = 190.0
	add_child(mi)
	modelo.free()


func _tramo(sitios: Array[Transform3D], cuerpo: StaticBody3D, p: Vector3, giro: float) -> void:
	p.y = _y(p.x, p.z)
	# cada tramo un poco vencido, como si nadie lo arreglara desde 1986
	var h := hash(Vector2(p.x, p.z))
	var b := Basis(Vector3.UP, giro) * Basis(Vector3.RIGHT, (h % 100 - 50) * 0.0011)
	sitios.append(Transform3D(b, p))
	var f := CollisionShape3D.new()
	var c := BoxShape3D.new()
	c.size = Vector3(3.0, 1.3, 0.14)
	f.shape = c
	f.position = p + Vector3(0, 0.65, 0)
	f.rotation.y = giro
	cuerpo.add_child(f)


func _tranquera(p: Vector3, giro := 0.0) -> void:
	var t := Tranquera.new()
	add_child(t)
	p.y = _y(p.x, p.z)
	t.position = p
	t.rotation.y = giro
	t.mundo = mundo
	t.montar(load(PIEZAS + "porton.glb").instantiate())


# ---------------------------------------------------------------- los animales

func revisar(j: Vector3) -> void:
	var d := Vector2(j.x - global_position.x, j.z - global_position.z).length()
	if not _dentro and d < 115.0:
		_dentro = true
		_poblar()
	elif _dentro and d > 170.0:
		_dentro = false
		_vaciar()
	if Red.activa():   # el rótulo, solo si quien llega eres tú
		d = global_position.distance_to(mundo.jugador.global_position)
	if d < 26.0 and not _saludado and mundo.coche_actual == null:
		_saludado = true
		mundo.hud.rotulo("KOLKHOZ \"BRIGHT UDDER\"", "Production is up 300%. Nobody has told the cows.", 5.0)


func _rect(corral: String) -> Rect2:
	var r: Rect2 = GALLINAS if corral == "gallinas" else CORRALES[corral][0].grow(-0.9)
	r.position += Vector2(global_position.x, global_position.z)
	return r


func _poblar() -> void:
	var manadas := {}
	for g in GENTE:
		for i in g[3]:
			var clave := "%s%d_%d" % [g[0], g[1], i]
			if muertos.has(clave):
				continue
			if not manadas.has(g[2]):
				manadas[g[2]] = []
			# Buscarle sitio a cada animal también va por la cola: todos de golpe eran unos 20 ms
			modulo._encargar(_buscar_y_nacer.bind(clave, g[0], g[1], g[2], manadas[g[2]]), global_position)


func _buscar_y_nacer(clave: String, especie: String, pelaje: int, corral: String, manada: Array) -> void:
	if not _dentro or not _on:
		return
	var p := _libre(corral)
	if p != Vector3.INF:
		_nacer(clave, especie, pelaje, corral, p, manada)


func _libre(corral: String) -> Vector3:
	var r := _rect(corral)
	for i in 30:
		var p := Vector3(randf_range(r.position.x, r.end.x), 0, randf_range(r.position.y, r.end.y))
		p.y = MundoVivo.altura(p)
		if mundo._hay_sitio(p) and mundo._hay_sitio(p + Vector3(0.7, 0, 0.5)) and mundo._hay_sitio(p - Vector3(0.7, 0, 0.5)):
			return p
	return Vector3.INF


func _nacer(clave: String, especie: String, pelaje: int, corral: String, p: Vector3, manada: Array) -> void:
	if not _dentro or not _on:
		return
	var a: Node3D = modulo.crear(especie, p, randf() * TAU, pelaje, false, hash(clave) % 1000)
	a.clave = clave
	a.corral = _rect(corral)
	a.ordenada = int(ordenos.get(clave, -1))
	a.manada = manada
	manada.append(a)
	animales.append(a)
	a.ha_muerto.connect(func(_q: Node3D) -> void: muertos[clave] = mundo.reloj.dia)


func _apuntar_ordenos() -> void:
	for a in animales:
		if is_instance_valid(a) and a.ordenada >= 0:
			ordenos[a.clave] = a.ordenada


func _vaciar() -> void:
	_apuntar_ordenos()
	for a in animales:
		if is_instance_valid(a):
			Reparto.borrar(a)
	animales.clear()


func encender(on: bool) -> void:
	_on = on
	if not on:
		_vaciar()
		_dentro = false


func al_nuevo_dia(n: int) -> void:
	for c in muertos.keys():
		if n - int(muertos[c]) >= TARDAN:
			muertos.erase(c)
	var gallinas := 6
	for c in muertos:
		if String(c).begins_with("gallina"):
			gallinas -= 1
	for i in 3:
		if gallinas > i * 2:
			huevos[i] = true
	for nido in _nidos:
		nido.refrescar()


func guardar() -> Dictionary:
	_apuntar_ordenos()
	return {"muertos": muertos, "ordenos": ordenos, "huevos": huevos, "saludado": _saludado}


func cargar(d: Dictionary) -> void:
	muertos = d.get("muertos", {})
	ordenos = d.get("ordenos", {})
	huevos = d.get("huevos", huevos)
	_saludado = d.get("saludado", false)
	for nido in _nidos:
		nido.refrescar()
	if _dentro:
		_vaciar()
		_dentro = false


class Nido extends Node3D:
	var koljos: Node3D
	var numero := 0
	var _huevos: Array[Node3D] = []

	func montar() -> void:
		add_to_group("interactuables")
		for p in [Vector3(-0.035, 0, 0.02), Vector3(0.04, 0, -0.01)]:
			var h: Node3D = load(PIEZAS + "huevo.glb").instantiate()
			add_child(h)
			h.position = p
			h.rotation = Vector3(1.4, p.x * 40.0, 0)
			_huevos.append(h)
		refrescar()

	func refrescar() -> void:
		for h in _huevos:
			h.visible = koljos.huevos[numero]

	func texto_accion() -> String:
		return "Collect the eggs" if koljos.huevos[numero] else ""

	func usar(_m: Node) -> void:
		if not koljos.huevos[numero]:
			return
		if Red.es_cliente():   # los reparte el anfitrión
			Red.extra.animales.pedir_huevos(numero)
			return
		var m: Node3D = koljos.mundo
		m.jugador.gesto_abajo = false
		m.jugador.gesto_mano = 0.8
		var n: int = m.recoger("huevo", 2)
		if n == 0:
			return
		koljos.huevos[numero] = false
		refrescar()
		if n < 2:
			m.soltar_en_suelo("huevo", 1)
		m.mostrar_mensaje("+%d Egg. The hen will file a complaint." % n, 2.2, "botin")
		for a in koljos.animales:
			if is_instance_valid(a) and a.especie == "gallina" and a.esta_vivo() and a.global_position.distance_to(global_position) < 6.0:
				a.asustar(global_position, false)
				break


class Tranquera extends Node3D:
	var mundo: Node3D
	var abierta := false
	var _hoja: Node3D
	var _forma: CollisionShape3D

	func montar(hoja: Node3D) -> void:
		_hoja = hoja
		add_child(hoja)
		for c in hoja.find_children("*", "StaticBody3D", true, false):
			c.free()
		var cuerpo := StaticBody3D.new()
		add_to_group("tranqueras")
		_forma = CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(2.9, 1.2, 0.1)
		_forma.shape = b
		_forma.position = Vector3(1.5, 0.65, 0)
		cuerpo.add_child(_forma)
		hoja.add_child(cuerpo)
		add_to_group("interactuables")

	func distancia_a(p: Vector3) -> float:
		var c := to_global(Vector3(1.5, 0, 0))
		return maxf(0.0, Vector2(p.x - c.x, p.z - c.z).length() - 0.8)

	func texto_accion() -> String:
		return "Close the gate" if abierta else "Open the gate"

	func usar(_m: Node) -> void:
		mundo.jugador.gesto_abajo = false
		mundo.jugador.gesto_mano = 0.6
		mover(not abierta, mundo.jugador.global_position)
		Red.extra.animales.tranquera(self, mundo.jugador.global_position)
		if abierta and randf() < 0.3:
			mundo.mostrar_mensaje("The animals look at the open gate. They were told it's a trap.", 3.0)

	func mover(abrir: bool, desde: Vector3) -> void:
		abierta = abrir
		SonidoVivo.paso(global_position, 0.7, 0.55)
		var local := to_local(desde)
		var t := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		t.tween_property(_hoja, "rotation:y", (1.65 if local.z > 0.0 else -1.65) if abierta else 0.0, 0.9)
