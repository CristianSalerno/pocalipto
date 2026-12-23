"""Abrigos: telogreika (chaqueta acolchada), tapado largo con cinturón, tapado de piel gastado y campera deportiva.
python3 invierno_torso.py [telogreika tapado piel deportiva] [--cuerpos neutro,gordo] [--ver hoja.png] [--sin-guardar]"""
import sys
from invierno_comun import *
S = 1024
CUERPO, MDER, MIZQ, CUELLO, BOTON, CORDON = (0, 0, 1024, 600), (0, 612, 500, 246), (512, 612, 500, 246), (0, 870, 1024, 88), (4, 968, 48, 48), (64, 968, 120, 48)
COLORES = {"telogreika": ["#5f6142", "#4a4a38", "#8a7a55"], "tapado": ["#4a4b50", "#33343a", "#6a5138"], "piel": ["#6b4f37", "#4b3626", "#7d6146"], "deportiva": ["#27406b", "#e6e0cf", "#a8261c"]}


def angulos(na, tapa=.13):
    """columnas parejas más dos filos: la tapa de adelante"""
    a = circulo(na); a = a[(np.abs(np.abs(a) - tapa) > .035)]; return np.sort(np.r_[a, -tapa - .012, -tapa + .004, tapa - .004, tapa + .012])


def tapa_delantera(an, tapa=.13): return ((an > -tapa) & (an < tapa)).astype(float)


def cuello_alto(p, m, t, alto=.045, suma=.004, abre=.010, grueso=.007, boca=.0, tam=.0):
    """cuello parado: sale del aro y vuelve por adentro"""
    aro, cn, an = t["aro"], t["cn"], t["an"]; d = aro - cn; r = np.linalg.norm(d, axis=1); d = d / r[:, None]; f = np.array([-.006, .012, .5, .93, 1.0, .97, .5, .15]); g = np.array([suma, suma + .004, suma + abre * .5, suma + abre, suma + abre - grueso * .5, suma + abre - grueso, suma + abre * .5 - grueso, suma - grueso])
    h = np.where(f < .02, f, f * alto) ; fr = np.exp(-(an / .28) ** 2); H_ = h[:, None] * (1 - .28 * fr)[None]; adel = np.array([0, 0, -.010])   # el cuello acompaña al cuello: un poco para adelante
    X = cn + d[None] * (r[None] + g[:, None])[..., None] + np.stack([H_ * 0, H_, H_ * 0], -1) + adel * (H_ / alto)[..., None]; X[..., 2] += (.004 * np.sin(an * 5 + 1) * (H_ / alto)); W = pesos_cuerpo(m, X, False)
    # abierto adelante: dos puntas separadas
    if boca: X[..., 0] += np.sign(an) * boca * fr * (H_ / alto)
    U = uv_caja(CUELLO, np.linspace(1, 0, len(f)), np.linspace(0, 1, len(an))); p.s.grilla(X, unidad(norm_adentro(X, cn)), U, W, np.array([.6, .75, .95, 1, 1, .8, .55, .4])[:, None] * np.ones((1, len(an)))); return X


def norm_adentro(X, cn):
    N = norm_grilla(X); s = np.sign((N[2] * (X[2] - cn)).sum(-1).mean()); return N * s


def solapa(p, m, t, ancho=.085, grueso=.013, parado=.036, punta=.05, gap=.20, pelo=0., sem=3, nf=8):
    """cuello volcado sobre los hombros, con puntas adelante"""
    an = np.linspace(-np.pi - gap * 0, np.pi, 81); an = np.linspace(gap, 2 * np.pi - gap, 81); an2 = np.where(an > np.pi, an - 2 * np.pi, an); X, A = t["X"], t["an"]; N = afuera(norm_grilla(X), X, t["cn"] - [0, .15, 0])
    L = np.concatenate([np.zeros((1, len(A))), np.cumsum(np.linalg.norm(np.diff(X[::-1], axis=0), axis=-1), 0)])   # distancia desde el aro, bajando
    fr = np.exp(-((np.abs(an2) - gap) / .34) ** 2); w = ancho + punta * fr; filas = np.linspace(.0, 1, nf); P_, Q_ = [], []
    def en(an_, dist):
        i = np.interp(an_, A, np.arange(len(A))); r = []
        for G in (X[::-1], N[::-1]):
            j = np.array([np.interp(dd, L[:, int(round(ii))], np.arange(len(L))) for dd, ii in zip(dist, i)]); r.append(np.stack([nd.map_coordinates(G[..., k], [j, i], order=1, mode="nearest") for k in range(3)], -1))
        return r
    aro, cn = en(an2, an2 * 0)[0], t["cn"]; d = unidad((aro - cn) * [1, 0, 1]); up = np.array([0, 1., 0]); filas_ = [aro + d * .002, aro + d * .004 + up * parado * .6, aro + d * .010 + up * parado, aro + d * (.012 + grueso) + up * parado * .92]
    for q in filas:
        x, n = en(an2, .012 + q * w); al = .016 + grueso * (1 - .35 * q); n = unidad(n + d * .3); y = x + n * al; k = 1 - suave(0, .35, q); y = y * (1 - k * .5) + (filas_[3] - up * parado * .45 * 1 + d * .004) * k * .5; filas_.append(y)
    x, n = en(an2, .012 + w); filas_ += [x + n * .012 + unidad(x - aro) * .003, x + n * .004]; G = np.stack(filas_)
    if pelo: G[2:-1] += afuera(norm_grilla(G, False), G, cn - [0, .1, 0])[2:-1] * (pelo * ruido3(G[2:-1], .035, sem) + pelo * .7 * ruido3(G[2:-1], .016, sem + 1))[..., None]
    G[4:-2] = nd.gaussian_filter1d(G, .8, axis=0, mode="nearest")[4:-2]; W = pesos_cuerpo(m, G, False); n = norm_grilla(G, False); n = n * np.sign((n[6] * up).sum(-1).mean()); U = uv_caja(CUELLO, np.linspace(1, 0, len(G)), (an - gap) / (2 * np.pi - 2 * gap)); p.s.grilla(G, n, U, W, np.r_[.5, .65, .9, 1, np.linspace(.9, 1, nf), .8, .5][:, None] * np.ones((1, len(an)))); return G


def vuelta_botones(p, t, filas, th, radio=.011, alto=.005):
    X = t["X"]; N = afuera(norm_grilla(X), X, t["cn"] - [0, .3, 0]); i = [int(np.argmin(np.abs(t["y"] - y))) for y in filas]; j = int(np.argmin(np.abs(t["an"] - th))); q = X[i, j] + N[i, j] * .0015; botones(p.s, q, N[i, j], t["W"][i, j], radio, (BOTON[0] + 24, BOTON[1] + 24, 21), S, alto); return q, N[i, j]


def parche(p, t, y0, y1, a0, a1, h, caja, nf=8, nc=8, lomo=.3, tapita=0.):
    """bolsillo: un pedazo de la misma superficie, más afuera"""
    X, A, Y = t["X"], t["an"], t["y"]; N = afuera(norm_grilla(X), X, t["cn"] - [0, .3, 0]); fi, ci = np.meshgrid(np.interp(np.linspace(y1, y0, nf), Y, np.arange(len(Y))), np.interp(np.linspace(a0, a1, nc), A, np.arange(len(A))), indexing="ij"); g = lambda G: np.stack([nd.map_coordinates(nd.gaussian_filter(G[..., k], (1, 1)), [fi, ci], order=1) for k in range(G.shape[-1])], -1)
    x, n, w = g(X), unidad(g(N)), g(t["W"]); a, b = np.linspace(0, 1, nf)[:, None], np.linspace(0, 1, nc)[None]; bor = np.minimum(1, np.minimum(np.minimum(a, 1 - a) * (nf - 1), np.minimum(b, 1 - b) * (nc - 1))); V = x + n * (h * bor + .001 + tapita * (1 - a) * bor)[..., None] - n * (.006 * (1 - bor))[..., None]; U = uv_caja(caja, a[:, 0], b[0]); p.s.grilla(V, unidad(norm_grilla(V, False) * np.sign((norm_grilla(V, False) * n).sum(-1).mean()) + n * .4), U, w, .8 + .2 * bor)


def mangas(p, m, extra, na=33, nf=30, fin=.985, forma=None, puno=.0, arruga=.004, boca=.013):
    for lado, caja in (("Der", MDER), ("Izq", MIZQ)):
        q = manga(m, lado, extra, na, nf, fin, arruga, puno, 1 if lado == "Der" else 5); X, R = q["X"], q["R"]
        if forma: R = forma(q, R); X = q["O"] + q["D"] * R[..., None]
        u = (q["an"] + np.pi) / (2 * np.pi); u = 1 - u if lado == "Izq" else u; U = uv_caja(caja, np.linspace(0, 1, nf), u); N = afuera(norm_grilla(X), X, q["O"]); p.s.grilla(X, N, U, q["W"], ao_de(R)); canto(X[::-1], q["W"][::-1], U[::-1], q["O"][-1], p, boca, .035); q["X"] = X; q["R"] = R; q["U"] = U; yield lado, q


def tapado_de(m, bajo, muslo=True):
    y0, y1 = max(m.art["MusloDer"][1] - .08, 0), m.art["Cuello"][1]; r = {"tronco": [round(float((max(bajo + .03, y0) - y0) / (y1 - y0)), 3), .93], "manga": .90}; return r


def hacer(tipo, m):
    a = m.art; p = Prenda(m); cad = a["Cadera"][1]; largo = a["Cuello"][1] - cad
    if tipo == "telogreika":
        an = angulos(145); bajo = cad - .13; t = cuerpo_torso(m, bajo, lambda y: np.full(np.shape(y), .025), nb=25, nc=13, ang=an); L = np.cumsum(np.r_[0, np.linalg.norm(np.diff(t["X"][12], axis=0), axis=1)]); u = L / L[-1]; n = 28
        tp = tapa_delantera(an); al = suave(t["y"][-1], t["y"][-1] - .05, t["y"])[:, None]; puf = np.abs(np.sin(u * n * np.pi)) ** .55 * (1 - tp) + .75 * tp; dob = np.exp(-((t["y"] - bajo) / .02) ** 2)[:, None]; R = t["R"]
        cor = np.exp(-(((t["y"][:, None] - (bajo + .30 + .015 * np.sin(an * 3))) / .05) ** 2)) * .006; bol = .0032 * np.sin(t["y"][:, None] * 120 + 3 * np.sin(u * n * np.pi * 2)) * (1 - tp)
        R = R + ((.0095 * puf + bol) * (1 - dob * .8) * al) + .006 * tp - cor + .005 * ruido3(t["X"], .16, 2) * al; t["R"] = R; t["X"] = X = t["O"] + t["D"] * R[..., None]; t["W"] = W = pesos_cuerpo(m, X); U = uv_caja(CUERPO, 1 - t["k"], u); p.s.grilla(X, afuera(norm_grilla(X), X, t["O"]), U, W, ao_de(R, 30, .5)); canto(X, W, U, t["O"][0], p, .016, .06)
        cuello_alto(p, m, t, .048, .006, .012, .011); ys = np.linspace(bajo + .05, a["Cuello"][1] - .13, 5); vuelta_botones(p, t, ys, .03, .0115, .006)
        for s_ in (-1, 1): parche(p, t, bajo + .045, bajo + .185, s_ * .55 - .30, s_ * .55 + .30, .010, (200 if s_ < 0 else 380, 968, 170, 52), tapita=.004)
        def f(q, R):
            v = (q["an"] + np.pi) / (2 * np.pi); k = np.clip((q["t"] + .1) / 1.08, 0, 1)[:, None]; return R + (.0075 * np.abs(np.sin(v * 9 * np.pi)) ** .55 + .0028 * np.sin(q["t"][:, None] * 60 + 2 * np.sin(v * 40))) * suave(1, .93, k)
        list(mangas(p, m, lambda t_: .019 - .005 * suave(.6, 1, t_), 55, 32, forma=f, puno=.004))
    elif tipo in ("tapado", "piel"):
        piel = tipo == "piel"; an = angulos(97 if not piel else 105, .16); bajo = a["RodillaDer"][1] + (.01 if not piel else .19); cin = a["Tronco"][1] - .02
        ex = (lambda y: .030 - .010 * np.exp(-((y - cin) / .05) ** 2)) if not piel else (lambda y: np.full(np.shape(y), .042))
        t = cuerpo_torso(m, bajo, ex, nb=34, nc=13, ang=an, vuelo=.045 if not piel else .03, suav=(1.2, 1.8)); tp = tapa_delantera(an, .16); y = t["y"][:, None]; ba = suave(cin, bajo, y); R = t["R"]
        if not piel: R = R - np.exp(-((y - cin) / .028) ** 2) * .012 + ba * (.014 * np.sin(an * 7 + .8 * np.sin(an * 2 + 1)) + .008 * np.sin(an * 12 + 2)) * (1 - .8 * tp) + .006 * tp + np.exp(-((y - cin - .05) / .035) ** 2) * (.006 + .006 * np.sin(an * 16)) + .006 * ruido3(t["X"], .19, 4) * suave(t["ys"] + .1, t["ys"] - .05, y)
        else: q = t["X"]; R = R + ba * .010 * np.sin(an * 5 + 1) + (.0075 * ruido3(q * [1, .55, 1], .05, 5) + .004 * ruido3(q * [1, .6, 1], .022, 6)) + .006 * tp
        t["R"] = R; t["X"] = X = t["O"] + t["D"] * R[..., None]; t["W"] = W = pesos_cuerpo(m, X); L = np.cumsum(np.r_[0, np.linalg.norm(np.diff(X[22], axis=0), axis=1)]); u = L / L[-1]; U = uv_caja(CUERPO, 1 - t["k"], u); p.s.grilla(X, afuera(norm_grilla(X), X, t["O"]), U, W, ao_de(R, 20, .5)); canto(X, W, U, t["O"][0], p, .010 if not piel else .02, .07)
        if not piel:   # cinturón con hebilla
            i = t["y"]; yy = np.array([-.021, -.021, -.012, .012, .021, .021]) + cin; rr = np.array([[np.interp(v, i[:40], R[:40, j]) for j in range(len(an))] for v in yy]); rr = np.maximum(alisa(rr, .1, 1.5), rr - .002) + np.array([-.006, .004, .0065, .0065, .004, -.006])[:, None]; o = np.zeros((6, len(an), 3)); o[..., 1] = yy[:, None]; o[..., 2] = np.interp(yy, i[:34], t["O"][:34, 0, 2])[:, None]; B = o + hacia(an)[None] * rr[..., None]; W2 = pesos_cuerpo(m, B); p.s.grilla(B, afuera(norm_grilla(B), B, o), uv_caja((0, 964, 0, 0), [0] * 6, u) * 0 + uv_caja((196, 966, 560, 24), np.linspace(0, 1, 6), (u * 1) % 1.0001), W2, np.array([.5, .9, 1, 1, .9, .5])[:, None] * np.ones((1, len(an))))
            j = int(np.argmin(np.abs(an - .02))); c = B[2:4, j].mean(0); fw = np.array([0, 0, -1.]); q = np.array([[-.028, -.026], [.028, -.026], [.028, .026], [-.028, .026], [-.028, -.026]]); C = c + np.c_[q, np.zeros(5)] + fw * .005; C = np.concatenate([np.linspace(C[k], C[k + 1], 5)[:-1] for k in range(4)] + [C[:1]]); tubito(p, C, .0042, W2[2, j], (770, 966, 60, 24), 7, puntas=False); tubito(p, np.linspace(c + [-.028, 0, -.006], c + [.026, 0, -.010], 4), .003, W2[2, j], (770, 966, 60, 24), 6)
            solapa(p, m, t, .085, .012, .036, .06, .16)
            ys = np.linspace(cin - .20, a["Cuello"][1] - .20, 4); [vuelta_botones(p, t, ys, th, .013, .005) for th in (-.24, .24)]
            for s_ in (-1, 1): parche(p, t, cin - .17, cin - .12, s_ * .75 - .30, s_ * .75 + .30, .009, (200 if s_ < 0 else 380, 994, 170, 28), 5, 8)
            def f(q, R): k = q["t"]; b = suave(.80, .815, k)[:, None]; return R + b * .009
            list(mangas(p, m, lambda t_: .021 + .004 * t_, 33, 34, forma=f, arruga=.005))
        else:
            solapa(p, m, t, .125, .026, .045, .05, .20, pelo=.0075); ys = np.linspace(bajo + .22, a["Cuello"][1] - .22, 3); vuelta_botones(p, t, ys, .03, .017, .008)
            def f(q, R): X = q["O"] + q["D"] * R[..., None]; k = suave(.80, .86, q["t"])[:, None]; return R + .006 * ruido3(X * [1, .55, 1], .045, 7) + .0035 * ruido3(X, .02, 8) + k * .012
            list(mangas(p, m, lambda t_: .030 + .004 * t_, 37, 32, forma=f, arruga=.002))
    elif tipo == "deportiva":
        an = angulos(97, .05); bajo = cad - .055; t = cuerpo_torso(m, bajo, lambda y: .014 + .013 * suave(a["HombroDer"][1] - .19, a["HombroDer"][1] - .12, y), nb=26, nc=13, ang=an, suav=(1., 1.4)); y = t["y"][:, None]; R = t["R"]; al = suave(t["y"][-1], t["y"][-1] - .06, y); el = suave(bajo + .055, bajo + .045, y)
        R = R - el * .006 + np.exp(-((y - bajo - .075) / .03) ** 2) * (.009 + .004 * np.sin(an * 9)) + al * (1 - el) * (.0045 * ruido3(t["X"] * [1, 1.4, 1], .13, 9) + .0025 * ruido3(t["X"], .06, 3)) + el * .0012 * np.sin(an * 120); t["R"] = R; t["X"] = X = t["O"] + t["D"] * R[..., None]; t["W"] = W = pesos_cuerpo(m, X); L = np.cumsum(np.r_[0, np.linalg.norm(np.diff(X[14], axis=0), axis=1)]); u = L / L[-1]; U = uv_caja(CUERPO, 1 - t["k"], u); p.s.grilla(X, afuera(norm_grilla(X), X, t["O"]), U, W, ao_de(R, 34, .5)); canto(X, W, U, t["O"][0], p, .007, .05)
        cuello_alto(p, m, t, .052, .003, .012, .005, boca=.012); N = afuera(norm_grilla(X), X, t["O"]); j = int(np.argmin(np.abs(an))); C = X[:-2, j] + N[:-2, j] * .0016; tubito(p, C, .0042, W[:-2, j], CORDON, 6); tubito(p, np.linspace(C[-6], C[-6] + [0, -.026, -.004], 3), .003, W[-8, j], BOTON, 6)
        def f(q, R): k = suave(.90, .915, q["t"])[:, None]; return R - k * .007 + np.exp(-((q["t"] - .87) / .03) ** 2)[:, None] * .006
        list(mangas(p, m, lambda t_: .013 + .004 * suave(.32, .05, t_), 37, 36, fin=.99, forma=f, arruga=.0045, boca=.004))
    r = p.s.parte(); return r, {"colores": COLORES[tipo], "tapado": tapado_de(m, bajo)}


if __name__ == "__main__":
    ar = sys.argv[1:]; op = lambda k, d=None: ar[ar.index(k) + 1] if k in ar else d; cu = op("--cuerpos", ",".join(P.CUERPOS)).split(","); tipos = [x for x in ar if x in COLORES] or list(COLORES); gr = []
    for t in tipos:
        for c in cu:
            m = Maniqui(c); r, d = hacer(t, m)
            if "--sin-guardar" not in ar: P.guardar_prenda("torso_" + t, c, {"tela": r}, d)
            else: print(t, c, len(r["v"]), len(r["tri"]), d["tapado"], flush=True)
            col = np.array([int(COLORES[t][0][k:k + 2], 16) / 255 for k in (1, 3, 5)]) * 1.3; gr.append([(m.v, m.n, m.tri, (.85, .62, .5)), (r["v"].astype(float), r["n"].astype(float), r["tri"], col * r["col"][r["tri"][:, 0], :1])])
    if op("--ver"): hoja(gr, op("--ver"), giros=(.35, 2.6), alto=620, ancho=.8)
