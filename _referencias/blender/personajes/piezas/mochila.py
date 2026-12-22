"""Mochila militar verde oliva, una malla por cuerpo.   python3 mochila.py [textura] [cuerpos...]
Bolso (caja blanda apoyada en la espalda), tapa con dos cintas y hebillas, dos bolsillos atrás (el de arriba con parche), uno a cada lado,
manija y correas acolchadas que rodean el hombro y vuelven por debajo del brazo. Si la remera del cuerpo ya existe, se apoya por encima."""
import os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, gaussian_filter1d
from scipy.spatial import cKDTree
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cabeza_comun as K, cabeza_tela as Te
from cabeza_comun import P, suave, mezcla, uni
CUERPOS = ["neutro", "gordo", "flaco", "enano", "gorda", "flaca"]; T = Te.T; AIRE = .011
# rectángulos de la textura: u0, v0, u1, v1
R = dict(bolso=(0, 0, 1, .34), abajo=(0, .345, .52, .655), arriba=(.53, .345, 1, .575), lado=(.53, .585, .765, .80), fondo=(.775, .585, 1, .80), tapa=(0, .665, .52, .86), acolchado=(0, .87, 1, .935), cinta=(0, .94, 1, .965), plastico=(0, .972, .5, 1))


def al_rect(q, r, m=.004): u0, v0, u1, v1 = R[r]; q = np.clip(q, 0, 1); return np.stack([mezcla(u0 + m, u1 - m, q[..., 0]), mezcla(v0 + m, v1 - m, q[..., 1])], -1)


# ---------------------------------------------------------------- el cuerpo donde se apoya
class Tronco:
    def __init__(s, nombre):
        c = P.cuerpo(nombre); s.art = c["art"]; W = c["W"]; q = W[:, [5, 7]].sum(1) + W[:, [4, 6]].sum(1) < .55; t = c["tri"][q[c["tri"]].all(1)]; v, n = K._muestras(c["v"], c["n"], t, .007)
        s.v, s.n = v, n; s.a = cKDTree(v); s.Wv, s.W = cKDTree(c["v"][q]), W[q]; s.ropa = None
        s.con_ropa = False
        try:
            p, d = P.leer(f"torso_remera_{nombre}"); k = d["partes"][0]; w = p[k + "pesos"] * np.isin(p[k + "huesos"], [4, 5, 6, 7]); q = w.sum(1) < .55; t = p[k + "idx"] if k + "idx" in p else p[k + "tri"]; t = t.reshape(-1, 3); t = t[q[t].all(1)]
            v2, n2 = K._muestras(p[k + "v"], p[k + "n"], t, .007); s.v, s.n = np.concatenate([v, v2]), np.concatenate([n, n2]); s.a = cKDTree(s.v); s.con_ropa = True
        except Exception: pass

    def __call__(s, p):
        """distancia con signo (el punto más metido de los de alrededor manda) y normal suave"""
        p = np.asarray(p, float); f = p.shape[:-1]; q = p.reshape(-1, 3); d, i = s.a.query(q, 10); e = ((q[:, None] - s.v[i]) * s.n[i]).sum(-1); w = 1 / (d + .004) ** 2; n = uni((s.n[i] * w[..., None]).sum(1)); w /= w.sum(1, keepdims=True)
        e = (e * w).sum(1); return np.where(d[:, 0] > .02, np.sign(e) * d[:, 0], e).reshape(f), n.reshape(f + (3,))

    def pesos(s, p):
        d, i = s.Wv.query(p.reshape(-1, 3), 12); w = 1 / (d + .01) ** 2; w /= w.sum(1, keepdims=True); W = (s.W[i] * w[..., None]).sum(1)
        for h in (4, 5, 6, 7): W[:, 2] += W[:, h] * .5; W[:, h] *= .5   # la correa patina: sigue al hombro a medias
        return W

    def espalda(s, y, ancho):
        """z de la espalda a cada altura: lo que más sale en todo el ancho"""
        q = (np.abs(s.v[:, 0]) < ancho) & (s.v[:, 2] > -.06) & (s.n[:, 2] > .1); v = s.v[q]; return np.array([v[np.abs(v[:, 1] - b) < .012][:, 2].max(initial=-.05) for b in y])


def envolvente(y, z):
    """una mochila no copia la cintura: tensa la línea entre lo que más sale"""
    i = [0]
    while i[-1] < len(y) - 1: k = i[-1]; m = (z[k + 1:] - z[k]) / (y[k + 1:] - y[k]); i.append(k + 1 + int(np.argmax(m)))
    return np.interp(y, y[i], z[i])


# ---------------------------------------------------------------- piezas blandas
class Bolso:
    """caja blanda: a cada altura una superelipse; más llena abajo, redonda arriba, un poco vencida"""
    def __init__(s, c):
        a = c.art; s.c = c; s.e = e = (a["HombroDer"][1] - a["Cadera"][1]) / .449; s.y0 = a["Cadera"][1] + .055 * e; s.y1 = a["HombroDer"][1] + .058 * e; s.alto = s.y1 - s.y0; m = np.abs(c.v[:, 1] - mezcla(a["Cadera"][1], a["HombroDer"][1], .45)) < .02; gordura = np.clip(np.quantile(np.abs(c.v[m, 0]), .97) / .165, 1, 1.45); s.a = a["HombroDer"][0] * .90 * (.35 + .65 * min(1.1, e)) * (1 + .45 * (gordura - 1)); s.d = .172 * e ** .7 * (1 + .2 * (gordura - 1))
        y = np.linspace(s.y0 - .02, s.y1 + .02, 60); z = c.espalda(y, s.a * .62); s.Y, s.Z = y, gaussian_filter1d(envolvente(y, z), 3, mode="nearest") + AIRE * .7

    def espalda(s, y): return np.interp(y, s.Y, s.Z)

    def seccion(s, h):
        """h 0..1 -> medio ancho, fondo"""
        k = [0, .015, .05, .12, .30, .55, .78, .90, .965, 1.]; return s.a * np.interp(h, k, [.70, .84, .94, .99, 1.02, 1., .95, .88, .74, .50]), s.d * np.interp(h, k, [.62, .80, .93, 1.0, 1.07, 1.02, .92, .82, .66, .42])

    def punto(s, t, h):
        """t vuelta (0 = medio de la espalda del personaje, .5 = lo de más atrás), h altura"""
        A, D = s.seccion(h); w = (t * 2 - .5) * np.pi; c, q = np.cos(w), np.sin(w); e = 2 / 3.6; x = A * np.sign(c) * np.abs(c) ** e; z = np.sign(q) * np.abs(q) ** e; y = s.y0 + h * s.alto
        z = s.espalda(y) + D * (z + 1) / 2 + .004 * np.sin(h * 14 + x * 30) * (q > 0) + .004 * np.sin(h * 23 - x * 41) * (q > 0); return np.stack([x + .005 * np.sin(h * 3 + 1) * h, y - .008 * (q > 0) * np.abs(x / s.a) * (h > .5), z], -1)

    def atras(s, x, y):
        h = np.clip((y - s.y0) / s.alto, 0, 1); A, D = s.seccion(h); return s.espalda(y) + D * (1 + np.maximum(1 - np.abs(x / A) ** 3.6, 0) ** (1 / 3.6)) / 2

    def costado(s, zf, y, lado):
        """zf 0..1 de adelante hacia atrás -> punto del costado"""
        h = np.clip((y - s.y0) / s.alto, 0, 1); A, D = s.seccion(h); k = zf * 2 - 1; return np.stack([lado * A * np.maximum(1 - np.abs(k) ** 3.6, 0) ** (1 / 3.6), y, s.espalda(y) + D * zf], -1)


def almohada(base, normal, alto, uvr, nu, nv, panza=.25, sem=0, dura=7):
    """bolsillo acolchado: base(s, t) -> punto de la tela de abajo, s y t en -1..1 (t = 1 arriba)"""
    def pasos(n): k = np.linspace(-1, 1, n - 2); k = np.sign(k) * np.abs(k) ** .8 * .93; return np.r_[-1, k, 1]
    S, Tt = np.meshgrid(pasos(nu), pasos(nv), indexing="ij"); redondo = 1 - .055 * np.abs(Tt) ** 8; re2 = 1 - .055 * np.abs(S) ** 8; B = base(S * redondo, Tt * re2); N = normal(S, Tt)
    h = (1 - np.abs(S) ** dura) ** .5 * (1 - np.abs(Tt) ** dura) ** .5 * (1 - panza * Tt - .10 * S ** 2); g = np.random.default_rng(sem); f = g.uniform(0, 6, 4); h = h * (1 + .07 * np.sin(S * 4 + f[0] + Tt * 2) + .05 * np.sin(Tt * 6 + f[1] - S * 2)); X = B + N * (h * alto - .004 * (h < .01))[..., None]
    return Te.malla(X, al_rect(np.stack([(S + 1) / 2, (1 - Tt) / 2], -1), uvr), ref=B.reshape(-1, 3).mean(0) - N.reshape(-1, 3).mean(0) * .3)


def rayo(tris, o, d):
    """primera superficie viniendo de afuera: puntos o (M x 3) con dirección d -> distancia"""
    a, e1, e2 = tris; r = np.full(len(o), np.nan)
    for i in range(len(o)):
        p = np.cross(d, e2); det = (e1 * p).sum(1); det = np.where(np.abs(det) < 1e-14, 1e-14, det); q = o[i] - a; u = (q * p).sum(1) / det; c = np.cross(q, e1); v = (c @ d) / det; t = (e2 * c).sum(1) / det; b = (u >= -1e-6) & (v >= -1e-6) & (u + v <= 1 + 1e-6) & (t > 0)
        if b.any(): r[i] = t[b].min()
    return r


def listones(ps): v = np.concatenate([p["v"][p["tri"]] for p in ps]); return v[:, 0], v[:, 1] - v[:, 0], v[:, 2] - v[:, 0]


def cinta(C, N, ancho, uv="cinta", grueso=.0022, largo=1.):
    u0, v0, u1, v1 = R[uv]; return Te.barrido(C, N, np.array([[-ancho, 0], [-ancho, grueso], [ancho, grueso], [ancho, 0]]), (u0 + .004, v0 + .003), (u0 + largo * (u1 - u0), v1 - .003))


def bloque(c, ejes, m, bisel=.25, uv="plastico"):
    """hebilla de plástico: caja con la cara de arriba biselada. ejes: 3 x 3 (ancho, largo, afuera), m: medias medidas"""
    X, Y, Z = np.asarray(ejes); a, b, h = m; k = min(a, b) * bisel; q = np.array([[-1, -1], [1, -1], [1, 1], [-1, 1]]); base = np.array([X * s * a + Y * t * b for s, t in q]); cara = np.array([X * s * (a - k) + Y * t * (b - k) + Z * h for s, t in q]); medio = base + Z * h * .55; ps = []
    r = R[uv]; uvq = lambda n: np.stack([np.linspace(r[0] + .02, r[0] + .3, n), np.linspace(r[1] + .006, r[3] - .006, n)], -1)
    for A, B in ((base, medio), (medio, cara)):
        for i in range(4):
            j = (i + 1) % 4; f = np.array([A[i], A[j], B[j], B[i]]); n = uni(np.cross(f[1] - f[0], f[2] - f[0])); n = n if n @ f.mean(0) > 0 else -n; ps.append(K.al_derecho(dict(v=c + f, n=np.tile(n, (4, 1)), uv=uvq(4), tri=np.array([[0, 1, 2], [0, 2, 3]]))))
    ps.append(K.al_derecho(dict(v=c + cara, n=np.tile(Z, (4, 1)), uv=uvq(4), tri=np.array([[0, 1, 2], [0, 2, 3]])))); return K.juntar(*ps)


# ---------------------------------------------------------------- correas
def camino(c, b, lado):
    """elástico tenso alrededor del hombro: arriba del bolso -> lomo del hombro -> pecho -> bajo el brazo -> abajo del bolso"""
    H = c.art["HombroDer"]; e = b.e; hx = H[0]; G = np.array([[.40 * b.a, b.y1 - .045 * e, b.espalda(b.y1 - .045 * e) + .006], [hx * .56, H[1] + .055 * e, H[2] + .045], [hx * .62, H[1] + .055 * e, H[2] - .03], [hx * .70, H[1] - .01, H[2] - .12], [hx * .78, H[1] - .11 * e, H[2] - .16], [hx * 1.02, H[1] - .21 * e, H[2] - .10], [hx * 1.12, H[1] - .25 * e, H[2] + .01], [hx * 1.02, mezcla(H[1] - .27 * e, b.y0, .35), H[2] + .10], [.90 * b.a, b.y0 + .035 * e, b.espalda(b.y0 + .035 * e) + .012]])
    def repartir(C, n): q = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]; return np.stack([np.interp(np.linspace(0, q[-1], n), q, C[:, j]) for j in range(3)], -1)
    C = repartir(G, 24)
    for m, vueltas, guia in ((24, 260, .04), (46, 260, .014), (90, 200, .006)):
        C = repartir(C, m); G0 = repartir(G, m)
        for r in range(vueltas):
            C[1:-1] += .45 * ((C[:-2] + C[2:]) / 2 - C[1:-1]); C[1:-1] += np.array([1.5, .7, .7]) * guia * (G0[1:-1] - C[1:-1]); d, n = c(C); k = np.clip(AIRE - d, 0, .02); k[0] = k[-1] = 0; C += n * k[:, None]
            if r % 40 == 39: C = repartir(C, m)
    d, n = c(C); n = uni(gaussian_filter1d(n, 3, axis=0, mode="nearest")); C[:, 0] *= lado; n[:, 0] *= lado; return C, n


def tira_acolchada(c, C, N, ancho, grueso, lado):
    """perfil de almohadilla que se amolda al cuerpo a lo ancho"""
    T_ = uni(np.gradient(C, axis=0)); N = uni(N - T_ * (N * T_).sum(-1, keepdims=True)); B = np.cross(T_, N); s = np.array([-1, -1.0, -.86, -.4, .4, .86, 1.0, 1, .5, -.5, -1]); h = np.array([.1, .55, .95, 1.05, 1.05, .95, .55, .1, 0, 0, .1]); L = np.linspace(0, 1, len(C)); w = ancho * np.interp(L, [0, .12, .8, .95, 1], [.75, 1, 1, .8, .55]); g = grueso * np.interp(L, [0, .06, .9, 1], [.6, 1, 1, .5])
    base = C[:, None] + B[:, None] * s[None, :, None] * w[:, None, None]; m = base * [lado, 1, 1]; lev = np.zeros(base.shape[:2])
    for _ in range(4): d, _n = c((base + N[:, None] * lev[..., None]) * [lado, 1, 1]); lev += np.clip(AIRE * .75 - d, 0, .012)
    lev = gaussian_filter1d(gaussian_filter1d(np.minimum(lev, .022), 1.2, axis=0), .8, axis=1); X = base + N[:, None] * (lev + h[None] * g[:, None])[..., None]
    q = np.r_[0, np.cumsum(np.linalg.norm(np.diff(X[len(X) // 2], axis=0), axis=1))]; U = np.stack(np.broadcast_arrays(L[:, None], np.interp(s, [-1, 1], [.03, .97])[None]), -1); return Te.malla(X, al_rect(U, "acolchado"), False, True, C[:, None] + N[:, None] * grueso * .4), lev


# ---------------------------------------------------------------- todo junto
def armar(nombre):
    c = Tronco(nombre); b = Bolso(c); e = b.e; ps = []; fijo = []
    def suma(p): fijo.append(p); return p
    # bolso: paredes y fondo
    t = np.linspace(0, 1, 29); h = np.array([0, .015, .05, .13, .28, .45, .62, .78, .88, .94, .98, 1.]); A, Hh = np.meshgrid(t, h, indexing="ij"); X = b.punto(A, Hh); suma(Te.malla(X, al_rect(np.stack([A, 1 - Hh], -1), "bolso"), True, ref=X.mean((0, 1))))
    for j, s in ((0, -1), (-1, 1)): o = X[:-1, j]; q = (o - o.min(0)) / np.ptp(o, axis=0).clip(1e-6); suma(Te.tapa(o, al_rect(q[:, [0, 2]], "fondo"), [0, s, 0]))
    atr = lambda a0, y0, y1: (lambda S, Tt: (lambda x, y: np.stack([x, y, b.atras(x, y) - .003], -1))(S * a0, mezcla(y0, y1, (Tt + 1) / 2)))
    zN = lambda S, Tt: np.broadcast_to(np.array([0, 0, 1.]), S.shape + (3,)); ya = lambda k: b.y0 + k * b.alto
    abajo = suma(almohada(atr(b.a * .80, ya(.035), ya(.44)), zN, .044 * e, "abajo", 13, 11, .22, 1)); arriba = suma(almohada(atr(b.a * .64, ya(.475), ya(.735)), zN, .024 * e, "arriba", 11, 8, .18, 2))
    # solapa del bolsillo grande
    so = lambda S, Tt: (lambda x, y: np.stack([x, y, b.atras(x, y) + .040 * e * (1 - np.abs(S * .97) ** 7) ** .5], -1))(S * b.a * .815, mezcla(ya(.315), ya(.445), (Tt + 1) / 2) - .010 * e * (np.abs(S) < .2) * (Tt < 0)); suma(almohada(so, zN, .0085, "tapa", 11, 5, .1, 3, 9))
    for l in (1, -1):
        cb = lambda S, Tt, l=l: b.costado(.5 + S * .36, mezcla(ya(.04), ya(.43), (Tt + 1) / 2), l) - np.array([l * .003, 0, 0]); suma(almohada(cb, lambda S, Tt, l=l: np.broadcast_to(np.array([l * 1., 0, 0]), S.shape + (3,)), .030 * e, "lado", 9, 8, .25, 5 + l))
        cb2 = lambda S, Tt, l=l: b.costado(.5 + S * .37, mezcla(ya(.33), ya(.445), (Tt + 1) / 2), l) + (1 - np.abs(S) ** 7)[..., None] ** .5 * np.array([l * .022 * e, 0, 0]); suma(almohada(cb2, lambda S, Tt, l=l: np.broadcast_to(np.array([l * 1., 0, 0]), S.shape + (3,)), .008, "lado", 7, 4, .1, 7 + l, 9))
    # tapa: se cuelga por arriba y cae atrás
    s = np.array([-1, -.99, -.9, -.6, -.3, 0, .3, .6, .9, .99, 1]); fi = np.array([0, .03, .14, .28, .42, .56, .70, .84, .97, 1., 1.0]); S, F = np.meshgrid(s, fi, indexing="ij"); x = S * b.a * .99; cy, xx = ya(.62), np.clip(np.abs(S), 0, .93)
    def arco(S, F):
        """de arriba-adelante a atrás, por afuera del bolso"""
        k = np.linspace(0, 1, 60); hh = np.r_[np.full(20, 1.), np.linspace(1, .70, 40)]; Q = np.zeros(S.shape + (2,))
        for i in range(S.shape[0]):
            xq = xx[i, 0] * b.a * .90; ah = np.linspace(.70, 1, 40); Ah, Dh = b.seccion(ah); ok = np.maximum(1 - (xq / Ah) ** 3.6, 0) ** (1 / 3.6); y = b.y0 + ah * b.alto; m = xq < Ah * .985; z1, z0 = (b.espalda(y) + Dh * (1 + ok) / 2)[m], (b.espalda(y) + Dh * (1 - ok) / 2)[m]; y = y[m]; linea = np.concatenate([[[y[-1], mezcla(z0[-1], z1[-1], .05)]], np.stack([y, z1], -1)[::-1]])
            q = np.r_[0, np.cumsum(np.linalg.norm(np.diff(linea, axis=0), axis=1))]; Q[i] = np.stack([np.interp(F[i] * q[-1], q, linea[:, j]) for j in (0, 1)], -1)
        return Q
    Q = arco(S, F); tg = np.gradient(Q, axis=1); no = np.stack([tg[..., 1], -tg[..., 0]], -1); no /= np.linalg.norm(no, axis=-1, keepdims=True) + 1e-9; no = no * np.where(no[..., 1:].mean() < 0, -1, 1); gr = .013 * e * (1 - np.abs(S) ** 10) ** .5 * np.interp(F, [0, .03, .97, 1], [.2, 1, 1, .15]) + .002; onda = .0022 * np.sin(S * 5 + F * 7) + .002 * np.sin(S * 9 - F * 4)
    Q = Q + no * (gr + onda * (gr > .008))[..., None]; X = np.stack([x, Q[..., 0] - .012 * e * np.abs(S) ** 6, Q[..., 1]], -1); X[-1:, :, 0] *= .985; X[:1, :, 0] *= .985; X[:, -1, 2] -= .012 * e
    tapa = suma(Te.malla(X, al_rect(np.stack([(S + 1) / 2, F], -1), "tapa"), ref=np.array([0, ya(.75), b.espalda(ya(.75)) + b.d * .4])))
    # cintas de atrás: bajan de la tapa por encima de los bolsillos, con hebilla
    tr = listones(fijo); Z = np.array([0, 0, 1.])
    for l in (1, -1):
        ce = np.array([l * b.a * .47, ya(.56), b.espalda(ya(.56)) + b.d * .45]); an = np.linspace(1.22, -1.17, 60); q = np.stack([an * 0, np.sin(an), np.cos(an)], -1); lej = np.array([(lambda d: 1 - d[0])(rayo(tr, (ce + u)[None], -u)) for u in q]); lej = np.where(np.isfinite(lej), lej, np.nanmedian(lej)); Y, Zz = ce[1] + lej * q[:, 1], ce[2] + lej * q[:, 2]
        k = np.r_[0, np.cumsum(np.hypot(np.diff(Y), np.diff(Zz)))]; w = np.linspace(0, k[-1], 26); C = np.stack([np.full(26, ce[0]), np.interp(w, k, gaussian_filter1d(Y, .8, mode="nearest")), np.interp(w, k, gaussian_filter1d(Zz, .8, mode="nearest"))], -1); y = C[:, 1]; tg = uni(np.gradient(C, axis=0)); N = np.stack([tg[:, 0], tg[:, 2], -tg[:, 1]], -1); C += N * .0022; fijo_ = cinta(C, uni(N), .0115 * e ** .5, largo=.8); ps.append(fijo_)
        for yy, mm in ((ya(.60), (.0165, .021, .0085)), (ya(.27), (.0150, .009, .006))):
            i = int(np.argmin(np.abs(y - yy))); n = uni(N[i]); ps.append(bloque(C[i] + n * .001, (np.array([1., 0, 0]), uni(np.cross(n, [1., 0, 0])), n), np.array(mm) * e ** .5))
    # manija
    t = np.linspace(0, np.pi, 11); yt = b.y1 + .004; zt = b.espalda(b.y1) + .018 * e; C = np.stack([np.cos(t) * .036 * e, yt - .012 + np.sin(t) ** .7 * .034 * e, zt + np.sin(t) * -.004], -1); ps.append(Te.barrido(C, np.tile([0, 0, 1.], (11, 1)), np.array([[-.0035, -.009], [.0035, -.009], [.0035, .009], [-.0035, .009]]), (.01, R["cinta"][1] + .003), (.35, R["cinta"][3] - .003)))
    rig = K.juntar(*fijo, *ps)
    # pesos del bolso: los de la columna a esa altura, bien repartidos para que quede tieso
    yy = np.linspace(b.y0 - .02, b.y1 + .05, 30); Wc = c.pesos(np.stack([np.zeros(30), yy, b.espalda(np.clip(yy, b.y0, b.y1))], -1)); Wc[:, 4:] = 0; Wc[:, 3] = 0; Wc /= Wc.sum(1, keepdims=True); med = Wc.mean(0); med = med * [.6, 1, 1.25] + 0 if len(med) == 3 else med; Wc = mezcla(Wc, med, .65); Wc = gaussian_filter1d(Wc, 4, axis=0, mode="nearest")
    pesar = lambda y: np.stack([np.interp(y, yy, Wc[:, j]) for j in range(12)], -1); rig["W"] = pesar(rig["v"][:, 1]); partes = [rig]
    # correas
    for l in (1, -1):
        C, N = camino(c, b, l); q = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]; L = q[-1]; H = c.art["HombroDer"]; corte = float(q[np.argmax((np.arange(len(C)) > np.argmax(C[:, 1])) & (C[:, 1] < H[1] - .135 * e))])
        def tramo(a, z, n): k = np.linspace(a, z, n); return np.stack([np.interp(k, q, C[:, j]) for j in range(3)], -1), uni(np.stack([np.interp(k, q, N[:, j]) for j in range(3)], -1))
        C1, N1 = tramo(0, corte, 24); an = .027 * e ** .6; p, lev = tira_acolchada(c, C1, N1, an, .010, l); corr = [p]
        k1, n1 = tramo(corte - .028, L, 22); k1 = k1 + n1 * (.0045 * np.interp(np.arange(22), [0, 3], [2.6, .3]))[:, None]; corr.append(cinta(k1, n1, .0115 * e ** .5))
        k2, n2 = tramo(corte * .10, corte - .012, 20); lm = np.interp(np.linspace(corte * .10, corte - .012, 20), np.linspace(0, corte, 24), lev[:, 3:5].mean(1)); corr.append(cinta(k2 + n2 * (lm + .0108)[:, None], n2, .010 * e ** .5))   # cinta cosida sobre la almohadilla
        for d, mm, al in ((corte - .018, (.0165, .013, .007), .0125), (corte * .60, (.0155, .008, .005), .0125)):
            o, n = tramo(d, d + .004, 2); tg = uni(o[1] - o[0]); n = uni(n[0] - tg * (n[0] @ tg)); lz = np.interp(d, np.linspace(0, corte, 24), lev[:, 3:5].mean(1)); corr.append(bloque(o[0] + n * (al + lz), (np.cross(tg, n), tg, n), np.array(mm) * e ** .5))
        # punta suelta de la cinta
        o, n = tramo(corte - .006, corte, 2); cae = np.linspace(0, 1, 6)[:, None]; pu = o[0] + n[0] * .016 + cae * np.array([-l * .003, -.055 * e, 0]) + n[0] * .010 * np.sin(cae * 2.4); corr.append(cinta(pu, np.tile(n[0], (6, 1)), .0095 * e ** .5, largo=.3))
        co = K.juntar(*corr); W = c.pesos(co["v"]); cerca = suave(.050, .0, np.minimum(np.linalg.norm(co["v"] - C[0], axis=1), np.linalg.norm(co["v"] - C[-1], axis=1)))[:, None]; co["W"] = W * (1 - cerca) + pesar(co["v"][:, 1]) * cerca; partes.append(co)
        d, _ = c(co["v"] * [l, 1, 1]); print("    correa", l, "largo %.2f" % L, "corte %.2f" % corte, "metida %.1f%%" % (100 * (d < 0).mean()), "min %.1f mm" % (1000 * d.min()))
    m = K.juntar(*partes); d, _ = c(rig["v"]); print(nombre, "con remera" if c.con_ropa else "sin ropa", "triángulos", len(m["tri"]), "bolso metido %.1f%% min %.1f mm" % (100 * (d < -.001).mean(), 1000 * d.min()), flush=True)
    P.guardar_prenda("espalda_mochila", nombre, {"mochila": m}, {"colores": ["#5a5238", "#3d3827", "#6b6746"]}); return m


# ---------------------------------------------------------------- textura
def textura():
    y, x = np.mgrid[0:T, 0:T]; mu = Te.ruido(3, 10, 35, 60); m2 = Te.ruido(8, 22, 70); fino = Te.ruido(5, .8); trama = .5 + .25 * np.sin(x * np.pi / 1.5) + .25 * np.sin(y * np.pi / 1.5); c = .74 + .10 * fino + .06 * trama + .30 * (mu - .5); alt = fino * .7 + trama * .5 + 2.2 * gaussian_filter(m2, 2); Z = np.zeros((T, T, 3)); rug = np.full((T, T), .93); G = np.zeros((T, T)); C3 = np.zeros((T, T, 3))
    raya = lambda d, a: np.exp(-(d / a) ** 2); pesp = lambda d, l, p=7: raya(d, .9) * ((l % p) < p * .62)
    def caja(n): u0, v0, u1, v1 = R[n]; i = (slice(round(v0 * T), round(v1 * T)), slice(round(u0 * T), round(u1 * T))); h, w = c[i].shape; yy, xx = np.mgrid[0:h, 0:w].astype(float); return i, xx, yy, w, h
    def borde(n, ancho=6, lados="1111"):
        """ribete cosido y gastado alrededor"""
        i, xx, yy, w, h = caja(n); d = np.minimum.reduce([a if k == "1" else np.full(a.shape, 1e3) for a, k in zip((xx, w - 1 - xx, yy, h - 1 - yy), lados)]); r = d < ancho; c[i] *= np.where(r, .80, 1); Z[i][..., 0][r] = 1; c[i] -= .30 * raya(d - ancho, 1.6) * c[i]; alt[i] += np.where(r, 1.8, 0); a = np.where(np.minimum(xx, w - xx) < np.minimum(yy, h - yy), yy, xx)
        for o in (ancho + 4,): c[i] += .16 * pesp(d - o, a); alt[i] += .8 * pesp(d - o, a) - 1.0 * raya(d - o, 3)
        G[i] = np.maximum(G[i], suave(3.5, 0, d + (mu[i] - .5) * 6) * .55); c[i] *= 1 - .20 * suave(26, 4, d) * m2[i]   # mugre junto al ribete
        return i, xx, yy, w, h, d
    # bolso: gajos, cierre de costado, refuerzo de abajo
    i, xx, yy, w, h = caja("bolso")
    for u in (.27, .73): d = xx - u * w; c[i] -= .35 * raya(d, 1.8) * c[i]; alt[i] -= 2 * raya(d, 1.8); [c[i].__iadd__(.14 * pesp(d - o, yy)) for o in (-4, 4)]
    q = yy > .80 * h; Z[i][..., 0][q] = 1; c[i] = np.where(q, c[i] * .92, c[i]); c[i] -= .3 * raya(yy - .80 * h, 1.5) * c[i]; c[i] += .14 * pesp(yy - .80 * h - 4, xx); c[i] *= 1 - .35 * suave(.86, 1., yy / h + (mu[i] - .5) * .1)
    q = np.abs(xx / w - .5) > .36; c[i] = np.where(q, c[i] * (.82 + .10 * ((yy % 10) < 5)), c[i]); alt[i] += q * 1.6 * np.abs(np.sin(yy * np.pi / 10))    # espaldar acolchado
    for n in ("abajo", "arriba", "lado", "tapa"): borde(n, 7 if n in ("tapa", "abajo") else 5)
    # cierre del bolsillo de arriba y fruncidos
    i, xx, yy, w, h = caja("arriba"); d = yy - .15 * h; q = np.abs(d) < 4; c[i] = np.where(q, .30 + .25 * ((xx % 4) < 2), c[i]); alt[i] = np.where(q, 1.5 * ((xx % 4) < 2), alt[i]); Z[i][..., 0][q] = 1; rug[i][q] = .5
    for n, k in (("abajo", 9), ("lado", 5), ("tapa", 9), ("arriba", 7)):
        i, xx, yy, w, h = caja(n); g = np.random.default_rng(k)
        for _ in range(k): a0 = g.uniform(.05, .95) * w; an = g.uniform(-.5, .5); l = np.exp(-((xx - a0 - an * (h - yy)) / g.uniform(3, 6)) ** 2) * suave(.45, 1, yy / h if g.random() < .6 else 1 - yy / h); alt[i] += 2.6 * l; c[i] += .05 * l
    # parche: medio corazón de videojuego
    i, xx, yy, w, h = caja("arriba"); pix = ["..11...11..", ".1221.1331.", "122221333331"[:11], "12w22233331", "12222233331", ".122223331.", "..1222331..", "...12231...", "....121....", ".....1....."]; ph, pw = 14, 17; t = 4; x0, y0 = int(w / 2 - pw * t / 2), int(h * .27); col = {"1": (.10, .07, .07), "2": (.74, .13, .12), "3": (.30, .27, .26), "w": (.95, .80, .74), ".": (.78, .72, .56)}
    for a in range(ph):
        for b_ in range(pw):
            r, s = a - 2, b_ - 3; k = pix[r][s] if 0 <= r < len(pix) and 0 <= s < 11 else "."; v = np.array(col[k]); v = (.17, .15, .11) if a in (0, ph - 1) or b_ in (0, pw - 1) else v; bb = (slice(i[0].start + y0 + a * t, i[0].start + y0 + a * t + t), slice(i[1].start + x0 + (pw - 1 - b_) * t, i[1].start + x0 + (pw - b_) * t)); C3[bb] = v; Z[bb] = [0, 0, 1]; alt[bb] = 3 + fino[bb]
    # correas, cintas, plástico
    i, xx, yy, w, h = caja("acolchado"); d = np.minimum(yy, h - 1 - yy); c[i] = c[i] * .95; Z[i][..., 0] = np.where(d < 6, 1, 0); alt[i] += np.where(d < 6, 1.5, 2 * np.abs(np.sin(xx * np.pi / 26))); c[i] -= .25 * raya(d - 6, 1.4) * c[i]; c[i] += .14 * pesp(d - 9, xx); G[i] = suave(2.5, 0, d + (mu[i] - .5) * 5) * .5; c[i] *= 1 - .22 * m2[i]
    i, xx, yy, w, h = caja("cinta"); Z[i] = [1, 0, 0]; c[i] = .72 + .12 * (((xx + np.abs(yy - h / 2)) % 4) < 2) + .1 * (mu[i] - .5); alt[i] = 1. * (((xx + np.abs(yy - h / 2)) % 4) < 2)
    i, xx, yy, w, h = caja("plastico"); Z[i] = [1, 0, 0]; c[i] = .34 * (1 + .3 * fino[i]); rug[i] = .5   # teñido como la cinta: si llevara color propio, de lejos (mipmaps) la cinta de al lado se vería gris; alt[i] = 0
    # tierra: baja y manchas
    man = suave(.62, .85, mu * .6 + m2 * .4) * .5; C = np.dstack([c] * 3); C = C * (1 - man[..., None] * np.array([.30, .36, .48])); G = np.clip(G, 0, 1)[..., None]; C = C * (1 - G) + np.array([.92, .88, .74]) * G * (.85 + .2 * fino[..., None]) ; pr = Z[..., 2:3]; C = C * (1 - pr) + C3 * (.88 + .2 * fino[..., None]) * pr
    Te.guardar("espalda_mochila", C, gaussian_filter(alt, .5), rug=rug, zonas=Z, f=1.6)


if __name__ == "__main__":
    q = sys.argv[1:] or ["textura"] + CUERPOS
    if "textura" in q: textura()
    for n in q:
        if n in CUERPOS: armar(n)
