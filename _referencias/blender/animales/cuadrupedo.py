"""CUADRÚPEDO genérico: todas las medidas en "alzadas" (1 = alto de la cruz), salvo la cabeza, en largos de cabeza.
Cada especie (especies.py) cambia lo que haga falta."""
import math
import numpy as np
from nucleo import *

NEGRO = (.012, .010, .010); CREMA = (.62, .52, .36)

BASE = dict(
    alto=.5, voxel=None, caras=12000,
    # cuerpo: y, z, medio ancho, arriba, abajo
    torso=[(-.56, .86, .03, .03, .03), (-.48, .86, .125, .11, .14), (-.32, .865, .165, .125, .19), (-.08, .855, .155, .115, .155), (.13, .84, .185, .14, .21),
           (.32, .83, .195, .15, .235), (.45, .82, .15, .12, .17), (.54, .80, .03, .03, .03)],
    cuello=((.32, .88), (.54, 1.13), .155, .125), cuello_ancho=.92,
    # patas delanteras: hombro, codo, muñeca, garra; radios
    del_y=[(.30, .74), (.24, .47), (.275, .17), (.30, .055)], del_r=[.10, .062, .042, .038], del_x=(.125, .105),
    tras_y=[(-.36, .80), (-.24, .48), (-.47, .25), (-.42, .055)], tras_r=[.14, .078, .042, .038], tras_x=(.115, .11),
    pie="garra", pie_r=(.056, .078, .048), pie_ade=.045,
    cabeza=(.60, 1.20), cabeza_l=.435, cabeza_giro=-.12,
    craneo=((.27, .07), (.285, .30, .255)), hocico=[(.38, .01, .20, .15, .13), (.52, -.015, .175, .12, .11), (.70, -.03, .158, .105, .10), (.83, -.035, .14, .095, .085), (.90, -.035, .06, .05, .05)],
    mandibula=((.26, -.13), (.79, -.145), .09, .070), boca=.30, boca_y=.42, cachete=(.165, .30, -.06, .135),
    ojo=(.158, .465, .085, .078), ojo_giro=.45, iris=(.085, .032, .010), pupila="redonda", ceja=(.12, .47, .175, .075), parpado=.17,
    trufa=(.885, .040, .074), trufa_color=NEGRO,
    oreja=dict(tipo="caida", pos=(.215, .16, .20), largo=.42, ancho=.17, grueso=.030),
    cola=dict(largo=.62, r=(.055, .062), alza=.5, curva=.7, pelo=1.0, punta_clara=True),
    k=.05, dureza=.022, cuernos=None, colmillos=.42, crin=None, ubre=False, lana=0.0, pelaje=None, pelo=1.0, heridas=False, infectable=False)


def hacer(nombre, E):
    e = dict(BASE); e.update(E); H = e["alto"]; s = Escultura(nombre, e["voxel"] or H * .0084); s.e = e; K = e["k"] * H
    A = lambda p, x=0.0: V(x * H, p[0] * H, p[1] * H)
    # ------------------------------------------------------------ huesos
    s.hueso("raiz", None, (0, 0, 0))
    hy, hz = e["tras_y"][0]; dy, dz = e["del_y"][0]
    zc = np.interp(hy, [t[0] for t in e["torso"]], [t[1] for t in e["torso"]])
    s.hueso("cadera", "raiz", A((hy, zc))); s.hueso("lomo", "cadera", A((hy * .35 + dy * .65 - .22, zc)))
    s.hueso("pecho", "lomo", A((dy - .10, zc)))
    c0, c1, cr0, cr1 = e["cuello"]
    s.hueso("cuello", "pecho", A(c0)); s.hueso("cuello2", "cuello", (A(c0) + A(c1)) / 2)
    s.hueso("cabeza", "cuello2", A(c1))
    for l, sg in (("_i", -1), ("_d", 1)):
        x0, x1 = e["del_x"]; q = e["del_y"]
        s.hueso("brazo" + l, "pecho", A(q[0], sg * x0)); s.hueso("antebrazo" + l, "brazo" + l, A(q[1], sg * (x0 * .4 + x1 * .6)))
        s.hueso("mano" + l, "antebrazo" + l, A(q[2], sg * x1)); s.hueso("garra_mano" + l, "mano" + l, A(q[3], sg * x1))
        x0, x1 = e["tras_x"]; q = e["tras_y"]
        s.hueso("muslo" + l, "cadera", A(q[0], sg * x0)); s.hueso("pierna" + l, "muslo" + l, A(q[1], sg * (x0 * .4 + x1 * .6)))
        s.hueso("pie" + l, "pierna" + l, A(q[2], sg * x1)); s.hueso("garra" + l, "pie" + l, A(q[3], sg * x1))
    # ------------------------------------------------------------ cuerpo
    s.loft([(hy * H, "cadera"), ((hy * .35 + dy * .65 - .22) * H, "lomo"), ((dy - .08) * H, "pecho")], [tuple(v * H for v in t) for t in e["torso"]], k=K, n=e.get("torso_n", 2.15), pelo=1.0)
    m = (A(c0) + A(c1)) / 2
    s.cono("cuello", A(c0), m, cr0 * H, (cr0 + cr1) / 2 * H, k=K * 1.8, ancho=e["cuello_ancho"], pelo=1.0)
    s.cono("cuello2", m, A(c1), (cr0 + cr1) / 2 * H, cr1 * H, k=K, ancho=e["cuello_ancho"], pelo=1.0)
    if e.get("pechera"):  # pelo de más en el pecho y el cuello
        y, z, r = e["pechera"]; s.elip("cuello", A((y, z)), (r * H * .85, r * H * .8, r * H * 1.15), rx(.35), k=K * 2, pelo=1.3, claro=.4)
    # ------------------------------------------------------------ patas
    for g, q, rr, xx, raiz in (("del", e["del_y"], e["del_r"], e["del_x"], ("brazo", "antebrazo", "mano", "garra_mano")), ("tras", e["tras_y"], e["tras_r"], e["tras_x"], ("muslo", "pierna", "pie", "garra"))):
        x0, x1 = xx; X = [x0, x0 * .4 + x1 * .6, x1, x1]; r = [v * H for v in rr]
        p = [A(q[i], X[i]) for i in range(4)]
        s.par("cono", raiz[0], p[0] + V(-.01 * H, 0, 0), p[1], r[0], r[1], k=K * 1.2, ancho=.72 if g == "tras" else .66, pelo=.85)
        s.par("cono", raiz[1], p[1], p[2], r[1] * .95, r[2], k=K * .5, ancho=.85, pelo=.55)
        med = (p[1] * .7 + p[2] * .3) + V(0, (-.012 if g == "tras" else .0) * H, 0)
        s.par("elip", raiz[1], med, (r[1] * .72, r[1] * .95, r[1] * 1.7), k=K * .5, pelo=.55)
        s.par("cono", raiz[2], p[2], p[3] + V(0, 0, .01 * H), r[2] * (1.0 if g == "tras" else .95), r[3], k=K * .3, ancho=.9, pelo=.35)
        if e["pie"] == "garra":
            a, b, c = [v * H for v in e["pie_r"]]; ade = e["pie_ade"] * H; f = .88 if g == "tras" else 1.0
            s.par("elip", raiz[3], p[3] + V(0, ade * .7, c * .82 - p[3][2]), (a * f, b * f, c), k=K * .35, pelo=.25)
            for i, dx in enumerate((-.62, -.21, .21, .62)):
                ce = p[3] + V(dx * a * f, ade + b * (.52 - abs(dx) * .28) * f, c * .55 - p[3][2])
                s.par("elip", raiz[3], ce, (a * .27, b * .42, c * .55), k=K * .12, pelo=.18)
                for sg, l in ((1, "_d"), (-1, "_i")):
                    q0 = ce + V(0, b * .36, c * .02); q0 = V(q0[0] * sg, q0[1], q0[2]); u = e.get("una", .5)
                    s.tubo(raiz[3] + l, [q0, q0 + V(0, b * .2 * u, -c * .1), q0 + V(0, b * .34 * u, -c * .38)], [a * .085, a * .06, a * .012], (.05, .042, .035), .45, 5)
        else:  # pezuña (hendida o entera)
            a, b, c = [v * H for v in e["pie_r"]]; hend = e["pie"] == "hendida"
            s.par("cono", raiz[3], p[3], p[3] + V(0, b * .25, c * 1.0 - p[3][2]), r[3] * .98, a * .92, k=K * .25, pelo=.4)
            for sg, l in ((1, "_d"), (-1, "_i")):
                for dx in ((-.5, .5) if hend else (0,)):
                    ce = V((x1 * H + dx * a * .98) * sg, p[3][1] + b * .25, 0); w = a * (.52 if hend else 1.02)
                    v, ca = [], []; nn = 12
                    for zz, f, ad in ((c * 1.12, .86, -.10), (c * .55, .98, .06), (.0, 1.12, .24), (0, .0, .24)):
                        for j in range(nn):
                            g_ = 2 * math.pi * j / nn; y = math.sin(g_)
                            v.append(ce + V(math.cos(g_) * w * f, (y * (1.0 if y > 0 else .82) * f + ad) * b * .92, zz))
                    for i in range(3):
                        for j in range(nn): ca.append((i * nn + j, i * nn + (j + 1) % nn, (i + 1) * nn + (j + 1) % nn, (i + 1) * nn + j))
                    hc = np.array(e.get("pezuna_color", (.045, .036, .03))); s.duro(raiz[3] + l, v, ca, [hc * (1.5 if i < nn else (.85 if i < 2 * nn else .6)) for i in range(len(v))], .42)
    # ------------------------------------------------------------ cola
    co = e["cola"]; n = 4; p = A((e["torso"][0][0] + .05, e["torso"][0][1] + co.get("sube", .05))); ang = co["alza"]; pts = [p]
    for i in range(n):
        ang_ = ang + co["curva"] * i; pts.append(pts[-1] + V(0, -math.cos(ang_), math.sin(ang_)) * co["largo"] * H / n)
    s.cola = pts
    for i in range(n):
        s.hueso("cola%d" % (i + 1), "cola%d" % i if i else "cadera", pts[i])
    for i in range(n):
        f = lambda j: (co["r"][0] + (co["r"][1] - co["r"][0]) * j / n) * H * (1.0 if j < n else co.get("fin", .55)) * (1 + co.get("esponja", 0) * math.sin(math.pi * min(1, (j + .3) / n)))
        s.cono("cola%d" % (i + 1), pts[i], pts[i + 1], f(i), f(i + 1), k=K * (.8 if i == 0 else .4), pelo=co["pelo"], clase=.5 if co.get("desnuda") else 0, oscuro=1 if co.get("oscura") else 0, claro=(1.0 if co.get("punta_clara") and i == n - 1 else 0))
    if co.get("mechon"):
        s.elip("cola4", pts[-1], (co["mechon"] * H * .55, co["mechon"] * H * .55, co["mechon"] * H * 1.2), k=K * .4, pelo=1.4, oscuro=1)
    _cabeza(s, e)
    if e["cuernos"]: e["cuernos"](s, s.C, s.L)
    if e.get("extra"): e["extra"](s, A, H, K)
    if e["ubre"]:
        u = A((hy + .10, .60)); s.elip("cadera", u, (.105 * H, .13 * H, .085 * H), k=K * .8, pelo=.0, clase=.5)
        for sg in (-1, 1):
            for dy_ in (-.045, .045): s.cono("cadera", u + V(sg * .05 * H, dy_ * H, -.06 * H), u + V(sg * .055 * H, dy_ * H, -.125 * H), .017 * H, .012 * H, k=K * .2, pelo=0, clase=.5)
    # ------------------------------------------------------------ piel, pesos, pelaje
    s.esculpir(e["caras"], (s.C(0, .5, 0), s.L * .75))
    s.k_pelaje = lambda P, N: (e["pelaje"] or _pelaje)(P / H, N, s)
    s.terminar(s.pesar(e["dureza"] * H), s.k_pelaje)
    return s


def _cabeza(s, e):
    H = e["alto"]; L = e["cabeza_l"] * H; O = V(0, e["cabeza"][0] * H, e["cabeza"][1] * H); R = rx(e["cabeza_giro"])
    # el origen de la cabeza (largo 0) queda en la nuca, sobre el final del cuello
    O = O - R @ V(0, .22 * L, .0)
    C = lambda x, y, z: O + R @ (V(x, y, z) * L)
    s.C, s.L, s.R = C, L, R; k = .10 * L
    (cy, cz), cr = e["craneo"]; s.elip("cabeza", C(0, cy, cz), np.array(cr) * L, R, k=k * 1.5, pelo=.75)
    x, y, z, r = e["cachete"]; s.par("elip", "cabeza*", C(x, y, z), (r * L * .75, r * L * 1.1, r * L), giro=R, k=k * 1.3, pelo=.9)
    s.loft("cabeza", [tuple(v * L for v in t) for t in e["hocico"]], k=k * 1.3, origen=O, giro=R, n=2.3, pelo=.28, claro=e.get("hocico_claro", .8))
    x, y, z, r = e["ceja"]; s.par("elip", "cabeza*", C(x, y, z), (r * L * .95, r * L * .9, r * L * .62), giro=R @ ry(.35), k=k * .8, pelo=.5)
    # mandíbula: se esculpe abierta (así hay boca de verdad) y las animaciones la cierran
    (ay, az), (by, bz), ra, rb = e["mandibula"]; G = C(0, ay, az); s.hueso("mandibula", "cabeza", G); ab = e["boca"]
    J = lambda x, y, z: G + rx(e["cabeza_giro"] - ab) @ (V(x, y - ay, z - az) * L)
    s.J = J
    s.cono("mandibula", J(0, ay + .12, az), J(0, by, bz), ra * L, rb * L, k=k * .35, ancho=1.15, pelo=.3, claro=e.get("mandibula_claro", .8))
    # la boca: una cuña vacía desde la comisura hasta la punta
    bo = e["boca_y"]; w = e["hocico"][1][2] * 1.35; fin = e["hocico"][-1][0]
    za = np.interp(bo, [t[0] for t in e["hocico"]], [t[1] - t[4] for t in e["hocico"]]) + .035
    p0 = C(0, bo, za); p1 = (C(0, fin + .05, za) + J(0, fin + .05, bz + rb + .01)) / 2; d = p1 - p0; ld = np.linalg.norm(d); a_ = math.atan2(d[2], d[1])
    ab_ = ab * .5
    M = rx(a_)
    def f(P):
        Q = (P - p0) @ M; m = Q[:, 1] * math.tan(ab_) * .92 + .004 * L
        return np.maximum(np.maximum(np.abs(Q[:, 2]) - np.maximum(m, 0), np.abs(Q[:, 0]) - w * L * 1.6), -Q[:, 1])
    s.prims.append(Prim(f, np.minimum(p0, p1) - V(w * L * 1.6, .05 * L, .2 * L), np.maximum(p0, p1) + V(w * L * 1.6, .1 * L, .2 * L), "cabeza", .02 * L, resta=True, clase=1.0))
    # lengua
    s.hueso("lengua", "mandibula", J(0, bo + .06, bz + rb * .6)); lw = e["mandibula"][3] * 1.0 * L
    pts = [J(0, bo + .02, bz + rb * .75), J(0, bo + (by - bo) * .5, bz + rb * 1.05), J(0, by - .06, bz + rb * 1.08), J(0, by + .015, bz + rb * .95)]
    s.hueso("lengua2", "lengua", pts[1])
    v, ca = [], []; est = [(pts[0], .75), (pts[0] * .5 + pts[1] * .5, .9), (pts[1], 1.0), (pts[1] * .5 + pts[2] * .5, 1.02), (pts[2], .95), (pts[2] * .4 + pts[3] * .6, .75), (pts[3], .35)]
    up = R @ rx(-ab) @ V(0, 0, 1)
    for p, f_ in est:
        for j in range(8):
            g = 2 * math.pi * j / 8; v.append(p + V(math.cos(g) * lw * f_, 0, 0) + up * (math.sin(g) * lw * .26 - (.10 * lw if abs(math.cos(g)) < .1 and math.sin(g) > 0 else 0)))
    for i in range(len(est) - 1):
        for j in range(8): ca.append((i * 8 + j, i * 8 + (j + 1) % 8, (i + 1) * 8 + (j + 1) % 8, (i + 1) * 8 + j))
    ca += [tuple(range(8)), tuple(range(len(v) - 8, len(v)))]
    s.lengua_i = len(s.duros); s.duro("lengua", v, ca, (.45, .10, .10), .35)
    # dientes
    cm = e["colmillos"]
    if cm > 0:
        for sg in (-1, 1):
            yy = e["hocico"][-2][0] - .02; xx = np.interp(yy, [t[0] for t in e["hocico"]], [t[2] for t in e["hocico"]]) * .60; zz = np.interp(yy, [t[0] for t in e["hocico"]], [t[1] - t[4] for t in e["hocico"]]) + .045
            s.tubo("cabeza", [C(sg * xx, yy, zz), C(sg * xx, yy + .012, zz - .07 * cm), C(sg * xx, yy + .0, zz - .135 * cm)], [.024 * L, .018 * L, .003 * L], (.55, .47, .30), .55, 6)
            jx = rb * .55; s.tubo("mandibula", [J(sg * jx, by - .01, bz + rb * .5), J(sg * jx, by + .0, bz + rb * .8 + .05 * cm), J(sg * jx, by - .01, bz + rb * .8 + .11 * cm)], [.02 * L, .016 * L, .003 * L], (.55, .47, .30), .55, 6)
            for i in range(5):
                y_ = bo + .07 + i * (yy - bo - .12) / 5; x_ = np.interp(y_, [t[0] for t in e["hocico"]], [t[2] for t in e["hocico"]]) * .56; z_ = np.interp(y_, [t[0] for t in e["hocico"]], [t[1] - t[4] for t in e["hocico"]]) + .035
                s.tubo("cabeza", [C(sg * x_, y_, z_), C(sg * x_, y_, z_ - .10 * min(cm, .45))], [.02 * L, .005 * L], (.52, .44, .28), .5, 5)
    # ojos con iris, pupila y párpado propio
    x, y, z, r = e["ojo"]; r *= L
    for sg, l in ((-1, "_i"), (1, "_d")):
        c = C(sg * x, y, z); G2 = R @ rz(-sg * e["ojo_giro"]) @ rx(.05); ir = np.array(e["iris"]); ph = e["pupila"]
        s.elip("cabeza", c + (c - C(0, y, z)) * .12, (r * 1.32, r * 1.45, r * 1.30), G2, k=k * .5, pelo=.12, oscuro=e.get("ojo_oscuro", .7))
        s.prims.append(None); s.elip("cabeza", c + G2 @ V(0, r * .62, 0), (r * 1.0, r * .9, r * .86), G2, k=k * .18, resta=True)
        cuenca = s.prims.pop(); s.prims.pop(); s.prims.append(cuenca)
        def pinta(p, ir=ir):
            a = math.hypot(p[0], p[2])
            if p[1] < 0 or a > e.get("iris_r", .80): return (.50, .44, .36) if not e.get("todo_negro") else ir * .5
            pu = a < .40 if ph == "redonda" else (abs(p[2]) < .16 and abs(p[0]) < .55 if ph == "barra" else (p[0] / .17) ** 2 + (p[2] / .68) ** 2 < 1)
            return (.004, .004, .004) if pu else ir * (1.55 - 1.0 * a) * (1.0 if a < .70 else .45)
        s.esfera("ojo" + l, c, r, None, .97, 14 if ph == "redonda" else 22, G2, pinta); s.hueso("ojo" + l, "cabeza", c)
        # párpado de arriba: media cáscara con pelaje que gira para cerrarse
        s.hueso("parpado" + l, "cabeza", c); v, ca = [], []; n1, n2 = 7, 14; rp = r * 1.09; pa = e["parpado"]
        for i in range(n1 + 1):
            f = math.pi * .5 * i / n1
            for j in range(n2 + 1):
                g = math.pi * j / n2  # de lado a lado, por arriba
                p = V(-math.cos(g), math.sin(g) * math.sin(f), math.sin(g) * math.cos(f))  # borde al frente en f=90°
                v.append(c + G2 @ rx(pa) @ (p * rp))
        for i in range(n1):
            for j in range(n2): ca.append((i * (n2 + 1) + j, i * (n2 + 1) + j + 1, (i + 1) * (n2 + 1) + j + 1, (i + 1) * (n2 + 1) + j))
        v = np.array(v); s.capas.append((("parpado" + l,), v, ca, np.tile((e.get("ojo_oscuro", .7), 0, .75), (len(v), 1)), 0.0))
    # trufa
    if e["trufa"]:
        y, z, r = e["trufa"]; tc = np.array(e["trufa_color"])
        def pt(p): return tc * (.25 if (abs(abs(p[0]) - .45) < .26 and -.45 < p[2] < .12 and p[1] > .2) or (abs(p[0]) < .06 and p[2] < 0 and p[1] > .2) else 1.0)
        s.esfera("cabeza", C(0, y, z), (r * 1.12 * L, r * .72 * L, r * .82 * L), None, e.get("trufa_brillo", .8), 12, R @ rx(.18), pt)
    # orejas
    o = e["oreja"]
    if o:
        x, y, z = o["pos"]; b = C(x, y, z); la, an, gr = o["largo"] * L, o["ancho"] * L, o["grueso"] * L; t = o["tipo"]
        s.hueso("oreja_d", "cabeza", b); s.hueso("oreja_i", "cabeza", esp(b)); ab = o.get("abre", .35); ad = o.get("adelante", 0.0)
        if t == "caida":  # nace arriba, dobla y cuelga junto al cachete
            q0 = b + V(.055 * L, 0, .015 * L)
            s.par("elip", "oreja", b + V(.02 * L, 0, 0), (gr * 2.4, an * .62, gr * 1.5), giro=R, k=k * .8, pelo=.5, oscuro=.8)
            s.par("elip", "oreja", q0 + V(.045 * L, .02 * L, -la * .46), (gr, an, la * .58), giro=ry(-.16) @ rx(.16), k=k * .45, pelo=.55, oscuro=1)
        elif t == "hoja":  # hoja de costado (vaca, ciervo, cabra)
            G3 = R @ ry(ab) @ rx(-ad)
            s.par("cono", "oreja", b - G3 @ V(0, 0, .1 * la), b + G3 @ V(0, 0, la * .35), an * .45, an * .6, k=k * .5, pelo=.6, oscuro=.4)
            s.par("elip", "oreja", b + G3 @ V(0, 0, la * .55), (an * .55, an, la * .5), giro=G3, k=k * .4, pelo=.6, oscuro=.4)
            s.par("elip", "oreja*", b + G3 @ V(-an * .0, an * .85, la * .56), (an * .42, an * .72, la * .40), giro=G3, k=k * .2, resta=True, clase=.5)
        else:
            G3 = R @ ry(ab) @ rx(-ad); pu = 1.0
            s.par("cono", "oreja", b - G3 @ V(0, 0, .12 * la), b + G3 @ V(0, 0, la * .55), an * .92, an * .62, k=k * .6, pelo=.45, oscuro=.8)
            if t == "media":  # la punta se dobla hacia delante
                q = b + G3 @ V(0, 0, la * .52); s.par("elip", "oreja", q + G3 @ V(0, an * .55, -la * .02), (an * .60, an * .62, gr * 1.1), giro=G3 @ rx(-.55), k=k * .4, pelo=.45, oscuro=1)
            else: s.par("cono", "oreja", b + G3 @ V(0, 0, la * .5), b + G3 @ V(0, 0, la * .97), an * .62, an * (.12 if t == "punta" else .42), k=k * .4, pelo=.45, oscuro=.8)
            # hueco de la oreja, mirando adelante
            fr = G3 @ V(0, 1, 0)
            s.par("cono", "oreja*", b + G3 @ V(0, an * .75, .10 * la), b + G3 @ V(0, an * .55, la * .80), an * .70, an * (.10 if t == "punta" else .3), k=k * .3, resta=True, clase=.5)


def _pelaje(P, N, s):
    """Lomo oscuro, panza y calcetines claros (en alzadas)."""
    z, y = P[:, 2], P[:, 1]
    lomo = suave(.84, .98, z) * suave(.62, .45, y) + suave(.35, .8, N[:, 2]) * suave(.75, .85, z) * suave(.62, .45, y) * .5
    lomo = lomo * s.e.get("lomo", 1.0)
    if s.e.get("calcetin"): lomo = np.maximum(lomo, suave(.46, .26, z))
    panza = suave(-.35, -.8, N[:, 2]) * suave(.3, .45, z) + s.e.get("calcetin_claro", 1.0) * suave(.16, .08, z) + s.e.get("pecho_claro", 1.0) * suave(.35, .52, y) * suave(.98, .80, z) * suave(.45, .6, z)
    return np.clip(lomo, 0, 1), np.clip(panza, 0, 1), s.e["pelo"] * np.ones(len(z))
