"""Cama de hierro con motor naftero: colcha de retazos, veladores de faros y mesita de luz de trompa."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sueltas import *
empezar(); pintar("ece4d2", "b8322a"); random.seed(9)
LATON, HIERRO, MAD, SAB = color("c79a3c"), "pintura", color("8a5a34"), color("e9e6dc")
c = pieza("carroceria", oxido=.35)
XP, ZC, ZP, BAR = .73, 1.04, -1.04, .40
def poste(x, z, alto):
    tubo(c.trozo(), V(x, .20, z), V(x, alto, z), .023, HIERRO, 12)
    for y in (BAR, alto - .10): disco(c, V(x, y, z), Y, .034, .022, HIERRO, 14, bisel=.006)
    revolucion(c.trozo(), V(x, alto - .005, z), Y, [(.026, 0), (.030, .012), (.018, .024), (.018, .032), (.036, .052), (.043, .078), (.036, .104), (.014, .121), (0, .124)], LATON, 14)
def respaldo(z, alto, arco, barras, y0, frente):
    for s in (-1, 1): poste(s * XP, z, alto)
    top = [V(XP * math.cos(math.pi * i / 16) * -1, alto - .13 + arco * math.sin(math.pi * i / 16) ** .8, z) for i in range(17)]; barrido(c.trozo(), top, .019, HIERRO, 10)
    tubo(c.trozo(), V(-XP, y0, z), V(XP, y0, z), .016, HIERRO, 10); ym = alto - .16; tubo(c, V(-XP, ym, z), V(XP, ym, z), .014, HIERRO, 9)
    for i in range(1, barras):
        x = -XP + 2 * XP * i / barras; t = math.acos(-x / XP) / math.pi; yt = alto - .13 + arco * math.sin(math.pi * t) ** .8; tubo(c.trozo(), V(x, y0, z), V(x, yt, z), .0095, HIERRO, 7)
        bola(c, V(x, (y0 + ym) / 2, z), .021, LATON, 8, 6)
    if arco > .15:                                     # rulos de herrería en el arco
        for s in (-1, 1): barrido(c.trozo(), [V(s * (.15 + (.085 - .009 * k) * math.cos(k * .75)), ym + .11 + (.085 - .009 * k) * math.sin(k * .75), z + .012) for k in range(9)], .008, LATON, 6)
respaldo(ZC, 1.28, .30, 8, .56, 1); respaldo(ZP, .84, .10, 8, .50, -1)
for s in (-1, 1):                                      # largueros en L
    extruir(c.trozo(), [(-.035, 0), (.035, 0), (.035, .006), (-.029, .006), (-.029, .05), (-.035, .05)] if s > 0 else [(-.035, 0), (.035, 0), (.035, -.006), (-.029, -.006), (-.029, -.05), (-.035, -.05)][::-1], V(s * .715, BAR, 0), Y, X * -1, 2.06, HIERRO, .001)
for i in range(9): z = -.90 + .225 * i; tabla(c.trozo(), V(-.69, .385, z), V(.69, .385, z), .09, .018, MAD, Z)
# ejes, horquillas y ruedas
for z in (-.74, .74):
    tubo(c.trozo(), V(-.80, .25, z), V(.80, .25, z), .020, "metal_osc", 10)
    for s in (-1, 1):
        caja(c, V(s * .62, .315, z), (.022, .07, .05), "metal_osc", .006)
        for k in (-1, 1): tubo(c, V(s * .62, .25, z), V(s * .70, .38, z + k * .22), .011, "metal_osc", 7)
for s in (-1, 1): tubo(c, V(s * .73, .21, ZP), V(s * .72, .25, -.74), .013, "metal_osc", 8); tubo(c, V(s * .73, .21, ZC), V(s * .72, .25, .74), .013, "metal_osc", 8)
for nom, s in (("rueda_di", -1), ("rueda_dd", 1)): rueda(nom, V(s * .85, .25, -.74), .25, .085, s, "alambre", .19, dibujo="calle", seg=24)
for nom, s in (("rueda_ti", -1), ("rueda_td", 1)): rueda(nom, V(s * .87, .25, .74), .25, .16, s, "acero", .135, dibujo="tacos", seg=20)
# ---- colchón
k = pieza("interior"); f0 = len(k.f)
def anillo(z, a, b): return superelipse(V(0, .515, z), X, Y, a, b, 7, 36)
loft(k, [anillo(z, a, b) for z, a, b in ((-1.00, .64, .07), (-.985, .675, .098), (-.95, .69, .108), (.95, .69, .108), (.985, .675, .098), (1.0, .64, .07))], SAB); derecho(k, f0)
for y in (.425, .605): barrido(k.trozo(), [V(p.x * 1.0, y, p.z) for p in [V(x * .682, 0, z * .987) for x, z in redondear([(-1, -1), (1, -1), (1, 1), (-1, 1)], .06, 3)]], .009, color("5a78a8"), 6, cerrado=True)
for s in (-1, 1):
    for i in range(7): extruir(k.trozo(), rect(-.012, -.075, .012, .075), V(s * .6915, .515, .38 + .09 * i), Z * -s, Y, .002, color("8fa6c8"))
# ---- colcha de retazos: ancha, cae por los costados y por los pies
TON = ["c8453a", "e8b23c", "3f7f8c", "6a9a4a", "d97f9a", "efe3c4", "5a5fa0", "d9702c"]; NU, NW, SUB = 12, 8, 3; f0 = len(k.f)
def tela(u, w):
    """u: de lado a lado en metros sobre la tela; w: de los pies (0) a la cadera (1)."""
    a = abs(u); s = 1 if u >= 0 else -1; z = -.985 + 1.27 * w
    r = .05; pl = .70 - r
    if a < pl: x, y, n = a, .634, V(0, 1, 0)
    elif a < pl + r * 1.571: h = (a - pl) / r; x, y, n = pl + r * math.sin(h), .634 - r + r * math.cos(h), V(math.sin(h), math.cos(h), 0)
    else: d = a - pl - r * 1.571; x, y, n = .70 + .012 * math.sin(z * 11 + s) * min(1, d / .1), .634 - r - d, V(1, 0, 0)
    y += .016 * math.sin(z * 6 + u * 3) * (a < pl) * max(0, 1 - a / pl) + .012 * (a < pl)
    return V(x * s, y, z), V(n.x * s, n.y, 0)
UM = .885; Vv = []
for i in range(NU * SUB + 1):
    fila = []
    for j in range(NW * SUB + 1):
        u = -UM + 2 * UM * i / (NU * SUB); p, n = tela(u, j / (NW * SUB)); pi, pj = (i % SUB) / SUB, (j % SUB) / SUB
        borde = (pi == 0) or (pj == 0); fila.append(k.vert(p + n * (.002 if borde else .020)))
    Vv.append(fila)
k.trozo(); col = {}
for i in range(NU * SUB):
    for j in range(NW * SUB):
        q = (i // SUB, j // SUB)
        if q not in col:
            op = [t for t in TON if t not in (col.get((q[0] - 1, q[1])), col.get((q[0], q[1] - 1)))]; col[q] = random.choice(op)
        [k.cara(z, color(col[q])) for z in ([Vv[i][j], Vv[i][j + 1], Vv[i + 1][j + 1]], [Vv[i][j], Vv[i + 1][j + 1], Vv[i + 1][j]])]
dos_lados(k, f0)
for w in (0, 1): barrido(k.trozo(), [tela(-UM + 2 * UM * i / 30, w)[0] + tela(-UM + 2 * UM * i / 30, w)[1] * .006 for i in range(31)], .013, color("f1ead8"), 7)
for s in (-1, 1): barrido(k.trozo(), [tela(s * UM, j / 12)[0] + X * s * .016 for j in range(13)], .012, color("f1ead8"), 7)
# doblez de sábana contra las caderas
barrido(k.trozo(), [V(-.70 + 1.40 * i / 12, .655 + .006 * math.sin(i * 1.9), .305 + .010 * math.sin(i * 2.3)) for i in range(13)], .040, SAB, 10, ovalo=(1.0, .55), giro_ref=Y)
# ---- almohadas
for s in (-1, 1):
    almohada(k, V(s * .345, .84, .90), (.33, .10, .235), SAB if s < 0 else color("d8c8e4"), (X, V(0, .28, -1), V(0, 1, .28)), seg=14)
    almohada(k, V(s * .35, .655, .60), (.31, .045, .26), color("d8c8e4") if s < 0 else SAB)
almohada(k, V(.02, .80, .74), (.15, .055, .15), color("c8453a"), (V(1, .5, 0), V(.12, -.24, -1), V(-.5, 1, -.24)))
mallar_texto(k, "Zzz", V(.02, .80, .74) + V(.12, -.24, -1).normalized() * .068, -V(1, .5, 0).normalized(), V(-.5, 1, -.24).normalized(), .10, color("f6f0e0"), .003, "Bangers.ttf", .18)
# ---- pies ajenos que asoman abajo de la colcha (con etiqueta)
VER = color("8fa878")
for s, gz in ((-1, 14), (1, -26)):
    v0 = len(k.v); b = V(.13 * s + .30, .665, -.93); barrido(k.trozo(), [b + V(0, -.01, .06), b + V(0, .0, -.02), b + V(0, .05, -.055), b + V(0, .12, -.065), b + V(0, .17, -.06)], [.040, .045, .046, .050, .040], VER, 12, ovalo=(1, .62), giro_ref=X)
    for i in range(5): t = b + V(s * (-.040 + .021 * i), .195 - .009 * i - (.004 if i == 0 else 0), -.066); bola(k, t, .0165 if i == 0 else .0115, VER, 8, 6, (1, 1.35, 1)); caja(k, t + V(0, .010, -.013), (.007 if i else .010, .006, .003), color("5b4a3a"), .002, pasos=1)
    k.mover(v0, giro(b, V(0, 0, 1), gz))
v0 = len(k.v); et = V(.50, .80, -1.075); extruir(k.trozo(), redondear([(-.030, -.05), (.030, -.05), (.030, .05), (-.030, .05)], .01, 2), et, -X, V(0, 1, -.05), .003, color("e8d9a8")); mallar_texto(k, "5 MORE", et + V(0, .012, -.0025), -X, Y, .015, "interior_negro", .001, "Bungee-Regular.ttf"); mallar_texto(k, "MINUTES", et + V(0, -.012, -.0025), -X, Y, .013, "interior_negro", .001, "Bungee-Regular.ttf"); cuerda(k, [et + V(0, .045, 0), V(.485, .865, -1.045), V(.475, .855, -.995)], .0025)
# ---- mesita de luz como trompa
m = V(0, .47, -1.27)
caja(c.trozo(), m, (.24, .20, .15), MAD, .012); caja(c, m + V(0, .212, 0), (.265, .013, .172), MAD, .008); caja(c, m + V(0, -.195, 0), (.25, .015, .16), MAD, .006)
for y, a in ((.09, .035), (-.08, .0)):
    caja(c, m + V(0, y, -.155 - a), (.205, .070, .012 + a), MAD, .006); revolucion(c.trozo(), m + V(0, y, -.167 - 2 * a), -Z, [(.008, 0), (.008, .012), (.017, .020), (.015, .031), (0, .034)], LATON, 12)
for s in (-1, 1): tubo(c.trozo(), V(s * .19, .28, -1.38), V(s * .19, .28, ZP + .2), .013, "metal_osc", 8); tubo(c, V(s * .19, .28, ZP + .25), V(s * .22, .40, -.80), .012, "metal_osc", 8); tubo(c, V(s * .20, .62, -1.13), V(s * .20, .665, ZP), .010, "metal_osc", 8)
patente(c, m + V(0, -.155, -.176), V(0, 0, -1), "SNOOZE", .25, .085)
barrido(k.trozo(), [m + V(.07, .145, -.225), m + V(.075, .165, -.25), m + V(.08, .11, -.275), m + V(.085, .03, -.262), m + V(.05, -.005, -.275)], [.022, .026, .026, .024, .018], color("c8453a"), 9, ovalo=(1, .5))          # media que cuelga del cajón
# despertador
d = m + V(-.14, .305, -.04); revolucion(k.trozo(), d, -Z, [(0, -.035), (.055, -.032), (.064, -.02), (.064, .025), (.057, .032), (.055, .026), (0, .026)], color("c8322a"), 22); disco(k, d - Z * .027, -Z, .054, .003, color("f4f0e4"), 20)
for a, l in ((60, .030), (-20, .042)): r = math.radians(a); e = V(-math.sin(r), math.cos(r), 0); tubo(k, d - Z * .031, d - Z * .031 + e * l, .0035, "interior_negro", 5)
for s in (-1, 1): revolucion(k.trozo(), d + V(s * .036, .056, 0), V(s * .5, 1, 0), [(.026, 0), (.025, .012), (.014, .024), (0, .027)], LATON, 12); tubo(k, d + V(s * .03, -.05, 0), d + V(s * .045, -.082, 0), .006, LATON, 6)
barrido(k, [d + V(-.03, .09, 0), d + V(0, .115, 0), d + V(.03, .09, 0)], .005, LATON, 6)
# osito atado como mascarón
o = m + V(.10, .225, -.05); PEL, PEC = color("a9743c"), color("d8b27a")
for p, r, e, mt in ((V(0, .085, 0), .075, (1, 1.12, .92), PEL), (V(0, .075, -.030), .052, (1, 1.15, .95), PEC), (V(0, .215, -.008), .063, (1.05, 1, 1), PEL), (V(0, .200, -.058), .028, (1.1, .85, .9), PEC), (V(0, .212, -.083), .010, (1.3, .9, .8), "interior_negro")): bola(k, o + p, r, mt, 12, 7, e)
for s in (-1, 1):
    bola(k, o + V(s * .050, .268, 0), .024, PEL, 9, 7, (1, 1, .6)); bola(k, o + V(s * .024, .232, -.060), .0085, "interior_negro", 7, 5)
    bola(k, o + V(s * .058, .025, -.075), .032, PEL, 10, 7, (.9, 1, 1.35)); bola(k, o + V(s * .058, .028, -.115), .020, PEC, 8, 6, (1, 1.1, .4)); tubo(k, o + V(s * .062, .13, -.01), o + V(s * .125, .185, -.055), .021, PEL, 8, r2=.024); bola(k, o + V(s * .128, .188, -.058), .025, PEL, 8, 6)
cinta(k, o + V(0, .070, .0), o + V(0, .105, .0), .0775, seg=14)
# ---- veladores de faros sobre los postes de los pies
lu = pieza("luces")
for s, nom in ((-1, "i"), (1, "d")):
    b = V(s * XP, .70, ZP); e = b + V(0, .02, -.13); q = V(0, -.10, -1).normalized()
    barrido(c.trozo(), codos([b, e, e + V(0, .10, -.02)], .03), .011, LATON, 8); cinta(c, b - Y * .035, b + Y * .035, .030)
    p = e + V(0, .12, -.02); revolucion(lu.trozo(), p, q, [(0, -.055), (.022, -.05), (.024, .0), (.018, .02), (.016, .05)], LATON, 12); bola(lu, p + q * .085, .034, "luz_delantera", 14, 9, (1, 1, 1.15)); tubo(c, e + V(0, .09, -.02), p, .013, LATON, 8)
    f0 = len(lu.f); PAN = color("e6c98c" if s < 0 else "d88a8a"); nv = 20; g = []
    for r, a in ((.060, -.035), (.085, .035), (.125, .135)): g.append([lu.vert(p + q * a + (X * math.cos(math.tau * i / nv) + X.cross(q) * math.sin(math.tau * i / nv)) * (r * (1 + (.018 if i % 2 else 0)))) for i in range(nv)])
    lu.trozo()
    for A, B in zip(g, g[1:]):
        for i in range(nv): j = (i + 1) % nv; lu.cara([A[i], A[j], B[j], B[i]], PAN)
    n0 = len(lu.f); a_, b_, d_ = [lu.v[x] for x in lu.f[f0][:3]]
    if (b_ - a_).cross(d_ - a_).dot((a_ + d_) / 2 - (p + q * .0)) < 0:
        for i in range(f0, n0): lu.f[i] = lu.f[i][::-1]
    dos_lados(lu, f0)
    for r, a in ((.061, -.035), (.127, .135)): barrido(lu.trozo(), [p + q * a + (X * math.cos(math.tau * i / nv) + X.cross(q) * math.sin(math.tau * i / nv)) * r for i in range(nv)], .005, LATON, 5, cerrado=True)
    for i in range(10): w = p + q * .137 + (X * math.cos(math.tau * i / 10) + X.cross(q) * math.sin(math.tau * i / 10)) * .127; tubo(lu, w, w - Y * .028, .003, LATON, 4); bola(lu, w - Y * .032, .006, LATON, 5, 4)
    tubo(lu, p + q * .02 - Y * .02, p + q * .03 - Y * .11, .0022, LATON, 4); bola(lu, p + q * .03 - Y * .115, .007, LATON, 6, 5)
    marca("faro_" + nom, p + q * .14, q)
    z = V(s * XP, .62, ZC + .035); revolucion(lu.trozo(), z, Z, [(0, -.015), (.040, -.015), (.042, .010), (.036, .014)], "cromo", 16); revolucion(lu, z, Z, [(.036, .012), (.026, .026), (0, .032)], "luz_trasera", 16)
# ---- bandeja del desayuno = tablero
bd = V(-.02, .895, -.22); caja(k.trozo(), bd, (.60, .008, .135), MAD, .005)
for s in (-1, 1): caja(k, bd + Z * s * .135, (.60, .022, .007), MAD, .004); caja(k, bd + X * s * .60, (.007, .022, .14), MAD, .004); [tubo(k, bd + V(s * .56, -.005, h * .11), bd + V(s * .58, -.215, h * .13), .010, MAD, 7) for h in (-1, 1)]
revolucion(k.trozo(), bd + V(-.12, .062, -.055), V(0, .45, 1), [(0, -.045), (.045, -.04), (.063, -.004), (.063, .004)], 'cromo', 18); reloj(k, bd + V(-.12, .062, -.055), V(0, .45, 1), V(0, 1, -.45), .058, .3, texto="MPZ"); caja(k, bd + V(-.12, .025, -.075), (.03, .03, .02), "metal_osc", .005)
pl = bd + V(.17, .012, .0); revolucion(k.trozo(), pl, Y, [(0, 0), (.05, 0), (.095, .014), (.093, .018), (.05, .006), (0, .006)], color("f3f1ea"), 20); disco(k, pl + V(-.02, .010, .015), Y, .036, .006, color("fbfaf4"), 12, bisel=.002); bola(k, pl + V(-.018, .014, .013), .015, color("f2b21c"), 10, 6, (1, .7, 1))
for i in range(2): barrido(k.trozo(), [pl + V(.022 + .02 * i + .004 * math.sin(j * 1.7), .013 + .003 * (j % 2), -.045 + .02 * j) for j in range(6)], .007, color("a03a28"), 5, ovalo=(1.2, .4), giro_ref=X)
tz = bd + V(.42, .010, .02); revolucion(k.trozo(), tz, Y, [(0, 0), (.034, 0), (.038, .01), (.038, .088), (.034, .088), (.033, .070), (0, .070)], color("3f7f8c"), 18); disco(k, tz + Y * .071, Y, .033, .002, color("3a2214"), 14); barrido(k, bezier3(tz + V(.036, .072, 0), tz + V(.075, .08, 0), tz + V(.075, .015, 0), tz + V(.036, .02, 0), 7), .006, color("3f7f8c"), 6); mallar_texto(k, "NOPE", tz + V(0, .045, .0385), X, Y, .022, "interior_negro", .001, "Bangers.ttf", .045)
# ---- volante con palo larguísimo hasta los pies de la cama
cv = V(-.36, 1.035, .11); e = V(0, math.sin(math.radians(30)), math.cos(math.radians(30))); a = cv - e * .10; pie = V(-.36, .80, ZP)
tubo(c.trozo(), cv - e * .02, a, .015, "metal", 10); tubo(c, a, pie + (a - pie) * .0, .014, color("c9a063"), 10); bola(c, a, .021, "metal_osc", 10, 7); cinta(c, pie.lerp(a, .02), pie.lerp(a, .07), .020); cinta(c, a.lerp(pie, .03), a.lerp(pie, .08), .018); disco(c, cv - e * .028, e, .034, .02, "plastico", 14); volante(cv, 30, .175, 4, "goma", LATON, .015)
for s in (-1, 1): tubo(c, pie.lerp(a, .33) + V(s * .0, 0, 0), V(-.36 + s * .10, .65, -.62), .007, "metal_osc", 6)
# ---- motor atrás de la cabecera, con chimeneas cromadas
for s in (-1, 1): tubo(c.trozo(), V(s * .30, .37, .80), V(s * .30, .37, 1.52), .016, "metal_osc", 9); tubo(c, V(s * .30, .37, 1.50), V(s * .30, .60, ZC), .011, "metal_osc", 8)
for i in range(4): tabla(c.trozo(), V(-.36, .395, 1.15 + .105 * i), V(.36, .395, 1.15 + .105 * i), .096, .02, MAD, Z)
mo = pieza("motor", V(0, .405, 1.30), "carroceria"); motor_chico(mo, V(0, .405, 1.28), "c03020", esc=1.25)
for s in (-1, 1): barrido(c.trozo(), codos([V(s * .12, .62, 1.24), V(s * .26, .62, 1.24), V(s * .52, .64, 1.17), V(s * .56, 1.42, 1.17), V(s * .62, 1.52, 1.22)], .06), .021, "cromo", 10); [disco(c, V(s * (.52 + .0205 * h), .72 + .19 * h * 2, 1.17), Y, .027, .012, "metal_osc", 12) for h in (0, 1)]; tubo(c, V(s * .535, .95, 1.17), V(s * XP * .77, .95, ZC), .008, "metal_osc", 6)
cadena(c.trozo(), V(.235, .47, 1.28), V(.235, .25, .74), .032, .075); tubo(c, V(.14, .47, 1.28), V(.25, .47, 1.28), .011, "metal", 8)
bidon(k, V(-.27, .515, 1.42), (.075, .10, .055), "c8322a", texto="ZZZ-95")
patente(c, V(0, .36, 1.535), V(0, .05, 1), "NAP 2 GO", .30, .095)
# cartel de hotel colgado de la cabecera
h = V(.0, 1.10, ZC + .035); extruir(c.trozo(), redondear([(-.20, -.075), (.20, -.075), (.20, .075), (-.20, .075)], .02, 3), h, X, Y, .010, color("2f6a4a"), .003); mallar_texto(c, "DO NOT DISTURB", h + V(0, .018, .0055), X, Y, .042, color("f4ecd4"), .001, "Bungee-Regular.ttf", .36); mallar_texto(c, "(DRIVER ASLEEP)", h + V(0, -.036, .0055), X, Y, .028, color("f2c83c"), .001, "Bungee-Regular.ttf", .32)
for s in (-1, 1): cuerda(c, [h + V(s * .17, .07, 0), h + V(s * .15, .17, -.01), V(s * .14, 1.285, ZC + .022)], .004)
# bandera: calzoncillo a lunares en el poste
mst = V(XP, 1.22, ZC + .045); top = mst + V(.02, .74, .05); tubo(c.trozo(), mst - Y * .25, top, .010, color("c9a063"), 8); [cinta(c, mst - Y * (.05 + q), mst - Y * q, .019) for q in (.02, .16)]
f0 = len(c.f); pol = [(.0, .0), (.40, .0), (.41, -.25), (.24, -.26), (.205, -.14), (.17, -.26), (0, -.25)]; Bt = V(0, 0, 1); ond = lambda a, b: top + V(.02 * math.sin(a * 14 + b * 5) - .0, -.02 + b - a * .12, .012 + a)
def pano(puntos, dx, mt):
    bm = bmesh.new(); bm.faces.new([bm.verts.new((x, y, 0)) for x, y in puntos]); 
    for t in range(1, 10): bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(t * .045, 0, 0), plane_no=(1, 0, 0))
    bmesh.ops.triangulate(bm, faces=bm.faces); c.trozo()
    for f in bm.faces: c.cara([c.vert(ond(v.co.x, v.co.y) + X * dx) for v in f.verts], mt)
    bm.free()
pano(pol, 0, color("f3efe6")); dos_lados(c, f0)
for x, y in ((.06, -.07), (.16, -.05), (.27, -.075), (.36, -.05), (.08, -.17), (.33, -.17), (.20, -.10), (.13, -.215), (.28, -.215), (.38, -.225)):
    for dx, sg in ((.005, 1), (-.005, -1)):
        n = [(x + .017 * math.cos(math.tau * i / 9) * -sg, y + .017 * math.sin(math.tau * i / 9)) for i in range(9)]; f1 = len(c.f); pano(n, dx, color("d23a3a"))
        for i in range(f1, len(c.f)):
            A, B, C = [c.v[z] for z in c.f[i][:3]]
            if (B - A).cross(C - A).x * sg < 0: c.f[i] = c.f[i][::-1]
# ---- marcas
marca("asiento_1", (-.36, .72, .55)); marca("asiento_2", (.36, .72, .55)); marca("humo_motor", (0, .85, 1.28)); marca("escape", (.64, 1.55, 1.23), (.3, 1, .2)); marca("tanque", (-.27, .64, 1.42)); marca("acople", (0, .37, 1.55), (0, 0, 1))
for i, (x, y, z, dd) in enumerate(((.80, .62, -.2, (-1, 0, 0)), (-.80, .62, -.2, (1, 0, 0)), (.45, 1.25, 1.12, (0, 0, -1)), (-.45, 1.25, 1.12, (0, 0, -1)))): marca("trepar_%d" % (i + 1), (x, y, z), dd)
persona((-.36, .72, .55), (.11, .06, -.42), (.12, .02, -.80), manos=[cv + V(-.17, .02, .02), cv + V(.17, .02, .02)]); persona((.36, .72, .55), (.11, .06, -.42), (.12, .02, -.80))
terminar("cama", oxido=.3)
