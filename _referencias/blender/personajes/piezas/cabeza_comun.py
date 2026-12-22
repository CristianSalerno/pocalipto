"""Lo que comparten las piezas de cabeza: distancia a la piel, casquetes pegados a los triángulos de la cabeza,
mechones (tiras abovedadas con puntas deshilachadas), anclas rectas y la revisión en las seis cabezas."""
import os, sys, tempfile
import numpy as np
from scipy.ndimage import map_coordinates, gaussian_filter
from scipy.spatial import cKDTree
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from comun import piezas as P

PARES = [("neutro", "comun"), ("gordo", "redonda"), ("flaco", "huesuda"), ("enano", "frentudo"), ("gorda", "pera"), ("flaca", "caballo")]
CORONILLA = np.array([.012, 1.772, -.052])   # remolino, un poco corrido
CENTRO = np.array([0, 1.675, -.083])
H = P.cabeza()
TMP = os.path.join(tempfile.gettempdir(), "pocalipto_piezas"); os.makedirs(TMP, exist_ok=True)


def uni(a): return a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-9)
def suave(a, b, x): t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def mezcla(a, b, t): return a + (b - a) * t


def por_dentro(h=H):
    """vértices que no se ven desde afuera (boca, nariz por dentro)"""
    f = os.path.join(TMP, "dentro.npy")
    if os.path.exists(f): return np.load(f)
    v, n, t = h["v"], h["n"], h["tri"]; a, e1, e2 = v[t[:, 0]], v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]; s = np.zeros(len(v), bool)
    for i in np.where((np.abs(v[:, 0]) < .05) & (v[:, 1] < 1.635) & (v[:, 1] > 1.51) & (v[:, 2] < -.06))[0]:
        o, d = v[i] + n[i] * 4e-4, n[i]; p = np.cross(d, e2); det = (e1 * p).sum(1); det = np.where(np.abs(det) < 1e-14, 1e-14, det)
        q = o - a; u = (q * p).sum(1) / det; r = np.cross(q, e1); w = (r @ d) / det; k = (e2 * r).sum(1) / det
        s[i] = ((u > 0) & (w > 0) & (u + w < 1) & (k > 0) & (k < .1)).any()
    np.save(f, s); return s


FUERA = np.where(~por_dentro())[0]


def _muestras(v, n, tri, paso=.0025):
    pv, pn = [v], [n]; L = np.linalg.norm(v[tri] - v[tri[:, [1, 2, 0]]], axis=2).max(1)
    for t, m in zip(tri, np.clip((L / paso).astype(int), 1, 12)):
        if m < 2: continue
        i, j = np.meshgrid(range(m + 1), range(m + 1)); k = i + j <= m; b = np.stack([i[k], j[k], m - i[k] - j[k]], 1) / m
        pv.append(b @ v[t]); pn.append(b @ n[t])
    return np.concatenate(pv), uni(np.concatenate(pn))


class Distancia:
    """Distancia con signo a la piel (cabeza + cuello y hombros) en una grilla de 3 mm."""
    def __init__(s, cuerpo="neutro", cara="comun", con_cuerpo=True, caja=None):
        s.a, s.b = (np.array(x) for x in (caja or ((-.2, 1.28, -.33), (.2, 1.88, .15)))); s.h = .003
        f = os.path.join(TMP, f"dist_{cuerpo}_{cara}_{con_cuerpo}_{np.round(np.r_[s.a, s.b], 2).tolist()}.npy")
        if os.path.exists(f): s.g = np.load(f)
        else:
            h = P.cabeza(cuerpo, cara); v, n = _muestras(h["v"], h["n"], h["tri"])
            if con_cuerpo:
                c = P.cuerpo(cuerpo); r = (c["v"][:, 1] > s.a[1] - .05) & (c["v"][:, 1] < s.b[1]) & (np.abs(c["v"][:, 0]) < s.b[0] + .05); t = c["tri"][r[c["tri"]].all(1)]
                v2, n2 = _muestras(c["v"], c["n"], t, .005); v, n = np.concatenate([v, v2]), np.concatenate([n, n2])
            ej = [np.arange(s.a[k], s.b[k], s.h) for k in range(3)]; q = np.stack(np.meshgrid(*ej, indexing="ij"), -1); d, i = cKDTree(v).query(q.reshape(-1, 3), 4, workers=8)
            e = ((q.reshape(-1, 1, 3) - v[i]) * n[i]).sum(2); w = 1 / (d + 1e-4) ** 2; sg = np.where((e * w).sum(1) >= 0, 1, -1)
            s.g = gaussian_filter((d[:, 0] * sg).reshape(q.shape[:3]).astype(np.float32), .6); np.save(f, s.g)

    def __call__(s, p):
        p = np.asarray(p, float); return map_coordinates(s.g, ((p - s.a) / s.h).reshape(-1, 3).T, order=1, mode="nearest").reshape(p.shape[:-1])

    def normal(s, p, e=.004):
        g = np.stack([s(p + np.eye(3)[k] * e) - s(p - np.eye(3)[k] * e) for k in range(3)], -1); return uni(g)

    def a_nivel(s, p, minimo, maximo=None, veces=3):
        """corre los puntos para que queden entre minimo y maximo de la piel"""
        p = np.array(p, float)
        for _ in range(veces):
            d = s(p); m = np.maximum(d, minimo) if maximo is None else np.clip(d, minimo, maximo); p += s.normal(p) * (m - d)[..., None]
        return p


_D = {}
def dist(cu="neutro", ca="comun"):
    if (cu, ca) not in _D:
        h = P.cabeza(cu, ca)["v"]; m = h.mean(0); _D[cu, ca] = Distancia(cu, ca) if cu == "neutro" else Distancia(cu, ca, True, (tuple(np.round(m - [.2, .32, .24], 2)), tuple(np.round(m + [.2, .28, .24], 2))))
    return _D[cu, ca]


# ---------- polares de la cabeza: por dónde sale y hacia dónde cae el pelo ----------
def polares(p):
    """(vuelta 0..1 alrededor de la coronilla con el frente en .5, metros desde la coronilla)"""
    eje = uni(CORONILLA - CENTRO); q = uni(np.asarray(p) - CENTRO); c = np.clip(q @ eje, -1, 1); at = np.array([0, 0, 1.]) - eje * eje[2]; at = uni(at); de = np.cross(eje, at)
    return (np.arctan2(q @ de, q @ at) / (2 * np.pi)) % 1, np.arccos(c) * .105


def nacimiento(p, frente=1.737, entradas=.016, patilla=1.622, nuca=1.553):
    """> 0 adentro de la zona con pelo (metros aproximados hasta el borde)."""
    x, y, z = np.abs(p[..., 0]), p[..., 1], p[..., 2]
    borde = np.interp(z, [-.19, -.165, -.14, -.118, -.112, -.098, -.088, -.05, -.02, .03], [frente + .012, frente, frente - .012 + entradas, 1.700, 1.660, patilla, 1.665, 1.668, 1.60, nuca])
    ruido = .0025 * np.sin(p[..., 0] * 310) + .002 * np.sin(p[..., 0] * 170 + z * 240)
    d = y - borde + ruido; return np.where(z < -.105, np.minimum(d, (z + .185) * 1.2 + .05), d)


# ---------- casquete: los mismos triángulos de la cabeza, un poco afuera ----------
def casquete(cubre, alto=.0012, partir=.35, uv=None, tono=1., h=H, nivel=2):
    """cubre(p) -> 0..1 cuánto pelo hay (sale en el alfa del color de vértice; el sombreador deja pelos sueltos en el borde)."""
    v, n = h["v"], h["n"]; ok = np.zeros(len(v), bool); ok[FUERA] = True; c0 = cubre(v)
    tri = h["tri"][ok[h["tri"]].all(1)]; m = v[tri].mean(1); mas = np.max([c0[tri].max(1), cubre(m)], 0) > .01; tri = tri[mas]
    T = [(np.eye(3)[None].repeat(len(tri), 0), tri)]; B, S = np.eye(3)[None].repeat(len(tri), 0), tri
    for _ in range(nivel):
        pts = np.einsum("tcb,tbk->tck", B, v[S]); c = cubre(pts); L = np.linalg.norm(pts - pts[:, [1, 2, 0]], axis=2).max(1); ab = (c.max(1) - c.min(1) > partir) & (L > .005)
        b = B[ab]; mm = (b + b[:, [1, 2, 0]]) / 2; o = S[ab]
        nb = np.concatenate([np.stack([b[:, 0], mm[:, 0], mm[:, 2]], 1), np.stack([mm[:, 0], b[:, 1], mm[:, 1]], 1), np.stack([mm[:, 2], mm[:, 1], b[:, 2]], 1), mm])
        B, S = np.concatenate([B[~ab], nb]), np.concatenate([S[~ab], o, o, o, o])
    pts = np.einsum("tcb,tbk->tck", B, v[S]); ns = np.einsum("tcb,tbk->tck", B, n[S]); c = cubre(pts); q = c.max(1) > .02; B, S, pts, ns, c = B[q], S[q], pts[q], ns[q], c[q]
    uvs = (uv or uv_casquete)(pts)
    if uv is None:   # la vuelta: un triángulo no puede cruzar de .98 a .02
        u = uvs[..., 0]; u += np.where(u.max(1, keepdims=True) - u.min(1, keepdims=True) > 1, (u < 1) * 2., 0)
    col = np.concatenate([np.full(c.shape + (3,), 1.) * (tono(pts)[..., None] if callable(tono) else tono), c[..., None]], -1)
    M = len(pts) * 3; an = np.repeat(S, 3, 0).reshape(M, 3); w = B.reshape(M, 3)
    todo = np.concatenate([(pts + ns * alto).reshape(M, 3), ns.reshape(M, 3), uvs.reshape(M, 2), col.reshape(M, 4)], 1)
    _, i, inv = np.unique(np.round(todo, 5), axis=0, return_index=True, return_inverse=True); tr = inv.reshape(-1, 3)
    return dict(v=todo[i, :3], n=uni(todo[i, 3:6]), uv=todo[i, 6:8], col=todo[i, 8:12], tri=tr, ancla=np.concatenate([an[i], an[i]], 1), ancla_peso=np.concatenate([w[i], w[i] * 0], 1))


def uv_casquete(p):
    u, r = polares(p); return np.stack([u * 2, np.clip(r / .24, .02, .97) * .5], -1)


# ---------- mechones ----------
def crecer(raiz, d0, largo, seg, campo, piso, rigidez=.5, D=None, techo=None):
    """Caminos (M x S x 3). campo(p, t) -> hacia dónde quiere ir; piso(t) -> distancia mínima a la piel (M,)."""
    D = D or dist(); p = np.array(raiz, float); d = uni(np.array(d0, float)); C = [p.copy()]; largo = np.broadcast_to(largo, (len(p),))
    for s in range(1, seg + 1):
        t = s / seg; d = uni(d * rigidez + uni(campo(p, t)) * (1 - rigidez)); p = p + d * (largo / seg)[:, None]; e = np.broadcast_to(piso(t), (len(p),)); a = p.copy()
        p = D.a_nivel(p, e, None if techo is None else np.maximum(np.broadcast_to(techo(t, p), (len(p),)), e), 2); d = uni(p - C[-1]); C.append(p.copy())
    return np.stack(C, 1)


def tiras(C, N, ancho, alto, col_uv, tono=None, sombra=.45, lados=2, v0=.5, v1=1., columnas=8, puntas=1.0, raiz_a=1., pelos=None):
    """C, N: M x S x 3 (camino y hacia afuera). ancho: M x S. alto: abovedado como fracción del ancho.
    col_uv: columna de la textura (0..7) de cada mechón; tono: M brillo.
    raiz_a: cuánto pelo hay en la raíz (deshilachada, para que no se vea el corte recto); pelos: M, mechón más o menos tupido."""
    M, S = C.shape[:2]; T = np.gradient(C, axis=1); T = uni(T); N = uni(N - T * (N * T).sum(-1, keepdims=True)); B = np.cross(T, N); ancho = np.broadcast_to(ancho, (M, S)); alto = np.broadcast_to(alto, (M, S))
    k = np.linspace(-1, 1, lados + 1); X = []; NN = []; U = []; K = []; tono = np.ones(M) if tono is None else tono; vuelta = np.random.default_rng(3).random(M) < .5
    for c in k:
        X.append(C + B * (ancho * c / 2)[..., None] - N * (ancho * alto * c * c * (.25 if lados == 1 else 1))[..., None])
        NN.append(uni(N + B * c * 1.15)); uu = np.where(vuelta, -c, c) * .46 + .5
        U.append(np.stack([np.broadcast_to(((col_uv + uu) / columnas)[:, None], (M, S)), np.broadcast_to(v0 + (v1 - v0) * np.linspace(.01, .99, S), (M, S))], -1))
        s = mezcla(sombra, puntas, suave(0, .55, np.linspace(0, 1, S)))[None] * tono[:, None] * (1 - .22 * abs(c)); al = mezcla(raiz_a, 1, suave(0, .4, np.linspace(0, 1, S)))[None] * (np.ones(M) if pelos is None else pelos)[:, None] * (1 - .12 * abs(c)); K.append(np.stack([s, s, s, al], -1))
    v, n, uv, col = (np.stack(a, 2).reshape(-1, a[0].shape[-1]) for a in (X, NN, U, K)); L = lados + 1
    i = np.arange(M * S * L).reshape(M, S, L); a, b, c, d = i[:, :-1, :-1], i[:, :-1, 1:], i[:, 1:, 1:], i[:, 1:, :-1]
    tri = np.concatenate([np.stack([a, b, c], -1).reshape(-1, 3), np.stack([a, c, d], -1).reshape(-1, 3)])
    return al_derecho(dict(v=v, n=n, uv=uv, col=np.clip(col, 0, 2), tri=tri))


def al_derecho(p):
    v, t = p["v"], p["tri"]; f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); m = (f * p["n"][t].mean(1)).sum(1) < 0; t = t.copy(); t[m] = t[m][:, [0, 2, 1]]; p["tri"] = t; return p


def juntar(*ps):
    s = {}; k = 0; T = []; claves = [c for c in ps[0] if c != "tri" and all(c in p for p in ps)]
    for p in ps: T.append(p["tri"] + k); k += len(p["v"])
    for c in claves: s[c] = np.concatenate([p[c] for p in ps])
    s["tri"] = np.concatenate(T); return s


def anclar_a(p, radio=.012, solo=None, base=None):
    """base: punto de la cabeza al que sigue cada vértice (por ejemplo la raíz del mechón); si no, el vértice."""
    p["ancla"], p["ancla_peso"] = P.anclar(p["v"] if base is None else base, 6, radio, FUERA if solo is None else solo); return p


def anclas_rectas(v, puntos):
    """Movimiento parejo (afín): la pieza se corre, se ensancha y se inclina entera, sin arrugarse. puntos = índices de la cabeza."""
    A = np.concatenate([H["v"][puntos], np.ones((len(puntos), 1))], 1); A[:, :3] -= CENTRO; A[:, :3] *= 10; q = np.concatenate([(np.asarray(v) - CENTRO) * 10, np.ones((len(v), 1))], 1)
    return np.tile(np.asarray(puntos)[None], (len(v), 1)), q @ np.linalg.pinv(A)


def cerca_de(p): return int(FUERA[np.argmin(np.linalg.norm(H["v"][FUERA] - np.asarray(p), axis=1))])


def poisson(p, r, semilla=1, maximo=99999):
    """elige puntos separados al menos r (r puede ser un arreglo)"""
    g = np.random.default_rng(semilla); r = np.broadcast_to(r, (len(p),)); t = cKDTree(p); libre = np.ones(len(p), bool); s = []
    for i in g.permutation(len(p)):
        if libre[i]:
            s.append(i); libre[t.query_ball_point(p[i], r[i])] = False
            if len(s) >= maximo: break
    return np.array(s)


_M = None
def piel_densa():
    """puntos y normales de la piel de la cabeza (por fuera), cada ~2,5 mm"""
    global _M
    if _M is None:
        ok = np.zeros(len(H["v"]), bool); ok[FUERA] = True; _M = _muestras(H["v"], H["n"], H["tri"][ok[H["tri"]].all(1)])
    return _M


# ---------- sombreros: la misma línea para todos ----------
def linea_sombrero(p): return np.interp(p[..., 2], [-.21, .03], [1.716, 1.676])


def aplastar(v, D=None, alto=.0035):
    """el pelo debajo de un gorro: pegado a la cabeza por encima de la línea, abombado por debajo"""
    D = D or dist(); v = np.array(v, float)
    for _ in range(4):
        d = D(v); k = suave(-.020, -.002, v[:, 1] - linea_sombrero(v)); m = np.where(d > 0, mezcla(d, np.minimum(d, .0008 + alto * (1 - np.exp(-np.maximum(d, 0) / .012))), k), d); v += D.normal(v) * (m - d)[:, None]
    return v


def acomodar(p, cu, ca, v=None):
    d = P.cabeza(cu, ca)["v"] - H["v"]; return (p["v"] if v is None else v) + (d[p["ancla"]] * p["ancla_peso"][..., None]).sum(1)


def revisar(nombre, p, hundido=-.0015):
    r = []
    for cu, ca in PARES: d = dist(cu, ca)(acomodar(p, cu, ca)); r.append(f"{cu} {100 * (d < hundido).mean():.1f}% min {1000 * d.min():.1f}mm")
    print("  ", nombre, "triángulos", len(p["tri"]), "| metido en la piel:", "; ".join(r), flush=True)
