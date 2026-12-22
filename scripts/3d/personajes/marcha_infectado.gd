class_name MarchaInfectado
extends RefCounted
## Cómo se mueve cada infectado. Sale de su semilla: siempre es el mismo para el mismo infectado.
## Cinco maneras de estar roto (rengo, jorobado, torcido, con espasmos, tieso) y, encima, números al azar:
## una pierna que arrastra, el cuello quebrado, un brazo muerto que cuelga y sacudones de golpe.
## Las piernas las sigue moviendo zancada.gd (que lee "arrastra" y "renguea"); esto dobla el resto del cuerpo.

enum {RENGO, JOROBADO, TORCIDO, ESPASMOS, TIESO}

var manera := RENGO
var lado := 0            # la pierna mala: 0 izquierda, 1 derecha
var renguea := 0.0       # 0..1
var joroba := 0.0        # radianes que se dobla hacia delante
var torcido := 0.0       # radianes que lleva girado el tronco
var ladeo := 0.0         # radianes que se cae hacia un costado
var cuello := Vector3.ZERO   # la cabeza, quebrada
var brazo_muerto := -1   # cuál le cuelga (-1 = ninguno)
var alcance := [1.35, 1.35]  # cuánto levanta cada brazo al perseguir
var codos := [0.3, 0.3]
var nervios := 0.3       # cuánto y cada cuánto se sacude

var _rng := RandomNumberGenerator.new()
var _reloj := 0.0
var _falta := 1.0        # segundos hasta el próximo sacudón
var _sacudon := 0.0      # 1 al empezar, baja solo
var _hacia := Vector3.ZERO
var _hombro := 0
var _hombros_z := []


func _init(semilla: int) -> void:
	_rng.seed = hash("marcha%d" % semilla)
	manera = _rng.randi() % 5
	lado = _rng.randi() % 2
	var s := -1.0 if _rng.randf() < 0.5 else 1.0
	renguea = _rng.randf_range(0.75, 1.0) if manera == RENGO else _rng.randf_range(0.0, 0.45)
	joroba = _rng.randf_range(0.38, 0.55) if manera == JOROBADO else _rng.randf_range(0.0, 0.18)
	torcido = s * (_rng.randf_range(0.28, 0.42) if manera == TORCIDO else _rng.randf_range(0.0, 0.12))
	ladeo = s * (_rng.randf_range(0.16, 0.26) if manera == TORCIDO else _rng.randf_range(0.02, 0.08))
	nervios = _rng.randf_range(0.8, 1.0) if manera == ESPASMOS else _rng.randf_range(0.1, 0.4)
	cuello = Vector3(_rng.randf_range(-0.15, 0.3), _rng.randf_range(-0.25, 0.25), (-1.0 if _rng.randf() < 0.5 else 1.0) * _rng.randf_range(0.2, 0.55))
	if manera == TIESO:   # derecho como una tabla, con la cabeza caída hacia atrás
		joroba = -0.08
		cuello.x = 0.4
	if _rng.randf() < 0.35:
		brazo_muerto = _rng.randi() % 2
	for i in 2:
		alcance[i] = _rng.randf_range(1.0, 1.65)
		codos[i] = _rng.randf_range(0.05, 0.9)
	_reloj = _rng.randf() * 20.0


## Después de zancada.animar(). fase: por dónde va el paso (radianes); amplitud: 0 quieto, 1 andando.
## brazos = false: no tocar los hombros (está dando un golpe).
func aplicar(delta: float, rig: Dictionary, fase: float, amplitud: float, persigue: bool, brazos := true) -> void:
	var tronco: Node3D = rig["tronco"]
	var cabeza: Node3D = rig["cabeza"]
	var hombros: Array[Node3D] = [rig["hombro_izq"], rig["hombro_der"]]
	var codo: Array[Node3D] = [rig["codo_izq"], rig["codo_der"]]
	if _hombros_z.is_empty():
		_hombros_z = [hombros[0].rotation.z, hombros[1].rotation.z]
	var k := 1.0 - exp(-10.0 * delta)
	_reloj += delta
	_falta -= delta
	if _falta <= 0.0:
		_falta = _rng.randf_range(0.5, 2.2) / (nervios * (1.6 if persigue else 1.0) + 0.15)
		if _rng.randf() < 0.4:
			_falta = 0.18   # a veces, dos o tres seguidos
		_sacudon = 1.0
		_hacia = Vector3(_rng.randf_range(-0.5, 0.5), _rng.randf_range(-0.7, 0.7), _rng.randf_range(-0.6, 0.6)) * (0.35 + 0.65 * nervios)
		_hombro = _rng.randi() % 2
	_sacudon = maxf(_sacudon - delta / 0.28, 0.0)
	var golpe := _sacudon * _sacudon * sin(minf(1.0 - _sacudon, 0.25) * TAU)   # sube de golpe y afloja

	# Se cae sobre la pierna mala cada vez que la pisa (la izquierda pisa con el ciclo en 0, la otra en medio)
	var pisa := maxf(0.0, sin(fase + PI * lado + 0.4))
	var hacia_mala := 1.0 if lado == 0 else -1.0
	var quieto := 1.0 - amplitud
	var t := Vector3(
		-(joroba + (0.22 if persigue else 0.10) + pisa * renguea * 0.16 * amplitud) + sin(_reloj * 0.9) * 0.05 * quieto,
		torcido + sin(fase) * 0.10 * amplitud,
		ladeo + hacia_mala * pisa * renguea * 0.24 * amplitud + sin(fase) * 0.07 * amplitud + sin(_reloj * 0.63) * 0.09 * quieto)
	tronco.rotation = tronco.rotation.lerp(t + _hacia * golpe * 0.35, k * 1.5 if golpe > 0.05 else k)
	# La cabeza se endereza para mirar adelante, pero queda torcida; con los sacudones salta
	cabeza.rotation = Vector3(-tronco.rotation.x * 0.75 - 0.1 + cuello.x * (0.5 if persigue else -0.6),
		-tronco.rotation.y * 0.7 + cuello.y, cuello.z + sin(_reloj * 1.4) * 0.07) + _hacia * golpe
	for i in 2:
		var hacia_fuera := signf(hombros[i].position.x)
		var arriba := 0.12 + joroba * 0.6   # caídos: cuelgan aunque el tronco vaya doblado
		var dobla := 0.2
		var abre := 0.05
		if i == brazo_muerto:
			arriba = joroba + 0.1 + sin(fase + 0.8) * 0.22 * amplitud   # cuelga y se bambolea
			dobla = 0.05
		elif persigue:
			arriba = alcance[i] + joroba * 0.7 + sin(_reloj * 5.0 + i * 2.1) * 0.12
			dobla = codos[i]
			abre = -0.08
		elif manera == TIESO:
			dobla = 0.0
			abre = 0.14
		else:
			arriba += sin(fase + PI * i) * 0.12 * amplitud
		if i == _hombro and i != brazo_muerto:
			arriba += golpe * nervios * 0.9
			dobla += golpe * nervios * 1.3
		if brazos:
			hombros[i].rotation.x = lerpf(hombros[i].rotation.x, arriba, k)
		hombros[i].rotation.z = lerpf(hombros[i].rotation.z, _hombros_z[i] + hacia_fuera * abre, k)
		codo[i].rotation.x = lerpf(codo[i].rotation.x, dobla, k)
