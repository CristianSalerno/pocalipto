## Mueve las piezas de las armas de época: corredera, cerrojo, martillo, tambor, caños y cargador.
## Lo usan el arma de primera persona y la que lleva el muñeco. No crea nada: solo cambia posiciones.
extends RefCounted

const PIEZAS := ["corredera", "martillo", "cargador", "gatillo", "tambor", "canos", "cerrojo", "trapo", "cohete"]


## Apunta las piezas que tiene un modelo y su posición de reposo.
static func preparar(modelo: Node3D) -> Dictionary:
	var p := {}
	for nombre in PIEZAS:
		var n := modelo.find_child(nombre, true, false) as Node3D
		if n:
			p[nombre] = [n, n.transform]
	return p


static func _pon(p: Dictionary, nombre: String, mover: Vector3, girar := Vector3.ZERO) -> void:
	if p.has(nombre):
		var t: Transform3D = p[nombre][1]
		(p[nombre][0] as Node3D).transform = Transform3D(t.basis * Basis.from_euler(girar), t.origin + mover)


## Una subida y bajada suave entre a y b (en las puntas, 0).
static func bulto(k: float, a: float, b: float, borde := 0.1) -> float:
	return smoothstep(a, a + borde, k) * (1.0 - smoothstep(b - borde, b, k))


static func avance(arma: ArmaEpoca) -> float:
	return 1.0 - arma.recargando / arma.recarga_total if arma.recargando > 0.0 else 0.0


static func mover(p: Dictionary, arma: ArmaEpoca) -> void:
	var k := avance(arma)
	var recarga := arma.recargando > 0.0
	var destraba := bulto(k, 0.2, 0.7, 0.14) if recarga and arma.destrabando else 0.0
	var atras := maxf(arma.corredera, destraba)
	if arma.trabada and not recarga:
		atras = 0.45  # la vaina atravesada no la deja cerrar
	_pon(p, "gatillo", Vector3.ZERO, Vector3(0.35 * clampf(arma.espera * 6.0, 0.0, 1.0), 0, 0))
	_pon(p, "corredera", Vector3(0, 0, 0.034 * atras))
	_pon(p, "martillo", Vector3.ZERO, Vector3(-0.7 * maxf(atras, 0.35), 0, 0))
	var suelta: bool = arma.d["recarga_por"] == "suelta"
	var abierta := 0.0
	if recarga and suelta and not arma.destrabando:
		var borde: float = float(arma.d["recarga"]) * 0.3 / arma.recarga_total
		abierta = bulto(k, 0.02, 1.0 - borde * 0.4, borde)
	if p.has("tambor"):
		_pon(p, "tambor", Vector3(-0.034, -0.006, 0) * abierta, Vector3(0, 0, -TAU / 7.0 * arma.girado))
	_pon(p, "canos", Vector3.ZERO, Vector3(-0.62 * abierta, 0, 0))
	if p.has("cerrojo"):
		if arma.d["recarga_por"] == "peine":  # a mano: gira, atrás, adelante, gira
			var c := arma.ciclo
			var gira := bulto(1.0 - c, 0.16, 0.86, 0.12) if c > 0.0 else 0.0
			var tira := bulto(1.0 - c, 0.28, 0.74, 0.16) if c > 0.0 else 0.0
			if recarga:
				gira = bulto(k, 0.06, 0.95, 0.06)
				tira = bulto(k, 0.12, 0.89, 0.08)
			elif arma.trabada:
				gira = 1.0
				tira = 0.35
			_pon(p, "cerrojo", Vector3(0, 0, 0.082 * tira), Vector3(0, 0, 1.15 * gira))
		else:
			if recarga and not arma.destrabando and arma.balas > 0 and k > 0.72:
				atras = maxf(atras, bulto(k, 0.74, 0.92, 0.07))
			_pon(p, "cerrojo", Vector3(0, 0, 0.06 * atras))
	if p.has("cargador"):
		var fuera := 0.0
		if recarga and not arma.destrabando:
			fuera = bulto(k, 0.1, 0.62, 0.17)
		_pon(p, "cargador", Vector3(0, -0.24, 0.02) * fuera, Vector3(0.35 * fuera, 0, 0))
		(p["cargador"][0] as Node3D).visible = fuera < 0.97
	if p.has("cohete"):  # el lanzamisiles: se ve si está cargado, y al recargar entra por la boca
		var entra := smoothstep(0.42, 0.7, k) if recarga and not arma.destrabando else 1.0
		_pon(p, "cohete", Vector3(0, 0, -0.34) * (1.0 - entra))
		(p["cohete"][0] as Node3D).visible = arma.balas > 0 or (recarga and k > 0.42)


## Cuánto se aparta la mano izquierda de su sitio mientras recarga (en el espacio del arma).
static func mano_izquierda(arma: ArmaEpoca, apoyo: Vector3) -> Vector3:
	if arma.recargando <= 0.0:
		return Vector3.ZERO
	var k := avance(arma)
	if arma.destrabando:
		return (Vector3(-0.03, 0.05, -0.02) - apoyo) * bulto(k, 0.05, 0.85, 0.2) * 0.8
	if arma.d["recarga_por"] == "suelta":  # va y viene del bolsillo con cada bala
		var cada: float = float(arma.d["cada_bala"]) / arma.recarga_total
		var dentro := bulto(k, 0.0, 1.0, 0.18)
		var vaiven := 0.5 - 0.5 * cos(k / cada * TAU)
		return Vector3(-0.02, -0.05, 0.12).lerp(Vector3(-0.05, -0.24, 0.16), vaiven) * dentro
	if arma.d["recarga_por"] == "peine":
		return ((Vector3(-0.02, 0.1, -0.1) - apoyo) * bulto(k, 0.3, 0.8, 0.14)) + Vector3(-0.03, -0.2, 0.1) * bulto(k, 0.02, 0.4, 0.14)
	return (Vector3(-0.01, -0.08, -0.12) - apoyo) * bulto(k, 0.0, 0.72, 0.1) + Vector3(-0.01, -0.24, 0.02) * bulto(k, 0.1, 0.62, 0.17)
