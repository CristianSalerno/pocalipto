"""Acoplado agrícola de madera y metal con dos bancos: el Live Bait."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from grandes import *
empezar(); pintar("8e3524", "e6d9ae")
P1, P2, FE, MA, MB = "pintura", "pintura2", "metal_osc", "madera", color("7a5a3a")
p = pieza("carroceria", oxido=.4); it = pieza("interior"); lu = pieza("luces")
R, YB, W, Z0, Z1 = .40, .92, .95, -1.50, 1.50                # rueda, piso, media anchura, frente y cola
import random; az = random.Random(7)
import letras_rusas; letras_rusas.instalar(globals())
maderas = [MA, MB, color("8a6844"), color("6c5236")]
def tabla(pz, c, m, mat=None, gy=0):
    """Tabla con cantos gastados, apenas torcida."""
    v0 = len(pz.v); caja(pz, c, m, mat or az.choice(maderas), .005, pasos=1); pz.mover(v0, giro(c, Z if m[0] > m[2] else X, az.uniform(-.35, .35) + gy))
# ---------------------------------------------------------------- chasis
for s in (-1, 1):
    caja(p, V(s * .52, YB - .105, 0), (.035, .06, 1.48), P1, .008, pasos=1); caja(p, V(s * (W + .02), YB - .03, 0), (.022, .055, 1.52), P1, .006, pasos=1)
    # elástico, eje y guardabarros
    for k in range(3): barrido(p, bezier(V(s * .62, .70 - .002 * k, -.42 + .11 * k), V(s * .62, .36 - .025 * k + .05 * k, 0), V(s * .62, .70 - .002 * k, .42 - .11 * k), 5), .030, FE, 4, ovalo=(1, .30), giro_ref=X)
    for z in (-.42, .42): bloque(p, V(s * .60, .735, z), (.045, .05, .025), P1)
    caja(p, V(s * .62, .50, 0), (.05, .05, .06), FE, .008, pasos=1)
for z in (Z0 + .02, -.75, 0, .75, Z1 - .02): caja(p, V(0, YB - .065, z), (W, .035, .03), P1, .006, pasos=1)
caja(p, V(0, R + .02, 0), (.64, .035, .035), FE, .008, pasos=1)
for s, l in ((1, "d"), (-1, "i")):
    tubo(p, V(s * .60, R, 0), V(s * .76, R, 0), .034, "metal", 9)
    rueda_v("rueda_t" + l, (s * .80, R, 0), R, .21, s, .20, P2, 13, .022, 22, bulones=6)
# piso de tablas
n = 11
for i in range(n): w = W / n; x = -W + w * (2 * i + 1); tabla(p, V(x, YB - .012 + az.uniform(-.002, .002), 0), (w - .004, .016, 1.50 + az.uniform(-.008, .012)))
# ---------------------------------------------------------------- barandas
YS = ((1.00, .085), (1.20, .085), (1.40, .085))
for s in (-1, 1):
    x = s * (W + .005)
    for z in (Z0 + .03, -.75, .0, .75, Z1 - .03):
        caja(p, V(x + s * .045, YB + .26, z), (.012, .33, .030), P1, .004, pasos=1)
        for y, h in YS: revolucion(p, V(x + s * .057, y, z), X * s, [(.012, 0), (.010, .008), (0, .010)], "metal", 6)
    for y, h in YS: tabla(p, V(x + s * .012, y, 0), (.014, h, 1.49))
    mallar_texto(p, "КУЛЬТУРНЫЙ ОТДЫХ", V(x + s * .0275, 1.20, .375 * 0 + -.375), V(0, 0, -s), Y, .13, P2, .002, ancho_max=.66); mallar_texto(p, "4 SEATS, 0 BELTS", V(x + s * .0275, 1.20, .375), V(0, 0, -s), Y, .13, P2, .002, ancho_max=.62)
    caja(p, V(x + s * .012, 1.50, 0), (.030, .014, 1.50), P1, .004, pasos=1)
# frente alto con caño para agarrarse
for y, h in YS + ((1.60, .085),): tabla(p, V(0, y, Z0 - .012), (W, h, .014))
for x in (-W + .03, -.32, .32, W - .03):
    caja(p, V(x, YB + .36, Z0 - .042), (.030, .43, .012), P1, .004, pasos=1)
    for y, h in YS + ((1.60, .085),): revolucion(p, V(x, y, Z0 - .054), -Z, [(.012, 0), (.010, .008), (0, .010)], "metal", 6)
cano(p, [V(-W + .03, 1.66, Z0 - .04), V(-W + .03, 1.86, Z0 - .04), V(W - .03, 1.86, Z0 - .04), V(W - .03, 1.66, Z0 - .04)], .020, P1, .10, 8)
# portón de atrás: baja sobre su bisagra
b = pieza("baul", V(0, YB, Z1 + .02), oxido=.4)
for y, h in YS: tabla(b, V(0, y, Z1 + .020), (W - .02, h, .014))
for x in (-.70, 0, .70):
    caja(b, V(x, 1.18, Z1 + .045), (.028, .30, .010), P1, .004, pasos=1); tubo(b, V(x - .05, YB, Z1 + .045), V(x + .05, YB, Z1 + .045), .018, "metal", 8)
mallar_texto(b, "LIVE BAIT", V(-.35, 1.20, Z1 + .0355), X, Y, .15, P2, .002, ancho_max=.58); mallar_texto(b, "PLEASE TAILGATE", V(.35, 1.20, Z1 + .0355), X, Y, .15, P2, .002, ancho_max=.58)
for s in (-1, 1):
    tubo(p, V(s * (W + .03), 1.42, Z1 - .04), V(s * (W + .03), 1.42, Z1 + .07), .010, "metal", 6)
    barrido(b, bezier(V(s * (W - .03), 1.42, Z1 + .05), V(s * (W + .02), 1.26, Z1 + .09), V(s * (W + .03), 1.42, Z1 + .06), 6), .007, "metal", 5)      # cadena
# ---------------------------------------------------------------- lanza, ojal y pata de apoyo
YA, ZL = .465, -2.75
for s in (-1, 1): cano(p, [V(s * .52, YB - .14, -.80), V(s * .50, YB - .18, Z0 - .05), V(s * .05, YA + .02, ZL + .28)], .038, P1, .15, 8)
caja(p, V(0, YA + .01, ZL + .24), (.065, .045, .16), P1, .012, pasos=1); tubo(p, V(0, YA, ZL + .10), V(0, YA, ZL + .04), .026, "metal", 8)
barrido(p, [V(.055 * math.cos(t), YA, ZL + .055 * math.sin(t) - .0) for t in [2 * math.pi * i / 14 for i in range(14)]], .017, "metal", 7, cerrado=True)
marca("acople", V(0, YA, ZL), -Z)
caja(p, V(0, .60, -1.98), (.30, .03, .035), P1, .008, pasos=1)
c = V(.0, .0, -2.22); tubo(p, c + Y * .30, c + Y * .92, .034, P2, 10); pt = pieza("pata", c + Y * .30, oxido=.4); tubo(pt, c + Y * .02, c + Y * .60, .024, "metal", 9); disco(pt, c + Y * .012, Y, .075, .016, FE, 14); tubo(p, c + Y * .92, c + Y * .97, .014, "metal", 6); tubo(p, c + V(0, .97, 0), c + V(.13, .97, 0), .010, "metal", 6); tubo(p, c + V(.13, .96, 0), c + V(.13, 1.05, 0), .015, "goma", 7)
caja(p, c + V(0, .50, 0), (.13, .02, .05), P1, .006, pasos=1)
barrido(p, bezier(V(.10, .50, ZL + .34), V(.16, .12, ZL + .22), V(.06, YA - .03, ZL + .06), 8), .009, "metal", 5); barrido(p, bezier(V(-.06, .55, ZL + .30), V(-.22, .22, -1.9), V(-.10, .72, Z0), 8), .008, "goma", 5)
# caja de herramientas sobre la lanza
c = V(0, .82, Z0 - .24); caja(p, c, (.30, .11, .12), FE, .012, pasos=1); caja(p, c + Y * .115, (.31, .012, .13), P1, .006, pasos=1); bloque(p, c + V(0, .07, -.123), (.03, .03, .005), "metal"); mallar_texto(p, "NOT SNACKS", c + V(0, -.03, -.1215), -X, Y, .07, P2, .002, ancho_max=.42)
# ---------------------------------------------------------------- luces y patente
for s, l in ((1, "d"), (-1, "i")):
    c = V(s * .74, YB - .13, Z1 + .02); caja(p, c, (.13, .055, .03), FE, .010, pasos=1); g = pieza("lente_t" + l, c); luz(g, c + V(s * .055, 0, .032), Z, .042, "luz_trasera"); luz(lu, c + V(-s * .055, 0, .032), Z, .036, "luz_giro")
    for z in (-1.1, 1.1): luz(lu, V(s * (W + .043), YB - .03, z), X * s, .022, "luz_giro")
    caja(p, V(s * .80, .50, .52), (.13, .17, .006), "goma", .003, pasos=1)
    bloque(p, V(s * .80, .75, .52), (.13, .09, .012), P1)
chapita(p, V(0, YB - .15, Z1 + .03), Z, "КЛХ 00-02", .28, .09); bloque(p, V(0, YB - .12, Z1 + .015), (.16, .07, .008), FE)
# ---------------------------------------------------------------- bancos, almohadones de arpillera, fardos
HY, XB = YB + .46, .64
for s in (-1, 1):
    for i in range(2): tabla(it, V(s * (.55 + .175 * i), HY - .055, .10), (.083, .018, 1.22))
    for z in (-.95, .10, 1.15):
        for x in (.50, .80): tabla(it, V(s * x, YB + .19, z), (.03, .19, .035))
        tabla(it, V(s * .64, HY - .10, z), (.19, .030, .030))
for i, (x, z) in enumerate(((-XB, -.42), (XB, -.42), (-XB, .68), (XB, .68))):
    cojin(it, V(x, HY - .030, z), (X, Y, Z), (.16, .022, .19), (color("a08a5c"), color("8a4a3a"), color("5a6a4a"), color("a08a5c"))[i], 0, 14, 4)
    s = 1 if x > 0 else -1; plaza(i + 1, V(x, HY, z), V(s * .20, YB, z + (.12 if s > 0 else -.12)), V(-s, 0, 0))
def fardo(c, gy, gz=0):
    v0 = len(it.v); m = color("c2a04a"); caja(it, c, (.40, .19, .22), m, .035, pasos=2)
    for x in (-.18, .18): barrido(it, [c + V(x, y, z) for y, z in ((.192, -.222), (.192, .222), (-.192, .222), (-.192, -.222))], .006, color("a02018"), 4, cerrado=True)
    for i in range(34):                                      # pajas sueltas
        e = az.choice((V(0, 0, 1), V(0, 0, -1), V(0, 1, 0), V(1, 0, 0), V(-1, 0, 0))); q = c + V(az.uniform(-.36, .36) if not e.x else e.x * .39, az.uniform(-.15, .15) if not e.y else .185, az.uniform(-.19, .19) if not e.z else e.z * .215)
        d = (e * az.uniform(.3, 1) + V(az.uniform(-1, 1), az.uniform(-.6, .6), az.uniform(-1, 1))).normalized() * az.uniform(.05, .10); w = d.cross(e).normalized() * .004
        it.cara([it.vert(q - w), it.vert(q + w), it.vert(q + d)], color("dcc06a")); it.cara([it.vert(q + w), it.vert(q - w), it.vert(q + d)], color("dcc06a"))
    it.mover(v0, giro(c, Y, gy))
fardo(V(-.42, YB + .195, -1.22), 2); fardo(V(.44, YB + .195, -1.20), -4); fardo(V(-.02, YB + .575, -1.22), 6)
for i in range(60):                                          # paja en el piso
    q = V(az.uniform(-.45, .45), YB + .006, az.uniform(-.9, 1.4)); a = az.uniform(0, 6.28); d = V(math.cos(a), .06, math.sin(a)) * .09; w = V(-math.sin(a), 0, math.cos(a)) * .004; it.cara([it.vert(q + w), it.vert(q - w), it.vert(q + d)], color("dcc06a")); it.cara([it.vert(q - w), it.vert(q + w), it.vert(q + d)], color("dcc06a"))
# horquilla, balde y soga
tubo(p, V(.86, YB + .02, 1.34), V(.86, 2.05, 1.40), .016, MA, 7)
cano(p, [V(.76, 2.34, 1.42), V(.76, 2.08, 1.40), V(.96, 2.08, 1.40), V(.96, 2.34, 1.42)], .008, "metal", .04, 6); tubo(p, V(.86, 2.02, 1.40), V(.86, 2.34, 1.42), .008, "metal", 6)
revolucion(it, V(-.72, YB + .005, 1.33), Y, [(0, 0), (.09, 0), (.12, .24), (.125, .245), (.115, .245), (.088, .02), (0, .02)], "aluminio", 14); barrido(it, bezier(V(-.84, YB + .23, 1.33), V(-.72, YB + .48, 1.33), V(-.60, YB + .23, 1.33), 6), .005, "metal", 5)
for i in range(3): barrido(p, [V(-.30 + .11 * math.cos(t), 1.42 + .15 * math.sin(t) - .02 * i, Z0 - .07 - .02 * i) for t in [2 * math.pi * k / 12 for k in range(12)]], .012, color("b09a6a"), 5, cerrado=True)
for i, (x, y, z, dx) in enumerate(((-1.45, .3, 0, 1), (1.45, .3, 0, -1), (-.45, .3, 2.0, 0), (.45, .3, 2.0, 0)), 1): marca("trepar_%d" % i, V(x, y, z), V(dx, 0, 0) if dx else V(0, 0, -1))
terminar("acoplado")
