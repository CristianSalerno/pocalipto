"""Marcas del fusil de asalto: selector, número de serie, tabla del alza, zigrinado del pistolete y huellas. Cero = la palma."""
import math, sys
from grabados import Lienzo
D = sys.argv[1]
def eje_grip(y): return 6 + (y - 38) * .36            # línea media del pistolete a cada altura
for lado in ("der", "izq"):
    g = Lienzo(lado, -310, 260, -150, 135, 7)
    # pistolete: zigrinado de los lados
    zona = [(eje_grip(18) + 11, 18), (eje_grip(-52) + 12, -52), (eje_grip(-52) - 12, -52), (eje_grip(18) - 12, 18)]
    g.cuadricula(zona, 2.1, .45, 34, fuera=[(eje_grip(-16) + 6.5 * math.cos(k * .3), -16 + 6.5 * math.sin(k * .3)) for k in range(21)])
    g.linea(zona, .8, .3, cerrada=True); g.circulo(eje_grip(-16), -16, 6.5, .6, .3); g.estrella(eje_grip(-16), -16, 4.8, -.4)
    if lado == "der":
        g.texto("АВ", 100, 62.6, 4.2, .2, blanco=1); g.texto("ОД", 100, 50.0, 4.2, .2, blanco=1)
        g.texto("4471", 168, 52, 4, .16)
        g.huella(-150, 30, 13, 20, .9, 1); g.huella(-20, 60, 9, -20, .8, 2)
    else:
        g.estrella(192, 58, 4.0, .22); g.circulo(192, 58, 5.4, .5, .2)
        g.texto("1983", 184, 55.4, 5, .22, blanco=1); g.texto("СК 4471", 72, 55.4, 5, .22, blanco=1)
        g.texto("4471", 60, 96, 3.6, .12)
        g.huella(20, 62, 9, 10, .9, 4); g.huella(130, -40, 12, 30, .8, 5)
    # cargador: estrella de fábrica
    g.estrella(134, -50, 5.2, .35); g.circulo(134, -50, 7.4, .7, .3)
    g.guardar(f"{D}/asalto_{lado}.npy", f"{D}/asalto_{lado}.png")
g = Lienzo("sup", -30, 30, -70, 260, 10)
for i, n in enumerate(("П", "1", "2", "3", "4", "5", "6", "7")):
    f = 178 + i * 6.0; g.linea([(-5.2, f), (5.2, f)], .45, .16)
    g.texto(n, (-4.4 if i % 2 else 1.6), f + 1.2, 3.4, .16, blanco=1)
g.guardar(f"{D}/asalto_sup.npy", f"{D}/asalto_sup.png")
g = Lienzo("tras", -30, 30, -60, 130, 6)
g.rayas([(-8.5, -36), (8.5, -36), (8.5, 30), (-8.5, 30)], 3.0, .45, 0)
g.guardar(f"{D}/asalto_tras.npy")
