"""EQUIPO (mochilas, cinturones, chalecos): lo común. Se apoya en mochila.py (Tronco, Bolso, almohada, cintas) y suma:
  Cuerpo    el tronco con ropa fina o con abrigo grueso, y su radio a cada ángulo y altura (para rodearlo con algo)
  Saco      un Bolso con medidas a gusto (ancho, fondo, alto, más cuadrado o más blando)
  correas / lazo / panel   lo que lo sujeta
  Lienzo    pintura de la textura por rectángulos
  guardar   arma la pieza DOS veces (sobre la remera y sobre el abrigo) y guarda la diferencia en COLOR.gba:
            el juego la suma cuando hay abrigo o chaleco debajo (scripts/3d/equipo/equipo_puesto.gd). TOPE = 12,5 cm."""
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import gaussian_filter, gaussian_filter1d, map_coordinates
from scipy.interpolate import RegularGridInterpolator
from scipy.spatial import cKDTree, ConvexHull
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cabeza_comun as K, cabeza_tela as Te, mochila as M
from cabeza_comun import P, suave, mezcla, uni
CUERPOS = M.CUERPOS; T = 512; TOPE = .125; AIRE = M.AIRE
FUENTE = "/System/Library/Fonts/Supplemental/Impact.ttf"   # las letras del juego no traen cirílico; aquí solo queda pintada en la textura


def atlas(**r): M.R.clear(); M.R.update(r)


def _capa(nombre, prenda):
    p, d = P.leer(f"torso_{prenda}_{nombre}"); V, N = [], []
    for k in d["partes"]:
        w = p[k + "pesos"] * np.isin(p[k + "huesos"], [4, 5, 6, 7]); w = w.reshape(len(p[k + "v"]), -1); q = w.sum(1) < .55
        t = p[k + "idx"].reshape(-1, 3); t = t[q[t].all(1)]
        if len(t): v, n = K._muestras(p[k + "v"], p[k + "n"], t, .007); V.append(v); N.append(n)
    return np.concatenate(V), np.concatenate(N)


def _denso(r, costado):
    """radio de afuera; al costado, el último con bastante tela detrás (los brazos dejan puntos sueltos)"""
    if not costado: return r.max()
    for x in np.sort(r)[::-1]:
        if ((r <= x) & (r > x - .018)).sum() >= .16 * len(r): return x
    return r.max()


class Cuerpo(M.Tronco):
    def __init__(s, nombre, abrigo=False):
        super().__init__(nombre); s.nombre = nombre; s.abrigo = abrigo; s.e = (s.art["HombroDer"][1] - s.art["Cadera"][1]) / .449
        if abrigo:
            v, n = _capa(nombre, "telogreika"); a = cKDTree(v); mas = np.zeros(len(v))
            for otra in ("tapado", "piel"):
                v2, n2 = _capa(nombre, otra); d, i = a.query(v2); q = d < .04
                np.maximum.at(mas, i[q], np.clip(((v2 - v[i]) * n[i]).sum(1), 0, .03)[q])
            _, j = a.query(v, 16); mas = mas[j].max(1); mas = mas[j].mean(1); s.v, s.n = v + n * mas[:, None], n; s.a = cKDTree(s.v)
        s._radios()

    def _radios(s):
        y0, y1 = s.art["Cadera"][1] - .14 * s.e, s.art["HombroDer"][1] + .02 * s.e
        s.Y = np.linspace(y0, y1, 64); s.TH = np.linspace(-np.pi, np.pi, 97); R = np.zeros((64, 97)); s.zc = np.zeros(64)
        for i, y in enumerate(s.Y):
            v = s.v[np.abs(s.v[:, 1] - y) < .011]; m = v[np.abs(v[:, 0]) < .06]; s.zc[i] = (m[:, 2].min() + m[:, 2].max()) / 2 if len(m) else 0
        s.zc = gaussian_filter1d(s.zc, 6, mode="nearest"); sobra = np.zeros(len(s.v), bool)
        for i, y in enumerate(s.Y):
            v = s.v[np.abs(s.v[:, 1] - y) < .011]; th = np.arctan2(v[:, 0], -(v[:, 2] - s.zc[i])); r = np.hypot(v[:, 0], v[:, 2] - s.zc[i])
            for j, t in enumerate(s.TH):
                q = np.abs((th - t + np.pi) % (2 * np.pi) - np.pi) < .06; R[i, j] = _denso(r[q], abs(np.sin(t)) > .7) if q.any() else np.nan
            for m in (1, -1):
                t0, t1 = m * 1.05, m * 2.1; g = np.isfinite(R[i]); a, b = [np.interp(x, s.TH[g], R[i][g]) for x in (t0, t1)]; q = (m * s.TH > 1.05) & (m * s.TH < 2.1)
                R[i][q] = np.minimum(R[i][q], 1.05 * (a + (b - a) * (m * s.TH[q] - 1.05) / 1.05))
            if len(v):  # restos de manga y de mano sueltos al costado: fuera
                k = np.abs(s.v[:, 1] - y) < (s.Y[1] - s.Y[0]) * .51; w = s.v[k]; tw = np.arctan2(w[:, 0], -(w[:, 2] - s.zc[i])); g = np.isfinite(R[i])
                sobra[np.flatnonzero(k)[(np.hypot(w[:, 0], w[:, 2] - s.zc[i]) > np.interp(tw, s.TH[g], R[i][g]) + .012) & (np.abs(np.sin(tw)) > .7)]] = True
        s.v, s.n = s.v[~sobra], s.n[~sobra]; s.a = cKDTree(s.v)
        for i in range(64):
            q = np.isfinite(R[i]); R[i] = np.interp(s.TH, s.TH[q], R[i][q]) if q.any() else R[i - 1]
        q = np.concatenate([R[:, :-1]] * 3, 1); f = (1.2, 1.5)
        s.Rs = gaussian_filter(np.maximum(q, gaussian_filter(q, f, mode="nearest")), f, mode="nearest")[:, 96:193]

    def radio(s, th, y):
        th = (np.asarray(th, float) + np.pi) % (2 * np.pi) - np.pi
        a = (np.clip(y, s.Y[0], s.Y[-1]) - s.Y[0]) / (s.Y[1] - s.Y[0]); b = (th + np.pi) / (s.TH[1] - s.TH[0])
        a, b = np.broadcast_arrays(a, b); return map_coordinates(s.Rs, [np.atleast_1d(a), np.atleast_1d(b)], order=1, mode="nearest").reshape(a.shape)

    def punto(s, th, y, fuera=0., R=None):
        """th 0 = frente, + hacia el lado derecho"""
        th, y = np.broadcast_arrays(np.asarray(th, float), np.asarray(y, float)); r = (s.radio(th, y) if R is None else R) + fuera
        z = np.interp(y, s.Y, s.zc); return np.stack([np.sin(th) * r, y, z - np.cos(th) * r], -1)


def panel(c, y0, y1, th0, ancho, alto, uvr, nu=17, nv=15, fuera=.006, k=.8, panza=0., sem=1, dura=16, corte=None):
    """paño grueso que envuelve el tronco: th0 = medio (0 frente, pi espalda), ancho = medio ángulo; k = cuánto se tensa a lo alto.
    corte(T) = cuánto angosta a cada altura (T -1 abajo, 1 arriba). Mirado de afuera la textura sale derecha."""
    yy = np.linspace(y0, y1, 24); tt = np.linspace(th0 - ancho * 1.3, th0 + ancho * 1.3, 33); G = []
    for t in tt: r = c.radio(np.full(24, t), yy); G.append(mezcla(r, M.envolvente(yy, r), k))
    G = gaussian_filter(np.stack(G, 1), (1., 1.), mode="nearest"); I = RegularGridInterpolator((yy, tt), G, bounds_error=False, fill_value=None)
    def th(S, Tt): return th0 + S * ancho * (corte(Tt) if corte else 1)
    def base(S, Tt):
        y, t = np.broadcast_arrays(mezcla(y0, y1, (Tt + 1) / 2), th(S, Tt)); return c.punto(t, y, fuera, I(np.stack([y, t], -1)))
    def normal(S, Tt):
        X = base(S, Tt); n = uni(np.cross(np.gradient(X, axis=0), np.gradient(X, axis=1))); t = th(S, Tt); r = np.stack([np.sin(t), 0 * t, -np.cos(t)], -1)
        return n * np.sign((n * r).sum(-1, keepdims=True))
    p = M.almohada(base, normal, alto, uvr, nu, nv, panza, sem, dura); u0, v0, u1, v1 = M.R[uvr]
    p["uv"][:, 0] = u0 + u1 - p["uv"][:, 0]; return p, base, normal


class Saco(M.Bolso):
    def __init__(s, c, a=1., d=1., y0=0., y1=1., ex=3.6, perfil=None, arruga=1.):
        super().__init__(c); alto = s.alto; b0 = s.y0; s.a *= a; s.d *= d; s.y0 = b0 + y0 * alto; s.y1 = b0 + y1 * alto; s.alto = s.y1 - s.y0
        s.ex = ex; s.perfil = perfil; s.arruga = arruga; y = np.linspace(s.y0 - .02, s.y1 + .02, 60); z = c.espalda(y, s.a * .62)
        z = np.where(z <= -.0499, np.nan, z); q = np.isfinite(z); z = np.interp(y, y[q], z[q]); s.Y, s.Z = y, gaussian_filter1d(M.envolvente(y, z), 3, mode="nearest") + AIRE * .7

    def espalda(s, y): return np.interp(y, s.Y, s.Z)

    def seccion(s, h):
        if s.perfil is None: return super().seccion(h)
        k, ka, kd = s.perfil; return s.a * np.interp(h, k, ka), s.d * np.interp(h, k, kd)

    def punto(s, t, h):
        A, D = s.seccion(h); w = (t * 2 - .5) * np.pi; c, q = np.cos(w), np.sin(w); e = 2 / s.ex; x = A * np.sign(c) * np.abs(c) ** e; z = np.sign(q) * np.abs(q) ** e
        y = s.y0 + h * s.alto; r = s.arruga; z = s.espalda(y) + D * (z + 1) / 2 + r * (.004 * np.sin(h * 14 + x * 30) + .004 * np.sin(h * 23 - x * 41)) * (q > 0)
        return np.stack([x + r * .005 * np.sin(h * 3 + 1) * h, y - r * .008 * (q > 0) * np.abs(x / s.a) * (h > .5), z], -1)

    def atras(s, x, y):
        h = np.clip((y - s.y0) / s.alto, 0, 1); A, D = s.seccion(h); return s.espalda(y) + D * (1 + np.maximum(1 - np.abs(x / A) ** s.ex, 0) ** (1 / s.ex)) / 2

    def costado(s, zf, y, lado):
        h = np.clip((y - s.y0) / s.alto, 0, 1); A, D = s.seccion(h); zf, y, A, D = np.broadcast_arrays(zf, y, A, D); k = zf * 2 - 1
        return np.stack([lado * A * np.maximum(1 - np.abs(k) ** s.ex, 0) ** (1 / s.ex), y, s.espalda(y) + D * zf], -1)

    def cuerpo(s, uv, tapa="fondo", nt=29, h=None):
        """paredes, fondo y techo"""
        t = np.linspace(0, 1, nt); h = np.array([0, .015, .05, .13, .28, .45, .62, .78, .88, .94, .98, 1.]) if h is None else np.asarray(h, float)
        A, H = np.meshgrid(t, h, indexing="ij"); X = s.punto(A, H); ps = [Te.malla(X, M.al_rect(np.stack([A, 1 - H], -1), uv), True, ref=X.mean((0, 1)))]
        for j, n in ((0, -1), (-1, 1)): o = X[:-1, j]; q = (o - o.min(0)) / np.ptp(o, axis=0).clip(1e-6); ps.append(Te.tapa(o, M.al_rect(q[:, [0, 2]], tapa), [0, n, 0]))
        return ps

    def y(s, k): return s.y0 + k * s.alto

    def bolsillo(s, x0, ancho, k0, k1, alto, uv, nu=11, nv=9, panza=.2, sem=1, dura=7, fuera=-.003):
        """almohada en la cara de atrás. x0 y ancho en medios anchos del saco"""
        def base(S, Tt): x, y = (x0 + S * ancho) * s.a, mezcla(s.y(k0), s.y(k1), (Tt + 1) / 2); return np.stack([x, y, s.atras(x, y) + fuera], -1)
        return M.almohada(base, lambda S, Tt: np.broadcast_to(np.array([0, 0, 1.]), S.shape + (3,)), alto, uv, nu, nv, panza, sem, dura)

    def lateral(s, lado, k0, k1, alto, uv, nu=9, nv=8, panza=.2, sem=4, dura=7, medio=.36):
        def base(S, Tt): return s.costado(.5 + S * medio, mezcla(s.y(k0), s.y(k1), (Tt + 1) / 2), lado) - np.array([lado * .003, 0, 0])
        return M.almohada(base, lambda S, Tt: np.broadcast_to(np.array([lado * 1., 0, 0]), S.shape + (3,)), alto, uv, nu, nv, panza, sem, dura)

    def bajada(s, x0, k1, k0, ancho, uv="cinta", fuera=.004, grueso=.0024, n=16, extra=None):
        """cinta vertical por la cara de atrás, de k1 a k0"""
        y = np.linspace(s.y(k1), s.y(k0), n); x = np.full(n, x0 * s.a); z = s.atras(x, y) + fuera + (0 if extra is None else extra(np.linspace(k1, k0, n)))
        C = np.stack([x, y, z], -1); tg = uni(np.gradient(C, axis=0)); N = np.stack([tg[:, 0], tg[:, 2], -tg[:, 1]], -1); N *= np.sign(N[:, 2:]); N = uni(N); return M.cinta(C, N, ancho, uv, grueso, .8), C, N


def caja(c, m, uv, giro=None, bisel=.12):
    """caja biselada suelta con sus seis caras. c centro, m medias medidas"""
    m = np.asarray(m, float); k = m.min() * bisel * 2; G = np.eye(3) if giro is None else giro; ps = []; u0, v0, u1, v1 = M.R[uv]; c = np.asarray(c, float)
    q = np.array([[-1, -1], [1, -1], [1, 1], [-1, 1]])
    for i in range(3):
        for sg in (1, -1):
            j, l = [(1, 2), (2, 0), (0, 1)][i]; e = np.zeros(3); e[i] = sg; J, L = np.eye(3)[j], np.eye(3)[l]
            X = np.array([e * m[i] + J * s * (m[j] - k) + L * t * (m[l] - k) for s, t in q])
            a, b = [(q[:, 1] * -sg, q[:, 0]), (q[:, 1], q[:, 0]), (q[:, 0] * sg, q[:, 1])][i]
            U = np.stack([mezcla(u0 + .004, u1 - .004, (a + 1) / 2), mezcla(v1 - .004, v0 + .004, (b + 1) / 2)], -1)
            ps.append(K.al_derecho(dict(v=c + X @ G.T, n=np.tile(G @ e, (4, 1)), uv=U, tri=np.array([[0, 1, 2], [0, 2, 3]]))))
    # biseles: envolvente de los 24 puntos, menos las seis caras
    V = np.concatenate([(p["v"] - c) @ G for p in ps]); hull = ConvexHull(V); v, n, t = [], [], []
    for z, eq in zip(hull.simplices, hull.equations):
        if np.abs(eq[:3]).max() < .98: t.append([len(v), len(v) + 1, len(v) + 2]); v += list(V[z]); n += [eq[:3]] * 3
    v, n = np.array(v), np.array(n); U = np.stack([(u0 + u1) / 2 + v[:, 0] / m[0] * (u1 - u0) * .46, (v0 + v1) / 2 - v[:, 1] / m[1] * (v1 - v0) * .46], -1)
    ps.append(K.al_derecho(dict(v=c + v @ G.T, n=n @ G.T, uv=U, tri=np.array(t)))); return K.juntar(*ps)


def tubo(C, r, uv, na=8, tapas=True, uvt=None):
    C = np.asarray(C, float); n = len(C); r = np.broadcast_to(r, (n,)); t = uni(np.gradient(C, axis=0)); B = [uni(np.cross(t[0], [.13, .3, 1.] if abs(t[0][2]) < .9 else [1., .2, .1]))]
    for i in range(1, n): B.append(uni(B[-1] - t[i] * (B[-1] @ t[i])))
    B = np.array(B); E = np.cross(t, B); a = np.linspace(0, 2 * np.pi, na + 1); d = B[:, None] * np.cos(a)[None, :, None] + E[:, None] * np.sin(a)[None, :, None]; X = C[:, None] + d * r[:, None, None]
    u0, v0, u1, v1 = M.R[uv]; V, U = np.meshgrid(np.linspace(v0 + .003, v1 - .003, n), np.linspace(u0 + .003, u1 - .003, na + 1), indexing="ij")
    m = Te.malla(X, np.stack([U, V], -1), False, True, C[:, None]); m["n"] = d.reshape(-1, 3).copy(); ps = [K.al_derecho(m)]
    if tapas:
        for i, s in ((0, -1), (-1, 1)): q = np.stack([np.cos(a[:-1]), np.sin(a[:-1])], -1) * .5 + .5; ps.append(Te.tapa(X[i, :-1], M.al_rect(q, uvt or uv), t[i] * s))
    return K.juntar(*ps)


def torno(c, eje, frente, perfil, uv, na=18):
    """cuerpo de revolución: perfil [(radio, alto)...], cantos marcados; la textura va a lo largo del perfil"""
    perfil = np.asarray(perfil, float); eje = uni(np.asarray(eje, float)); f = np.asarray(frente, float); f = uni(f - eje * (f @ eje)); g = np.cross(eje, f); a = np.linspace(0, 2 * np.pi, na + 1)
    d = f[None] * np.cos(a)[:, None] + g[None] * np.sin(a)[:, None]; L = np.r_[0, np.cumsum(np.hypot(*np.diff(perfil, axis=0).T))]; L /= L[-1]; ps = []; medio = c + eje * perfil[:, 1].mean()
    for i in range(len(perfil) - 1):
        q = perfil[i:i + 2]; X = c + d[:, None] * q[None, :, :1] + eje * q[None, :, 1:]; U = np.stack(np.broadcast_arrays((a / (2 * np.pi))[:, None], L[None, i:i + 2]), -1)
        m = Te.malla(X, M.al_rect(U, uv), True, False, medio); dp = q[1] - q[0]; z = np.array([dp[1], -dp[0]]); z = z / (np.linalg.norm(z) + 1e-12); m["n"] = np.repeat(d * z[0] + eje * z[1], 2, 0); ps.append(K.al_derecho(m))
    return K.juntar(*ps)


def bola(c, r, uv, giro=None, nu=10, nv=8, bultos=0., sem=1):
    a = np.linspace(0, 2 * np.pi, nu + 1); b = np.linspace(.02, np.pi - .02, nv); A, B = np.meshgrid(a, b, indexing="ij"); d = np.stack([np.cos(A) * np.sin(B), np.cos(B), np.sin(A) * np.sin(B)], -1)
    f = 1 + bultos * np.sin(d[..., 0] * 5 + sem) * np.cos(d[..., 1] * 4 + sem * 2); G = np.eye(3) if giro is None else giro; X = c + (d * f[..., None] * np.asarray(r)) @ G.T
    return Te.malla(X, M.al_rect(np.stack([A / (2 * np.pi), B / np.pi], -1), uv), True, False, np.asarray(c))


def giro(ex=0., ey=0., ez=0.):
    c, s = np.cos([ex, ey, ez]), np.sin([ex, ey, ez])
    return np.array([[c[2], -s[2], 0], [s[2], c[2], 0], [0, 0, 1]]) @ np.array([[c[1], 0, s[1]], [0, 1, 0], [-s[1], 0, c[1]]]) @ np.array([[1, 0, 0], [0, c[0], -s[0]], [0, s[0], c[0]]])


# ---------------------------------------------------------------- lo que sujeta
def repartir(C, n): q = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]; return np.stack([np.interp(np.linspace(0, q[-1], n), q, C[:, j]) for j in range(3)], -1)


def tender(c, G, n=80, aire=AIRE, guia=(.04, .014, .006)):
    """elástico tenso que pasa cerca de los puntos G sin meterse en el cuerpo -> camino y normales"""
    G = np.asarray(G, float); C = repartir(G, 24)
    for m, vueltas, gu in ((24, 220, guia[0]), (46, 220, guia[1]), (n, 180, guia[2])):
        C = repartir(C, m); G0 = repartir(G, m)
        for r in range(vueltas):
            C[1:-1] += .45 * ((C[:-2] + C[2:]) / 2 - C[1:-1]); C[1:-1] += gu * (G0[1:-1] - C[1:-1]); d, nn = c(C); k = np.clip(aire - d, 0, .02); k[0] = k[-1] = 0; C += nn * k[:, None]
            if r % 40 == 39: C = repartir(C, m)
    d, nn = c(C); return C, uni(gaussian_filter1d(nn, 3, axis=0, mode="nearest"))


def pesos_saco(c, b):
    """el bolso va tieso: los pesos de la columna a su altura, bien repartidos"""
    yy = np.linspace(b.y0 - .02, b.y1 + .05, 30); W = c.pesos(np.stack([np.zeros(30), np.clip(yy, None, c.art["HombroDer"][1]), b.espalda(np.clip(yy, b.y0, b.y1))], -1)); W[:, 3:] = 0; W /= W.sum(1, keepdims=True)
    W = mezcla(W, W.mean(0), .65); W = gaussian_filter1d(W, 4, axis=0, mode="nearest"); return lambda y: np.stack([np.interp(y, yy, W[:, j]) for j in range(12)], -1)


def tramo(C, N, a, z, n):
    q = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]; k = np.linspace(a, z, n); return np.stack([np.interp(k, q, C[:, j]) for j in range(3)], -1), uni(np.stack([np.interp(k, q, N[:, j]) for j in range(3)], -1))


def correas(c, b, pesar, ancho=.027, grueso=.010, uv="acolchado", cinta="cinta", metal="metal", camino=None):
    """las dos correas de una mochila. Con uv=None va una cinta sola (lona o cuero) de punta a punta"""
    ps = []; e = b.e
    for l in (1, -1):
        C, N = (camino or M.camino)(c, b, l); q = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]; L = q[-1]; H = c.art["HombroDer"]
        corte = float(q[np.argmax((np.arange(len(C)) > np.argmax(C[:, 1])) & (C[:, 1] < H[1] - .135 * e))]); w = .0115 * e ** .5
        o, n = tramo(C, N, corte - .018, corte - .014, 2); tg = uni(o[1] - o[0]); n = uni(n[0] - tg * (n[0] @ tg)); ejes = (np.cross(tg, n), tg, n)
        if uv:
            C1, N1 = tramo(C, N, 0, corte, 24); p, lev = M.tira_acolchada(c, C1, N1, ancho * e ** .6, grueso, l); k1, n1 = tramo(C, N, corte - .028, L, 22); k1 = k1 + n1 * (.0045 * np.interp(np.arange(22), [0, 3], [2.6, .3]))[:, None]
            sube = .0125 + float(np.interp(corte - .018, np.linspace(0, corte, 24), lev[:, 3:5].mean(1))); corr = [p, M.cinta(k1, n1, w, cinta), M.bloque(o[0] + n * sube, ejes, np.array((.0165, .013, .007)) * e ** .5, uv=metal)]
        else:
            C1, N1 = tramo(C, N, 0, L, 46); corr = [M.cinta(C1 + N1 * .002, N1, ancho * e ** .5, cinta, grueso), M.bloque(o[0] + n * (.002 + grueso), ejes, np.array((ancho * 1.25 * e ** .5, .012, .005)), uv=metal)]
        co = K.juntar(*corr); W = c.pesos(co["v"]); cerca = suave(.050, .0, np.minimum(np.linalg.norm(co["v"] - C[0], axis=1), np.linalg.norm(co["v"] - C[-1], axis=1)))[:, None]; co["W"] = W * (1 - cerca) + pesar(co["v"][:, 1]) * cerca; ps.append(co)
    return ps


def barrido_cinto(C, N, medio, grueso, uv, largo=1.):
    u0, v0, u1, v1 = M.R[uv]; return Te.barrido(C, N, np.array([[-medio, 0], [-medio, grueso * .7], [-medio * .86, grueso], [medio * .86, grueso], [medio, grueso * .7], [medio, 0]]), (u0 + .004, v0 + .003), (u0 + largo * (u1 - u0) - .004, v1 - .003), bool(np.allclose(C[0], C[-1])))


def lazo(c, y, fuera, medio, grueso, uv, n=64, caida=0.):
    """cinto alrededor de la cintura (adelante puede bajar `caida`). Devuelve malla y una función ángulo -> (punto, afuera, arriba)"""
    th = np.linspace(-np.pi, np.pi, 121); yy = y - caida * suave(.2, 1., np.cos(th)); r = np.maximum.reduce([c.radio(th, yy + d) for d in (-medio * .8, 0, medio * .8)]); z = np.interp(yy, c.Y, c.zc)
    X = np.stack([np.sin(th) * r, -np.cos(th) * r], -1); h = X[ConvexHull(X).vertices]; h = np.concatenate([h, h[:1]]); s = np.r_[0, np.cumsum(np.hypot(*np.diff(h, axis=0).T))]; q = np.stack([np.interp(np.linspace(0, s[-1], 721), s, h[:, j]) for j in (0, 1)], -1)
    a = np.arctan2(q[:, 0], -q[:, 1]); o = np.argsort(a); rr = np.interp(th, a[o], np.hypot(*q[o].T), period=2 * np.pi); rr = gaussian_filter1d(np.r_[rr[:-1], rr[:-1], rr[:-1]], 1.5); rr = np.r_[rr[120:240], rr[120]] + fuera
    def f(t): R = np.interp(t, th, rr, period=2 * np.pi); return np.stack([np.sin(t) * R, np.interp(t, th, yy, period=2 * np.pi), np.interp(t, th, z, period=2 * np.pi) - np.cos(t) * R], -1)
    def en(t):
        t = np.asarray(t, float); tg = uni(f(t + .02) - f(t - .02)); n = uni(np.cross(tg, [0, 1., 0])); n = n * np.sign((n * np.stack([np.sin(t), 0 * t, -np.cos(t)], -1)).sum(-1, keepdims=True)); u = uni(np.cross(n, tg)); return f(t), n, u * np.sign(u[..., 1:2])
    C, N, _ = en(np.linspace(-np.pi, np.pi, n + 1)); C[-1] = C[0]; N[-1] = N[0]; return barrido_cinto(C, N, medio, grueso, uv), en


def colgado(en, t, m, alto, uv, baja=0., nu=9, nv=8, dura=7, panza=.15, sem=3, fuera=.004):
    """bolsita acolchada sobre el cinto en el ángulo t. m = (medio ancho, medio alto)"""
    p, n, _ = en(np.array([t])); p, n, u = p[0], n[0], np.array([0, 1., 0]); l = uni(np.cross(u, n))
    def base(S, Tt): return p + u * baja + n * fuera + l * (S * m[0])[..., None] + u * (Tt * m[1])[..., None] - n * (np.abs(S) ** 2 * m[0] ** 2 / .32)[..., None]
    return M.almohada(base, lambda S, Tt: np.broadcast_to(n, S.shape + (3,)), alto, uv, nu, nv, panza, sem, dura), p + u * baja, n, u, l


def rigido(c, p, donde=None):
    """pesos iguales para toda la pieza: los de su punto medio"""
    W = c.pesos((p["v"].mean(0) if donde is None else np.asarray(donde, float))[None]); W[:, 3:8] = 0; W /= W.sum(1, keepdims=True); p["W"] = np.repeat(W, len(p["v"]), 0); return p


def con_pesos(c, p): p["W"] = c.pesos(p["v"]); return p


# ---------------------------------------------------------------- guardar
def guardar(nombre, armar, cuerpos, **datos):
    for cu in cuerpos:
        c = Cuerpo(cu); m = armar(c); d, _ = c(m["v"]); m2 = armar(Cuerpo(cu, True)); assert len(m2["v"]) == len(m["v"]), nombre + ": cambia la cantidad de puntos"
        de = np.clip(m2["v"] - m["v"], -TOPE, TOPE); m["col"] = np.concatenate([np.ones((len(de), 1)), de / TOPE * .5 + .5], 1); L = 1000 * np.linalg.norm(de, axis=1)
        print("  ", nombre, cu, "triángulos", len(m["tri"]), "metido %.1f%% min %.0f mm" % (100 * (d < -.002).mean(), 1000 * d.min()), "abrigo +%.0f..%.0f mm" % (L.mean(), L.max()), flush=True)
        P.guardar_prenda(nombre, cu, {"equipo": m}, {"colores": ["#ffffff", "#ffffff", "#ffffff"], **datos})


# ---------------------------------------------------------------- pintura
def rgb(h): return np.array([int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)])
def raya(d, a): return np.exp(-(d / a) ** 2)
def pesp(d, l, p=7): return raya(d, .9) * ((l % p) < p * .62)


class Lienzo:
    def __init__(s, sem=1):
        s.C = np.zeros((T, T, 3)) + .4; s.alt = np.zeros((T, T)); s.rug = np.full((T, T), .9); s.met = np.zeros((T, T)); s.fino = Te.ruido(sem + 5, .8); s.mu = Te.ruido(sem, 10, 35, 60); s.m2 = Te.ruido(sem + 9, 22, 70); s.m3 = Te.ruido(sem + 17, 3, 8); s.y, s.x = np.mgrid[0:T, 0:T].astype(float)

    def r(s, n):
        u0, v0, u1, v1 = M.R[n]; i = (slice(max(0, round(v0 * T) - 1), min(T, round(v1 * T) + 1)), slice(max(0, round(u0 * T) - 1), min(T, round(u1 * T) + 1))); h, w = s.alt[i].shape; yy, xx = np.mgrid[0:h, 0:w].astype(float); return i, xx, yy, w, h

    def lona(s, n, color, trama=1.):
        i, *_ = s.r(n); t = .5 + .25 * np.sin(s.x[i] * np.pi / 1.5) + .25 * np.sin(s.y[i] * np.pi / 1.5); f = .82 + .16 * s.fino[i] + .08 * t * trama + .42 * (s.mu[i] - .5)
        s.C[i] = rgb(color) * f[..., None]; s.alt[i] = s.fino[i] * .7 + t * .6 * trama + 2.2 * s.m2[i]; s.rug[i] = .94; s.met[i] = 0; return s

    def cuero(s, n, color, brillo=.55):
        i, *_ = s.r(n); g = s.m3[i]; f = .90 + .30 * (g - .5) + .55 * (s.mu[i] - .5) + .10 * s.fino[i]; s.C[i] = rgb(color) * f[..., None]; s.alt[i] = 1.6 * g + .5 * s.fino[i]; s.rug[i] = np.clip(brillo + .25 * (s.mu[i] - .3), .3, .95); s.met[i] = 0; return s

    def metal(s, n, color, oxido=.0, rug=.42, met=.8, pintura=None, salta=.35):
        """chapa pelada, o pintada (pintura) y saltada; con óxido"""
        i, xx, yy, w, h = s.r(n); base = rgb(color) * (.9 + .15 * s.fino[i] + .25 * (s.mu[i] - .5))[..., None]; al = .4 * s.fino[i]; ru = rug + .2 * (s.mu[i] - .5); ox = suave(1 - oxido, 1 - oxido + .16, s.mu[i] * .7 + s.m3[i] * .5)
        base = base * (1 - ox[..., None]) + rgb("#6a3a20") * ((.6 + .7 * s.m3[i]) * ox)[..., None]; ru = np.maximum(ru, ox * .9); me = met * (1 - ox * .9)
        if pintura:
            q = suave(1.05 - salta, 1.09 - salta, s.m3[i] * .75 + s.mu[i] * .45); p = rgb(pintura) * (.9 + .10 * s.fino[i] + .22 * (s.mu[i] - .5))[..., None]
            base = p * (1 - q[..., None]) + base * q[..., None]; ru = np.where(q > .5, ru, .48 + .2 * s.mu[i]); me = me * q; al = al + 1.4 * (1 - q)
        s.C[i] = base; s.alt[i] = al; s.rug[i] = ru; s.met[i] = me; return s

    def ribete(s, n, color=None, ancho=6, lados="1111", gasto=.5, hilo=.16):
        i, xx, yy, w, h = s.r(n); d = np.minimum.reduce([a if k == "1" else np.full(a.shape, 1e3) for a, k in zip((xx, w - 1 - xx, yy, h - 1 - yy), lados)]); r = d < ancho; c = s.C[i]
        if color: c[r] = (rgb(color) * (.8 + .25 * s.fino[i] + .3 * (s.mu[i] - .5))[..., None])[r]
        c *= (1 - .32 * raya(d - ancho, 1.6))[..., None]; s.alt[i] += np.where(r, 1.8, 0); a = np.where(np.minimum(xx, w - xx) < np.minimum(yy, h - yy), yy, xx); q = pesp(d - ancho - 4, a); c += (hilo * q)[..., None]; s.alt[i] += .8 * q
        g = (suave(3.5, 0, d + (s.mu[i] - .5) * 6) * gasto)[..., None]; c[:] = c * (1 - g) + np.array([.62, .55, .44]) * g; c *= (1 - .22 * suave(26, 4, d) * s.m2[i])[..., None]; return s

    def mugre(s, n, cuanto=.3, desde=.75, color="#2c2218"):
        i, xx, yy, w, h = s.r(n); q = (cuanto * suave(desde, 1.05, yy / h + (s.mu[i] - .5) * .5))[..., None]; s.C[i] = s.C[i] * (1 - q) + rgb(color) * q; return s

    def pliegues(s, n, k=8, sem=1, alto=2.6):
        i, xx, yy, w, h = s.r(n); g = np.random.default_rng(sem)
        for _ in range(k):
            l = np.exp(-((xx - g.uniform(.05, .95) * w - g.uniform(-.5, .5) * (h - yy)) / g.uniform(3, 6)) ** 2) * suave(.45, 1, yy / h if g.random() < .6 else 1 - yy / h); s.alt[i] += alto * l; s.C[i] *= (1 + .06 * l)[..., None]
        return s

    def dibujar(s, n, f, gasto=.35, rug=None, met=None, alto=0.):
        """f(dibujo PIL, ancho, alto en px x4, imagen) pinta sobre transparente; se pega gastado"""
        i, xx, yy, w, h = s.r(n); im = Image.new("RGBA", (w * 4, h * 4)); f(ImageDraw.Draw(im), w * 4, h * 4, im); a = np.asarray(im.resize((w, h), Image.LANCZOS), float) / 255
        q = a[..., 3] * (1 - suave(1 - gasto * .8, 1.1 - gasto * .8, s.m3[i] * .6 + s.mu[i] * .5)); luz = .86 + .16 * s.fino[i] + .3 * (s.mu[i] - .5); s.C[i] = s.C[i] * (1 - q[..., None]) + a[..., :3] * (luz * q)[..., None]; s.alt[i] += alto * a[..., 3]
        if rug is not None: s.rug[i] = s.rug[i] * (1 - q) + rug * q
        if met is not None: s.met[i] = s.met[i] * (1 - q) + met * q
        return s

    def guardar(s, nombre, f=2.):
        Te.guardar(nombre, s.C, s.alt, rug=np.clip(s.rug, .05, 1), metal=np.clip(s.met, 0, 1), f=f); Image.fromarray((np.clip(s.C, 0, 1) * 255).astype(np.uint8)).save(f"{K.TMP}/tex/_{nombre}_ver.jpg")


def texto(d, xy, t, tam, color, ancla="mm"): d.text(xy, t, font=ImageFont.truetype(FUENTE, int(tam)), fill=color, anchor=ancla)


def estrella(cx, cy, r, giro=0., k=.42): a = np.arange(10) * np.pi / 5 + giro; q = np.where(np.arange(10) % 2 == 0, r, r * k); return [(float(cx + np.sin(t) * z), float(cy - np.cos(t) * z)) for t, z in zip(a, q)]


def correr(piezas):
    """python3 equipo_x.py [textura] [pieza...] [cuerpos...]"""
    a = sys.argv[1:]; cu = [x for x in a if x in CUERPOS] or CUERPOS; pi = [x for x in a if x in piezas] or list(piezas)
    for p in pi:
        at, armar, pintar, datos = piezas[p]; atlas(**at); pintar()
        if "textura" not in a: guardar(p, armar, cu, **datos)
