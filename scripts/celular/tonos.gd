extends RefCounted
## SONIDOS DEL CELULAR hechos con código (pitidos, no hay archivos de sonido de fuera):
##   timbre (llamada entrante, en bucle) · aviso (mensaje nuevo) · vibracion (zumbido en bucle)
##   tono_llamada (el "tuuu... tuuu..." mientras suena del otro lado) · tecla (clic de una tecla)
##   ocupado (pi-pi-pi: no contestan o no hay señal)
## Se crean una sola vez al cargar (se guardan aquí) y se reutilizan.

const MUESTRAS := 22050

static var _hechos := {}


static func de(nombre: String) -> AudioStreamWAV:
	if not _hechos.has(nombre):
		match nombre:
			"timbre": _hechos[nombre] = timbre()
			"aviso": _hechos[nombre] = aviso()
			"vibracion": _hechos[nombre] = vibracion()
			"tono_llamada": _hechos[nombre] = tono_llamada()
			"ocupado": _hechos[nombre] = ocupado()
			_: _hechos[nombre] = tecla()
	return _hechos[nombre]


## Timbre: una melodía corta de pitidos que sube y baja, y un silencio. En bucle.
static func timbre() -> AudioStreamWAV:
	var notas := [[880.0, 0.12], [1175.0, 0.12], [1319.0, 0.12], [1175.0, 0.12], [880.0, 0.12], [0.0, 0.1],
		[880.0, 0.12], [1175.0, 0.12], [1568.0, 0.24], [0.0, 1.0]]
	return _melodia(notas, true, 0.45, true)


## Aviso de mensaje: dos pitidos.
static func aviso() -> AudioStreamWAV:
	return _melodia([[1319.0, 0.09], [0.0, 0.05], [1760.0, 0.14]], false, 0.4, true)


## Vibración: zumbido grave a golpes (bzz-bzz ... bzz-bzz). En bucle.
static func vibracion() -> AudioStreamWAV:
	var datos := PackedByteArray()
	for tramo in [[0.35, true], [0.15, false], [0.35, true], [0.9, false]]:
		var n := int(MUESTRAS * float(tramo[0]))
		for i in n:
			var t := float(i) / MUESTRAS
			var v := 0.0
			if tramo[1]:
				# Zumbido: 160 Hz muy "cuadrado" con un temblor de 33 Hz (la carcasa contra la mesa)
				v = signf(sin(TAU * 160.0 * t)) * 0.25 * (0.7 + 0.3 * sin(TAU * 33.0 * t))
				v *= minf(1.0, minf(i, n - i) / 200.0)
			_poner(datos, v)
	return _wav(datos, true)


## Tono de llamada (lo que oyes mientras suena el teléfono del otro): 425 Hz, 1 s sí, 3 s no.
static func tono_llamada() -> AudioStreamWAV:
	var datos := PackedByteArray()
	var n := MUESTRAS * 4
	for i in n:
		var t := float(i) / MUESTRAS
		var v := 0.0
		if t < 1.0:
			v = sin(TAU * 425.0 * t) * 0.3 * minf(1.0, minf(i, MUESTRAS - i) / 300.0)
		_poner(datos, v)
	return _wav(datos, true)


## Ocupado / sin respuesta: pi-pi-pi.
static func ocupado() -> AudioStreamWAV:
	return _melodia([[480.0, 0.2], [0.0, 0.2], [480.0, 0.2], [0.0, 0.2], [480.0, 0.2], [0.0, 0.3]], false, 0.3, false)


## Clic de una tecla.
static func tecla() -> AudioStreamWAV:
	return _melodia([[2200.0, 0.025]], false, 0.18, false)


static func _melodia(notas: Array, en_bucle: bool, volumen: float, con_armonico: bool) -> AudioStreamWAV:
	var datos := PackedByteArray()
	for nota in notas:
		var f: float = nota[0]
		var n := int(MUESTRAS * float(nota[1]))
		for i in n:
			var t := float(i) / MUESTRAS
			var v := 0.0
			if f > 0.0:
				v = sin(TAU * f * t)
				if con_armonico:
					v = v * 0.75 + sin(TAU * f * 2.0 * t) * 0.25  # suena más a altavoz chiquito
				v *= volumen * minf(1.0, minf(i, n - i) / 120.0)  # sin chasquidos al empezar y acabar
			_poner(datos, v)
	return _wav(datos, en_bucle)


static func _poner(datos: PackedByteArray, v: float) -> void:
	var s := int(clampf(v, -1.0, 1.0) * 32767.0)
	datos.append(s & 0xFF)
	datos.append((s >> 8) & 0xFF)


static func _wav(datos: PackedByteArray, en_bucle: bool) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = MUESTRAS
	w.stereo = false
	w.data = datos
	if en_bucle:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = datos.size() / 2
	return w
