extends "res://tools/personajes/vitrina.gd"
## Fumar, sin cargar el mundo (CI-01): rápido para ajustar el agarre y los gestos.
##   QUIETO_MAX=100 tools/capturas_luz/godot_quieto.sh --path . -s res://tools/cigarros/estudio.gd -- estudio CARPETA [tp] [fp] [viejo]
## Cada foto es un instante del gesto de verdad: el reloj corre desde el principio, como en el juego.

const PASO := 1.0 / 30.0
const MOMENTOS := [["reposo", "", 0.0], ["enc1", "enc", 0.45], ["enc2", "enc", 1.1], ["enc3", "enc", 1.6], ["enc4", "enc", 2.0], ["enc5", "enc", 2.35],
	["cal1", "cal", 0.3], ["cal2", "cal", 1.0], ["cal3", "cal", 1.75]]


class Dueno extends Node3D:
	var lleva_pistola := false
	var vicioso
	var pose_izq := "cigarro"


var clase: GDScript


func _armar() -> void:
	carpeta = OS.get_cmdline_user_args()[1]
	super()


func _estudio() -> void:
	clase = load("res://scripts/3d/vicios/vicioso.gd")
	var args := OS.get_cmdline_user_args()
	if "humo" in args:
		await _con_humo()
		return
	if "humofp" in args:
		await _con_humo_fp()
		return
	if "tp" in args or not "fp" in args:
		await _tercera()
	if "fp" in args or not "tp" in args:
		await _primera()


func _nuevo() -> Variant:
	var v = clase.new()
	v.es_jugador = true
	v.fuma = true
	v.brasa = 0.35
	v.porte = 1.0
	return v


func _gesto(v, cual: String, t: float) -> void:
	if cual == "enc":
		clase.gesto_encender(v, t)
	elif cual == "cal":
		clase.gesto_calada(v, t)


func _tercera() -> void:
	var d := Dueno.new()
	mundo.add_child(d)
	var v = _nuevo()
	d.vicioso = v
	var rig: Dictionary = PersonajeDetalle.construir(d, {"cuerpo": "gordo"})
	var quieto := {}
	for n in rig:
		if rig[n] is Node3D and is_instance_valid(rig[n]):
			quieto[n] = (rig[n] as Node3D).transform
	await _frames(8)
	var brazo = rig["personaje"].brazo_izq
	for mo in MOMENTOS:
		var fin: float = mo[2]
		var pasos := maxi(int(fin / PASO), 30)
		for i in pasos + 1:
			for n in quieto:
				rig[n].transform = quieto[n]
			if mo[1] != "":
				_gesto(v, mo[1], fin - (pasos - i) * PASO)
			v.posar(rig, PASO)
			if i % 3 == 0:
				await process_frame
		await _frames(3)
		if mo[0] == "reposo":
			for h in ["Pulgar0", "Pulgar2", "Indice0", "Indice1", "Indice2", "Indice3", "Medio1", "Medio2", "Medio3", "Anular2", "Menique2"]:
				print(h, " ", brazo.hueso_en_muneca(h).origin.snapped(Vector3.ONE * 0.001), " dir ", brazo.hueso_en_muneca(h).basis.y.snapped(Vector3.ONE * 0.01))
			print("codo ", rig["codo_izq"].position, " hombro ", rig["hombro_izq"].position, " mano ", rig.get("mano_izq"))
		var cab: Vector3 = rig["cabeza"].global_position
		await _foto_a("tp_%s_1frente" % mo[0], cab + Vector3(0.3, 0.05, -1.05), cab + Vector3(0, -0.14, 0), 40)
		await _foto_a("tp_%s_2izq" % mo[0], cab + Vector3(-1.0, 0.05, -0.45), cab + Vector3(0, -0.14, 0), 40)
		var c: Vector3 = v.cigarro.global_position
		await _foto_a("tp_%s_3cerca" % mo[0], c + Vector3(-0.16, 0.1, -0.36), c, 40)
	d.visible = false


func _primera() -> void:
	var v = _nuevo()
	var fp: Node3D = load("res://scripts/3d/vicios/vicios_fp.gd").new()
	camara.add_child(fp)
	fp.montar(1, {})
	camara.position = Vector3(0, 1.6, 0)
	camara.rotation = Vector3.ZERO
	camara.near = 0.02
	camara.fov = 72.0
	for mo in MOMENTOS:
		var fin: float = mo[2]
		var pasos := maxi(int(fin / PASO), 30)
		for i in pasos + 1:
			if mo[1] != "":
				_gesto(v, mo[1], fin - (pasos - i) * PASO)
			fp.mover(v, PASO)
			if i % 3 == 0:
				await process_frame
		await _guardar("fp_" + mo[0])


func _foto_a(nombre: String, desde: Vector3, a: Vector3, fov: float) -> void:
	camara.fov = fov
	camara.look_at_from_position(desde, a)
	await _guardar(nombre)


func _guardar(nombre: String) -> void:
	await _frames(2)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [carpeta, nombre], 0.9)


## El gesto entero con su humo, a 30 fotogramas por segundo del reloj del gesto (parte "humo").
func _con_humo() -> void:
	var d := Dueno.new()
	mundo.add_child(d)
	var v = _nuevo()
	d.vicioso = v
	var rig: Dictionary = PersonajeDetalle.construir(d, {"cuerpo": "gordo"})
	var quieto := {}
	for n in rig:
		if rig[n] is Node3D and is_instance_valid(rig[n]):
			quieto[n] = (rig[n] as Node3D).transform
	var humo: Node3D = load("res://scripts/3d/vicios/humo_cigarro.gd").new()
	mundo.add_child(humo)
	humo.set_process(false)
	await _frames(8)
	Engine.max_fps = 30
	var cab: Node3D = rig["cabeza"]
	var frente := Vector3(0, 0, -1)
	var boca := func(): return [cab.global_position + frente * 0.17 + Vector3(0, -0.06, 0), frente]
	var echo := false
	var pasos := int(7.0 / PASO)
	for i in pasos:
		var t: float = i * PASO - 3.0
		for n in quieto:
			rig[n].transform = quieto[n]
		if t >= 0.0 and t < clase.T_CALADA:
			_gesto(v, "cal", t)
		v.posar(rig, PASO)
		humo.punta = v.cigarro.global_transform * clase.punta_en(v.cigarro) if v.cigarro else null
		humo.fuerza = v.brasa
		humo._process(PASO)
		if t > 1.62 and not echo:
			echo = true
			humo.echar(boca, 1.0)
		if i == 88 or (t > 0.0 and i % 15 == 0):
			for q: Array in [["mano", v.cigarro.global_position + Vector3(-0.45, 0.2, -0.55), v.cigarro.global_position + Vector3(0, 0.12, 0), 38.0]]:
				camara.fov = q[3]
				camara.look_at_from_position(q[1], q[2])
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg("%s/h_%s_%02d.jpg" % [carpeta, q[0], i / 15], 0.9)
		else:
			await process_frame


## Lo mismo visto con los ojos de Guido: encender, bajar, una calada y soltar el humo (parte "humofp").
func _con_humo_fp() -> void:
	var v = _nuevo()
	var fp: Node3D = load("res://scripts/3d/vicios/vicios_fp.gd").new()
	camara.position = Vector3(0, 1.6, 0)
	camara.rotation = Vector3.ZERO
	camara.near = 0.02
	camara.fov = 72.0
	camara.add_child(fp)
	fp.montar(1, {})
	var humo: Node3D = load("res://scripts/3d/vicios/humo_cigarro.gd").new()
	mundo.add_child(humo)
	humo.set_process(false)
	await _frames(8)
	Engine.max_fps = 30
	var boca := func(): return [camara.global_position + Vector3(0, -0.09, -0.12), Vector3(0, 0, -1)]
	var calada: float = clase.T_ENCENDER + 2.2
	var echo := false
	for i in int((calada + clase.T_CALADA + 2.0) / PASO):
		var t: float = i * PASO
		if t < clase.T_ENCENDER:
			_gesto(v, "enc", t)
		elif t >= calada and t < calada + clase.T_CALADA:
			_gesto(v, "cal", t - calada)
		fp.mover(v, PASO)
		humo.punta = fp.cigarro.global_transform * clase.punta_en(fp.cigarro) if fp.cigarro.visible and t > 1.8 else null
		humo.fuerza = v.brasa
		humo._process(PASO)
		if t > calada + 1.62 and not echo:
			echo = true
			humo.echar(boca, 1.0)
		await process_frame
		if i % 15 == 0:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/hfp_%02d.jpg" % [carpeta, i / 15], 0.9)
