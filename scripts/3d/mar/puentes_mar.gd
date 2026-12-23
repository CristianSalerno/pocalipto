extends Node3D
## LOS PUENTES DEL RÍO: tablero de tramos iguales, pilas, estribos y barandas que chocan.
## Por encima se anda porque MundoVivo.altura() pregunta a costa.gd; aquí solo se ve y se choca.

const Piezas = preload("res://scripts/3d/mar/piezas_mar.gd")
const Lampara = preload("res://scripts/3d/mar/lampara.gd")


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
	var n := maxi(roundi(largo / 4.0), 3)
	var paso := largo / n
	var sanos := []
	var rotos := []
	for i in n:
		var z := -largo / 2.0 + paso * (i + 0.5)
		var pone := Piezas.t(Vector3(0, 0, z), PI * (i % 2), Vector3(1, 1, paso / 4.0))
		if i % 5 == 2:
			rotos.append(pone)
		else:
			sanos.append(pone)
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
	for s: float in [-1.0, 1.0]:
		Piezas.choque(p, Vector3(4.85 * s, 0.6, 0), Vector3(0.25, 1.3, largo + 1.0))
