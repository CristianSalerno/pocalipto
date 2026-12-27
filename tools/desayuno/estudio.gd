extends "res://tools/personajes/vitrina.gd"
## El café en la mano, sin cargar el mundo (DE-01): rápido para ajustar el agarre.
##   QUIETO_MAX=100 tools/capturas_luz/godot_quieto.sh --path . -s res://tools/desayuno/estudio.gd -- estudio CARPETA

const MOMENTOS := {"reposo": [0.0, 0.0, 1.0], "sorbo1": [1.0, 0.4, 0.85], "sorbo3": [1.0, 1.0, 0.25]}


class Dueno extends Node3D:
	var lleva_pistola := false
	var vicioso
	var pose_izq := "vaso"


func _armar() -> void:
	carpeta = OS.get_cmdline_user_args()[1]
	super()


func _estudio() -> void:
	var clase: GDScript = load("res://scripts/3d/vicios/vicioso.gd")
	# tercera persona
	var d := Dueno.new()
	mundo.add_child(d)
	var v = clase.new()
	d.vicioso = v
	v.cafe = true
	v.saca = 1.0
	var rig: Dictionary = PersonajeDetalle.construir(d, {"cuerpo": "gordo"})
	var quieto := {}
	for n in rig:
		if rig[n] is Node3D and is_instance_valid(rig[n]):
			quieto[n] = (rig[n] as Node3D).transform
	await _frames(8)
	for m in MOMENTOS:
		_poner_momento(v, m)
		for i in 25:
			for n in quieto:
				rig[n].transform = quieto[n]
			v.posar(rig, 0.03)
			if i % 5 == 0:
				await process_frame
		for i in 6:  # que los dedos terminen de cerrarse
			await process_frame
		var cab: Vector3 = rig["cabeza"].global_position
		for vista in ["frente", "izq"]:
			var desde: Vector3 = {"frente": Vector3(0.35, 0.05, -1.0), "izq": Vector3(-1.0, 0.05, -0.35)}[vista]
			await _foto_a("est_tp_%s_%s" % [m, vista], cab + desde, cab + Vector3(0, -0.12, 0), 38)
	d.visible = false
	# primera persona
	var fp: Node3D = load("res://scripts/3d/vicios/vicios_fp.gd").new()
	camara.add_child(fp)
	fp.montar(1, {})
	camara.position = Vector3(0, 1.6, 0)
	camara.rotation = Vector3.ZERO
	camara.near = 0.02
	camara.fov = 72.0
	for m in MOMENTOS:
		_poner_momento(v, m)
		for i in 12:
			fp.mover(v, 0.03)
			await process_frame
		await _guardar("est_fp_" + m)


func _poner_momento(v, m: String) -> void:
	v.trago = MOMENTOS[m][0]
	v.empina = MOMENTOS[m][1]
	v.nivel = MOMENTOS[m][2]


func _foto_a(nombre: String, desde: Vector3, a: Vector3, fov: float) -> void:
	camara.fov = fov
	camara.look_at_from_position(desde, a)
	await _guardar(nombre)


func _guardar(nombre: String) -> void:
	await _frames(2)
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	im.save_jpg("%s/%s.jpg" % [carpeta, nombre], 0.9)
	print("FOTO ", nombre)
