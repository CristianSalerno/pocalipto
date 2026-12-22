"""Piel pintada por código: color, relieve (normal), y sombra+brillo, sobre las UV de la base.

Todo se define en un cuerpo patrón (hombre común, sin pose): como los vértices son los mismos en
todos los cuerpos, una sola pintura sirve para todos. Lo propio de cada uno (sombras, relieve
esculpido, estrías, pelos) se agrega con su receta.

Dos hojas: "cuerpo" (2048x2048) y "cabeza" (1024x2048, más detalle).
"""
import os, sys, pickle, hashlib
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from malla_base import *
from escultura import escalon

NC = 13380
HOJAS = {"cuerpo": (2048, 2048), "cabeza": (1024, 2048)}


# ------------------------------------------------------------------ UV
def _islas():
    """Isla de cada cara del cuerpo según sus UV."""
    p = np.arange(len(UV))
    def r(i):
        while p[i] != i: p[i] = p[p[i]]; i = p[i]
        return i
    for f in GRUPOS["body"]:
        c = CARAUV[f]
        for k in c[1:]: p[r(k)] = r(c[0])
    return np.array([r(CARAUV[f][0]) for f in GRUPOS["body"]])


def uv_hojas():
    """Devuelve (hoja de cada cara: 0 cuerpo, 1 cabeza), uv nuevas (V hacia abajo, como Godot)."""
    isla = _islas(); hoja = np.zeros(len(isla), int); uv = UV.copy(); uv[:, 1] = 1 - uv[:, 1]
    F = [CARAUV[f] for f in GRUPOS["body"]]
    libre = {0: (.965, .02), 1: (.965, .93), 2: (.88, .03)}; k = 0
    for i in np.unique(isla):
        cs = np.where(isla == i)[0]; u = np.unique(np.concatenate([F[c] for c in cs]))
        a, b = uv[u].min(0), uv[u].max(0); c = (a + b) / 2
        if c[0] > .66 and c[1] < .84 and b[1] - a[1] > .4:       # cabeza
            hoja[cs] = 1; uv[u] = .006 + (uv[u] - a) / (b - a) * .988
        elif c[0] < .16 and .3 < c[1] < .5 or (c[0] > .7 and c[1] > .84):   # huecos de los ojos, boca por dentro
            hoja[cs] = 1; w = b - a
            if c[0] > .7: esc, o = .5, (.80, .015)
            else: esc, o = .45, ((.93, .11) if c[0] < .08 else (.93, .90))
            uv[u] = np.array(o) + (uv[u] - a) * esc * np.array([2048 / 1024 * .5, .5]) * 1.0
        else:
            uv[u, 0] /= .765
    return hoja, uv


def _pintar_triangulos(uvt, W, H):
    """Índice de triángulo por texel (-1 vacío) y baricéntricas. uvt: (n,3,2) en 0..1."""
    im = Image.new("I", (W, H), 0); d = ImageDraw.Draw(im)
    P = uvt * [W, H] - .5
    for i, t in enumerate(P): d.polygon([tuple(x) for x in t], fill=i + 1)
    T = np.asarray(im).astype(np.int32) - 1
    ys, xs = np.where(T >= 0); t = T[ys, xs]
    a, b, c = P[t, 0], P[t, 1], P[t, 2]; p = np.c_[xs, ys].astype(float)
    det = (b[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1]) - (c[:, 0] - a[:, 0]) * (b[:, 1] - a[:, 1])
    det = np.where(np.abs(det) < 1e-9, 1e-9, det)
    w1 = ((p[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1]) - (c[:, 0] - a[:, 0]) * (p[:, 1] - a[:, 1])) / det
    w2 = ((b[:, 0] - a[:, 0]) * (p[:, 1] - a[:, 1]) - (p[:, 0] - a[:, 0]) * (b[:, 1] - a[:, 1])) / det
    B = np.clip(np.c_[1 - w1 - w2, w1, w2], 0, 1); B /= B.sum(1, keepdims=True)
    return ys, xs, t, B.astype(np.float32)


class Hoja:
    pass


def hojas(S, Q1):
    """Arma (y guarda) qué punto de la malla cae en cada texel."""
    f = os.path.join(BASE, "_hojas.pkl")
    if os.path.exists(f):
        with open(f, "rb") as h: return pickle.load(h)
    from scipy.ndimage import distance_transform_edt
    hoja, uv = uv_hojas(); C = S @ armar()[:NC]
    QB = [CARAS[i] for i in GRUPOS["body"]]; QU = [CARAUV[i] for i in GRUPOS["body"]]
    lado = lambda a, b: (min(a, b), max(a, b))
    P0, P1 = armar()[:NC], armar(peso=1.)[:NC]; F4 = np.array([c if len(c) == 4 else list(c) + [c[0]] for c in QB])
    largo = lambda P: np.stack([np.linalg.norm(P[F4[:, i]] - P[F4[:, (i + 1) % 4]], axis=1) for i in range(4)], 1).max(1)
    partir = set(np.where((largo(P1) > .031) | ((P0[F4[:, 0], 1] > 1.60) & (largo(P0) > .0165)))[0]); partidos = {lado(QB[c][i], QB[c][i - 1]) for c in partir for i in range(len(QB[c]))}
    r = {}
    for k, (nom, (W, H)) in enumerate(HOJAS.items()):
        h = Hoja(); h.W, h.H = W, H
        fs = np.where(hoja == k)[0]
        # malla liviana: vértices por UV; donde las caras son muy grandes se parten en cuatro
        ini = np.cumsum([0] + [len(c) for c in QB]); num, orig, uvs, tri = {}, [], [], []
        def vert(clave, o, u):
            if clave not in num: num[clave] = len(orig); orig.append(o); uvs.append(u)
            return num[clave]
        for c in fs:
            q, u = QB[c], QU[c]; m = len(q); g = Q1[ini[c]:ini[c] + m]
            es = [vert(u[i], q[i], uv[u[i]]) for i in range(m)]
            me = [vert((min(u[i], u[(i + 1) % m]), max(u[i], u[(i + 1) % m])), g[i][1], (uv[u[i]] + uv[u[(i + 1) % m]]) / 2)
                  if lado(q[i], q[(i + 1) % m]) in partidos else -1 for i in range(m)]
            if c in partir:
                ce = vert(("c", c), g[0][2], uv[u].mean(0))
                for i in range(m): tri += [(es[i], me[i], ce), (es[i], ce, me[i - 1])]
            else:
                p = [a for i in range(m) for a in (es[i], me[i]) if a >= 0]; k0 = next((p.index(a) for a in me if a >= 0), 0); p = p[k0:] + p[:k0]
                tri += [(p[0], p[i], p[i + 1]) for i in range(1, len(p) - 1)]
        h.orig = np.array(orig); h.uv = np.array(uvs); h.tri = np.array(tri)
        # malla fina: cuatro cuadritos por cara, en el mismo orden que subdividir()
        ut, vt = [], []
        for c in fs:
            u = uv[QU[c]]; m = len(u); cen = u.mean(0)
            for i in range(m):
                q = Q1[ini[c] + i]; e = [u[i], (u[i] + u[(i + 1) % m]) / 2, cen, (u[i] + u[i - 1]) / 2]
                ut += [(e[0], e[1], e[2]), (e[0], e[2], e[3])]; vt += [(q[0], q[1], q[2]), (q[0], q[2], q[3])]
        ut, vt = np.array(ut), np.array(vt)
        h.ys, h.xs, t, h.B = _pintar_triangulos(ut, W, H); h.vt = vt[t]; h.ut = ut[t]
        ys, xs, tl, Bl = _pintar_triangulos(h.uv[h.tri], W, H)
        L = -np.ones((H, W), np.int32); L[ys, xs] = np.arange(len(ys)); j = L[h.ys, h.xs]
        falta = j < 0
        if falta.any():
            lleno = distance_transform_edt(L < 0, return_distances=False, return_indices=True)
            j[falta] = L[lleno[0][h.ys[falta], h.xs[falta]], lleno[1][h.ys[falta], h.xs[falta]]]
        h.tl = h.tri[tl[j]]; h.Bl = Bl[j]
        M = np.ones((H, W), bool); M[h.ys, h.xs] = False
        h.relleno = distance_transform_edt(M, return_distances=False, return_indices=True).astype(np.int16)
        h.C = h.lleva(C).astype(np.float32); h.NC = h.lleva(normales(C, Q1)).astype(np.float32)
        r[nom] = h
    with open(f, "wb") as h: pickle.dump(r, h, 4)
    return r


def _lleva(h, x): return np.einsum("ij,ij...->i...", h.B, x[h.vt])
def _lleva_l(h, x): return np.einsum("ij,ij...->i...", h.Bl, x[h.tl])
def _imagen(h, x):
    im = np.zeros((h.H, h.W) + x.shape[1:], np.float32); im[h.ys, h.xs] = x
    return im[h.relleno[0], h.relleno[1]]
def _mascara(h, nom, k):
    """Máscaras libres de MPFB (CC0), que vienen en las UV originales."""
    im = np.asarray(Image.open(os.path.join(BASE, "mascaras", f"mpfb_{nom}.jpg")).convert("L")).astype(np.float32) / 255
    return im
Hoja.lleva = _lleva; Hoja.lleva_l = _lleva_l; Hoja.imagen = _imagen


# ------------------------------------------------------------------ ruido
def ruido(p, tam, semilla=0, octavas=1):
    """El ruido sobre el cuerpo patrón es igual para todos: se calcula una vez y se guarda."""
    if len(p) < 100000: return _ruido(p, tam, semilla, octavas)
    k = hashlib.md5(repr((len(p), p[::9973].tobytes(), np.asarray(tam).tolist(), semilla, octavas)).encode()).hexdigest()
    d = os.path.join(BASE, "_ruido"); f = os.path.join(d, k + ".npy"); os.makedirs(d, exist_ok=True)
    if os.path.exists(f): return np.load(f).astype(np.float32)
    r = _ruido(p, tam, semilla, octavas); t = f + str(os.getpid()) + ".npy"; np.save(t, r.astype(np.float16)); os.replace(t, f)
    return r


def _ruido(p, tam, semilla=0, octavas=1):
    """Ruido suave -1..1 en 3D. tam en metros (número o por eje)."""
    r = 0; amp = 1; tot = 0
    for o in range(octavas):
        q = p / np.asarray(tam, float) * 2 ** o + 100 + 17.3 * o; i = np.floor(q).astype(np.int64); f = (q - i).astype(np.float32); f = f * f * (3 - 2 * f)
        x = 0
        for a in range(8):
            d = np.array([a & 1, a >> 1 & 1, a >> 2 & 1]); j = i + d
            h = (j[:, 0] * 73856093 ^ j[:, 1] * 19349663 ^ j[:, 2] * 83492791 ^ (semilla * 2654435 + o * 977)) & 0x7fffffff
            h = (h * 1103515245 + 12345) & 0x7fffffff; h ^= h >> 13; h = (h * 1597334677) & 0x7fffffff
            w = np.where(d, f, 1 - f).prod(1)
            x = x + w * ((h >> 7 & 0xffff) / 32767.5 - 1).astype(np.float32)
        r = r + x * amp; tot += amp; amp *= .5
    return r / tot * 1.4


def linea(C, pts, ancho, onda=.0, semilla=0):
    """Cercanía 0..1 de cada punto a una línea dibujada de frente (x, y) sobre la cara patrón."""
    q = np.array(pts, float); g = .006 + ancho * 3; r = np.zeros(len(C), np.float32)
    ce = np.where(((C[:, :2] > q.min(0) - g) & (C[:, :2] < q.max(0) + g)).all(1))[0]
    if not len(ce): return r
    C = C[ce]; xy = C[:, :2].astype(np.float32).copy()
    if onda: xy += np.c_[_ruido(C, .008, 50 + semilla), _ruido(C, .008, 60 + semilla)] * onda
    p = np.array(pts, float); d = np.full(len(C), 9., np.float32); fin = np.ones(len(C), np.float32); n = len(p) - 1
    for k in range(n):
        a, b = p[k], p[k + 1]; ab = b - a; t = np.clip(((xy - a) @ ab) / (ab @ ab), 0, 1)
        e = np.hypot(*(xy - a - t[:, None] * ab).T); m = e < d; d[m] = e[m]
        fin[m] = np.sin(np.clip((k + t[m]) / n, 0, 1) * np.pi) ** .5
    r[ce] = np.exp(-(d / ancho) ** 2) * fin
    return r


def bola(C, c, r): return np.exp(-(((C - np.array(c)) / np.array(r)) ** 2).sum(1)).astype(np.float32)
def lados(C, c, r): return bola(C, c, r) + bola(C, (-c[0], c[1], c[2]), r)
def mezcla(a, b, m): return a + (np.asarray(b, np.float32) - a) * m[:, None]


# ------------------------------------------------------------------ pintura
BASE_PIEL = np.array([.859, .631, .471], np.float32)      # #dba178: la piel del juego; los tonos se sacan por proporción


def de_mascara(S, nom):
    im = _mascara(None, nom, 0); uv = np.zeros((NC, 2))
    for f in GRUPOS["body"]:
        for a, b in zip(CARAS[f], CARAUV[f]): uv[a] = UV[b]
    return S @ im[((1 - uv[:, 1]) * 2047).astype(int), (uv[:, 0] * 2047).astype(int)]


def pintar(h, nom, S, rec):
    """Devuelve color (n,3), altura en metros (n), brillo/aspereza (n). rec: receta de la piel."""
    C = h.C; x, y, z = C.T; ax = np.abs(x); N = h.NC
    hombre = rec.get("hombre", True); grasa = rec.get("grasa", 0.); viejo = rec.get("viejo", .5); flaco = rec.get("flaco", 0.)
    n1, n2, n3 = ruido(C, .09, 1, 2), ruido(C, .028, 2, 2), ruido(C, .009, 3, 2)
    n4 = ruido(C, .0022, 4)
    col = np.repeat(BASE_PIEL[None], len(C), 0).copy()
    col = mezcla(col, (.80, .50, .385), np.clip(n1 * .30 + n3 * .10 + .04, 0, .5))
    col = mezcla(col, (.885, .70, .50), np.clip(-n1 * .30 + n2 * .16, 0, .5))
    col = mezcla(col, (.70, .48, .36), np.clip(n2 * n3 * .5, 0, .3))
    col *= (1 + n4 * .025 + n3 * .02)[:, None]
    alt = np.zeros(len(C), np.float32); rug = np.full(len(C), .56, np.float32)
    cara = escalon(y, 1.50, 1.54)
    rojo = np.array([.80, .40, .31], np.float32)
    if nom == "cabeza":
        r = rec.get("rojo", .6)
        col = mezcla(col, rojo, np.clip(r * (.75 * bola(C, (0, 1.597, -.176), (.020, .016, .03)) + .50 * lados(C, (.048, 1.595, -.13), (.024, .022, .05))
            + .28 * bola(C, (0, 1.538, -.15), (.022, .012, .04)) + .35 * bola(C, (0, 1.60, -.16), (.032, .02, .04))) * (1 + n3 * .5 + n2 * .4), 0, .7))
        ore = h.lleva(de_mascara(S, "ears")); col = mezcla(col, rojo, np.clip(ore, 0, 1) * .38 * (1 + n2 * .4))
        # venitas rotas en la nariz y los cachetes
        ven = np.clip(1 - np.abs(ruido(C, .0065, 21, 2)) * 9, 0, 1) * (bola(C, (0, 1.60, -.165), (.022, .015, .03)) + lados(C, (.045, 1.592, -.13), (.018, .016, .05)) * .7)
        col = mezcla(col, (.68, .24, .22), ven * .45 * r)
        # ojeras: violáceas abajo, marrones arriba
        oj = rec.get("ojeras", .6)
        ab = lados(C, (.029, 1.622, -.15), (.021, .0085, .05)); ar = lados(C, (.031, 1.650, -.15), (.022, .008, .05)); ri = lados(C, (.014, 1.634, -.145), (.007, .012, .04))
        col = mezcla(col, (.53, .33, .34), np.clip(ab * .62 * oj * (1 + n3 * .3), 0, 1)); col = mezcla(col, (.60, .38, .31), np.clip(ar * .42 * oj + ri * .4 * oj, 0, 1))
        par = h.lleva(de_mascara(S, "eyelids")); col = mezcla(col, (.70, .42, .36), np.clip(par, 0, 1) * .40)
        # borde de los párpados
        for s in (1, -1): col = mezcla(col, (.62, .30, .27), bola(C, (s * .0155, 1.6365, -.143), (.0035, .003, .012)) * .8)
        # labios
        lab = np.clip(h.lleva(de_mascara(S, "lips")), 0, 1); lab = escalon(lab + n3 * .06, .25, .75)
        h.lab = lab; col = mezcla(col, np.array(rec.get("color_labios", (.70, .40, .345))) * (1 + .10 * n2[:, None]), lab * rec.get("labios", .72))
        arr = np.sin(x / .00125 + n3 * 1.6) * .5 + .5; alt -= lab * arr ** 3 * .00022; col *= (1 - lab * arr ** 3 * .13)[:, None]; rug -= lab * .14
        boca = linea(C, [(-.026, 1.5660), (-.012, 1.5675), (0, 1.5668), (.012, 1.5675), (.026, 1.5660)], .0013); col *= (1 - .45 * boca * (z < -.10))[:, None]
        # arrugas
        frente = z < -.085
        A = rec.get("arrugas", viejo)
        def surco(p, prof, an=.0011, s=0, osc=.16, dos=True):
            nonlocal alt, col
            for e in ((1, -1) if dos else (1,)):
                m = linea(C, [(e * a, b) for a, b in p], an * 1.7, .0030, s + (e < 0) * 7) * frente
                alt = alt - m * prof * .85 * A; col = col * (1 - osc * .6 * A * m)[:, None]
                an2 = an * 4.5; alt = alt + linea(C, [(e * a, b) for a, b in p], an2, .0022, s + (e < 0) * 7) * frente * prof * .35 * A
        for i, yy in enumerate((1.6795, 1.6905, 1.7015, 1.712)):
            surco([(-.046 + i * .003, yy - .003), (-.024, yy + .0015), (0, yy - .001), (.022, yy + .002), (.047 - i * .003, yy - .003)], .0010 - i * .00015, .0012, i, dos=False)
        surco([(.0062, 1.6545), (.0072, 1.664), (.0058, 1.673)], .0009, s=9)
        for i, (a, b) in enumerate((((.0475, 1.6405), (.063, 1.651)), ((.049, 1.6365), (.066, 1.638)), ((.0475, 1.6325), (.062, 1.624)), ((.046, 1.629), (.056, 1.615)))): surco([a, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 - .0006), b], .0006, .0009, 12 + i)
        surco([(.0145, 1.6285), (.022, 1.6215), (.033, 1.6185), (.045, 1.6235)], .0009, .0013, 17); surco([(.017, 1.630), (.027, 1.6262), (.040, 1.6275)], .0005, .0009, 18)
        surco([(.0165, 1.606), (.0245, 1.596), (.031, 1.581), (.0345, 1.563)], .0012, .0017, 19); surco([(.0275, 1.5635), (.0305, 1.554), (.030, 1.543)], .0009, .0013, 20)
        surco([(-.014, 1.5475), (0, 1.5495), (.014, 1.5475)], .0008, .0016, 22, dos=False)
        for i in range(7):
            u = -.0195 + i * .0065; surco([(u, 1.5785), (u * 1.05, 1.584)], .00045 * (viejo > .4), .0008, 30 + i, dos=False)
        # barba de unos días y cuero cabelludo
        barba = escalon(1.606 + .015 * ax / .07 - y + n3 * .004 + n2 * .004, -.010, .018) * escalon(-z + n2 * .005, .012, .062) * escalon(y + n2 * .010 + n3 * .005, 1.508, 1.582) ** 1.3 * (1 - lab) * (1 - np.clip(ore, 0, 1))
        barba *= 1 - .9 * escalon(y + n3 * .003, 1.566, 1.592) * escalon(ax, .026, .042) * escalon(.071 - ax, -.006, .010)      # cachete limpio
        barba *= 1 - escalon(y, 1.590, 1.596) * (ax < .05)
        h.barba = barba
        if hombre:
            sb = rec.get("sombra_barba", .5); col = mezcla(col, (.52, .45, .42), np.clip(barba * sb * .50 * (1 + n2 * .35 + n3 * .15), 0, .8))
        casco = escalon(y - (1.712 - .9 * np.maximum(z + .115, 0)), 0, .02) * escalon(y, 1.55, 1.58) * escalon(z, -.16, -.10)
        casco = np.maximum(casco, escalon(z, -.012, .012) * escalon(y + n2 * .008, 1.545, 1.605)) * (1 - np.clip(ore, 0, 1)); h.casco = casco
        col = mezcla(col, (.56, .43, .36), casco * .20 * rec.get("rapado", .6))
        # poros y grasitud de la frente y la nariz
        zt = bola(C, (0, 1.60, -.17), (.026, .022, .05)) + bola(C, (0, 1.69, -.15), (.045, .025, .05)) * .8 + lados(C, (.035, 1.60, -.14), (.022, .02, .05)) * .6
        rug -= np.clip(zt, 0, 1) * .17; rug += barba * .05
        por = escalon(ruido(C, .0021, 41), .45, 1.0); alt -= por * (.00007 + .00013 * np.clip(zt, 0, 1)); col *= (1 - por * .09 * np.clip(zt, 0, 1))[:, None]
        # boca por dentro y huecos de los ojos
        den = np.clip(h.lleva(de_mascara(S, "inside-mouth")), 0, 1); col = mezcla(col, (.36, .13, .12), den)
        cuello = escalon(1.535 - y, 0, .02)
    else:
        cuello = escalon(y, 1.42, 1.47)
        # marca de la remera: el torso va más pálido que lo que ve el sol
        manga = .262 + .012 * n2; pal = escalon(manga - ax, -.006, .010) * escalon(1.445 + .03 * n2 * .3 - y + .10 * ax, -.004, .012) * escalon(y, .62, .64)
        pie = escalon(.115 - y, -.01, .02); pal = np.maximum(pal, pie)
        col = mezcla(col, (.905, .705, .565), pal * .42); col = mezcla(col, rojo, (1 - pal) * escalon(y, 1.25, 1.35) * escalon(.24 - ax, 0, .03) * .16)
        for c, rr, k in (((.150, .515, -.075), (.05, .05, .06), .33), ((.355, 1.208, .02), (.05, .05, .05), .30), ((.20, .02, -.16), (.06, .03, .05), .30), ((.196, .05, .05), (.04, .04, .03), .30)):
            col = mezcla(col, rojo, np.clip(lados(C, c, rr) * k * (1 + n2 * .6), 0, .6))
        for n_, c_ in (("toenails", (.86, .70, .58)), ("fingernails", (.88, .67, .57))):
            u = escalon(h.lleva(de_mascara(S, n_)), .3, .6); col = mezcla(col, c_, u * .8); rug -= u * .2
        # rodillas arrugadas
        ro = lados(C, (.150, .515, -.08), (.042, .045, .05)); alt -= ro * np.clip(1 - np.abs(ruido(C, (.03, .007, .03), 44, 2)) * 5, 0, 1) * .0007
        # venas de las piernas
        ven = np.clip(1 - np.abs(ruido(C, (.035, .07, .035), 45, 2) + n3 * .05) * 16, 0, 1) * escalon(.82 - y, 0, .1) * escalon(n1, -.2, .4)
        col = mezcla(col, (.52, .50, .52), ven * (.10 + .20 * viejo + .12 * flaco)); alt += ven * .0005 * (viejo * .6 + flaco * .5)
        if grasa:
            vi = escalon(1.09 - y, 0, .05) * escalon(y, .86, .90) * escalon(ax, .05, .09) * (z < .03) + lados(C, (.155, .82, .02), (.07, .10, .12)) * .8 + lados(C, (.20, 1.33, -.06), (.05, .06, .06)) * .7
            es = escalon(ruido(C + n2[:, None] * .004, (.0075, .06, .0075), 46), .42, .8) * np.clip(vi, 0, 1)
            col = mezcla(col, (.86, .55, .47), es * .55 * grasa); alt -= es * .0006 * grasa; rug -= es * .1
            ce = lados(C, (.13, .75, .06), (.11, .19, .11)) + lados(C, (.09, .90, .10), (.10, .10, .09)); alt += np.clip(ce, 0, 1) * (ruido(C, .024, 47, 2)) * .0016 * grasa
            alt += escalon(.18 - ax, 0, .1) * escalon(y, .9, 1.0) * escalon(1.3 - y, 0, .1) * ruido(C, .035, 48, 2) * .0010 * grasa
        alt += ruido(C, (.0035, .0035, .0035), 49, 2) * .00010
    # pliegues del cuello: pocos, blandos y cortados
    yy = y - .20 * np.abs(z + .02) + n1 * .006 + n2 * .0025
    for i, (h0, k) in enumerate(((1.488, 1.), (1.470, .7), (1.453, .5))):
        co = np.clip(escalon(ruido(C, .035, 60 + i, 2), -.35, .25) * 1.0, 0, 1) * escalon(.095 - ax, 0, .03)
        m = np.exp(-((yy - h0) / .0017) ** 2) * co * k; alt -= m * .0007 * (.3 + viejo); col *= (1 - m * .06)[:, None]
    # lunares y pecas
    g = np.random.RandomState(rec.get("semilla", 3)); cand = C[g.randint(0, len(C), rec.get("lunares", 26 if nom == "cuerpo" else 7))]
    for k, c in enumerate(cand):
        if nom == "cabeza" and (c[2] > -.02 or abs(c[1] - 1.567) < .012 or c[1] < 1.52): continue
        if nom == "cuerpo" and c[1] > 1.47: continue
        rr = g.uniform(.0010, .0024) * (1.0 if nom == "cabeza" else 1.3); d = np.sqrt(((C - c) ** 2).sum(1)); m = escalon(rr - d + n4 * .0003, -.0004, .0004)
        col = mezcla(col, (.36, .21, .15), m * g.uniform(.55, .9)); alt += np.clip(1 - d / rr / 1.3, 0, 1) * .0005 * (g.rand() < .4)
    pw = C + np.stack([n4, ruido(C, .0024, 57), ruido(C, .0024, 58)], 1) * .0011
    pe = escalon(ruido(pw, .0046, 56, 2), .62, .92) * (.35 + .65 * escalon(n1, 0, .5)); col = mezcla(col, (.63, .41, .28), pe * rec.get("pecas", .3))
    # textura fina de la piel en todos lados
    alt += n4 * .00004
    return np.clip(col, 0, 1), alt, np.clip(rug + n3 * .04, .2, .9)


def pelitos(h, col, alt, mascara, n, largo, ancho, color, semilla, V, fuerza=.8, caida=(0, -1, 0)):
    """Pelitos sueltos dibujados sobre la piel, siguiendo la caída."""
    g = np.random.RandomState(semilla); p = mascara / max(mascara.sum(), 1e-9); idx = g.choice(len(p), n, p=p)
    Pu, Pv = h.Pu[idx], h.Pv[idx]; E = 2
    im = Image.new("L", (h.W * E, h.H * E), 0); d = ImageDraw.Draw(im)
    dd = np.asarray(caida, float) + g.normal(0, .45, (n, 3))
    a = (Pu * dd).sum(1) / (Pu ** 2).sum(1); b = (Pv * dd).sum(1) / (Pv ** 2).sum(1); ln = largo * g.uniform(.5, 1.2, n); cur = g.normal(0, .35, n)
    for k in range(n):
        x0, y0 = h.xs[idx[k]], h.ys[idx[k]]; dx, dy = a[k] * h.W * ln[k], b[k] * h.H * ln[k]; q = []
        if abs(dx) + abs(dy) > 90: continue
        for t in (0, .33, .66, 1): q.append(((x0 + dx * t - dy * cur[k] * t * t) * E, (y0 + dy * t + dx * cur[k] * t * t) * E))
        d.line(q, fill=int(255 * g.uniform(.5, 1)), width=ancho)
    m = np.asarray(im.resize((h.W, h.H), Image.BOX)).astype(np.float32)[h.ys, h.xs] / 255
    return mezcla(col, color, np.clip(m * fuerza, 0, 1)), alt + m * .00015


# ------------------------------------------------------------------ sombra propia
def sombra(v, n, puntos, alcance=.10, dirs=72, celda=.004):
    """Cuánto cielo ve cada vértice (1 = todo), mirando solo lo cercano."""
    g = np.random.RandomState(2); k = np.arange(dirs) + .5; f = np.arccos(1 - 2 * k / dirs); t = np.pi * (1 + 5 ** .5) * k
    D = np.c_[np.cos(t) * np.sin(f), np.cos(f), np.sin(t) * np.sin(f)]; ve = np.zeros(len(v)); tot = np.zeros(len(v))
    for d in D:
        a = np.cross(d, (0, 1, 0) if abs(d[1]) < .9 else (1, 0, 0)); a /= np.linalg.norm(a); b = np.cross(d, a); R = np.c_[a, b, d]
        p = puntos @ R; q = v @ R; o = np.minimum(p[:, :2].min(0), q[:, :2].min(0)); T = int(((np.maximum(p[:, :2].max(0), q[:, :2].max(0)) - o) / celda).max()) + 2
        ip = ((p[:, :2] - o) / celda).astype(int); iq = ((q[:, :2] - o) / celda).astype(int); cl = ip[:, 0] * T + ip[:, 1]
        w = np.clip(n @ d, 0, 1); u = w > 0; cq = iq[:, 0] * T + iq[:, 1]
        # lo más cercano por delante de cada vértice: se ordena por celda y profundidad
        cla = cl * 1000.0 + (p[:, 2] - p[:, 2].min()) * 100; orden = np.sort(cla); z0 = p[:, 2].min()
        j = np.searchsorted(orden, cq * 1000.0 + (q[:, 2] + .007 / np.maximum(w, .25) - z0) * 100); j2 = np.minimum(j, len(orden) - 1)
        dist = orden[j2] - (cq * 1000.0 + (q[:, 2] - z0) * 100); tapa = (dist > 0) & (dist < alcance * 100) & (j < len(orden))
        ve += w * (1 - tapa * (1 - np.clip(dist / 100 / alcance, 0, 1) ** 2)); tot += w
    return ve / np.maximum(tot, 1e-6)


# ------------------------------------------------------------------ todo junto
def tangentes(p, n, uv, tri):
    e1, e2 = p[tri[:, 1]] - p[tri[:, 0]], p[tri[:, 2]] - p[tri[:, 0]]; d1, d2 = uv[tri[:, 1]] - uv[tri[:, 0]], uv[tri[:, 2]] - uv[tri[:, 0]]
    r = d1[:, 0] * d2[:, 1] - d2[:, 0] * d1[:, 1]; r = np.where(np.abs(r) < 1e-12, 1e-12, r)
    T = (e1 * d2[:, 1:2] - e2 * d1[:, 1:2]) / r[:, None]; B = (e2 * d1[:, 0:1] - e1 * d2[:, 0:1]) / r[:, None]
    t, b = np.zeros_like(p), np.zeros_like(p); ar = np.linalg.norm(np.cross(e1, e2), axis=1)[:, None]
    nor = lambda q: q / np.maximum(np.linalg.norm(q, axis=1, keepdims=True), 1e-12)
    for j in range(3): np.add.at(t, tri[:, j], nor(T) * ar); np.add.at(b, tri[:, j], nor(B) * ar)
    t = nor(t - n * (t * n).sum(1, keepdims=True)); s = np.where((np.cross(n, t) * b).sum(1) < 0, -1., 1.)
    return np.c_[t, s]


def preparar(h, v):
    """Derivadas de la superficie en cada texel (para pasar alturas a relieve)."""
    a, b, c = (v[h.vt[:, j]] for j in range(3)); d1, d2 = h.ut[:, 1] - h.ut[:, 0], h.ut[:, 2] - h.ut[:, 0]
    r = d1[:, 0] * d2[:, 1] - d2[:, 0] * d1[:, 1]; r = np.where(np.abs(r) < 1e-12, 1e-12, r)[:, None]
    h.Pu = ((b - a) * d2[:, 1:2] - (c - a) * d1[:, 1:2]) / r; h.Pv = ((c - a) * d1[:, 0:1] - (b - a) * d2[:, 0:1]) / r


def relieve(h, v, nf, nl, tl, alt):
    """Mapa normal: del cuerpo fino esculpido + alturas pintadas, a la malla liviana."""
    n = h.lleva(nf); n /= np.linalg.norm(n, axis=1, keepdims=True)
    A = h.imagen(alt); du = np.gradient(A, axis=1)[h.ys, h.xs] * h.W; dv = np.gradient(A, axis=0)[h.ys, h.xs] * h.H
    # gradiente en el espacio con la base dual de (Pu, Pv)
    g11, g12, g22 = (h.Pu ** 2).sum(1), (h.Pu * h.Pv).sum(1), (h.Pv ** 2).sum(1); det = g11 * g22 - g12 ** 2; det = np.where(det < 1e-12, 1e-12, det)
    gu, gv = (g22 * du - g12 * dv) / det, (g11 * dv - g12 * du) / det; g = h.Pu * gu[:, None] + h.Pv * gv[:, None]
    m = np.linalg.norm(g, axis=1, keepdims=True); g *= np.minimum(1, 1.2 / np.maximum(m, 1e-9)); n = n - g; n /= np.linalg.norm(n, axis=1, keepdims=True)
    N = h.lleva_l(nl); N /= np.linalg.norm(N, axis=1, keepdims=True); T = h.lleva_l(tl[:, :3]); T /= np.maximum(np.linalg.norm(T, axis=1, keepdims=True), 1e-9)
    s = np.sign(tl[h.tl[:, 0], 3]); B = np.cross(N, T) * s[:, None]
    M = np.stack([T, B, N], 2); k = np.linalg.solve(M + np.eye(3) * 1e-6, n[..., None])[..., 0]; k[:, 2] = np.maximum(k[:, 2], .05); k /= np.linalg.norm(k, axis=1, keepdims=True)
    return k


def hacer(nombre, v, Q1, S, rec, salida, solo=None, reducir=1):
    """v: malla fina ya esculpida. Escribe las texturas y devuelve las mallas livianas por hoja."""
    H = hojas(S, Q1); nf = normales(v, Q1); r = {}; NL = nf
    g = np.random.RandomState(0); pts = []
    for h in H.values():
        i = g.randint(0, len(h.ys), 350000); pts.append(np.einsum("ij,ij...->i...", h.B[i], v[h.vt[i]]))
    ao = sombra(v, nf, np.concatenate(pts)); ao = .5 * ao + .5 * (rec["_M"] @ ao) if "_M" in rec else ao
    for nom, h in H.items():
        if solo and nom != solo: continue
        p, nl = v[h.orig], NL[h.orig]; tl = tangentes(p, nl, h.uv, h.tri); preparar(h, v)
        col, alt, rug = pintar(h, nom, S, rec); C = h.C; ax = np.abs(C[:, 0])
        pelo = rec.get("vello", 0.); cp = rec.get("color_vello", (.20, .13, .10))
        if nom == "cuerpo":
            if pelo:
                pecho = lados(C, (.055, 1.32, -.12), (.075, .075, .07)) + bola(C, (0, 1.28, -.12), (.03, .10, .07)); linea_p = bola(C, (0, 1.02, -.12), (.022, .11, .08)) * 1.1
                col, alt = pelitos(h, col, alt, np.clip(pecho + linea_p, 0, 1) ** 1.4 * (h.NC[:, 2] < -.1), int(3400 * pelo), .015, 2, cp, 5, v, .55)
                pier = escalon(.80 - C[:, 1], 0, .12) * escalon(C[:, 1], .09, .16); col, alt = pelitos(h, col, alt, pier, int(6500 * pelo), .012, 1, cp, 6, v, .62)
                col, alt = pelitos(h, col, alt, lados(C, (.30, 1.27, -.01), (.05, .06, .06)), int(600 * pelo), .010, 1, cp, 7, v, .4, (1, -1, 0))
            ropa_interior(h, dict(rec, _S=S), col, alt, rug)
            # hacia el corte del codo queda del tono parejo del antebrazo de siempre
            co, ma = np.array([.355, 1.208, -.019]), np.array([.488, 1.082, -.207]); e = ma - co; e /= np.linalg.norm(e)
            s_ = ((np.c_[ax, C[:, 1:]] - co) @ e); u = escalon(s_, -.045, .025) * (ax > .30); col = mezcla(col, BASE_PIEL, u); alt = alt * (1 - u)
        elif rec.get("hombre", True):
            sb = rec.get("sombra_barba", .5); cb = np.array(rec.get("color_barba", (.20, .16, .15)))
            col, alt = pelitos(h, col, alt, h.barba, int(21000 * sb), .0032, 2, cb, 8, v, .62, (0, -1, -.3))
            col, alt = pelitos(h, col, alt, h.casco, int(30000 * rec.get("rapado", .6)), .0030, 2, cb, 9, v, .42, (0, -.6, .8))
        a = np.clip(h.lleva(ao), 0, 1); a = np.clip((a - .12) / .80, 0, 1) ** 1.15
        if hasattr(h, "lab"): a = a + (1 - a) * .6 * h.lab      # los labios se rozan solos: no son una mancha oscura
        # en los pliegues la piel se ve más roja y oscura, no gris
        col = col * (1 - (1 - a)[:, None] * np.array([.28, .42, .46]) * .75)
        k = relieve(h, v, nf, nl, tl, alt); os.makedirs(salida, exist_ok=True)
        def guardar(x, suf):
            im = Image.fromarray((np.clip(h.imagen(x), 0, 1) * 255 + .5).astype(np.uint8))
            if suf == "orm": im = im.resize((h.W // 2, h.H // 2), Image.BOX)
            im.save(os.path.join(salida, f"{nombre}_{nom}_{suf}.png"))
        guardar(col, "color"); guardar(k * [.5, .5, .5] + .5, "normal"); guardar(np.c_[a, rug, np.zeros_like(a)], "orm")
        r[nom] = dict(v=p, n=nl, t=tl, uv=h.uv, tri=h.tri, orig=h.orig)
    return r


def ropa_interior(h, rec, col, alt, rug):
    """Pintada y lisa: nadie se queda nunca sin nada."""
    C = h.C; x, y, z = C.T; ax = np.abs(x)
    c = np.array(rec.get("calzon", (.36, .39, .45)), np.float32); hombre = rec.get("hombre", True)
    ar = 1.005; baj = .775 if hombre else .86 - 0 * ax
    borde = lambda m: escalon(m, -.0012, .0012)
    m = borde(ar - y + .02 * escalon(z, -.05, .05)) * borde(y - (baj if hombre else (.835 + .42 * np.clip(ax - .05, 0, .2)))) * (ax < .30)
    cint = borde(ar - y + .02 * escalon(z, -.05, .05)) * borde(y - ar + .032 - .02 * escalon(z, -.05, .05)) * (ax < .30)
    if not hombre:
        # musculosa cerrada: del calzón a los hombros, con escote redondo y sisa
        w = rec["_S"] @ pesos()[:NC]; br = sum(w[:, i] for i, n_ in enumerate(HUESOS) if n_.startswith(("Hombro", "Codo")))
        sisa = h.lleva(rec["_M"] @ (rec["_M"] @ br) if "_M" in rec else br)
        esc = 1.392 + .030 * escalon(z, -.09, .0) + np.clip(ax - .02, 0, .2) ** 2 * 11
        rem = borde(esc - y) * escalon(.30 - sisa, -.02, .02) * borde(y - ar + .03) * borde(.215 - ax); m = np.maximum(m, rem); cint = cint * 0
    trama = np.sin(y / .0016 * np.pi) * .5; n = ruido(C, .02, 70, 2)
    col[:] = mezcla(col, c * (1 + n[:, None] * .06 + trama[:, None] * .05), m); col[:] = mezcla(col, c * 1.45, cint * .8 * m)
    alt *= 1 - m; alt += m * (.0012 + ruido(C, (.02, .05, .02), 71, 2) * .0010) + cint * .0006; rug += (.85 - rug) * m
