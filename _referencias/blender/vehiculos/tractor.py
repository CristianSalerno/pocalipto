"""Tractor viejo con ruedas enormes, chimenea y pala: el Grumpy 44."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from grandes import *
import letras_rusas; letras_rusas.instalar(globals())
empezar(); pintar("2f7672", "e6d9ae")
P1, P2, NEG, FE = "pintura", "pintura2", "plastico", "metal_osc"
p = pieza("carroceria", oxido=.4); it = pieza("interior"); lu = pieza("luces")
ZA, ZT, RD, RT, XD, XT_ = -1.12, .98, .40, .80, .66, .82
# ---------------------------------------------------------------- capó y radiador
def sec(z, w, yb, yt, n=4.): return superelipse(V(0, (yb + yt) / 2, z), X, Y, w, (yt - yb) / 2, n, 24)
cp = pieza("capo", V(0, 1.38, -.14), oxido=.4)
loft(cp, [sec(-1.63, .262, .94, 1.345), sec(-1.2, .272, .94, 1.375), sec(-.6, .285, .94, 1.40), sec(-.14, .295, .94, 1.42)], P1, (True, True))
for s in (1, -1):
    barrido(cp, [V(s * (.268 + .024 * (z + 1.6) / 1.45), 1.10 + .012 * (z + 1.6), z) for z in (-1.60, -.9, -.18)], .030, P2, 5, ovalo=(.14, 1), giro_ref=Y)
    mallar_texto(cp, "ТРУД-44", V(s * .2895, 1.215, -.60), V(-.022, 0, -s), Y, .13, P2, .003, ancho_max=.62)
    for i in range(6): bloque(cp, V(s * .281, 1.02, -.32 - .055 * i), (.006, .038, .013), "interior_negro")
    tubo(cp, V(s * .268, 1.06, -1.2), V(s * .285, .985, -1.2), .010, "metal", 5)
barrido(cp, [V(0, 1.350, -1.62), V(0, 1.380, -1.2), V(0, 1.405, -.6), V(0, 1.425, -.15)], .014, "cromo", 6)
tubo(cp, V(-.12, 1.40, -.42), V(-.12, 1.455, -.42), .042, "metal", 12)
loft(p, [sec(-1.82, .20, .62, 1.27, 5), sec(-1.80, .245, .575, 1.315, 5), sec(-1.74, .268, .56, 1.345, 5), sec(-1.632, .272, .56, 1.355, 5)], P1, (True, True))      # careta
extruir(p, rect(-.175, -.29, .175, .27, .05, 2), V(0, .95, -1.822), -X, Y, .012, "interior_negro")
for i in range(9): x = -.152 + .038 * i; bloque(p, V(x, .94, -1.835), (.007, .27, .010), P2)
bloque(p, V(0, .94, -1.842), (.17, .012, .008), "cromo")
revolucion(p, V(0, 1.27, -1.815), V(0, .25, -1), [(.055, 0), (.05, .014), (0, .018)], "cromo", 16); mallar_texto(p, "44", V(0, 1.275, -1.835), -X, V(0, 1, .25), .05, color("a02018"), .002)
tubo(p, V(0, 1.34, -1.70), V(0, 1.395, -1.70), .038, "metal", 10); revolucion(p, V(0, 1.395, -1.70), Y, [(.045, 0), (.045, .015), (0, .025)], "cromo", 10)
# ---------------------------------------------------------------- chasis, motor y caja
caja(p, V(0, .58, -1.35), (.17, .10, .36), FE, .03)
caja(p, V(0, .66, -.62), (.155, .19, .42), FE, .03); caja(p, V(0, .49, -.62), (.12, .07, .36), FE, .03); caja(p, V(0, .885, -.62), (.125, .055, .40), P1, .02)
caja(p, V(0, .68, .12), (.19, .22, .34), P1, .06); caja(p, V(0, .72, .85), (.24, .25, .40), P1, .08)
for i in range(4):
    z = -.92 + .20 * i
    tubo(p, V(.12, .82, z), V(.215, .82, z), .026, "oxido", 7); tubo(p, V(-.12, .80, z), V(-.20, .80, z), .022, "aluminio", 7)
    barrido(p, bezier(V(-.10, .93, z), V(-.26, .90, z * .7 - .2), V(-.22, .70, -.50), 5), .006, color("22242a"), 4)
    tubo(p, V(-.16, .55, z), V(-.175, .55, z), .032, "metal", 10)
tubo(p, V(.215, .82, -.96), V(.215, .82, -.28), .036, "oxido", 9); tubo(p, V(-.21, .80, -.96), V(-.21, .80, -.28), .028, "aluminio", 8)
tubo(p, V(-.215, .60, -.50), V(-.215, .74, -.50), .042, color("2a2622"), 10); tubo(p, V(.20, .52, -.40), V(.20, .70, -.40), .05, color("c9a21a"), 12); tubo(p, V(-.23, .60, -.25), V(-.23, .60, -.02), .045, FE, 10)
disco(p, V(0, .60, -1.03), Z, .10, .03, "metal", 14); disco(p, V(0, .80, -1.05), Z, .06, .03, "metal", 12)
for s in (-1, 1): tubo(p, V(s * .10, .60, -1.03), V(s * .06, .80, -1.05), .007, "goma", 4)
for i in range(5): t = 2 * math.pi * i / 5; bloque(p, V(.085 * math.cos(t), .80 + .085 * math.sin(t), -1.09), (.055, .026, .003), color("c9a21a"), (V(math.cos(t), math.sin(t), 0), V(-math.sin(t), math.cos(t), .6), V(0, -.5, 1)))
barrido(p, bezier(V(0, .90, -.98), V(0, .98, -1.3), V(.05, 1.20, -1.60), 5), .03, "goma", 7); barrido(p, bezier(V(-.10, .60, -1.0), V(-.14, .60, -1.3), V(-.10, .66, -1.62), 5), .028, "goma", 7)
# chimenea y admisión con vasito
xc, zc = .17, -.86
cano(p, [V(.215, .82, -.70), V(.335, .82, -.76), V(.335, 1.20, zc), V(.335, 1.50, zc)], .032, "oxido", .06, 9)
revolucion(p, V(.335, 1.46, zc), Y, [(.033, 0), (.066, .05), (.066, .40), (.036, .46), (.036, .84), (.028, .84), (.028, .70)], "oxido", 14)
for y in (1.53, 1.83): revolucion(p, V(.335, y, zc), Y, [(.066, 0), (.071, .004), (.071, .016), (.066, .02)], "metal", 14)
v0 = len(p.v); disco(p, V(.335, 2.31, zc), Y, .040, .006, "metal", 12); p.mover(v0, giro(V(.335, 2.305, zc + .04), X, 38))
tubo(p, V(-.335, .82, -1.02), V(-.335, 1.62, -1.02), .026, FE, 8); barrido(p, bezier(V(-.335, .84, -1.02), V(-.335, .78, -1.02), V(-.21, .80, -.92), 4), .026, FE, 8); revolucion(p, V(-.335, 1.60, -1.02), Y, [(.026, 0), (.07, .01), (.07, .03), (.055, .035), (.055, .15), (.06, .155), (.05, .175), (0, .18)], "vidrio", 14); disco(p, V(-.335, 1.78, -1.02), Y, .064, .02, P2, 14)
for x in (-.335, .335): bloque(p, V(x * .9, 1.18, zc if x > 0 else -1.02), (.05, .012, .02), "metal")
# ---------------------------------------------------------------- eje delantero, dirección y ruedas
caja(p, V(0, .47, ZA), (.46, .045, .05), P1, .015, pasos=1); tubo(p, V(0, .47, ZA - .12), V(0, .47, ZA + .12), .05, "metal", 10)
for s, l in ((1, "d"), (-1, "i")):
    tubo(p, V(s * .45, .38, ZA), V(s * .45, .60, ZA), .036, FE, 9); tubo(p, V(s * .44, RD, ZA), V(s * .62, RD, ZA), .036, "metal", 9); tubo(p, V(s * .45, .56, ZA), V(s * .42, .56, ZA + .20), .016, FE, 6)
    tubo(p, V(s * .42, .56, ZA + .20), V(s * .23, .74, -.02), .014, "metal", 6)
    rueda_v("rueda_d" + l, (s * XD, RD, ZA), RD, .20, s, .21, P2, 11, .018, 20, bulones=5)
    rueda_v("rueda_t" + l, (s * XT_, RT, ZT), RT, .44, s, .46, P2, 15, .065, 28, bulones=8, sesgo=.80)
    revolucion(p, V(s * .20, RT, ZT), X * s, [(.21, 0), (.16, .10), (.10, .16), (.09, .52), (0, .52)], P1, 14)
    # guardabarros de almeja
    A = [math.radians(18 + 140 * i / 12) for i in range(13)]; R = RT + .09
    loft(p, [[V(s * x, RT + (R + dr) * math.sin(t), ZT + (R + dr) * math.cos(t)) for x, dr in ((.545, 0), (.57, .018), (1.00, .018), (1.045, -.02), (1.035, -.03), (.99, .004), (.57, .004))] for t in A], P1, (True, True))
    pol = [(ZT + R * math.cos(t), RT + R * math.sin(t)) for t in A] + [(ZT - .50, .72), (ZT + .30, .72)]; pol = pol if area(pol) > 0 else pol[::-1]
    pl = Plano(V(s * .545, 0, 0), Z * -s, Y); w = [(-s * a, b) for a, b in pol]; w = w if area(w) > 0 else w[::-1]; pl.chapa(p, w, [], .010, P1, .003)
    barrido(p, [V(s * 1.045, RT + (R - .024) * math.sin(t), ZT + (R - .024) * math.cos(t)) for t in A], .012, P2, 5)
    t = A[3]; c = V(s * .80, RT + (R + .02) * math.sin(t), ZT + (R + .02) * math.cos(t)); g = pieza("lente_t" + l, c); tubo(p, c, c + Y * .07, .012, FE, 6); c += V(0, .10, 0); revolucion(p, c, Z, [(0, -.05), (.045, -.03), (.055, .0), (.055, .01)], NEG, 12); luz(g, c + Z * .005, Z, .048, "luz_trasera")
    t = A[10]; c = V(s * .98, RT + (R + .02) * math.sin(t) + .035, ZT + (R + .02) * math.cos(t)); luz(lu, c, -Z, .032, "luz_giro"); tubo(p, c - Y * .035, c, .01, FE, 5)
    cano(p, [V(s * .60, 1.70, .72), V(s * .60, 1.80, .74), V(s * .60, 1.80, 1.02), V(s * .60, 1.70, 1.04)], .012, "metal", .04, 6)
    # faros a los costados de la careta
    c = V(s * .37, 1.16, -1.66); g = pieza("lente_d" + l, c); revolucion(p, c, -Z, [(0, -.12), (.055, -.105), (.085, -.05), (.095, .0), (.100, .012), (.092, .02)], P2, 16); revolucion(g, c, -Z, [(.092, .012), (.07, .026), (.035, .034), (0, .036)], "luz_delantera", 16); tubo(p, c + V(-s * .08, -.02, .03), c + V(-s * .13, -.05, .03), .016, FE, 6)
    # estribos y plataforma
    caja(p, V(s * .37, .70, .33), (.175, .012, .33), FE, .004, pasos=1)
    for i in range(4): bloque(p, V(s * .37, .717, .10 + .15 * i), (.15, .005, .010), "metal")
    cano(p, [V(s * .50, .70, .06), V(s * .52, .42, .06), V(s * .52, .42, .30), V(s * .50, .70, .30)], .013, FE, .04, 6)
# ---------------------------------------------------------------- puesto de manejo
caja(p, V(0, 1.19, -.10), (.30, .235, .045), P1, .03)                                     # torpedo
extruir(it, redondear([(-.25, -.10), (.25, -.10), (.23, .10), (-.23, .10)], .03, 3), V(0, 1.31, -.045), X, Y, .02, FE)
for x, y, r_, v in ((0, 1.325, .062, .35), (-.145, 1.31, .038, .6), (.145, 1.31, .038, .2)): reloj(it, V(x, y, -.030), Z, Y, r_, v, 3, "cromo")
for x in (-.08, .08): tubo(it, V(x, 1.24, -.04), V(x, 1.24, -.01), .012, color("a02018") if x < 0 else "metal", 7)
mallar_texto(it, "НЕТ         ЗАВТРА", V(0, 1.219, -.0335), X, Y, .016, P2, .001)
vo = V(0, 1.655, .22); volante_fino(vo, 36, .20, "goma", FE, 3, .014, 22); tubo(it, vo + V(0, -.03, -.022), V(0, 1.36, -.06), .017, "metal", 8)
tubo(it, V(-.03, 1.46, .00), V(-.17, 1.48, .06), .005, "metal", 5); bola(it, V(-.17, 1.48, .06), .013, color("a02018"), 6, 4)
pedales_finos(it, .30, .70, .08, 2); pedales_finos(it, -.36, .70, .08, 2)
for x, m, dz in ((.0, NEG, .0), (.10, color("a02018"), .06), (-.10, NEG, .05)): cano(it, [V(x, .88, .30 + dz), V(x, 1.05, .30 + dz), V(x * 1.3, 1.20, .38 + dz)], .009, "metal", .05, 6); bola(it, V(x * 1.3, 1.21, .384 + dz), .024, m, 8, 5)
# asiento de chapa con agujeros, sobre elástico
HY = 1.28; C0 = V(0, HY - .045, .98)
def taza(u, v):
    """u vuelta, v radio 0..1: la clásica sartén de tractor."""
    x, z = .235 * v * math.cos(u), .20 * v * math.sin(u); h = .035 * v ** 3 + .17 * max(0, math.sin(u)) ** 2 * v ** 4 - .02 * max(0, -math.sin(u)) * v ** 2 + .018 * math.cos(2 * u) * v ** 2
    return C0 + V(x, h, z + .05 * max(0, math.sin(u)) * v ** 4)
NU, NV = 22, 5
ar = [[it.vert(taza(2 * math.pi * i / NU, (j + .02) / NV)) for i in range(NU)] for j in range(NV + 1)]; ab = [[it.vert(taza(2 * math.pi * i / NU, (j + .02) / NV) - Y * .010) for i in range(NU)] for j in range(NV + 1)]
for j in range(NV):
    for i in range(NU): k = (i + 1) % NU; it.cara([ar[j][i], ar[j][k], ar[j + 1][k], ar[j + 1][i]][::-1], P2); it.cara([ab[j][i], ab[j][k], ab[j + 1][k], ab[j + 1][i]], FE)
barrido(it, [taza(2 * math.pi * i / NU, 1.0) - Y * .004 for i in range(NU)], .010, P2, 5, cerrado=True)
for j, n in ((.42, 6), (.68, 10)):
    for i in range(n): u = 2 * math.pi * (i + .5) / n; a = taza(u, j); nn = (taza(u + .1, j) - a).cross(taza(u, j + .05) - a).normalized(); nn = nn if nn.y > 0 else -nn; revolucion(it, a, nn, [(.014, .0), (0, .0015)], "interior_negro", 7)
barrido(it, [V(0, .96, .72), V(0, 1.02, .66), V(0, 1.08, .72), V(0, 1.14, .90), V(0, 1.20, 1.0)], .035, "metal", 6, ovalo=(1, .22), giro_ref=X)
muelle(it, V(0, .95, 1.0), V(0, 1.21, 1.0), .045, .008, 4, FE)
plaza(1, V(0, HY, .98), V(0, .72, .32))
# ---------------------------------------------------------------- atrás: caja de herramientas, toma de fuerza, enganche, tarro
caja(p, V(0, .60, 1.27), (.12, .11, .05), FE, .015, pasos=1); tubo(p, V(0, .62, 1.30), V(0, .62, 1.42), .024, "metal", 8); 
for s in (-1, 1):
    tubo(p, V(s * .22, .56, 1.10), V(s * .34, .50, 1.66), .020, FE, 7); bola(p, V(s * .34, .50, 1.67), .034, "metal", 9, 6); tubo(p, V(s * .30, .52, 1.45), V(s * .20, 1.02, 1.12), .012, "metal", 6)
    bloque(p, V(s * .07, .46, 1.0), (.012, .05, .30), FE)
caja(p, V(0, .435, 1.35), (.05, .014, .36), FE, .004, pasos=1); caja(p, V(0, .50, 1.62), (.05, .012, .08), FE, .004, pasos=1); tubo(p, V(0, .39, 1.64), V(0, .56, 1.64), .016, "metal", 8); barrido(p, [V(.035 * math.cos(t), .575 + .035 * math.sin(t), 1.64) for t in [2 * math.pi * i / 8 for i in range(8)]], .007, "metal", 5, cerrado=True)
marca("acople", V(0, .465, 1.64), Z)
c = V(0, 1.03, 1.30); caja(p, c, (.20, .07, .08), color("a02018"), .010, pasos=1); bloque(p, c + V(0, .02, .082), (.03, .02, .004), "metal"); mallar_texto(p, "SICKLES & LUNCH", c + V(0, -.035, .0815), X, Y, .035, P2, .001, ancho_max=.34)
chapita(p, V(-.80, 1.10, ZT + R - .0), Z, "ПЛАН 104%", .26, .09)
v0 = len(p.v); extruir(p, [(-.17, -.10), (.17, -.10), (.20, -.05), (.03, .22), (-.03, .22), (-.20, -.05)], V(.80, 1.16, ZT + R + .0), X, Y, .006, color("c42a18")); extruir(p, [(-.11, -.065), (.11, -.065), (0, .13)], V(.80, 1.16, ZT + R + .006), X, Y, .004, color("e8641c"))
for x in (-.80, .80): tubo(p, V(x, 1.02, ZT + R - .01), V(x, 1.22, ZT + R - .01), .010, FE, 5)
# ---------------------------------------------------------------- pala delantera
b = pieza("paragolpes_del", V(0, .56, -.42), oxido=.45)
zf = lambda y: -2.34 + .15 * (1 - ((y - .42) / .33) ** 2)
ys = [.09 + .66 * i / 8 for i in range(9)]; pol = [(zf(y), y) for y in ys] + [(zf(y) + .028, y) for y in reversed(ys)]; pol = [(a, y) for a, y in pol]
loft(b, [[V(x, y, a) for a, y in pol] for x in (.98, .33, -.33, -.98)], color("d8a81e"), (True, True))
bloque(b, V(0, .085, zf(.09) - .004), (.99, .05, .014), "metal")
for i in range(9): revolucion(b, V(-.88 + .22 * i, .095, zf(.09) - .018), -Z, [(.016, 0), (.012, .010), (0, .012)], FE, 6)
for x in (-.96, -.40, .40, .96): extruir(b, [(zf(y) + .02, y) for y in ys[1:8:2]] + [(-2.10, .60), (-2.10, .22)], V(x, 0, 0), Z, Y, .02, FE)
tubo(b, V(-.96, .76, zf(.75) + .014), V(.96, .76, zf(.75) + .014), .022, color("d8a81e"), 8)
for s in (-1, 1):                                            # franjas de peligro que siguen la curva
    for k in range(3):
        x = s * (.58 + .15 * k); u = [b.vert(V(x - .035 + .10 * (y - .42) / .33 * .8, y, zf(y) - .003)) for y in ys[1:8]]; w = [b.vert(V(x + .035 + .10 * (y - .42) / .33 * .8, y, zf(y) - .003)) for y in ys[1:8]]
        for i in range(6): b.cara([u[i], u[i + 1], w[i + 1], w[i]], "interior_negro")
mallar_texto(b, "ВПЕРЁД", V(0, .55, zf(.55) - .012), -X, V(0, 1, -.28), .16, color("22201c"), .002); mallar_texto(b, "ИЛИ НАЗАД", V(0, .345, zf(.345) - .010), -X, V(0, 1, .2), .10, color("22201c"), .002, ancho_max=.8)
for s in (-1, 1):
    cano(b, [V(s * .27, .56, -.42), V(s * .34, .50, -.70), V(s * .36, .42, -2.14)], .036, FE, .10, 8); tubo(b, V(s * .20, .56, -.42), V(s * .30, .56, -.42), .05, "metal", 10)
    a, d = V(s * .24, .78, -1.62), V(s * .36, .47, -2.08); tubo(p, a, a.lerp(d, .55), .030, P2, 8); tubo(b, a.lerp(d, .5), d, .016, "cromo", 7)
tubo(b, V(-.36, .42, -2.05), V(.36, .42, -2.05), .028, FE, 8)
marcas_comunes(-2.36, 1.75, 1.10, (.37, 1.16, -1.72), V(0, 1.30, -1.0), V(.335, 2.34, -.86), V(-.12, 1.46, -.42), .25)
terminar("tractor")
