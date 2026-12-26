class_name ClipsGestos
extends Resource
## Los movimientos de la Universal Animation Library (Quaternius, CC0) ya pasados a nuestras 12 articulaciones.
## Los hace tools/animaciones/pasar_clips.gd; los toca scripts/3d/personajes/gestos_clip.gd.

const POR_FOTO := 51   # 12 giros (x, y, z, w) y dónde está la cadera (x, y, z)

@export var fps := 30.0
@export var clips := {}   ## nombre -> {"dura": segundos, "fotos": cuántas, "datos": PackedFloat32Array}


## Llena giros[12] y devuelve el corrimiento de la cadera (en alturas de cadera; 0 = de pie).
func leer(clip: Dictionary, t: float, giros: Array[Quaternion]) -> Vector3:
	var d: PackedFloat32Array = clip["datos"]
	var f := clampf(t * fps, 0.0, float(clip["fotos"] - 1))
	var a := int(f) * POR_FOTO
	var b := mini(int(f) + 1, int(clip["fotos"]) - 1) * POR_FOTO
	var k := f - int(f)
	for i in 12:
		var j := i * 4
		giros[i] = Quaternion(d[a + j], d[a + j + 1], d[a + j + 2], d[a + j + 3]).slerp(
			Quaternion(d[b + j], d[b + j + 1], d[b + j + 2], d[b + j + 3]), k)
	return Vector3(d[a + 48], d[a + 49], d[a + 50]).lerp(Vector3(d[b + 48], d[b + 49], d[b + 50]), k)
