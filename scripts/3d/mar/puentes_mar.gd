extends Node3D
## LOS PUENTES DEL RÍO: tablero de tramos iguales, pilas, estribos y barandas que chocan.
## Por encima se anda porque MundoVivo.altura() pregunta a costa.gd; aquí solo se ve y se choca.
## Un puente "roto" (volado) tiene dos mitades con un hueco en medio: se cruza en bote o nadando.

const Piezas = preload("res://scripts/3d/mar/piezas_mar.gd")
const Lampara = preload("res://scripts/3d/mar/lampara.gd")
const Atrezo = preload("res://scripts/3d/atrezo.gd")


func levantar(costa: RefCounted) -> void:
	for q in costa.puentes:
		_puente(costa, q)


func _puente(costa: RefCounted, q: Dictionary) -> void:
	var p := Node3D.new()
	add_child(p)
	var a: float = q["a"] - 3.0
	var b: float = q["b"] + 3.0
	var medio := (a + b) / 2.0
	var y: float = costa.ALTO_PUENTE + 0.04
	p.position = Vector3(medio, y, q["fijo"]) if q["eo"] else Vector3(q["fijo"], y, medio)
	p.rotation.y = PI / 2.0 if q["eo"] else 0.0  # (dentro, el puente va siempre a lo largo de Z)
	var largo := b - a
	var volado: bool = q.get("roto", false)
	var hueco: float = costa.HUECO_ROTO / 2.0 if volado else 0.0
	var trozos := [[-largo / 2.0, -hueco], [hueco, largo / 2.0]] if volado else [[-largo / 2.0, largo / 2.0]]
	var sanos := []
	var rotos := []
	for trozo: Array in trozos:
		var mide: float = trozo[1] - trozo[0]
		var n := maxi(roundi(mide / 4.0), 2 if volado else 3)
		var paso := mide / n
		for i in n:
			var z: float = trozo[0] + paso * (i + 0.5)
			var pone := Piezas.t(Vector3(0, 0, z), PI * (i % 2), Vector3(1, 1, paso / 4.0))
			if i % 5 == 2 or (volado and absf(z) < hueco + paso):
				rotos.append(pone)
			else:
				sanos.append(pone)
		Piezas.choque(p, Vector3(4.85, 0.6, (trozo[0] + trozo[1]) / 2.0), Vector3(0.25, 1.3, mide + (0.0 if volado else 1.0)))
		Piezas.choque(p, Vector3(-4.85, 0.6, (trozo[0] + trozo[1]) / 2.0), Vector3(0.25, 1.3, mide + (0.0 if volado else 1.0)))
	if volado:
		_ruina(p, hueco, largo, rotos)
	Piezas.copias(p, "puente_tramo", sanos, 320.0)
	Piezas.copias(p, "puente_tramo_roto", rotos, 320.0)
	# Las pilas dejan el paso del centro libre para la lancha
	var pilas := []
	var z_pila := 7.5
	while z_pila < largo / 2.0 - 3.0:
		for s: float in [-1.0, 1.0]:
			pilas.append(Piezas.t(Vector3(0, 0, z_pila * s)))
			Piezas.choque(p, Vector3(0, -4.5, z_pila * s), Vector3(8.6, 5.6, 1.1))
		z_pila += 11.0
	Piezas.copias(p, "puente_pila", pilas, 320.0)
	Piezas.copias(p, "puente_estribo", [Piezas.t(Vector3(0, 0, largo / 2.0)), Piezas.t(Vector3(0, 0, -largo / 2.0), PI)], 320.0)
	# Una farola en cada punta, en lados contrarios
	for s: float in [-1.0, 1.0]:
		Lampara.farola(p, Vector3(4.35 * s, 0, (largo / 2.0 - 1.5) * s), PI / 2.0, s > 0.0)


## Lo que quedó de la voladura: dos tramos colgando hacia el agua (por el centro sigue pasando un bote)
## y, en cada subida, una barrera con el parte oficial.
func _ruina(p: Node3D, hueco: float, largo: float, rotos: Array) -> void:
	for s: float in [-1.0, 1.0]:
		var cae := 1.13 + 0.12 * s
		var medio := Vector3(0.25 * s, -sin(cae) * 2.0 - 0.25, s * (hueco - cos(cae) * 2.0))
		rotos.append(Transform3D(Basis(Vector3.RIGHT, -cae * s) * Basis(Vector3.BACK, 0.07 * s), medio))
		Piezas.choque(p, medio, Vector3(8.6, 3.6, 1.8))
		var raiz := Atrezo.raiz(p, Vector3(-1.5 * s, 0, s * (largo / 2.0 - 5.0)), 0.0 if s > 0.0 else PI)
		var madera := Atrezo.mat("madera_mueble", Color(0.5, 0.42, 0.34), 2.0)
		var roja := Atrezo.mat("madera_mueble", Color(0.62, 0.13, 0.09), 2.0)
		for x: float in [-1.6, 1.6]:
			Atrezo.caja(raiz, Vector3(0.12, 2.3, 0.12), Vector3(x, 1.15, 0), madera)
		Atrezo.caja(raiz, Vector3(3.9, 0.22, 0.08), Vector3(0, 0.6, 0.08), roja)
		Atrezo.caja(raiz, Vector3(3.5, 1.05, 0.06), Vector3(0, 1.75, 0), roja)
		var letras := Label3D.new()
		letras.text = "THE BRIDGE IS NOT BROKEN\nIT IS RESTING. SWIM, COMRADE"
		letras.font_size = 56
		letras.pixel_size = 0.0036
		letras.modulate = Color(0.93, 0.86, 0.62)
		letras.outline_size = 8
		letras.outline_modulate = Color(0.1, 0.03, 0.02)
		letras.position = Vector3(0, 1.75, 0.04)
		letras.visibility_range_end = 70.0
		raiz.add_child(letras)
		Atrezo.choque_caja(raiz, Vector3(3.9, 2.2, 0.25), Vector3(0, 1.1, 0))
