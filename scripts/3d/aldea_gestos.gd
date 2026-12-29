extends RefCounted
## Lo que lleva encima la gente de una ALDEA (AL-02) y cómo se para: el arma cruzada a dos manos, el megáfono en alto,
## los brazos cruzados, el cigarro en la boca. Lo dice el campo "lleva" de cada persona en datos/aldeas.gd:
##   "arma": clave de assets/armas (a dos manos)          "objeto": un .glb de assets/aldeas/objetos, igual que un arma
##   "mira": true (mira telescópica)                      "cargador": color del cargador
##   "espalda": .glb en coordenadas del cuerpo            "boca": .glb que sale de los labios
##   "palma": dónde va la mano derecha (si la panza estorba)      "labios": de dónde sale lo de la boca
##   "pose": "arma" (la normal con arma), "megafono", "cruzados", "libre" (algo en una mano) o "bombo"
##   Con "libre" y "bombo": "palma" dónde va la mano derecha, "giro" cómo se gira lo que lleva, "izq" dónde va la mano
##   izquierda (si falta, ese brazo queda suelto), "mueve" cuánto sube y baja al ritmo
## Se usa en scripts/3d/aldeano_3d.gd y en tools/aldeas/fotos.gd.

const RUTA := "res://assets/aldeas/objetos/%s.glb"
const PALMA := Vector3(0.19, 1.10, -0.27)  # la mano derecha con el arma cruzada ("palma" en "lleva" la cambia)
const GIRO := Vector3(-0.42, 0.95, 0.0)  # el caño: abajo y a su izquierda

static var _escenas := {}
static var _materiales := {}


## Al cargar la partida: así nadie da un tirón al aparecer.
static func precargar(gente: Array) -> void:
	var modelo_arma: GDScript = load("res://scripts/3d/armas/modelo_arma.gd")
	for p in gente:
		var l: Dictionary = p.get("lleva", {})
		for c in ["objeto", "espalda", "boca"]:
			if l.has(c):
				_escena(l[c])
		if l.get("mira", false):
			_escena("mira")
		if l.has("arma"):
			modelo_arma.crear(l["arma"], 1, true, true).free()
		if l.has("cargador"):
			_material(l["cargador"])


static func _escena(clave: String) -> PackedScene:
	if not _escenas.has(clave):
		var e: PackedScene = load(RUTA % clave)
		var n := e.instantiate()   # los colores van pintados en los vértices: hay que decírselo a cada material
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			for s in m.mesh.get_surface_count():
				var mat := m.mesh.surface_get_material(s) as BaseMaterial3D
				if mat and m.mesh.surface_get_format(s) & Mesh.ARRAY_FORMAT_COLOR and mat.albedo_color.is_equal_approx(Color.WHITE):
					mat.vertex_color_use_as_albedo = true
		n.free()
		_escenas[clave] = e
	return _escenas[clave]


## Uno de los .glb de assets/aldeas/objetos, listo para colgar.
static func objeto(clave: String) -> Node3D:
	return _escena(clave).instantiate()


static func _material(color: Color) -> StandardMaterial3D:
	if not _materiales.has(color):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.5
		_materiales[color] = m
	return _materiales[color]


static func equipar(modelo: Node3D, rig: Dictionary, persona: Dictionary) -> Dictionary:
	var datos: Dictionary = persona.get("lleva", {})
	var lleva := {"pose": datos.get("pose", ""), "palma": datos.get("palma", PALMA), "cosas": [],
		"giro": datos.get("giro", Vector3.ZERO), "izq": datos.get("izq"), "mueve": datos.get("mueve", 0.0)}
	if rig.is_empty() or datos.is_empty():
		return lleva
	if not rig.has("mano_izq"):
		var mano: Node3D = Node3D.new()
		rig["codo_izq"].add_child(mano)
		mano.position = rig["mano_der"].position * Vector3(-1, 1, 1)
		rig["mano_izq"] = mano
	var arma: Node3D
	if datos.has("arma"):
		arma = load("res://scripts/3d/armas/modelo_arma.gd").crear(datos["arma"], 1, true, true)
	elif datos.has("objeto"):
		arma = _escena(datos["objeto"]).instantiate()
	if arma:
		modelo.add_child(arma)
		lleva["arma"] = arma
		lleva["cosas"].append(arma)
		var marca := arma.find_child("mano_izq", true, false) as Node3D
		lleva["apoyo"] = _dentro(arma, marca) if marca else Vector3(0, 0, -0.3)
		if datos.get("mira", false):
			var mira: Node3D = _escena("mira").instantiate()
			arma.add_child(mira)
			mira.position = Vector3(0, 0.068, -0.12)
		if datos.has("cargador"):
			var c := arma.find_child("cargador", true, false) as MeshInstance3D
			if c:
				for s in c.mesh.get_surface_count():
					c.set_surface_override_material(s, _material(datos["cargador"]))
	if datos.has("espalda"):
		var e: Node3D = _escena(datos["espalda"]).instantiate()
		modelo.add_child(e)
		lleva["cosas"].append(e)
	if datos.has("boca"):
		var b: Node3D = _escena(datos["boca"]).instantiate()
		var cabeza: Node3D = rig["cabeza"]
		cabeza.add_child(b)
		b.position = _en_cabeza(modelo, cabeza, datos.get("labios", Vector3(0.022, 1.553, -0.178)))
		b.rotation = Vector3(-0.12, -0.45, 0)
		lleva["cosas"].append(b)
	return lleva


## Un punto del cuerpo en reposo, visto desde la cabeza (en reposo nada está girado: basta con restar).
static func _en_cabeza(modelo: Node3D, cabeza: Node3D, punto: Vector3) -> Vector3:
	var n := cabeza
	while n and n != modelo:
		punto -= n.position
		n = n.get_parent() as Node3D
	return punto


static func _dentro(raiz: Node3D, n: Node3D) -> Vector3:
	var t := Transform3D.IDENTITY
	while n and n != raiz:
		t = n.transform * t
		n = n.get_parent() as Node3D
	return t.origin


static func mostrar(lleva: Dictionary, si: bool) -> void:
	for c in lleva.get("cosas", []):
		if is_instance_valid(c):
			c.visible = si


## Antes de animar: los brazos vuelven a su sitio (la animación de siempre solo cambia un eje).
static func antes(rig: Dictionary, lleva: Dictionary) -> void:
	if not lleva.has("arma"):
		return
	for l in ["izq", "der"]:
		if l == "izq" and lleva["pose"] in ["libre", "bombo"] and lleva["izq"] == null:
			continue
		rig["hombro_" + l].rotation = Vector3.ZERO
		rig["codo_" + l].rotation = Vector3.ZERO


## Después de animar. t: segundos (para que no estén congelados). golpe: 0 a 1, lo que va del culatazo.
## saluda: el brazo derecho estaba haciendo un gesto; lo hace el izquierdo, que el otro tiene el arma.
static func posar(modelo: Node3D, rig: Dictionary, lleva: Dictionary, t: float, golpe := 0.0, saluda := false) -> void:
	if rig.is_empty() or not lleva.has("arma"):
		return
	var arma: Node3D = lleva["arma"]
	var vaiven := Vector3(0, sin(t * 1.6) * 0.006, 0)
	if saluda:
		rig["hombro_izq"].rotation = rig["hombro_der"].rotation * Vector3(1, -1, -1)
		rig["codo_izq"].rotation = rig["codo_der"].rotation * Vector3(1, -1, -1)
	if lleva["pose"] == "megafono":
		var palma := Vector3(0.36, 1.47, -0.2) + vaiven + Vector3(0, 0.1, -0.35) * golpe
		arma.transform = Transform3D(Basis.from_euler(Vector3(0.55, -0.5 + sin(t * 0.7) * 0.12, 0)), palma)
		_alcanzar(modelo, rig, "der", palma)
		if not saluda:
			_alcanzar(modelo, rig, "izq", Vector3(-0.36, 1.66 + sin(t * 2.3) * 0.015, -0.2))
		return
	if lleva["pose"] in ["libre", "bombo"]:
		var ritmo := absf(sin(t * 3.4))
		var toma: Vector3 = lleva["palma"] + vaiven + Vector3(0, 0.12, -0.2) * golpe
		var gira: Vector3 = lleva["giro"]
		if lleva["pose"] == "bombo":   # se abre y vuelve de golpe al parche
			toma += Vector3(0.13, 0.05, 0.02) * ritmo
			gira.y -= 0.5 * ritmo
		else:
			toma.y += float(lleva["mueve"]) * ritmo
		arma.transform = Transform3D(Basis.from_euler(gira), toma)
		_alcanzar(modelo, rig, "der", toma)
		if not saluda and lleva["izq"] != null:
			_alcanzar(modelo, rig, "izq", (lleva["izq"] as Vector3) + vaiven * 2.0)
		return
	var base := Basis.from_euler(GIRO + Vector3(0.5, -0.55, 0) * golpe)
	var palma: Vector3 = lleva["palma"] + vaiven + Vector3(-0.05, 0.18, -0.22) * golpe
	arma.transform = Transform3D(base, palma)
	_alcanzar(modelo, rig, "der", palma)
	if not saluda:
		_alcanzar(modelo, rig, "izq", palma + base * (lleva["apoyo"] as Vector3))


## Dobla hombro y codo para que la mano llegue a un punto del cuerpo.
static func _alcanzar(modelo: Node3D, rig: Dictionary, lado: String, punto: Vector3) -> void:
	var hombro: Node3D = rig["hombro_" + lado]
	var codo: Node3D = rig["codo_" + lado]
	var mano: Node3D = rig["mano_" + lado]
	var padre := hombro.get_parent() as Node3D
	var meta: Vector3 = padre.global_transform.affine_inverse() * (modelo.global_transform * punto) - hombro.position
	var a := codo.position.length()
	var b := mano.position.length()
	var largo := clampf(meta.length(), 0.12, a + b - 0.005)
	var dobla := PI - acos(clampf((a * a + b * b - largo * largo) / (2.0 * a * b), -1.0, 1.0))
	codo.rotation = Vector3(dobla, 0, 0)
	var va := (codo.position + Basis(Vector3.RIGHT, dobla) * mano.position).normalized()
	var previo := Basis.from_euler(Vector3(0.2, 0, 0))
	hombro.basis = Basis(Quaternion((previo * va).normalized(), meta.normalized())) * previo
