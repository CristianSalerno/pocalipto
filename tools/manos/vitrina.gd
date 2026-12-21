extends SceneTree
## VITRINA DE LAS MANOS (P3-90). Necesita ventana: usar con tools/capturas_luz/godot_quieto.sh
##   QUIETO_MAX=240 tools/capturas_luz/godot_quieto.sh --path . --resolution 1280x720 -s res://tools/manos/vitrina.gd
## Guarda en _capturas_manos/:
##   poses_der.png / poses_izq.png   cada pose de la mano (con su objeto) desde dos lados
##   fp_<cosa>_antes/ahora.png       primera persona (desde los ojos) con las manos viejas y las nuevas
##   tercera_<cosa>.png              Guido en tercera persona con la mano nueva y cada objeto (cerca)
##   lado_a_lado.png                 cada fila: la mano en tercera (izq.) y en primera (der.), con la
##                                   cámara puesta igual respecto a la muñeca de cada una
## Nunca pasa a primera persona de verdad (no atrapa el ratón): la cámara se pone a mano.

const BrazoGuido := preload("res://scripts/3d/brazo_guido.gd")
const ManosFP := preload("res://scripts/3d/manos_fp_nuevas.gd")
const CAPA := 1

var carpeta := ""
var camara: Camera3D
var mundo3d: Node3D
var ajustes: Node


func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	_armar.call_deferred()


func _armar() -> void:
	ajustes = root.get_node("Ajustes")
	carpeta = ProjectSettings.globalize_path("res://_capturas_manos/")
	DirAccess.make_dir_recursive_absolute(carpeta)
	var solo: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else ""
	if solo == "" or solo == "poses":
		await _poses()
	if solo == "" or solo == "fp":
		await _primera_persona()
	if solo == "" or solo == "tercera":
		await _tercera()
	if solo == "manga":
		await _mangas()
	if solo == "tel":
		await _telefono()
	if solo == "" or solo == "lado":
		await _lado_a_lado()
	quit()


# ------------------------------------------------------------------ escenario
func _escenario(fondo := Color(0.8, 0.81, 0.83)) -> void:
	if mundo3d:
		mundo3d.queue_free()
		await process_frame
	mundo3d = Node3D.new()
	root.add_child(mundo3d)
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = fondo
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.78, 0.82)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	amb.environment = env
	mundo3d.add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-45, -30, 0)
	sol.light_energy = 1.25
	sol.shadow_enabled = true
	mundo3d.add_child(sol)
	var relleno := DirectionalLight3D.new()
	relleno.rotation_degrees = Vector3(-20, 150, 0)
	relleno.light_energy = 0.35
	mundo3d.add_child(relleno)
	camara = Camera3D.new()
	camara.current = true
	camara.near = 0.02
	mundo3d.add_child(camara)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _foto(nombre: String) -> void:
	await _frames(4)
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(carpeta + nombre + ".png")
	print("FOTO ", nombre)


func _mirar(desde: Vector3, hacia: Vector3, fov := 30.0) -> void:
	camara.fov = fov
	camara.global_position = desde
	camara.look_at(hacia, Vector3.UP if absf((hacia - desde).normalized().y) < 0.95 else Vector3.FORWARD)


## Junta varias fotos en una hoja (filas x columnas), con su nombre.
func _hoja(nombres: Array, columnas: int, salida: String, ancho := 420) -> void:
	var imgs := []
	for n in nombres:
		var img := Image.load_from_file(carpeta + n + ".png")
		img.convert(Image.FORMAT_RGBA8)
		var alto := int(ancho * img.get_height() / float(img.get_width()))
		img.resize(ancho, alto)
		imgs.append(img)
	var filas := ceili(imgs.size() / float(columnas))
	var h: int = imgs[0].get_height()
	var hoja := Image.create(ancho * columnas, h * filas, false, Image.FORMAT_RGBA8)
	for i in imgs.size():
		hoja.blit_rect(imgs[i], Rect2i(0, 0, ancho, h), Vector2i((i % columnas) * ancho, (i / columnas) * h))
	hoja.save_png(carpeta + salida + ".png")
	for n in nombres:
		DirAccess.remove_absolute(carpeta + n + ".png")
	print("HOJA ", salida)


# ------------------------------------------------------------------ 1) cada pose con su objeto
func _objeto_de(pose: String) -> Node3D:
	## Formas sencillas del tamaño de los objetos del juego, en el marco del agarre
	var o := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 0.45, 0.7)
	mat.roughness = 0.5
	var mi := MeshInstance3D.new()
	mi.material_override = mat
	match pose:
		"pistola":
			var b := BoxMesh.new()
			b.size = Vector3(0.03, 0.118, 0.048)
			mi.mesh = b
			var corredera := MeshInstance3D.new()
			var c := BoxMesh.new()
			c.size = Vector3(0.028, 0.03, 0.19)
			corredera.mesh = c
			corredera.material_override = mat
			corredera.position = Vector3(0, 0.074, -0.06)
			o.add_child(corredera)
		"linterna", "pala", "volante", "apoyo", "pala_t":
			var r: float = {"linterna": 0.0152, "pala": 0.0155, "volante": 0.017, "apoyo": 0.04, "pala_t": 0.014}[pose]
			var cil := CylinderMesh.new()
			cil.top_radius = r
			cil.bottom_radius = r
			cil.height = 0.11 if pose == "pala_t" else 0.2
			mi.mesh = cil
			if pose == "pala_t":   # el travesaño va en X; el palo baja hacia -Y
				mi.rotation.z = PI / 2
				var palo := MeshInstance3D.new()
				var p := CylinderMesh.new()
				p.top_radius = 0.018
				p.bottom_radius = 0.018
				p.height = 0.3
				palo.mesh = p
				palo.material_override = mat
				palo.position = Vector3(0, -0.15, 0)
				o.add_child(palo)
		"telefono":
			var b := BoxMesh.new()
			b.size = Vector3(0.05, 0.106, 0.016)
			mi.mesh = b
		_:
			return null
	o.add_child(mi)
	return o


func _poses() -> void:
	await _escenario()
	var poses := ["relajada", "abierta", "puno", "senalar", "pistola", "apoyo", "linterna", "pala", "pala_t", "volante", "telefono"]
	for lado in ["Der", "Izq"]:
		var nombres := []
		for pose in poses:
			var b: Node3D = BrazoGuido.crear(lado, CAPA, {})
			mundo3d.add_child(b)
			b.poner_pose(pose, true)
			var obj := _objeto_de(pose)
			if obj:
				b.agarre(pose).add_child(obj)
			await _frames(2)
			var ag: Node3D = b.agarre(pose)
			var c: Vector3 = ag.global_position
			var palma: Vector3 = b.agarre("relajada").global_transform.basis.z.normalized()
			var dedos: Vector3 = b.agarre("relajada").global_transform.basis.y.normalized()
			var hacia_pulgar := dedos.cross(palma) * (1.0 if lado == "Der" else -1.0)
			for vista in ["palma", "dorso"]:
				var d: Vector3 = (palma * 0.8 + hacia_pulgar * 0.5 - dedos * 0.3) if vista == "palma" else (-palma * 0.8 + hacia_pulgar * 0.6 - dedos * 0.2)
				_mirar(c + d.normalized() * 0.55, c)
				var n := "p_%s_%s_%s" % [lado, pose, vista]
				await _foto(n)
				nombres.append(n)
			b.queue_free()
			await _frames(1)
		await _hoja(nombres, 4, "poses_" + lado.to_lower(), 360)


# ------------------------------------------------------------------ 2) primera persona: antes y ahora
## Lo mismo que mundo_3d._poner_pose con "fuera" = 0 (la pose en uso).
func _en_uso(pose: Node3D, base: Transform3D, mover: Vector3, girar: Vector3) -> void:
	pose.transform = Transform3D(Basis.from_euler(girar) * base.basis, base.origin + mover)


func _primera_persona() -> void:
	var usos := {
		"Pose_Pistola": [Vector3(0.01, 0.03, -0.11), Vector3(0.12, 0.12, -0.08)],
		"Pose_Linterna": [Vector3(0.045, 0.12, 0), Vector3(0.12, 0.08, 0)],
		"Pose_Movil": [Vector3(0, 0.035, 0), Vector3.ZERO],
		"Pose_Pala": [Vector3(0.02, -0.02, 0.02), Vector3(-0.3, 0, 0)],
	}
	var nombres := []
	for cosa in usos:
		for cual in ["antes", "ahora"]:
			await _escenario(Color(0.42, 0.45, 0.5))
			camara.fov = 72.0
			camara.global_transform = Transform3D.IDENTITY
			var raiz: Node3D
			if cual == "antes":
				raiz = (load("res://assets/personaje/manos_fp.glb") as PackedScene).instantiate()
				camara.add_child(raiz)
				for mi in raiz.find_children("*", "MeshInstance3D", true, false):
					for s in (mi as MeshInstance3D).mesh.get_surface_count():
						var m := (mi as MeshInstance3D).mesh.surface_get_material(s) as BaseMaterial3D
						if m and m.resource_name == "Piel":
							m.vertex_color_use_as_albedo = true
							m.vertex_color_is_srgb = false
			else:
				raiz = ManosFP.new()
				camara.add_child(raiz)
				raiz.montar(CAPA, {})
			for p in ["Pose_Pistola", "Pose_Linterna", "Pose_Movil", "Pose_Pala"]:
				var n: Node3D = raiz.find_child(p, true, false)
				n.visible = p == cosa
				if p == cosa:
					_en_uso(n, n.transform, usos[cosa][0], usos[cosa][1])
			if cual == "ahora":
				for b in raiz.brazo_der.get_parent().get_children():
					if String(b.name).ends_with("Suelto"):
						b.visible = false
			var nombre: String = "fp_%s_%s" % [cosa.substr(5).to_lower(), cual]
			await _foto(nombre)
			nombres.append(nombre)
	await _hoja(nombres, 2, "primera_persona_antes_y_ahora", 640)
	# brazos sueltos: puñetazo y volante (nuevos), desde los ojos
	nombres = []
	for pose in ["puno", "volante"]:
		await _escenario(Color(0.42, 0.45, 0.5))
		camara.fov = 72.0
		camara.global_transform = Transform3D.IDENTITY
		var m: Node3D = ManosFP.new()
		camara.add_child(m)
		m.montar(CAPA, {})
		for p in m.poses.values():
			p.visible = false
		for lado in [-1, 1]:
			var brazo: Node3D = m.brazo_der if lado > 0 else m.brazo_izq
			var mano: Node3D = m.mano_der if lado > 0 else m.mano_izq
			mano.poner_pose(pose, true)
			var en := Vector3(lado * 0.19, -0.3, -0.44) if pose == "puno" else Vector3(lado * 0.17, -0.2, -0.45)
			var hombro := Vector3(lado * 0.2, -0.42, 0.05)
			var dir := (en - hombro).normalized()
			var base := Basis.looking_at(dir, Vector3.UP)
			base = Basis(dir, lado * (0.8 if pose == "puno" else 0.3)) * base
			brazo.transform = Transform3D(base, en - base * Vector3(0, -0.03, -0.335))
		await _foto("fp_" + pose)
		nombres.append("fp_" + pose)
	await _hoja(nombres, 2, "primera_persona_puno_volante", 640)


# ------------------------------------------------------------------ 3) tercera persona y lado a lado
func _tercera() -> void:
	var cosas := ["relajada", "pistola", "pala", "puno"]
	var nombres := []
	for cosa in cosas:
		await _escenario()
		ajustes.manos_nuevas = true
		var j: Node = load("res://scripts/3d/jugador_3d.gd").new()
		j.set_physics_process(false)
		j.set_process(false)
		mundo3d.add_child(j)
		await _frames(2)
		var hd: Node3D = j.modelo.find_child("GuidoHD", true, false)
		j.lleva_pistola = cosa == "pistola"
		j.lleva_pala = cosa == "pala"
		j.pistola.visible = j.lleva_pistola
		j.pala.visible = j.lleva_pala
		if cosa == "puno":
			j.tiempo_golpe = 99.0
			j.hombro_der.rotation.x = 1.2
			j.codo_der.rotation.x = 0.5
		if cosa == "pistola":
			j.hombro_der.rotation.x = 1.5
			j.codo_der.rotation.x = 0.05
		await _frames(8)
		var b: Node3D = hd.brazo_der
		var c: Vector3 = b.agarre("relajada").global_position
		# cuerpo entero (de tres cuartos) y la mano de cerca
		_mirar(Vector3(1.6, 1.3, -2.6), Vector3(0.1, 0.95, 0))
		await _foto("t_%s_cuerpo" % cosa)
		var palma: Vector3 = b.agarre("relajada").global_transform.basis.z.normalized()
		_mirar(c + (Vector3(0.9, 0.25, -0.7).normalized() * 0.6), c)
		await _foto("t_%s_mano" % cosa)
		nombres += ["t_%s_cuerpo" % cosa, "t_%s_mano" % cosa]
		j.queue_free()
		await _frames(2)
	await _hoja(nombres, 2, "tercera_persona", 640)


# ------------------------------------------------------------------ 4) lado a lado: tercera y primera
## La cámara se pone en el marco de la muñeca (agarre "relajada", que va pegado al hueso Muneca),
## así las dos fotos de cada fila miran la mano exactamente desde el mismo sitio.
func _foto_desde_muneca(b: Node3D, lado: String, nombre: String, tatuaje: bool) -> void:
	var m: Transform3D = b.agarre("relajada").global_transform.orthonormalized()
	var pulgar := 1.0 if lado == "Der" else -1.0
	var hacia := Vector3(0, 0.03, 0)
	var off := Vector3(pulgar * 0.6, -0.2, -0.8).normalized() * 0.5
	if tatuaje:   # el antebrazo, por el lado del pulgar y el dorso, donde está "mamá"
		hacia = Vector3(0, -0.09, 0)
		off = Vector3(pulgar * 0.75, -0.05, -0.65).normalized() * 0.42
	var desde: Vector3 = m * (hacia + off)
	var mira: Vector3 = m * hacia
	if tatuaje:   # mejor: mirar justo el parche del tatuaje, desde su normal
		var mi: MeshInstance3D = b.malla
		for i in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(i)
			if mat and mat.resource_name == "tatuaje":
				var arr := mi.mesh.surface_get_arrays(i)
				var c := Vector3.ZERO
				var nn := Vector3.ZERO
				for v in arr[Mesh.ARRAY_VERTEX]:
					c += v
				for v in arr[Mesh.ARRAY_NORMAL]:
					nn += v
				c /= arr[Mesh.ARRAY_VERTEX].size()
				var g: Transform3D = mi.global_transform
				mira = g * c
				desde = mira + (g.basis * nn).normalized() * 0.3 + m.basis.y.normalized() * 0.05
				print("TATUAJE en ", mira, " normal ", (g.basis * nn).normalized())
	camara.fov = 32.0
	camara.global_position = desde
	camara.look_at(mira, m.basis.y.normalized())
	await _foto(nombre)


func _lado_a_lado() -> void:
	# [nombre, lado, pose en tercera, pose de primera ("Pose_X/Lado" o "puno"), tatuaje]
	var casos := [
		["pistola", "Der", "pistola", "Pose_Pistola/Der", false],
		["pala", "Der", "pala_t", "Pose_Pala/Der", false],
		["puno", "Der", "puno", "puno", false],
		["tatuaje", "Izq", "relajada", "Pose_Pistola/Izq", true],
	]
	var nombres := []
	for caso in casos:
		# tercera persona: el Guido HD de verdad
		await _escenario()
		ajustes.manos_nuevas = true
		var j: Node = load("res://scripts/3d/jugador_3d.gd").new()
		j.set_physics_process(false)
		j.set_process(false)
		mundo3d.add_child(j)
		await _frames(2)
		var hd: Node3D = j.modelo.find_child("GuidoHD", true, false)
		j.lleva_pistola = caso[0] == "pistola"
		j.lleva_pala = caso[0] == "pala"
		j.pistola.visible = j.lleva_pistola
		j.pala.visible = j.lleva_pala
		if caso[0] == "puno":
			j.tiempo_golpe = 99.0
		await _frames(8)
		var bt: Node3D = hd.brazo_der if caso[1] == "Der" else hd.brazo_izq
		bt.poner_pose(caso[2], true)
		await _frames(2)
		await _foto_desde_muneca(bt, caso[1], "l_%s_t" % caso[0], caso[4])
		j.queue_free()
		# primera persona: las manos nuevas de primera, en su sitio delante de los ojos
		await _escenario(Color(0.42, 0.45, 0.5))
		var ojos := Node3D.new()
		mundo3d.add_child(ojos)
		var m: Node3D = ManosFP.new()
		ojos.add_child(m)
		m.montar(CAPA, {})
		for p in m.poses.values():
			p.visible = false
		var bf: Node3D
		if caso[3] == "puno":
			bf = m.mano_der
			m.brazo_der.transform = Transform3D(Basis.looking_at(Vector3(0, 0.1, -1).normalized(), Vector3.UP), Vector3(0.19, -0.3, -0.44))
			bf.poner_pose("puno", true)
		else:
			var clave: String = caso[3]
			m.poses[clave.get_slice("/", 0)].visible = true
			bf = m.manos[clave]
		for b in m.brazo_der.get_parent().get_children():
			if String(b.name).ends_with("Suelto"):
				b.visible = caso[3] == "puno" and b == m.brazo_der
		await _frames(2)
		await _foto_desde_muneca(bf, caso[1], "l_%s_f" % caso[0], caso[4])
		nombres += ["l_%s_t" % caso[0], "l_%s_f" % caso[0]]
	await _hoja(nombres, 2, "lado_a_lado", 560)


# ------------------------------------------------------------------ 5) iterar la pose del teléfono
## Como las fotos de referencia: el móvil en la mano izquierda desde 4 ángulos (canto, 3/4, casi frente, frente).
func _telefono() -> void:
	await _escenario()
	var b: Node3D = BrazoGuido.crear("Izq", CAPA, {})
	mundo3d.add_child(b)
	b.poner_pose("telefono", true)
	var ag: Node3D = b.agarre("telefono")
	var tel := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = Vector3(0.05, 0.106, 0.016)
	tel.mesh = caja
	var negro := StandardMaterial3D.new()
	negro.albedo_color = Color(0.08, 0.08, 0.09)
	tel.material_override = negro
	ag.add_child(tel)
	var pantalla := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.044, 0.098)
	pantalla.mesh = q
	var blanco := StandardMaterial3D.new()
	blanco.albedo_color = Color(0.97, 0.97, 0.97)
	pantalla.material_override = blanco
	pantalla.position = Vector3(0, 0, 0.0085)
	ag.add_child(pantalla)
	await _frames(3)
	var m: Transform3D = ag.global_transform.orthonormalized()
	var nombres := []
	var i := 0
	for ang in [85.0, 50.0, 22.0, 0.0]:
		var dir: Vector3 = (m.basis * Vector3(sin(deg_to_rad(ang)), -0.25, cos(deg_to_rad(ang)))).normalized()
		var centro: Vector3 = m.origin - m.basis.y.normalized() * 0.03
		camara.fov = 30.0
		camara.global_position = centro + dir * 0.55
		camara.look_at(centro, m.basis.y.normalized())
		var n := "tel_%d" % i
		await _foto(n)
		nombres.append(n)
		i += 1
	await _hoja(nombres, 4, "telefono", 400)


# ------------------------------------------------------------------ 6) la manga sigue al brazo
## Tercera persona de cerca: brazo con el celular, con la pistola levantada y caído; antes y ahora.
func _mangas() -> void:
	var GuidoHD: GDScript = load("res://scripts/3d/guido_hd.gd")
	var Celular: GDScript = load("res://scripts/celular/celular_en_mano.gd")
	var nombres := []
	for caso in ["celular", "pistola", "caido"]:
		for cual in ["antes", "ahora"]:
			GuidoHD.arreglar_mangas = cual == "ahora"
			await _escenario()
			ajustes.manos_nuevas = true
			var j: Node = load("res://scripts/3d/jugador_3d.gd").new()
			j.set_physics_process(false)
			j.set_process(false)
			mundo3d.add_child(j)
			await _frames(2)
			j.lleva_pistola = caso == "pistola"
			j.pistola.visible = j.lleva_pistola
			j.pala.visible = false
			if caso == "pistola":
				j.hombro_der.rotation.x = 1.5
				j.codo_der.rotation.x = 0.05
			for f in 10:
				if caso == "celular":
					j.celular_t = 1.0
					Celular.posar(j._rig, 1.0, j._celular_mano)
				await process_frame
			var hd: Node3D = j.modelo.find_child("GuidoHD", true, false)
			var hombro: Vector3 = hd._esq.to_global(hd._esq.get_bone_global_pose(hd._esq.find_bone("HombroDer")).origin)
			_mirar(hombro + Vector3(0.75, 0.2, -1.0), hombro + Vector3(0.0, -0.12, -0.05), 40.0)
			if caso == "celular":
				Celular.posar(j._rig, 1.0, j._celular_mano)
			var n := "m_%s_%s" % [caso, cual]
			await _foto(n)
			nombres.append(n)
			j.queue_free()
			await _frames(2)
	GuidoHD.arreglar_mangas = true
	await _hoja(nombres, 2, "manga", 640)
