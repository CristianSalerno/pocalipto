class_name RasgosCara
extends RefCounted
## Deforma una cara ya hecha: nariz, orejas, mentón, boca, ojos y cachetes, cada uno por su lado. Con seis caras de base
## y estos rasgos salen miles distintas sin modelar ninguna más. Todo es sumar "bultos" suaves a los vértices.
## Puede correr en otro hilo: no toca la escena.

const Catalogo := preload("res://datos/personajes/catalogo.gd")
## Dónde está cada cosa en la UV de la cabeza (igual en todas las caras). x negativo = v < 0.5
const PUNTOS := {"nariz": Vector2(0.65, 0.5), "puente": Vector2(0.57, 0.5), "boca": Vector2(0.77, 0.5), "menton": Vector2(0.87, 0.5),
	"bajo_nariz": Vector2(0.705, 0.5), "ojo_a": Vector2(0.565, 0.457), "ojo_b": Vector2(0.565, 0.543),
	"cachete_a": Vector2(0.71, 0.385), "cachete_b": Vector2(0.71, 0.615), "oreja_a": Vector2(0.565, 0.25), "oreja_b": Vector2(0.565, 0.75)}


## La forma nueva: [{"v", "n"} de la piel, {"v"} de los ojos], igual que las que trae la cabeza.
static func hacer(cabeza: PiezaPersonaje, base: String, numeros: String) -> Array:
	var cual := {}
	for i in Catalogo.RASGOS_CARA.size():
		var lugar: String = Catalogo.RASGOS_CARA[i]
		var opciones: Array = Catalogo.OPCIONES[lugar]
		var n := int(numeros.substr(i, 1)) if i < numeros.length() else 0
		cual[lugar] = opciones[n][0] if n < opciones.size() else ""
	var a: Array = cabeza.partes[0]["arreglos"]
	var antes := cabeza.vertices(0, base)
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var p := {}
	for nombre in PUNTOS:
		var mejor := 0
		for i in uv.size():
			if uv[i].distance_squared_to(PUNTOS[nombre]) < uv[mejor].distance_squared_to(PUNTOS[nombre]):
				mejor = i
		p[nombre] = antes[mejor]
	var despues := antes.duplicate()
	for i in despues.size():
		despues[i] += _mover(antes[i], p, cual)
	var forma: Array = cabeza.formas.get(base, [])
	var ojos_v: PackedVector3Array = cabeza.partes[1]["arreglos"][Mesh.ARRAY_VERTEX]
	var ojos := cabeza.vertices(1, base).duplicate()
	for i in ojos.size():
		# El globo entero se mueve igual que la piel que lo rodea
		var lado := "ojo_a" if ojos[i].x < 0.0 else "ojo_b"
		ojos[i] += _ojos(p[lado], p, cual["forma_ojos"], true) - ojos_v[i]
	var n_base: PackedVector3Array = forma[0]["n"] if not forma.is_empty() and forma[0].has("n") else a[Mesh.ARRAY_NORMAL]
	var n := _normales(antes, despues, n_base, a[Mesh.ARRAY_INDEX])
	var v_piel: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in despues.size():
		despues[i] -= v_piel[i]
	return [{"v": despues, "n": n}, {"v": ojos}]


static func _g(d: Vector3, r: float) -> float:
	return exp(-d.length_squared() / (r * r))


static func _mover(v: Vector3, p: Dictionary, cual: Dictionary) -> Vector3:
	var m := Vector3.ZERO
	var s := signf(v.x)
	var nariz: Vector3 = p["nariz"]
	var d := v - nariz
	var g := _g(d, 0.020)
	match cual["nariz"]:
		"papa":
			m += Vector3(d.x * 0.75, d.y * 0.35, -0.007) * _g(d, 0.024)
		"larga":
			m += Vector3(0.0, -0.006, -0.024) * _g(d, 0.019)
		"ganchuda":
			m += Vector3(0.0, 0.0, -0.013) * _g(v - p["puente"].lerp(nariz, 0.45), 0.017) + Vector3(0.0, -0.012, -0.004) * _g(d, 0.015)
		"chata":
			m += Vector3(d.x * 0.6, 0.002, 0.013) * _g(d, 0.022)
		"torcida":
			m += Vector3(0.011, 0.0, -0.002) * g + Vector3(-0.007, 0.0, -0.004) * _g(v - p["puente"].lerp(nariz, 0.4), 0.014)
	var oreja: Vector3 = p["oreja_a"] if v.x < 0.0 else p["oreja_b"]
	var o := v - Vector3(s * 0.076, oreja.y, oreja.z)
	var en_oreja := smoothstep(0.070, 0.084, absf(v.x)) * exp(-(o.y * o.y + o.z * o.z) / (0.045 * 0.045))
	match cual["orejas"]:
		"grandes": m += Vector3(o.x * 0.35, o.y * 0.55 + 0.004, o.z * 0.5) * en_oreja
		"voladoras": m += Vector3(s * 0.020, o.y * 0.35, -0.006 + o.z * 0.1) * en_oreja
		"chicas": m += Vector3(o.x * -0.25, o.y * -0.38, o.z * -0.35) * en_oreja
	var c: Vector3 = v - p["menton"]
	match cual["menton"]:
		"hundido": m += Vector3(0.0, 0.006, 0.020) * _g(c, 0.036)
		"largo": m += Vector3(0.0, -0.022, -0.008) * _g(c, 0.038)
		"ancho": m += Vector3(signf(c.x) * 0.016 * smoothstep(0.0, 0.03, absf(c.x)), -0.004, -0.004) * _g(Vector3(c.x * 0.6, c.y, c.z), 0.040)
	var b: Vector3 = v - p["boca"]
	match cual["boca"]:
		"carnosa": m += Vector3(0.0, b.y * 0.55, -0.0075) * _g(Vector3(b.x * 0.6, b.y, b.z), 0.016)
		"finita": m += Vector3(b.x * 0.12, b.y * -0.35, 0.004) * _g(Vector3(b.x * 0.55, b.y, b.z), 0.016)
		"torcida": m += Vector3(0.004, b.x * 0.42, 0.0) * _g(Vector3(b.x * 0.7, b.y, b.z), 0.024)
		"trompa": m += Vector3(b.x * -0.28, 0.0, -0.013) * _g(b, 0.021)
	var k: Vector3 = v - (p["cachete_a"] if v.x < 0.0 else p["cachete_b"])
	match cual["cachetes"]:
		"inflados": m += Vector3(s * 0.013, -0.003, -0.009) * _g(k, 0.034)
		"hundidos": m += Vector3(s * -0.009, 0.0, 0.007) * _g(k, 0.026)
	return m + _ojos(v, p, cual["forma_ojos"], false)


## Ojos y párpados. globo: el punto es del ojo (va entero, sin apagarse con la distancia).
static func _ojos(v: Vector3, p: Dictionary, cual: String, globo: bool) -> Vector3:
	if cual == "":
		return Vector3.ZERO
	var d: Vector3 = v - (p["ojo_a"] if v.x < 0.0 else p["ojo_b"])
	var s := signf(v.x)
	var g := 1.0 if globo else minf(1.0, 1.35 * exp(-pow(d.length() / 0.024, 4.0)) + 0.0)
	# (en el medio de la cara los dos lados se encuentran: ahí no se mueve nada, si no se rompe el puente)
	var medio := 1.0 if globo else smoothstep(0.0, 0.010, absf(v.x))
	match cual:
		"juntos": return Vector3(s * -0.0055, 0.0, 0.0) * g * medio
		"separados": return Vector3(s * 0.0085, 0.0, 0.0015) * g * medio
		"saltones": return Vector3(0.0, 0.0, -0.0065 if globo else -0.0050) * g
		"caidos": return Vector3.ZERO if globo else Vector3(0.0, -0.0035 - s * d.x * 0.32, -0.0005) * g
	return Vector3.ZERO


## Las normales de la cara (hechas en Blender) más lo que cambió al deformarla. Los vértices repetidos en las costuras van juntos.
static func _normales(antes: PackedVector3Array, despues: PackedVector3Array, n: PackedVector3Array, idx: PackedInt32Array) -> PackedVector3Array:
	var de := PackedInt32Array()
	de.resize(antes.size())
	var primero := {}
	for i in antes.size():
		var clave := Vector3i((antes[i] * 20000.0).round())
		if not primero.has(clave):
			primero[clave] = i
		de[i] = primero[clave]
	var a := PackedVector3Array()
	var b := PackedVector3Array()
	a.resize(antes.size())
	b.resize(antes.size())
	for t in range(0, idx.size(), 3):
		var x := idx[t]
		var y := idx[t + 1]
		var z := idx[t + 2]
		var na := (antes[z] - antes[x]).cross(antes[y] - antes[x])
		var nb := (despues[z] - despues[x]).cross(despues[y] - despues[x])
		for i in [de[x], de[y], de[z]]:
			a[i] += na
			b[i] += nb
	var s := n.duplicate()
	for i in s.size():
		s[i] = (n[i] + b[de[i]].normalized() - a[de[i]].normalized()).normalized()
	return s
