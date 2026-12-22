"""Ayudas de las piezas duras y de tela de la cabeza y la espalda (lentes, sombreros, mochila): texturas de 512 y barridos."""
import os
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, zoom
import cabeza_comun as K
from cabeza_comun import uni, suave, mezcla

T = 512


def ruido(sem, *escalas, t=T):
    """manchas suaves 0..1 que se repiten en los bordes; escalas en px"""
    g = np.random.default_rng(sem); s = np.zeros((t, t))
    for k, e in enumerate(escalas): q = gaussian_filter(g.random((t, t)), e, mode="wrap"); s += (q - q.mean()) / (q.std() + 1e-9)
    s /= len(escalas) ** .5; return np.clip(.5 + s * .25, 0, 1)


def guardar(nombre, color, altura, ao=None, rug=.85, metal=0., zonas=None, f=2.):
    """color T x T (gris) o T x T x 3; altura en px aprox.; zonas T x T x 3"""
    d = K.TMP + "/tex"; os.makedirs(d, exist_ok=True); color = np.asarray(color, float); t = color.shape[0]
    if color.ndim == 2: color = np.dstack([color] * 3)
    gy, gx = np.gradient(altura); n = np.stack([-gx * f, gy * f, np.ones_like(gx)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
    if ao is None: ao = np.clip(1 + (altura - gaussian_filter(altura, 9)) * .35, .35, 1)
    orm = np.stack([np.broadcast_to(np.asarray(x, float), (t, t)) for x in (ao, rug, metal)], -1)
    def g(x, s): Image.fromarray((np.clip(x, 0, 1) * 255).astype(np.uint8)).save(f"{d}/{nombre}_{s}.png")
    g(color, "color"); g(n * .5 + .5, "normal"); g(orm, "orm")
    if zonas is not None: g(zonas, "zonas")


def malla(X, uv, cierra_u=False, cierra_v=False, ref=None):
    """grilla A x B x 3 -> pieza; ref: centro(s) para saber hacia dónde es afuera"""
    A, B = X.shape[:2]; dA = np.roll(X, -1, 0) - np.roll(X, 1, 0) if cierra_u else np.gradient(X, axis=0); dB = np.roll(X, -1, 1) - np.roll(X, 1, 1) if cierra_v else np.gradient(X, axis=1)
    if cierra_u: dA[0] = dA[-1] = X[1] - X[-2]
    if cierra_v: dB[:, 0] = dB[:, -1] = X[:, 1] - X[:, -2]
    n = uni(np.cross(dA, dB)); r = X.reshape(-1, 3).mean(0) if ref is None else ref
    if (n * (X - r)).sum(-1).mean() < 0: n = -n
    i = np.arange(A * B).reshape(A, B); a, b, c, d = i[:-1, :-1], i[1:, :-1], i[1:, 1:], i[:-1, 1:]; tri = np.concatenate([np.stack([a, b, c], -1).reshape(-1, 3), np.stack([a, c, d], -1).reshape(-1, 3)])
    v = X.reshape(-1, 3); ar = np.linalg.norm(np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]]), axis=1); tri = tri[ar > 1e-10]
    return K.al_derecho(dict(v=v.copy(), n=n.reshape(-1, 3), uv=np.asarray(uv, float).reshape(-1, 2), tri=tri))


def barrido(C, N, perfil, uv0, uv1, cierra=False, ancho=1., alto=1.):
    """perfil P x 2 (de costado, hacia N) recorrido sobre el camino C. uv0..uv1: rectángulo de la textura (u = a lo largo).
    Los cantos quedan marcados: cada lado del perfil tiene su normal, suavizada con la del vecino."""
    C = np.asarray(C, float); T_ = np.gradient(C, axis=0)
    if cierra: T_[0] = T_[-1] = C[1] - C[-2]
    T_ = uni(T_); N = uni(N - T_ * (N * T_).sum(-1, keepdims=True)); B = np.cross(T_, N); p = np.concatenate([perfil, perfil[:1]]); an = np.broadcast_to(ancho, (len(C),))[:, None, None]; al = np.broadcast_to(alto, (len(C),))[:, None, None]
    X = C[:, None] + B[:, None] * p[None, :, :1] * an + N[:, None] * p[None, :, 1:] * al
    L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]; L /= L[-1]; q = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]; q /= q[-1]
    U = np.stack(np.broadcast_arrays(mezcla(uv0[0], uv1[0], L[:, None]), mezcla(uv0[1], uv1[1], q[None])), -1)
    return malla(X, U, cierra, True, C[:, None])


def tapa(X, uv, hacia):
    """polígono convexo cerrado con un abanico"""
    X = np.asarray(X, float); M = len(X); v = np.concatenate([X, X.mean(0, keepdims=True)]); u = np.asarray(uv, float); u = np.concatenate([u, u.mean(0, keepdims=True)]); i = np.arange(M)
    return K.al_derecho(dict(v=v, n=np.tile(uni(np.asarray(hacia, float)), (M + 1, 1)), uv=u, tri=np.stack([i, (i + 1) % M, np.full(M, M)], -1)))


def biselado(a, b, c):
    """rectángulo 2a x 2b con las esquinas cortadas (8 puntos)"""
    return np.array([[-a + c, -b], [a - c, -b], [a, -b + c], [a, b - c], [a - c, b], [-a + c, b], [-a, b - c], [-a, -b + c]])
