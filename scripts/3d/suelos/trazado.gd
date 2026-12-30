class_name Trazado
extends RefCounted
## TRAZADO de las carreteras del campo: por dentro siguen siendo rectas (así lo usan el tráfico, el mapa y
## los postes), pero lo que se ve serpentea hasta un metro largo, con el mismo cálculo para el asfalto,
## la grava de la banquina y el pasto.

## Trozos de carretera que no se mueven (la calle mayor de un pueblo, la entrada de la planta).
static var quietos: Array[Rect2] = []

const MEDIO_MALLA := 4.9  # medio ancho de la malla: sobra para que el borde se mueva


## Cuánto se corre el eje de una carretera a los "s" metros de su largo. Cerca del barrio y de los puentes, nada.
static func desvio(mg: Node, este_oeste: bool, eje: float, s: float) -> float:
	var x := s if este_oeste else eje
	var z := eje if este_oeste else s
	var b: Rect2 = mg.barrio
	var k := smoothstep(3.0, 30.0, Vector2(maxf(maxf(b.position.x - x, x - b.end.x), 0.0), maxf(maxf(b.position.y - z, z - b.end.y), 0.0)).length())
	if mg.costa:
		for p in mg.costa.puentes:
			if p["eo"] == este_oeste and absf(p["fijo"] - eje) < 1.0:
				k = minf(k, smoothstep(3.0, 30.0, maxf(maxf(p["a"] - s, s - p["b"]), 0.0)))
	for q in quietos:
		k = minf(k, smoothstep(2.0, 30.0, Vector2(maxf(maxf(q.position.x - x, x - q.end.x), 0.0), maxf(maxf(q.position.y - z, z - q.end.y), 0.0)).length()))
	return k * (0.8 * sin(s * 0.0581 + eje * 1.7) + 0.45 * sin(s * 0.137 + eje))


## Distancia de un punto al eje (ya corrido) de la carretera más cercana. INF si no hay ninguna a mano.
static func distancia(mg: Node, x: float, z: float, tope := 12.0) -> float:
	var d := INF
	if mg.red:  # (medida como si todas tuvieran el ancho de las principales)
		d = mg.red.distancias(x, z).x + mg.ANCHO_CARRETERA / 2.0
		return d if d < tope else INF
	for cz: float in mg.carreteras_x:
		if absf(z - cz) < tope:
			d = minf(d, absf(z - cz - desvio(mg, true, cz, x)))
	for cx: float in mg.carreteras_z:
		if absf(x - cx) < tope:
			d = minf(d, absf(x - cx - desvio(mg, false, cx, z)))
	return d


## Metros hasta la carretera que cruza a esta (para borrar las rayas y abrir las esquinas).
static func hasta_cruce(mg: Node, este_oeste: bool, s: float) -> float:
	var d := 99.0
	for c: float in (mg.carreteras_z if este_oeste else mg.carreteras_x):
		d = minf(d, absf(s - c))
	return d
