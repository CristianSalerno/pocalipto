extends RefCounted
## Los movimientos de las armas de mano (30/12): cada estilo es una serie de poses y entre ellas se va girando.
## Cada pose: [cuándo (0 a 1), corrimiento en primera persona (cámara), palma en tercera persona (cuerpo),
## hacia dónde apunta el arma, hacia dónde mira el filo]. -Z es adelante, +X la derecha, +Y arriba.
## Arranca y termina siempre en la pose de descanso de quien la llama. La segunda pose es la del golpe.

## El muñeco con un arma de dos manos en reposo [palma derecha, giro]: por delante de la panza y con la cabeza al hombro.
const REPOSO_LARGA := [Vector3(0.17, 1.12, -0.44), Vector3(0.25, 0.0, -0.4)]

const PEGA := 0.4   # en qué parte del movimiento llega el golpe

const ESTILOS := {
	# de arriba a la derecha hacia abajo a la izquierda
	"tajo": [
		[0.22, Vector3(0.08, 0.16, 0.06), Vector3(0.36, 1.58, -0.08), Vector3(0.35, 0.9, 0.35), Vector3(-0.3, 0.2, -0.9)],
		[0.42, Vector3(-0.06, 0.06, -0.16), Vector3(0.06, 1.25, -0.56), Vector3(-0.25, 0.35, -0.9), Vector3(-0.7, -0.7, -0.1)],
		[0.62, Vector3(-0.24, -0.1, -0.1), Vector3(-0.18, 0.98, -0.42), Vector3(-0.9, -0.25, -0.45), Vector3(-0.3, -0.9, 0.2)]],
	# de vuelta: de la izquierda a la derecha
	"reves": [
		[0.24, Vector3(-0.26, 0.06, -0.02), Vector3(-0.16, 1.3, -0.34), Vector3(-0.8, 0.5, 0.1), Vector3(0.2, 0.0, -1.0)],
		[0.42, Vector3(-0.04, 0.05, -0.18), Vector3(0.08, 1.25, -0.58), Vector3(0.0, 0.25, -1.0), Vector3(1.0, 0.1, 0.0)],
		[0.62, Vector3(0.16, 0.06, -0.06), Vector3(0.42, 1.2, -0.32), Vector3(0.85, 0.35, -0.3), Vector3(0.3, 0.1, 1.0)]],
	# de punta
	"estocada": [
		[0.2, Vector3(0.04, -0.02, 0.12), Vector3(0.3, 1.12, 0.02), Vector3(0.0, 0.1, -1.0), Vector3(0.0, -1.0, 0.0)],
		[0.4, Vector3(-0.08, 0.02, -0.2), Vector3(0.06, 1.3, -0.66), Vector3(-0.1, 0.12, -1.0), Vector3(0.0, -1.0, 0.0)],
		[0.56, Vector3(-0.08, 0.02, -0.18), Vector3(0.06, 1.3, -0.64), Vector3(-0.1, 0.1, -1.0), Vector3(0.0, -1.0, 0.0)]],
	# por encima de la cabeza, con filo
	"hachazo": [
		[0.27, Vector3(-0.03, 0.26, 0.06), Vector3(0.2, 1.75, -0.08), Vector3(0.1, 0.75, 0.65), Vector3(0.0, 0.65, -0.75)],
		[0.43, Vector3(-0.08, 0.0, -0.14), Vector3(0.04, 1.28, -0.58), Vector3(-0.08, 0.1, -1.0), Vector3(0.0, -1.0, -0.1)],
		[0.62, Vector3(-0.1, -0.14, -0.06), Vector3(0.0, 0.95, -0.46), Vector3(-0.1, -0.65, -0.75), Vector3(0.0, -0.75, 0.65)]],
	# lo mismo, más pesado: carga larga y cae a plomo
	"mazazo": [
		[0.31, Vector3(-0.05, 0.3, 0.08), Vector3(0.16, 1.8, -0.04), Vector3(0.05, 0.6, 0.8), Vector3(0.0, 0.8, -0.6)],
		[0.43, Vector3(-0.08, -0.02, -0.14), Vector3(0.03, 1.22, -0.58), Vector3(-0.06, 0.05, -1.0), Vector3(0.0, -1.0, -0.1)],
		[0.66, Vector3(-0.1, -0.18, -0.06), Vector3(0.0, 0.88, -0.44), Vector3(-0.05, -0.75, -0.65), Vector3(0.0, -0.65, 0.75)]],
	# a dos manos, de lado a lado
	"barrido": [
		[0.27, Vector3(0.14, 0.06, 0.08), Vector3(0.34, 1.25, -0.16), Vector3(0.9, 0.35, 0.3), Vector3(0.3, 0.0, -1.0)],
		[0.42, Vector3(-0.05, 0.04, -0.16), Vector3(0.06, 1.18, -0.54), Vector3(0.0, 0.15, -1.0), Vector3(-1.0, 0.0, 0.0)],
		[0.63, Vector3(-0.22, 0.02, -0.04), Vector3(-0.18, 1.12, -0.36), Vector3(-0.95, 0.1, -0.25), Vector3(-0.25, 0.0, 1.0)]],
}

## Para dónde patea la cámara al acertar: (arriba, costado, ladeo)
const PATADA := {
	"tajo": Vector3(-0.022, 0.024, 0.035), "reves": Vector3(-0.012, -0.03, -0.035), "estocada": Vector3(0.022, 0.0, 0.0),
	"hachazo": Vector3(-0.045, 0.006, 0.012), "mazazo": Vector3(-0.06, 0.0, 0.0), "barrido": Vector3(-0.01, 0.045, 0.045),
}


## Qué movimiento toca: la serie del arma, en orden
static func cual(datos: Dictionary, vez: int) -> String:
	var serie: Array = datos.get("golpes", [])
	return "" if serie.is_empty() else String(serie[posmod(vez, serie.size())])


## Cuánto dura el movimiento entero
static func dura(datos: Dictionary) -> float:
	return clampf(float(datos.get("espera", 0.5)) * 0.8, 0.26, 0.75)


static func base(hacia: Vector3, filo: Vector3) -> Basis:
	var y := hacia.normalized()
	var z := -(filo - y * filo.dot(y)).normalized()
	return Basis(y.cross(z), y, z)


## La pose en el momento k (0 a 1). "reposo" es dónde descansa. En primera persona las poses son corrimientos desde ahí;
## en tercera son la palma, tal cual. "rebota": pegó en algo duro y vuelve por donde vino.
static func pose(estilo: String, k: float, reposo: Transform3D, primera: bool, rebota := false) -> Transform3D:
	var claves: Array = ESTILOS[estilo]
	if rebota and k > float(claves[1][0]):
		# de vuelta hacia la carga, sacudido, y a descansar
		var v := (k - float(claves[1][0])) / (1.0 - float(claves[1][0]))
		var golpe := _de(claves[1], reposo, primera)
		var medio := golpe.interpolate_with(_de(claves[0], reposo, primera), 0.45)
		if v < 0.35:
			return golpe.interpolate_with(medio, ease(v / 0.35, 0.4))
		return medio.interpolate_with(reposo, smoothstep(0.35, 1.0, v))
	var antes := reposo
	var t0 := 0.0
	for i in claves.size():
		var ahora := _de(claves[i], reposo, primera)
		var t1 := float(claves[i][0])
		if k <= t1:
			var a := (k - t0) / (t1 - t0)
			# cargar es suave, pegar acelera, seguir de largo frena
			a = smoothstep(0.0, 1.0, a) if i == 0 else (a * a if i == 1 else 1.0 - (1.0 - a) * (1.0 - a))
			return antes.interpolate_with(ahora, a)
		antes = ahora
		t0 = t1
	return antes.interpolate_with(reposo, smoothstep(t0, 1.0, k))


static func _de(clave: Array, reposo: Transform3D, primera: bool) -> Transform3D:
	return Transform3D(base(clave[3], clave[4]), reposo.origin + clave[1] if primera else clave[2])
