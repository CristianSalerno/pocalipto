extends RefCounted
## Las tres gasolineras: "gasolinera" (la grande del norte), "gasolinera_media" y "gasolinera_chica".
## Monta el modelo assets/energia/gasolinera_*.glb en un lugar (lugar_3d.gd) y lee sus marcadores.
## Si el modelo no existe, lugar_3d.gd hace la de cajas y aquí solo se apuntan sitios por defecto.

const Piezas = preload("res://scripts/3d/energia/piezas_energia.gd")
const MODELOS := {"gasolinera": "gasolinera_grande", "gasolinera_media": "gasolinera_media", "gasolinera_chica": "gasolinera_chica"}
const PREFIJOS := ["surtidor", "objeto", "barril", "luz", "puerta"]

## Botín de cada una, por orden de sus marcadores objeto_N (los que sobren se repiten en los mismos sitios).
const BOTIN := {
	"gasolinera": [["l", 2], ["a", 2], ["n", 1], ["o", 1], ["x", 1], ["k", 1], ["w", 1], ["y", 1], ["d", 1], ["t", 2], ["h", 2], ["l", 1], ["z", 1], ["kvas", 1], ["galletas", 1], ["analgesico", 1]],
	"gasolinera_media": [["o", 1], ["l", 1], ["w", 1], ["a", 1], ["x", 1], ["t", 2], ["h", 2], ["kilka", 1], ["yoduro", 1]],
	"gasolinera_chica": [["o", 1], ["n", 1], ["a", 1], ["z", 1], ["h", 1], ["caramelos", 1]],
}


static func es(tipo: String) -> bool:
	return MODELOS.has(tipo)


## Devuelve true si ha puesto el modelo nuevo.
static func construir(lugar: Node3D) -> bool:
	var clave: String = MODELOS[lugar.tipo]
	if not Piezas.hay(clave):
		lugar.marcas_energia = _por_defecto(lugar.tipo)
		return false
	var modelo := Piezas.poner(lugar, clave)
	_calmar_hormigon(modelo)
	var marcas := {}
	var al_lugar := lugar.global_transform.affine_inverse()
	for prefijo in PREFIJOS:
		marcas[prefijo] = []
		for n in Piezas.marcas(modelo, prefijo + "_" if prefijo != "puerta" else prefijo):
			if not n is MeshInstance3D and not n is CollisionObject3D:
				marcas[prefijo].append(al_lugar * n.global_transform)
	lugar.marcas_energia = marcas
	var techo := modelo.find_child("techo_tienda*", true, false) as Node3D
	if techo:
		# En un nodo aparte: al estar dentro se funde solo el techo (lugar_3d.gd)
		lugar.techo_tienda = techo
		var c := Piezas.medidas(techo, lugar)
		lugar.interior = Rect2(c.position.x, c.position.z, c.size.x, c.size.z).grow(-0.3)
	# La marquesina de los surtidores también se esconde al ponerte debajo
	var marquesina := modelo.find_child("marquesina*", true, false) as Node3D
	if marquesina:
		lugar.marquesina = marquesina
		var m := Piezas.medidas(marquesina, lugar)
		lugar.bajo_marquesina = Rect2(m.position.x, m.position.z, m.size.x, m.size.z).grow(0.5)
	_choques(lugar, modelo, techo)
	return true


## Con el sol de frente el hormigón claro quedaba blanco como nieve.
static func _calmar_hormigon(modelo: Node3D) -> void:
	for mi in modelo.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if mat and mat.resource_name.begins_with("hormigon"):
				mat.albedo_color = Color(0.62, 0.6, 0.56)


## Choques con la forma de las paredes, los pilares y los muebles del modelo (lo tumbado —suelo,
## techos, letreros altos— no cuenta: se anda siempre a la altura del suelo).
static func _choques(lugar: Node3D, modelo: Node3D, techo: Node3D) -> void:
	var caras := PackedVector3Array()
	var al_lugar := lugar.global_transform.affine_inverse()
	for mi in modelo.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or (techo and (mi == techo or techo.is_ancestor_of(mi))):
			continue
		var t: Transform3D = al_lugar * mi.global_transform
		var tri: PackedVector3Array = mi.mesh.get_faces()
		for i in range(0, tri.size() - 2, 3):
			var a := t * tri[i]
			var b := t * tri[i + 1]
			var c := t * tri[i + 2]
			var normal := (b - a).cross(c - a)
			if normal.length() < 0.004 or absf(normal.normalized().y) > 0.7:
				continue
			var bajo := minf(a.y, minf(b.y, c.y))
			var alto := maxf(a.y, maxf(b.y, c.y))
			if bajo > 1.9 or alto < 0.3:
				continue
			caras.append_array([a, b, c])
	if caras.is_empty():
		return
	var forma := CollisionShape3D.new()
	var malla := ConcavePolygonShape3D.new()
	malla.backface_collision = true
	malla.set_faces(caras)
	forma.shape = malla
	lugar.cuerpo.add_child(forma)


## Sitios para la gasolinera de cajas de repuesto.
static func _por_defecto(tipo: String) -> Dictionary:
	var m := {"surtidor": [], "objeto": [], "barril": [], "luz": [], "puerta": []}
	var cuantos: int = {"gasolinera": 3, "gasolinera_media": 2, "gasolinera_chica": 1}[tipo]
	for i in cuantos:
		m["surtidor"].append(Transform3D(Basis.IDENTITY, Vector3((i - (cuantos - 1) / 2.0) * 5.0, 0, 6.0)))
	for p in [Vector3(-3, 0, -8.2), Vector3(3, 0, -6.6), Vector3(-3, 0, -5.1), Vector3(4, 0, -4.9), Vector3(-5.5, 0, -3.5), Vector3(9, 0, 6)]:
		m["objeto"].append(Transform3D(Basis.IDENTITY, p))
	for p in [Vector3(8.2, 0, -4.0), Vector3(8.9, 0, -4.5)]:
		m["barril"].append(Transform3D(Basis.IDENTITY, p))
	m["luz"].append(Transform3D(Basis.IDENTITY, Vector3(0, 3.0, -6.0)))
	return m


## Botín de partida nueva (y de partidas de antes de la energía).
static func poner_objetos(lugar: Node3D, solo_nuevo := false) -> void:
	var sitios: Array = lugar.marcas_energia.get("objeto", [])
	if sitios.is_empty():
		return
	var i := 0
	for b in BOTIN[lugar.tipo]:
		if solo_nuevo and lugar.tipo == "gasolinera" and not b[0] in "noxwyzq":
			continue
		var p: Vector3 = sitios[i % sitios.size()].origin
		p += Vector3(0.5, 0, 0.35) * float(i / sitios.size())
		p.y = 0.05
		lugar.mundo._crear_objeto(b[0], lugar.to_global(p), b[1])
		i += 1
