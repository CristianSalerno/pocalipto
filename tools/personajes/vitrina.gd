extends SceneTree
## VITRINA de personajes: fotos de los cuerpos, las caras y las piezas en _capturas_personajes/.
##   tools/capturas_luz/godot_quieto.sh --path . -s res://tools/personajes/vitrina.gd -- <modo>
## modos: cuerpos | caras | cruce (cada cara en cada cuerpo) | codo
##   probar <nombre> clave=valor ...   la receta en los seis cuerpos: <nombre>_{frente,lado,espalda,andando}.png
##   cabezas <nombre> clave=valor ...  de cerca, en las seis caras: <nombre>_{frente,lado,espalda}.png
##   solo <nombre> clave=valor ...     un personaje grande (cuerpo=gordo ...): <nombre>_{frente,lado,espalda,pose}.png
##   fila <nombre> clave=a,b,c ...     una persona por valor (se repiten en orden): <nombre>_{frente,lado,espalda,andando}.png
## (los colores van como #rrggbb; varias recetas en una sola corrida: separarlas con "--y")

const CUERPOS := ["neutro", "gordo", "flaco", "enano", "gorda", "flaca"]
const CARAS := ["comun", "redonda", "huesuda", "pera", "caballo", "frentudo"]
var carpeta := ProjectSettings.globalize_path("res://_capturas_personajes/")
var camara := Camera3D.new()
var mundo := Node3D.new()
var rigs: Array = []


func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	_armar.call_deferred()


func _armar() -> void:
	DirAccess.make_dir_recursive_absolute(carpeta)
	root.add_child(mundo)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.64, 0.68)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	mundo.add_child(we)
	for l in [[Vector3(-38, 145, 0), 1.25, Color(1, 0.95, 0.88), true], [Vector3(-20, -60, 0), 0.35, Color(0.75, 0.85, 1), false]]:
		var s := DirectionalLight3D.new()
		s.rotation_degrees = l[0]
		s.light_energy = l[1]
		s.light_color = l[2]
		s.shadow_enabled = l[3]
		s.directional_shadow_max_distance = 12.0
		mundo.add_child(s)
	var suelo := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(30, 30)
	suelo.mesh = plano
	var ms := StandardMaterial3D.new()
	ms.albedo_color = Color(0.45, 0.45, 0.43)
	suelo.material_override = ms
	mundo.add_child(suelo)
	mundo.add_child(camara)
	for n in root.find_children("*", "CanvasLayer", true, false):   # sin el contador de fps encima
		n.visible = false
	root.msaa_3d = Viewport.MSAA_4X
	var modo: String = (OS.get_cmdline_user_args() + PackedStringArray(["cuerpos"]))[0]
	if modo in ["probar", "fila", "cabezas", "solo"]:
		var grupo := PackedStringArray()
		for a in OS.get_cmdline_user_args().slice(1) + PackedStringArray(["--y"]):
			if a != "--y":
				grupo.append(a)
				continue
			await call("_" + modo, grupo[0], _receta(grupo.slice(1)))
			grupo.clear()
			for r in rigs:
				r.raiz.free()
			rigs.clear()
	else:
		await call("_" + modo)
	print("VITRINA LISTA")
	quit()


func _poner(receta: Dictionary, x: float, giro := 0.0) -> Dictionary:
	var raiz := Node3D.new()
	raiz.position.x = x
	raiz.rotation.y = giro
	mundo.add_child(raiz)
	var rig := PersonajeDetalle.construir(raiz, receta)
	rig["raiz"] = raiz
	rigs.append(rig)
	return rig


func _receta(pares: PackedStringArray) -> Dictionary:
	var r := {}
	for p in pares:
		var kv := p.split("=")
		r[kv[0]] = Color(kv[1]) if kv[1].begins_with("#") else kv[1]
	return r


func _probar(nombre: String, receta: Dictionary) -> void:
	for i in 6:
		_poner(receta.merged({"cuerpo": CUERPOS[i]}, true), (2.5 - i) * 0.95)
	await _frames(8)
	for v in [["frente", 0.0], ["lado", -1.3], ["espalda", PI - 0.4], ["andando", -0.7]]:
		for r in rigs:
			r.raiz.rotation.y = v[1]
			if v[0] == "andando":
				_posar(r)
		await _foto("%s_%s" % [nombre, v[0]], Vector3(0, 1.25, -8.5), Vector3(0, 0.92, 0), 23)


func _fila(nombre: String, receta: Dictionary) -> void:
	var n := 1
	for c in receta:
		if receta[c] is String:
			n = maxi(n, String(receta[c]).split(",").size())
	for i in n:
		var r := receta.duplicate()
		for c in r:
			if r[c] is String and "," in r[c]:
				var v: PackedStringArray = String(r[c]).split(",")
				r[c] = v[i % v.size()]
		_poner(r, ((n - 1) * 0.5 - i) * 0.95)
	await _frames(8)
	for v in [["frente", 0.3], ["lado", -1.4], ["espalda", PI - 0.45], ["andando", -2.2]]:
		for r in rigs:
			r.raiz.rotation.y = v[1]
			if v[0] == "andando":
				_posar(r)
		await _foto("%s_%s" % [nombre, v[0]], Vector3(0, 1.3, -8.5), Vector3(0, 0.95, 0), 23)


func _cabezas(nombre: String, receta: Dictionary) -> void:
	for i in 6:
		var r := _poner(receta.merged({"cuerpo": CUERPOS[i]}, true), (2.5 - i) * 0.44)
		r.raiz.position.y = 1.5 - r.personaje.cuerpo.art["Cabeza"].y
	await _frames(8)
	for v in [["frente", 0.3], ["lado", -1.45], ["espalda", PI - 0.4]]:
		for r in rigs:
			r.raiz.rotation.y = v[1]
		await _foto("%s_%s" % [nombre, v[0]], Vector3(0, 1.72, -5.0), Vector3(0, 1.58, 0), 16)


func _solo(nombre: String, receta: Dictionary) -> void:
	var r := _poner(receta, 0.0)
	await _frames(8)
	for v in [["frente", 0.25], ["lado", -1.4], ["espalda", PI - 0.5], ["pose", -0.6]]:
		r.raiz.rotation.y = v[1]
		if v[0] == "pose":
			_posar(r)
		await _foto("%s_%s" % [nombre, v[0]], Vector3(0, 1.3, -6.0), Vector3(0, 0.92, 0), 20)


func _cuerpos() -> void:
	for i in 6:
		_poner({"cuerpo": CUERPOS[i]}, (2.5 - i) * 0.95)
	await _frames(8)
	await _foto("cuerpos_1_frente", Vector3(0, 1.1, -8.5), Vector3(0, 0.92, 0), 20)
	for r in rigs:
		r.raiz.rotation.y = -0.9
		_posar(r)
	await _foto("cuerpos_2_andando", Vector3(0, 1.3, -8.5), Vector3(0, 0.92, 0), 20)
	for r in rigs:
		r.raiz.rotation.y = PI - 0.6
	await _foto("cuerpos_3_espalda", Vector3(0, 1.3, -8.5), Vector3(0, 0.92, 0), 20)


func _caras() -> void:
	for i in 6:
		var r := _poner({"cuerpo": CUERPOS[i]}, (2.5 - i) * 0.55, 0.35)
		r.raiz.position.y = 1.5 - r.personaje.cuerpo.art["Cabeza"].y
	await _frames(8)
	await _foto("caras", Vector3(0, 1.62, -5.0), Vector3(0, 1.52, 0), 24)


func _cruce() -> void:
	for i in 6:
		for j in 6:
			var r := _poner({"cuerpo": CUERPOS[i], "cara": CARAS[j]}, (2.5 - j) * 0.55, 0.25)
			r.raiz.position.y = 1.5 - r.personaje.cuerpo.art["Cabeza"].y + (2.5 - i) * 0.0
			r.raiz.position.z = i * 20.0
	await _frames(8)
	for i in 6:
		await _foto("cruce_" + CUERPOS[i], Vector3(0, 1.62, -5.0 + i * 20.0), Vector3(0, 1.52, i * 20.0), 24)


func _codo() -> void:
	for i in 6:
		var r := _poner({"cuerpo": CUERPOS[i]}, (2.5 - i) * 0.8, -0.7)
		r.hombro_der.rotation.x = 0.6
		r.codo_der.rotation.x = [0.0, 0.5, 1.0, 1.4, 1.8, 0.7][i]
		r.raiz.position.y = 1.2 - r.personaje.cuerpo.art["CodoDer"].y
	await _frames(8)
	await _foto("codo", Vector3(0, 1.35, -5.0), Vector3(0, 1.2, 0), 30)


func _posar(r: Dictionary) -> void:
	r.muslo_izq.rotation.x = 0.5
	r.rodilla_izq.rotation.x = -0.3
	r.muslo_der.rotation.x = -0.4
	r.rodilla_der.rotation.x = -0.6
	r.hombro_izq.rotation.x = -0.5
	r.codo_izq.rotation.x = 0.4
	r.hombro_der.rotation.x = 0.5
	r.codo_der.rotation.x = 0.9
	r.cabeza.rotation.y = 0.2


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _foto(nombre: String, desde: Vector3, mira: Vector3, fov: float) -> void:
	camara.position = desde
	camara.fov = fov
	camara.look_at(mira)
	await _frames(4)
	root.get_texture().get_image().save_png(carpeta + nombre + ".png")
