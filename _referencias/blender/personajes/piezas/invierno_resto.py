"""Pantalón acolchado, valenki (botas de fieltro con galocha), medias con ojotas y bufanda.
python3 invierno_resto.py [acolchado valenki ojotas bufanda] [--cuerpos ...] [--ver hoja.png] [--sin-guardar]"""
import sys, json
from invierno_comun import *
S = 1024
DATOS = {"acolchado": ("piernas", ["#5a5b3e", "#3f3f31", "#8a7a55"]), "valenki": ("pies", ["#6f6a62", "#1c1c1e"]), "ojotas": ("pies", ["#d8d4c8", "#a8261c", "#27406b"]), "bufanda": ("cuello", ["#a8261c", "#e6d9b8", "#c98f2b"])}


def espejo(p):
    """la otra pierna"""
    cam = [H[n.replace("Der", "#").replace("Izq", "Der").replace("#", "Izq")] for n in sorted(H, key=lambda k: H[k])]
    for v, n, t, uv, W, ao in list(p.s.p): p.s.p.append((v * [-1, 1, 1], n * [-1, 1, 1], t[:, ::-1] - t.min() + p.s.k, uv, W[:, cam], ao)); p.s.k += len(v)


def acolchado(m, p):
    a = m.art; y1, y0 = a["Cadera"][1] + .115, .062; nf, na = 81, 33; k = np.linspace(0, 1, nf); y = y1 + (y0 - y1) * k; an = circulo(na); D = hacia(an); px = k * 960
    ent = a["MusloDer"][1] - .055   # por encima de la entrepierna el eje se corre al centro: cada pierna es una mitad exacta de la cadera
    cx = np.interp(y, [a["TobilloDer"][1], a["RodillaDer"][1], ent - .05], [a["TobilloDer"][0], a["RodillaDer"][0], a["MusloDer"][0]]) * suave(ent + .05, ent - .03, y); cz = np.interp(y, [a["TobilloDer"][1], a["RodillaDer"][1], a["MusloDer"][1]], [a["TobilloDer"][2] + .004, a["RodillaDer"][2], a["MusloDer"][2]])
    O = np.stack([cx, y, cz], -1)[:, None] * np.ones((1, na, 1)); F = lambda q: np.where((q[..., 0] < -.002) & (q[..., 1] < ent + .02), 1., m.torso_exacto(q)); R = rayo(F, O, np.broadcast_to(D, (nf, na, 3)), 0., hasta=.40)
    ho = np.interp(y, [.06, .16, .42, .60, y1 - .06, y1], [.008, .014, .024, .024, .016, .010]); R = R + ho[:, None]; tope = np.where(D[None, :, 0] < -1e-6, cx[:, None] / np.maximum(-D[None, :, 0], 1e-6), 9.)
    corr = cx[:, None] * np.abs(D[None, :, 0]); R = alisa(R + corr, 1.2, 1.4); R = cuelga(R[::-1], y[::-1], .55)[::-1]; R = np.maximum(alisa(R, 1., .5) - corr, .004); lib = suave(-.01, .03, tope - R); lib = np.where(tope > 8, 1., lib)
    f = (px - 60) / 56; rollo = np.abs(np.sin(np.clip(f, 0, 16) * np.pi)) ** .55 * suave(44, 70, px); caida = suave(.55, .06, y)[:, None] * .010 * np.abs(np.sin(y[:, None] * 34 + 1.2 * np.sin(an * 2)[None]))
    R = R + lib * (.0085 * rollo[:, None] + caida + .005 * ruido3(O + D * R[..., None], .15, 3) * suave(20, 90, px)[:, None]); R[0] -= .004 * lib[0]; R = np.minimum(R, tope)
    X = O + D * R[..., None]; X[..., 0] = np.maximum(X[..., 0], 0); sel = (m.brazo < .5) & ((m.W[:, H["MusloIzq"]] + m.W[:, H["RodillaIzq"]]) < .1); W = pesos_de(m, X.reshape(-1, 3), sel, .04).reshape(nf, na, 12); c = suave(.02, 0, X[..., 0]) * suave(a["MusloDer"][1] - .10, a["MusloDer"][1], y)[:, None]
    W[..., H["Cadera"]] += c * W[..., H["MusloDer"]] * .5; W[..., H["MusloDer"]] *= 1 - c * .5
    U = uv_caja((0, 0, 500, 960), k, (an + np.pi) / (2 * np.pi)); N = afuera(norm_grilla(X), X, O); N[..., 0] *= np.where(y[:, None] > ent, suave(0, .02, X[..., 0]), 1.); N[..., 2] += .02 * np.sign(X[..., 2] - cz[:, None]); p.s.grilla(X, unidad(N), U, W, ao_de(R, 26, .5)); canto(X[::-1], W[::-1], U[::-1], O[-1], p, .010, .05); canto(X, W, U, O[0], p, .006, .03); n0 = len(p.s.p); espejo(p)
    for i in range(n0, len(p.s.p)): v = list(p.s.p[i]); v[3] = v[3] + [.5, 0]; p.s.p[i] = tuple(v)
    # el fondillo: una tira en U por debajo de la entrepierna que tapa el encuentro de las dos piernas
    th = np.linspace(-.12, np.pi + .12, 21); o = np.array([0, ent + .10, a["MusloDer"][2]]); d = np.stack([0 * th, -np.sin(th), -np.cos(th)], -1); r = nd.gaussian_filter1d(rayo(m.torso_exacto, np.broadcast_to(o, d.shape), d, .012, hasta=.40), 1.5, mode="nearest"); xs = np.linspace(-.075, .075, 9)
    G = o + d[:, None] * (r[:, None] - .5 * np.abs(xs)[None] ** 1.5 * .6)[..., None] + np.array([1., 0, 0]) * xs[None, :, None]; n = norm_grilla(G, False); n = n * np.sign((n * d[:, None]).sum(-1).mean()); w = np.zeros(G.shape[:2] + (12,)); q = suave(-.07, .07, xs); w[..., H["Cadera"]] = .5; w[..., H["MusloDer"]] = .5 * q; w[..., H["MusloIzq"]] = .5 * (1 - q); p.s.grilla(G, n, uv_caja((60, 130, 180, 260), np.linspace(0, 1, 21), np.linspace(0, 1, 9)), w, .7)
    return {"pierna": .86, "tronco": [0, .10]}


def alto_pantalones(m, y, an, cx, cz):
    """radio máximo de los pantalones que ya existen alrededor de la canilla (para que la caña les pase por afuera)"""
    r = np.zeros((len(y), len(an)))
    for n in ("jean", "jogging"):
        f = os.path.join(P.SALE if hasattr(P, "SALE") else os.path.join(os.path.dirname(os.path.abspath(__file__)), "../salida"), f"piernas_{n}_{m.nombre}")
        d = json.load(open(f + ".json")); b = open(f + ".bin", "rb").read(); c = d["campos"][0]; assert c["nombre"] == "tela_v"; v = np.frombuffer(b, np.float32, c["forma"][0] * 3, c.get("desde", c.get("offset", 0))).reshape(-1, 3); v = v[(v[:, 0] > 0) & (v[:, 1] < .55)]
        for i, yy in enumerate(y):
            q = v[np.abs(v[:, 1] - yy) < .014]
            if len(q) < 6: continue
            w = q[:, [0, 2]] - [cx[i], cz[i]]; t = np.arctan2(w[:, 0], -w[:, 1]); l = np.hypot(*w.T); r[i] = np.maximum(r[i], [np.max(np.where(np.abs((t - g + np.pi) % (2 * np.pi) - np.pi) < .22, l, 0)) for g in an])
    return r


def media(m, alto, extra, ybajo, na=37, nc=12, sobre=False):
    """caña + pie: aros que bajan por la canilla, giran en el tobillo y salen hacia los dedos"""
    a = m.art; T = a["TobilloDer"]; v = m.v[m.W[:, H["RodillaDer"]] > .5]; pie = v[v[:, 1] < .05]; punta = pie[:, 2].min(); xp = pie[pie[:, 2] < punta + .05][:, 0].mean(); an = circulo(na)
    y = np.linspace(alto, T[1] + .035, nc); cx = np.interp(y, [T[1], a["RodillaDer"][1]], [T[0], a["RodillaDer"][0]]); cz = np.interp(y, [T[1], a["RodillaDer"][1]], [T[2] + .004, a["RodillaDer"][2]]); C = [np.stack([cx, y, cz], -1)]; phi = [np.zeros(nc)]
    g = np.linspace(0, 1, 9)[1:]; C.append(np.stack([np.full(8, T[0]) + (xp - T[0]) * g * .3, T[1] + .030 - .042 * g, T[2] + .004 - .040 * g], -1)); phi.append(g * np.pi / 2); z = np.linspace(T[2] - .036, punta + .030, 9)[1:]; s = np.linspace(0, 1, 9)[1:]; C.append(np.stack([T[0] + (xp - T[0]) * (.3 + .7 * s), T[1] - .012 - (T[1] - .012 - .026) * s, z], -1)); phi.append(np.full(8, np.pi / 2)); C = np.concatenate(C); phi = np.concatenate(phi)
    # adelante (an = 0) en la caña pasa a ser arriba en el pie
    e1 = np.stack([0 * phi, np.sin(phi), -np.cos(phi)], -1); D = e1[:, None] * np.cos(an)[None, :, None] + np.array([1., 0, 0]) * np.sin(an)[None, :, None]; O = C[:, None] * np.ones((1, na, 1)); F = lambda q: np.where(q[..., 0] < .004, 1., m.cuerpo(q)); R = rayo(F, O, D, 0., hasta=.17, n=90); R[nc:] = np.maximum(R[nc:], nd.median_filter(R[nc:], (3, 3), mode="nearest")); e = extra(np.arange(len(C)) / (len(C) - 1), C)
    R = alisa(R, .8, 1.2) + e[:, None]
    if sobre: R[:nc] = np.maximum(R[:nc], nd.gaussian_filter(alto_pantalones(m, y, an[:-1], cx, cz), (1.5, 1), mode=("nearest", "wrap"))[:, np.r_[0:na - 1, 0]] * suave(alto - .075, alto - .03, y)[:, None] + .004); R[:nc + 3] = alisa(R[:nc + 3], 1., .8)
    X = O + D * R[..., None]; u0 = X[-1]; c0 = C[-1]; zf = punta - e[-1]; largo = c0[2] - zf; dom = []
    for q in (.35, .62, .82, .95, 1.): k = np.sqrt(max(1 - q ** 2.4, 0)); d = c0 + (u0 - c0) * max(k, .02); d[:, 2] = c0[2] - largo * q; dom.append(d)
    X = np.concatenate([X, np.stack(dom)]); O = np.concatenate([O, np.stack([np.broadcast_to(c0 - [0, 0, largo * q * .5], u0.shape) for q in (.35, .62, .82, .95, 1.)])]); X[..., 1] = np.maximum(X[..., 1], ybajo); X[..., 0] = np.maximum(X[..., 0], .003); return X, O, an, dict(punta=punta, talon=pie[:, 2].max(), nc=nc, y=y)


def contorno(m, X, an2, suma):
    """borde del pie visto de arriba, siguiendo la media ya hecha"""
    q = X.reshape(-1, 3); q = q[q[:, 1] < .045]; c = np.array([(q[:, 0].min() + q[:, 0].max()) / 2, (q[:, 2].min() + q[:, 2].max()) / 2]); w = q[:, [0, 2]] - c; r = []
    for t in an2: u = np.array([np.sin(t), -np.cos(t)]); r.append((w @ u).max())   # función de apoyo -> casco convexo
    h = np.array(r) + suma; R = np.array([np.min(h / np.maximum(np.cos(an2 - t), 1e-3) + 9 * (np.cos(an2 - t) < .05)) for t in an2]); R = nd.gaussian_filter1d(R[:-1], .8, mode="wrap"); return c, np.r_[R, R[:1]]


def aros(p, m, c, R, an2, perfil, caja, W):
    """perfil: [(y, suma, v)]"""
    u = np.stack([np.sin(an2), 0 * an2, -np.cos(an2)], -1); G = np.stack([np.array([c[0], y, c[1]]) + u * np.maximum(R + s, .002)[:, None] for y, s, _ in perfil]); G[..., 0] = np.maximum(G[..., 0], .002); n = norm_grilla(G); n = n * np.sign((n[1] * u).sum(-1).mean() or 1); U = uv_caja(caja, np.array([v for *_, v in perfil]), (an2 + np.pi) / (2 * np.pi)); p.s.grilla(G, n, U, W, .95)


def rig(n, c): W = np.zeros((n, c, 12)); W[..., H["RodillaDer"]] = 1; return W


def valenki(m, p):
    alto = m.art["RodillaDer"][1] * .70; X, O, an, d = media(m, alto, lambda t, C: np.interp(t, [0, .2, .45, .75, 1], [.024, .024, .023, .024, .020]), .004, sobre=True); f, c = X.shape[:2]; N = afuera(norm_grilla(X), X, O); q = ruido3(X, .10, 4) * .0035 + .0045 * np.exp(-((np.arange(f)[:, None] - 10 - 1.2 * np.sin(an * 2)) / 1.0) ** 2) - .004 * np.exp(-((np.arange(f)[:, None] - 12) / .9) ** 2); q[-3:] = 0; X = X + N * q[..., None]; X[..., 1] = np.maximum(X[..., 1], .004)
    X[0] += [0, .004, 0]; N = afuera(norm_grilla(X), X, O); U = uv_caja((0, 0, 1024, 700), np.linspace(0, 1, f), (an + np.pi) / (2 * np.pi)); W = rig(f, c); p.s.grilla(X, N, U, W, np.clip(.75 + .25 * suave(0, .05, X[..., 1]), 0, 1)); canto(X, W, U, O[0], p, .011, .06, ao=.4)
    a2 = circulo(41); c0, R = contorno(m, X, a2, .001); pr = [(0., -.9, .98), (0., -.012, .9), (.001, .001, .85), (.006, .005, .8), (.014, .004, .7), (.016, .002, .66), (.034, .0035, .3), (.044, .0045, .1), (.047, .0025, .05), (.045, -.006, .02)]; aros(p, m, c0, R, a2, pr, (0, 716, 1024, 300), rig(len(pr), 41)); espejo(p); return {"pie": .30, "corta": round(float(alto - .05), 3)}


def ojotas(m, p):
    X, O, an, d = media(m, .225, lambda t, C: np.interp(t, [0, .1, .4, 1], [.0065, .0035, .0035, .0040]), .016); f, c = X.shape[:2]; N = afuera(norm_grilla(X), X, O); fi = np.arange(f)[:, None]; q = .0028 * np.sin(fi * 2.4 + np.sin(an * 2)) * np.exp(-((fi - 8) / 4.) ** 2); X = X + N * q[..., None]; X[..., 1] = np.maximum(X[..., 1], .016); N = afuera(norm_grilla(X), X, O)
    U = uv_caja((0, 0, 1024, 700), np.linspace(0, 1, f), (an + np.pi) / (2 * np.pi)); W = rig(f, c); p.s.grilla(X, N, U, W, .97); canto(X, W, U, O[0], p, .004, .03)
    a2 = circulo(41); c0, R = contorno(m, X, a2, .005); pr = [(0., -.9, .98), (0., -.004, .9), (.002, .0, .85), (.009, -.001, .75), (.016, .0015, .65), (.019, 0., .6), (.0185, -.006, .55), (.0165, -.9, .4)]; aros(p, m, c0, R, a2, pr, (0, 716, 1024, 300), rig(len(pr), 41))
    # tira ancha por encima del empeine
    i0, i1 = d["nc"] + 10, d["nc"] + 14; sel = np.abs(an) < 2.0; filas = [i0, i0, i0 + .3, i1 - .3, i1, i1]; h = np.array([-.001, .005, .0085, .0085, .005, -.001]); fi, ci = np.meshgrid(filas, np.nonzero(sel)[0], indexing="ij"); g = lambda G: np.stack([nd.map_coordinates(G[..., k], [fi, ci], order=1) for k in range(3)], -1)
    V = g(X) + g(N) * h[:, None, None]; V[..., 1] = np.maximum(V[..., 1], .010); n = norm_grilla(V, False); n = n * np.sign((n * g(N)).sum(-1).mean()); p.s.grilla(V, n, uv_caja((0, 716, 1024, 300), np.linspace(.05, .5, 6), np.linspace(.2, .8, sel.sum())), rig(6, sel.sum())); espejo(p); return {"pie": .55}


def bufanda(m, p):
    a = m.art; cn = a["Cuello"] * [0, 1, 1]; n = 105; t = np.linspace(0, 1, n); th = .55 + t * 2 * np.pi * 1.93; D = hacia(th); y = cn[1] - .012 + .040 * t + .004 * np.sin(th * 3); base = rayo(m.torso_exacto, np.broadcast_to(cn, (n, 3)), D, 0., hasta=.16, n=60); base = np.maximum(nd.gaussian_filter1d(base, 4, mode="nearest"), .058); at = -np.cos(th) * -1
    gor = .021 * np.clip(np.minimum(t * 14, (1 - t) * 14) + .35, 0, 1) * (1 + .10 * np.sin(th * 5 + 2)); r = base + .016 + gor + .006 * (1 - t); C = np.stack([r * np.sin(th), y - .014 * np.cos(th) * 1.0, cn[2] - r * np.cos(th) - .006], -1); q = circulo(13); up = np.array([0, 1., 0]); T_ = unidad(np.gradient(C, axis=0)); lat = unidad(np.cross(T_, up)); arr = np.cross(lat, T_)
    ov = 1 + .10 * np.sin(q[None] * 3 + th[:, None] * 2.) + .06 * np.sin(q[None] * 5 - th[:, None] * 3); X = C[:, None] + (lat[:, None] * np.cos(q)[None, :, None] + arr[:, None] * 1.45 * np.sin(q)[None, :, None]) * (gor[:, None] * ov)[..., None]
    def pes(X): W = pesos_cuerpo(m, X, False); W *= .72; W[..., H["Cabeza"]] += .28; return W
    U = uv_caja((0, 0, 1024, 470), (q + np.pi) / (2 * np.pi), np.linspace(0, 1, n)[None]).transpose(1, 0, 2) if False else np.stack(np.broadcast_arrays((t * 1024 * 1.98)[:, None] / S, ((q + np.pi) / (2 * np.pi) * 470)[None] / S), -1); U[..., 0] %= 1.0001; N = afuera(norm_grilla(X, False), X, C[:, None] * np.ones((1, 13, 1)))
    ao = np.clip(.72 + .28 * np.cos(q - np.pi)[None] * np.sign(1) * -1 * -1, .4, 1) * np.ones((n, 1)); corte = np.nonzero(np.diff(U[:, 0, 0]) < 0)[0]; b = 0; W = pes(X)
    for e in list(corte) + [n - 1]:   # se corta donde la textura vuelve a empezar
        s = slice(b, e + 2 if e < n - 1 else n); u = U[s].copy()
        if e < n - 1: u[-1, :, 0] = 1.0
        p.s.grilla(X[s], N[s], u, W[s], np.clip(.55 + .45 * suave(-.02, .012, ((X[s] - cn) * unidad(((C[s] - cn) * [1, 0, 1]))[:, None]).sum(-1) - r[s][:, None]), 0, 1)); b = e + 1
    # las dos puntas que cuelgan
    T = m.torso(.05)
    for k, (t0, largo, an_, hol) in enumerate(((.50, .36, .058, .036), (.22, .25, .052, .045))):
        nf, nk = 17, 9; s = np.linspace(0, 1, nf); yy = cn[1] - .010 - s * largo * m.c["alto"] / 1.78; w = np.linspace(-1, 1, nk); G = []
        cz = np.interp(yy, [a["Pecho"][1], a["HombroDer"][1]], [a["Pecho"][2], a["HombroDer"][2]]); x0 = .125 * np.sin(t0) + .012 * np.sin(s * 5 + k); xs = x0[:, None] + an_ * (1 - .45 * np.exp(-s / .10))[:, None] * w[None]; o = np.stack(np.broadcast_arrays(xs, yy[:, None], cz[:, None] * 1.), -1); Tb = lambda q: np.where(q[..., 1] > cn[1] - .02, 1., T(q)); R = rayo(Tb, o, np.broadcast_to(np.array([0, 0, -1.]), o.shape), hol, hasta=.5)
        R[:3] = np.maximum(R[:3], 0); ref = R[3:].min(1); lleno = np.interp(yy, yy[3:][::-1], R[3:, nk // 2][::-1]); R[:3] = lleno[:3, None]; z = cz[:, None] - R; frente = C[(np.abs(th - t0 - 2 * np.pi)).argmin()][2] - .024; m0 = np.exp(-(s / .10) ** 2)[:, None]; z = z * (1 - m0) + np.minimum(z, frente) * m0; z = np.minimum.accumulate(z + s[:, None] * .02 * 0, 0) * .5 + z * .5; z = nd.gaussian_filter(z, (1.2, .8), mode="nearest"); z -= .004 * np.sin(w[None] * 5 + s[:, None] * 4 + k)
        G = np.stack([xs, np.broadcast_to(yy[:, None], xs.shape) + .004 * np.sin(w * 4)[None], z], -1); n_ = norm_grilla(G, False); n_ = n_ * np.sign(-n_[..., 2].mean()); vu = np.concatenate([np.arange(nk), np.arange(nk)[::-1], [0]]); cap = np.r_[np.full(nk, .0065), np.full(nk, -.0065), .0065]; borde = np.r_[.6, np.ones(nk - 2), .6]; borde = np.r_[borde, borde[::-1], .6]
        V = G[:, vu] + n_[:, vu] * (cap * borde)[None, :, None]; ce = G.mean(1, keepdims=True) * np.ones((1, len(vu), 1)); U = uv_caja((0 + 300 * k, 500, 280, 500), s * (1 if k == 0 else .72), np.r_[np.linspace(0, 1, nk), np.linspace(1, 0, nk), 0]); NN = np.concatenate([n_, -n_[:, ::-1], n_[:, :1]], 1); W = pes(V); W[..., H["Cabeza"]] *= np.clip(1 - s * 3, 0, 1)[:, None]; W /= W.sum(-1, keepdims=True); p.s.grilla(V, unidad(NN), U, W, .96)
        for j in range(nk):   # flecos
            for d_ in (-.25, .25):
                b0 = G[-1, j] + [d_ * an_ * 2 / nk, .004, 0]; r_ = np.random.RandomState(j * 7 + k + int(d_ * 8) + 9); e0 = b0 + [r_.uniform(-.006, .006), -.034 - r_.uniform(0, .012), r_.uniform(-.006, .002)]; tubito(p, np.linspace(b0, e0, 3), .0028, W[-1, j], (20, 520, 60, 40), 4, puntas=False)
    return {}


def hacer(tipo, m): p = Prenda(m); tap = globals()[tipo](m, p); return p.s.parte(), {"colores": DATOS[tipo][1], "tapado": tap}


if __name__ == "__main__":
    ar = sys.argv[1:]; op = lambda k, d=None: ar[ar.index(k) + 1] if k in ar else d; cu = op("--cuerpos", ",".join(P.CUERPOS)).split(","); tipos = [x for x in ar if x in DATOS] or list(DATOS); gr = []
    for t in tipos:
        for c in cu:
            m = Maniqui(c); r, d = hacer(t, m); print(t, c, len(r["v"]), len(r["tri"]), d["tapado"], np.isfinite(r["v"]).all(), flush=True)
            if "--sin-guardar" not in ar: P.guardar_prenda(DATOS[t][0] + "_" + t, c, {"tela": r}, d)
            col = np.array([int(DATOS[t][1][0][k:k + 2], 16) / 255 for k in (1, 3, 5)]) * 1.2; gr.append([(m.v, m.n, m.tri, (.85, .62, .5)), (r["v"].astype(float), r["n"].astype(float), r["tri"], col * r["col"][r["tri"][:, 0], :1])])
    if op("--ver"): hoja(gr, op("--ver"), giros=(.5, 2.4), alto=620, ancho=.8)
