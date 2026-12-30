extends RefCounted
## UN AGUJERO: su forma exacta, sacada solo de los datos del golpe (sitio, dirección, tamaño, semilla y tipo de
## pared). El mismo golpe da siempre el mismo agujero: por eso basta con guardar y mandar por la red el golpe.
## La forma son filas (hiladas de ladrillo, tablas...), cada una con su principio y su final, vistas de frente.
##   u = a lo largo de la pared   v = hacia arriba   n = hacia fuera (de donde vino el golpe)

## tipo de pared: [alto de cada fila, cuánto varía el borde, ¿a escalones?, medida a la que se ajusta]
const PAREDES := {
	"ladrillo": [0.15, 0.17, true, 0.125],
	"hormigon": [0.24, 0.16, false, 0.0],
	"madera": [0.14, 0.3, true, 0.0],
	"tronco": [0.27, 0.24, true, 0.0],
	"chapa": [0.3, 0.2, false, 0.0],
}

var p: Vector3
var marco: Basis  # columnas u, v, n (en el mundo)
var r := 1.0
var pared := "ladrillo"
var semilla := 0
var fondo := 0.5  # hasta dónde llega a cada lado de p, a lo largo de n
var filas: Array = []  # [v0, v1, u0, u1]
var tajadas: Array = []  # lo mismo en trapecios convexos: [v0, v1, izquierda abajo, izq. arriba, derecha abajo, der. arriba]
var contorno := PackedVector2Array()
var caja := Rect2()
var capa := 0  # orden del golpe: el revoque saltado de dos agujeros pegados no parpadea
var borde: Array = []  # contorno de lo que se peló alrededor: [ladrillo a la vista, yeso a la vista]


## g: {"p", "n", "r", "s", "m", y opcionales "a" (alto / ancho), "y0" (suelo), "y1" (techo), "f" (fondo)}
static func de(g: Dictionary) -> RefCounted:
	var h = load("res://scripts/3d/destruccion/hoyo.gd").new()
	h._hacer(g)
	return h


func _hacer(g: Dictionary) -> void:
	p = g["p"]
	r = g["r"]
	semilla = int(g["s"])
	pared = g.get("m", "ladrillo")
	fondo = g.get("f", 0.5)
	var n: Vector3 = (g["n"] as Vector3).normalized()
	var v := Vector3.UP
	if absf(n.y) > 0.7:  # techo o losa: visto desde arriba
		n = Vector3(0, signf(n.y), 0)
		v = g.get("e", Vector3.BACK)
	else:
		n = Vector3(n.x, 0, n.z).normalized()
	marco = Basis(v.cross(n).normalized(), v, n)
	var datos: Array = PAREDES.get(pared, PAREDES["ladrillo"])
	var paso: float = datos[0]
	var rnd := RandomNumberGenerator.new()
	rnd.seed = semilla
	var alto: float = r * float(g.get("a", 0.95))
	var y0 := -alto
	var y1 := alto
	var piso := -1000.0
	if absf(n.y) < 0.5:
		if g.has("y0"):
			piso = float(g["y0"]) - p.y
			if y0 < piso + 0.7:  # el murete que quedaría abajo cae también: así se entra andando
				y0 = piso + 0.02  # (queda el umbral: el suelo no se toca)
				piso = y0
		if g.has("y1"):
			y1 = minf(y1, float(g["y1"]) - p.y)
	if y1 - y0 < paso:
		y1 = y0 + paso
	var cuantas := maxi(1, roundi((y1 - y0) / paso))
	paso = (y1 - y0) / cuantas
	# lo que se corre el borde: ruido suave (por trozos grandes) más el de cada fila
	var ola := [rnd.randf() * TAU, rnd.randf() * TAU, rnd.randf_range(1.6, 2.6), rnd.randf_range(1.6, 2.6)]
	for k in cuantas:
		var a := y0 + k * paso
		var m := a + paso * 0.5
		var t := clampf(absf(m) / alto, 0.0, 0.985)
		if y0 == piso and m < 0.0:  # de la mitad para abajo casi no se cierra
			t *= 0.55
		var medio := r * pow(1.0 - pow(t, 2.4), 1.0 / 2.4)
		var lado := []
		for s in 2:
			var q: float = medio * (1.0 + 0.13 * sin(m * ola[2 + s] + ola[s])) + rnd.randf_range(-1.0, 1.0) * datos[1] * minf(1.0, r)
			if datos[3] > 0.0:
				q = snappedf(q, datos[3]) + (datos[3] * 0.5 if k % 2 == 1 else 0.0)
			lado.append(maxf(q, minf(0.12, r * 0.3)))
		filas.append([a, a + paso, -lado[0], lado[1]])
	if g.has("caja"):  # todo un rectángulo (derrumbes): [medio ancho, medio alto]
		filas = [[-g["caja"][1], g["caja"][1], -g["caja"][0], g["caja"][0]]]
	elif g.has("valle"):  # lo que queda de una pared caída: [medio ancho, y de abajo, y de arriba] (en el mundo)
		_valle(g["valle"], datos, rnd)
	_tajar(datos[2] or g.has("caja"), rnd)
	contorno = _contorno()
	borde = [_pelado(0.06, 0.2, rnd), _pelado(0.18, 0.36, rnd)]
	caja = Rect2(contorno[0], Vector2.ZERO)
	for q in contorno:
		caja = caja.expand(q)


## Se abre hacia arriba: en las esquinas quedan dos muñones rotos.
func _valle(v: Array, datos: Array, rnd: RandomNumberGenerator) -> void:
	filas = []
	var y0: float = v[1] - p.y
	var y1: float = v[2] - p.y
	var cuantas := maxi(2, roundi((y1 - y0) / datos[0]))
	var paso := (y1 - y0) / cuantas
	var abre := [rnd.randf_range(0.5, 0.95), rnd.randf_range(0.5, 0.95)]
	var ola := [rnd.randf() * TAU, rnd.randf() * TAU]
	for k in cuantas:
		var t := (k + 0.5) / cuantas
		var lado := []
		for s in 2:
			var q: float = v[0] * lerpf(abre[s], 1.02, pow(t, 0.8)) + sin(t * 7.0 + ola[s]) * minf(0.16, v[0] * 0.1) + rnd.randf_range(-0.5, 0.5) * datos[1]
			if datos[3] > 0.0:
				q = snappedf(q, datos[3]) + (datos[3] * 0.5 if k % 2 == 1 else 0.0)
			lado.append(maxf(q, 0.1))
		filas.append([y0 + k * paso, y0 + (k + 1) * paso, -lado[0], lado[1]])


## Las filas, en trapecios. A escalones (ladrillo, tablas) cada fila es un rectángulo; si no, el borde va en
## diagonal de una altura a la siguiente (hormigón, chapa).
func _tajar(escalones: bool, rnd: RandomNumberGenerator) -> void:
	tajadas = []
	if escalones:
		for f in filas:
			tajadas.append([f[0], f[1], f[2], f[2], f[3], f[3]])
		return
	var niveles := []  # [v, izquierda, derecha]
	niveles.append([filas[0][0], filas[0][2] * 0.95, filas[0][3] * 0.93])
	for k in filas.size() - 1:
		var a: Array = filas[k]
		var b: Array = filas[k + 1]
		niveles.append([a[1] + rnd.randf_range(-0.3, 0.3) * (a[1] - a[0]), (a[2] + b[2]) * 0.5 + rnd.randf_range(-0.05, 0.05), (a[3] + b[3]) * 0.5 + rnd.randf_range(-0.05, 0.05)])
	var u: Array = filas[-1]
	niveles.append([u[1], u[2] * 0.6, u[3] * 0.55])
	for k in niveles.size() - 1:
		var a: Array = niveles[k]
		var b: Array = niveles[k + 1]
		tajadas.append([a[0], b[0], a[1], b[1], a[2], b[2]])


## El borde entero, en sentido contrario al reloj visto de frente.
func _contorno() -> PackedVector2Array:
	var c := PackedVector2Array()
	for t in tajadas:
		c.append(Vector2(t[4], t[0]))
		c.append(Vector2(t[5], t[1]))
	for k in range(tajadas.size() - 1, -1, -1):
		var t: Array = tajadas[k]
		c.append(Vector2(t[3], t[1]))
		c.append(Vector2(t[2], t[0]))
	var limpio := PackedVector2Array()
	for i in c.size():
		var ant := c[i - 1] if i > 0 else c[-1]
		var sig := c[(i + 1) % c.size()]
		if c[i].distance_to(ant) < 0.002:
			continue
		if absf((c[i] - ant).cross(sig - c[i])) < 0.00001 and (c[i] - ant).dot(sig - c[i]) > 0.0:
			continue
		limpio.append(c[i])
	return limpio


## El revoque que saltó alrededor: el agujero, más grande y con otro borde (curvas rotas, no a escalones).
func _pelado(desde: float, hasta: float, rnd: RandomNumberGenerator) -> PackedVector2Array:
	var c := PackedVector2Array()
	var medio := Vector2.ZERO
	for f in filas:
		medio += Vector2(f[2] + f[3], f[0] + f[1]) * 0.5 / filas.size()
	var vueltas := clampi(int(r * 18.0), 12, 30)
	for i in vueltas:
		var d := Vector2.from_angle(TAU * i / vueltas)
		var lejos := 0.1
		for q in contorno:
			var e := q - medio
			if e.normalized().dot(d) > 0.93:
				lejos = maxf(lejos, e.length())
		c.append(medio + d * (lejos + rnd.randf_range(desde, hasta) * clampf(r, 0.35, 1.3)))
	return c


func a_plano(q: Vector3) -> Vector3:
	var d := q - p
	return Vector3(d.dot(marco.x), d.dot(marco.y), d.dot(marco.z))


func a_mundo(q: Vector3) -> Vector3:
	return p + marco * q


## ¿Este punto (ya en el plano del agujero) cae dentro?
func dentro(q: Vector3, extra := 0.0) -> bool:
	if absf(q.z) > fondo + extra or q.y < filas[0][0] - extra or q.y > filas[-1][1] + extra:
		return false
	var k := clampi(int((q.y - filas[0][0]) / (filas[0][1] - filas[0][0])), 0, filas.size() - 1)
	return q.x > filas[k][2] - extra and q.x < filas[k][3] + extra


## Cajas que quitan el choque: las filas, juntadas de tres en tres. [[mínimo, máximo] en el plano]
func bloques() -> Array:
	var l := []
	var cada := maxi(1, roundi(0.42 / (filas[0][1] - filas[0][0])))
	for i in range(0, filas.size(), cada):
		var u0 := 0.0
		var u1 := 0.0
		var fin := mini(i + cada, filas.size())
		for k in range(i, fin):
			u0 += filas[k][2] / (fin - i)
			u1 += filas[k][3] / (fin - i)
		l.append([Vector3(u0, filas[i][0], -fondo), Vector3(u1, filas[fin - 1][1], fondo)])
	return l


func aabb() -> AABB:
	var a := AABB(a_mundo(Vector3(caja.position.x, caja.position.y, -fondo)), Vector3.ZERO)
	for x in [caja.position.x, caja.end.x]:
		for y in [caja.position.y, caja.end.y]:
			for z in [-fondo, fondo]:
				a = a.expand(a_mundo(Vector3(x, y, z)))
	return a
