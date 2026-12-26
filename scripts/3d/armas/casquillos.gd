extends Node3D
## LAS VAINAS vacías: saltan del arma, rebotan en el suelo, en los muebles y en las paredes, ruedan, suenan
## según dónde caen y se quedan un buen rato. Son una reserva fija (una malla repetida por calibre): cuando se
## acaban, la más vieja se reutiliza. Las quietas no gastan nada. Lo crea efectos_tiro.gd.

const EfectosFisica := preload("res://scripts/3d/efectos_fisica.gd")
const RESERVA := 96            # por calibre
const VIDA := 240.0            # segundos en el suelo
const AGRANDA := 1.0            # tamaño real
## calibre: [radio, largo, color, metal]
const CALIBRES := {
	"9x18": [0.0049, 0.018, Color(0.86, 0.63, 0.27)],
	"545": [0.005, 0.0395, Color(0.42, 0.4, 0.3)],  # acero barnizado
	"762r": [0.0062, 0.0537, Color(0.84, 0.6, 0.26)],
	"12": [0.0103, 0.066, Color(0.62, 0.1, 0.07)],
}
## Cómo suena cada suelo: [decibelios, tono, rebote]
const SUELOS := {"piedra": [0.0, 1.0, 0.4], "madera": [-3.0, 0.84, 0.32], "metal": [1.0, 1.16, 0.42], "tierra": [-13.0, 0.72, 0.14]}

var efectos: Node              # efectos_tiro.gd (los sonidos)
var mundo: Node3D
var _tipos := {}               # calibre -> {"mm", "vainas", "va", "radio"}
var _vivas: Array = []         # las que se mueven
var _barrido := 0.0


func _ready() -> void:
	name = "Casquillos"
	for calibre in CALIBRES:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _malla(calibre)
		mm.instance_count = RESERVA
		var vainas: Array = []
		for i in RESERVA:
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
			vainas.append({"mm": mm, "i": i, "pos": Vector3.ZERO, "vel": Vector3.ZERO, "giro": Vector3.ZERO, "base": Basis(), "estado": "",
				"vida": 0.0, "botes": 0, "suelta": false, "suena": 0.0, "radio": CALIBRES[calibre][0] * AGRANDA, "calibre": calibre, "sonidos": ["casquillo", 4]})
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.custom_aabb = AABB(Vector3(-4000, -100, -4000), Vector3(8000, 400, 8000))  # están por todo el mapa
		add_child(n)
		_tipos[calibre] = {"mm": mm, "vainas": vainas, "va": 0}


## Cuántas hay por el suelo o en el aire (para probar).
func cuantas() -> int:
	var n := 0
	for t in _tipos.values():
		for v in t["vainas"]:
			n += 1 if v["vida"] > 0.0 else 0
	return n


func soltar(arma: Dictionary, donde: Vector3, dir: Vector3, empuje: Vector3, clave := "") -> void:
	var calibre: String = arma.get("vaina", "9x18")
	if not _tipos.has(calibre):
		calibre = "9x18"
	var t: Dictionary = _tipos[calibre]
	var v: Dictionary = t["vainas"][t["va"]]
	t["va"] = (int(t["va"]) + 1) % RESERVA
	var der := dir.cross(Vector3.UP).normalized()  # siempre a la derecha y hacia atrás: no cruza la vista
	match String(arma.get("casquillo_al", "tiro")):
		"abrir":  # los cartuchos salen hacia atrás, de golpe, cuando se abren los caños
			v["vel"] = empuje + der * randf_range(0.5, 1.0) + Vector3.UP * randf_range(0.8, 1.2) - dir * randf_range(0.5, 0.9)
			v["giro"] = der * randf_range(9.0, 16.0)
		"cerrojo":  # la que saca el cerrojo a mano: más floja
			v["vel"] = empuje + der * randf_range(1.6, 2.2) + Vector3.UP * randf_range(0.9, 1.4) - dir * randf_range(0.4, 0.8)
			v["giro"] = Vector3.UP * randf_range(-18, -9) + dir * randf_range(-6, 6)
		_:
			v["vel"] = empuje + der * randf_range(2.8, 3.7) + Vector3.UP * randf_range(0.8, 1.5) - dir * randf_range(0.6, 1.2)
			v["giro"] = Vector3.UP * randf_range(-34, -18) + dir * randf_range(-14, 14) + der * randf_range(-10, 10)
	v["pos"] = donde
	v["base"] = Basis.looking_at(dir, Vector3.RIGHT if absf(dir.y) > 0.98 else Vector3.UP)
	v["vida"] = VIDA
	v["botes"] = 0
	v["suelta"] = false
	v["estado"] = "vuela"
	v["suena"] = 0.0
	v["sonidos"] = arma["sonidos"]["casquillo"]
	v["clave"] = clave
	_poner(v)
	if not v.get("viva", false):  # (buscar en la lista compararía los diccionarios enteros)
		v["viva"] = true
		_vivas.append(v)


func _poner(v: Dictionary) -> void:
	(v["mm"] as MultiMesh).set_instance_transform(v["i"], Transform3D((v["base"] as Basis).scaled(Vector3.ONE * AGRANDA), v["pos"]))


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	for n in range(_vivas.size() - 1, -1, -1):
		var v: Dictionary = _vivas[n]
		if v["estado"] == "vuela":
			_volar(v, delta)
		elif v["estado"] == "rueda":
			_rodar(v, delta)
		if v["estado"] == "quieta":
			v["viva"] = false
			_vivas.remove_at(n)
		_poner(v)
	_barrido += delta
	if _barrido > 2.0:  # las quietas solo se miran cada dos segundos
		for t in _tipos.values():
			for v in t["vainas"]:
				if v["vida"] > 0.0:
					v["vida"] -= _barrido * (20.0 if v["suelta"] and v["estado"] == "quieta" else 1.0)
					if v["vida"] <= 0.0:
						v["estado"] = "quieta"
						(v["mm"] as MultiMesh).set_instance_transform(v["i"], Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
		_barrido = 0.0


## Con qué choca yendo de `a` a `b`: {} o {"pos", "normal", "cosa"}. El suelo del campo no tiene choques: se mira su altura.
func _choque(a: Vector3, b: Vector3) -> Dictionary:
	var fuera: Array[RID] = [mundo.jugador.get_rid()]
	var rayo := PhysicsRayQueryParameters3D.create(a, b, 1 | 16, fuera)
	var toca := get_world_3d().direct_space_state.intersect_ray(rayo)
	if not toca.is_empty():
		return {"pos": toca["position"], "normal": toca["normal"], "cosa": toca["collider"]}
	if not mundo.construccion.bajo_tierra():
		var y := MundoVivo.altura(b)
		if b.y <= y and a.y > y - 0.6:
			return {"pos": Vector3(b.x, y, b.z), "normal": MundoVivo.normal(b), "cosa": null}
	return {}


func _volar(v: Dictionary, delta: float) -> void:
	v["vel"].y -= 9.8 * delta
	var a: Vector3 = v["pos"]
	var vel: Vector3 = v["vel"]
	var paso := vel * delta
	var radio: float = v["radio"]
	var toca := _choque(a, a + paso + paso.normalized() * radio)
	var g: Vector3 = v["giro"]
	if g.length() > 0.1:
		v["base"] = (Basis(g.normalized(), g.length() * delta) * (v["base"] as Basis)).orthonormalized()
	if toca.is_empty():
		v["pos"] = a + paso
		if v["pos"].y < a.y - 60.0 or v["pos"].y < -80.0:
			v["estado"] = "quieta"
			v["vida"] = 0.01
		return
	var normal: Vector3 = toca["normal"]
	var suelo := _suelo(toca["cosa"], toca["pos"])
	var como: Array = SUELOS[suelo]
	v["pos"] = toca["pos"] + normal * radio
	v["suelta"] = toca["cosa"] != null and not toca["cosa"] is StaticBody3D  # encima de un auto: no se queda para siempre
	var golpe := -vel.dot(normal)
	v["botes"] += 1
	if golpe > 0.35 and v["botes"] <= 4:
		_sonar(v, como, golpe)
	var roza := vel + normal * golpe
	v["vel"] = roza * (0.3 if suelo == "tierra" else 0.62) + normal * golpe * float(como[2]) * randf_range(0.75, 1.15)
	v["giro"] = g * -0.5 + Vector3(randf_range(-7, 7), randf_range(-7, 7), randf_range(-7, 7)) * minf(golpe, 2.0)
	if normal.y > 0.6 and (golpe * float(como[2]) < 0.45 or v["botes"] > 6):
		_tumbar(v, normal, suelo)


## Deja de botar: se acuesta y rueda un poco.
func _tumbar(v: Dictionary, normal: Vector3, suelo: String) -> void:
	var plana: Vector3 = v["vel"] - normal * v["vel"].dot(normal)
	plana *= 0.25 if suelo == "tierra" else 1.0
	var eje: Vector3 = (v["base"] as Basis).z
	eje = (eje - normal * eje.dot(normal))
	eje = eje.normalized() if eje.length() > 0.1 else normal.cross(Vector3.FORWARD).normalized()
	var lado := normal.cross(eje).normalized()
	v["base"] = Basis(lado, normal, lado.cross(normal))
	v["vel"] = plana
	v["normal"] = normal
	v["frena"] = 7.0 if suelo == "tierra" else (1.5 if suelo != "madera" else 2.0)
	v["estado"] = "rueda"


func _rodar(v: Dictionary, delta: float) -> void:
	var normal: Vector3 = v["normal"]
	var vel: Vector3 = v["vel"]
	var eje: Vector3 = (v["base"] as Basis).z
	# A lo largo casi no resbala; de costado rueda
	var largo := eje * vel.dot(eje)
	vel = (vel - largo) * maxf(0.0, 1.0 - float(v["frena"]) * delta) + largo * maxf(0.0, 1.0 - 6.0 * delta)
	vel += Vector3(normal.x, 0, normal.z) * 5.0 * delta * (0.0 if float(v["frena"]) > 5.0 else 1.0)  # cuesta abajo
	v["vel"] = vel
	if vel.length() < 0.045:
		v["estado"] = "quieta"
		return
	var a: Vector3 = v["pos"]
	var b := a + vel * delta
	var toca := _choque(a, b + vel.normalized() * float(v["radio"]))
	if not toca.is_empty() and (toca["normal"] as Vector3).y < 0.6:
		v["vel"] = vel.bounce(toca["normal"]) * 0.4
		return
	var abajo := _choque(b + Vector3.UP * 0.03, b - Vector3.UP * 0.05)
	if abajo.is_empty():  # se acabó la mesa
		v["estado"] = "vuela"
		v["botes"] = 1
		return
	v["pos"] = abajo["pos"] + (abajo["normal"] as Vector3) * float(v["radio"])
	var gira: float = vel.dot((v["base"] as Basis).z.cross(normal)) / float(v["radio"])
	v["base"] = (Basis(eje.normalized(), -gira * delta) * (v["base"] as Basis)).orthonormalized()


func _suelo(cosa: Object, p: Vector3) -> String:
	if cosa != null:
		var m: String = EfectosFisica.material_de(cosa)
		if m in ["auto", "bici"]:
			return "metal"
		if cosa.get("material") is String:
			return "metal" if cosa.get("material") == "lata" else "madera"
		if not SonidoVivo.bajo_techo(p):
			return "piedra"
	var s: String = SonidoVivo.suelo(p)
	if s == "piedra" or s == "madera":
		return s
	return "tierra"


func _sonar(v: Dictionary, como: Array, golpe: float) -> void:
	if efectos._sonido_vivo("arma_vaina", [v["clave"], v["pos"], int(v["botes"]) - 1]):
		return
	var s: Array = v["sonidos"]
	efectos.sonar("%s_%d" % [s[0], randi() % int(s[1]) + 1], v["pos"], -13.0 + float(como[0]) + minf(golpe, 4.0) * 2.2, float(como[1]) * randf_range(0.93, 1.08))


# ------------------------------------------------------------------ las mallas
## La del calibre (assets/armas/vaina_*.glb, acostada a lo largo de Z) o una hecha aquí si todavía no está.
func _malla(calibre: String) -> Mesh:
	var ruta := "res://assets/armas/vaina_%s.glb" % calibre
	if ResourceLoader.exists(ruta):
		var escena: Node = (load(ruta) as PackedScene).instantiate()
		var hay := escena.find_children("*", "MeshInstance3D", true, false)
		var malla: Mesh = null
		if not hay.is_empty():
			malla = hay[0].mesh
		escena.free()
		if malla:
			return malla
	var d: Array = CALIBRES[calibre]
	var malla := ArrayMesh.new()
	var de_lado := Basis(Vector3.RIGHT, PI / 2)
	var cuerpo := CylinderMesh.new()
	cuerpo.top_radius = d[0] * (1.0 if calibre in ["9x18", "12"] else 0.72)
	cuerpo.bottom_radius = d[0]
	cuerpo.height = d[1] * 0.86
	cuerpo.radial_segments = 12
	cuerpo.rings = 0
	var culote := CylinderMesh.new()
	culote.top_radius = d[0] * 1.08
	culote.bottom_radius = d[0] * 1.08
	culote.height = d[1] * (0.22 if calibre == "12" else 0.08)
	culote.radial_segments = 12
	culote.rings = 0
	for q in [[cuerpo, d[2], 0.07], [culote, Color(0.8, 0.6, 0.28) if calibre == "12" else d[2], -0.42]]:
		var st := SurfaceTool.new()
		st.append_from(q[0], 0, Transform3D(de_lado, Vector3(0, 0, -float(d[1]) * float(q[2]))))
		st.commit(malla)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = q[1]
		mat.metallic = 0.0 if calibre == "12" and q[0] == cuerpo else 0.7
		mat.roughness = 0.45 if calibre == "12" and q[0] == cuerpo else 0.3
		malla.surface_set_material(malla.get_surface_count() - 1, mat)
	return malla
