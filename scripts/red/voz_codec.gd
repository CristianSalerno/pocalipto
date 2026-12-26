## CÓDEC DE LA VOZ (P3-85): encoge el sonido para mandarlo por la red. Es ADPCM de tipo IMA: en vez de mandar cada
## muestra (16 bits) manda cuánto cambió respecto de la anterior (4 bits), o sea 4 veces menos.
## Voz a 16.000 muestras por segundo, en trozos de 40 ms: 25 paquetes por segundo de 328 bytes (unos 8 KB/s).
## Cada paquete lleva su propio punto de partida: si se pierde uno, el siguiente se entiende igual.
extends RefCounted

const MUESTRAS_S := 16000
const TROZO := 640  # muestras por paquete (40 ms)
## Cabecera: número de paquete (4), banderas (1), índice de paso (1) y muestra de partida (2)
const CABECERA := 8
const BYTES := CABECERA + TROZO / 2

const PASOS: Array[int] = [7, 8, 9, 10, 11, 12, 13, 14, 16, 17, 19, 21, 23, 25, 28, 31, 34, 37, 41, 45, 50, 55, 60, 66,
	73, 80, 88, 97, 107, 118, 130, 143, 157, 173, 190, 209, 230, 253, 279, 307, 337, 371, 408, 449, 494, 544, 598, 658,
	724, 796, 876, 963, 1060, 1166, 1282, 1411, 1552, 1707, 1878, 2066, 2272, 2499, 2749, 3024, 3327, 3660, 4026, 4428,
	4871, 5358, 5894, 6484, 7132, 7845, 8630, 9493, 10442, 11487, 12635, 13899, 15289, 16818, 18500, 20350, 22385,
	24623, 27086, 29794, 32767]
const CAMBIO: Array[int] = [-1, -1, -1, -1, 2, 4, 6, 8]

var _previo := 0  # por dónde va quien codifica
var _indice := 0


## De TROZO muestras (-1 a 1) a un paquete listo para mandar.
func codificar(muestras: PackedFloat32Array, numero: int, banderas: int) -> PackedByteArray:
	var p := PackedByteArray()
	p.resize(BYTES)
	p.encode_u32(0, numero)
	p[4] = banderas
	p[5] = _indice
	p.encode_s16(6, _previo)
	var previo := _previo
	var indice := _indice
	for i in TROZO:
		var paso := PASOS[indice]
		var dif := int(clampf(muestras[i], -1.0, 1.0) * 32767.0) - previo
		var c := 0
		if dif < 0:
			c = 8
			dif = -dif
		var suma := paso >> 3
		if dif >= paso:
			c |= 4
			dif -= paso
			suma += paso
		paso >>= 1
		if dif >= paso:
			c |= 2
			dif -= paso
			suma += paso
		paso >>= 1
		if dif >= paso:
			c |= 1
			suma += paso
		previo = clampi(previo - suma if c & 8 else previo + suma, -32768, 32767)
		indice = clampi(indice + CAMBIO[c & 7], 0, 88)
		if i & 1:
			p[CABECERA + (i >> 1)] |= c << 4
		else:
			p[CABECERA + (i >> 1)] = c
	_previo = previo
	_indice = indice
	return p


## ¿Tiene pinta de paquete nuestro? (lo que llega por la red nunca se da por bueno)
static func vale(p: PackedByteArray) -> bool:
	return p.size() == BYTES and p[5] <= 88


static func numero(p: PackedByteArray) -> int:
	return p.decode_u32(0)


static func banderas(p: PackedByteArray) -> int:
	return p[4]


static func decodificar(p: PackedByteArray) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(TROZO)
	var previo := p.decode_s16(6)
	var indice: int = p[5]
	for i in TROZO:
		var b: int = p[CABECERA + (i >> 1)]
		var c := (b >> 4) if i & 1 else (b & 15)
		var paso := PASOS[indice]
		var suma := paso >> 3
		if c & 4:
			suma += paso
		if c & 2:
			suma += paso >> 1
		if c & 1:
			suma += paso >> 2
		previo = clampi(previo - suma if c & 8 else previo + suma, -32768, 32767)
		indice = clampi(indice + CAMBIO[c & 7], 0, 88)
		s[i] = previo / 32768.0
	return s


## Fuerza media de un trozo (0 a 1). Con una muestra de cada cuatro alcanza.
static func nivel(s: PackedFloat32Array) -> float:
	if s.is_empty():
		return 0.0
	var suma := 0.0
	var n := 0
	for i in range(0, s.size(), 4):
		suma += s[i] * s[i]
		n += 1
	return sqrt(suma / n)
