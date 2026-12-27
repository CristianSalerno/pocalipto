"""Números, estrellas, zigrinado y huellas de la pistola. Medidas con el cero en la trasera de la corredera, eje del cañón y=0."""
import sys
from grabados import Lienzo
D = sys.argv[1]
def frente(y): return 58 + (y + 27) * .205          # borde delantero de la empuñadura
def tras(y): return 5 - (-24 - y) * .15
for lado in ("der", "izq"):
    g = Lienzo(lado, -14, 156, -112, 18, 12)
    # empuñadura: zigrinado con un redondel liso y la estrella
    zona = [(frente(-35) - 13, -35), (frente(-94) - 11, -94), (tras(-94) + 11, -94), (tras(-35) + 13, -35)]
    cx, cy = 22.5, -64
    import math
    g.cuadricula(zona, 1.7, .42, 32, fuera=[(cx + 9.6 * math.cos(k * .2), cy + 9.6 * math.sin(k * .2)) for k in range(32)])
    g.linea(zona, .7, .35, cerrada=True)
    g.circulo(cx, cy, 9.6, .7, .35); g.circulo(cx, cy, 8.0, .45, -.18)
    g.estrella(cx, cy, 6.6, -.45); g.estrella(cx, cy, 3.6, .25)
    # estrías de la corredera
    g.rayas([(3, -9), (3, 4.5), (24, 4.5), (24, -9)] if lado == "der" else [(17.5, -9.5), (17.5, 4.5), (30, 4.5), (30, -9.5)], 1.5, .5)
    if lado == "izq":
        g.texto("ПК 4471", 74, -4.6, 4.6, .16); g.texto("1983", 101, -4.6, 4.2, .16)
        g.estrella(112, -4.5, 2.3, .16); g.circulo(112, -4.5, 3.2, .3, .14)
        g.texto("ПК 4471", 110, -16.2, 2.8, .13); g.circulo(9.6, 6.6, 1.0, None, .15, rojo=1)
        g.rayas([(47, -20.5), (47, -13.8), (56, -13.8), (56, -20.5)], 1.2, .4)
        g.huella(60, -3, 7, 20, .9, 3); g.huella(126, 1, 7, -30, .7, 8)
    else:
        g.texto("4471", 47, 6.4, 2.6, .12); g.texto("К", 118, -16, 3, .13); g.circulo(118, -16, 2.4, .25, .12)
        g.huella(112, -2, 7.5, -15, 1, 5); g.huella(138, 0, 6, 40, .6, 6)
    g.huella(20, -90, 7, 10, .7, 9)
    g.guardar(f"{D}/pistola_{lado}.npy", f"{D}/pistola_{lado}.png")
g = Lienzo("sup", -13, 13, -12, 156, 12)
g.rayas([(-3.6, 22), (3.6, 22), (3.6, 137), (-3.6, 137)], .9, .16, 0)     # nervio mate contra reflejos
g.guardar(f"{D}/pistola_sup.npy")
g = Lienzo("tras", -16, 16, -112, 18, 12)
g.rayas([(-3.4, -7), (3.4, -7), (3.4, 10), (-3.4, 10)], 1.1, .35, 0)
g.guardar(f"{D}/pistola_tras.npy")
