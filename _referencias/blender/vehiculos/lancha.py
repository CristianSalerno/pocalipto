"""34 · Lancha con motor fuera de borda. y = 0 es la línea de flotación; el piso queda 10 cm por encima."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sueltas import *
empezar(); pintar("e9e6dd", "17808c")
ROSA, ANTI, GEL, TEAL, CREMA, NEGRO = color("e0447c"), color("7c2320"), color("d9d5ca"), color("1a7f8a"), color("e6e0d0"), "interior_negro"
Z0, Z1, ZC = -2.62, 2.12, -.80          # proa, espejo de popa, principio de la bañera
xs = curva([(Z0, .035), (-2.40, .30), (-2.1, .55), (-1.6, .82), (-.9, 1.0), (0, 1.05), (Z1, .99)])
ys = curva([(Z0, .95), (-1.6, .80), (-.6, .70), (.6, .655), (Z1, .65)])
xc = curva([(Z0, .018), (-2.40, .10), (-2.1, .24), (-1.6, .50), (-.9, .76), (0, .86), (Z1, .86)])
yc = curva([(Z0, .66), (-2.40, .44), (-2.1, .28), (-1.6, .13), (-.9, .04), (0, -.01), (Z1, -.03)])
yk = curva([(Z0, .62), (-2.45, .28), (-2.1, .02), (-1.6, -.16), (-.9, -.26), (0, -.30), (Z1, -.30)])
def lado(z, t):
    """Costado: t 0 en el pantoque, 1 en la borda (apenas abombado)."""
    a, b = V(xc(z) + .035 * min(1, (z - Z0) * 2), yc(z), z), V(xs(z), ys(z), z)
    return a + (b - a) * t + V(.035 * math.sin(math.pi * t) * min(1, (z - Z0) * 1.5), 0, 0)
TS = [0, .16, .44, .66, .72, .76, .80, 1]; MT = ["pintura2", "pintura", "pintura", "pintura2", "pintura", ROSA, "pintura"]
def fuera(z):
    """Media sección de afuera, de la quilla a la borda."""
    k, c0 = yk(z), xc(z); r = lambda t, d=0: V(c0 * t, k + (yc(z) - k) * t + d, z)
    p = [V(0, k, z), r(.33), r(.36, -.018 * min(1, z - Z0)), r(.40), r(.68), r(.71, -.018 * min(1, z - Z0)), r(.75), r(1, .004)] + [lado(z, t) for t in TS]
    return p
MF = [ANTI] * 7 + ["pintura"] + MT
xb = lambda z: xs(z) - .16                      # borde de la bañera
def cub(z, x):
    """Altura de la cubierta de proa."""
    return ys(z) + .012 + .075 * (1 - (x / max(.04, xs(z))) ** 2) * min(1, xs(z) * 1.4)
esp = lambda p: V(-p.x, p.y, p.z)
c = pieza("carroceria"); f0 = len(c.f)
za = [Z0, -2.56, -2.48, -2.38, -2.25, -2.1, -1.9, -1.7, -1.5, -1.3, -1.1, -.95, ZC]
secs = []
for z in za:
    h = fuera(z); arr = [V(xs(z) * k, cub(z, xs(z) * k), z) for k in (.93, .8, .55, .28, 0, -.28, -.55, -.8, -.93)]
    secs.append(h + arr + [esp(p) for p in reversed(h[1:])])
loft(c, secs, "pintura", mats=MF + ["pintura"] * 10 + MF[::-1])
zb = [ZC + (Z1 - ZC) * i / 14 for i in range(15)]; secs = []
for z in zb:
    h = fuera(z); b = xb(z); i0 = min(b - .05, xc(z) - .02)
    d = [V(xs(z) - .02, ys(z) + .014, z), V(b + .02, ys(z) + .018, z), V(b, ys(z) + .004, z), V(b, ys(z) - .05, z), V(i0 + .02, .17, z), V(i0 - .03, .10, z)]
    secs.append(h + d + [esp(p) for p in reversed(d)] + [esp(p) for p in reversed(h[1:])])
loft(c.trozo(), secs, "pintura", mats=MF + ["pintura", "pintura", GEL, GEL, GEL, GEL, "alfombra", GEL, GEL, GEL, GEL, "pintura", "pintura"] + MF[::-1])
derecho(c, f0)
# borde de goma con vivo cromado
bor = [V(xs(z) + .004, ys(z) - .012, z) for z in za + zb[1:]]
for s in (-1, 1):
    pts = [V(p.x * s, p.y, p.z) for p in bor]; barrido(c.trozo(), pts, .022, "goma", 8, ovalo=(.8, 1), giro_ref=X); barrido(c, [p + V(s * .017, 0, 0) for p in pts], .0065, "cromo", 6)
barrido(c, [V(-.03, .94, Z0 - .004), V(0, .94, Z0 - .02), V(.03, .94, Z0 - .004)], .022, "goma", 8)
# escotilla de proa y piso antideslizante
def en_cub(x, z, d=0): return V(x, cub(z, x) + d, z)
def placa(z0, z1, a0, a1, d, mat, n=6):
    f = len(c.f); c.trozo()
    loft(c, [[en_cub(x * w, z, -.01) for x in (-1, -.5, 0, .5, 1)] + [en_cub(x * w * .985, z, d) for x in (1, .5, 0, -.5, -1)] for z, w in [(z0 + (z1 - z0) * i / n, a0 + (a1 - a0) * i / n) for i in range(n + 1)]], mat); derecho(c, f)
placa(-2.22, -1.70, .24, .50, .004, GEL); placa(-1.62, -1.12, .30, .36, .016, "pintura"); placa(-1.58, -1.16, .275, .325, .020, GEL)
for x in (-.2, .2): caja(c, en_cub(x, -1.12, .014), (.035, .008, .018), "cromo", .003)
caja(c, en_cub(0, -1.60, .022), (.05, .008, .012), "cromo", .003)
for s in (-1, 1):                                # franjas antideslizantes a los lados y cornamusas
    for z in (-1.9, .75, 1.95):
        x = s * (xs(z) - .09); y = ys(z) + .02 if z > ZC else cub(z, x) + .004; c.trozo(); ej = Z
        for k in (-.03, .03): tubo(c, V(x, y - .012, z + k), V(x, y + .02, z + k), .008, "cromo", 8)
        barrido(c, [V(x, y + .034, z - .095), V(x, y + .025, z - .05), V(x, y + .024, z + .05), V(x, y + .034, z + .095)], [.005, .009, .009, .005], "cromo", 8)
    for z in (1.15, 1.35):                       # cañeros
        revolucion(c.trozo(), V(s * (xs(z) - .08), ys(z) + .014, z), V(0, 1, .25), [(.030, 0), (.030, .007), (.022, .009), (.022, -.02), (0, -.02)], "cromo", 16)
revolucion(c.trozo(), V(xs(.2) - .08, ys(.2) + .016, .2), Y, [(.045, 0), (.045, .006), (.034, .012), (0, .012)], "cromo", 20); mallar_texto(c, "BEER", V(xs(.2) - .08, ys(.2) + .0285, .2), X, -Z, .018, NEGRO, .001)
# baranda de proa
def bar(z, s): return V(s * (xs(z) - .07), cub(z, xs(z) - .07), z)
zz = [-1.05, -1.35, -1.7, -2.05, -2.3, -2.46]
arriba = [bar(-.98, 1) - Y * .01, bar(-1.05, 1) + Y * .12] + [bar(z, 1) + V(.01, .20, 0) for z in zz[1:]]
arriba += [V(0, 1.17, -2.66)] + [esp(p) for p in reversed(arriba)]
barrido(c.trozo(), codos(arriba, .05), .0125, "cromo", 8)
for z in (-1.7, -2.2):
    for s in (-1, 1): tubo(c, bar(z, s) - Y * .01, bar(z, s) + V(s * .01, .20, 0), .010, "cromo", 8); disco(c, bar(z, s) + Y * .004, Y, .024, .008, "cromo", 12)
# nombre y matrícula sobre el casco
def en_casco(txt, z, t, alto, mat, s, fuente, anc):
    p = lado(z, t); a = lado(z + .15, t) - lado(z - .15, t); b = lado(z, t + .05) - lado(z, t - .05); p.x *= s; a.x *= s; b.x *= s; a = a.normalized() * -s; b = (b - b.dot(a) * a).normalized()
    n = a.cross(b); mallar_texto(c.trozo(), txt, p + n * .006, a, b, alto, mat, .003, fuente, anc)
for s in (-1, 1): en_casco("HULL OR HIGH WATER", .85, .40, .135, "pintura2", s, "Bangers.ttf", 1.6); en_casco("FL 0-OPS", -1.55, .52, .10, NEGRO, s, "Bungee-Regular.ttf", .55)
# ---- popa: cofre del motor con tapa, plataformas y soporte
zt = 1.72
c.trozo(); f = len(c.f); a, b = xb(1.9), min(xb(1.9) - .05, xc(1.9) - .02)
loft(c, [[V(-a - .01, .56, z), V(-a - .01, .11, z), V(a + .01, .11, z), V(a + .01, .56, z), V(a - .1, .585, z), V(-a + .1, .585, z)] for z in (zt, Z1 - .01)], "pintura"); derecho(c, f)
caja(c.trozo(), V(0, .588, 1.91), (.52, .010, .15), GEL, .008); caja(c, V(0, .602, 1.80), (.05, .006, .012), "cromo", .003)
for s in (-1, 1):
    caja(c.trozo(), V(s * .62, .09, Z1 + .13), (.24, .025, .15), "pintura", .02); caja(c, V(s * .62, .117, Z1 + .13), (.21, .004, .12), "madera", .003)
    for k in range(4): caja(c, V(s * .62, .1215, Z1 + .045 + .057 * k), (.21, .0008, .002), NEGRO, .0004, pasos=1)
for k in (-.13, .13): barrido(c.trozo(), codos([V(.62 + k, .115, Z1 + .24), V(.62 + k, .52, Z1 + .10), V(.62 + k, .665, Z1 + .02), V(.62 + k, .66, Z1 - .06)], .05), .011, "cromo", 8)
for y, z in ((.24, .205), (.36, .163), (.48, .118)): caja(c, V(.62, y, Z1 + z), (.13, .009, .02), "cromo", .006)
mallar_texto(c.trozo(), "NO REFUNDS", V(-.60, .40, Z1 + .001), X, Y, .10, "pintura2", .004, "Bangers.ttf", .50)
caja(c.trozo(), V(0, .52, Z1 + .02), (.13, .15, .022), "metal_osc", .01)
for x in (-.09, .09):
    for y in (.42, .60): tornillo(c, V(x, y, Z1 + .042), Z, .013)
caja(c, V(0, .665, Z1), (.12, .012, .06), "metal_osc", .008)
for s in (-1, 1): caja(c.trozo(), V(s * .085, .55, Z1 + .09), (.018, .12, .07), "metal_osc", .012)
tubo(c, V(-.11, .60, Z1 + .12), V(.11, .60, Z1 + .12), .018, "metal", 12)
# ---- motor (gira sobre Y en su perno)
PM = V(0, .62, Z1 + .15); m = pieza("motor_fuera", PM); f = len(m.f)
tubo(m, V(0, .40, PM.z), V(0, .70, PM.z), .034, "metal_osc", 12)
q = lambda y, z, a, b, n=3.0: superelipse(V(0, y, z), X, -Z, a, b, n, 24)
caja(m, V(0, .69, PM.z + .06), (.06, .02, .12), "metal_osc", .01)
loft(m.trozo(), [q(.68, 2.43, .115, .17), q(.70, 2.43, .15, .21), q(.76, 2.435, .165, .235), q(.80, 2.435, .168, .24)], "metal_osc")
loft(m.trozo(), [q(.80, 2.435, .172, .244), q(.83, 2.435, .180, .252), q(.98, 2.44, .183, .255), q(1.09, 2.45, .170, .238), q(1.16, 2.465, .135, .195), q(1.19, 2.475, .08, .13), q(1.197, 2.48, .02, .04)], "pintura", mats=None)
for y, mm in ((.862, "pintura2"), (.885, ROSA)): loft(m.trozo(), [q(y - .008, 2.437, .1845, .2562), q(y + .008, 2.437, .1850, .2566)], mm)
for s in (-1, 1): mallar_texto(m.trozo(), "SPUTTER 90", V(s * .1855, .99, 2.44), Z * -s, Y, .085, "pintura2", .004, "Bangers.ttf", .36)
mallar_texto(m, "SPUTTER", V(0, .985, 2.699), X, Y, .055, NEGRO, .004, "Bangers.ttf", .2)
for i in range(4): caja(m, V(0, 1.075 + .021 * i, 2.695 - .008 * i ** 1.7), (.07, .005, .012), NEGRO, .002, pasos=1)
loft(m.trozo(), [q(.69, 2.42, .10, .15, 2.4), q(.55, 2.42, .075, .13, 2.2), q(.20, 2.43, .055, .11, 2), q(-.12, 2.44, .045, .11, 2)][::-1], "metal_osc")
caja(m.trozo(), V(0, -.12, 2.49), (.10, .007, .19), "metal_osc", .006); caja(m, V(0, .02, 2.47), (.075, .006, .15), "metal_osc", .005)
loft(m.trozo(), [q(-.35, 2.44, .022, .10, 2), q(-.12, 2.44, .040, .115, 2)], "metal_osc")
revolucion(m.trozo(), V(0, -.36, 2.40), Z, [(0, -.16), (.025, -.13), (.048, -.06), (.055, .02), (.052, .16), (0, .16)], "metal_osc", 16)
extruir(m, [(-.10, 0), (.12, 0), (.10, -.17), (.05, -.18)], V(0, -.39, 2.42), Z, Y, .012, "metal_osc", .003)
barrido(m, bezier(V(-.05, .76, 2.24), V(-.12, .74, 2.05), V(-.20, .60, 2.02), 8), .018, "goma", 8); barrido(m, bezier(V(.05, .76, 2.24), V(.10, .72, 2.06), V(.18, .60, 2.00), 8), .010, color("b02a20"), 6)
derecho(m, f)
# hélice
hc = V(0, -.36, 2.615); h = pieza("helice", hc, "motor_fuera"); revolucion(h, hc, Z, [(0, -.055), (.050, -.054), (.050, .03), (.036, .065), (0, .08)], "aluminio", 18); f = len(h.f)
for i in range(3):
    t = math.tau * i / 3; u = V(math.cos(t), math.sin(t), 0); w = Z.cross(u); secs = []
    for r, an, g, tw in ((.045, .035, .008, 52), (.08, .062, .006, 42), (.12, .070, .0045, 32), (.155, .052, .003, 26), (.175, .018, .002, 23)):
        a = math.radians(tw); e1 = w * math.cos(a) + Z * math.sin(a); secs.append(superelipse(hc + u * r - w * (.10 * r), e1, e1.cross(u), an, g, 2, 12))
    loft(h.trozo(), secs, "aluminio")
derecho(h, f)
# ---- interior
k = pieza("interior")
# mamparo con hueco para las piernas: tablero de lado a lado, consola y pared del fondo
f = len(k.f); w = xb(-.7) - .005
per = [(-.80, .735), (-.80, .60), (-.62, .47), (-.50, .47), (-.44, .50), (-.45, .60), (-.52, .70), (-.60, .735)]
def perfil(x): return 0
loft(k, [[V(x, y + .055 * (1 - (x / w) ** 2), z) for z, y in per] for x in [-w, -w * .8, -w * .4, 0, w * .4, w * .8, w]], GEL, mats=[GEL, GEL, GEL, GEL, NEGRO, GEL, GEL, GEL]); derecho(k, f)
caja(k.trozo(), V(0, .33, -.80), (xb(-.8) - .06, .24, .012), GEL, .004)
for x in (-.42, .42): caja(k, V(x, .20, -.755), (.22, .11, .012), "alfombra", .01, (X, V(0, 1, .35), V(0, -.35, 1)))
# tablero de instrumentos (chapa curva sobre la consola)
eje = V(0, .34, .94).normalized(); arr = V(0, .94, -.34).normalized(); xv = -.42; ct = V(xv, .668, -.478)
extruir(k.trozo(), redondear([(-.27, -.075), (.27, -.075), (.24, .085), (-.24, .085)], .03, 4), ct, X, arr, .03, NEGRO, .006); extruir(k, redondear([(-.255, -.065), (.255, -.065), (.228, .075), (-.228, .075)], .025, 4), ct + eje * .016, X, arr, .004, "madera", .002)
for x, r, v, t in ((-.085, .052, .15, "MPH"), (.045, .052, .3, "RPM"), (-.185, .032, .05, "FUEL"), (.14, .032, .85, "TEMP"), (.205, .024, .5, None)): reloj(k, ct + X * x + eje * .020, eje, arr, r, v, texto=t)
for i in range(5):
    p = ct + X * (-.12 + .05 * i) - arr * .055 + eje * .019; tubo(k, p, p + eje * .016 + arr * .006, .0045, "cromo", 6); disco(k, p, eje, .009, .004, "cromo", 10)
mallar_texto(k.trozo(), "NO WAKE. NO CLUE.", V(.42, .635, -.464), X, arr, .030, "pintura2", .002, "Bungee-Regular.ttf", .36)
extruir(k, redondear([(-.20, -.05), (.20, -.05), (.20, .04), (-.20, .04)], .02, 4), V(.42, .566, -.4465), X, V(0, 1, -.1).normalized(), .012, "pintura", .004); caja(k, V(.42, .593, -.434), (.03, .006, .008), "cromo", .002)
tubo(k, V(.24, .69, -.44), V(.60, .69, -.44), .011, "cromo", 8)
for x in (.24, .60): tubo(k, V(x, .69, -.44), V(x, .69, -.52), .011, "cromo", 8)
# brújula en burbuja
bp = V(0, .80, -.66); revolucion(k.trozo(), bp, Y, [(.05, -.02), (.048, .015), (.034, .022), (0, .022)], NEGRO, 18); bola(k, bp + Y * .03, .036, color("e8862a"), 14, 8)
# volante y columna
cv = V(xv, .765, -.345); columna(k, cv, 30, .20, palancas=False); volante(cv, 30, .17, 3, "plastico", "plastico", .014)
# acelerador a la derecha del conductor
caja(k.trozo(), V(-.13, .56, -.38), (.028, .075, .09), NEGRO, .02); disco(k, V(-.162, .58, -.37), X, .035, .02, "cromo", 18); barrido(k, codos([V(-.170, .58, -.37), V(-.175, .66, -.35), V(-.175, .745, -.32)], .02), .009, "cromo", 8); bola(k, V(-.175, .755, -.318), .024, color("c62a22"), 12, 8)
caja(k, V(-.13, .50, -.44), (.022, .04, .06), GEL, .01)
# butacas y banco
for x in (-.42, .42):
    asiento(k, (x, .52, .13), .50, TEAL, TEAL, respaldo=.48, inclinado=12, cabeza=False, costuras=4, base=False)
    revolucion(k.trozo(), V(x, .10, .02), Y, [(.13, 0), (.13, .012), (.045, .03), (.04, .20), (.09, .215), (.09, .23), (0, .23)], "cromo", 20)
banco(k, (0, .52, 1.42), 1.56, CREMA, .42, 14, 10, 0); f = len(k.f)
loft(k.trozo(), [[V(-.77, .11, z), V(.77, .11, z), V(.77, .345, z), V(-.77, .345, z)] for z in (1.09, 1.70)], GEL); derecho(k, f)
for x in (-.38, .38): caja(k, V(x, .23, 1.086), (.30, .085, .008), "pintura", .008); caja(k, V(x, .285, 1.076), (.04, .007, .006), "cromo", .002)
for x in (-.27, .27): tubo(k, V(x - .10, .40, 1.62), V(x + .10, .40, 1.62), .001, "cromo", 4)
# listones de madera del piso, heladerita, matafuegos, salvavidas y cañas
for x in (-.18, -.06, .06, .18): caja(k.trozo(), V(x, .108, .15), (.055, .008, .86), "madera", .005)
hl = V(0, .235, .62); caja(k.trozo(), hl, (.21, .115, .14), color("c93326"), .02, pasos=2); caja(k, hl + Y * .135, (.22, .025, .15), color("e8e4d8"), .015, pasos=2); mallar_texto(k, "BAIT / LUNCH", hl + V(0, 0, .1405), X, Y, .05, color("e8e4d8"), .002, ancho_max=.32); mallar_texto(k, "BAIT / LUNCH", hl + V(0, 0, -.1405), -X, Y, .05, color("e8e4d8"), .002, ancho_max=.32)
barrido(k, codos([hl + V(-.215, .06, 0), hl + V(-.235, .19, 0), hl + V(.235, .19, 0), hl + V(.215, .06, 0)], .03), .007, "plastico_claro", 6)
sm = V(xb(.9) - .075, .43, .85); revolucion(k.trozo(), sm - Y * .15, Y, [(.045, 0), (.05, .01), (.05, .20), (.02, .235), (.018, .26), (0, .26)], color("c8221c"), 16); caja(k, sm + V(-.01, .125, .01), (.012, .02, .04), NEGRO, .004); disco(k, sm + V(0, -.02, 0), Y, .052, .02, "metal", 16)
def cana(p, d, l, mat):
    p, d = Vector(p), Vector(d).normalized(); g = p + d * .34; k.trozo(); tubo(k, p, g, .013, color("b08a58"), 8); barrido(k, bezier(g, g + d * l * .5, g + d * l + V(.0, -.12, .10), 8), [.0065 - .0006 * i for i in range(9)], mat, 5)
    r = g - d * .05 + V(0, -.03, .045); disco(k, r, X, .03, .035, "metal_osc", 14, bisel=.004); tubo(k, r, r + X * .045, .004, "cromo", 6); bola(k, r + X * .05, .010, NEGRO, 6, 5)
    for t in (.3, .6, .9): revolucion(k, g + d * l * t + V(0, -.03 * t, .03 * t), d, [(.012, -.001), (.012, .001)], "cromo", 8)
for s, dx, mt in ((1, .10, color("c04a20")), (-1, -.16, color("2a5aa0"))): cana(V(s * (xs(1.35) - .08), ys(1.35) - .04, 1.34), V(dx, 1, .32), 1.05, mt)
sv = V(-.62, .625, 1.93); k.trozo()
for i in range(8):
    a0, a1 = math.tau * i / 8, math.tau * (i + 1) / 8; barrido(k, [sv + V(.17 * math.cos(a0 + (a1 - a0) * j / 4), .035, .17 * math.sin(a0 + (a1 - a0) * j / 4)) for j in range(5)], .045, color("d8482a") if i % 2 else color("ece8dc"), 10, tapas=False)
# ---- parabrisas curvo con marco
def pb(u, t):
    """u -1..1 de izquierda a derecha, t 0 abajo 1 arriba."""
    a = abs(u); s = 1 if u >= 0 else -1; pts = bezier(V(0, 0, -1.02), V(.80, 0, -1.02), V(.93, 0, -.22), 20); i = min(19, int(a * 20)); g = a * 20 - i; p = pts[i].lerp(pts[i + 1], g)
    base = cub(p.z, p.x) if p.z < ZC else ys(p.z) + .016 + max(0, .07 - (p.z - ZC) * .4) * (1 - min(1, abs(p.x) / xs(p.z))) 
    al = .36 - .10 * max(0, a - .55) / .45; n = V(p.x * .25, 0, -1 if a < .6 else -.8)
    return V(s * (p.x - .07 * t * min(1, a * 1.2)), base + al * t, p.z + .20 * t * (1 - a * .4))
US = [-1 + i / 12 for i in range(25)]
barrido(c.trozo(), [pb(u, 1) for u in US], .012, "aluminio", 8); barrido(c, [pb(u, 0) for u in US], .013, "aluminio", 8)
for u in (-1, -.52, 0, .52, 1): tubo(c, pb(u, 0), pb(u, 1), .010, "aluminio", 8)
def cristal(nombre, u0, u1):
    g = pieza(nombre, pb((u0 + u1) / 2, 0)); f = len(g.f); n = 8; ss = []
    for i in range(n + 1):
        u = u0 + (u1 - u0) * i / n; a, b = pb(u, .02), pb(u, .98); t = (pb(min(1, u + .02), .5) - pb(max(-1, u - .02), .5)).normalized(); nn = t.cross(b - a).normalized() * .003; m = (a + b) / 2; ss.append([a - nn, a + nn, m + nn, b + nn, b - nn, m - nn])
    loft(g, ss, "vidrio_claro"); derecho(g, f)
cristal("vidrio_lateral_i", -.985, -.535); cristal("vidrio_parabrisas", -.505, -.015); cristal("vidrio_parabrisas_d", .015, .505); cristal("vidrio_lateral_d", .535, .985)
# ---- luces
L = pieza("luces")
for s, mm in ((-1, "sirena_roja"), (1, color("28b050"))):
    p = en_cub(s * .10, -2.36, .012); caja(L, p, (.028, .016, .05), "cromo", .008); bola(L, p + V(s * .018, .008, -.012), .020, mm, 12, 8, (1, .8, 1.6))
    faro_redondo(L, V(s * .30, cub(-2.0, .30) + .055, -2.06), -Z, .045, "cromo", .05); tubo(L, V(s * .30, cub(-2.0, .30) - .01, -2.02), V(s * .30, cub(-2.0, .30) + .02, -2.02), .012, "cromo", 8)
    marca("faro_" + ("d" if s > 0 else "i"), V(s * .30, cub(-2.0, .30) + .055, -2.09))
pp = V(-.80, .66, 2.02); tubo(L, pp, pp + Y * .85, .010, "cromo", 8); disco(L, pp, Y, .025, .02, "cromo", 12); revolucion(L, pp + Y * .85, Y, [(.02, 0), (.024, .01), (.024, .045), (.02, .055), (0, .06)], "luz_atras", 14); disco(L, pp + Y * .915, Y, .026, .008, "plastico", 14)
# ancla en la proa con su cuerda
an = V(0, cub(-2.45, 0) + .03, -2.42); tubo(c.trozo(), an, an + Z * .34, .011, "metal", 8); tubo(c, an + V(-.09, .0, .02), an + V(.09, 0, .02), .009, "metal", 8)
for s in (-1, 1): extruir(c, [(0, 0), (.05, .02), (.045, .15), (.01, .19)], an + V(0, -.004, .01), X * s, Z, .010, "metal", .003)
rollo(c, V(0, cub(-1.98, 0) - .002, -1.95), .13, 3, .010)
# ---- marcas
for i, p in enumerate(((-.42, .52, .13), (.42, .52, .13), (-.52, .52, 1.42), (0, .52, 1.42), (.52, .52, 1.42))): marca("asiento_%d" % (i + 1), p)
marca("humo_motor", (0, 1.2, 2.48)); marca("escape", (0, -.36, 2.72), (0, 0, 1)); marca("tanque", (xs(.2) - .08, .69, .2)); marca("acople", (0, .20, -2.52))
for i, (x, z, d) in enumerate(((1.0, .6, (-1, 0, 0)), (-1.0, .6, (1, 0, 0)), (.62, 2.26, (0, 0, -1)), (-.62, 2.26, (0, 0, -1)))): marca("trepar_%d" % (i + 1), (x, .66 if i < 2 else .13, z), d)
persona((-.42, .52, .13), (.12, .06, -.42), (.12, -.34, -.62), manos=[cv + V(-.16, .03, .02), cv + V(.16, .03, .02)]); persona((.42, .52, .13), (.12, .06, -.42), (.12, -.34, -.62)); persona((-.52, .52, 1.42), (.12, .02, -.42), (.12, -.38, -.50)); persona((.52, .52, 1.42), (.12, .02, -.42), (.12, -.38, -.50))
terminar("lancha", oxido=.15)
