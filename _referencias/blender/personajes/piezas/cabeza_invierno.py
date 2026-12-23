"""Gorros de invierno: ushanka con las orejeras atadas arriba, ushanka con las orejeras abajo y pasamontañas de lana.
Mismo sistema que cabeza_sombrero.py.   python3 cabeza_invierno.py [ushanka ushanka_abajo pasamontanas]"""
from cabeza_sombrero import *
from cabeza_sombrero import rayo as rayo_craneo


def ruido3(p, escala, semilla=0):
    r = np.random.RandomState(semilla); s = 0
    for i in range(5): k = r.randn(3); k /= np.linalg.norm(k); s = s + np.sin((p @ k) * 2 * np.pi / (escala * r.uniform(.7, 1.6)) + r.uniform(0, 7))
    return s / 2.6


def rayo_de(O, dirs, afuera, r0=.17):
    r = np.full(dirs.shape[:-1], r0)
    for _ in range(45): r = np.maximum(r - (D(O + dirs * r[..., None]) - afuera) * .7, .01)
    return r


def terminar(nombre, partes, datos, propio):
    p = K.juntar(*partes); anclar(p, propio); print(nombre, "triángulos", len(p["tri"]), "mm:", [f"{cu} {1000 * K.dist(cu, ca)(K.acomodar(p, cu, ca)).min():.1f}" for cu, ca in K.PARES]); P.guardar_pieza("sombrero_" + nombre, {"tela": p}, datos)


def tubo(C, r, caja, na=7):
    C = np.asarray(C, float); t = uni(np.gradient(C, axis=0)); b = uni(np.cross(t, [.13, .3, 1.])); c = np.cross(t, b); a = np.linspace(0, 2 * np.pi, na); X = C[:, None] + (b[:, None] * np.cos(a)[None, :, None] + c[:, None] * np.sin(a)[None, :, None]) * np.broadcast_to(r, (len(C),))[:, None, None]
    U = np.stack(np.meshgrid(np.linspace(caja[0], caja[2], len(C)), np.linspace(caja[1], caja[3], na), indexing="ij"), -1); m = Te.malla(X, U, False, True, C.mean(0)); q = (X - C[:, None]).reshape(-1, 3); m["n"] = uni(q); return K.al_derecho(m)


CORDON = (.02, .955, .22, .985); ROJO = (.30, .955, .40, .985)
def pelos(X, d, cuanto=.0035, sem=1): return X + d * ((ruido3(X, .020, sem) * .6 + ruido3(X, .009, sem + 4) * .5) * cuanto)[..., None]


def estrella():
    """chapita de estrella: cinco puntas con lomo"""
    d0 = direcciones(np.array(0.), np.array(.17)); c = MEDIO + d0 * (rayo_craneo(d0[None], .0) [0] + .0335); n = uni(np.array([0, .10, -1.])); u = np.array([1., 0, 0]); v = np.cross(u, n) * -1; v = v * np.sign(v[1]); a = np.linspace(0, 2 * np.pi, 11); r = np.where(np.arange(11) % 2 == 0, .0165, .0068); b = c + (u * np.sin(a)[:, None] + v * np.cos(a)[:, None]) * r[:, None]
    v_, n_, t_ = [], [], []
    for i in range(10):
        for A, B, C in ((b[i], b[i + 1], c + n * .0045), (b[i] - n * .005, b[i + 1] - n * .005, b[i]), (b[i + 1] - n * .005, b[i + 1], b[i])):
            q = np.cross(B - A, C - A); q /= np.linalg.norm(q) + 1e-12; q = q * (1 if q @ (((A + B + C) / 3) - c + n * .003) > 0 else -1); k = len(v_); v_ += [A, B, C]; n_ += [q] * 3; t_.append([k, k + 1, k + 2])
    v_ = np.array(v_); return K.al_derecho(dict(v=v_, n=np.array(n_), uv=np.tile([[.31, .97], [.39, .97], [.35, .96]], (len(t_), 1)), tri=np.array(t_)))


def copa(az):
    k = np.array([.0, .12, .26, .40, .52, .62, .70, .78, .88, 1.]); A, B = np.meshgrid(az, k, indexing="ij"); d = direcciones(A, B); r = rayo_craneo(d, .010); caja = .021 * np.exp(-((B - .56) / .20) ** 2) + .012 * suave(.2, .8, B); X = MEDIO + d * (r + caja + .0022 * np.sin(A * 4 + B * 7) * suave(0, .3, B))[..., None]
    U = np.stack(np.broadcast_arrays(((az + np.pi) / (2 * np.pi))[:, None], mezcla(.40, .005, k)[None]), -1); return Te.malla(X, U, True, False, MEDIO + [0, .03, 0]), X


def banda(az, alto, bajo, gordo):
    """rodete de piel alrededor: sección gruesa y redonda"""
    s = np.linspace(0, 1, 13); A, S = np.meshgrid(az, s, indexing="ij"); hi = alto(A); lo = bajo(A); B = lo + (hi - lo) * np.clip((S - .10) / .80, 0, 1); e = .004 + (gordo(A) - .004) * np.clip(np.sin(np.clip(S, .02, .98) * np.pi), 0, 1) ** .42; d = direcciones(A, B); X = MEDIO + d * (rayo_craneo(d, .0) + e)[..., None]; X = pelos(X, d, .0040); X[-1] = X[0]
    U = np.stack([(A + np.pi) / (2 * np.pi), .92 - .48 * S], -1); return Te.malla(X, U, True, False, MEDIO)


def lazo(X):
    top = X[:, -1].mean(0) + [0, .004, 0]; t = np.linspace(0, 2 * np.pi, 17); L = []
    for s in (-1, 1): L.append(tubo(top + np.stack([s * .021 * np.sin(t / 2) ** 1.0 * np.abs(np.cos(t / 4 - .4)), .004 + .005 * np.sin(t / 2), .012 * np.sin(t)], -1), .0021, CORDON)); q = np.linspace(0, 1, 9); L.append(tubo(top + np.stack([s * (.004 + .030 * q), .004 + .004 * np.sin(q * 3) - .012 * q ** 2, -.022 * q + .004 * np.sin(q * 6)], -1), .0021, CORDON))
    # los cordones que suben desde cada orejera
    for s in (-1, 1): k = np.linspace(.42, 1, 12); d = direcciones(np.full(12, s * np.pi / 2), k); r = rayo_craneo(d, .012) + .021 * np.exp(-((k - .56) / .20) ** 2) + .012 * suave(.2, .8, k); L.append(tubo(MEDIO + d * r[:, None], .0021, CORDON))
    return L


def ushanka():
    az = np.linspace(-np.pi, np.pi, 61); c, X = copa(az); g = lambda a, c0, w: np.exp(-((np.abs(a) - c0) / w) ** 4); alto = lambda a: .28 + .19 * g(a, 0, .62) + .26 * g(a, 1.62, .62); bajo = lambda a: -.09 + 0 * a; gordo = lambda a: .024 + .006 * g(a, 1.62, .6) + .003 * g(a, 0, .6)
    terminar("ushanka", [c, banda(az, alto, bajo, gordo), estrella()] + lazo(X), {"colores": ["#4d4b3c", "#6b5a48"], "pelo": "aplastado"}, .55)


def ushanka_abajo():
    az = np.linspace(-np.pi, np.pi, 61); c, X = copa(az); g = lambda a, c0, w: np.exp(-((np.abs(a) - c0) / w) ** 4); partes = [c, banda(az, lambda a: .20 + .27 * g(a, 0, .72), lambda a: -.09 + 0 * a, lambda a: .022 + .005 * g(a, 0, .7)), estrella()]
    # cortina: de sien a sien por atrás; la tela afuera, la piel adentro y asomando por el canto
    b = np.linspace(np.radians(66), np.radians(294), 45); s = np.linspace(0, 1, 13); lado = np.exp(-((np.abs(b - np.pi) - 1.35) / .52) ** 4); ymin = 1.640 - .088 * lado - .020 * np.exp(-((b - np.pi) / .8) ** 2); y0 = float(MEDIO[1]) + .012; Y = y0 + (ymin[:, None] - y0) * s[None]; Dh = np.stack([np.sin(b), 0 * b, -np.cos(b)], -1)[:, None] * np.ones((1, 13, 1)); O = np.stack([0 * Y, Y, np.full_like(Y, -.075)], -1); R = rayo_de(O, Dh, .010)
    for i in range(1, 13): R[:, i] = np.maximum(R[:, i], R[:, i - 1] - .25 * np.abs(Y[:, i - 1] - Y[:, i]))
    R = np.minimum(R, .125); R = gaussian_filter(R, (1.6, 1.2), mode="nearest"); u = (b - b[0]) / (b[-1] - b[0]); f = lambda e: O + Dh * (R + e)[..., None]; UU = lambda v0, v1: np.stack(np.broadcast_arrays(u[:, None], (v0 + (v1 - v0) * s)[None]), -1); ce = np.array([0, 1.63, -.075])
    fuera = f(.012 + .003 * np.sin(np.pi * s)[None] + .0012 * np.sin(b * 9)[:, None]); dentro = pelos(f(.001), -Dh, .003, 7); partes.append(Te.malla(fuera, UU(.10, .40), ref=ce)); m = Te.malla(dentro, UU(.45, .92), ref=ce); m["n"] = -m["n"]; partes.append(K.al_derecho(m))
    # canto peludo: un rollo que recorre los tres bordes libres
    cam = np.concatenate([(fuera[0] + dentro[0]) / 2, (fuera[1:-1, -1] + dentro[1:-1, -1]) / 2, ((fuera[-1] + dentro[-1]) / 2)[::-1]]); cam = np.stack([gaussian_filter(cam[:, i], 1., mode="nearest") for i in range(3)], -1); t = uni(np.gradient(cam, axis=0)); h = uni(cam - ce); h = uni(h - t * (h * t).sum(-1, keepdims=True)); l = np.cross(t, h); a = np.linspace(0, 2 * np.pi, 10); q = h[:, None] * np.cos(a)[None, :, None] + l[:, None] * np.sin(a)[None, :, None]; Z_ = cam[:, None] + q * .0095; Z_ = pelos(Z_, q, .0035, 9); Z_[:, -1] = Z_[:, 0]; uu = np.linspace(0, 2, len(cam)) % 1.0001; partes.append(Te.malla(Z_, np.stack(np.broadcast_arrays(np.linspace(.02, .98, len(cam))[:, None], np.linspace(.50, .88, 10)[None]), -1), False, True, None)); p = partes[-1]; p["n"] = uni(q.reshape(-1, 3)); partes[-1] = K.al_derecho(p)
    for lado_, i in ((1, int(np.argmin(np.abs(b - np.pi + 1.35)))), (-1, int(np.argmin(np.abs(b - np.pi - 1.35))))): q = np.linspace(0, 1, 9); c0 = (fuera[i, -1] + dentro[i, -1]) / 2; partes.append(tubo(c0 + np.stack([lado_ * (.004 * np.sin(q * 4)), -.085 * q, -.006 * np.sin(q * 3)], -1), np.where(q > .9, .0036, .0020), CORDON))
    terminar("ushanka_abajo", partes, {"colores": ["#4d4b3c", "#6b5a48"], "pelo": "aplastado"}, .8)


def textura_ushanka():
    y, x = np.mgrid[0:T, 0:T] / T; mu = Te.ruido(21, 10, 35, 60); fino = Te.ruido(22, .8); lona = .5 + .25 * np.sin(x * T * 1.9) + .25 * np.sin(y * T * 1.9); c = .78 + .10 * lona + .08 * fino - .22 * mu; alt = lona * .5; rug = np.full((T, T), .92); Z = np.zeros((T, T, 3))
    for u0 in (0, .25, .5, .75, 1): k = np.exp(-((x - u0) * T / 1.6) ** 2) * (y < .41); c = c * (1 - .4 * k); alt = alt - 2.5 * k
    # piel: mechones finos que caen, con puntas claras
    pel = (y > .42) & (y < .945); g = np.random.default_rng(5); h = 0
    for e, w in ((3.2, 1.), (1.4, .8), (.7, .5)): q = gaussian_filter(g.random((T, T)), (e * 7, e), mode="wrap"); q = (q - q.mean()) / q.std(); dx = (Te.ruido(int(e * 10) + 30, 22) - .5) * 46; q = q[(y * T).astype(int) % T, (x * T + dx).astype(int) % T]; h = h + w * q
    h = np.clip(.5 + h * .24, 0, 1); cp = .34 + .66 * h ** 1.2 - .14 * mu; c = np.where(pel, cp, c); alt = np.where(pel, h * 4.5, alt); Z[..., 0] = pel
    C = np.dstack([c] * 3); bajo = y >= .945; cor = bajo & (x < .27); roj = bajo & (x >= .27) & (x < .45); C[cor] = np.array([.55, .49, .38]) * (.7 + .3 * np.sin((x * T * .9 + y * T * .9))[cor])[:, None]; C[roj] = [.66, .09, .07]; Z[bajo] = [0, 0, 1]; alt = np.where(bajo, 0, alt); rug = np.where(roj, .32, rug)
    for n in ("ushanka", "ushanka_abajo"): Te.guardar("sombrero_" + n, np.clip(C, 0, 1), gaussian_filter(alt, .4), rug=rug, zonas=Z)


def pasamontanas():
    az = np.linspace(-np.pi, np.pi, 65); yo, zc = 1.640, -.075; q = np.clip(np.abs(az) / np.radians(60), 0, 1); ab = np.sqrt(1 - q ** 2); up = yo + .021 * ab; lo = yo - .017 * ab
    # del agujero para arriba (hasta la coronilla) y del agujero para abajo (hasta el cuello)
    k = np.linspace(0, 1, 15); e0 = np.arctan2(up - 1.665, .1); O = np.array([0, 1.665, zc]); e = e0[:, None] + (np.pi / 2 - e0[:, None]) * k[None]; d = np.stack([np.sin(az)[:, None] * np.cos(e), np.sin(e), -np.cos(az)[:, None] * np.cos(e)], -1); r = rayo_de(O, d, .0050); r = np.maximum(gaussian_filter(r, (1.5, .8), mode=("wrap", "nearest")), r - .001); sub = suave(.45, 1, k)[None]; Xa = O + d * (r + .010 * sub)[..., None]; Xa[..., 2] += .012 * sub ** 2
    j = np.linspace(0, 1, 17); Y = lo[:, None] + (1.488 - lo[:, None]) * j[None]; Ob = np.stack([0 * Y, Y, zc + .020 * suave(1.60, 1.50, Y)], -1); db = np.stack([np.sin(az), 0 * az, -np.cos(az)], -1)[:, None] * np.ones((1, 17, 1)); rb = rayo_de(Ob, db, .0050) + .0060 * suave(1.625, 1.600, Y) * suave(1.515, 1.545, Y)
    for i in range(1, 17): rb[:, i] = np.maximum(rb[:, i], rb[:, i - 1] - .9 * np.abs(Y[:, i - 1] - Y[:, i]))
    s = gaussian_filter(rb, (1.4, 1.2), mode=("wrap", "nearest")); w = suave(0, .15, j)[None]; rb = rb * (1 - w) + np.maximum(s, rb - .001) * w; ar = .0016 * np.sin(Y * 260 + 1.3 * np.sin(az * 2)[:, None]) * suave(1.57, 1.53, Y); Xb = Ob + db * (rb + ar)[..., None]; Xb[0] = Xb[-1]; Xa[0] = Xa[-1]
    fuera = q >= 1; lejos = lambda X: np.hypot(X[:, 0], X[:, 2] - zc); une = np.where((lejos(Xa[:, 0]) > lejos(Xb[:, 0]))[:, None], Xa[:, 0], Xb[:, 0]); Xa[fuera, 0] = une[fuera]; Xb[fuera, 0] = une[fuera]   # sin rendija detrás de los ojos
    u = (az + np.pi) / (2 * np.pi); partes = [Te.malla(Xa, np.stack(np.broadcast_arrays(u[:, None], mezcla(.44, .01, k)[None]), -1), True, False, O), Te.malla(Xb, np.stack(np.broadcast_arrays(u[:, None], mezcla(.46, .95, j)[None]), -1), True, False, np.array([0, 1.57, zc]))]
    sel = np.nonzero(q < 1)[0]; sel = np.r_[sel[0] - 1, sel, sel[-1] + 1]; aro = np.concatenate([Xa[sel, 0], Xb[sel[1:-1], 0][::-1], Xa[sel[:1], 0]]); partes.append(tubo(aro, .0042, (.02, .965, .98, .99), 8))
    terminar("pasamontanas", partes, {"colores": ["#2b2b2e", "#a8261c"], "pelo": "nada", "barba": "nada"}, 1.)


def textura_pasamontanas():
    y, x = np.mgrid[0:T, 0:T]; mu = Te.ruido(41, 12, 40); fino = Te.ruido(42, .8); n = 64; c = (x * n / T) % 1; canal = np.abs(c - .5) * 2; v = ((y + np.abs(c - .5) * 8) % 6.) / 6.; pu = np.sin(v * np.pi) ** .7; rib = np.clip(1 - canal ** 2.2, 0, 1); h = rib * (1.8 + 1.2 * pu); t = (.50 + .40 * rib * (.55 + .45 * pu) + .10 * fino) * (1.06 - .22 * mu); Z = np.zeros((T, T, 3)); Z[..., 0] = (y > .955 * T) | ((y > .30 * T) & (y < .335 * T)); boca = np.exp(-((x / T - .5) / .06) ** 2 - ((y / T - .60) / .035) ** 2); C = np.dstack([t] * 3) * (1 - .35 * boca[..., None] * [.8, 1, 1.2]); Te.guardar("sombrero_pasamontanas", C, h, rug=.97, f=1.2, zonas=Z)


if __name__ == "__main__":
    q = sys.argv[1:] or ["ushanka", "ushanka_abajo", "pasamontanas"]
    if "ushanka" in q or "ushanka_abajo" in q: textura_ushanka()
    if "ushanka" in q: ushanka()
    if "ushanka_abajo" in q: ushanka_abajo()
    if "pasamontanas" in q: textura_pasamontanas(); pasamontanas()
