"""Ropa simulada: maniquí (campo de distancia del cuerpo), moldes planos cosidos, tela (XPBD con numba) y vista previa.
Lo usan ropa_torso.py, ropa_piernas.py y calzado.py. Coordenadas del juego (ver LEEME.md).

Idea: cada prenda es como una de verdad. Se dibujan los MOLDES planos (delantera, espalda, mangas) con las medidas de
cada cuerpo, se cosen, y la tela cae con gravedad y choque contra el cuerpo. Todos los cuerpos usan la misma cantidad de
filas y columnas: por eso la UV (el molde del neutro) y la textura son las mismas para los seis."""
import os, sys, time
os.environ.setdefault("NUMBA_NUM_THREADS", "2")      # con más hilos esta versión de numba se cae
import numpy as np
from numba import njit, prange
from scipy.spatial import cKDTree
from scipy import ndimage as nd
AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.dirname(AQUI))
from comun import piezas as P

CACHE = os.environ.get("ROPA_CACHE", "/private/tmp/ropa_cache"); os.makedirs(CACHE, exist_ok=True)
H = {n: i for i, n in enumerate(P.HUESOS)}
PADRE = dict(Tronco="Cadera", Pecho="Tronco", Cabeza="Pecho", HombroIzq="Pecho", CodoIzq="HombroIzq", HombroDer="Pecho", CodoDer="HombroDer",
             MusloIzq="Cadera", RodillaIzq="MusloIzq", MusloDer="Cadera", RodillaDer="MusloDer")


def suave(a, b, x): t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


# ------------------------------------------------------------------ campos de distancia
class Campo:
    """Distancia con signo en una grilla (negativo = adentro)."""
    def __init__(s, o, paso, g): s.o, s.paso, s.g = np.asarray(o, np.float64), float(paso), np.ascontiguousarray(g, np.float32)
    def __call__(s, p): p = np.asarray(p, float); return _leer(s.g, s.o, s.paso, p.reshape(-1, 3)).reshape(p.shape[:-1])
    def grad(s, p, e=.004):
        G = np.stack([s(p + d) - s(p - d) for d in np.eye(3) * e], -1); return G / np.maximum(np.linalg.norm(G, axis=-1, keepdims=True), 1e-9)
    def ejes(s): return [s.o[k] + s.paso * np.arange(s.g.shape[k]) for k in range(3)]
    def con(s, g): return Campo(s.o, s.paso, g)


@njit(cache=True)
def _tri(g, o, h, x, y, z):
    fx = min(max((x - o[0]) / h, 0.), g.shape[0] - 1.001); fy = min(max((y - o[1]) / h, 0.), g.shape[1] - 1.001); fz = min(max((z - o[2]) / h, 0.), g.shape[2] - 1.001)
    i = int(fx); j = int(fy); k = int(fz); a = fx - i; b = fy - j; c = fz - k
    return (((g[i, j, k] * (1 - c) + g[i, j, k + 1] * c) * (1 - b) + (g[i, j + 1, k] * (1 - c) + g[i, j + 1, k + 1] * c) * b) * (1 - a)
            + ((g[i + 1, j, k] * (1 - c) + g[i + 1, j, k + 1] * c) * (1 - b) + (g[i + 1, j + 1, k] * (1 - c) + g[i + 1, j + 1, k + 1] * c) * b) * a)


@njit(cache=True, parallel=True)
def _leer(g, o, h, p):
    r = np.empty(len(p))
    for q in prange(len(p)): r[q] = _tri(g, o, h, p[q, 0], p[q, 1], p[q, 2])
    return r


def normales(v, tri):
    f = np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]]); n = np.zeros_like(v)
    for k in range(3): np.add.at(n, tri[:, k], f)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)


def campo_de_malla(v, n, tri, o, paso, forma, detalle=5):
    """Campo exacto-ish: punto más cercano entre muestras densas de los triángulos; signo por la normal."""
    g = [(i / detalle, j / detalle, 1 - (i + j) / detalle) for i in range(detalle + 1) for j in range(detalle + 1 - i)]
    q = np.concatenate([v[tri[:, 0]] * a + v[tri[:, 1]] * b + v[tri[:, 2]] * c for a, b, c in g]); m = np.concatenate([n[tri[:, 0]] * a + n[tri[:, 1]] * b + n[tri[:, 2]] * c for a, b, c in g])
    m /= np.maximum(np.linalg.norm(m, axis=1, keepdims=True), 1e-9)
    ej = [o[k] + paso * np.arange(forma[k]) for k in range(3)]; X = np.stack(np.meshgrid(*ej, indexing="ij"), -1).reshape(-1, 3)
    d, i = cKDTree(q[::1]).query(X, 1, workers=-1); s = ((X - q[i]) * m[i]).sum(1)
    plano = np.where(d < paso * 1.5, s, d * np.where(s < 0, -1, 1)); return plano.reshape(forma).astype(np.float32), i.reshape(forma), q


def cerrar(sdf, paso, r):
    """Envolvente: tapa los huecos más angostos que 2r (entre pechos, pliegues, ombligo), sin inflar lo de afuera."""
    fuera = nd.distance_transform_edt(sdf < r) * paso; c = r - fuera
    return np.minimum(sdf, np.where(sdf < r, c, sdf))


class Maniqui:
    PASO = .006
    def __init__(s, nombre):
        s.nombre = nombre; c = P.cuerpo(nombre); s.c = c; s.v, s.W, s.art, s.col = c["v"].astype(float), c["W"], c["art"], c["col"]
        s.tri = np.concatenate([c["tri"], c["manos"]]); s.n = c["n"].astype(float); f = os.path.join(CACHE, nombre + ".npz")
        s.brazo = s.W[:, [H[a + l] for a in ("Hombro", "Codo") for l in ("Izq", "Der")]].sum(1); s.pierna = s.W[:, [H[a + l] for a in ("Muslo", "Rodilla") for l in ("Izq", "Der")]].sum(1)
        if not os.path.exists(f):
            t0 = time.time(); o = np.array([-.48, -.03, -.46]); forma = (161, 281, 131)
            g, i, q = campo_de_malla(s.v, s.n, s.tri, o, s.PASO, forma); nv = len(s.tri)
            esb = s.brazo[s.tri].mean(1) > .5; clase = np.tile(esb, len(q) // nv)[i]
            tor = np.where(clase & (g < 0), 1., g); tor = np.where(tor < 0, g, nd.distance_transform_edt(~((g < 0) & ~clase)) * s.PASO - s.PASO * .5)
            tor = np.where((g < .02) & ~clase, g, tor)
            bra = np.where((g < 0) & clase, g, nd.distance_transform_edt(~((g < 0) & clase)) * s.PASO - s.PASO * .5); bra = np.where((g < .02) & clase, g, bra)
            np.savez(f, o=o, g=g, tor=tor.astype(np.float32), bra=bra.astype(np.float32)); print("campo", nombre, round(time.time() - t0, 1), flush=True)
        d = np.load(f); s.o = d["o"]; s.cuerpo, s.torso_exacto, s.brazos = (Campo(s.o, s.PASO, d[k]) for k in ("g", "tor", "bra"))

    def torso(s, r=.045, desde=None):
        """Torso sin brazos con huecos tapados; cerca de los hombros y el cuello, la forma exacta."""
        g = cerrar(s.torso_exacto.g, s.PASO, r); g = nd.gaussian_filter(g, 1.0); y = s.cuerpo.ejes()[1]; a = s.art["HombroDer"][1]
        w = suave(a - .06, a + .03, y)[None, :, None]; return s.cuerpo.con(g * (1 - w) + s.torso_exacto.g * w)

    def frente(s, campo, xs, ys, m=0., atras=False):
        """z de la superficie vista de frente (o de atrás) en cada (x, y); nan si ahí no hay cuerpo."""
        zs = np.linspace(-.44, .30, 371); zs = zs[::-1] if atras else zs; x, y = np.broadcast_arrays(xs, ys); f = x.shape; x, y = x.ravel(), y.ravel()
        q = np.stack(np.broadcast_arrays(x[:, None], y[:, None], zs[None]), -1); d = campo(q) - m; den = d < 0; i = den.argmax(1); hay = den.any(1); i = np.maximum(i, 1)
        a = d[np.arange(len(x)), i - 1]; b = d[np.arange(len(x)), i]; t = a / np.maximum(a - b, 1e-9); z = zs[i - 1] + (zs[i] - zs[i - 1]) * t
        return np.where(hay, z, np.nan).reshape(f)


# ------------------------------------------------------------------ tela
@njit(cache=True, fastmath=True)
def _paso_tela(x, v, w, ci, cj, cl, cc, col_g, col_o, col_h, col_m, grupo, pin, pin_w, medio, dt, g, freno, roce, vmax):
    n = len(x); p = np.empty_like(x)
    for i in range(n):
        for k in range(3): p[i, k] = x[i, k]
        if w[i] == 0: continue
        v[i, 1] -= g * dt; s = np.sqrt(v[i, 0] ** 2 + v[i, 1] ** 2 + v[i, 2] ** 2); q = freno if s < vmax else vmax / s
        for k in range(3): v[i, k] *= q; x[i, k] += v[i, k] * dt
    for c in range(len(ci)):
        i = ci[c]; j = cj[c]; a = x[i, 0] - x[j, 0]; b = x[i, 1] - x[j, 1]; e = x[i, 2] - x[j, 2]; L = np.sqrt(a * a + b * b + e * e) + 1e-12
        C = L - cl[c]
        k = cc[c]
        if k < 0:       # solo empuja si se acerca demasiado (doblez)
            if C > 0: continue
            k = -k
        r = -C / (w[i] + w[j] + k / (dt * dt)) / L
        x[i, 0] += w[i] * r * a; x[i, 1] += w[i] * r * b; x[i, 2] += w[i] * r * e; x[j, 0] -= w[j] * r * a; x[j, 1] -= w[j] * r * b; x[j, 2] -= w[j] * r * e
    for i in range(n):
        if pin_w[i] > 0:
            for k in range(3):
                if pin[i, k] < 1e8: x[i, k] += (pin[i, k] - x[i, k]) * pin_w[i]
    h = col_h; E = .003
    for i in range(n):
        if w[i] == 0: continue
        for f in range(grupo.shape[1]):
            if grupo[i, f] < 0: continue
            G = col_g[f]; m = col_m[i, f]; d = _tri(G, col_o, h, x[i, 0], x[i, 1], x[i, 2]) - m
            if d >= 0: continue
            a = _tri(G, col_o, h, x[i, 0] + E, x[i, 1], x[i, 2]) - _tri(G, col_o, h, x[i, 0] - E, x[i, 1], x[i, 2])
            b = _tri(G, col_o, h, x[i, 0], x[i, 1] + E, x[i, 2]) - _tri(G, col_o, h, x[i, 0], x[i, 1] - E, x[i, 2])
            e = _tri(G, col_o, h, x[i, 0], x[i, 1], x[i, 2] + E) - _tri(G, col_o, h, x[i, 0], x[i, 1], x[i, 2] - E)
            L = np.sqrt(a * a + b * b + e * e)
            if L < 1e-9: continue
            a /= L; b /= L; e /= L; d = max(d, -.012); x[i, 0] -= a * d; x[i, 1] -= b * d; x[i, 2] -= e * d
            # roce: lo que se movió de costado, frenado
            dx = x[i, 0] - p[i, 0]; dy = x[i, 1] - p[i, 1]; dz = x[i, 2] - p[i, 2]; dn = dx * a + dy * b + dz * e; dx -= dn * a; dy -= dn * b; dz -= dn * e
            t = np.sqrt(dx * dx + dy * dy + dz * dz) + 1e-12; q = min(1., roce[i] * (-d) / t); x[i, 0] -= dx * q; x[i, 1] -= dy * q; x[i, 2] -= dz * q
    for i in range(n):
        if medio[i] != 0 and medio[i] * x[i, 0] < .003: x[i, 0] = .003 * medio[i]
        for k in range(3): v[i, k] = (x[i, k] - p[i, k]) / dt


@njit(cache=True)
def _entre_si(x, w, x0, r, capa):
    """La tela no se mete en la tela: separa puntos que en el molde están lejos."""
    n = len(x); T = 1 << 16; cab = np.full(T, -1, np.int64); sig = np.empty(n, np.int64); q = np.floor(x / r).astype(np.int64)
    for i in range(n):
        k = ((q[i, 0] * 73856093) ^ (q[i, 1] * 19349663) ^ (q[i, 2] * 83492791)) & (T - 1); sig[i] = cab[k]; cab[k] = i
    for i in range(n):
        for a in range(-1, 2):
            for b in range(-1, 2):
                for c in range(-1, 2):
                    k = (((q[i, 0] + a) * 73856093) ^ ((q[i, 1] + b) * 19349663) ^ ((q[i, 2] + c) * 83492791)) & (T - 1); j = cab[k]
                    while j >= 0:
                        if j > i:
                            d0 = x[i, 0] - x[j, 0]; d1 = x[i, 1] - x[j, 1]; d2 = x[i, 2] - x[j, 2]; L = np.sqrt(d0 * d0 + d1 * d1 + d2 * d2)
                            if 1e-9 < L < r:
                                e0 = x0[i, 0] - x0[j, 0]; e1 = x0[i, 1] - x0[j, 1]; e2 = x0[i, 2] - x0[j, 2]
                                if e0 * e0 + e1 * e1 + e2 * e2 > (2.2 * r) ** 2 and w[i] + w[j] > 0:
                                    s = .5 * (r - L) / L / (w[i] + w[j]); d0 *= s; d1 *= s; d2 *= s
                                    x[i, 0] += w[i] * d0; x[i, 1] += w[i] * d1; x[i, 2] += w[i] * d2; x[j, 0] -= w[j] * d0; x[j, 1] -= w[j] * d1; x[j, 2] -= w[j] * d2
                        j = sig[j]


class Molde:
    """Un paño: grilla (filas, columnas) con posición plana (metros) y posición inicial en el cuerpo."""
    def __init__(s, nombre, plano, inicio, vuelta=False): s.vuelta = vuelta; s.nombre, s.plano, s.inicio = nombre, np.asarray(plano, float), np.asarray(inicio, float); s.f, s.c = s.plano.shape[:2]


class Prenda:
    """Varios moldes cosidos. coser(a, idx_a, b, idx_b): esos puntos son el mismo."""
    def __init__(s, moldes):
        s.m = {m.nombre: m for m in moldes}; s.desde = {}; k = 0
        for m in moldes: s.desde[m.nombre] = k; k += m.f * m.c
        s.n = k; s.padre = np.arange(k); s.extra = []
    def id(s, nombre, f=slice(None), c=slice(None)): m = s.m[nombre]; return (s.desde[nombre] + np.arange(m.f * m.c).reshape(m.f, m.c))[f, c]
    def _r(s, i):
        while s.padre[i] != i: s.padre[i] = s.padre[s.padre[i]]; i = s.padre[i]
        return i
    def coser(s, a, b):
        a, b = np.ravel(a), np.ravel(b); assert len(a) == len(b), (len(a), len(b))
        for i, j in zip(a, b): i, j = s._r(i), s._r(j); s.padre[max(i, j)] = min(i, j)
    def armar(s, urdimbre=2e-7, sesgo=4e-6, doblez=3e-5, rigidez=None):
        """rigidez {molde: factor de doblez}."""
        r = np.array([s._r(i) for i in range(s.n)]); u, s.w = np.unique(r, return_inverse=True); s.N = len(u)
        X = np.concatenate([m.inicio.reshape(-1, 3) for m in s.m.values()]); s.x0 = np.stack([np.bincount(s.w, X[:, k]) / np.bincount(s.w) for k in range(3)], 1)
        I, J, L, C = [], [], [], []
        for m in s.m.values():
            q = s.id(m.nombre); A = m.plano; z = (rigidez or {}).get(m.nombre, 1.)
            for (di, dj, comp) in [(0, 1, urdimbre), (1, 0, urdimbre), (1, 1, sesgo), (1, -1, sesgo), (0, 2, doblez * z), (2, 0, doblez * z)]:
                f, c = m.f - di, m.c - abs(dj)
                if f <= 0 or c <= 0: continue
                a = (slice(0, f), slice(0, c) if dj >= 0 else slice(-dj, None)); b = (slice(di, None), slice(dj, None) if dj >= 0 else slice(0, c))
                I.append(q[a].ravel()); J.append(q[b].ravel()); l = np.linalg.norm(A[a] - A[b], axis=-1)
                if di == 2: l = np.linalg.norm(A[:-2] - A[1:-1], axis=-1) + np.linalg.norm(A[1:-1] - A[2:], axis=-1)     # estirado, no la cuerda del arco
                if dj == 2: l = np.linalg.norm(A[:, :-2] - A[:, 1:-1], axis=-1) + np.linalg.norm(A[:, 1:-1] - A[:, 2:], axis=-1)
                L.append(l.ravel()); C.append(np.full(f * c, comp))
        I, J = s.w[np.concatenate(I)], s.w[np.concatenate(J)]; L, C = np.concatenate(L), np.concatenate(C); ok = I != J; s.con = [I[ok], J[ok], L[ok], C[ok]]
        s.tri_w = s.w[s.tris()]; return s
    def tris(s, paso=1):
        T = []
        for m in s.m.values():
            q = s.id(m.nombre)[::paso, ::paso]; a, b, c, d = q[:-1, :-1].ravel(), q[:-1, 1:].ravel(), q[1:, 1:].ravel(), q[1:, :-1].ravel()
            alt = ((np.arange(q.shape[0] - 1)[:, None] + np.arange(q.shape[1] - 1)[None]) % 2 == 0).ravel()
            t = np.concatenate([np.stack([a, b, c], 1)[alt], np.stack([a, c, d], 1)[alt], np.stack([a, b, d], 1)[~alt], np.stack([b, c, d], 1)[~alt]]); T.append(t[:, ::-1] if m.vuelta else t)
        return np.concatenate(T)
    def unir(s, a, b, largo, comp=1e-6):
        """Costura que tira (botones, elástico): distancia entre pares."""
        a, b = s.w[np.ravel(a)], s.w[np.ravel(b)]
        s.con = [np.concatenate([p, np.asarray(q)]) for p, q in zip(s.con, (a, b, np.broadcast_to(largo, a.shape).astype(float), np.full(len(a), comp)))]

    def simular(s, campos, margen, usa=None, pines=None, pasos=1500, dt=1 / 500., g=9.8, freno=.995, roce=.5, propio=.007, x=None, vmax=1.2, semilla=3, medio=None):
        """campos: lista de Campo; margen, usa: (N,) o (N, nº campos) por punto soldado; pines (destino N x 3 con 1e9 = libre, fuerza N)."""
        N = s.N; x = (s.x0 if x is None else x).copy(); v = np.zeros_like(x); K = len(campos)
        m = np.broadcast_to(np.asarray(margen, float).reshape((-1, 1) if np.ndim(margen) == 1 else np.shape(margen)), (N, K)).copy()
        us = np.ones((N, K), np.int64) if usa is None else np.where(np.asarray(usa), 1, -1).astype(np.int64)
        G = np.stack([c.g for c in campos]); o, h = campos[0].o, campos[0].paso
        pin, pw = (np.full((N, 3), 1e9), np.zeros(N)) if pines is None else pines
        r = np.random.RandomState(semilla).permutation(len(s.con[0])); I, J, L, C = (np.ascontiguousarray(q[r]) for q in s.con); w = np.ones(N); ro = np.broadcast_to(np.asarray(roce, float), (N,)).copy()
        me = np.zeros(N) if medio is None else np.asarray(medio, float)
        for t in range(pasos):
            _paso_tela(x, v, w, I.astype(np.int64), J.astype(np.int64), L, C, G, o, h, m, us, pin, pw, me, dt, g, freno, ro, vmax)
            if propio and t % 4 == 0 and t > 200: _entre_si(x, w, s.x0, propio, m)
        s.x = x; s.vel = np.sqrt((v ** 2).sum(1)).mean(); return x

    # -------------------------------------------------------------- salida
    def vecinos(s):
        import scipy.sparse as sp
        T = s.tri_w; e = np.concatenate([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]]); e = np.concatenate([e, e[:, ::-1]])
        A = sp.coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (s.N, s.N)).tocsr(); A.data[:] = 1; return sp.diags(1 / np.maximum(np.asarray(A.sum(1)).ravel(), 1)) @ A


def alisar(A, q, n, f=.5):
    for _ in range(n): q = q + f * (A @ q - q)
    return q


# ------------------------------------------------------------------ poses y foto rápida
def rot(e, a):
    c, s = np.cos(a), np.sin(a); return np.array([[1, 0, 0], [0, c, -s], [0, s, c]]) if e == 0 else np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]]) if e == 1 else np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])


ANDAR = dict(MusloIzq=.5, RodillaIzq=-.3, MusloDer=-.4, RodillaDer=-.6, HombroIzq=-.5, CodoIzq=.4, HombroDer=.5, CodoDer=.9)
SENTADO = dict(MusloIzq=1.45, RodillaIzq=-1.4, MusloDer=1.45, RodillaDer=-1.4, HombroIzq=.9, CodoIzq=.7, HombroDer=.9, CodoDer=.7)


def posar(v, W, art, pose):
    M = {}
    for h in P.HUESOS:
        R = pose.get(h, 0.); R = rot(0, R) if np.isscalar(R) else R; j = art[h]
        L = np.eye(4); L[:3, :3] = R; L[:3, 3] = j - R @ j; M[h] = M[PADRE[h]] @ L if h in PADRE else L
    T = np.stack([M[h] for h in P.HUESOS]); i, w = P.cuatro(np.asarray(W)); q = np.c_[v, np.ones(len(v))]
    return np.einsum("nk,nkab,nb->na", w, T[i][:, :, :3], q)


@njit(cache=True)
def _dibujar(p, n, tri, color, im, zb, luz):
    A, B = zb.shape
    for t in range(len(tri)):
        a, b, c = tri[t]; x0, y0, x1, y1, x2, y2 = p[a, 0], p[a, 1], p[b, 0], p[b, 1], p[c, 0], p[c, 1]; D = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0)
        if abs(D) < 1e-9: continue
        for y in range(max(0, int(min(y0, y1, y2))), min(A - 1, int(max(y0, y1, y2)) + 1) + 1):
            for x in range(max(0, int(min(x0, x1, x2))), min(B - 1, int(max(x0, x1, x2)) + 1) + 1):
                u = ((x1 - x) * (y2 - y) - (x2 - x) * (y1 - y)) / D; v = ((x2 - x) * (y0 - y) - (x0 - x) * (y2 - y)) / D; w = 1 - u - v
                if u < 0 or v < 0 or w < 0: continue
                z = u * p[a, 2] + v * p[b, 2] + w * p[c, 2]
                if z >= zb[y, x]: continue
                zb[y, x] = z; m = u * n[a] + v * n[b] + w * n[c]; m = m / (np.sqrt((m ** 2).sum()) + 1e-9); atras = m[2] > 0
                if atras: m = -m
                s = .22 + .8 * max(0., (m * luz).sum()) + .12 * max(0., m[0] * .8 - m[2] * .3)
                if atras: s *= .5
                for k in range(3): im[y, x, k] = min(1., color[t, k] * s)


def hoja(grupos, archivo, giros=(0,), alto=620, ancho=.95, y0=-.03, y1=1.65, luz=(-.45, .6, -.66)):
    """grupos: lista de personajes; cada uno lista de (v, n, tri, color). Una fila por giro (radianes)."""
    from PIL import Image
    k = alto / (y1 - y0); B = int(ancho * k); luz = np.array(luz) / np.linalg.norm(luz); filas = []
    for g in giros:
        im = np.full((alto, B * len(grupos), 3), .72, np.float64)
        for i, gr in enumerate(grupos):
            zb = np.full((alto, B), 1e9); sub = im[:, i * B:(i + 1) * B].copy(); R = rot(1, g)
            for v, n, tri, c in gr:
                q = v @ R.T; m = n @ R.T; q = np.c_[B / 2 - q[:, 0] * k, (y1 - q[:, 1]) * k, q[:, 2]]; m = m * [-1, 1, 1]
                c = np.broadcast_to(np.asarray(c, float), (len(tri), 3)).copy(); _dibujar(q, m, tri.astype(np.int64), c, sub, zb, luz * [1, 1, 1])
            im[:, i * B:(i + 1) * B] = sub
        filas.append(im)
    Image.fromarray((np.concatenate(filas) ** (1 / 1.6) * 255).astype(np.uint8)).save(archivo)
