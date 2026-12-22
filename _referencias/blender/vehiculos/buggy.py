"""Buggy arenero de caños con el motor atrás: el Dune Goblin."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from grandes import *
empezar(); pintar("d8481c", "e8c23a")
P1, P2, NEG = "pintura", "pintura2", "plastico"
p = pieza("carroceria", oxido=.25); it = pieza("interior"); lu = pieza("luces")
ZA, ZT, RD, RT, PISO = -1.18, 1.18, .33, .40, .34
M = V(-1, 1, 1)
def par(pts, r=.024, mat=P1, codo=.09, seg=7, pz=p):
    for s in (1, -1): cano(pz, [V(s * a, b, c) for a, b, c in pts], r, mat, codo, seg, 3)
def cruce(x, y, z, r=.022, mat=P1): tubo(p, V(-x, y, z), V(x, y, z), r, mat, 8)
# ---------------------------------------------------------------- jaula de caños
par([(.30, .36, -1.62), (.62, .30, -.72), (.66, .30, .62), (.44, .40, 1.62)], .027)                       # larguero de abajo
par([(.27, .60, -1.66), (.56, .80, -.78), (.70, .78, -.40), (.72, .74, .56), (.46, .78, 1.66)], .024)      # baranda
par([(.55, .80, -.80), (.52, 1.52, -.16), (.50, 1.60, .10), (.50, 1.58, .58), (.40, 1.02, 1.40), (.42, .78, 1.58)], .027, codo=.12)   # arco principal
par([(.66, .30, .56), (.71, .76, .54), (.50, 1.58, .54)], .025, codo=.12)
par([(.63, .32, -.70), (.56, .80, -.78)], .022); par([(.29, .36, -1.62), (.27, .60, -1.66)], .022); par([(.45, .40, 1.60), (.46, .78, 1.64)], .022)
par([(.66, .32, -.60), (.71, .76, .02)], .018); par([(.67, .32, .50), (.71, .76, .02)], .018)
for x, y, z, r in ((.30, .36, -1.62, .022), (.27, .60, -1.66, .022), (.56, .80, -.78, .024), (.515, 1.52, -.16, .024), (.50, 1.585, .54, .026), (.67, .30, .56, .022), (.63, .30, -.70, .022), (.715, .76, .54, .022), (.40, 1.02, 1.40, .022), (.45, .40, 1.60, .022), (.46, .78, 1.64, .022)): cruce(x, y, z, r)
for s in (1, -1): tubo(p, V(s * .50, 1.56, .56), V(-s * .66, .34, .58), .018, P1, 7); tubo(p, V(s * .50, 1.585, .50), V(0, 1.535, -.14), .016, P1, 7)
for s in (1, -1):                                        # cartelas y espuma en los caños de la cabeza
    for y, z in ((.80, -.78), (.76, .54)): disco(p, V(s * (.57 if z < 0 else .71), y, z), X, .045, .012, P1, 10)
    barrido(p, [V(s * .50, 1.597, -.02), V(s * .50, 1.597, .44)], .040, "goma", 10)
tubo(p, V(-.40, 1.585, .54), V(.40, 1.585, .54), .042, "goma", 10)
# ---------------------------------------------------------------- piso, trompa y paneles
caja(p, V(0, .315, -.06), (.64, .008, .66), "aluminio", .004, pasos=1)
for i in range(6): bloque(it, V(-.32 if i < 3 else .32, .328, -.66 + .10 * (i % 3)), (.24, .004, .012), "metal")
cp = pieza("capo", V(0, .81, -.80), oxido=.25)            # trompa de fibra, sale entera
def sec(z, w, yb, yt, n=2.6): return superelipse(V(0, (yb + yt) / 2, z), X, Y, w, (yt - yb) / 2, n, 22)
loft(cp, [sec(-1.86, .10, .46, .54), sec(-1.84, .17, .43, .59), sec(-1.76, .245, .40, .645), sec(-1.55, .315, .375, .705), sec(-1.25, .42, .37, .785), sec(-.95, .53, .37, .845), sec(-.79, .585, .37, .87)], P1, (True, False))
for s in (-1, 1):                                        # franja y remaches
    barrido(cp, [V(s * .10, y, z) for y, z in ((.652, -1.765), (.712, -1.55), (.792, -1.25), (.852, -.95), (.876, -.80))], .035, P2, 6, ovalo=(1, .12), giro_ref=X)
    for z, x in ((-.84, .565), (-1.10, .48), (-1.40, .37)): revolucion(cp, V(s * (x - .004), .62, z), V(s, 0, -.3), [(.014, 0), (.012, .01), (0, .013)], "metal", 6)
for s, l in ((1, "d"), (-1, "i")):                        # paneles de puerta
    pl = Plano(V(s * .725, 0, 0), Z * -s, Y); q0 = [(-s * a, b) for a, b in ((-.62, .36), (.50, .36), (.50, .70), (.02, .60), (-.40, .70), (-.60, .72))]; q0 = q0 if area(q0) > 0 else q0[::-1]; q = redondear(q0, .05, 3)
    d = pieza("puerta_1" + l, V(s * .725, .55, -.62), oxido=.25); pl.chapa(d, q, [], .010, P1, .004); pl.bulones(d, agrandar(q0, -.045), .42, .009, "metal")
    mallar_texto(d, "DUNE GOBLIN", pl.P(-s * -.06, .50, .002), pl.ea, Y, .13, color("f0ead8"), .002, ancho_max=.85)
    # guardabarros finitos y faros
    for z, r, x, w, a0, a1, nn in ((ZA, RD + .08, .74, .10, 25, 150, 8), (ZT, RT + .08, .77, .15, 30, 150, 8)):
        A = [math.radians(a0 + (a1 - a0) * i / nn) for i in range(nn + 1)]
        loft(p, [[V(s * (x + dx), (RD if z < 0 else RT) + (r + dr) * math.sin(t), z + (r + dr) * math.cos(t)) for dx, dr in ((-w, .0), (-w * .6, .022), (w * .6, .022), (w, .0), (w * .6, .012), (-w * .6, .012))] for t in A], NEG, (True, True))
        t = A[nn // 2]; tubo(p, V(s * (x - w * .5), (RD if z < 0 else RT) + r * math.sin(t), z + r * math.cos(t)), V(s * (.44 if z < 0 else .47), .72 if z < 0 else .77, z), .012, "metal", 6)
    c = V(s * .30, .80, -1.60); g = pieza("lente_d" + l, c); revolucion(lu, c, -Z, [(0, -.11), (.05, -.10), (.085, -.05), (.095, .0), (.100, .012), (.092, .02)], "cromo", 18); revolucion(g, c, -Z, [(.092, .012), (.07, .026), (.035, .034), (0, .036)], "luz_delantera", 18); tubo(p, c + V(0, -.09, .03), V(s * .29, .62, -1.60), .014, "metal_osc", 6)
    c = V(s * .40, .90, 1.60); g = pieza("lente_t" + l, c); tubo(p, c, c + V(0, -.12, .03), .012, "metal_osc", 6); luz(g, c + Z * .01, Z, .055, "luz_trasera"); luz(lu, V(s * .52, .80, 1.63), Z, .030, "luz_giro"); luz(lu, V(s * .42, .74, -1.50), -Z, .028, "luz_giro")
    # suspensión: brazos, amortiguador con resorte
    xr = .68
    for y0, y1 in ((.36, .27), (.56, .42)):
        for z in (-1.40, -.98): tubo(p, V(s * (.36 + (z + 1.4) * .25), y0, z), V(s * xr, y1, ZA), .015, P2, 7)
    a, b = V(s * .62, .30, ZA + .06), V(s * .41, .80, ZA + .08); tubo(p, a, a.lerp(b, .55), .022, "metal", 8); tubo(p, a.lerp(b, .5), b, .028, NEG, 8); muelle(p, a.lerp(b, .15), a.lerp(b, .88), .046, .007, 5, P2)
    tubo(p, b, V(s * .36, .72, ZA + .02), .018, P1, 7); tubo(p, V(s * .66, RD, ZA), V(s * .72, RD, ZA), .05, "metal_osc", 10); tubo(p, V(0, .46, ZA - .13), V(s * .68, .36, ZA - .12), .010, "metal", 6)
    for z in (.70, 1.52): tubo(p, V(s * .50, .38, z), V(s * .70, .37, ZT), .022, P2, 7)
    a, b = V(s * .64, .40, ZT - .10), V(s * .44, .98, ZT - .02); tubo(p, a, a.lerp(b, .55), .024, "metal", 8); tubo(p, a.lerp(b, .5), b, .030, NEG, 8); muelle(p, a.lerp(b, .15), a.lerp(b, .88), .052, .008, 5, P2)
    tubo(p, V(s * .14, .44, ZT), V(s * .74, RT, ZT), .024, "metal", 8); barrido(p, [V(s * (.16 + .03 * i), .44 - .002 * i, ZT) for i in range(5)], [.055, .045, .052, .038, .044], "goma", 8)
    rueda_v("rueda_d" + l, (s * .80, RD, ZA), RD, .18, s, .19, P2, 13, .022, 18, bulones=5); rueda_v("rueda_t" + l, (s * .84, RT, ZT), RT, .30, s, .20, P2, 13, .034, 18, bulones=5)
    e = pieza("espejo_" + l, V(s * .60, 1.12, -.52)); cano(e, [V(s * .545, 1.10, -.52), V(s * .74, 1.16, -.54)], .009, NEG, .02, 6); m = V(s * .80, 1.17, -.54); caja(e, m, (.075, .05, .016), NEG, .014); extruir(e, rect(-.062, -.038, .062, .038, .012, 2), m + Z * .017, X, Y, .002, "espejo")
# paragolpes de caño con luces
b = pieza("paragolpes_del", V(0, .48, -1.70), oxido=.3); cano(b, [V(-.30, .37, -1.60), V(-.36, .36, -1.94), V(-.30, .58, -1.99), V(.30, .58, -1.99), V(.36, .36, -1.94), V(.30, .37, -1.60)], .024, "metal_osc", .10, 9, 3); tubo(b, V(-.35, .38, -1.94), V(.35, .38, -1.94), .020, "metal_osc", 8); chapita(b, V(0, .48, -1.985), -Z, "GOBL1N", .28, .09)
b = pieza("paragolpes_tras", V(0, .5, 1.70), oxido=.3); cano(b, [V(-.44, .42, 1.60), V(-.40, .42, 1.94), V(.40, .42, 1.94), V(.44, .42, 1.60)], .024, "metal_osc", .10, 9, 3); cano(b, [V(-.44, .76, 1.62), V(-.38, .70, 1.96), V(.38, .70, 1.96), V(.44, .76, 1.62)], .020, "metal_osc", .10, 8, 3)
for x in (-.30, .30): tubo(b, V(x, .42, 1.94), V(x, .70, 1.96), .016, "metal_osc", 7)
# luces del techo
caja(p, V(0, 1.60, -.15), (.44, .012, .022), NEG, .005, pasos=1)
for x in (-.33, -.11, .11, .33): c = V(x, 1.675, -.18); revolucion(p, c, -Z, [(0, -.06), (.045, -.045), (.070, .0), (.070, .014)], NEG, 14); revolucion(lu, c, -Z, [(.066, .008), (.035, .018), (0, .022)], "luz_delantera", 14); tubo(p, c - Y * .065, c + V(0, .0, -.01) - Y * .05, .01, "metal", 6)
# ---------------------------------------------------------------- motor plano atrás, a la vista
mc = V(0, .56, 1.20)
caja(p, mc + V(0, -.02, .10), (.16, .15, .22), "aluminio", .03); caja(p, mc + V(0, -.10, -.26), (.12, .11, .20), "metal_osc", .04); caja(p, mc + V(0, -.19, .10), (.18, .03, .20), "aluminio", .01, pasos=1)
for s in (-1, 1):
    for z in (.02, .22):
        c = mc + V(s * .16, -.02, z - .02)
        for i in range(5): bloque(p, c + X * s * (.022 + .034 * i), (.007, .082, .082), "aluminio")
        tubo(p, c, c + X * s * .17, .060, "metal_osc", 10); barrido(p, bezier(c + V(s * .10, .08, 0), c + V(s * .10, .22, 0), mc + V(s * .05, .27, .10), 5), .020, "aluminio", 6); barrido(p, bezier(c + V(s * .15, -.08, 0), c + V(s * .20, -.20, .02), mc + V(s * .24, -.20, .40), 5), .020, "cromo", 6)
    caja(p, mc + V(s * .355, -.02, .10), (.025, .062, .19), P2, .02)
    # escape alto tipo cuerno
    cano(p, [mc + V(s * .24, -.20, .38), mc + V(s * .24, -.20, .56), mc + V(s * .24, .30, .60)], .026, "cromo", .08, 7, 3); revolucion(p, mc + V(s * .24, .28, .60), V(0, 1, .25), [(.028, 0), (.050, .04), (.050, .26), (.034, .30), (.034, .38), (.028, .38), (.022, .30)], "cromo", 11)
ca = mc + V(0, .26, .10); tubo(p, ca, ca + Y * .08, .045, "metal", 10); revolucion(p, ca + Y * .08, Y, [(.0, 0), (.125, .0), (.13, .012), (.115, .016), (.115, .075), (.13, .08), (.13, .095), (.02, .105), (.018, .125), (0, .13)], "cromo", 20)
for i in range(20): t = 2 * math.pi * i / 20; tubo(p, ca + V(.119 * math.cos(t), .096, .119 * math.sin(t)), ca + V(.119 * math.cos(t), .155, .119 * math.sin(t)), .005, "tela2", 4, tapas=False)
# turbina, alternador y correa
c = mc + V(0, .13, .36); revolucion(p, c, Z, [(0, -.10), (.13, -.09), (.155, -.05), (.155, .02), (.14, .04), (.11, .045), (.10, .03), (0, .03)], P2, 20)
for i in range(8): t = 2 * math.pi * i / 8; bloque(p, c + V(.06 * math.cos(t), .06 * math.sin(t), .04), (.040, .010, .006), "metal", (V(math.cos(t), math.sin(t), 0), V(-math.sin(t), math.cos(t), .6), V(0, -.5, 1)))
disco(p, c + Z * .055, Z, .045, .02, "metal", 14); disco(p, mc + V(0, -.07, .37), Z, .075, .025, "metal", 18)
for s in (-1, 1): tubo(p, c + V(s * .045, 0, .055), mc + V(s * .074, -.07, .37), .006, "goma", 5)
for s in (-1, 1):
    for z in (.02, .22): barrido(p, bezier(mc + V(s * .30, .07, z), mc + V(s * .20, .34, z), mc + V(.10, .18, .26), 6), .005, color("b02020"), 5)
tubo(p, mc + V(.10, .10, .26), mc + V(.10, .20, .26), .03, color("1a1a1a"), 10)
# tanque y batería detrás de los asientos
tk = V(0, .98, .80); tubo(p, tk - X * .34, tk + X * .34, .115, "aluminio", 18)
for x in (-.22, .22): revolucion(p, tk + X * x, X, [(.115, -.018), (.121, -.014), (.121, .014), (.115, .018)], NEG, 18); tubo(p, tk + V(x, -.10, 0), V(x, .77, .56), .014, P1, 6)
for s in (-1, 1): revolucion(p, tk + X * s * .34, X * s, [(.115, 0), (.09, .025), (0, .035)], "aluminio", 18)
tubo(p, tk + Y * .10, tk + Y * .15, .035, "cromo", 12); mallar_texto(p, "GO JUICE", tk + V(0, .0, .117), X, Y, .08, color("b02020"), .002, ancho_max=.36)
caja(p, V(.30, .47, .72), (.10, .085, .07), color("22242a"), .01); [tubo(p, V(.30 + k, .55, .72), V(.30 + k, .575, .72), .012, "metal", 8) for k in (-.06, .06)]
caja(p, V(0, .56, .635), (.50, .22, .006), "aluminio", .003, pasos=1)                                      # pared cortafuego
# banderín
barrido(p, bezier(V(-.46, .80, 1.60), V(-.47, 1.7, 1.62), V(-.48, 2.30, 1.80), 6), .006, "plastico_claro", 5)
extruir(p, [(0, 0), (.30, .06), (0, .17)], V(-.48, 2.12, 1.76), V(0, 0, 1), Y, .004, color("e8641c"))
# ---------------------------------------------------------------- adentro
HY, zd, xd = .56, .22, -.32
def butaca(x):
    """Butaca de carrera de una sola cáscara con cojines."""
    sec_ = lambda c, u, w, h: [c + X * a * w + u * b * h for a, b in ((-1, 1), (-.86, .15), (-.5, 0), (0, -.03), (.5, 0), (.86, .15), (1, 1), (1.05, .9), (.95, -.2), (.5, -.30), (0, -.33), (-.5, -.30), (-.95, -.2), (-1.05, .9))]
    loft(it, [sec_(V(x, .50, -.10), Y, .20, .09), sec_(V(x, .455, .10), Y, .225, .13), sec_(V(x, .45, .30), V(0, .8, -.6), .235, .15), sec_(V(x, .60, .41), V(0, .25, -1), .24, .15), sec_(V(x, .88, .47), V(0, .2, -1), .23, .12), sec_(V(x, 1.10, .51), V(0, .15, -1), .16, .07), sec_(V(x, 1.28, .52), V(0, .1, -1), .13, .06), sec_(V(x, 1.33, .53), V(0, .1, -1), .09, .04)], NEG, (True, True))
    cojin(it, V(x, .49, .10), (X, V(0, 1, .12), Z), (.165, .035, .17), "cuero", 3, 10, 4); cojin(it, V(x, .82, .425), (X, V(0, .14, -1), Y), (.165, .03, .20), "cuero", 3, 10, 4); cojin(it, V(x, 1.19, .475), (X, V(0, .1, -1), Y), (.10, .025, .08), "cuero", 0, 10, 4)
    for s in (-1, 1): barrido(it, bezier(V(x + s * .07, 1.07, .48), V(x + s * .08, .80, .32), V(x + s * .05, .56, .16), 5), .022, color("c02818"), 4, ovalo=(1, .10), giro_ref=X); barrido(it, bezier(V(x + s * .19, .53, .22), V(x + s * .10, .58, .16), V(x, .56, .14), 4), .022, color("c02818"), 4, ovalo=(.10, 1), giro_ref=Y)
    disco(it, V(x, .565, .14), V(0, 1, -.2), .025, .014, "metal", 10)
    for s in (-1, 1): caja(it, V(x + s * .15, .36, .10), (.012, .03, .20), "metal_osc", .004, pasos=1)
for x in (xd, .32): butaca(x)
plaza(1, V(xd, HY, zd), V(xd, PISO, -.62)); plaza(2, V(.32, HY, zd), V(.32, PISO, -.62))
caja(it, V(0, .845, -.70), (.53, .07, .03), "metal_osc", .02, pasos=2)                                     # tablero de chapa
for x, v, r in ((xd - .10, .3, .045), (xd + .10, .55, .045), (-.05, .7, .030), (.05, .2, .030)): reloj(it, V(x, .855, -.665), V(0, .2, 1), Y, r, v, 3, "cromo")
for i in range(4): x = .17 + .055 * i; tubo(it, V(x, .85, -.668), V(x, .858, -.645), .006, "metal", 6); disco(it, V(x, .85, -.668), Z, .013, .004, "cromo", 8)
mallar_texto(it, "DON'T", V(.255, .885, -.668), X, Y, .028, color("f0ead8"), .001); caja(it, V(.40, .84, -.665), (.025, .025, .006), color("c02818"), .004)
vo = V(xd, .90, -.40); volante_fino(vo, 34, .165, "cuero"); tubo(it, vo + V(0, -.03, -.03), V(xd, .72, -.70), .018, "metal_osc", 8); pedales_finos(it, xd, PISO, -.72); tubo(it, V(0, .33, -.02), V(0, .62, .03), .010, "metal", 6); bola(it, V(0, .64, .032), .026, NEG, 8, 5); revolucion(it, V(0, .325, -.02), Y, [(.06, 0), (.045, .03), (.02, .08), (.01, .08)], "goma", 8)
tubo(it, V(.10, .36, .10), V(.10, .62, .02), .010, "metal", 7); tubo(it, V(.10, .62, .02), V(.10, .72, -.01), .017, "goma", 8)
c = V(0, .43, .42); caja(it, c, (.055, .09, .05), color("5a3a20"), .01)
tubo(it, V(.52, .37, .40), V(.52, .66, .40), .05, color("c02818"), 12); tubo(it, V(.52, .66, .40), V(.52, .71, .40), .018, NEG, 8)     # matafuego
marcas_comunes(-2.0, 1.95, .98, (.30, .80, -1.66), V(0, .95, 1.25), V(.24, 1.18, 1.90), V(.24, 1.10, .82), .3)
terminar("buggy")
