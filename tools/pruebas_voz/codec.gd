extends SceneTree
## Prueba rápida del códec, de la cola y de la privacidad, sin red ni mundo:
##   godot --headless --path . -s tools/pruebas_voz/codec.gd

const Codec = preload("res://scripts/red/voz_codec.gd")
const Oido = preload("res://scripts/red/voz_oido.gd")
var fallos := 0
var n := 0


func _ok(si: bool, que: String) -> void:
	print(("  ok    " if si else "  FALLA ") + que)
	fallos += 0 if si else 1


func _process(_d: float) -> bool:
	n += 1
	if n == 2:
		_todo()
		print("CODEC: TODO BIEN" if fallos == 0 else "CODEC: FALLOS %d" % fallos)
		quit(mini(fallos, 1))
	return false


func _trozo(k: int) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	for i in Codec.TROZO:
		var t := float(k * Codec.TROZO + i) / Codec.MUESTRAS_S
		s.append(0.3 * sin(TAU * 220.0 * t) + 0.15 * sin(TAU * 900.0 * t))
	return s


func _todo() -> void:
	var c := Codec.new()
	var senal := 0.0
	var error := 0.0
	var paquetes: Array[PackedByteArray] = []
	var t0 := Time.get_ticks_usec()
	for k in 50:
		paquetes.append(c.codificar(_trozo(k), k, 1))
	var t1 := Time.get_ticks_usec()
	for k in 50:
		var a := _trozo(k)
		var b := Codec.decodificar(paquetes[k])
		if k > 0:
			for i in a.size():
				senal += a[i] * a[i]
				error += (a[i] - b[i]) ** 2
	var db := 10.0 * log(senal / error) / log(10.0)
	_ok(db > 20.0, "el códec conserva el sonido (señal/ruido %.1f dB)" % db)
	_ok(paquetes[0].size() == 328, "paquete de %d bytes: %.1f KB/s por oyente" % [paquetes[0].size(), 25 * 328 / 1024.0])
	print("  (codificar 2 s, con generar la señal: %.1f ms)" % ((t1 - t0) / 1000.0))
	_ok(not Codec.vale(PackedByteArray([1, 2, 3])), "un paquete de otro tamaño se rechaza")
	var malo := paquetes[0].duplicate()
	malo[5] = 200
	_ok(not Codec.vale(malo), "un paquete con el índice imposible se rechaza")

	# La cola: desordenados y con pérdidas
	var o := Oido.new()
	root.add_child(o)
	for k in [1, 0, 2, 4, 5, 3, 6, 9, 10, 11, 12]:
		o.recibir(paquetes[k])
		o.avanzar(0.036)
	for i in 20:
		o.avanzar(0.04)
	_ok(o.recibidos == 11, "la cola recibe todo")
	_ok(o.perdidos >= 2 and o.perdidos <= 4, "los que faltan se tapan (%d) sin cortar" % o.perdidos)
	_ok(not o.hablando, "al callarse, deja de contar como que habla")
	o.recibir(paquetes[20])
	o.recibir(paquetes[21])
	o.avanzar(0.02)
	_ok(o.hablando and o._delante <= Oido.RETRASO_MAXIMO + 0.05, "vuelve a hablar; retraso %.2f s" % o._delante)
	for k in range(22, 45):
		o.recibir(paquetes[k])
	for i in 10:
		o.avanzar(0.001)
	_ok(o._cola.size() <= Oido.COLA_MAXIMA and o._delante < 0.3, "un atasco no acumula retraso (%.2f s, cola %d)" % [o._delante, o._cola.size()])
	_ok(Oido.parte_cortada(4) == 0.0 and Oido.parte_cortada(1) > Oido.parte_cortada(2), "con menos rayitas se corta más")

	# Privacidad
	var voz: Node = root.get_node("Red").extra.voz
	var aj = root.get_node("Ajustes")
	_ok(load("res://scripts/ajustes.gd").new().voz_activa == false, "el micrófono viene apagado de fábrica")
	_ok(not voz.motor_listo(), "el motor arranca sin permiso de micrófono")
	aj.voz_activa = true
	_ok(not voz._abrir_entrada() and not voz.microfono_abierto(), "en las pruebas el micrófono de verdad no se abre")
	aj.voz_activa = false
	var f := "user://voz_motor_prueba.cfg"
	voz.preparar_motor(true, f)
	var cfg := ConfigFile.new()
	_ok(cfg.load(f) == OK and cfg.get_value("audio", "driver/enable_input") == true, "encenderlo deja el permiso para el próximo arranque")
	voz.preparar_motor(false, f)
	cfg.load(f)
	_ok(cfg.get_value("audio", "driver/enable_input") == false, "apagarlo lo quita")
	DirAccess.remove_absolute(f)
	var hay := InputMap.has_action("hablar") and InputMap.action_get_events("hablar").size() > 0
	_ok(hay, "la tecla de hablar existe (%s)" % voz.tecla())
	o.free()
