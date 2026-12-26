## Sonidos hechos por código para probar la voz SIN abrir nunca el micrófono.
extends RefCounted


## "Voz": zumbido de 140 Hz con armónicos, a golpes de sílaba. Bucle de 2 s a 48 kHz.
static func habla(fuerza := 0.5) -> AudioStreamWAV:
	return _wav(func(t: float) -> float:
		var x := 0.0
		for k in range(1, 9):
			x += sin(TAU * 140.0 * k * t) / k
		return x * 0.5 * fuerza * (0.35 + 0.65 * absf(sin(TAU * 2.0 * t))))


static func tono(hz := 440.0, fuerza := 0.4) -> AudioStreamWAV:
	return _wav(func(t: float) -> float: return sin(TAU * hz * t) * fuerza)


static func _wav(f: Callable) -> AudioStreamWAV:
	var n := 96000
	var b := PackedByteArray()
	b.resize(n * 2)
	for i in n:
		b.encode_s16(i * 2, int(clampf(f.call(i / 48000.0), -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 48000
	w.data = b
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = n
	return w
