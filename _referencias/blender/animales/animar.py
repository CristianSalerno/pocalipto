"""ANIMACIONES de los animales, por código: cada una es una función tiempo → pose. Las patas usan cinemática inversa
(la zarpa se queda pegada al suelo mientras apoya). Todos los huesos tienen los ejes del mundo: girar en X = cabecear.
Las medidas van en alzadas. `AVANCE` = alzadas que recorre cada ciclo: Godot ajusta el ritmo y no patina."""
import bpy, math
import numpy as np
from mathutils import Matrix
from nucleo import *

def e_cierre(e): return e.get("cierre", 1.24)
PATAS = ("del_i", "del_d", "tras_i", "tras_d")
CAD = {"del": ("brazo", "antebrazo", "mano", "garra_mano"), "tras": ("muslo", "pierna", "pie", "garra")}
sen, cos, PI = math.sin, math.cos, math.pi
def m01(a, b, x): x = min(1, max(0, (x - a) / (b - a))); return x * x * (3 - 2 * x)
def pulso(a, b, c, d, x): return m01(a, b, x) * (1 - m01(c, d, x))


class Pose:
    """rot: hueso -> matriz local; mov: hueso -> desplazamiento (alzadas); pie: pata -> (dy, dz, ángulo del metatarso, cabeceo de la zarpa, dx)"""
    def __init__(p): p.rot, p.mov, p.pie, p.hombro, p.ojos = {}, {}, {}, {}, 0.0
    def g(p, h, x=0.0, y=0.0, z=0.0): p.rot[h] = p.rot.get(h, np.eye(3)) @ rz(z) @ ry(y) @ rx(x); return p
    def m(p, h, x=0.0, y=0.0, z=0.0): p.mov[h] = p.mov.get(h, np.zeros(3)) + V(x, y, z); return p


def arco(a, b):
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b); v = np.cross(a, b); c = a @ b
    if c < -.9999: return np.eye(3)
    K = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]]); return np.eye(3) + K + K @ K / (1 + c)


class Animador:
    def __init__(a, s):
        a.s, a.H, a.e = s, s.e["alto"], s.e
        a.padre = {n: p for n, p, _ in s.huesos}; a.rep = {n: q for n, _, q in s.huesos}; a.orden = [n for n, _, _ in s.huesos]
        a.boca = s.e["boca"] * e_cierre(s.e)
        a.fps = 30

    def mundo(a, p, solo=None):
        """Matrices globales de cada hueso para una pose (sin patas si solo)."""
        G = {}
        for n in a.orden:
            R = p.rot.get(n, np.eye(3)); m = p.mov.get(n, np.zeros(3)) * a.H; pa = a.padre[n]
            if pa is None: G[n] = (R, a.rep[n] + m)
            else:
                Rp, Op = G[pa]; G[n] = (Rp @ R, Op + Rp @ (a.rep[n] - a.rep[pa] + m))
        return G

    def resolver(a, p):
        """Cierra la boca y los ojos y resuelve las patas."""
        p.g("mandibula", a.boca * (1 - p.__dict__.get("abre", 0)) - max(0, p.__dict__.get("abre", 0) - 1) * .3)
        if p.ojos:
            for l, sg in (("_i", -1), ("_d", 1)): p.rot["parpado" + l] = a.parpado(sg, p.ojos)
        G = a.mundo(p)
        for pata, (dy, dz, al, cab, dx) in p.pie.items():
            t, l = pata.split("_"); h = [n + "_" + l for n in CAD[t]]; sg = 1 if l == "d" else -1; q = [a.rep[n] for n in h]
            mv = p.hombro.get(pata, 0.0)
            if mv: p.mov[h[0]] = V(0, 0, mv)
            Rp, Op = G[a.padre[h[0]]]; O = Op + Rp @ (q[0] - a.rep[a.padre[h[0]]] + V(0, 0, mv) * a.H)
            T = q[3] + V(dx * sg, dy, dz) * a.H; Rf = rx(al); tob = T - Rf @ (q[3] - q[2]); d = Rp.T @ (tob - O)
            A, B = q[1] - q[0], q[2] - q[1]; la, lb = math.hypot(A[1], A[2]), math.hypot(B[1], B[2]); base = math.atan2(B[2], B[1]) - math.atan2(A[2], A[1])
            base = (base + PI) % (2 * PI) - PI; D = min(np.linalg.norm(d), (la + lb) * .998); D = max(D, abs(la - lb) * 1.05 + 1e-4)
            c = max(-1, min(1, (D * D - A @ A - B @ B - 2 * A[0] * B[0]) / (2 * la * lb))); th = math.copysign(math.acos(c), base); k = th - base
            v = A + rx(k) @ B; pit = math.atan2(d[2], d[1]) - math.atan2(v[2], v[1]); R0 = rx(pit); R0 = arco(R0 @ v, d) @ R0
            p.rot[h[0]] = R0; p.rot[h[1]] = rx(k); g = Rp @ R0 @ rx(k); p.rot[h[2]] = g.T @ Rf; p.rot[h[3]] = Rf.T @ rx(cab)
        return p

    def parpado(a, sg, f):
        eje = a.s.R @ rz(-sg * a.e["ojo_giro"]) @ rx(.05); return eje @ rx(-(a.e["parpado"] + .55) * f) @ eje.T

    def grabar(a, nombre, dur, f, n=None):
        """f(t 0..1) -> Pose"""
        ob = a.s.arm; ob.animation_data_create(); ac = bpy.data.actions.new(nombre); ac.use_fake_user = True; ob.animation_data.action = ac
        n = n or max(8, round(dur * 14)); ant = {}
        for i in range(n + 1):
            t = i / n; p = a.resolver(f(t)); fr = 1 + t * dur * a.fps
            for b in ob.pose.bones:
                q = Matrix(p.rot.get(b.name, np.eye(3)).tolist()).to_quaternion()
                if b.name in ant and ant[b.name].dot(q) < 0: q.negate()
                ant[b.name] = q; b.rotation_quaternion = q; b.keyframe_insert("rotation_quaternion", frame=fr)
                if b.name in ("cadera", "raiz") or b.name.startswith("brazo"): b.location = p.mov.get(b.name, np.zeros(3)) * a.H; b.keyframe_insert("location", frame=fr)
        for capa in ac.layers:
            for tira in capa.strips:
                for bolsa in tira.channelbags:
                    for cu in bolsa.fcurves:
                        for k in cu.keyframe_points: k.interpolation = "LINEAR"
        return ac


def todas(s):
    a = Animador(s); e = s.e; H = a.H; an = e.get("anim", {}); tam = an.get("tam", 1.0)  # tam: animales grandes, más lentos
    garra = e["pie"] == "garra"; cola = an.get("cola", 1.0); hoc = lambda G: G["cabeza"][1] + G["cabeza"][0] @ (s.C(0, e["hocico"][-1][0], -.05) - a.rep["cabeza"])
    pec = lambda: float(np.interp(e["del_y"][0][0], [t[0] for t in e["torso"]], [t[1] - t[4] for t in e["torso"]]))  # alto de la panza en el pecho
    anc = max(t[2] for t in e["torso"]); hz = e["tras_y"][0][1]; hy = e["tras_y"][0][0]; dyy, dzz = e["del_y"][0]; largo = dyy - hy
    dorso = max(t[1] + t[3] for t in e["torso"]); esp_z = a.rep["cadera"][2] / H
    zar = e["del_y"][3][1]

    def en_pie(p, sin=()):
        for q in PATAS:
            if q not in sin: p.pie.setdefault(q, (0, 0, 0, 0, 0))
        return p

    # ---------------- quieto
    def quieto(t):
        p = Pose(); r = sen(2 * PI * t * 2); w = sen(2 * PI * t)
        p.m("cadera", x=.006 * w, z=-.008 + .004 * r).g("lomo", x=.008 * r).g("pecho", x=.010 * r).g("cuello", x=-.03 + .02 * w).g("cuello2", x=.012 * r).g("cabeza", x=.02 * r, z=.05 * w)
        for i in range(1, 5): p.g("cola%d" % i, z=.05 * sen(2 * PI * t + i * .6) * cola)
        return en_pie(p)

    # ---------------- marchas
    def marcha(fases, apoyo, paso, alza, cuerpo):
        def f(t):
            p = Pose(); cuerpo(p, t)
            for q, fa in fases.items():
                u = (t + fa) % 1.0; tr = q.startswith("tras"); s_ = paso * (1.0 if tr else .96)
                if u < apoyo:
                    v = u / apoyo; y = s_ * (.5 - v); z = 0.0; al = (.16 - .52 * v) if tr else (.10 - .42 * v); cab = -.55 * m01(.78, 1, v); al -= .25 * m01(.8, 1, v); z = .03 * m01(.85, 1, v)
                else:
                    v = (u - apoyo) / (1 - apoyo); w = m01(0, 1, v); y = s_ * (-.5 + w); h = sen(PI * v ** .8); z = alza * h + .03 * (1 - m01(0, .3, v))
                    al = (-.61 + .77 * w - .75 * h) if tr else (-.57 + .67 * w - 1.15 * h); cab = -.55 * (1 - m01(.0, .35, v)) - .5 * h * (1 - w) + .22 * m01(.5, .9, v) * (1 - m01(.92, 1, v))
                p.pie[q] = (y, z, al * an.get("flex", 1.0), cab * (1.0 if garra else 1.3), -.012)
            return p
        return f

    def c_andar(p, t):
        w = 2 * PI * t
        p.m("cadera", x=.010 * sen(w), z=-.030 + .010 * cos(2 * w)).g("cadera", z=.05 * sen(w), y=.03 * cos(w)).g("lomo", z=-.05 * sen(w)).g("pecho", z=-.045 * sen(w), y=-.03 * cos(w), x=.012 * cos(2 * w))
        p.g("cuello", x=an.get("cuello_andar", -.12) + .045 * cos(2 * w + .5), z=.03 * sen(w)).g("cabeza", x=-an.get("cuello_andar", -.12) * .6 - .03 * cos(2 * w + .9), z=.02 * sen(w))
        for i in range(1, 5): p.g("cola%d" % i, z=.09 * sen(w - i * .5) * cola)

    def c_trotar(p, t):
        w = 2 * PI * t
        p.m("cadera", z=-.035 + .026 * cos(2 * w + .5)).g("cadera", z=.04 * sen(w)).g("lomo", z=-.04 * sen(w), x=.02 * cos(2 * w)).g("pecho", z=-.03 * sen(w)).g("cuello", x=-.10 + .03 * cos(2 * w)).g("cabeza", x=.08 - .03 * cos(2 * w))
        for i in range(1, 5): p.g("cola%d" % i, z=.07 * sen(w - i * .5) * cola, x=.05 * cos(2 * w - i * .5))

    def c_correr(p, t):
        w = 2 * PI * t; f = cos(w - .35); k = an.get("galope", 1.0)
        p.m("cadera", y=0, z=-.075 + .05 * cos(w + 1.2) * k).g("cadera", x=(-.13 + .20 * f) * k).g("lomo", x=-.20 * f * k).g("pecho", x=(.13 - .16 * f) * k)
        p.g("cuello", x=-.32 * k + .12 * f).g("cuello2", x=-.10).g("cabeza", x=.36 * k - .10 * f)
        for i in range(1, 5): p.g("cola%d" % i, x=(-.12 - .10 * sen(w - i * .6)) * min(cola + .4, 1))
        p.g("oreja_i", x=.25 + .2 * f).g("oreja_d", x=.25 + .2 * f); p.abre = .55 if garra else .15

    andar = marcha({"tras_i": 0, "del_i": .75, "tras_d": .5, "del_d": .25}, .62, .52, .09, c_andar)
    trotar = marcha({"tras_i": 0, "del_d": .02, "tras_d": .5, "del_i": .52}, .45, .60, .13, c_trotar)
    correr = marcha({"tras_i": 0, "tras_d": .90, "del_i": .48, "del_d": .38}, .27, .86, .20, c_correr)

    # ---------------- comer: baja el hocico hasta el suelo (se busca solo)
    def agacha(p, u, z=.03):
        def pon(q, k):
            c1, c2, c3, c4 = an.get("comer", (1.05, .45, .45, .30))
            q.g("cuello", x=-c1 * k).g("cuello2", x=-c2 * k).g("cabeza", x=c3 * k); q.g("cadera", x=-c4 * k * k * an.get("agacha", 1)).m("cadera", z=-.05 * k * k); return q
        lo, hi = 0.0, 1.5
        for _ in range(12):
            m = (lo + hi) / 2
            if hoc(a.mundo(pon(Pose(), m)))[2] / H > z: lo = m
            else: hi = m
        return pon(p, lo * u)

    def comer(t):
        w = 2 * PI * t; p = agacha(Pose(), 1.0, .035 + .02 * sen(w)); p.g("cabeza", z=.10 * sen(w), y=.08 * sen(w + 1)); p.abre = .45 + .45 * sen(w * 4)
        for i in range(1, 5): p.g("cola%d" % i, z=.10 * sen(w * 2 - i * .5) * cola)
        p.pie["del_i"] = (.07, 0, .05, 0, .02); p.pie["del_d"] = (-.05, 0, -.04, 0, .02); return en_pie(p)

    # ---------------- atacar
    def morder(t):
        p = Pose(); ca = pulso(0, .22, .28, .42, t); z = pulso(.26, .42, .62, .95, t); sac = pulso(.44, .5, .7, .85, t) * sen(t * 46)
        p.m("cadera", y=-.10 * ca + .22 * z, z=-.10 * ca - .03 * z - .02).g("cadera", x=-.10 * ca + .14 * z).g("cuello", x=-.35 * ca - .25 * z).g("cabeza", x=.30 * ca + .18 * z, z=.35 * sac, y=.3 * sac)
        p.g("pecho", z=.08 * sac); p.g("oreja_i", x=.5 * (ca + z)).g("oreja_d", x=.5 * (ca + z)); p.abre = 1.9 * pulso(.12, .36, .40, .47, t) + .3 * z
        for i in range(1, 5): p.g("cola%d" % i, x=-.1 * z)
        for q in ("del_i", "del_d"): p.pie[q] = (.24 * z, .10 * pulso(.28, .36, .40, .46, t), .1 * z, 0, 0)
        for q in ("tras_i", "tras_d"): p.pie[q] = (0, 0, -.35 * z, -.3 * z, 0)
        return p

    def embestir(t):
        p = Pose(); ca = pulso(0, .30, .36, .48, t); z = pulso(.34, .48, .56, .95, t)
        p.m("cadera", y=-.10 * ca + .20 * z, z=-.07 * ca - .02).g("cadera", x=-.10 * ca + .05 * z).g("cuello", x=-.75 * ca + .10 * z).g("cuello2", x=-.35 * ca + .22 * z).g("cabeza", x=-.25 * ca + .32 * z, z=.15 * z)
        p.abre = .5 * z
        for q in ("del_i", "del_d"): p.pie[q] = (.16 * z, .05 * pulso(.36, .42, .46, .5, t), .05 * z, 0, 0)
        for q in ("tras_i", "tras_d"): p.pie[q] = (0, 0, -.3 * z, -.2 * z, 0)
        return p

    # ---------------- voces
    def ladrar(t):
        p = Pose(); b = sum(pulso(x, x + .06, x + .10, x + .26, t) for x in (.08, .50))
        p.m("cadera", y=-.02 * b, z=-.02 - .015 * b).g("pecho", x=.05 * b).g("cuello", x=.12 + .16 * b).g("cabeza", x=-.06 + .12 * b); p.abre = 1.35 * b
        p.g("oreja_i", x=-.2 - .2 * b).g("oreja_d", x=-.2 - .2 * b)
        for i in range(1, 5): p.g("cola%d" % i, x=-.08, z=.08 * sen(4 * PI * t))
        for q in ("del_i", "del_d"): p.pie[q] = (.02 * b, .03 * b, 0, 0, 0)
        return en_pie(p)

    def aullar(t):
        k = pulso(0, .22, .80, 1, t); p = sentado_(k * .0); p.g("cuello", x=.55 * k).g("cuello2", x=.35 * k).g("cabeza", x=.35 * k + .04 * sen(t * 40) * k); p.abre = .85 * pulso(.12, .28, .74, .86, t); p.ojos = .8 * k; p.g("oreja_i", x=.4 * k).g("oreja_d", x=.4 * k); return en_pie(p)

    # ---------------- sentarse y echarse
    def sentado_(k):
        p = Pose(); hs = .30 if garra else .40; th = math.asin(min(.95, (dzz - hs) / (largo + .02))) * .96 if largo < 1.0 else .5
        zc = (hs - hz) if largo < 1.0 else -(largo * sen(th) * .92)
        p.m("cadera", y=(largo - largo * cos(th) - .05) * k, z=zc * k).g("cadera", x=th * k).g("lomo", x=-.03 * k).g("pecho", x=-.05 * k).g("cuello", x=-th * .52 * k).g("cuello2", x=-.06 * k).g("cabeza", x=-th * .34 * k)
        for i in range(1, 5): p.g("cola%d" % i, x=(-.72 if i == 1 else .12) * k * min(1, e["cola"]["alza"] + .55) - (.0 if i > 1 else th * .35 * k))
        ex = (largo - largo * cos(th)) * .75
        for q in ("tras_i", "tras_d"): p.pie[q] = ((ex + .17) * k, .10 * sen(PI * k), 1.30 * k, 0, .055 * k)
        for q in ("del_i", "del_d"): p.pie[q] = (-.03 * k, 0, .0, 0, 0)
        return p

    def respira(p, t, k=1.0):
        w = 2 * PI * t; r = sen(2 * w); p.g("pecho", x=.012 * r * k).g("cuello", x=.02 * sen(w) * k).g("cabeza", z=.05 * sen(w) * k)
        for i in range(1, 5): p.g("cola%d" % i, z=.16 * sen(2 * w - i * .5) * cola * k)
        return p

    baja = pec() - .015  # lo que hay que bajar el cuerpo para apoyar el pecho
    def echado_(k):
        p = Pose(); p.m("cadera", y=-.02 * k, z=-baja * k).g("cadera", x=.02 * k).g("cuello", x=-.02 * k); G = a.mundo(p)
        lb = math.hypot(*(np.array(e["del_y"][2]) - np.array(e["del_y"][1]))); lm = e["del_y"][2][1] - zar; codo = e["del_y"][1]
        for q in ("del_i", "del_d"):
            if garra: p.pie[q] = ((codo[0] - .10 + lb + lm - e["del_y"][3][0]) * k, .05 * sen(PI * k), 1.45 * k, 0, .02 * k); p.hombro[q] = max(0, .13 - (dzz - baja) + .09) * k
            else: p.pie[q] = ((codo[0] + .02 - e["del_y"][3][0] + lb * .35) * k, .03 * k, -2.7 * k, -1.5 * k, .03 * k); p.hombro[q] = .10 * k
        for q in ("tras_i", "tras_d"): p.pie[q] = (.27 * k, .04 * sen(PI * k), 1.38 * k, 0, .10 * k)
        for i in range(1, 5): p.g("cola%d" % i, x=(-.45 if i == 1 else -.05) * k * min(1, e["cola"]["alza"] + .5), z=.30 * k)
        return p

    def dormido_(k):
        p = echado_(1.0)
        lo = agacha_cuello(p, k); p.ojos = k; return p

    def agacha_cuello(p, k):
        import copy
        def pon(q, u): q.g("cuello", x=-.75 * u, z=.25 * k).g("cuello2", x=-.35 * u, z=.15 * k).g("cabeza", x=(.75 * u)); return q
        lo, hi = 0.0, 1.6
        for _ in range(10):
            m = (lo + hi) / 2
            if hoc(a.mundo(pon(copy.deepcopy(p), m)))[2] / H > .035 + e["cabeza_l"] * .10: lo = m
            else: hi = m
        pon(p, lo * k); return lo

    # ---------------- morir: se dobla de patas y cae de costado
    def morir(t):
        k = m01(.0, .35, t); c = m01(.22, .62, t); reb = .02 * pulso(.62, .70, .72, .84, t); p = Pose()
        cz = -esp_z + anc * .90; p.m("cadera", x=.12 * c, z=-.20 * k * (1 - c) + cz * c + reb).g("cadera", y=1.53 * c, x=-.12 * k * (1 - c))
        p.g("lomo", z=-.05 * c).g("cuello", x=.30 * k * (1 - c) - .10 * c, z=-.12 * c - .15 * reb).g("cuello2", z=-.07 * c).g("cabeza", x=.1 * c, z=-.06 * c, y=.12 * c); p.abre = .55 * c; p.ojos = .72 * c
        for i in range(1, 5): p.g("cola%d" % i, x=(-.35 if i == 1 else -.12 * e["cola"]["curva"]) * c, z=-.12 * c)
        for l, sg in (("_i", -1), ("_d", 1)):
            u = .25 if sg < 0 else 0
            p.g("brazo" + l, x=(.35 + u) * c + .45 * k * (1 - c), y=(.16 if sg < 0 else .02) * c).g("antebrazo" + l, x=(-.25 - u) * c - 1.0 * k * (1 - c)).g("mano" + l, x=-.45 * c + .5 * k * (1 - c)).g("garra_mano" + l, x=-.3 * c)
            p.g("muslo" + l, x=(.10 + u) * c + .5 * k * (1 - c), y=(.18 if sg < 0 else .02) * c).g("pierna" + l, x=(-.25 - u) * c - .9 * k * (1 - c)).g("pie" + l, x=(.20) * c + .5 * k * (1 - c)).g("garra" + l, x=-.4 * c)
        p.g("lengua", x=-.05 * c).g("lengua2", z=-.3 * c); return p

    # ---------------- cosas de perro
    def panza(t):
        w = 2 * PI * t; k = 1.0; p = Pose(); ro = 2.55 + .20 * sen(w)
        p.m("cadera", z=-esp_z + (dorso - esp_z) * .98 + .02, x=.03 * sen(w)).g("cadera", y=ro).g("lomo", z=.10 * sen(w)).g("pecho", z=-.12 * sen(w)).g("cuello", x=-.55, z=.18 * sen(w)).g("cabeza", x=.10, z=.1); p.abre = .9; p.g("lengua2", z=.25)
        for l, sg in (("_i", 1), ("_d", -1)):
            m = .16 * sen(w * 3 + sg)
            p.g("brazo" + l, x=.5 + m, y=-.18 * sg).g("antebrazo" + l, x=-.25).g("mano" + l, x=-1.5 + m).g("garra_mano" + l, x=-.5)
            p.g("muslo" + l, x=.75 - m, y=-.30 * sg).g("pierna" + l, x=-.75).g("pie" + l, x=.75 + m).g("garra" + l, x=-.4)
        for i in range(1, 5): p.g("cola%d" % i, z=.35 * sen(w * 3 - i * .5), x=-.15)
        return p

    def jugar(t):
        w = 2 * PI * t; p = Pose(); b = abs(sen(w * 2)) * .03
        p.m("cadera", z=.0 + b, y=-.10).g("cadera", x=-.50).g("lomo", x=-.05).g("cuello", x=.40).g("cabeza", x=.22, z=.18 * sen(w), y=.2 * sen(w)); p.abre = .9
        for q in ("del_i", "del_d"): p.pie[q] = (.36, 0, 1.25, 0, .03)
        for i in range(1, 5): p.g("cola%d" % i, x=.12, z=.38 * sen(w * 3 - i * .5))
        return en_pie(p)

    def golpe(t):
        p = Pose(); k = pulso(0, .15, .3, 1, t); p.m("cadera", z=-.07 * k, y=-.05 * k).g("cadera", z=.10 * k).g("pecho", z=-.16 * k).g("cuello", x=.25 * k, z=-.22 * k).g("cabeza", x=-.2 * k, y=.25 * k); p.abre = .8 * k; p.ojos = .8 * k
        for i in range(1, 5): p.g("cola%d" % i, x=-.35 * k)
        return en_pie(p)

    G = a.grabar; G("quieto", 4.0, quieto, 32); G("andar", .95 * tam, andar, 20); G("trotar", .52 * tam, trotar, 16); G("correr", .42 * tam, correr, 16); G("comer", 2.4, comer, 40)
    G("atacar", .80 * max(1, tam * .9), embestir if an.get("ataque") == "embestir" else morder, 20); G("golpe", .45, golpe, 10); G("morir", 1.25 * tam ** .4, morir, 24)
    G("echarse", .9 * tam ** .5, lambda t: echado_(m01(0, 1, t)), 12); G("echado", 4.0, lambda t: respira(echado_(1), t), 32); G("dormir", 5.0, lambda t: respira(dormido_(1.0), t, .0).g("pecho", x=.02 * sen(2 * PI * t)), 24)
    if garra and not an.get("sin_sentarse"): G("sentarse", .7, lambda t: sentado_(m01(0, 1, t)), 12); G("sentado", 4.0, lambda t: respira(sentado_(1), t), 32)
    if garra: G("ladrar", .85, ladrar, 26); G("aullar", 3.2, aullar, 40)
    if e.get("perro"): G("panza", 2.0, panza, 36); G("jugar", 1.6, jugar, 32)
    if not garra: G("mugir", 1.8, lambda t: en_pie(mugir_(t)), 20)
    s.medidas = dict(alto=H, avance=dict(andar=.52 / .62, trotar=.60 / .45, correr=.86 / .27), boca=a.boca, parpado=e["parpado"] + .55, ojo_giro=e["ojo_giro"], cabeza_giro=e["cabeza_giro"],
        largo=round(float(e["hocico"][-1][0] * s.L + s.C(0, 0, 0)[1] - e["torso"][0][0] * H), 3), ancho=round(float(anc * 2 * H), 3), hocico=[round(float(x), 4) for x in s.C(0, e["hocico"][-1][0], -.02)], lomo=round(float(dorso * H), 3))
    def ver(s):
        def pon(nom, t):
            def f():
                ac = bpy.data.actions[nom]; s.arm.animation_data.action = ac
                if hasattr(ac, "slots") and len(ac.slots): s.arm.animation_data.action_slot = ac.slots[0]
                r = ac.frame_range; bpy.context.scene.frame_set(int(r[0] + (r[1] - r[0]) * t))
            return f
        L_ = [("quieto", 0), ("andar", 0), ("andar", .25), ("trotar", .1), ("correr", 0), ("correr", .3), ("correr", .6), ("comer", .3), ("atacar", .25), ("atacar", .45), ("ladrar", .13), ("sentado", 0), ("echado", 0), ("dormir", 0), ("morir", .3), ("morir", 1), ("panza", .1), ("jugar", .1)]
        return [((lambda f=pon(n, t): f()), None) for n, t in L_ if n in bpy.data.actions]
    s.ver_poses = ver

    # nota: mugir_ se define aquí abajo porque la usan los de pezuña


def mugir_(t):
    k = pulso(0, .2, .75, 1, t); p = Pose(); p.g("cuello", x=.10 * k).g("cuello2", x=.12 * k).g("cabeza", x=.28 * k); p.abre = .9 * pulso(.1, .25, .7, .85, t); return p
