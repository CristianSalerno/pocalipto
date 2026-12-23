extends SkeletonModifier3D
## Vida por encima de la animación: cabeza que mira, cola, orejas, boca, lengua, párpados y respiración.
## Los ejes de aquí son los del animal: X = cabecear, Y = girar, Z = ladear. (Los huesos vienen de Blender,
## con Y hacia adelante y Z hacia arriba: EJES pasa de unos a otros.)
const EJES := Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))

var mira: Variant = null  # Vector3 al que mira, o null
var fuerza_mira := 1.0
var cola := 0.0  # 0 quieta .. 1 contentísimo
var cola_alta := 0.0  # -1 entre las patas .. 1 levantada
var jadeo := 0.0  # 0..1 boca abierta y lengua afuera
var boca := 0.0  # 0..1 abierta (ladrar, hablar)
var orejas := 0.0  # -1 hacia atrás (miedo) .. 1 hacia adelante (atento)
var ojos_cerrados := 0.0
var triste := 0.0  # cabeza baja
var ladeo := 0.0  # ladea la cabeza (curioso)
var renguea := 0.0  # infectados: cuerpo torcido y sacudidas
var _m: Node3D
var _h := {}
var _t := 0.0
var _hacia := Vector3.FORWARD
var _peso := 0.0
var _frente := Vector3.FORWARD
var _s := {"cola": 0.0, "cola_alta": 0.0, "jadeo": 0.0, "orejas": 0.0, "triste": 0.0, "ladeo": 0.0}
var _parpadeo := 2.0
var _fase := 0.0
var _boca_giro := 0.3
var _ejes := {}


func preparar(m: Node3D) -> void:
	_m = m
	_t = randf() * 20.0
	_fase = randf() * TAU
	for i in m.esqueleto.get_bone_count():
		_h[m.esqueleto.get_bone_name(i)] = i
	_boca_giro = float(m.medidas.get("boca", 0.3))
	var og := float(m.medidas.get("ojo_giro", 0.5))
	var cg := float(m.medidas.get("cabeza_giro", 0.0))
	_frente = EJES * (Basis(Vector3.RIGHT, cg) * Vector3.FORWARD)
	_ejes = {"i": (Basis(Vector3.RIGHT, cg) * Basis(Vector3.UP, og) * Vector3.RIGHT).normalized(),
		"d": (Basis(Vector3.RIGHT, cg) * Basis(Vector3.UP, -og) * Vector3.RIGHT).normalized()}


func _gira(sk: Skeleton3D, hueso: String, eje: Vector3, a: float) -> void:
	if absf(a) < 0.0005 or not _h.has(hueso):
		return
	var i: int = _h[hueso]
	sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i) * Quaternion(EJES * eje, a))


## Reparte el giro entre el cuello y la cabeza, con tope (no es una lechuza) y sin saltos.
func _mirar(sk: Skeleton3D, delta: float) -> void:
	if not _h.has("cabeza"):
		return
	var cab: Transform3D = sk.get_bone_global_pose(_h["cabeza"])
	var frente := (cab.basis.orthonormalized() * _frente).normalized()
	var quiere := 0.0
	if mira != null:
		var d: Vector3 = sk.global_transform.affine_inverse() * (mira as Vector3) - cab.origin
		if d.length() > 0.05 and d.normalized().z < 0.55:
			d = d.normalized()
			_hacia = d if _peso < 0.02 else _hacia.lerp(d, 1.0 - exp(-7.0 * delta)).normalized()
			quiere = fuerza_mira
	_peso = lerpf(_peso, quiere, 1.0 - exp(-5.0 * delta))
	if _peso < 0.01 or frente.dot(_hacia) > 0.9999 or frente.dot(_hacia) < -0.98:
		return
	# Primero de lado y después de arriba a abajo, para no ladear la cabeza
	var lado := wrapf(atan2(-_hacia.x, -_hacia.z) - atan2(-frente.x, -frente.z), -PI, PI)
	var alto := asin(clampf(_hacia.y, -1, 1)) - asin(clampf(frente.y, -1, 1))
	lado = clampf(lado, -1.25, 1.25) * _peso
	var tope := 0.8 if float(_m.medidas.get("cabeza_giro", 0.0)) > -0.4 else 0.35
	alto = clampf(alto, -tope, tope) * _peso
	for par in [["cuello", 0.28], ["cuello2", 0.27], ["cabeza", 0.45]]:
		if not _h.has(par[0]):
			continue
		var i: int = _h[par[0]]
		var g := sk.get_bone_global_pose(i)
		var f := (sk.get_bone_global_pose(_h["cabeza"]).basis.orthonormalized() * _frente)
		var eje := Vector3(-f.z, 0, f.x)
		if eje.length() < 0.05:
			continue
		var q := Basis(Vector3.UP, lado * par[1]) * Basis(eje.normalized(), alto * par[1])
		var padre := sk.get_bone_parent(i)
		var gp := sk.get_bone_global_pose(padre).basis.orthonormalized() if padre >= 0 else Basis.IDENTITY
		sk.set_bone_pose_rotation(i, (gp.inverse() * q * g.basis.orthonormalized()).get_rotation_quaternion())


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or _m == null:
		return
	_t += delta
	var k := 1.0 - exp(-7.0 * delta)
	for n in _s:
		_s[n] = lerpf(_s[n], get(n), k)
	# --- triste (cabeza baja) y mirar algo: gira hacia allí desde donde la deje la animación
	_gira(sk, "cuello", Vector3.RIGHT, -_s.triste * 0.30)
	_gira(sk, "cabeza", Vector3.RIGHT, -_s.triste * 0.22)
	_mirar(sk, delta)
	_gira(sk, "cabeza", Vector3.BACK, _s.ladeo * 0.42 + sin(_t * 0.7 + _fase) * 0.02)
	# --- cola
	if _h.has("cola2"):
		var vaiven: float = sin(_t * lerpf(2.0, 17.0, _s.cola)) * lerpf(0.05, 0.62, _s.cola)
		_gira(sk, "cola1", Vector3.UP, vaiven)
		_gira(sk, "cola2", Vector3.UP, vaiven * 0.6)
		_gira(sk, "cola3", Vector3.UP, sin(_t * lerpf(2.0, 17.0, _s.cola) - 0.9) * lerpf(0.05, 0.5, _s.cola))
		_gira(sk, "cola1", Vector3.RIGHT, -_s.cola_alta * 0.55)
		if _s.cola_alta < 0.0:
			_gira(sk, "cola2", Vector3.RIGHT, -_s.cola_alta * 0.5)
		# el culo acompaña
		_gira(sk, "cadera", Vector3.UP, vaiven * 0.10 * _s.cola)
		_gira(sk, "lomo", Vector3.UP, -vaiven * 0.10 * _s.cola)
	elif _h.has("cola1"):
		_gira(sk, "cola1", Vector3.UP, sin(_t * 1.7 + _fase) * 0.06)
	# --- orejas: se mueven solas de vez en cuando
	var tic := maxf(0.0, sin(_t * 0.9 + _fase) - 0.93) * 14.0
	for l in ["i", "d"]:
		var s := 1.0 if l == "i" else -1.0
		_gira(sk, "oreja_" + l, Vector3.RIGHT, -_s.orejas * 0.35 + sin(_t * 26.0) * tic * 0.14)
		_gira(sk, "oreja_" + l, Vector3.BACK, s * minf(_s.orejas, 0.0) * -0.5)
	# --- boca y lengua
	var abre: float = maxf(boca, _s.jadeo * (0.62 + 0.13 * sin(_t * 19.0)))
	_gira(sk, "mandibula", Vector3.RIGHT, -_boca_giro * abre)
	if _s.jadeo > 0.05:
		_gira(sk, "lengua", Vector3.RIGHT, _s.jadeo * (0.10 + 0.10 * sin(_t * 19.0 + 0.6)))
		_gira(sk, "lengua2", Vector3.RIGHT, _s.jadeo * (-0.45 + 0.12 * sin(_t * 19.0 + 0.2)))
	# --- respirar
	var r := sin(_t * lerpf(1.7, 19.0, _s.jadeo)) * lerpf(0.014, 0.010, _s.jadeo)
	if _h.has("pecho"):
		var i: int = _h["pecho"]
		_gira(sk, "pecho", Vector3.RIGHT, r * 0.5)
		_gira(sk, "cuello", Vector3.RIGHT, -r * 0.5)
		sk.set_bone_pose_scale(i, Vector3(1.0 + r, 1.0, 1.0 + r * 0.5))
	# --- párpados
	_parpadeo -= delta
	var cierra := ojos_cerrados
	if _parpadeo < 0.16:
		cierra = maxf(cierra, 1.0 - absf(_parpadeo - 0.08) / 0.08)
		if _parpadeo <= 0.0:
			_parpadeo = randf_range(1.6, 5.5)
	var par := float(_m.medidas.get("parpado", 0.8))
	for l in ["i", "d"]:
		_gira(sk, "parpado_" + l, _ejes[l], -par * cierra)
	# --- infectado: espasmos y cuerpo vencido
	if renguea > 0.0:
		var e := maxf(0.0, sin(_t * 1.3 + _fase) * sin(_t * 3.1) - 0.55) * 2.2
		_gira(sk, "cabeza", Vector3.BACK, renguea * (0.32 + e * 0.5 * sin(_t * 31.0)))
		_gira(sk, "cuello", Vector3.RIGHT, -renguea * 0.22)
		_gira(sk, "lomo", Vector3.BACK, renguea * 0.10 * sin(_t * 2.3))
		_gira(sk, "mandibula", Vector3.RIGHT, -_boca_giro * renguea * (0.45 + 0.3 * sin(_t * 2.1)) * (1.0 - abre))
