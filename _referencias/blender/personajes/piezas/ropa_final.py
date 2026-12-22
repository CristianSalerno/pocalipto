"""Terminación de la ropa: de la tela simulada a la malla del juego (la mitad de puntos, dobladillos con grosor, ribetes,
bolsillos, pesos de huesos y oscuridad de los pliegues en el color del vértice)."""
from ropa_tela import *


def grilla_tri(f, c, base=0):
    q = base + np.arange(f * c).reshape(f, c); a, b, d, e = q[:-1, :-1].ravel(), q[:-1, 1:].ravel(), q[1:, 1:].ravel(), q[1:, :-1].ravel()
    alt = ((np.arange(f - 1)[:, None] + np.arange(c - 1)[None]) % 2 == 0).ravel()
    return np.concatenate([np.stack([a, b, d], 1)[alt], np.stack([a, d, e], 1)[alt], np.stack([a, b, e], 1)[~alt], np.stack([b, d, e], 1)[~alt]])


def unidad(q): return q / np.maximum(np.linalg.norm(q, axis=-1, keepdims=True), 1e-9)


class Salida:
    """Va juntando pedazos de malla. Todo entra como grillas (f, c, 3) con su normal, uv, pesos y sombra."""
    def __init__(s): s.p = []; s.k = 0
    def grilla(s, v, n, uv, W, ao=1., cerrada=False):
        v, n, uv, W = (np.asarray(q, float) for q in (v, n, uv, W)); f, c = v.shape[:2]; t = grilla_tri(f, c); V, N_ = v.reshape(-1, 3), n.reshape(-1, 3)
        g = np.cross(V[t[:, 1]] - V[t[:, 0]], V[t[:, 2]] - V[t[:, 0]]); m = (g * N_[t].sum(1)).sum(1) < 0; t[m] = t[m][:, ::-1]; t = t[np.linalg.norm(g, axis=1) > 1e-10]
        s.p.append((V, unidad(N_), t + s.k, uv.reshape(-1, 2), W.reshape(-1, 12), np.broadcast_to(ao, (f, c)).ravel().astype(float))); s.k += len(V)
    def malla(s, v, n, tri, uv, W, ao=1.):
        s.p.append((v, n, np.asarray(tri) + s.k, uv, W, np.broadcast_to(ao, (len(v),)).astype(float))); s.k += len(v)
    def parte(s):
        v, n, t, uv, W, ao = (np.concatenate([p[i] for p in s.p]) for i in range(6)); col = np.repeat(np.clip(ao, 0, 1)[:, None], 3, 1); col = np.c_[col, np.ones(len(v))]
        W = W / np.maximum(W.sum(1, keepdims=True), 1e-9); return dict(v=v.astype(np.float32), n=n.astype(np.float32), tri=t.astype(np.int32), uv=uv.astype(np.float32), col=col.astype(np.float32), W=W.astype(np.float32))


def pesos_de(m, x, sel, sigma=.03, k=48):
    """Pesos de huesos de los puntos cercanos del cuerpo (solo los de sel), mezclados."""
    i0 = np.nonzero(sel)[0]; d, i = cKDTree(m.v[i0]).query(x, k, workers=-1); w = np.exp(-((d - d[:, :1]) / sigma) ** 2 - d / .1); w /= w.sum(1, keepdims=True); return (m.W[i0[i]] * w[..., None]).sum(1)


def sombra(p, m, n, extra=()):
    """0..1 por punto soldado: hondura de los pliegues y cercanía de otras partes del cuerpo (debajo de la panza, axila)."""
    x = p.x; A = p.vecinos(); r = np.ones(len(x))
    for it, k, tope in ((4, 70., .30), (24, 22., .30)):
        c = ((alisar(A, x, it) - x) * n).sum(1); r *= 1 - np.clip(c * k, -.08, tope)
    o = np.zeros(len(x))
    for d, w in ((.02, .3), (.05, .4), (.10, .3)):
        q = x + n * d; g = m.cuerpo(q)
        for c in extra: g = np.minimum(g, c(q))
        o += w * np.clip(g / d, 0, 1)
    return np.clip(r * (.45 + .55 * alisar(A, o, 3)), .25, 1)


class Tela:
    """La prenda ya simulada, lista para sacarle paneles, bordes y bolsillos."""
    def __init__(s, p, m, W, uv, ao=None):
        """uv: {molde: (f, c, 2)}"""
        s.p, s.m, s.W, s.uv = p, m, W, uv; s.n = normales(p.x, p.tri_w); s.n = unidad(alisar(p.vecinos(), s.n, 1)); s.ao = sombra(p, m, s.n) if ao is None else ao; s.out = Salida()
    def g(s, molde, que): q = {"v": s.p.x, "n": s.n, "W": s.W, "ao": s.ao}[que]; return q[s.p.w[s.p.id(molde)]]
    def panel(s, molde, paso=2, filas=None):
        f = np.arange(0, s.p.m[molde].f, paso) if filas is None else np.asarray(filas); q = np.ix_(f, np.arange(0, s.p.m[molde].c, paso)); s.out.grilla(s.g(molde, "v")[q], s.g(molde, "n")[q], s.uv[molde][q], s.g(molde, "W")[q], s.g(molde, "ao")[q])
    def borde(s, molde, fila, hacia, c=slice(None, None, 2), grueso=.004, hondo=.014, eje=0):
        """Dobladillo: el canto y la vuelta para adentro. hacia: fila vecina de adentro de la tela."""
        t = lambda q, k: (q[k] if eje == 0 else q[:, k])[c]; v, n, W, ao, uv = [t(s.g(molde, z), fila) for z in ("v", "n", "W", "ao")] + [t(s.uv[molde], fila)]
        d = unidad(v - t(s.g(molde, "v"), hacia)); s.labio(v, n, d, W, ao, uv, grueso, hondo, t(s.uv[molde], hacia))
    def labio(s, v, n, d, W, ao, uv, grueso=.004, hondo=.014, uv2=None):
        uv2 = uv if uv2 is None else uv2; r = [v, v + d * grueso * .45 - n * grueso * .5, v - n * grueso, v - n * grueso - d * hondo]; nn = [unidad(n + d * .6), d, unidad(d - n), -n]
        s.out.grilla(np.stack(r), np.stack(nn), np.stack([uv, uv, uv, uv + (uv2 - uv) * .8]), np.stack([W] * 4), np.stack([ao, ao * .9, ao * .6, ao * .4]))
    def en(s, molde, f, c):
        """Interpola la tela en filas y columnas con decimales."""
        co = np.stack([np.asarray(f, float), np.asarray(c, float)]); r = {}
        for z in ("v", "n", "W"): q = s.g(molde, z); r[z] = np.stack([nd.map_coordinates(q[..., k], co, order=1, mode="nearest") for k in range(q.shape[-1])], -1)
        r["ao"] = nd.map_coordinates(s.g(molde, "ao"), co, order=1, mode="nearest"); r["n"] = unidad(r["n"]); return r
    def parche(s, molde, F_, C_, h, caja, S, lomo=.35, invertir=False):
        """Pedazo de tela cosido encima: F_, C_ (nf, nc) en coordenadas de la grilla; h alto (m); caja (x, y, ancho, alto) en píxeles del atlas de lado S."""
        nf, nc = F_.shape; r = s.en(molde, F_, C_); a, b = np.linspace(0, 1, nf)[:, None], np.linspace(0, 1, nc)[None]; bor = np.minimum(1, np.minimum(np.minimum(a, 1 - a) * nf, np.minimum(b, 1 - b) * nc) / 1.); hh = h * (1 - lomo + lomo * bor)[..., None]
        V = r["v"] + r["n"] * hh; uv = np.stack(np.broadcast_arrays((caja[0] + b * caja[2]) / S, (caja[1] + a * caja[3]) / S), -1); nn = r["n"].copy()
        s.out.grilla(V, nn, uv, r["W"], r["ao"]); per = [(slice(None), 0, 1), (slice(None), -1, -2), (0, slice(None), None), (-1, slice(None), None)]
        for i, j, _ in per:
            v1, n1 = V[i, j], nn[i, j]; v0 = r["v"][i, j] - n1 * .001; cen = V.reshape(-1, 3).mean(0); d = np.gradient(v1, axis=0); lado = unidad(np.cross(d, n1)); lado *= np.sign(((v1 - cen) * lado).sum(1).mean() or 1); q = uv[i, j]
            s.out.grilla(np.stack([v1, v0]), np.stack([unidad(lado + n1 * .5), lado]), np.stack([q, q]), np.stack([r["W"][i, j]] * 2), np.stack([r["ao"][i, j], r["ao"][i, j] * .55]))
        return r


def botones(s, puntos, normales_, W, radio, caja, S, alto=.0025):
    for v, n, w in zip(puntos, normales_, W):
        a = np.linspace(0, 2 * np.pi, 9); u = unidad(np.cross(n, [0, 1, 0])); t = np.cross(n, u); ci = np.cos(a)[:, None] * u + np.sin(a)[:, None] * t; cx, cy, r = caja
        an = [v + ci * radio * k + n * h for k, h in ((1.0, 0), (.95, alto), (.0, alto * .8))]; uv = [np.c_[cx + np.cos(a) * r * k, cy + np.sin(a) * r * k] / S for k in (1, .95, 0)]
        s.grilla(np.stack(an), np.stack([ci, unidad(ci * .5 + n), np.tile(n, (9, 1))]), np.stack(uv), np.tile(w, (3, 9, 1)), 1.)


def solido(m, x, tri, base, paso=None, abajo=None):
    """Campo de «cuerpo más esta prenda»: rellena cada rebanada (para que lo de arriba no la atraviese)."""
    h = m.PASO; o = m.o; g = np.zeros(base.g.shape, bool); D = 6
    for i in range(D + 1):
        for j in range(D + 1 - i):
            q = (x[tri[:, 0]] * i + x[tri[:, 1]] * j + x[tri[:, 2]] * (D - i - j)) / D; k = np.round((q - o) / h).astype(int); ok = ((k >= 0) & (k < g.shape)).all(1); g[tuple(k[ok].T)] = 1
    g |= base.g < 0
    for j in range(g.shape[1]):
        if g[:, j].any(): g[:, j] = nd.binary_fill_holes(g[:, j])
    d = (nd.distance_transform_edt(~g) - nd.distance_transform_edt(g)) * h; return m.cuerpo.con(np.minimum(nd.gaussian_filter(d, .7), base.g))


def cubre(m, x, canal):
    """Hasta dónde se puede esconder la piel: la medida (canal 0 brazo, 1 pierna) del cuerpo en el punto más alto del borde x."""
    i = np.nonzero(m.col[:, canal] > .02)[0]; lado = np.sign(x[:, 0].mean()); i = i[m.v[i, 0] * lado > 0]; _, k = cKDTree(m.v[i]).query(x, 4); return float(m.col[i][k, canal].mean(1).min())
