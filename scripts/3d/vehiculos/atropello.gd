extends RefCounted
## ATROPELLOS (interruptor "atropellos"): las cuentas de chocar a un infectado, iguales para todos los
## vehículos (coches, motos, tractores, bicis). Lo que le pasa al infectado está en enemigo_3d.gd
## ("atropellos"); lo que le pasa al vehículo, en el _choques_nuevos de cada uno.
##
## GOLPE = velocidad del choque × cuánto pesa el vehículo al lado del infectado. Medido así, un coche a
## 25 km/h mata, y una bici a tope solo tira al suelo.

const SUAVE := 2.5  # por debajo, solo empuja
const FUERTE := 6.0  # desde aquí sale despedido y muere
const MASA_INFECTADO := 75.0
const MASA_JINETE := 80.0  # en una bici o una moto, quien la lleva pesa tanto como ella


static func masa_total(masa: float) -> float:
	return masa + (MASA_JINETE if masa < 350.0 else 0.0)


## previa: velocidad del vehículo antes del choque · vn: lo que va CONTRA el infectado (negativa).
static func golpe(previa: Vector3, vn: float, masa: float, atropello: float) -> float:
	var m := masa_total(masa)
	var v := maxf(-vn, previa.length() * 0.35)
	# Los de morro alto y duro (bus, tractor, blindado) pegan más, pero no cuando van casi parados
	var morro := lerpf(1.0, clampf(sqrt(atropello), 1.0, 1.5), clampf((v - 2.0) / 3.0, 0.0, 1.0))
	return v * m / (m + MASA_INFECTADO) * morro


## Parte de la velocidad contra el infectado que pierde el vehículo (0..0,7): un camión, casi nada.
static func frena(masa: float, nivel: String) -> float:
	var parte := minf(2.0 * MASA_INFECTADO / (masa_total(masa) + MASA_INFECTADO), 0.7)
	return parte * (0.3 if nivel == "pisado" else 1.0)
