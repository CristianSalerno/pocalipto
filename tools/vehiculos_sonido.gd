extends SceneTree
## Comprueba el sonido de los vehículos sin escucharlo (VR-01): maneja 12 segundos en tiempo real (ralentí 1,5 s, a fondo
## 7 s, suelta 1,5 s, frena 2 s), graba lo que sale del canal a carpeta/<clave>.wav y apunta las vueltas en <clave>.txt.
##   godot --headless --path . --audio-driver Dummy -s res://tools/vehiculos_sonido.gd -- carpeta [viejo] clave
var mundo: Node3D


func _initialize() -> void:
	var a := Array(OS.get_cmdline_user_args())
	mundo = Node3D.new()
	root.add_child(mundo)
	await process_frame
	var fisica := root.get_node("Fisica")
	if a.has("viejo"):
		a.erase("viejo")
		fisica.activas["vr_sonido"] = false
	var clave: String = a[1]
	var oido := AudioListener3D.new()
	mundo.add_child(oido)
	oido.make_current()
	# Godot solo reparte sonido 3D si hay alguna cámara, aunque el oído sea otro nodo.
	var camara := Camera3D.new()
	mundo.add_child(camara)
	camara.make_current()
	var v = load("res://scripts/3d/vehiculo_3d.gd").new()
	v.modelo = clave
	mundo.add_child(v)
	v.set_physics_process(false)
	v.conducido = true
	v.motor_encendido = true
	v.salud = v.vida_max
	v.energia = v.energia_max
	for p in v.partes:
		v.partes[p] = true
	v._crear_sonidos()
	await process_frame
	var graba := AudioEffectRecord.new()
	AudioServer.add_bus_effect(AudioServer.get_bus_index(v.CANAL), graba)
	graba.set_recording_active(true)
	var salida := FileAccess.open("%s/%s.txt" % [a[0], clave], FileAccess.WRITE)
	var t := 0.0
	var antes := Time.get_ticks_usec()
	while t < 12.0:
		await process_frame
		var ahora := Time.get_ticks_usec()
		var dt := minf((ahora - antes) / 1e6, 0.05)
		t += (ahora - antes) / 1e6
		antes = ahora
		v.gas = 0.0 if t < 1.5 else (1.0 if t < 8.5 else (0.0 if t < 10.0 else -1.0))
		if v.gas < 0.0 and v.velocidad < 0.5:
			v.gas = 0.0
		v.giro_pedido = 0.0
		v._mover(dt)
		oido.global_position = v.global_position + Vector3(0, 2.5, 6)
		salida.store_line("%.3f %.1f %d %.1f" % [t, v.sonido._rpm if v.sonido else 0.0, v.marcha, v.velocidad * 3.6])
	graba.set_recording_active(false)
	graba.get_recording().save_to_wav("%s/%s.wav" % [a[0], clave])
	quit()
