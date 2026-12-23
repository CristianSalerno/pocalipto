"""27 · Bus escolar con trompa: la escuela primaria No Brainer."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from grandes import *
import letras_rusas; letras_rusas.instalar(globals())
empezar(); pintar("e39a0c")
P1, NEG, DEN = "pintura", "plastico", color("a9b3a0")
PISO, ZA, ZT, RR = 1.0, -2.5, 2.5, .46
p = pieza("carroceria", oxido=.25); it = pieza("interior"); lu = pieza("luces")
KD = dict(z_parabrisas=(-2.14, -2.00), z_luneta=(4.56, 4.50), y_bajo=.52, techo=[(-2.0, 2.86), (1, 2.88), (4.5, 2.86)], ancho=(1.20, 1.15), canto=.13, corona=.13,
          rf=(.17, .14), rr=(.20, .16), comba_f=.10, comba_r=.03, panza=.012, n=(8, 5, 14))
k = firme(cabina(KD))
lados = ((1, "d"), (-1, "i"))
L = lambda q, s: q if s > 0 else q.espejo()
PX = lambda pol: Prisma("x", pol, 0, 3)
arT = Prisma("x", circulo(ZT, .44, .55), -3, 3)
# ---------------------------------------------------------------- ventanas y puerta
vent = [PX(rect(-1.74, 1.78, -1.03, 2.50, .06))] + [PX(rect(-.86 + .85 * i, 1.78, -.13 + .85 * i, 2.50, .06)) for i in range(6)]
pard = [Prisma("z", redondear([(.035, 1.76), (1.02, 1.76), (.99, 2.56), (.035, 2.56)], .06), -3, -1.6)]; pard.append(pard[0].espejo())
z0, zm, z1 = -1.82, -1.44, -1.06
puer = PX(rect(z0, .56, z1, 2.62, .04))
lun = [Prisma("z", rect(.44, 1.80, 1.00, 2.48, .06), 4, 6)]; lun.append(lun[0].espejo())
eme = Prisma("z", rect(-.36, .80, .36, 2.58, .05), 4, 6); vem = [Prisma("z", rect(-.28, 1.80, .28, 2.48, .05), 4, 6), Prisma("z", rect(-.28, 1.02, .28, 1.50, .05), 4, 6)]
k.panel(p, P1, fuera=[arT, puer.mas(.006), eme.mas(.005)] + pard + lun + [L(q, s) for q in vent[1:] for s in (1, -1)] + [vent[0].espejo()], espesor=.045, mat_dentro=DEN, mat_canto=DEN)
k.panel(p, P1, [eme], vem, espesor=.045, mat_dentro=DEN, mat_canto=DEN, corrido=.004)
for n, q in enumerate(vent, 1):
    for s, l in lados:
        if n == 1 and s > 0: continue
        r = L(q, s); m = (q.pol[0][0] + q.pol[len(q.pol) // 2][0]) / 2
        v = pieza("vidrio_%d%s" % (n, l), k.punto_costado(m, 2.14, s)[0]); k.vidrio(v, r, marco=.016)
        for y in (2.16,): k.panel(v, "aluminio", [r, Prisma("x", rect(-3, y - .014, 6, y + .014), -3, 3)], corrido=-.002, espesor=.02)
        k.panel(v, "aluminio", [r.mas(-.012)], [r.mas(-.030)], corrido=-.003, espesor=.018)
        for z in (-.12, .12): caja(v, k.punto_costado(m + z, 2.185, s)[0] - X * s * .035, (.008, .012, .022), "metal_osc", .003, pasos=1)
v = pieza("vidrio_parabrisas", V(0, 2.16, -2.1))
for q in pard: k.vidrio(v, q, marco=.022)
v = pieza("vidrio_luneta", V(0, 2.14, 4.54))
for q in lun + vem: k.vidrio(v, q, marco=.018)
# puerta plegable: dos hojas; la segunda cuelga de la primera
b1 = V(1.17, 1.5, z0); b2 = V(1.17, 1.5, zm)
h1 = pieza("puerta_1d", b1, oxido=.2); h2 = pieza("puerta_1d_hoja", b2, "puerta_1d", oxido=.2)
for h, a, b, nv in ((h1, z0, zm - .004, "vidrio_1d"), (h2, zm + .004, z1, "vidrio_1d_hoja")):
    ho = PX(rect(a, .56, b, 2.62, .03)); vs = [PX(rect(a + .055, .74, b - .055, 1.52, .04)), PX(rect(a + .055, 1.62, b - .055, 2.52, .04))]
    k.panel(h, P1, [ho], vs, espesor=.04, mat_dentro=DEN, mat_canto=NEG)
    g = pieza(nv, k.punto_costado((a + b) / 2, 1.6, 1)[0], h.nombre)
    for q in vs: k.vidrio(g, q, marco=.016)
k.panel(h1, "goma", [PX(rect(zm - .02, .58, zm + .001, 2.60))], corrido=.006, espesor=.02)
cano(h2, [V(1.12, 1.25, zm + .06), V(1.04, 1.25, zm + .06), V(1.04, 1.75, zm + .06), V(1.12, 1.75, zm + .06)], .011, "cromo", .03, 8)
# burlete del marco de la puerta
k.panel(p, "goma", [puer.mas(.03)], [puer.mas(.006)], corrido=.006, espesor=.03)
# ---------------------------------------------------------------- trompa: guardabarros anchos y capó angosto
caj = Prisma("y", agrandar(contorno(1.20, -2.14, 4.56, (.17, .14), (.15, .13), .10, .04), -.035), 0, 2.2)
f = cuerpo(dict(zf=-3.42, zr=-1.62, ancho=1.13, hombro=[(-3.42, 1.10), (-3.0, 1.18), (-2.5, 1.23), (-1.62, 1.21)], bajo=[(0, .56)], perfil=[(0, .03), (.5, 0), (1, .02)],
    frente=[(0, .03), (.5, 0), (1, .07)], cola=[(0, 0)], ruedas=[(ZA, .44, .55)], aleta=.03, corona=.02, canto=.10, rf=(.30, .30), rr=(.05, .05), comba_f=.07, n=(8, 6, 12)))
c = cuerpo(dict(zf=-3.42, zr=-1.62, ancho=.86, hombro=[(-3.42, 1.46), (-3.1, 1.56), (-2.6, 1.63), (-2.0, 1.69)], bajo=[(0, 1.06)], perfil=[(0, -.03), (.5, 0), (1, .05)],
    frente=[(0, .02), (.4, 0), (1, .09)], corona=.055, canto=.11, rf=(.24, .22), rr=(.05, .05), comba_f=.07, planta=[(-3.42, .84), (-2.6, .95), (-2.0, 1)], n=(10, 5, 8), niveles=[0, .3, .6, 1],
    bulto=lambda x, z: .022 * math.exp(-((abs(x) - .40) / .05) ** 2)))
arD = Prisma("x", circulo(ZA, .44, .55), -3, 3)
fa = Prisma("z", rect(.60, .84, .95, 1.03, .03), -4, -2.95); par = Prisma("z", rect(-.52, 1.10, .52, 1.42, .05), -4, -3.0)
f.panel(p, P1, fuera=[arD, caj, fa, fa.espejo(), Prisma("y", rect(-.60, -3.25, .60, -1), .9, 2)], espesor=.03)
cp = pieza("capo", V(0, 1.72, -2.16), oxido=.2)
c.panel(cp, P1, fuera=[caj, par, Prisma("x", rect(-5, 0, 0, 1.10), -3, 3)], espesor=.025, mat_dentro="metal_osc")
c.panel(cp, "interior_negro", [Prisma("x", rect(-2.95, 1.28, -2.45, 1.44, .02), -3, 3)], corrido=.001, canto=False)
for i in range(6): c.panel(cp, P1, [Prisma("x", rect(-2.94 + .083 * i, 1.28, -2.90 + .083 * i, 1.44), -3, 3)], corrido=.010, espesor=.012)
parrilla(p, c, par, "h", 7, NEG, .06, .02, "metal", grosor=.008)
for s, l in lados:
    q = L(fa, s); g = pieza("lente_d" + l, f.punto_frente(s * .77, .935)[0]); faro(lu, f, q, lente=g, hondo=.06, focos=2, marco=.014, mat_marco="metal")
    luz(lu, *f.punto_frente(s * .90, 1.09), .035, "luz_giro"); g = c.punto_costado(-2.35, 1.62, s); caja(cp, g[0] + g[1] * .012, (.012, .05, .02), "goma", .008)
mallar_texto(cp, "ПРОГРЕСС", c.punto_frente(0, 1.485)[0] + V(0, 0, -.012), -X, V(0, 1, .3), .055, "cromo", .012)
bu = pieza("paragolpes_del", V(0, .66, -3.5), oxido=.35)
pts = [V(x, .66, -3.50 + .10 * abs(x / 1.16) ** 3) for x in [i * 1.16 / 8 for i in range(-8, 9)]]
barrido(bu, [pts[0] + V(.0, 0, .28)] + pts + [pts[-1] + V(0, 0, .28)], .13, "metal_osc", 16, ovalo=(1, .30), giro_ref=Y)
for s in (-1, 1): caja(bu, V(s * .42, .62, -3.38), (.05, .07, .16), "metal_osc", .01); revolucion(bu, V(s * .42, .66, -3.54), -Z, [(.022, 0), (.022, .012), (0, .016)], "cromo", 8)
chapita(bu, V(0, .66, -3.545), -Z, "ЗВД 06-66", .34, .115)
# ---------------------------------------------------------------- techo: cartel, luces de aviso, escotilla
def cartel(z, s):
    q = k.punto_frente(0, 2.70, s > 0)[0]; n = V(0, .10, s).normalized(); e = X * s
    c0 = V(0, 2.71, q.z + s * .022)
    extruir(p, rect(-.56, -.085, .56, .085, .03), c0, e, n.cross(e), .05, P1, .008); mallar_texto(p, "НА РАБОТУ", c0 + n * .025, e, n.cross(e), .115, "interior_negro", .004, ancho_max=1.0)
    for sx in (-1, 1):
        for x, m in ((.70, "luz_giro"), (.92, "luz_trasera")):
            a, na = k.punto_frente(sx * x, 2.70, s > 0); na = V(0, 0, s); disco(p, a + na * .012, na, .088, .05, "interior_negro", 16); luz(lu, a + na * .035, na, .066, m)
            barrido(p, [a + na * .02 + V(math.cos(t), math.sin(t), 0) * .085 for t in [math.pi * i / 8 for i in range(9)]], .035, "interior_negro", 4, ovalo=(.12, 1), giro_ref=V(1, 0, 0))
cartel(-2, -1); cartel(4.5, 1)
for z in (.2, 3.1):
    y = k.punto_arriba(0, z)[0].y; caja(p, V(0, y + .02, z), (.32, .035, .32), P1, .02, afinar=(.92, .92)); caja(p, V(0, y + .06, z), (.24, .012, .24), "metal", .01)
for z in (-1.75, 4.3):
    for x in (-.22, 0, .22): a, n = k.punto_arriba(x, z); luz(lu, a + n * .01, n, .022, "luz_giro" if z < 0 else "luz_trasera")
for z in [-.90 + .85 * i for i in range(6)]:                       # costillas del techo
    for s in (-1, 1):
        q = [k.punto_costado(z, y, s) for y in (2.56, 2.66)] + [k.punto_arriba(s * x, z) for x in (1.06, .95, .7, .35, 0)]
        barrido(p, [a + n * .003 for a, n in q], .02, P1, 4, False, ovalo=(1, .45), giro_ref=Z)
# ---------------------------------------------------------------- costados: molduras negras y nombre
for s, l in lados:
    ini = -.99 if s > 0 else -1.84
    for y, r, tr in ((1.66, .030, [(ini, 4.34)]), (1.18, .030, [(ini, 4.34)]), (.80, .030, [(ini, 2.05), (2.95, 4.34)])):
        for a, b in tr: qa, qb = k.punto_costado(a, y, s), k.punto_costado(b, y, s); recta(p, qa[0], qb[0], qa[1], r, .014, NEG)
    x = k.punto_costado(1.7, 1.42, s)[0].x + s * .002
    mallar_texto(p, "ЗАВОД № 4 — И ОБРАТНО", V(x, 1.42, 1.72), -Z * s, Y, .24, "interior_negro", .004, ancho_max=3.7)
    mallar_texto(p, "13", V(k.punto_costado(4.0, 1.0, s)[0].x + s * .002, .99, 3.98), -Z * s, Y, .20, "interior_negro", .004)
    for z in (-.95, 1.7, 4.25): a, n = k.punto_costado(z, 1.29, s); luz(lu, a, n, .022, "luz_giro" if z < 4 else "luz_trasera")
    e = pieza("espejo_" + l, V(s * 1.10, 1.95, -2.02)); q = V(s * 1.42, 2.02, -2.16)
    cano(e, [V(s * 1.08, 2.42, -2.0), q + V(0, .36, 0), q + V(0, -.30, 0), V(s * 1.08, 1.72, -2.0)], .010, NEG, .05, 7)
    caja(e, q + V(-s * .0, .06, .02), (.095, .17, .022), NEG, .018); extruir(e, rect(-.083, -.155, .083, .155, .015), q + V(0, .06, .0425), X, Y, .002, "espejo")
    caja(e, q + V(0, -.19, .02), (.085, .065, .022), NEG, .018); extruir(e, rect(-.074, -.054, .074, .054, .015), q + V(0, -.19, .0425), X, Y, .002, "espejo")
    q = V(s * .98, 1.52, -3.40); cano(e, [V(s * .90, 1.20, -3.10), V(s * .96, 1.42, -3.32), q], .010, NEG, .05, 7); d = V(-s * .2, .1, 1).normalized()   # espejo ojo de pez
    revolucion(e, q, d, [(0, -.05), (.05, -.045), (.085, -.02), (.09, .0)], NEG, 12); revolucion(e, q, d, [(.088, .0), (.06, .022), (0, .034)], "espejo", 12)
# brazo de pare (gira en Y desde su bisagra)
st = pieza("cartel_pare", V(-1.215, 1.42, -1.62)); oc = [(.21 * math.cos(math.pi / 8 + math.pi / 4 * i) / .924, .21 * math.sin(math.pi / 8 + math.pi / 4 * i) / .924) for i in range(8)]
q = V(-1.262, 1.42, -1.30); caja(p, V(-1.205, 1.42, -1.62), (.02, .13, .035), "interior_negro", .01); caja(st, V(-1.235, 1.42, -1.56), (.012, .035, .09), "metal", .006)
extruir(st, oc, q, Z, Y, .010, color("e8e6de"), .002); extruir(st, agrandar(oc, -.018), q, Z, Y, .014, color("b3150f"), .001); mallar_texto(st, "СТОЙ", q - X * .007, Z, Y, .13, color("e8e6de"), .003, ancho_max=.32); mallar_texto(st, "СТОЙ", q + X * .007, -Z, Y, .13, color("e8e6de"), .003, ancho_max=.32)
for sy in (-1, 1): luz(st, q + V(-.008, sy * .155, 0), -X, .022, "luz_trasera")
# ---------------------------------------------------------------- cola
for s, l in lados:
    g = pieza("lente_t" + l, V(s * .85, 1.35, 4.56))
    for x, y, r, m in ((.86, 1.42, .085, "luz_trasera"), (.60, 1.42, .085, "luz_giro"), (.86, 1.18, .045, "luz_atras")):
        a, _ = k.punto_frente(s * x, y, True); disco(p, a + Z * .004, Z, r * 1.25, .018, "interior_negro", 18); luz(g, a + Z * .016, Z, r, m, alto=.028)
q = k.punto_frente(0, 1.63, True)[0]; mallar_texto(p, "ВЫХОДА НЕТ", q + Z * .006, X, Y, .07, color("a3140f"), .003, ancho_max=.62)
q = k.punto_frente(0, 1.55, True)[0]; mallar_texto(p, "(WELDED FOR YOUR SAFETY)", q + Z * .006, X, Y, .035, "interior_negro", .003, ancho_max=.6)
for y in (.98, 1.3, 1.72, 2.35): caja(p, k.punto_frente(.375, y, True)[0] + Z * .012, (.03, .035, .012), "metal", .005)
for i in range(7): a = k.punto_frente(-.375, .9 + i * .25, True)[0]; caja(p, a + Z * .008, (.02, .045, .008), "oxido", .006, pasos=1)          # puntos de soldadura
for s in (-1, 1): q = k.punto_frente(s * .74, .98, True)[0]; mallar_texto(p, "TODAY: WORK" if s < 0 else "TOMORROW: WORK", q + Z * .007, X, Y, .075, "interior_negro", .003, ancho_max=.54)
bt = pieza("paragolpes_tras", V(0, .62, 4.64), oxido=.35)
pts = [V(x, .62, 4.68 - .06 * abs(x / 1.18) ** 3) for x in [i * 1.18 / 8 for i in range(-8, 9)]]; barrido(bt, [pts[0] - V(0, 0, .42)] + pts + [pts[-1] - V(0, 0, .42)], .12, "metal_osc", 14, ovalo=(1, .28), giro_ref=Y)
chapita(p, k.punto_frente(.0, .90, True)[0] + Z * .012, Z, "ЗВД 06-66")
# ---------------------------------------------------------------- ruedas y chasis
for s, l in lados:
    rueda("rueda_d" + l, (s * .97, RR, ZA), RR, .25, s, "utilitaria", .27, mat=color("d9d4c6"), seg=24)
    rw = rueda("rueda_t" + l, (s * 1.00, RR, ZT), RR, .25, s, "utilitaria", .27, mat=color("d9d4c6"), seg=24)
    revolucion(rw, V(s * .70, RR, ZT), X * s, [(.25, -.10), (.36, -.125), (.445, -.115), (.46, -.09), (.46, .09), (.445, .115), (.36, .125), (.25, .10), (.25, -.08)], "goma", 18); disco(rw, V(s * .66, RR, ZT), X * s, .26, .02, "metal_osc", 16)
    tubo(pieza("rueda_t" + l), V(s * .74, RR, ZT), V(s * .96, RR, ZT), .13, "metal_osc", 14)
    tubo(p, V(s * .42, .72, -3.35), V(s * .42, .72, 4.45), .07, "metal_osc", 4, giro_ref=V(0, 1, 1))
    for z in (ZA, ZT): barrido(p, bezier(V(s * .5, .74, z - .62), V(s * .5, .52, z), V(s * .5, .74, z + .62), 8), .035, "metal_osc", 6, ovalo=(1, .9)); tubo(p, V(s * .5, .5, z + .12), V(s * .56, .92, z + .3), .03, "metal", 8)
    caja(p, V(s * 1.08, .30, ZT + .66), (.14, .22, .006), "goma", .004, pasos=1)
pasarruedas(p, ZT, .44, .56, 1.15, .62)
pasarruedas(p, ZA, .44, .56, 1.08, .40)
for z in (ZA, ZT): tubo(p, V(-.9, RR, z), V(.9, RR, z), .055, "metal_osc", 10)
bola(p, V(0, RR, ZT), .17, "metal_osc", 16, 9); tubo(p, V(0, .62, -1.9), V(0, RR, ZT - .1), .045, "metal", 10)
for i in range(8): z = -1.4 + i * .8; caja(p, V(0, .86, z), (1.05, .045, .03), "metal_osc", .006, pasos=1) if abs(z - ZT) > .5 else None
caja(p, V(0, .94, 1.75), (1.12, .025, 2.72), "metal_osc", .006, pasos=1); caja(p, V(-.30, .94, -1.52), (.82, .025, .52), "metal_osc", .006, pasos=1)
caja(p, V(.82, .60, .55), (.24, .20, .55), "metal_osc", .05); q = k.punto_costado(.55, 1.02, 1); disco(p, q[0], q[1], .085, .008, P1, 24, bisel=.002); caja(p, q[0] + q[1] * .008 + V(0, .0, -.06), (.004, .015, .01), "metal", .002, pasos=1)
escape(p, V(-.62, .42, 4.70), 3.6, .042); motor(p, V(0, 1.12, -2.72), "nafta", .34, z_radiador=-3.18)
caja(p, V(0, 1.16, -3.10), (.62, .25, .01), "interior_negro", .003, pasos=1)
q = k.punto_costado(-.4, .95, -1); extruir(p, rect(-.26, -.13, .26, .13, .02), q[0] + q[1] * .003, Z, Y, .008, P1, .002); caja(p, q[0] + q[1] * .012 + V(0, .09, 0), (.004, .012, .04), "metal", .002, pasos=1)      # tapa de la batería
# ---------------------------------------------------------------- adentro
GOMA = color("2a2c2b")
caja(it, V(0, PISO - .02, 1.75), (1.13, .02, 2.74), GOMA, .004, pasos=1); caja(it, V(-.30, PISO - .02, -1.53), (.83, .02, .53), GOMA, .004, pasos=1)
for i in range(9): caja(it, V(-.20 + .05 * i, PISO + .002, 1.7), (.012, .004, 2.66), "goma", .002, pasos=1)                      # canaletas del pasillo
for x in (-.24, .24): caja(it, V(x, PISO + .002, 1.7), (.010, .005, 2.66), "aluminio", .002, pasos=1)
# escalones de la puerta
for x0, x1, y in ((.80, 1.13, .54), (.53, .82, .77)):
    caja(it, V((x0 + x1) / 2, y - .02, (z0 + z1) / 2), ((x1 - x0) / 2, .02, .40), GOMA, .005, pasos=1); caja(it, V(x1 - .012, y + .002, (z0 + z1) / 2), (.014, .006, .39), color("d8a818"), .002, pasos=1)
    caja(it, V(x0, y + .11, (z0 + z1) / 2), (.008, .125, .40), "metal", .002, pasos=1)
for z in (z0 - .03, z1 + .025): caja(it, V(.83, .76, z), (.30, .24, .012), "metal", .003, pasos=1)
caja(p, V(.83, .50, (z0 + z1) / 2), (.31, .012, .42), "metal_osc", .003, pasos=1)
cano(it, [V(.50, PISO, -1.02), V(.50, 1.85, -1.02), V(1.10, 1.85, -1.02)], .016, "cromo", .08); cano(it, [V(.60, 1.02, -1.80), V(.72, 1.75, -1.83), V(1.06, 1.75, -1.83)], .014, "cromo", .06)
caja(it, V(.80, 1.36, -1.005), (.29, .32, .010), color("4c5648"), .004)
# puesto de manejo
xd, zd = -.56, -.95; vp = tablero(it, -1.80, 1.62, .93, "noventa", xd, NEG, None, .19, .34, guantera=False); vp = V(xd, 1.79, -1.69)
volante(vp, 34, .205, "bus", gordo=.015); columna(it, vp, 34, .22); pedales(it, xd, PISO, -1.98, False)
asiento(it, V(xd, 1.46, zd), .50, "cuero", respaldo=.66, altura_base=.24); tubo(it, V(xd, PISO, zd - .1), V(xd, 1.12, zd - .1), .10, "metal_osc", 14)
caja(it, V(-.05, PISO + .17, -1.86), (.20, .18, .20), GOMA, .06); palanca_cambios(it, V(-.10, PISO + .34, -1.74), .30)
barrido(it, bezier(V(.30, PISO, -1.62), V(.26, 1.55, -1.60), V(.06, 1.62, -1.46), 8), .013, "cromo", 8); bola(it, V(.04, 1.625, -1.45), .026, NEG, 12, 7)      # palanca de la puerta
for i in range(5): caja(it, V(-1.08, 1.60 + .0 * i, -1.62 + i * .075), (.012, .018, .010), color("c8241a") if i == 0 else "plastico_claro", .004)
caja(it, V(-1.10, 1.60, -1.46), (.012, .05, .22), NEG, .006)
# asientos de los chicos: 5 a la izquierda, 4 a la derecha
HY, n = PISO + .48, 1; plaza(1, V(xd, 1.46, zd), V(xd, PISO, zd - .75)); AZ = "cuero"
def banqueta(s, z):
    h = V(s * .70, HY, z); sn, co = math.sin(math.radians(12)), math.cos(math.radians(12)); arr, ade = V(0, co, sn), V(0, sn, -co)
    cojin(it, h + V(0, -.135, -.12), (X, V(0, 1, -.1), V(0, .1, 1)), (.41, .075, .25), AZ, 0, 14, 4, 5, .10); b0 = h + V(0, -.10, .15)
    cojin(it, b0 + arr * .33, (X, ade, arr), (.405, .06, .33), AZ, 0, 14, 4, 5, .10)
    caja(it, b0 + arr * .33 - ade * .058, (.385, .010, .30), "cuero", .008, (X, -ade, -arr), 1)
    for x in (.36, 1.04): cano(it, [V(s * x, PISO, z - .30), V(s * x, HY - .22, z - .30), V(s * x, HY - .22, z + .06), V(s * x, PISO, z + .06)], .013, "metal", .04, 4, 2)
    caja(it, V(s * .36, PISO + .005, z - .12), (.025, .006, .21), "metal", .003, pasos=1)
FIL = [.10 + .90 * i for i in range(5)]
for i, z in enumerate(FIL):
    for s in (-1, 1):
        if s > 0 and i == 4: continue
        banqueta(s, z); n += 1; plaza(n, V(s * .70, HY, z), V(s * .70, PISO, z - .55))
caja(it, V(-.70, 1.46, -.52), (.41, .40, .012), color("4c5648"), .004); cano(it, [V(-.29, PISO, -.52), V(-.29, 1.88, -.52), V(-1.10, 1.88, -.52)], .015, "cromo", .08)
# lugar de carga atrás a la derecha: mochilas, balde y matafuego
def mochila(x, y, z, m, gy):
    d = len(it.v); a = V(x, y, z); caja(it, a + Y * .19, (.15, .19, .09), color(m), .07, afinar=(.82, .8), pasos=1); caja(it, a + V(0, .13, -.11), (.11, .09, .035), color(m), .03); cano(it, [a + V(-.03, .37, 0), a + V(-.03, .42, 0), a + V(.03, .42, 0), a + V(.03, .37, 0)], .007, NEG, .02, 6)
    for sx in (-1, 1): barrido(it, bezier(a + V(sx * .08, .35, .07), a + V(sx * .10, .22, .18), a + V(sx * .09, .04, .08), 6), .012, NEG, 4, ovalo=(1.6, .4))
    it.mover(d, giro(a, Y, gy))
mochila(.62, PISO, 3.72, "b02c62", 25); mochila(.95, PISO, 3.95, "2a6fa8", -40); mochila(-.62, HY - .05, 1.86, "3c8a3a", 15)
revolucion(it, V(.95, PISO, 3.45), Y, [(0, 0), (.10, 0), (.13, .26), (.125, .26), (.095, .01), (0, .01)], color("c8b020"), 18)
revolucion(it, V(.30, PISO + .02, -1.93 + .0), Y, [(0, 0), (.055, 0), (.055, .28), (.02, .33), (.02, .36), (0, .36)], color("b3150f"), 14)
# pasamanos, luces y carteles del techo
for s in (-1, 1):
    cano(it, [V(s * .38, 2.80, -.6), V(s * .38, 2.72, -.52), V(s * .38, 2.72, 4.0), V(s * .38, 2.80, 4.08)], .013, "cromo", .04, 6)
    for z in (.4, 1.6, 2.8): tubo(it, V(s * .38, 2.72, z), V(s * .38, 2.87, z), .008, "cromo", 6)
for z in (-.5, 1.1, 2.7): caja(it, V(0, 2.93, z), (.11, .012, .24), "plastico_claro", .008); caja(it, V(0, 2.918, z), (.09, .008, .22), color("e8e4d0"), .006)
extruir(it, rect(-.62, -.075, .62, .075, .01), V(0, 2.66, -1.93), X, Y, .012, color("2b3a2e"), .002); mallar_texto(it, "ПАССАЖИР, УСТУПИ МЕСТО ПЛАНУ", V(0, 2.66, -1.923), X, Y, .06, color("e8e4d0"), .002, ancho_max=1.12)
caja(it, V(0, 2.52, -1.90), (.27, .055, .012), NEG, .012); extruir(it, rect(-.255, -.044, .255, .044, .01), V(0, 2.52, -1.8865), X, Y, .001, "espejo")
limpiaparabrisas(p, k, 0, 1.76, ((-.95, -.30), (.12, .78)))
marcas_comunes(-3.65, 4.8, 1.25, (.77, .935, -3.42), V(0, 1.72, -2.7), V(-.62, .42, 4.75), V(1.21, 1.02, .55), .8)
terminar("bus")
