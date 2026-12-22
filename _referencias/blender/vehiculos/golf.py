"""8 · Carrito de golf eléctrico, 4 plazas mirando adelante, techo y bolsa de palos (con un bate con clavos, por las dudas)."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tontos import *
empezar(); tono("pintura", "e9e2cc"); tono("pintura2", "1f6b45")
RR, ZD, ZT = .23, -1.05, 1.05
p = pieza("carroceria", oxido=.12); it = pieza("interior", oxido=.1); lu = pieza("luces")
arcos = [Prisma("x", circulo(z, RR, .30), -3, 3) for z in (ZD, ZT)]

# ---------------------------------------------------------------- trompa (la tabla de atrás es el tablero)
f = cuerpo(dict(n=(8, 5, 12), niveles=(0, .07, .2, .4, .6, .8, 1), zf=-1.52, zr=-.64, ancho=.56, hombro=[(-1.52, .60), (-1.3, .69), (-1.0, .80), (-.80, .91), (-.64, .955)], bajo=[(-1.52, .25), (-.64, .24)],
    perfil=[(0, .05), (.15, .015), (.5, 0), (.8, .015), (1, .04)], frente=[(0, .06), (.3, 0), (.6, .03), (1, .13)], cola=[(0, .06), (.55, .055), (.75, .04), (.85, .02), (1, .03)],
    ruedas=[(ZD, RR, .30)], aleta=.025, corona=.045, rf=(.38, .32), rr=(.10, .09), comba_f=.10, comba_r=.0, canto=.035,
    costilla=lambda z, y: .010 * math.exp(-((y - .66 - (z + 1) * .25) / .025) ** 2)))
fa = Prisma("z", redondear([(.27, .47), (.47, .49), (.50, .60), (.30, .585)], .03), -3, -1.05); re = Prisma("z", rect(-.17, .315, .17, .385, .02), -3, -1.2)
f.panel(p, "pintura", fuera=arcos + dos(fa) + [re], espesor=.02)
for s, l in ((1, "d"), (-1, "i")):
    q = fa if s > 0 else fa.espejo(); c0, n0 = f.punto_frente(s * .39, .54)
    faro(lu, f, q, lente=pieza("lente_d" + l, c0), hondo=.045, focos=2); marca("faro_" + l, c0)
parrilla(p, f, re, tipo="h", n=3, fondo=.03, marco=.008)
b = paragolpes("paragolpes_del", f, .25, .315, -1.18, mat="goma", sale=.03, espesor=.03)
lomo = [f.punto_arriba(.0, -1.30 + .06 * i)[0] for i in range(10)]                        # moldura del capó con la pelotita en su tee
barrido(p, lomo, .010, "cromo", 10, ovalo=(1, 3.2), giro_ref=Y)
q = lomo[1]; tubo(p, q, q + V(0, .05, -.006), .006, "madera", 8, r2=.014); bola(p, q + V(0, .078, -.009), .033, color("f2f1ea"), 14, 10)
# insignia y franja
c0, n0 = f.punto_frente(0, .55); ea = Y.cross(n0).normalized(); eb = n0.cross(ea)
disco(p, c0 + n0 * .004, n0, .062, .012, "cromo", 28, bisel=.004); disco(p, c0 + n0 * .009, n0, .053, .008, "pintura2", 28); mallar_texto(p, "9½", c0 + n0 * .013, ea, eb, .055, "pintura", .004)
for s in (-1, 1): calco(p, f, Prisma("x", [(-1.6, .600), (-.6, .60), (-.6, .625), (-1.6, .625)], *((0, 3) if s > 0 else (-3, 0))), "pintura2", fuera=arcos + dos(fa))

# ---------------------------------------------------------------- cola
t = cuerpo(dict(n=(8, 5, 12), niveles=(0, .07, .2, .4, .6, .8, 1), zf=.50, zr=1.54, ancho=.585, hombro=[(.5, .625), (1.54, .625)], bajo=[(.5, .24), (1.54, .27)], perfil=[(0, .04), (.15, .012), (.5, 0), (.85, .01), (1, .02)],
    frente=[(0, .03), (.3, 0), (1, 0)], cola=[(0, .08), (.35, 0), (1, .05)], ruedas=[(ZT, RR, .30)], aleta=.022, corona=.004, rf=(.10, .08), rr=(.22, .18), comba_f=0, comba_r=.03, canto=.03))
lt = Prisma("z", rect(.33, .43, .47, .52, .02), 1.2, 3)
t.panel(p, "pintura", fuera=arcos + dos(lt), espesor=.02)
for s, l in ((1, "d"), (-1, "i")):
    q = lt if s > 0 else lt.espejo(); c0, n0 = t.punto_frente(s * .40, .47, True)
    luz_trasera(pieza("lente_t" + l, c0), t, q, [(Prisma("z", rect(*((.33, .43, .375, .52) if s > 0 else (-.375, .43, -.33, .52))), 1.2, 3), "luz_giro")], costillas=2)
    calco(p, t, Prisma("x", [(.4, .575), (1.6, .575), (1.6, .597), (.4, .597)], *((0, 3) if s > 0 else (-3, 0))), "pintura2", fuera=arcos)
paragolpes("paragolpes_tras", t, .27, .33, 1.36, True, mat="goma", sale=.025, espesor=.03)
for z in (ZD, ZT):
    pasarruedas(p, z, RR, .312, .545, .24); tubo(p, (-.42, RR, z), (.42, RR, z), .024, "metal_osc", 8)
    for s, l in ((1, "d"), (-1, "i")):
        rueda("rueda_%s%s" % ("d" if z < 0 else "t", l), (s * .455, RR, z), r=RR, ancho=.19, lado=s, llanta="taza", r_llanta=.125, rayos=4, seg=20)

# ---------------------------------------------------------------- piso, zócalos, bastidor
PISO = .30
loft(p, [[V(x, y, z) for x, y in redondear([(-.555, .235), (.555, .235), (.585, .27), (.585, PISO + .012), (.545, PISO + .012), (.545, PISO), (-.545, PISO), (-.545, PISO + .012), (-.585, PISO + .012), (-.585, .27)], .006, 1)] for z in (.56, -.86)], "plastico")
for i in range(13): barra(it, V(0, PISO + .003, -.76 + i * .105), (.50, .004, .012), "goma")
for s in (-1, 1):
    caja(p, V(s * .30, .19, .0), (.03, .035, 1.38), "metal_osc", .008); caja(p, V(s * .588, .275, -.15), (.006, .016, .60), "aluminio", .004)
caja(p, V(0, .19, .75), (.24, .075, .20), "metal_osc", .02)                       # motor eléctrico
mallar_texto(p, "HOLE IN ONE (OF THEM)", V(.594, .275, -.15), -Z, Y, .022, "interior_negro", .002); mallar_texto(p, "HOLE IN ONE (OF THEM)", V(-.594, .275, -.15), Z, Y, .022, "interior_negro", .002)

# ---------------------------------------------------------------- asientos
H1, H2 = V(.28, .82, -.02), V(.28, .845, .84)
sec = lambda y, a, z0, z1: [V(x, y, z) for x, z in reversed(redondear(rect(-a, z0, a, z1), .06, 4))]
loft(p, [sec(y, a, z0, z1) for y, a, z0, z1 in ((PISO, .50, -.24, .20), (.40, .50, -.22, .20), (.56, .53, -.27, .20), (.605, .54, -.29, .21), (.62, .53, -.28, .20))], "pintura")
for (h, r) in ((H1, .46), (H2, .50)):
    banco(it, V(0, h.y, h.z), 1.10, "cuero", respaldo=r, inclinado=13, costuras=6, cabezas=0, altura_base=.015)
    co, s_ = math.cos(math.radians(13)), math.sin(math.radians(13)); arr = V(0, co, s_); ade = V(0, s_, -co); b0 = V(0, h.y - .10, h.z + .15)
    caja(it, b0 + arr * r * .5 - ade * .068, (.53, .012, r * .47), "plastico_claro", .01, (X, -ade, -arr))
    for s in (-1, 1):                                                                # apoyabrazos
        z0 = h.z; barrido(it, codos([V(s * .565, h.y - .20, z0 - .24), V(s * .575, h.y + .10, z0 - .22), V(s * .575, h.y + .10, z0 + .16), V(s * .565, h.y - .15, z0 + .22)], .06), .013, "metal", 8)
        tubo(it, V(s * .575, h.y + .102, z0 - .16), V(s * .575, h.y + .102, z0 + .10), .021, "goma", 10)
    for s, k in ((-1, 0), (1, 1)): marca("asiento_%d" % ((1 if h is H1 else 3) + k), V(s * h.x, h.y, h.z)); marca("asiento_%d_pie" % ((1 if h is H1 else 3) + k), V(s * h.x, PISO, h.z - .55))
tubo(it, V(-.42, 1.20, .30), V(.42, 1.20, .30), .013, "metal", 8)                    # manija para los de atrás
for s in (-1, 1): barrido(it, codos([V(s * .42, 1.20, .30), V(s * .47, 1.20, .30), V(s * .47, 1.02, .25)], .03), .012, "metal", 8)

# ---------------------------------------------------------------- techo
YT, ZC, AT, LT = 1.90, .30, .615, 1.12
anillo = lambda y, k, kz=None: [V(a.x, y, ZC + a.z) for a in superelipse((0, 0, 0), X, -Z, AT * k, LT * (kz or (1 - (1 - k) * AT / LT)), 7, 40)]
loft(p, [anillo(y, k) for y, k in ((YT + .004, .93), (YT - .012, .955), (YT - .012, .99), (YT + .012, 1.0), (YT + .035, .985), (YT + .052, .94), (YT + .06, .86), (YT + .05, .82), (YT + .05, .76), (YT + .066, .72), (YT + .075, .45), (YT + .078, .1))], "pintura2")
P0, P1, P2, P3 = V(.515, .90, -.80), V(.525, 1.90, -.62), V(.545, .60, 1.28), V(.525, 1.90, 1.16)
for s in (-1, 1):
    m = lambda q: V(s * q.x, q.y, q.z)
    for a, b in ((P0, P1), (P2, P3)):
        barrido(p, [m(a) - Y * .06, m(a.lerp(b, .5)), m(b)], .019, "aluminio", 10); disco(p, m(a), Y, .036, .02, "plastico", 14, bisel=.005); disco(p, m(b) - Y * .012, Y, .034, .02, "plastico", 14, bisel=.005)
    barrido(p, codos([V(s * .52, 1.885, -.5), V(s * .52, 1.80, -.40), V(s * .52, 1.80, -.16), V(s * .52, 1.885, -.06)], .04), .009, "goma", 8)   # agarradera
    barrido(p, codos([V(s * .52, 1.885, .40), V(s * .52, 1.80, .48), V(s * .52, 1.80, .72), V(s * .52, 1.885, .80)], .04), .009, "goma", 8)
barrido(p, [V(-.53, 1.16, 1.232), V(.53, 1.16, 1.232)], .013, "aluminio", 8)
# cartel sobre el techo
caja(p, V(0, YT + .115, -.55), (.34, .062, .020), "pintura", .012); mallar_texto(p, "BOGEY BUGGY", V(0, YT + .115, -.5705), -X, Y, .085, color("c03a22"), .004, ancho_max=.62); mallar_texto(p, "LAST CLUB STANDING", V(0, YT + .115, -.5295), X, Y, .05, "pintura2", .004, ancho_max=.62)

# ---------------------------------------------------------------- parabrisas
a, b = P0.lerp(P1, .10), P0.lerp(P1, .965); a.x = b.x = 0; u = (b - a).normalized(); n = u.cross(X).normalized(); hh = (b - a).length / 2; c0 = (a + b) / 2 - V(0, 0, .024)
g = pieza("vidrio_parabrisas", c0); marco = rect(-.495, -hh, .495, hh, .05)
extruir(g, agrandar(marco, -.006), c0, X, u, .005, "vidrio")
barrido(g, [c0 + X * x + u * y for x, y in marco], .009, "goma", 8, cerrado=True)
for s in (-1, 1):
    for k in (-.55, .55): q = c0 + X * s * .495 + u * hh * k; caja(p, q + Z * .008, (.022, .02, .016), "plastico", .006)

# ---------------------------------------------------------------- tablero y manejo
zt = -.655
extruir(it, rect(-.49, -.075, .49, .075, .03), V(0, .845, zt + .012), X, Y, .022, "plastico", .006)
caja(it, V(0, .972, -.735), (.45, .016, .10), "plastico", .01)
reloj(it, V(-.28, .865, zt + .024), V(0, .15, 1), Y, .045, .75, 6, texto="VOLTS")
for x, t_ in ((-.40, 0), (-.16, 1)): tubo(it, V(x, .86, zt + .02), V(x, .86, zt + .04), .014, "cromo", 12)
caja(it, V(-.16, .86, zt + .05), (.011, .014, .003), "cromo", .002)
caja(it, V(-.03, .855, zt + .026), (.045, .045, .006), "aluminio", .004); mallar_texto(it, "RUN", V(-.03, .884, zt + .033), X, Y, .014, "interior_negro", .001); mallar_texto(it, "RUN FASTER", V(-.03, .826, zt + .033), X, Y, .013, color("b02818"), .001, ancho_max=.08)
tubo(it, V(-.03, .855, zt + .03), V(-.03, .873, zt + .075), .006, "cromo", 8); bola(it, V(-.03, .875, zt + .078), .013, "goma", 10, 6)
for x in (.13, .25):                                                                 # posavasos: lata y pelotitas
    revolucion(it, V(x, .85, zt + .06), Y, [(.030, -.045), (.040, -.042), (.044, .02), (.040, .022), (.036, .02), (.034, -.035), (0, -.035)], "plastico", 18); caja(it, V(x, .85, zt + .02), (.02, .03, .012), "plastico", .004)
revolucion(it, V(.13, .85, zt + .06), Y, [(0, -.034), (.028, -.032), (.031, -.02), (.031, .065), (.026, .078), (.026, .081), (.023, .078), (0, .078)], color("c8b040"), 18, mats=["aluminio", "aluminio", color("c8a020"), "aluminio", "aluminio", "aluminio", "aluminio"])
for d in ((-.01, .0, .006), (.013, .026, -.004), (-.006, .048, -.008)): bola(it, V(.25, .845, zt + .06) + V(*d), .021, color("f2f1ea"), 12, 8)
extruir(it, rect(-.08, -.028, .08, .028, .01), V(.40, .87, zt + .024), X, Y, .006, color("f0d23c"), .002); mallar_texto(it, "NO REFUNDS", V(.40, .87, zt + .0275), X, Y, .022, "interior_negro", .001, ancho_max=.13)
vp = V(-.28, 1.06, -.46); volante(vp, 34, .18, 3); columna(it, vp, 34, .30, palancas=False)
w = PIEZAS["volante"]; ej = V(0, math.sin(math.radians(34)), math.cos(math.radians(34))); ar = V(0, ej.z, -ej.y)      # tarjeta de puntaje en el volante
extruir(w, rect(-.05, -.034, .05, .034, .004), vp + ej * .008 + ar * .0, X, ar, .006, color("f4efdc"), .001)
for i in range(4): caja(w, vp + ej * .0115 + ar * (.012 - .012 * i), (.042, .0009, .0004), "pintura2", 0, (X, ar, ej), 1)
mallar_texto(w, "ZOMBIES 41  ME 2", vp + ej * .0112 + ar * .024, X, ar, .009, color("b02818"), .0006, ancho_max=.085)
tubo(w, vp + ej * .016 + V(-.045, 0, 0) - ar * .028, vp + ej * .016 + V(.04, 0, 0) - ar * .028, .0035, color("e0b020"), 6)
pedales(it, -.28, PISO, -.68, False)

# ---------------------------------------------------------------- bolsa de palos y parrilla de atrás
caja(p, V(0, .40, 1.64), (.34, .014, .14), "plastico", .01)
for s in (-1, 1): barrido(p, codos([V(s * .30, .36, 1.42), V(s * .30, .36, 1.76), V(s * .30, .47, 1.77)], .03), .012, "metal_osc", 8)
tubo(p, V(-.30, .47, 1.77), V(.30, .47, 1.77), .012, "metal_osc", 8)
def bolsa(base, inc, mat, mat2, palos, r=.115, alto=.80):
    d = V(inc, 1, -.10).normalized(); u = (X - X.dot(d) * d).normalized(); w = u.cross(d); q = Vector(base); S = lambda h, k, kz=.86: [q + d * h + u * a.x * r * k + w * a.y * r * k * kz for a in superelipse((0, 0, 0), X, Y, 1, 1, 2.6, 24)][::-1]
    loft(it, [S(0, .9), S(.012, 1), S(.10, 1.02), S(.105, .97), S(alto * .5, .96), S(alto * .86, .98)], mat); loft(it, [S(alto * .86, 1.05), S(alto * .87, 1.09), S(alto * .98, 1.12), S(alto, 1.08), S(alto, .92), S(alto - .05, .9)], mat2)
    loft(it, [S(.0, 1.03), S(.07, 1.05), S(.075, .98)], mat2)
    f_ = lambda h, x=0: q + d * h - w * r * .84 + u * x * r if (-w).z > 0 else q + d * h + w * r * .84 + u * x * r
    e = -w if (-w).z > 0 else w
    cojin(it, f_(.24), (u, e, d), (r * .72, .05, .13), mat2, 0, 12, 4, 4); cojin(it, f_(.50), (u, e, d), (r * .62, .038, .085), mat2, 0, 12, 4, 4)
    for h in (.33, .565): tubo(it, f_(h, -.5) + e * .035, f_(h, .5) + e * .035, .004, "cromo", 5)
    mallar_texto(it, "FORE!", f_(.24) + e * .056, X, d, .055, color("f0e8d0"), .004, ancho_max=.12)
    barrido(it, bezier3(q + d * .70 + u * r, q + d * .72 + u * (r + .13), q + d * .30 + u * (r + .13), q + d * .28 + u * r, 10), .010, mat2, 6, ovalo=(1, 2.2))
    for i, (tipo, dx, dz, l) in enumerate(palos):
        a = q + d * (alto - .1) + u * dx * r + w * dz * r; b = q + d * (alto + l) + u * dx * r * 1.7 + w * dz * r * 1.5; tt = (b - a).normalized()
        if tipo == "bate":
            tubo(it, a, a.lerp(b, .5), .018, "madera", 10, r2=.026); barrido(it, [a.lerp(b, .5), a.lerp(b, .8), b, b + tt * .02], [.026, .034, .034, .02], "madera", 12)
            for k in range(9):
                g_ = 2.4 * k; pp = a.lerp(b, .66 + .035 * k); u1, w1 = marco_perp(tt); dd = u1 * math.cos(g_) + w1 * math.sin(g_); tubo(it, pp, pp + dd * .068, .0028, "metal", 5)
            continue
        tubo(it, a, b, .0055, "cromo", 6)
        s = 1 if dx > 0 else -1; hx = V(s * .8, .12, .4 if i % 2 else -.4).normalized()
        if tipo == "madera":                                                         # fundas tejidas con pompón
            c_ = color(("b52a22", "2a4f9a", "d9a420")[i % 3]); barrido(it, [b - tt * .16, b - tt * .06, b, b + tt * .06, b + tt * .10], [.016, .022, .040, .046, .020], c_, 12); barrido(it, [b + tt * .012, b + tt * .035], .0465, color("f0e8d0"), 12); bola(it, b + tt * .12, .026, color("f0e8d0"), 10, 6)
        else:
            sc = lambda k, h, g: [b + hx * k + tt * v + hx.cross(tt) * o for v, o in ((-.012, -g), (h, -g * .6), (h, g * .6), (-.012, g))]
            loft(it, [sc(-.008, .02, .008), sc(.03, .035, .008), sc(.075, .055, .007), sc(.085, .045, .004)], "aluminio")
bolsa(V(-.15, .415, 1.63), -.05, "pintura2", "cuero", [("madera", -.5, .3, .26), ("madera", .35, .5, .33), ("hierro", -.6, -.4, .14), ("hierro", -.1, -.5, .20), ("hierro", .5, -.3, .15), ("bate", .1, .1, .36)])
bolsa(V(.16, .415, 1.63), .05, color("26282c"), color("a8301f"), [("madera", .3, .4, .30), ("hierro", -.5, .3, .18), ("hierro", .6, -.2, .13), ("hierro", 0, -.5, .16), ("hierro", -.4, -.4, .11)])
for y in (.98,): barrido(p, codos([V(-.40, y, 1.24), V(-.36, y, 1.74), V(.36, y, 1.74), V(.40, y, 1.24)], .10), .010, "goma", 6, ovalo=(1, 1.8))
# banderín del hoyo 9
tubo(p, V(.50, .62, 1.44), V(.50, 2.35, 1.50), .007, color("f0ede0"), 7); disco(p, V(.50, .62, 1.44), Y, .022, .03, "plastico", 10)
tri = [(0, 0), (.30, -.085), (0, -.17)]
def tela_(q, o): return V(.50 + .018 * math.sin(q[0] * 20) + o, 2.33 + q[1], 1.503 + q[0])
N = 8
for s in (1, -1):
    v = [[pieza("carroceria").vert(tela_((.30 * i / N, -.085 * i / N - .17 * (1 - i / N) * j), s * .0015)) for j in (0, 1)] for i in range(N + 1)]
    for i in range(N): q = [v[i][0], v[i][1], v[i + 1][1], v[i + 1][0]]; p.cara(q if s > 0 else q[::-1], color("cf2f22"))
for s in (1, -1): mallar_texto(p, "9", V(.50 + s * .012, 2.245, 1.575), -Z * s, Y, .085, color("f4efdc"), .002)
# enchufe
q, nn = t.punto_costado(1.42, .47, 1); disco(p, q + nn * .004, nn, .045, .014, "plastico", 20, bisel=.004); disco(p, q + nn * .011, nn, .032, .004, "interior_negro", 18)
for k in range(3): a = 2.1 * k; tubo(p, q + nn * .008 + Y * .015 * math.cos(a) + Z * .015 * math.sin(a), q + nn * .017 + Y * .015 * math.cos(a) + Z * .015 * math.sin(a), .004, "cromo", 6)
c0, n0 = t.punto_frente(0, .47, True); patente(p, c0 + n0 * .006, n0, "PAR 4", .26, .085)
marca("tanque", q, X); marca("humo_motor", V(0, .66, 1.2), Y, Z)
for i, (q, h) in enumerate(((V(0, 0, -1.50), Z), (V(-.60, 0, -.40), X), (V(.60, 0, -.40), -X), (V(-.60, 0, .55), X)), 1): marca("trepar_%d" % i, q, h)
fin("golf")
