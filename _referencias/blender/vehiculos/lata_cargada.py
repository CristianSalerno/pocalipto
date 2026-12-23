"""40 · Lata cargada: la mudanza a la dacha, toda arriba del techo y atada con hilo de embalar."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lata_base import *
R, A = lata("lata_cargada", matr="УРА 05-00"); YB = portaequipajes(R)
cg = pieza("carga_techo", V(0, YB, .4), oxido=-.08); rnd = random.Random(7)
def giro(g): return (V(math.cos(g), 0, -math.sin(g)), Y, V(math.sin(g), 0, math.cos(g)))
# colchón a rayas, abajo de todo, un poco vencido hacia los costados
for i in range(9): x = -.44 + .11 * i; caja(cg, V(x, YB + .055 - .006 * abs(i - 4), .36), (.056, .055, .50), CREMA if i % 2 else color("6d86a0"), .022, pasos=2)
Y1 = YB + .108
# valija de cartón con esquineras, jaula, alfombra enrollada, samovar y sillas patas arriba
e = giro(.12); q = V(-.24, Y1 + .085, .02); caja(cg, q, (.215, .082, .145), color("7b4a2a"), .018, e)
for s in (-1, 1): caja(cg, q + e[0] * s * .10, (.013, .084, .147), "cuero", .003, e, 1); caja(cg, q + e[0] * s * .10 - e[2] * .148 + Y * .01, (.016, .014, .005), "cromo", .002, e, 1)
barrido(cg, codos([q - e[2] * .146 - e[0] * .045, q - e[2] * .178 - e[0] * .035, q - e[2] * .178 + e[0] * .035, q - e[2] * .146 + e[0] * .045], .01, 3), .007, "cuero", 6)
r_ = V(-.05, Y1 + .075, .74); tubo(cg, r_ - X * .56, r_ + X * .56, .078, color("7c1f1a"), 18)
for i, x in enumerate((-.50, -.44, -.30, -.16, 0, .16, .30, .44, .50)): tubo(cg, r_ + X * (x - .012), r_ + X * (x + .012), .0795, color("c49a3f") if i % 2 else color("26201f"), 18)
for s in (-1, 1): espiral = [r_ + V(s * .562, math.sin(t) * .008 * t / 1.6, math.cos(t) * .008 * t / 1.6) for t in [i * .5 for i in range(28)]]; barrido(cg, espiral, .003, color("d9c9a0"), 4)
# samovar abollado
b = V(.27, Y1, -.02); revolucion(cg, b, Y, [(.062, 0), (.058, .018), (.026, .034), (.026, .055), (.062, .080), (.088, .135), (.092, .205), (.072, .250), (.050, .262), (.050, .285), (.056, .290), (.030, .300)], color("c99a45"), 24)
tubo(cg, b + V(0, .13, -.08), b + V(0, .125, -.135), .008, color("c99a45"), 8); tubo(cg, b + V(0, .11, -.13), b + V(0, .16, -.13), .005, "madera", 6)
for s in (-1, 1): barrido(cg, [b + V(s * (.085 + .035 * math.sin(t)), .175 + .035 * math.cos(t), 0) for t in [math.pi * i / 6 for i in range(7)]], .006, "madera", 6)
# banqueta patas arriba
s0 = V(.20, Y1 + .012, .36); caja(cg, s0, (.155, .011, .155), color("5f7a63"), .006)
for a in (-1, 1):
    for d in (-1, 1): tubo(cg, s0 + V(a * .12, .01, d * .12), s0 + V(a * .150, .33, d * .150), .013, "madera", 8)
for a in (-1, 1): tubo(cg, s0 + V(a * .138, .20, -.138), s0 + V(a * .138, .20, .138), .008, "madera", 6); tubo(cg, s0 + V(-.132, .14, a * .132), s0 + V(.132, .14, a * .132), .008, "madera", 6)
# atado de diarios y retrato mirando al cielo (no se sabe de quién: está tapado)
q = V(-.26, Y1 + .05, .38); e = giro(-.2)
for i in range(6): caja(cg, q + Y * (-.040 + .017 * i), (.13, .0075, .10), color("b9b2a2") if i % 2 else color("d0c8b2"), .002, giro(-.2 + rnd.uniform(-.06, .06)), 1)
caja(cg, q + Y * .008, (.133, .062, .006), "madera", .002, e, 1); caja(cg, q + Y * .008, (.006, .062, .103), "madera", .002, e, 1)
# hilo de embalar, muchas vueltas
atar(cg, YB, .04, .27, -.555, .52); atar(cg, YB, .74, .275, -.555, .555); atar(cg, YB, .56, .13, -.555, .555); atar(cg, YB, .20, .13, -.555, .555)
barrido(cg, [V(-.555, YB + .07, -.14), V(-.30, YB + .29, .02), V(.0, YB + .15, .30), V(.30, YB + .18, .66), V(.555, YB + .07, 1.0)], .005, color("c8b890"), 5)
cerrar("lata_cargada")
