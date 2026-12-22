"""Malla base libre (MakeHuman / MPFB2, CC0) y sus "objetivos" (deformaciones), con código propio.

Se trabaja con numpy en las medidas del juego: metros, Y hacia arriba, el frente mira a -Z.
La primera vez que se usa un objetivo se copia desde MPFB_DATOS a base/objetivos/, así el
repositorio guarda solo lo que se usa.
"""
import gzip, json, os, shutil
import numpy as np

AQUI = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BASE = os.path.join(AQUI, "base")
OBJETIVOS = os.path.join(BASE, "objetivos")
MPFB = os.environ.get("MPFB_DATOS", "")

_cache = {}


def _leer_obj():
    vs, uvs, caras, carauv, grupos = [], [], [], [], {}
    g = ""
    with open(os.path.join(BASE, "base.obj")) as f:
        for l in f:
            p = l.split()
            if not p:
                continue
            if p[0] == "v":
                vs.append([float(x) for x in p[1:4]])
            elif p[0] == "vt":
                uvs.append([float(x) for x in p[1:3]])
            elif p[0] == "g":
                g = p[1]
            elif p[0] == "f":
                a = [q.split("/") for q in p[1:]]
                grupos.setdefault(g, []).append(len(caras))
                caras.append([int(q[0]) - 1 for q in a])
                carauv.append([int(q[1]) - 1 for q in a])
    return np.array(vs), np.array(uvs), caras, carauv, grupos


V0, UV, CARAS, CARAUV, GRUPOS = _leer_obj()
with open(os.path.join(BASE, "basemesh_vertex_groups.json")) as _f:
    RANGOS = json.load(_f)


def indices(nombre):
    return np.concatenate([np.arange(a, b + 1) for a, b in RANGOS[nombre]])


def objetivo(ruta):
    """Devuelve (índices, desplazamientos) de un objetivo, en decímetros de MakeHuman."""
    if ruta not in _cache:
        local = os.path.join(OBJETIVOS, ruta + ".target.gz")
        if not os.path.exists(local):
            os.makedirs(os.path.dirname(local), exist_ok=True)
            shutil.copy(os.path.join(MPFB, "targets", ruta + ".target.gz"), local)
        ii, dd = [], []
        with gzip.open(local, "rt") as f:
            for l in f:
                p = l.split()
                if len(p) == 4 and p[0][0] != "#":
                    ii.append(int(p[0]))
                    dd.append([float(x) for x in p[1:]])
        _cache[ruta] = (np.array(ii, int), np.array(dd, float).reshape(-1, 3))
    return _cache[ruta]


def _partes(v, bajo, medio, alto):
    """0..1 -> pesos entre bajo/medio/alto (0.5 = medio)."""
    if v < 0.5:
        return [(bajo, 1 - v * 2), (medio, v * 2)]
    return [(medio, 1 - (v - 0.5) * 2), (alto, (v - 0.5) * 2)]


def armar(sexo=1.0, edad=0.5, musculo=0.5, peso=0.5, altura=0.5, detalles=None, razas=None):
    """Combina los objetivos grandes y los de detalle. sexo: 0 mujer, 1 hombre. edad: 0.5 joven, 1 viejo.
    detalles: {"nose/nose-volume-incr": 0.6, "*cheek/cheek-volume-incr": 1}: con * va a los dos lados."""
    v = V0.copy()

    def sumar(ruta, k):
        if abs(k) > 1e-4:
            i, d = objetivo(ruta)
            v[i] += d * k

    sexos = [("female", 1 - sexo), ("male", sexo)]
    edades = [("young", 1 - (edad - 0.5) * 2), ("old", (edad - 0.5) * 2)]
    musc = _partes(musculo, "minmuscle", "averagemuscle", "maxmuscle")
    pes = _partes(peso, "minweight", "averageweight", "maxweight")
    razas = razas or {"caucasian": 1.0}
    for s, ks in sexos:
        for e, ke in edades:
            for r, kr in razas.items():
                sumar(f"macrodetails/{r}-{s}-{e}", ks * ke * kr)
            for m, km in musc:
                for p, kp in pes:
                    k = ks * ke * km * kp
                    if k <= 1e-4:
                        continue
                    sumar(f"macrodetails/universal-{s}-{e}-{m}-{p}", k)
                    if altura != 0.5:
                        h = "maxheight" if altura > 0.5 else "minheight"
                        sumar(f"macrodetails/height/{s}-{e}-{m}-{p}-{h}", k * abs(altura - 0.5) * 2)
    for ruta, k in (detalles or {}).items():
        if ruta[0] == "*":
            carpeta, n = ruta[1:].split("/", 1)
            if carpeta == "expression":
                for l in ("left", "right"):
                    sumar(f"expression/units/caucasian/{n.replace('@', l)}", k)
            else:
                for l in ("l", "r"):
                    sumar(f"{carpeta}/{l}-{n}", k)
        else:
            sumar(ruta, k)
    v *= 0.1
    # MakeHuman mira a +Z; el juego mira a -Z
    v[:, 0] *= -1
    v[:, 2] *= -1
    v[:, 1] -= v[indices("joint-ground"), 1].mean()
    return v


def cubo(v, nombre):
    return v[indices("joint-" + nombre)].mean(0)


def pesos():
    """Pesos de cada vértice en los 12 huesos del juego."""
    with open(os.path.join(BASE, "weights.game_engine.json")) as f:
        w = json.load(f)["weights"]
    n = len(V0)
    # OJO: al dar vuelta la malla, el lado "l" queda en -X, que es el "Izq" del juego.
    mapa = {}
    for k in w:
        lado = "Izq" if k.endswith("_l") else ("Der" if k.endswith("_r") else "")
        b = k[:-2] if lado else k
        if b == "pelvis": mapa[k] = {"Cadera": 1}
        elif b == "spine_01": mapa[k] = {"Tronco": 1}
        elif b == "spine_02": mapa[k] = {"Tronco": .5, "Pecho": .5}
        elif b in ("spine_03", "clavicle"): mapa[k] = {"Pecho": 1}
        elif b == "neck_01": mapa[k] = {"Pecho": .45, "Cabeza": .55}
        elif b == "head": mapa[k] = {"Cabeza": 1}
        elif b == "upperarm": mapa[k] = {"Hombro" + lado: 1}
        elif b == "thigh": mapa[k] = {"Muslo" + lado: 1}
        elif b in ("calf", "foot", "ball"): mapa[k] = {"Rodilla" + lado: 1}
        elif lado: mapa[k] = {"Codo" + lado: 1}
    W = np.zeros((n, len(HUESOS)))
    for k, lista in w.items():
        if not lista or k not in mapa:
            continue
        a = np.array(lista)
        ii = a[:, 0].astype(int)
        for h, f in mapa[k].items():
            W[ii, HUESOS.index(h)] += a[:, 1] * f
    s = W.sum(1, keepdims=True)
    W[s[:, 0] < 1e-6, 0] = 1
    return W / np.maximum(W.sum(1, keepdims=True), 1e-9)


HUESOS = ["Cadera", "Tronco", "Pecho", "Cabeza", "HombroIzq", "CodoIzq", "HombroDer", "CodoDer",
          "MusloIzq", "RodillaIzq", "MusloDer", "RodillaDer"]


# ------------------------------------------------------------------ geometría
def vecinos(caras, n):
    """Matriz de promedio de vecinos (dispersa) para suavizar."""
    import scipy.sparse as sp
    a, b = [], []
    for c in caras:
        for i in range(len(c)):
            a.append(c[i]); b.append(c[(i + 1) % len(c)])
    a, b = np.array(a), np.array(b)
    m = sp.coo_matrix((np.ones(len(a) * 2), (np.r_[a, b], np.r_[b, a])), (n, n)).tocsr()
    m.data[:] = 1
    g = np.asarray(m.sum(1)).ravel()
    return sp.diags(1 / np.maximum(g, 1)) @ m


def suavizar(M, x, veces=5, mascara=None, k=0.5):
    x = x.copy()
    for _ in range(veces):
        d = (M @ x - x) * k
        x += d if mascara is None else d * mascara[:, None]
    return x


def normales(v, caras):
    n = np.zeros_like(v)
    q = np.array([c if len(c) == 4 else c + [c[-1]] for c in caras])
    f = np.cross(v[q[:, 2]] - v[q[:, 0]], v[q[:, 3]] - v[q[:, 1]])
    for j in range(4):
        np.add.at(n, q[:, j], f)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)


def rot(eje, ang):
    e = np.asarray(eje, float); e = e / np.linalg.norm(e)
    K = np.array([[0, -e[2], e[1]], [e[2], 0, -e[0]], [-e[1], e[0], 0]])
    return np.eye(3) + np.sin(ang) * K + (1 - np.cos(ang)) * K @ K


def entre(a, b):
    """Rotación que lleva la dirección a en la b."""
    a = a / np.linalg.norm(a); b = b / np.linalg.norm(b)
    e = np.cross(a, b); s = np.linalg.norm(e)
    return np.eye(3) if s < 1e-9 else rot(e, np.arctan2(s, a @ b))


def subdividir(caras, n):
    """Catmull-Clark como matriz dispersa S (n2 x n) y caras nuevas (cuadriláteros).
    Los primeros n vértices nuevos son los viejos movidos: sirve para volver a la malla liviana."""
    import scipy.sparse as sp
    caras = [list(c) for c in caras]
    ar, ncar = {}, len(caras)
    lado_caras = []
    for f, c in enumerate(caras):
        for i in range(len(c)):
            k = (min(c[i], c[i - 1]), max(c[i], c[i - 1]))
            if k not in ar:
                ar[k] = len(ar); lado_caras.append([])
            lado_caras[ar[k]].append(f)
    F = sp.lil_matrix((ncar, n))
    for f, c in enumerate(caras):
        for i in c: F[f, i] = 1 / len(c)
    F = F.tocsr()
    na = len(ar); ks = np.array(list(ar.keys()))
    A = sp.coo_matrix((np.full(na * 2, .5), (np.r_[:na, :na], np.r_[ks[:, 0], ks[:, 1]])), (na, n)).tocsr()
    borde = np.array([len(x) == 1 for x in lado_caras])
    LF = sp.lil_matrix((na, ncar))
    for a, fs in enumerate(lado_caras):
        if len(fs) >= 2:
            for f in fs: LF[a, f] = .5 / len(fs)
    E = sp.diags(np.where(borde, 1, .5)) @ A + LF.tocsr() @ F
    # vértices viejos: (Fprom + 2 Mprom + (v-3) P) / v ; en el borde (P*6 + vecinos)/8
    val = np.zeros(n); np.add.at(val, ks.ravel(), 1)
    en_borde = np.zeros(n, bool); en_borde[ks[borde].ravel()] = True
    VF = sp.lil_matrix((n, ncar)); cf = np.zeros(n)
    for f, c in enumerate(caras):
        for i in c: VF[i, f] = 1; cf[i] += 1
    VF = sp.diags(1 / np.maximum(cf, 1)) @ VF.tocsr()
    VA = sp.coo_matrix((np.ones(na * 2), (np.r_[ks[:, 0], ks[:, 1]], np.r_[:na, :na])), (n, na)).tocsr()
    VM = sp.diags(1 / np.maximum(val, 1)) @ VA @ A
    I = sp.identity(n, format="csr")
    vv = np.maximum(val, 1)
    inte = sp.diags(1 / vv) @ (VF @ F) + sp.diags(2 / vv) @ VM + sp.diags((vv - 3) / vv) @ I
    kb = ks[borde]
    VB = sp.coo_matrix((np.ones(len(kb) * 2), (np.r_[kb[:, 0], kb[:, 1]], np.r_[kb[:, 1], kb[:, 0]])), (n, n)).tocsr()
    bor = .75 * I + VB / 8
    P = sp.diags((~en_borde).astype(float)) @ inte + sp.diags(en_borde.astype(float)) @ bor
    P = sp.diags((cf > 0).astype(float)) @ P + sp.diags((cf == 0).astype(float)) @ I
    S = sp.vstack([P, E, F]).tocsr()
    nuevas = []
    for f, c in enumerate(caras):
        m = len(c)
        for i in range(m):
            a1 = ar[(min(c[i], c[(i + 1) % m]), max(c[i], c[(i + 1) % m]))]
            a0 = ar[(min(c[i], c[i - 1]), max(c[i], c[i - 1]))]
            nuevas.append([c[i], n + a1, n + na + f, n + a0])
    return S, nuevas


def pesos_finos():
    """Pesos de los huesos originales, para poner la pose (brazos abajo, piernas derechas)."""
    with open(os.path.join(BASE, "weights.game_engine.json")) as f:
        w = json.load(f)["weights"]
    r = {}
    for k, lista in w.items():
        x = np.zeros(len(V0))
        if lista:
            a = np.array(lista); x[a[:, 0].astype(int)] = a[:, 1]
        r[k] = x
    s = sum(r.values()); s[s < 1e-6] = 1
    return {k: x / s for k, x in r.items()}


def ponerse(v, brazo=(.12, -1, .03), antebrazo=(.187, -1, -.09), sep_pie=.0, rodilla_atras=-.01, corto=(1, 1, 1)):
    """Lleva la malla de la pose en A a la de reposo del juego. brazo/antebrazo: direcciones del lado +X.
    corto: largo de (pierna, brazo, mano) respecto del normal. Devuelve (v, articulaciones)."""
    def achica(d, f): d = d / np.linalg.norm(d); return np.eye(3) - (1 - f) * np.outer(d, d)
    w = pesos_finos(); T = {}
    art = {}
    for l, s, nom in (("l", -1, "Izq"), ("r", 1, "Der")):
        H, C, M = (cubo(v, f"{l}-{j}") for j in ("shoulder", "elbow", "hand"))
        d1 = np.array(brazo, float); d1[0] *= s
        d2 = np.array(antebrazo, float); d2[0] *= s
        # la clavícula baja un poco para que el hombro caiga
        K = cubo(v, f"{l}-clavicle")
        Rk = rot((0, 0, 1), -s * np.radians(5))
        H2 = K + Rk @ (H - K)
        R1 = entre(C - H, d1); C2 = H2 + R1 @ (C - H)
        # girar el brazo sobre su eje para que el codo mire atrás
        giro = rot(d1, s * np.radians(-35)); R1b = giro @ R1
        R2r = entre(R1b @ (M - C), d2) @ R1b
        R1b = R1b @ achica(C - H, corto[1]); C2 = H2 + R1b @ (C - H); R2 = R2r @ achica(M - C, corto[1])
        M2 = C2 + R2 @ (M - C)
        T["clavicle_" + l] = (Rk, K, K); T["upperarm_" + l] = (R1b, H, H2); T["lowerarm_" + l] = (R2, C, C2)
        for k in w:
            if k.endswith("_" + l) and k[:-2].split("_")[0] in ("hand", "index", "middle", "pinky", "ring", "thumb"):
                T[k] = (R2r * corto[2], M, M2)
        U, R, P = (cubo(v, f"{l}-{j}") for j in ("upper-leg", "knee", "ankle"))
        obj = np.array([U[0] * 1.0 + s * sep_pie, R[1], U[2] + rodilla_atras])
        Rm = entre(R - U, obj - U) @ achica(R - U, corto[0]); Ro2 = U + Rm @ (R - U)
        Rp = entre(P - R, np.array([0, -1, .02])) @ achica(P - R, corto[0]); P2 = Ro2 + Rp @ (P - R)
        T["thigh_" + l] = (Rm, U, U); T["calf_" + l] = (Rp, R, Ro2)
        # el pie queda plano, apuntando apenas hacia afuera
        T["foot_" + l] = T["ball_" + l] = (rot((0, 1, 0), s * np.radians(-2)), P, P2)
        art["Hombro" + nom] = H2; art["Codo" + nom] = C2; art["Muneca" + nom] = M2
        art["Muslo" + nom] = U.copy(); art["Rodilla" + nom] = Ro2; art["Tobillo" + nom] = P2
    r = np.zeros_like(v); tot = np.zeros(len(v))
    for k, x in w.items():
        R, a, b = T.get(k, (np.eye(3), np.zeros(3), np.zeros(3)))
        r += x[:, None] * ((v - a) @ R.T + b); tot += x
    r[tot < .5] = v[tot < .5]
    baja = r[:13380, 1].min(); r[:, 1] -= baja
    for k in art: art[k][1] -= baja
    pel = cubo(v, "pelvis"); cu = cubo(v, "neck"); ca = cubo(v, "head")
    s1, s3 = cubo(v, "spine-3"), cubo(v, "spine-2")
    for k, p in (("Cadera", pel), ("Tronco", s1), ("Pecho", s3), ("Cabeza", (cu * .6 + ca * .4)), ("Cuello", cu)):
        art[k] = p - np.array([0, baja, 0])
        art[k][0] = 0
    return r, art
