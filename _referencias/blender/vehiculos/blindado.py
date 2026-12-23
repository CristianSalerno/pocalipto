"""28 · Camión militar blindado 4x4 con torreta: el Hugs-4-All."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from grandes import *
import letras_rusas; letras_rusas.instalar(globals())
empezar(); pintar("6b6440", "4a4630")
P1, NEG, DEN, GRU = "pintura", "plastico", color("b9bca8"), .055
p = pieza("carroceria", oxido=.3); it = pieza("interior"); lu = pieza("luces")
RR, ZA, ZT, PISO = .57, -1.72, 1.72, 1.02
lados = ((1, "d"), (-1, "i"))
S = lambda pts, s: pts if s > 0 else [esp(q) for q in reversed(pts)]
def hacia(pz, pts, fuera, **k):
    """Plancha con la cara buena mirando a `fuera`, sin importar el orden de los puntos."""
    n = sum(((pts[i] - pts[0]).cross(pts[i + 1] - pts[0]) for i in range(1, len(pts) - 1)), Vector())
    return placa(pz, pts if n.dot(fuera) > 0 else pts[::-1], **k)
orden = lambda w: w if area(w) > 0 else w[::-1]
# ---------------------------------------------------------------- casco: chapas planas soldadas
# perfil del costado: y0 piso exterior, yc línea de quiebre, yt techo
XB, XC, XT, Y0, YC, YT = 1.10, 1.22, 1.00, .92, 1.46, 2.52
ZF, ZR = -1.02, 2.62                       # pie del parabrisas (a la altura YC) y cola
ZFT = -.52                                 # borde de arriba del parabrisas
zf = lambda y: ZF + (ZFT - ZF) * (y - YC) / (YT - YC)
x_ = lambda y: XC + (XT - XC) * (y - YC) / (YT - YC)
costado = {}
def pared(s):
    """Costado de arriba: plano inclinado con puertas y vidrios."""
    a, b, c, d = V(s * XC, YC, ZR), V(s * XC, YC, ZF), V(s * XT, YT, ZFT), V(s * XT, YT, ZR - .10)
    return plano3(*( (a, b, c) if s > 0 else (b, a, d)))
def marco_vidrio(pz, q, pol, nombre, padre=None, mira=False, h=0):
    """Vidrio blindado chico: marco abulonado que sobresale, vidrio grueso y tronera."""
    ag = agrandar(pol, .055); q2 = Plano(q.P(0, 0, h + .028), q.ea, q.eb)
    q2.chapa(pz, ag, [pol], .034, P1, .005); q2.bulones(pz, agrandar(pol, .030), .21, .011, "metal_osc")
    ce = q.P(sum(a for a, _ in pol) / len(pol), sum(b for _, b in pol) / len(pol)); g = pieza(nombre, ce, padre)
    n = len(pol); f = lambda d, hh: [q.P(a, b, h + hh) for a, b in agrandar(pol, d)]
    A, B_, C = f(-.004, .012), f(-.018, .020), f(-.004, -.050)
    ia, ib, ic = ([g.vert(v) for v in L_] for L_ in (A, B_, C))
    g.cara(ib, "vidrio_claro")
    for i in range(n): j = (i + 1) % n; g.cara([ia[i], ia[j], ib[j], ib[i]], "goma"); g.cara([ic[i], ic[j], ia[j], ia[i]], "goma")
    g.cara(list(reversed(ic)), "vidrio_claro")
    if mira:
        c = Vector((sum(a for a, _ in pol) / len(pol), min(b for _, b in pol) - .10)); disco(pz, q.P(c.x, c.y, h + .008), q.n, .045, .022, "metal_osc", 14); disco(pz, q.P(c.x, c.y, h + .02), q.n, .026, .02, "metal", 10); tubo(pz, q.P(c.x - .02, c.y - .03, h + .03), q.P(c.x + .05, c.y - .035, h + .03), .008, "metal_osc", 6)
ZP = [(-.62, .34), (.44, 1.34)]            # puertas de adelante y de atrás (z)
for s, l in lados:
    q = pared(s); A = lambda z, y: q.dd(V(s * x_(y), y, z)); G = .06
    pol = [A(ZR, YC), A(zf(YC), YC), A(zf(YT), YT), A(ZR - .10, YT)]
    pol = pol if area(pol) > 0 else pol[::-1]
    pu = [[(-.80, YC + .001), (.36, YC + .001), (.36, 2.38), (-.42, 2.38)], [(.46, YC + .001), (1.40, YC + .001), (1.40, 2.38), (.46, 2.38)]]
    pu2 = [[A(*t) for t in k] for k in pu]; pu2 = [k if area(k) > 0 else k[::-1] for k in pu2]
    vt = [A(z, y) for z, y in ((1.62, 1.92), (2.30, 1.92), (2.28, 2.26), (1.62, 2.26))]; vt = redondear(vt if area(vt) > 0 else vt[::-1], .03, 2)
    q.chapa(p, pol, [redondear(agrandar(k, .006), .03, 2) for k in pu2] + [vt], .055, P1, .006, DEN)
    marco_vidrio(p, q, vt, "vidrio_3" + l, mira=True)
    # quiebre de abajo
    a, b, c, d = V(s * XB, Y0, ZR), V(s * XB, Y0, -.98), V(s * XC, YC, ZF), V(s * XC, YC, ZR)
    qb = plano3(a, b, c) if s > 0 else plano3(b, a, d); arc = [(ZT + r * math.cos(t), .60 + r * math.sin(t)) for r in (.76,) for t in [.434 + (math.pi - .868) * i / 12 for i in range(13)]]
    C2 = lambda z, y: qb.dd(V(s * (XB + (XC - XB) * (y - Y0) / (YC - Y0)), y, z)); pb = [(ZR - .12, Y0), (ZR, YC), (ZF, YC), (-.98, Y0)] + [(z, max(y, Y0)) for z, y in reversed(arc)]
    pb2 = [C2(*t) for t in pb]; puL = [[(z0, 1.02), (z1, 1.02), (z1, YC - .001), (z0, YC - .001)] for z0, z1 in ((-.80, .36), (.46, 1.40))]
    qb.chapa(p, orden(pb2), [], .05, P1, .006, DEN)
    # puertas (tapa gruesa apoyada sobre el costado, bisagras a la vista)
    for i, (k, zb) in enumerate(zip(pu2, (-.80 + .02, .46 + .02))):
        nom = "puerta_%d%s" % (i + 1, l); y = 1.95; d_ = pieza(nom, V(s * (x_(1.9) + .02), 1.9, zb), oxido=.3)
        zz = ((-.36, .22), (.60, 1.24))[i]; v = [A(z, yy) for z, yy in ((zz[0] - (.0 if i else .03), 1.90), (zz[1], 1.90), (zz[1], 2.24), (zz[0] + (.0 if i else .10), 2.24))]; v = redondear(v if area(v) > 0 else v[::-1], .03, 2)
        q3 = Plano(q.P(0, 0, .022), q.ea, q.eb); q3.chapa(d_, redondear(k, .03, 2), [v], .085, P1, .008, DEN)
        marco_vidrio(d_, q, v, "vidrio_%d%s" % (i + 1, l), nom, True, .022)
        for yy in (1.62, 2.28):                                    # bisagras
            zz0 = zb + (0 if i or yy < 2 else .30); w = q.dd(V(s * x_(yy), yy, zz0)); c0 = q.P(*w, .045); t = Vector((-(XC - XT) * s, YT - YC, 0)).normalized(); tubo(d_, c0 - t * .07, c0 + t * .07, .020, "metal_osc", 10)
            caja(d_, c0 + Z * .09 - q.n * .012, (.010, .045, .09), P1, .005, (q.n, t, q.n.cross(t)), 1)
        w = q.dd(V(s * x_(1.68), 1.68, zz[1] + .02)); c0 = q.P(*w, .03); disco(d_, c0, q.n, .035, .02, "metal_osc", 14); tubo(d_, c0 + q.n * .025 + Z * .02, c0 + q.n * .025 - Z * .15, .013, "metal", 8)
        w = q.dd(V(s * x_(1.70), 1.70, (zz[0] + zz[1]) / 2)); c0 = q.P(*w, -.075); caja(d_, c0, (.02, .03, .13), NEG, .012)
    # estribo de caño y escalón
    cano(p, [V(s * 1.10, .92, -.72), V(s * 1.20, .60, -.70), V(s * 1.20, .60, .86), V(s * 1.10, .92, .88)], .022, "metal_osc", .06, 8)
    for z in (-.40, .55): caja(p, V(s * 1.13, .605, z), (.09, .012, .22), "metal_osc", .006, pasos=1); tubo(p, V(s * 1.18, .6, z), V(s * 1.05, .93, z), .014, "metal_osc", 6)
    # bidones y caja atrás
    e = pieza("espejo_" + l, V(s * 1.16, 1.75, -.78)); m = V(s * 1.44, 1.88, -.98); cano(e, [V(s * 1.17, 1.70, -.86), m + V(0, -.20, 0), m + V(0, .20, 0), V(s * 1.08, 2.18, -.66)], .013, NEG, .05, 7)
    caja(e, m, (.10, .16, .028), P1, .02); extruir(e, rect(-.085, -.145, .085, .145, .015, 2), m + Z * .029, X, Y, .002, "espejo")
# frente alto, techo, cola y piso
q = plano3(V(XC, YC, ZF), V(-XC, YC, ZF), V(-XT, YT, ZFT)); F = lambda x, y: q.dd(V(x, y, zf(y)))
vp = []
for s in (1, -1):
    v = [F(s * a, b) for a, b in ((.07, 1.82), (.985, 1.82), (.90, 2.32), (.07, 2.32))]; vp.append(redondear(v if area(v) > 0 else v[::-1], .035, 2))
q.chapa(p, [F(XC, YC), F(-XC, YC), F(-XT, YT), F(XT, YT)], vp, .055, P1, .006, DEN)
marco_vidrio(p, q, vp[0], "vidrio_parabrisas"); marco_vidrio(p, q, vp[1], "vidrio_parabrisas_i")
for s in (1, -1):
    b = q.P(*F(s * .52, 1.71), .035); disco(p, b, q.n, .02, .03, NEG, 10); tubo(p, b + q.n * .02, q.P(*F(s * .30, 2.10), .035), .007, NEG, 6)
    w = q.P(*F(s * .52, 2.42), .0); caja(p, w - Z * .03, (.40, .012, .06), P1, .006, pasos=1)
ZTO, RT = .92, .47                                   # torreta: centro y radio del agujero
to = Plano(V(0, YT, 0), X, -Z)
tch = [(-XT, -(ZR - .10)), (XT, -(ZR - .10)), (XT, -ZFT), (-XT, -ZFT)]
to.chapa(p, tch, [[(RT * math.cos(2 * math.pi * i / 28), -ZTO + RT * math.sin(2 * math.pi * i / 28)) for i in range(28)]], .05, P1, .006, DEN)
disco(p, V(0, YT + .015, ZTO), Y, RT + .09, .035, "metal_osc", 36, r_int=RT)
for i in range(16): t = 2 * math.pi * i / 16; revolucion(p, V((RT + .065) * math.cos(t), YT + .03, ZTO + (RT + .065) * math.sin(t)), Y, [(.014, 0), (.014, .012), (0, .014)], "metal", 6)
q = plano3(V(-XC, YC, ZR), V(XC, YC, ZR), V(XT, YT, ZR - .10)); T = lambda x, y: q.dd(V(x, y, ZR - .10 * (y - YC) / (YT - YC)))
pt = rect(*T(-.42, 1.50), *T(.42, 2.36), .04, 2); q.chapa(p, [T(-XC, YC), T(XC, YC), T(XT, YT), T(-XT, YT)], [agrandar(pt, .006)], .055, P1, .006, DEN)
placa(p, [V(-XB, Y0, ZR - .12), V(XB, Y0, ZR - .12), V(XC, YC, ZR), V(-XC, YC, ZR)], g=.05, mat_dentro=DEN)
dt = pieza("puerta_tras_d", V(.42, 1.9, ZR + .02), oxido=.3); vt = rect(*T(-.20, 1.98), *T(.20, 2.24), .03, 2)
q3 = Plano(q.P(0, 0, .022), q.ea, q.eb); q3.chapa(dt, pt, [vt], .085, P1, .008, DEN); marco_vidrio(dt, q, vt, "vidrio_luneta", "puerta_tras_d", True, .022)
for yy in (1.66, 2.22): c0 = q.P(*T(.42, yy), .045); tubo(dt, c0 - Y * .07, c0 + Y * .07, .02, "metal_osc", 10); caja(dt, c0 - X * .09 - Z * .012, (.09, .045, .010), P1, .005, pasos=1)
c0 = q.P(*T(-.32, 1.80), .03); disco(dt, c0, q.n, .035, .02, "metal_osc", 14); tubo(dt, c0 + Z * .025, c0 + V(.15, 0, .025), .013, "metal", 8)
caja(p, V(0, Y0 + .02, .85), (XB - .02, .04, 1.72), "metal_osc", .01, pasos=1)
# ---------------------------------------------------------------- trompa: capó inclinado y guardabarros planos
ZN = -2.62
cp = pieza("capo", V(0, 1.56, -1.04), oxido=.3)
h0, h1, h2, h3 = V(.62, 1.30, ZN + .05), V(-.62, 1.30, ZN + .05), V(-.80, 1.57, -1.04), V(.80, 1.57, -1.04)
qh = placa(cp, [h0, h1, h2, h3], g=.03, mat_dentro="metal_osc"); H = lambda x, z: qh.dd(V(x, 1.30 + .27 * (z - ZN - .05) / (-1.04 - ZN - .05), z))
qh.bulones(cp, [H(.56, -2.50), H(-.56, -2.50), H(-.74, -1.10), H(.74, -1.10)], .32)
for s in (1, -1):
    hacia(cp, [V(s * .84, 1.14, -1.04), V(s * .66, 1.14, ZN + .05), V(s * .62, 1.30, ZN + .05), V(s * .80, 1.57, -1.04)], V(s, 0, 0), g=.03, mat_dentro="metal_osc")
    for i in range(6): z = -1.35 - i * .10; x = .735 + .17 * (z + 1.35) / 1.5 + .012; caja(cp, V(s * (x + .012), 1.32, z), (.012, .085, .022), "interior_negro", .004, pasos=1); caja(cp, V(s * (x + .022), 1.32, z + .025), (.010, .09, .010), P1, .004, (V(s, 0, -.9), Y, V(s * .9, 0, 1)), 1)
    cano(cp, [qh.P(*H(s * .40, -2.36)), qh.P(*H(s * .40, -2.36), .05), qh.P(*H(s * .22, -2.36), .05), qh.P(*H(s * .22, -2.36))], .009, "metal", .02, 6)
    tubo(cp, V(s * .80, 1.25, -1.9), V(s * .80, 1.12, -1.9), .012, "metal", 6)
nh = qh.P(*H(.34, -1.55), .05); caja(cp, nh, (.17, .05, .26), P1, .02, (qh.ea, qh.n, -qh.eb), 2, (.85, .8)); caja(cp, nh + V(0, .03, -.245), (.13, .022, .02), "interior_negro", .005, pasos=1)
mallar_texto(cp, "МИР ВСЕМ", qh.P(*H(-.26, -1.62), .001), X, -qh.eb if qh.eb.z > 0 else qh.eb, .17, color("d8d2b0"), .003, ancho_max=.58)
# frente: parrilla blindada de tablillas y faros
q = Plano(V(0, 1.14, ZN), -X, Y)
fr = [(-1.16, -.24), (1.16, -.24), (1.16, .04), (.66, .16), (-.66, .16), (-1.16, .04)]; ph = rect(-.50, -.16, .50, .11, .03, 2); fh = [circulo(s * .86, -.10, .105, 24) for s in (-1, 1)]
q.chapa(p, fr, [ph] + fh, .05, P1, .007); q.bulones(p, agrandar(ph, .035), .16)
for i in range(6): caja(p, V(0, 1.005 + .042 * i, ZN + .02), (.50, .022, .006), P1, .003, (X, V(0, 1, .8), V(0, -.8, 1)), 1)
caja(p, V(0, 1.11, ZN + .07), (.52, .16, .01), "interior_negro", .003, pasos=1)
for s, l in lados:
    c = V(s * .86, 1.04, ZN + .01); g = pieza("lente_d" + l, c); faro_redondo(lu, c, -Z, .095, "metal_osc", .06, g)
    for k in (-.05, .05): tubo(p, c + V(k, -.115, -.035), c + V(k, .115, -.035), .007, "metal_osc", 6)
    revolucion(p, c, -Z, [(.118, .0), (.122, .02), (.112, .04), (.105, .03)], "metal_osc", 22)
    luz(lu, V(s * 1.08, 1.10, ZN - .008), -Z, .034, "luz_giro")
    # guardabarros de chapa plegada
    gz = [(ZN, 1.18), (ZN, .90), (ZN + .13, .82), (-2.30, 1.18), (-2.02, 1.32), (-1.30, 1.34), (-1.06, 1.12), (-.98, .92), (-.98, 1.46), (-1.02, 1.46)]
    top = [(ZN, 1.18), (-1.02, 1.46)]
    hacia(p, [V(s * 1.22, 1.46, -1.0), V(s * 1.18, 1.18, ZN), V(s * .58, 1.18, ZN), V(s * .58, 1.46, -1.0)], Y, g=.03)
    qf = Plano(V(s * 1.20, 0, 0), Z * -s, Y); ar = [(ZA + .69 * math.cos(t), .60 + .69 * math.sin(t)) for t in [math.pi * (.10 + .80 * i / 12) for i in range(13)]]
    pol = [(ZN, .90), (ZN, 1.18), (-1.0, 1.46), (-.98, .86)] + ar
    pol = [(-s * a, b) for a, b in pol]; qf.chapa(p, orden(pol), [], .035, P1, .006)
    barrido(p, [V(s * 1.215, y, z) for z, y in ar], .03, "goma", 6, ovalo=(1, .8), giro_ref=X)
    pasarruedas(p, ZA, .60, .69, 1.19, .45)
    barrido(p, [V(s * 1.17, max(y, .9), z) for z, y in arc], .035, "goma", 6, ovalo=(1, .8), giro_ref=X)
    caja(p, V(s * .98, .62, ZT + .82), (.20, .22, .008), "goma", .004, pasos=1); caja(p, V(s * .98, .62, ZA + .80), (.18, .20, .008), "goma", .004, pasos=1)
    rueda("rueda_d" + l, (s * .98, RR, ZA), RR, .36, s, "utilitaria", .29, dibujo="tacos", mat=P1, seg=22); rueda("rueda_t" + l, (s * .98, RR, ZT), RR, .36, s, "utilitaria", .29, dibujo="tacos", mat=P1, seg=22)
    tubo(p, V(s * .45, .78, ZN + .02), V(s * .45, .78, 2.5), .075, "metal_osc", 4, giro_ref=V(0, 1, 1))
    for z in (ZA, ZT): barrido(p, bezier(V(s * .56, .80, z - .55), V(s * .56, .58, z), V(s * .56, .80, z + .55), 4), .035, "metal_osc", 6, ovalo=(1, 1)); tubo(p, V(s * .62, .56, z + .14), V(s * .62, .82, z + .17), .034, "metal", 9); tubo(p, V(s * .62, .80, z + .17), V(s * .62, 1.02, z + .20), .045, "metal_osc", 9)
    # gancho de remolque
    barrido(p, [V(s * .62 + .055 * math.cos(t), .80, ZN - .20 - .055 * math.sin(t)) for t in [math.pi * i / 8 for i in range(9)]], .016, color("a83018"), 7)
pasarruedas(p, ZT, .60, .74, 1.08, .42)
for z in (ZA, ZT): tubo(p, V(-.85, RR, z), V(.85, RR, z), .065, "metal_osc", 10); bola(p, V(.12, RR, z), .17, "metal_osc", 14, 8); tubo(p, V(.12, RR, z), V(.0, .70, z * .3), .035, "metal", 8)
tubo(p, V(-.78, .50, ZA + .20), V(.78, .50, ZA + .20), .018, "metal", 8)
# paragolpes con malacate
b = pieza("paragolpes_del", V(0, .86, ZN - .12), oxido=.4)
caja(b, V(0, .80, ZN - .13), (1.12, .13, .055), "metal_osc", .02); 
for x in (-.98, -.76, .76, .98): extruir(b, [(-.10, -.10), (-.02, -.10), (.10, .10), (.02, .10)], V(x, .80, ZN - .187), -X, Y, .004, color("c9a21a"))
tubo(b, V(-.24, .985, ZN - .12), V(.24, .985, ZN - .12), .062, "metal", 16); 
for x in (-.27, .27): caja(b, V(x, .98, ZN - .12), (.04, .085, .08), NEG, .015)
for i in range(9): x = -.20 + .05 * i; revolucion(b, V(x, .985, ZN - .12), X, [(.062, -.02), (.070, -.012), (.070, .012), (.062, .02)], "metal", 12)
extruir(b, rect(-.13, -.035, .13, .035, .02), V(0, .86, ZN - .19), -X, Y, .02, "metal", .004); bola(b, V(0, .86, ZN - .215), .032, color("a83018"), 10, 6)
chapita(b, V(-.48, .80, ZN - .186), -Z, "NO TOUCH", .30, .10, "3b3a2c", "d8d2b0")
for s in (-1, 1): cano(b, [V(s * .60, .90, ZN - .14), V(s * .60, 1.36, ZN - .10), V(0, 1.36, ZN - .10)], .026, "metal_osc", .10, 9)
cano(b, [V(-1.06, .90, ZN - .14), V(-1.06, 1.20, ZN - .10), V(-.60, 1.20, ZN - .10)], .022, "metal_osc", .09, 8); cano(b, [V(1.06, .90, ZN - .14), V(1.06, 1.20, ZN - .10), V(.60, 1.20, ZN - .10)], .022, "metal_osc", .09, 8)
b = pieza("paragolpes_tras", V(0, .80, ZR + .02), oxido=.4); caja(b, V(0, .80, ZR), (1.08, .10, .06), "metal_osc", .02); caja(b, V(0, .92, ZR + .02), (.42, .012, .10), "metal_osc", .005, pasos=1)
for x in (-.35, .35): cano(b, [V(x, .74, ZR + .02), V(x, .50, ZR + .05), V(0, .50, ZR + .05)], .015, "metal_osc", .05, 7)
chapita(b, V(-.74, .80, ZR + .062), Z, "МИР 00-01")
# ---------------------------------------------------------------- cola: luces, rueda de auxilio, bidones
for s, l in lados:
    c = V(s * .98, 1.24, ZR - .035); g = pieza("lente_t" + l, c); caja(p, c, (.075, .17, .045), "metal_osc", .012)
    for dy, m, r in ((.09, "luz_trasera", .045), (-.01, "luz_giro", .036), (-.10, "luz_atras", .030)): luz(g, c + V(0, dy, .046), Z, r, m)
    for z, y in ((2.42, 1.70), (-.93, 1.60)): a = V(s * (x_(y) + .012), y, z); luz(lu, a, V(s, .2, 0), .022, "luz_giro" if z < 0 else "luz_trasera")
ra = V(.78, 1.86, ZR + .115); 
def bidon(c, m, gy=0, texto=None):
    v0 = len(p.v); caja(p, c, (.17, .23, .075), color(m), .03); 
    for s in (-1, 1): caja(p, c + Z * s * .076, (.10, .14, .006), color(m), .004, pasos=1)
    cano(p, [c + V(-.08, .22, 0), c + V(-.08, .29, 0), c + V(.06, .29, 0), c + V(.06, .22, 0)], .012, color(m), .02, 6); tubo(p, c + V(.12, .21, 0), c + V(.12, .265, 0), .026, "metal_osc", 10)
    if texto: mallar_texto(p, texto, c + Z * .0825, X, Y, .06, color("d8d2b0"), .002, ancho_max=.18)
    p.mover(v0, giro(c, Y, gy))
bidon(V(.76, 1.86, ZR + .06), "5a2018", 0, "SOUP"); bidon(V(-.76, 1.86, ZR + .06), "4c5030", 0, "WATER?")
for x in (-.76, .76):
    caja(p, V(x, 1.60, ZR + .06), (.19, .012, .10), "metal_osc", .005, pasos=1)
    for y in (1.70, 1.96): cano(p, [V(x - .19, y, ZR - .06), V(x - .19, y, ZR + .15), V(x + .19, y, ZR + .15), V(x + .19, y, ZR - .06)], .008, "metal", .03, 6)
# palas y hacha en el costado izquierdo, escape alto a la derecha
xw = lambda y: -(x_(y) + .035)
for i, (y, z0_, z1_) in enumerate(((1.56, 1.55, 2.45),)):
    tubo(p, V(xw(y), y, z0_), V(xw(y), y, z1_ - .22), .016, "madera", 8); extruir(p, redondear([(-.11, -.08), (.08, -.085), (.14, 0), (.08, .085), (-.11, .08)], .02, 2), V(xw(y), y, z1_ - .12), Z, Y, .008, "metal_osc")
    for z in (z0_ + .15, z1_ - .3): caja(p, V(xw(y) + .01, y, z), (.03, .028, .015), "metal_osc", .005, pasos=1)
xe = 1.13; cano(p, [V(.50, .62, -.90), V(1.12, .70, -.90), V(1.16, 1.02, -.90)], .04, "oxido", .08, 10); 
tubo(p, V(xe + .06, 1.42, -.915), V(xe + .06, 2.18, -.915), .062, "metal_osc", 16); tubo(p, V(xe + .05, .98, -.905), V(xe + .06, 1.44, -.915), .038, "oxido", 10)
cano(p, [V(xe + .06, 2.16, -.915), V(xe + .06, 2.66, -.915), V(xe + .06, 2.74, -.80)], .036, "oxido", .06, 12)
for y in (1.55, 2.05): caja(p, V(xe + .01, y, -.90), (.07, .015, .07), "metal", .004, pasos=1)
for i in range(7): caja(p, V(xe + .128, 1.52 + .09 * i, -.915), (.004, .022, .03), "interior_negro", .002, pasos=1)
# techo: escotillas, ventilador, antenas, red y luces
for x in (-.5, .5): caja(p, V(x, YT + .02, -.16), (.28, .022, .22), P1, .012); caja(p, V(x, YT + .05, -.16), (.05, .012, .02), "metal_osc", .005); [tubo(p, V(x + k, YT + .035, .065), V(x + k + .08, YT + .035, .065), .016, "metal_osc", 8) for k in (-.22, .14)]
caja(p, V(-.62, YT + .06, 2.05), (.22, .07, .26), P1, .03); [caja(p, V(-.62, YT + .06, 2.315 - .0), (.17, .04, .004), "interior_negro", .002, pasos=1)]
def rollo(c, a, r, m):
    tubo(p, c - X * a, c + X * a, r, m, 14)
    for k in (-.6, .6): revolucion(p, c + X * a * k, X, [(r, -.02), (r + .006, -.015), (r + .006, .015), (r, .02)], "cuero", 14)
    for s in (-1, 1): revolucion(p, c + X * a * s, X * s, [(r * .7, .001), (r * .6, -.012), (r * .35, .003), (0, .003)], m, 14)
rollo(V(.52, YT + .10, 2.02), .34, .10, color("6e6a4a")); rollo(V(.52, YT + .085, 2.24), .32, .085, color("4a5240"))
for x, h in ((-.86, 1.5), (.86, 1.1)): disco(p, V(x, YT + .03, 2.40), Y, .035, .06, "goma", 10); barrido(p, bezier(V(x, YT + .06, 2.40), V(x, YT + h * .6, 2.42), V(x, YT + h, 2.62), 8), [.007 - .0006 * i for i in range(9)], NEG, 5)
caja(p, V(0, YT + .09, ZFT + .10), (.62, .012, .03), "metal_osc", .005, pasos=1)
for x in (-.48, -.16, .16, .48): c = V(x, YT + .10, ZFT + .06); revolucion(p, c, -Z, [(0, -.07), (.055, -.05), (.072, .0), (.072, .018)], NEG, 14); revolucion(lu, c, -Z, [(.068, .012), (.04, .022), (0, .026)], "luz_delantera", 14); tubo(p, V(x, YT, ZFT + .10), V(x, YT + .05, ZFT + .09), .01, "metal_osc", 6)
for s in (-1, 1): cano(p, [V(s * .92, YT, -.35), V(s * .92, YT + .09, -.35), V(s * .92, YT + .09, .35), V(s * .92, YT, .35)], .012, "metal_osc", .04, 6)
mallar_texto(p, "ДРУЖБА", V(x_(1.68) + .006, 1.66, 1.98), -Z, V(-.2075, 1, 0), .13, color("d8d2b0"), .002, ancho_max=.62)
mallar_texto(p, "13", V(-x_(1.74) - .006, 1.74, 1.98), Z, V(.2075, 1, 0), .11, color("d8d2b0"), .002, ancho_max=.6)
# ---------------------------------------------------------------- torreta (gira en Y)
t = pieza("torreta", V(0, YT + .035, ZTO), oxido=.3); O = V(0, YT + .035, ZTO)
revolucion(t, O, Y, [(RT - .03, -.06), (RT + .04, -.06), (RT + .045, .0), (RT + .04, .05), (RT - .03, .05)], "metal_osc", 36)
N8 = 8; R0, R1, H0, H1 = .56, .50, .03, .50
def esq(i, r, h): a = 2 * math.pi * (i + .5) / N8; return O + V(r * math.sin(a), h, -r * math.cos(a))
for i in range(-1, N8 - 1):                       # escudo octogonal, abierto adelante para el arma
    a, b, c, d = esq(i - 1, R0, H0), esq(i, R0, H0), esq(i, R1, H1), esq(i - 1, R1, H1); fr_ = i % N8 == 0
    pl = plano3(b, a, d) if plano3(b, a, d).n.dot((a + b) / 2 - O) > 0 else plano3(a, b, c)
    w = [pl.dd(q_) for q_ in (a, b, c, d)]; w = w if area(w) > 0 else w[::-1]; c2 = Vector((sum(k[0] for k in w) / 4, sum(k[1] for k in w) / 4))
    if fr_: pl.chapa(t, w, [rect(c2.x - .075, c2.y - .13, c2.x + .075, c2.y + .17, .02, 2)], .022, P1, .004); continue
    hu = rect(c2.x - .11, c2.y + .02, c2.x + .11, c2.y + .13, .02, 2) if i in (1, 7, -1, 3, 5) else None
    pl.chapa(t, w, [hu] if hu else [], .022, P1, .004); pl.bulones(t, agrandar(w, -.03), .20, .008)
    if hu: g = pl.P(c2.x, c2.y + .075, -.012); caja(t, g, (.115, .058, .006), "vidrio_claro", .002, (pl.ea, pl.eb, pl.n), 1)
# escotilla: medio techo fijo atrás y tapa abierta
hi = [(R1 * math.sin(2 * math.pi * (i + .5) / 8), R1 * math.cos(2 * math.pi * (i + .5) / 8)) for i in range(8)]
es = pieza("torreta_escotilla", O + V(0, H1 + .01, .30), "torreta", oxido=.3); vi = giro(O + V(0, H1 + .01, .30), X, 62)
v0 = len(es.v); disco(es, O + V(0, H1 + .012, -.02), Y, .31, .024, P1, 24, bisel=.005); disco(es, O + V(0, H1 + .03, -.02), Y, .20, .014, P1, 20, bisel=.004); cano(es, [O + V(-.08, H1 - .004, -.18), O + V(-.08, H1 - .05, -.18), O + V(.08, H1 - .05, -.18), O + V(.08, H1 - .004, -.18)], .009, "metal", .02, 6); es.mover(v0, vi)
Plano(O + V(0, H1 + .004, 0), X, -Z).chapa(t, [(a, b) for a, b in hi], [[(.33 * math.cos(2 * math.pi * i / 24), .02 + .33 * math.sin(2 * math.pi * i / 24)) for i in range(24)]], .02, P1, .003)
for x in (-.12, .12): tubo(t, O + V(x - .05, H1 + .015, .31), O + V(x + .05, H1 + .015, .31), .016, "metal_osc", 8)
# ametralladora pesada
ar_ = pieza("torreta_arma", O + V(0, .30, -.44), "torreta"); g = O + V(0, .32, -.44)
caja(t, O + V(0, .13, -.42), (.05, .11, .05), "metal_osc", .012); 
for s in (-1, 1): caja(t, O + V(s * .058, .25, -.43), (.008, .07, .04), "metal_osc", .004, pasos=1)
caja(ar_, g + V(0, 0, .12), (.042, .058, .23), "metal_osc", .010); caja(ar_, g + V(0, .062, .10), (.038, .010, .16), "metal", .005); caja(ar_, g + V(0, -.01, -.15), (.034, .040, .06), "metal_osc", .008)
revolucion(ar_, g + V(0, 0, -.20), -Z, [(.036, 0), (.036, .30), (.020, .31), (.018, .78), (.028, .79), (.028, .90), (.016, .90), (.012, .86), (0, .86)], "metal_osc", 14)
for i in range(5):
    for k in range(6): a = 2 * math.pi * k / 6 + i * .5; d = V(math.cos(a), math.sin(a), 0); revolucion(ar_, g + V(0, 0, -.235 - .05 * i) + d * .0345, d, [(.010, 0), (0, .003)], "interior_negro", 6)
for s in (-1, 1): tubo(ar_, g + V(s * .055, -.03, .37), g + V(s * .055, .07, .37), .013, "goma", 8); tubo(ar_, g + V(s * .03, .0, .34), g + V(s * .055, -.0, .37), .008, "metal", 6)
tubo(ar_, g + V(0, .07, -.02), g + V(0, .10, -.02), .005, "metal", 6); tubo(ar_, g + V(0, .06, .24), g + V(0, .11, .24), .006, "metal", 6)
caja(ar_, g + V(-.13, -.03, .10), (.07, .085, .13), color("4c5030"), .010); mallar_texto(ar_, "МИР", g + V(-.2005, -.03, .10), Z, Y, .05, color("d8d2b0"), .002)
for i in range(7): a = i / 6; c = g + V(-.045 - .07 * a, .055 + .025 * math.sin(a * math.pi), .10); tubo(ar_, c - Z * .055, c + Z * .035, .008, color("b08830"), 6); tubo(ar_, c - Z * .055, c - Z * .08, .006, "oxido", 6, r2=.002)
c = O + V(.30, .40, -.44); revolucion(t, c, -Z, [(0, -.06), (.05, -.045), (.066, 0), (.066, .02)], NEG, 14); revolucion(t, c, -Z, [(.062, .012), (.035, .022), (0, .026)], "luz_delantera", 14); tubo(t, c - Y * .06, c - V(0, .16, -.02), .01, "metal_osc", 6)
# ---------------------------------------------------------------- adentro
caja(it, V(0, PISO - .03, .84), (1.05, .03, 1.72), color("2c2e2a"), .008, pasos=1)
xd, HY, zd = -.52, PISO + .54, .10
tablero(it, -.66, 1.72, 1.06, "clasico", xd, NEG, P1, .30, .30, radio=True, guantera=False, relojes_=3)
vo = V(xd, 1.86, -.60); volante(vo, 34, .20, 3); columna(it, vo, 34, .20); pedales(it, xd, PISO, -.80, False)
caja(it, V(0, PISO + .20, -.34), (.17, .20, .50), color("2c2e2a"), .06); palanca_cambios(it, V(-.06, PISO + .40, -.10), .24); palanca_cambios(it, V(.06, PISO + .40, -.02), .18)
AS = color("4a4c38")
for x in (xd, .52): asiento(it, V(x, HY, zd), .50, AS, NEG, .62, 12, True, .2, 0, True, 0, .22)
PL = [(1, xd, HY, zd), (2, .52, HY, zd), (3, -.62, HY, 1.24), (4, .62, HY, 1.24)]
for n, x, y, z in PL[2:]: asiento(it, V(x, y, z), .48, AS, NEG, .60, 10, True, .2, 0, True, 0, .22)
for n, x, y, z in PL: plaza(n, V(x, y, z), V(x, PISO, z - .62))
for x in (-.62, .62):                                              # cinturones
    for s in (-1, 1): barrido(it, bezier(V(x + s * .10, HY + .50, 1.44), V(x + s * .10, HY + .25, 1.30), V(x + s * .16, HY - .02, 1.30), 6), .02, "tela2", 4, ovalo=(1, .12), giro_ref=X)
# puesto del tirador: tarima y asiento colgante
disco(it, V(0, PISO + .16, ZTO), Y, .30, .03, "metal_osc", 20, bisel=.005); tubo(it, V(0, PISO, ZTO), V(0, PISO + .15, ZTO), .06, "metal_osc", 10)
sl = pieza("torreta_asiento", V(0, YT, ZTO), "torreta"); hs = V(0, 2.55, ZTO + .08)
cojin(sl, hs + V(0, -.09, -.04), (X, Y, Z), (.17, .035, .14), "cuero", 0, 16, 5)
for s in (-1, 1): cano(sl, [hs + V(s * .16, -.12, .0), hs + V(s * .30, -.12, .10), V(s * .33, 2.50, ZTO + .20)], .010, "metal", .05, 6)
tubo(sl, hs + V(-.17, -.125, 0), hs + V(.17, -.125, 0), .012, "metal", 6); plaza(5, hs, V(0, 1.74, ZTO - .30))
cano(sl, [hs + V(-.15, -.12, -.05), V(-.15, 1.72, ZTO - .28), V(.15, 1.72, ZTO - .28), hs + V(.15, -.12, -.05)], .012, "metal", .06, 6); caja(sl, V(0, 1.725, ZTO - .30), (.15, .008, .08), "metal_osc", .004, pasos=1)
# atrás: cajas de munición, estante, luz de techo
def cajon(c, m, texto, gy=0):
    v0 = len(it.v); caja(it, c, (.17, .11, .10), color(m), .010, pasos=1); caja(it, c + Y * .105, (.175, .018, .105), color(m), .006, pasos=1); caja(it, c + V(0, .13, 0), (.06, .008, .012), "metal", .003, pasos=1); mallar_texto(it, texto, c + Z * .1005, X, Y, .05, color("d8d2b0"), .001, ancho_max=.28); it.mover(v0, giro(c, Y, gy))
cajon(V(-.80, PISO + .11, 1.95), "4c5030", "BOOM"); cajon(V(-.80, PISO + .35, 1.97), "4c5030", "SNACKS", 6); cajon(V(-.80, PISO + .11, 2.25), "4c5030", "MORE BOOM"); cajon(V(.80, PISO + .11, 2.10), "5a4a30", "SOCKS", -8)
for z in (.0, 1.9): caja(it, V(0, YT - .065, z), (.09, .012, .14), "plastico_claro", .006)
for s in (-1, 1): tubo(it, V(s * .80, YT - .10, -.30), V(s * .80, YT - .10, 2.35), .012, "metal", 6)
motor(p, V(0, 1.06, -1.55), "nafta", .32, z_radiador=-2.42)
marcas_comunes(-2.95, 2.95, 1.35, (.86, 1.04, ZN - .05), V(0, 1.5, -1.8), V(xe + .06, 2.74, -.76), V(1.13, 1.10, 2.35), .3)
terminar("blindado")
