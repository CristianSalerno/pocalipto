"""Ropa de abrigo: cáscaras hechas con rayos. Cada prenda es una grilla (filas a lo largo del cuerpo, columnas alrededor) que
sale del eje del cuerpo y se frena a unos centímetros de la piel; después cuelga, se acolcha o se arruga. Es ropa gruesa y tiesa:
no hace falta simularla como la remera, y sale igual de bien en los seis cuerpos."""
import os
from ropa_final import *
OTRO = {"Der": "Izq", "Izq": "Der"}


def ruido3(p, escala, semilla=0):
    """ruido suave -1..1 en 3D (senos mezclados: no hace falta más para arrugas y mechones)"""
    r = np.random.RandomState(semilla); s = 0
    for i in range(5): k = r.randn(3); k /= np.linalg.norm(k); s = s + np.sin((p @ k) * 2 * np.pi / (escala * r.uniform(.7, 1.6)) + r.uniform(0, 7))
    return s / 2.6


def rayo(campo, o, d, afuera, desde=.0, hasta=.62, n=125):
    """Última salida del campo a lo largo de cada rayo: distancia hasta quedar a `afuera` de la piel."""
    t = np.linspace(desde, hasta, n); v = campo(o[..., None, :] + d[..., None, :] * t[:, None]) - np.broadcast_to(afuera, d.shape[:-1])[..., None]; den = v < 0
    i = n - 1 - den[..., ::-1].argmax(-1); hay = den.any(-1); i = np.where(hay, np.minimum(i, n - 2), 0); a = np.take_along_axis(v, i[..., None], -1)[..., 0]; b = np.take_along_axis(v, i[..., None] + 1, -1)[..., 0]
    return np.where(hay, t[i] + (t[1] - t[0]) * np.clip(a / np.minimum(a - b, -1e-9), 0, 1), desde + .01)


def alisa(r, f, c, cierra=True):
    """alisa una grilla (filas, columnas); la última columna repite a la primera si cierra"""
    if not cierra: return nd.gaussian_filter(r, (f, c), mode="nearest")
    q = nd.gaussian_filter(r[:, :-1], (f, c), mode=("nearest", "wrap")); return np.concatenate([q, q[:, :1]], 1)


def cuelga(r, y, caida=.35):
    """la tela gruesa cae casi recta desde donde más sobresale. Filas de abajo (0) hacia arriba."""
    r = r.copy()
    for i in range(len(r) - 2, -1, -1): r[i] = np.maximum(r[i], r[i + 1] - caida * np.maximum(y[i + 1] - y[i], 0))
    return r


def norm_grilla(X, cierra=True):
    a = np.gradient(X, axis=0); b = np.gradient(X, axis=1)
    if cierra: b[:, 0] = b[:, -1] = X[:, 1] - X[:, -2]
    return unidad(np.cross(a, b))


def afuera(N, X, centro):
    return N * np.sign(((X - centro) * N).sum(-1).mean() or 1)


class Prenda:
    """Junta las grillas de una prenda y las guarda."""
    def __init__(s, m): s.m = m; s.s = Salida()
    def g(s, X, U, W, centro, ao=1., cierra=True):
        N = afuera(norm_grilla(X, cierra), X, centro); s.s.grilla(X, N, U, W, ao); return N


def uv_caja(caja, filas, cols, S=1024.):
    """caja (x, y, ancho, alto) en px; filas y cols en 0..1 -> (f, c, 2)"""
    f, c = np.broadcast_arrays(np.atleast_1d(filas)[:, None] if np.ndim(filas) < 2 else filas, np.atleast_1d(cols)[None] if np.ndim(cols) < 2 else cols); return np.stack([caja[0] + c * caja[2], caja[1] + f * caja[3]], -1) / S


def circulo(n, desde=-np.pi, hasta=np.pi): return np.linspace(desde, hasta, n)
def hacia(a): return np.stack([np.sin(a), np.zeros_like(a), -np.cos(a)], -1)   # 0 = frente, + hacia Der (+X)


# ------------------------------------------------------------------ torso
def cuerpo_torso(m, bajo, extra, na=73, nb=26, nc=13, ang=None, lim=None, suav=(1.2, 1.6), vuelo=.0, r=.05):
    """Cáscara del dobladillo (y = bajo) a la base del cuello. extra(y) = holgura en metros.
    -> X (f, c, 3), ang, alt (0 abajo .. 1 en el cuello), fila donde empieza la parte de los hombros, aro del cuello"""
    T = m.torso(r); a = m.art; ys = a["HombroDer"][1] - .105; an = circulo(na) if ang is None else ang; na = len(an); D = hacia(an); yn = a["Cuello"][1] - .012
    y = np.linspace(bajo, ys, nb); cz = np.interp(y, [a["RodillaDer"][1], a["Cadera"][1], a["Pecho"][1], ys], [-.012, a["Cadera"][2] - .005, a["Pecho"][2] - .025, a["HombroDer"][2] - .012])
    O = np.stack([np.zeros(nb), y, cz], -1)[:, None] * np.ones((1, na, 1)); R = rayo(T, O, np.broadcast_to(D, (nb, na, 3)), extra(y)[:, None])
    if bajo < a["MusloDer"][1] - .02:   # por debajo de la entrepierna las dos piernas son un solo bulto
        R = np.maximum(R, nd.grey_dilation(R, (1, 9)) * .97)
    o2 = np.array([0, ys, cz[-1]]); cn = a["Cuello"] * [0, 1, 1]; cn[1] = yn; rn = rayo(m.torso_exacto, np.broadcast_to(cn, (na, 3)), D, .010, hasta=.16); rn = np.maximum(nd.gaussian_filter(rn, 2, mode="wrap"), .062); aro = cn + D * rn[:, None]
    q = aro - o2; Lq = np.linalg.norm(q, axis=1); u1 = q / Lq[:, None]; k = np.linspace(0, 1, nc + 1)[1:]; d = unidad(D[None] * (1 - k)[:, None, None] + u1[None] * k[:, None, None]); Tb = lambda q: np.where(q[..., 1] > yn, 1., T(q))   # sin la papada ni la cara
    R2 = rayo(Tb, np.broadcast_to(o2, d.shape), d, extra(np.full(nc, ys))[:, None] * (1 - .55 * k ** 3)[:, None]); med = np.median(R2, 1, keepdims=True); R2 = np.where(R2 > 1.6 * med, med, R2)   # el que se escapa y pega en la pera
    w = suave(.55, 1, k)[:, None]; R2 = R2 * (1 - w) + Lq[None] * w
    Rt = np.concatenate([R, R2]); al = np.r_[y, ys + k * .16]; Rt = cuelga(Rt, al); Rt = alisa(Rt, *suav); Rt[-1] = Lq
    if vuelo: Rt = Rt + vuelo * suave(a["Cadera"][1] + .06, bajo, al)[:, None]
    OO = np.concatenate([O, np.broadcast_to(o2, d.shape)]); DD = np.concatenate([np.broadcast_to(D, (nb, na, 3)), d])
    return dict(X=OO + DD * Rt[..., None], O=OO, D=DD, R=Rt, an=an, y=al, k=np.linspace(0, 1, nb + nc), nb=nb, aro=aro, cn=cn, ys=ys, bajo=bajo)


def pesos_cuerpo(m, X, falda=True):
    f, c = X.shape[:2]; x = X.reshape(-1, 3); W = pesos_de(m, x, m.brazo < .5, .045); a = m.art
    # el brazo solo tira de la tela cerca del hombro: ni del frente ni de los costados (si no, al levantarlo se lleva el abrigo)
    S_ = a["HombroDer"]; q = suave(.50 * S_[0], .95 * S_[0], np.abs(x[:, 0])) * suave(S_[1] - .24, S_[1] - .09, x[:, 1]); br = [i for h, i in H.items() if h.startswith(("Hombro", "Codo", "Muneca", "Mano"))]
    W[:, br] *= q[:, None]; W[:, H["Pecho"]] += np.maximum(0, 1 - W.sum(1)) * suave(a["Tronco"][1], a["Pecho"][1], x[:, 1]); W[:, H["Tronco"]] += np.maximum(0, 1 - W.sum(1)); W /= W.sum(1, keepdims=True)
    if falda:   # el faldón: acompaña a los muslos, cada vez más hacia abajo
        t = suave(a["Cadera"][1] + .04, a["RodillaDer"][1] + .12, x[:, 1]); lado = suave(-.075, .075, x[:, 0]); F = np.zeros_like(W); F[:, H["Cadera"]] = 1 - .80 * t; F[:, H["MusloDer"]] = .80 * t * lado; F[:, H["MusloIzq"]] = .80 * t * (1 - lado); k = suave(a["Cadera"][1] + .07, a["Cadera"][1] - .06, x[:, 1])[:, None]; W = W * (1 - k) + F * k
    return W.reshape(f, c, 12)


def manga(m, lado, extra, na=33, nf=30, fin=1., arruga=.004, puno=0., sem=1):
    """Manga entera del hombro a la muñeca. extra(t) = holgura; t: 0 hombro, .5 codo, 1 muñeca."""
    a = m.art; S, E, M = a["Hombro" + lado], a["Codo" + lado], a["Muneca" + lado]; sg = 1 if lado == "Der" else -1; t = np.linspace(-.10, fin, nf); eje = unidad(E - S); S0 = S + np.array([-.012 * sg, .012, 0])
    P0 = np.array([np.interp(t, [-.1, 0, .5, 1, 1.2], np.r_[S0[k] - eje[k] * .03, S0[k], E[k], M[k], M[k] + (M - E)[k] * .4]) for k in range(3)]).T; P0 = nd.gaussian_filter1d(P0, 1.6, axis=0, mode="nearest"); T = unidad(np.gradient(P0, axis=0)); an = circulo(na)
    u = unidad(np.array([0, 0, -1.]) - T * (T @ np.array([0, 0, -1.]))[:, None]); v = np.cross(T, u) ; D = u[:, None] * np.cos(an)[None, :, None] + v[:, None] * np.sin(an)[None, :, None]; O = P0[:, None] * np.ones((1, na, 1))
    R = rayo(m.brazos, O, D, extra(t)[:, None], hasta=.17, n=70); med = np.median(R, 1, keepdims=True); R = np.clip(R, med * .72, med * 1.35); R = alisa(R, 1.1, 1.5)
    # arrugas de tela gruesa: apretadas por dentro del codo y en el puño
    dentro = np.cos(an)[None]; cod = np.exp(-((t - .5) / .10) ** 2)[:, None]; pu = np.exp(-((t - fin) / .16) ** 2)[:, None]; X0 = O + D * R[..., None]; q = ruido3(X0 * [1, 1.0, 1], .11, sem); R = R + arruga * (cod * (1.1 * np.sin((t[:, None] - .5) * 95 + 1.2 * q) * (.55 + .45 * dentro)) + pu * 1.1 * np.sin((t[:, None]) * 75 + 1.7 * q) + .8 * q)
    if puno: R[-1] -= puno; R[-2] -= puno * .3
    X = O + D * R[..., None]; sel = (m.W[:, H["Hombro" + lado]] + m.W[:, H["Codo" + lado]]) > .10; W = pesos_de(m, X.reshape(-1, 3), sel, .035).reshape(nf, na, 12); W = nd.gaussian_filter1d(W, 1.0, axis=0, mode="nearest")
    return dict(X=X, O=O, D=D, R=R, t=t, an=an, W=W, T=T)


def ao_de(R, k=26., tope=.55, sf=2.5, sc=2.5):
    return np.clip(1 - np.clip((alisa(R, sf, sc) - R) * k, 0, tope), .3, 1)


def canto(X, W, U, centro, prenda, adentro=.012, sube=.05, abajo=True, ao=.45):
    """vuelta para adentro del último borde: grosor y un pedazo de forro"""
    X_ = X if abajo else X[::-1]; a = X_[0]; c = centro if np.ndim(centro) == 2 else np.broadcast_to(centro, a.shape); d = unidad(c - a); v = unidad(X_[1] - a); U0 = U[0 if abajo else -1]; W0 = W[0 if abajo else -1]
    # el forro sube pegado a la propia tela, siempre un poco más adentro que ella
    paso = np.linalg.norm(X_[1:6] - X_[:5], axis=-1).mean(); j = min(max(1, int(round(sube / paso))), len(X_) - 1); arriba = X_[j] + d * (adentro * 1.15)
    G = np.stack([a, a + d * adentro * .5 - v * adentro * .35, a + d * adentro, arriba]); n = np.stack([-d, -v, unidad(d - v * .3), d]); u = np.repeat(U0[None], 4, 0) + 0
    prenda.s.grilla(G, n, u, np.repeat(W0[None], 4, 0), np.array([.9, .8, ao, ao * .7])[:, None] * np.ones((1, a.shape[0])))


def tubito(prenda, C, r, W, caja, na=7, S=1024., ao=1., puntas=True):
    """cordón o palito a lo largo de C (n, 3)"""
    C = np.asarray(C, float); T = unidad(np.gradient(C, axis=0)); b = unidad(np.cross(T, [.13, .3, 1.])); c = np.cross(T, b); a = circulo(na); r = np.broadcast_to(r, (len(C),)); d = b[:, None] * np.cos(a)[None, :, None] + c[:, None] * np.sin(a)[None, :, None]; X = C[:, None] + d * r[:, None, None]; U = uv_caja(caja, np.linspace(0, 1, len(C)), np.linspace(0, 1, na), S)
    if puntas: X = np.concatenate([X[:1] * 0 + C[0], X, X[:1] * 0 + C[-1]]); d = np.concatenate([d[:1] - T[0], d, d[:1] * 0 + T[-1]]); U = np.concatenate([U[:1], U, U[-1:]]); W = np.concatenate([np.atleast_2d(W)[:1], W, W[-1:]]) if np.ndim(W) == 2 else W
    WW = np.broadcast_to(W, (len(X), 12)) if np.ndim(W) == 1 else W; prenda.s.grilla(X, unidad(d), U, np.repeat(WW[:, None], na, 1), ao)
