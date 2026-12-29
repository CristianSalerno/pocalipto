extends RefCounted
## Lo que lleva encima la gente de una ALDEA (AL-02) y cómo se para: el arma cruzada a dos manos, el megáfono en alto,
## los brazos cruzados, el cigarro en la boca. Lo dice el campo "lleva" de cada persona en datos/aldeas.gd:
##   "arma": clave de assets/armas (a dos manos)          "objeto": un .glb de assets/aldeas/objetos, igual que un arma
##   "mira": true (mira telescópica)                      "cargador": color del cargador
##   "espalda": .glb en coordenadas del cuerpo            "boca": .glb que sale de los labios
##   "palma": dónde va la mano derecha (si la panza estorba)      "labios": de dónde sale lo de la boca
##   "giro": hacia dónde apunta el arma      "apoyo": dónde la agarra la mano izquierda (desde la derecha, con el caño en -Z)
##   "codo_izq": hacia dónde se abre el codo izquierdo (si la panza se lo traga; mismo eje que CODO)
##   "pose": "arma" (la normal con arma), "megafono", "cruzados", "libre" (algo en una mano) o "bombo"
##   Con "libre" y "bombo": "palma" dónde va la mano derecha, "giro" cómo se gira lo que lleva, "izq" dónde va la mano
##   izquierda (si falta, ese brazo queda suelto), "mueve" cuánto sube y baja al ritmo
## Se usa en scripts/3d/aldeano_3d.gd y en tools/aldeas/fotos.gd.

const RUTA := "res://assets/aldeas/objetos/%s.glb"
const PALMA := Vector3(0.19, 1.10, -0.27)  # la mano derecha con el arma cruzada ("palma" en "lleva" la cambia)
const CODO := Vector3(1.0, -0.75, 0.15)  # hacia dónde apunta el codo derecho (el izquierdo, en espejo)
const GIRO := Vector3(-0.42, 0.95, 0.0)  # el caño: abajo y a su izquierda
const CRUCE := {"der": Vector3(-0.17, 1.41, -0.33), "izq": Vector3(0.17, 1.33, -0.30)}  # las muñecas con los brazos cruzados

const MANGUERA := [Vector3(0.06, 1.47, 0.36), Vector3(0.29, 1.137, -0.39)]  # dónde empieza y termina manguera.glb (la válvula y el lanzallamas)

const PUNO := 0.027  # de la muñeca al centro del puño cerrado
const CUELGA := 0.09  # lo que cuelga la mano izquierda por debajo de la muñeca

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
	var suelta: bool = datos.get("pose", "") in ["libre", "bombo"]
	var lleva := {"pose": datos.get("pose", ""), "palma": datos.get("palma", PALMA), "giro": datos.get("giro", Vector3.ZERO if suelta else GIRO),
		"codo_izq": datos.get("codo_izq", CODO), "izq": datos.get("izq"), "mueve": datos.get("mueve", 0.0), "cosas": []}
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
		if datos.has("apoyo"):
			lleva["apoyo"] = datos["apoyo"]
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
		if datos["espalda"] == "manguera" and arma:
			lleva["manguera"] = e
			lleva["enchufe"] = Transform3D(Basis.from_euler(lleva["giro"]), lleva["palma"]).affine_inverse() * (MANGUERA[1] as Vector3)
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
	for n: Node3D in lleva.get("sin_cruzar", {}):   # como los dejó la animación, no como quedaron al cruzarlos
		n.quaternion = lleva["sin_cruzar"][n]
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
		var palma := Vector3(0.37, 1.42, -0.2) + vaiven + Vector3(0, 0.1, -0.35) * golpe
		arma.transform = Transform3D(Basis.from_euler(Vector3(0.55, -0.5 + sin(t * 0.7) * 0.12, 0)), palma)
		_alcanzar(modelo, rig, "der", palma, Vector3(1.0, -1.6, 0.1))
		# Si el brazo no llega, el megáfono se queda en la mano; el puño está un poco más allá de la muñeca.
		arma.position = modelo.global_transform.affine_inverse() * (rig["mano_der"] as Node3D).global_position + _antebrazo(modelo, rig, "der") * PUNO
		if not saluda:
			_alcanzar(modelo, rig, "izq", Vector3(-0.4, 1.5 + sin(t * 2.3) * 0.015, -0.2), Vector3(1.0, -1.6, 0.1))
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
	var base := Basis.from_euler((lleva["giro"] as Vector3) + Vector3(0.5, -0.55, 0) * golpe)
	var palma: Vector3 = lleva["palma"] + vaiven + Vector3(-0.05, 0.18, -0.22) * golpe
	arma.transform = Transform3D(base, palma)
	if lleva.has("manguera"):   # sigue al arma: gira y se estira desde la válvula
		var desde: Vector3 = MANGUERA[0]
		var era: Vector3 = MANGUERA[1] - desde
		var es: Vector3 = arma.transform * (lleva["enchufe"] as Vector3) - desde
		var b := Basis(Quaternion(era.normalized(), es.normalized())).scaled(Vector3.ONE * (es.length() / era.length()))
		(lleva["manguera"] as Node3D).transform = Transform3D(b, desde - b * desde)
	_alcanzar(modelo, rig, "der", palma)
	if not saluda:
		var agarre: Vector3 = palma + base * (lleva["apoyo"] as Vector3)
		_alcanzar(modelo, rig, "izq", agarre, lleva["codo_izq"])
		var baja := maxf(0.0, -_antebrazo(modelo, rig, "izq").y)   # con el antebrazo hacia abajo la mano cuelga de la muñeca: se sube para que agarre el caño
		if baja > 0.05:
			_alcanzar(modelo, rig, "izq", agarre + Vector3(0, baja * CUELGA, 0), lleva["codo_izq"])


## Los brazos cruzados por delante de la panza, cada mano en el brazo contrario (la animación de siempre está hecha para
## alguien flaco y mete los dedos en las mangas). k: 0 = como estaban, 1 = cruzados del todo.
static func cruzar(modelo: Node3D, rig: Dictionary, lleva: Dictionary, t: float, k: float) -> void:
	lleva["sin_cruzar"] = {}
	if k <= 0.0 or not rig.has("mano_izq"):
		return
	var vaiven := Vector3(0, sin(t * 1.6) * 0.004, 0)
	for lado in ["der", "izq"]:
		var hombro: Node3D = rig["hombro_" + lado]
		var codo: Node3D = rig["codo_" + lado]
		var h := hombro.quaternion
		var c := codo.quaternion
		lleva["sin_cruzar"][hombro] = h
		lleva["sin_cruzar"][codo] = c
		_alcanzar(modelo, rig, lado, CRUCE[lado] + vaiven, Vector3(1.0, -0.35, 0.0))
		hombro.quaternion = h.slerp(hombro.quaternion, k)
		codo.quaternion = c.slerp(codo.quaternion, k)


## Dobla hombro y codo para que la mano llegue a un punto del cuerpo.
static func _antebrazo(modelo: Node3D, rig: Dictionary, lado: String) -> Vector3:
	var va: Vector3 = (rig["mano_" + lado] as Node3D).global_position - (rig["codo_" + lado] as Node3D).global_position
	return (modelo.global_transform.basis.inverse() * va).normalized()


static func _alcanzar(modelo: Node3D, rig: Dictionary, lado: String, punto: Vector3, abre := CODO) -> void:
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
	# El codo se abre hacia afuera y abajo: si no, queda metido en la panza y la ropa tapa el brazo.
	var eje := meta.normalized()
	var ahora := (hombro.basis * codo.position).slide(eje)
	var afuera := Vector3(abre.x * (1.0 if lado == "der" else -1.0), abre.y, abre.z).slide(eje)
	if ahora.length() > 0.01 and afuera.length() > 0.01:
		hombro.basis = Basis(eje, ahora.signed_angle_to(afuera, eje)) * hombro.basis
