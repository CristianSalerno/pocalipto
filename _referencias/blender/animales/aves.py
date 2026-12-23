"""AVES por código: gallina, cuervo y loro. Medidas en "alzadas" (1 = alto del lomo). Dos juegos de alas: la plegada (plumas pegadas al costado)
y la abierta; las animaciones encogen a cero la que no toca."""
import math, bpy
import numpy as np
from mathutils import Matrix
from nucleo import *
from animar import Animador, Pose, sen, cos, PI, m01, pulso


def _mez(a, b, t): return np.array(a) * (1 - t) + np.array(b) * t


def pluma(s, hueso, p, d, arr, la, an, col, punta, brillo=.35, lomo=.12):
    """Una pluma: hoja fina con nervio. p base, d dirección, arr hacia dónde mira su cara de arriba."""
    d = d / np.linalg.norm(d); l = np.cross(d, arr); l /= np.linalg.norm(l); u = np.cross(l, d); v, c, co = [], [], []
    est = ((0, .35, 0), (.25, .85, .5), (.6, 1.0, .8), (.86, .72, 1.0), (1.0, .10, 1.0))
    for t, w, q in est:
        m = p + d * la * t - u * la * .10 * t * t
        k = _mez(col, punta, m01(.45, 1.0, t))
        v += [m - l * an * w, m + u * an * lomo, m + l * an * w]; co += [k * .82, k * 1.12, k * .82]
    for i in range(len(est) - 1):
        for j in range(2): c.append((i * 3 + j, i * 3 + j + 1, i * 3 + j + 4, i * 3 + j + 3))
    s.duro(hueso, v, c, co, brillo)


def hacer(nombre, e):
    H = e["alto"]; s = Escultura(nombre, e.get("voxel", H * .010)); s.e = e; K = .10 * H; A = lambda q, x=0.0: V(x * H, q[0] * H, q[1] * H)
    s.hueso("raiz", None, V(0, 0, 0)); s.hueso("cadera", "raiz", A((-.05, .72)))
    s.loft("cadera", [tuple(v * H for v in t) for t in e["torso"]], k=K, n=2.0, pelo=1.0)
    c0, c1, r0, r1 = e["cuello"]; m = (A(c0) + A(c1)) / 2
    s.hueso("cuello", "cadera", A(c0)); s.hueso("cuello2", "cuello", m); s.hueso("cabeza", "cuello2", A(c1))
    s.cono("cuello", A(c0), m, r0 * H, (r0 + r1) / 2 * H, k=K * 1.8, pelo=1.2, claro=e.get("gola", 0)); s.cono("cuello2", m, A(c1), (r0 + r1) / 2 * H, r1 * H, k=K, pelo=1.2, claro=e.get("gola", 0))
    L = e["cabeza_l"] * H; O = A(c1); C = lambda x, y, z: O + V(x, y, z) * L; s.C, s.L, s.R = C, L, np.eye(3)
    s.elip("cabeza", C(0, .12, .10), (.36 * L, .46 * L, .38 * L), k=K * .7, pelo=.5, oscuro=e.get("frente", 0) * .0)
    if e.get("frente"): s.elip("cabeza", C(0, .34, .26), (.22 * L, .22 * L, .18 * L), k=K * .3, pelo=.4, oscuro=1)
    if e.get("cara"): s.par("elip", "cabeza*", C(.24, .30, .0), (.13 * L, .20 * L, .18 * L), k=K * .3, pelo=0, clase=e["cara"], claro=1)
    # pico: arriba fijo, abajo con hueso
    pl, ph, cur = e["pico"]; pc = np.array(e["pico_color"])
    s.tubo("cabeza", [C(0, .44, .12), C(0, .50 + pl * .45, .12 + ph * .10), C(0, .50 + pl * .85, .10 - cur * .35), C(0, .50 + pl * (1 - cur * .15), .06 - cur * .95)], [ph * .62 * L, ph * .52 * L, ph * .30 * L, ph * .04 * L], [pc * 1.1, pc, pc * .9, pc * .7], .6, 10, .72)
    s.hueso("mandibula", "cabeza", C(0, .40, -.02))
    s.tubo("mandibula", [C(0, .42, -.02), C(0, .50 + pl * .38, -.02 - ph * .04), C(0, .50 + pl * (.74 - cur * .25), .01 - ph * .02)], [ph * .44 * L, ph * .34 * L, ph * .05 * L], [pc * .9, pc * .8, pc * .7], .5, 9, .55)
    if e.get("cresta"):
        ro = (.50, .035, .03)
        for i, (y, z, r) in enumerate(((.42, .44, .10), (.26, .56, .13), (.08, .60, .14), (-.10, .54, .12), (-.24, .42, .09))):
            s.esfera("cabeza", C(0, y, z), (.05 * L, r * 1.0 * L, r * 1.6 * L), ro, .35, 6)
        s.par("esfera", "mandibula*", C(.09, .40, -.30), (.055 * L, .10 * L, .20 * L), ro, .35, 6)
    x, y, z, r = e["ojo"]; r *= L; ir = np.array(e["iris"]); e.setdefault("ojo_giro", 1.25); e.setdefault("parpado", .15)
    for sg, l in ((-1, "_i"), (1, "_d")):
        c = C(sg * x, y, z); G = rz(-sg * e["ojo_giro"]) @ rx(.05)
        s.hueso("ojo" + l, "cabeza", c); s.esfera("ojo" + l, c, r, None, .97, 10, G, lambda p: ((.004, .004, .004) if math.hypot(p[0], p[2]) < .48 else ir) if p[1] > 0 and math.hypot(p[0], p[2]) < .82 else np.array(e.get("aro", (.06, .05, .045))))
        s.hueso("parpado" + l, "cabeza", c); v, ca = [], []; n1, n2 = 5, 10
        for i in range(n1 + 1):
            for j in range(n2 + 1):
                f = PI * .5 * i / n1; g = PI * j / n2; v.append(c + G @ rx(e["parpado"]) @ (V(-cos(g), sen(g) * sen(f), sen(g) * cos(f)) * r * 1.10))
        for i in range(n1):
            for j in range(n2): ca.append((i * (n2 + 1) + j, i * (n2 + 1) + j + 1, (i + 1) * (n2 + 1) + j + 1, (i + 1) * (n2 + 1) + j))
        s.capas.append((("parpado" + l,), np.array(v), ca, np.tile((.3, 0, .8), (len(v), 1)), 0.0))
    # patas
    pa = e["patas"]; w = pa["x"]; q = [A((pa["y"][i], pa["z"][i]), w) for i in range(4)]; cp = np.array(pa["color"]); a = pa["r"] * H
    for l, sg in (("_i", -1), ("_d", 1)):
        g = lambda p: V(p[0] * sg, p[1], p[2])
        s.hueso("muslo" + l, "cadera", g(q[0])); s.hueso("pierna" + l, "muslo" + l, g(q[1])); s.hueso("pie" + l, "pierna" + l, g(q[2])); s.hueso("garra" + l, "pie" + l, g(q[3]))
        s.cono("muslo" + l, g(q[0]), g(q[1]), pa["muslo"] * H, pa["muslo"] * .62 * H, k=K * .8, pelo=1.0); s.cono("pierna" + l, g(q[1]), g(q[2]), pa["muslo"] * .60 * H, a * 1.5, k=K * .3, pelo=.8)
        s.tubo("pie" + l, [g(q[2]) + V(0, 0, a), (g(q[2]) + g(q[3])) / 2, g(q[3])], [a * 1.15, a * .9, a * 1.1], [cp * .8, cp, cp], .35, 7)
        de = pa["dedo"] * H
        for ang, f in ((0, 1.0), (.55, .85), (-.55, .85), (PI, .6)):
            d = V(sen(ang), cos(ang), 0); b = g(q[3]) * V(1, 1, 0) + V(0, 0, a * .7)
            s.tubo("garra" + l, [b + V(0, 0, a * .3), b + d * de * .5 * f + V(0, 0, a * .3), b + d * de * .85 * f - V(0, 0, a * .1), b + d * de * 1.12 * f - V(0, 0, a * .6)], [a * .95, a * .75, a * .6, a * .06], [cp, cp, cp * .7, cp * .2], .35, 6)
    # cola
    co = e["cola"]; p = A(co["pos"]); s.hueso("cola1", "cadera", p); n = co["n"]
    for i in range(n):
        f = (i / (n - 1) - .5) * 2 if n > 1 else 0; d = V(f * co["abre"], -cos(co["alza"]), sen(co["alza"]) + co.get("arco", 0) * (1 - f * f))
        up = V(f * .8 if co.get("vertical") else f * .15, sen(co["alza"]), cos(co["alza"]))
        if co.get("vertical"): d = V(f * .10, -cos(co["alza"] + (i % 5) * .14 - .1), sen(co["alza"] + (i % 5) * .14 - .1)); up = V(1 if f >= 0 else -1, 0, .3)
        k = np.array(co["colores"][i % len(co["colores"])]); pluma(s, "cola1", p + V(f * co["ancho"] * H, .05 * H, -abs(f) * .01 * H + i % 2 * .008 * H), d, up, co["largo"] * H * (1 - abs(f) * co.get("merma", .25)), co["pl_ancho"] * H, k, k * co.get("punta", .5))
    # alas
    al = e["ala"]; ho = A(al["hombro"], al["x"]); en = al["enverg"] * H; cc = [np.array(k) for k in al["colores"]]
    for l, sg in (("_i", -1), ("_d", 1)):
        g = lambda p: V(p[0] * sg, p[1], p[2]); o = g(ho)
        # plegada
        s.hueso("plegada" + l, "cadera", o)
        s.elip("cadera", o + V(0, -.20 * H, -.05 * H), (.07 * H, .26 * H, .16 * H), rx(.22), k=K * .7, pelo=.6)
        for fila, (n, ini, larg, anc, z0) in enumerate(((7, -.16, al["pliegue"], .055, -.15), (6, -.02, al["pliegue"] * .72, .052, -.10), (5, .08, al["pliegue"] * .48, .050, -.035))):
            for i in range(n):
                t = i / (n - 1); p = o + V(sg * (.045 + .018 * fila - .02 * abs(t - .5)) * H, (ini - .03 * t) * H, (z0 + .20 * t) * H)
                k = cc[0] if fila == 0 else cc[1] if fila == 1 else cc[2]; pluma(s, "plegada" + l, p, V(-sg * .13, -1, -.24 + .10 * t), V(sg, 0, .35), larg * H * (1 - .18 * t), anc * H, k, k * .55)
        # abierta: brazo, antebrazo y mano a lo ancho
        x1, x2, x3 = en * .28, en * .62, en * .82
        s.hueso("ala" + l, "cadera", o); s.hueso("ala2" + l, "ala" + l, o + V(sg * x1, -.03 * H, 0)); s.hueso("ala3" + l, "ala2" + l, o + V(sg * x2, .05 * H, 0))
        W = lambda x: o + V(sg * x, np.interp(x, (0, x1, x2, x3), (0, -.03 * H, .05 * H, -.02 * H)), 0)
        hu = lambda x: ("ala" if x < x1 else "ala2" if x < x2 else "ala3") + l
        for a_, b_ in ((0, x1), (x1, x2), (x2, x3)): s.tubo(hu((a_ + b_) / 2), [W(a_ * 1.001), (W(a_) + W(b_)) / 2, W(b_)], [.045 * H, .042 * H, .034 * H] if a_ < x2 else [.034 * H, .026 * H, .008 * H], cc[2], .3, 8, 1.3)
        cu = al["cuerda"] * H
        for i in range(14):  # remeras
            t = (i + .5) / 14; x = t * x3; ab = max(0, (t - .62) / .38); d = V(sg * (ab * 1.55 + .08), -1 + ab * .35, 0); la = cu * (1.0 + .55 * ab)
            pluma(s, hu(x), W(x) + V(0, 0, .004 * H * (i % 2)), d, V(0, 0, 1), la, .062 * H * al.get("gordo", 1), cc[0], cc[3] if len(cc) > 3 else cc[0] * .5)
        for i in range(12):  # cobertoras
            t = (i + .5) / 12; x = t * x3 * .97; ab = max(0, (t - .62) / .38); pluma(s, hu(x), W(x) + V(0, .015 * H, .018 * H), V(sg * ab * 1.2, -1, 0), V(0, 0, 1), cu * .52, .062 * H * al.get("gordo", 1), cc[1], cc[1] * .7)
            if i < 10: pluma(s, hu(x), W(x) + V(0, .035 * H, .030 * H), V(sg * ab, -1, 0), V(0, 0, 1), cu * .26, .058 * H * al.get("gordo", 1), cc[2], cc[2] * .75)
    s.esculpir(e["caras"], (C(0, .2, 0), L * 1.0))
    def pelaje(P, N):
        z = P[:, 2] / H; return np.clip(suave(.2, .9, N[:, 2]) * e.get("lomo", .5) * suave(.9, .7, P[:, 1] / H + .0), 0, 1), np.clip(suave(-.3, -.8, N[:, 2]) * e.get("panza", .6), 0, 1), e["pelo"] * np.ones(len(z))
    s.terminar(s.pesar(.05 * H), pelaje); return s


# ------------------------------------------------------------------ animaciones
class AnimAve(Animador):
    def __init__(a, s): s.e.setdefault("boca", 0); Animador.__init__(a, s); a.boca = 0
    def resolver(a, p):
        p.g("mandibula", -.55 * getattr(p, "abre", 0))
        if p.ojos:
            for l, sg in (("_i", -1), ("_d", 1)): p.rot["parpado" + l] = a.parpado(sg, p.ojos)
        return p
    def grabar(a, nombre, dur, f, vuela=0):
        ac = Animador.grabar(a, nombre, dur, f)
        for b in a.s.arm.pose.bones:
            ab = b.name.startswith("ala"); pl = b.name.startswith("plegada")
            if ab or pl:
                v = .01 if (ab and not vuela) or (pl and vuela) else 1.0
                b.scale = (v, v, v) if b.name[:4] in ("ala_", "pleg") else (1, 1, 1)
                for fr in (1, 1 + dur * a.fps): b.keyframe_insert("scale", frame=fr)
        return ac


def animar(s):
    a = AnimAve(s); e = s.e; H = a.H; q = e["patas"]; lar = q["z"][0] - q["z"][3]; largo_paso = 2 * lar * .52
    def pata(p, l, fase, amp=.52, alto=1.0):
        t = fase % 1.0
        if t < .5: k = amp * (1 - 4 * t); f = 0
        else: u = (t - .5) * 2; k = amp * (-1 + 2 * m01(0, 1, u)); f = sen(PI * u) * alto
        p.g("muslo" + l, k + f * .5); p.g("pierna" + l, -f * 1.1); p.g("pie" + l, f * .8); p.g("garra" + l, -k - f * .9)
    def quieto(t):
        p = Pose(); r = sen(2 * PI * t); p.m("cadera", z=.006 * r); g = m01(.2, .24, t) - m01(.5, .54, t); h = m01(.62, .66, t) - m01(.9, .94, t)
        p.g("cabeza", .10 * (g - h) * .6, 0, .7 * g - .6 * h); p.g("cuello", .05 * r); p.ojos = max(pulso(.10, .115, .125, .14, t), pulso(.57, .585, .595, .61, t)); p.g("cola1", .04 * r); return p
    a.grabar("quieto", 3.2, quieto)
    def andar(amp, bob):
        def f(t):
            p = Pose(); pata(p, "_i", t, amp); pata(p, "_d", t + .5, amp); b = (2 * t) % 1.0; av = (m01(0, .3, b) * (1 - m01(.3, 1, b))) * bob
            p.m("cadera", z=.02 * sen(4 * PI * t)); p.g("cadera", 0, .05 * sen(2 * PI * t), 0); p.g("cuello", -.45 * av); p.g("cuello2", .1 * av); p.g("cabeza", .35 * av); return p
        return f
    a.grabar("andar", .9, andar(.42, 1.0)); a.grabar("correr", .42, lambda t: andar(.70, .35)(t).g("cadera", -.22).g("cuello", .2))
    def comer(t):
        p = Pose(); b = pulso(.05, .16, .75, .9, t); pi = sum(pulso(c, c + .035, c + .05, c + .1, t) for c in (.2, .32, .44, .62)); p.g("cadera", -.75 * b - .10 * pi); p.g("cuello", -.65 * b - .25 * pi); p.g("cuello2", -.35 * b); p.g("cabeza", .25 * b); p.g("cola1", .2 * b)
        for l in ("_i", "_d"): p.g("muslo" + l, .75 * b + .1 * pi)
        p.abre = .8 * pi; return p
    a.grabar("comer", 2.6, comer)
    def atacar(t):
        p = Pose(); b = pulso(0, .3, .32, .4, t); g = pulso(.34, .46, .55, .85, t); p.g("cadera", .3 * b - .4 * g); p.g("cuello", .5 * b - .9 * g); p.g("cabeza", -.3 * b + .5 * g); p.abre = b
        for l in ("_i", "_d"): p.g("muslo" + l, -.3 * b + .4 * g)
        return p
    a.grabar("atacar", .7, atacar); a.grabar("golpe", .35, lambda t: Pose().g("cadera", .25 * sen(PI * t), .3 * sen(PI * t)).g("cuello", .4 * sen(PI * t)))
    def hablar(t):
        p = Pose(); k = sum(pulso(c, c + .04, c + .09, c + .15, t) for c in (.08, .28, .42, .66)); p.g("cuello", .25 * k); p.g("cabeza", .15 * k, .12 * sen(4 * PI * t), .1 * sen(2 * PI * t)); p.g("cola1", -.1 * k); p.abre = k; return p
    a.grabar("ladrar", 1.4, hablar)
    baja = q["z"][1] - .02
    def dormir(t):
        p = Pose(); p.m("cadera", z=-baja * .75 + .008 * sen(2 * PI * t)); p.g("cuello", .35); p.g("cabeza", -.5, 0, 0); p.ojos = 1.0
        for l in ("_i", "_d"): p.g("muslo" + l, .9); p.g("pierna" + l, -1.9); p.g("pie" + l, 1.0)
        return p
    a.grabar("dormir", 3.6, dormir)
    def morir(t):
        p = Pose(); k = m01(0, .6, t); re = pulso(.55, .65, .68, .85, t); p.g("cadera", 0, 1.45 * k, .3 * k); p.m("cadera", z=-(.72 - e["torso_r"]) * k + .06 * sen(PI * min(1, t / .5))); p.g("cuello", -.3 * k, 0, .5 * k); p.g("cabeza", .3 * k); p.ojos = m01(.5, .8, t); p.abre = .5 * k
        for l, u in (("_i", 1), ("_d", .7)): p.g("muslo" + l, .5 * k * u + .2 * re); p.g("pierna" + l, -.7 * k * u); p.g("garra" + l, -.6 * k)
        return p
    a.grabar("morir", 1.0, morir)
    def volar(amp, inc):
        def f(t):
            p = Pose(); w = 2 * PI * t; p.g("cadera", -inc); p.m("cadera", z=.05 * -sen(w + .4)); p.g("cuello", -.25 + inc * .3); p.g("cabeza", inc * .5 + .15)
            for l, sg in (("_i", -1), ("_d", 1)):
                u = amp * sen(w); v = amp * .75 * sen(w - .9); x = amp * .5 * sen(w - 1.5); sube = max(0, cos(w)); p.g("ala" + l, .10 * cos(w), -sg * (u + .12), -sg * .10 * sube); p.g("ala2" + l, 0, -sg * v * .55, -sg * .25 * sube); p.g("ala3" + l, 0, -sg * x * .6, -sg * .45 * sube)
                p.g("muslo" + l, -.9); p.g("pierna" + l, -.5); p.g("pie" + l, .1); p.g("garra" + l, -.8)
            return p
        return f
    a.grabar("volar", e.get("aleteo", .42), volar(.95, .05), 1); a.grabar("planear", 2.0, volar(.07, .0), 1); a.grabar("aletear", .30, volar(1.05, -.45), 1)
    s.medidas = dict(alto=H, avance=dict(andar=4 * lar * sen(.42), correr=4 * lar * sen(.70) * 1.25), boca=0, parpado=e["parpado"], ojo_giro=e["ojo_giro"], cabeza_giro=0, largo=1.4 * H, ancho=.5 * H, hocico=(s.C(0, 1, 0)).tolist(), lomo=.95 * H, ave=True)
    def pose(ac, t):
        def f():
            s.arm.animation_data.action = bpy.data.actions[ac]
            if len(bpy.data.actions[ac].slots): s.arm.animation_data.action_slot = bpy.data.actions[ac].slots[0]
            bpy.context.scene.frame_set(int(1 + t * (bpy.data.actions[ac].frame_range[1] - 1)))
        return f
    s.ver_poses = lambda s: [(pose(n, t), None) for n, t in (("quieto", .35), ("andar", .1), ("andar", .7), ("comer", .33), ("ladrar", .13), ("dormir", 0), ("morir", 1), ("volar", .25), ("volar", .75), ("planear", 0))]


NG = (.012, .012, .016)
AVES = {
    "gallina": dict(alto=.40, caras=6000, torso_r=.27, colores=((.10, .028, .010), (.30, .095, .025), (.52, .27, .08)), pelo=.45, gola=.8, panza=.3,
        torso=[(-.58, .92, .03, .03, .03), (-.46, .88, .12, .12, .14), (-.22, .76, .235, .20, .27), (.06, .70, .26, .22, .28), (.28, .74, .20, .19, .23), (.42, .80, .04, .04, .04)], cuello=((.26, .84), (.40, 1.28), .165, .095), cabeza_l=.30,
        pico=(.42, .25, .10), pico_color=(.42, .26, .09), cresta=True, cara=.5, ojo=(.31, .24, .14, .10), iris=(.50, .16, .02), aro=(.4, .08, .05),
        patas=dict(x=.12, y=(.02, .10, -.03, .02), z=(.58, .38, .27, .035), r=.024, dedo=.17, muslo=.12, color=(.45, .30, .10)),
        cola=dict(pos=(-.44, .92), n=12, abre=.2, ancho=.05, alza=.85, largo=.44, pl_ancho=.075, vertical=True, colores=((.05, .02, .012), (.12, .035, .012), (.03, .018, .014))),
        ala=dict(hombro=(.20, .84), x=.17, enverg=.85, cuerda=.34, pliegue=.42, colores=((.11, .032, .012), (.24, .07, .02), (.32, .10, .028), (.03, .015, .01)), gordo=1.2), aleteo=.24),
    "cuervo": dict(alto=.26, caras=5000, torso_r=.20, colores=((.008, .008, .012), (.014, .014, .019), (.022, .022, .030)), pelo=.35, panza=.2,
        torso=[(-.80, .66, .03, .03, .03), (-.62, .70, .11, .09, .10), (-.28, .78, .20, .16, .19), (.08, .84, .225, .18, .22), (.30, .92, .17, .15, .18), (.42, .98, .04, .04, .04)], cuello=((.26, .98), (.42, 1.16), .15, .13), cabeza_l=.40,
        pico=(.80, .28, .10), pico_color=(.02, .02, .022), ojo=(.30, .28, .16, .085), iris=(.05, .025, .012),
        patas=dict(x=.11, y=(-.06, .06, -.08, .0), z=(.62, .42, .30, .035), r=.024, dedo=.20, muslo=.095, color=(.02, .02, .02)),
        cola=dict(pos=(-.62, .70), n=9, abre=.28, ancho=.05, alza=-.25, largo=.62, pl_ancho=.062, colores=(NG,), punta=.7),
        ala=dict(hombro=(.20, .92), x=.16, enverg=1.75, cuerda=.62, pliegue=.88, colores=(NG, (.016, .016, .022), (.02, .02, .028), (.007, .007, .010)), gordo=1.5), aleteo=.40),
    "loro": dict(alto=.17, caras=5000, torso_r=.20, colores=((.42, .02, .015), (.045, .22, .035), (.50, .38, .05)), pelo=.35, lomo=0, panza=.35, frente=1.0,
        torso=[(-.62, .56, .03, .03, .03), (-.48, .62, .12, .10, .11), (-.22, .76, .20, .16, .19), (.02, .90, .23, .18, .22), (.16, 1.04, .19, .16, .19), (.24, 1.14, .04, .04, .04)], cuello=((.10, 1.10), (.17, 1.34), .18, .165), cabeza_l=.50,
        pico=(.36, .42, .42), pico_color=(.10, .085, .075), cara=.5, ojo=(.325, .24, .16, .085), iris=(.60, .30, .03), aro=(.55, .50, .44),
        patas=dict(x=.10, y=(-.05, .06, -.04, .02), z=(.56, .36, .20, .04), r=.030, dedo=.16, muslo=.10, color=(.16, .14, .13)),
        cola=dict(pos=(-.50, .62), n=9, abre=.12, ancho=.035, alza=-.72, largo=1.05, pl_ancho=.052, merma=.45, colores=((.03, .14, .03), (.42, .02, .015), (.02, .05, .22)), punta=.8),
        ala=dict(hombro=(.10, 1.04), x=.17, enverg=1.35, cuerda=.55, pliegue=.80, colores=((.02, .05, .24), (.05, .22, .035), (.07, .27, .04), (.012, .02, .10)), gordo=1.4), aleteo=.22),
}
for n in AVES: AVES[n].update(hacer=hacer, animar=animar)
