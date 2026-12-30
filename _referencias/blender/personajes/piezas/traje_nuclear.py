"""Traje blanco para entrar a la planta: chaqueta, pantalón y botas de goma, para los seis cuerpos.
python3 traje_nuclear.py [torso piernas pies] [--cuerpos ...] [--ver hoja.png] [--sin-guardar]
La capucha con visor está en cabeza_nuclear.py; el tanque de aire, en equipo_nuclear.py; los dibujos, en nuclear_textura.py."""
import sys
from invierno_torso import *
import invierno_resto as IR
from invierno_resto import espejo, media, contorno, aros, rig, circulo


def torso(m):
    """chaqueta abolsada: tapa del cierre, cuello alto, cintura con elástico y cinta en los puños"""
    a = m.art; cad = a["Cadera"][1]; p = Prenda(m); an = angulos(97, .05); bajo = cad - .085; hom = a["HombroDer"][1]
    t = cuerpo_torso(m, bajo, lambda y: .021 + .010 * suave(hom - .19, hom - .12, y), nb=30, nc=13, ang=an, suav=(1.2, 1.6)); y = t["y"][:, None]; R = t["R"]
    al = suave(t["y"][-1], t["y"][-1] - .06, y); cin = bajo + .115; el = np.exp(-((y - cin) / .016) ** 2)
    # el elástico aprieta y la tela se embolsa arriba y abajo
    R = R - el * .007 + np.exp(-((y - cin - .062) / .036) ** 2) * (.010 + .004 * np.sin(an * 7 + 1)) + np.exp(-((y - cin + .050) / .030) ** 2) * .005 * (1 + .5 * np.sin(an * 8))
    R = R + al * (1 - el) * (.0060 * ruido3(t["X"] * [1, 1.5, 1], .14, 9) + .0030 * ruido3(t["X"], .06, 3)) + el * .0014 * np.sin(an * 60) * suave(.10, .2, np.abs(an))
    t["R"] = R; t["X"] = X = t["O"] + t["D"] * R[..., None]; t["W"] = W = pesos_cuerpo(m, X)
    L = np.cumsum(np.r_[0, np.linalg.norm(np.diff(X[14], axis=0), axis=1)]); u = L / L[-1]; U = uv_caja(CUERPO, 1 - t["k"], u); t["u"] = u
    p.s.grilla(X, afuera(norm_grilla(X), X, t["O"]), U, W, ao_de(R, 34, .5)); canto(X, W, U, t["O"][0], p, .008, .05)
    cuello_alto(p, m, t, .066, .004, .014, .007, boca=.012)
    # tapa del cierre: una tira que baja por el medio, un poco levantada
    parche(p, t, bajo + .012, a["Cuello"][1] - .035, -.13, .13, .0055, (478, 6, 68, 588), nf=26, nc=7, lomo=.35)
    def f(q, R):
        k = suave(.90, .915, q["t"])[:, None]; cinta = suave(.79, .80, q["t"]) * suave(.885, .875, q["t"])
        return R - k * .006 + np.exp(-((q["t"] - .73) / .05) ** 2)[:, None] * .008 - cinta[:, None] * .002
    list(mangas(p, m, lambda t_: .018 + .006 * suave(.34, .05, t_), 41, 36, fin=.99, forma=f, arruga=.0060, boca=.004))
    r = p.s.parte(); return r, {"colores": ["#ffffff"], "tapado": tapado_de(m, bajo)}


def piernas(m):
    """pantalón ancho con rodilleras; abajo se angosta para entrar en la bota"""
    p = Prenda(m); a = m.art; H = IR.H; y1, y0 = a["Cadera"][1] + .105, .062; nf, na = 73, 33; k = np.linspace(0, 1, nf); y = y1 + (y0 - y1) * k; an = circulo(na); D = IR.hacia(an); px = k * 960; e = a["RodillaDer"][1] / .50
    ent = a["MusloDer"][1] - .055
    cx = np.interp(y, [a["TobilloDer"][1], a["RodillaDer"][1], ent - .05], [a["TobilloDer"][0], a["RodillaDer"][0], a["MusloDer"][0]]) * suave(ent + .05, ent - .03, y); cz = np.interp(y, [a["TobilloDer"][1], a["RodillaDer"][1], a["MusloDer"][1]], [a["TobilloDer"][2] + .004, a["RodillaDer"][2], a["MusloDer"][2]])
    O = np.stack([cx, y, cz], -1)[:, None] * np.ones((1, na, 1)); F = lambda q: np.where((q[..., 0] < -.002) & (q[..., 1] < ent + .02), 1., m.torso_exacto(q)); R = rayo(F, O, np.broadcast_to(D, (nf, na, 3)), 0., hasta=.40)
    ho = np.interp(y, [.06, .20 * e, .375 * e, .425 * e, .46 * e, .62 * e, a['Cadera'][1] - .07, a['Cadera'][1] - .01, y1], [.006, .008, .008, .022, .032, .030, .017, .007, .005]); R = R + ho[:, None]; tope = np.where(D[None, :, 0] < -1e-6, cx[:, None] / np.maximum(-D[None, :, 0], 1e-6), 9.)
    corr = cx[:, None] * np.abs(D[None, :, 0]) * suave(ent - .16, ent - .01, y)[:, None]; R = alisa(R + corr, 1.4, 1.6); R = cuelga(R[::-1], y[::-1], .6)[::-1]; R = np.maximum(alisa(R, 1., .5) - corr, .004); lib = suave(-.01, .03, tope - R); lib = np.where(tope > 8, 1., lib)
    rod = a["RodillaDer"][1]; bolsa = np.exp(-((y - rod + .065) / .045) ** 2)[:, None] * (.008 + .004 * np.sin(3 * an + 1)); arr = np.abs(np.sin(y[:, None] * 42 + 1.5 * np.sin(an * 2 + 1)[None])) ** 1.4 * suave(rod + .16, rod - .02, y)[:, None] * suave(.16 * e, .30 * e, y)[:, None] * .006
    q = O + D * R[..., None]; fuera = suave(.375 * e, .44 * e, y)[:, None]; R = R + lib * fuera * (bolsa + arr + (.008 * ruido3(q * [1, .7, 1], .13, 3) + .003 * ruido3(q, .05, 8)) * suave(a['Cadera'][1] - .01, a['Cadera'][1] - .09, y)[:, None])
    R = R + lib * np.exp(-(((y - rod - .01) / .058) ** 4))[:, None] * suave(.95, .75, np.abs(an))[None] * .005   # la rodillera sobresale
    R[0] -= .004 * lib[0]; R = np.minimum(R, tope)
    X = O + D * R[..., None]; X[..., 0] = np.maximum(X[..., 0], 0); sel = (m.brazo < .5) & ((m.W[:, H["MusloIzq"]] + m.W[:, H["RodillaIzq"]]) < .1); W = IR.pesos_de(m, X.reshape(-1, 3), sel, .04).reshape(nf, na, 12); c = suave(.02, 0, X[..., 0]) * suave(a["MusloDer"][1] - .10, a["MusloDer"][1], y)[:, None]
    W[..., H["Cadera"]] += c * W[..., H["MusloDer"]] * .5; W[..., H["MusloDer"]] *= 1 - c * .5
    # la rodillera va siempre en las mismas filas del dibujo, mida lo que mida la pierna
    v = np.interp(y, [y0, rod - .068, rod + .048, y1], [1, .66, .54, 0])
    U = uv_caja((0, 0, 500, 960), v, (an + np.pi) / (2 * np.pi)); N = afuera(norm_grilla(X), X, O); N[..., 0] *= np.where(y[:, None] > ent, suave(0, .02, X[..., 0]), 1.); N[..., 2] += .02 * np.sign(X[..., 2] - cz[:, None]); p.s.grilla(X, IR.unidad(N), U, W, ao_de(R, 26, .5)); canto(X[::-1], W[::-1], U[::-1], O[-1], p, .010, .05); canto(X, W, U, O[0], p, .006, .03); n0 = len(p.s.p); espejo(p)
    for i in range(n0, len(p.s.p)): w = list(p.s.p[i]); w[3] = w[3] + [.5, 0]; p.s.p[i] = tuple(w)
    th = np.linspace(-.12, np.pi + .12, 21); o = np.array([0, ent + .10, a["MusloDer"][2]]); d = np.stack([0 * th, -np.sin(th), -np.cos(th)], -1); r = nd.gaussian_filter1d(rayo(m.torso_exacto, np.broadcast_to(o, d.shape), d, .014, hasta=.40), 1.5, mode="nearest"); xs = np.linspace(-.080, .080, 9)
    G = o + d[:, None] * (r[:, None] - .5 * np.abs(xs)[None] ** 1.5 * .6)[..., None] + np.array([1., 0, 0]) * xs[None, :, None]; n = norm_grilla(G, False); n = n * np.sign((n * d[:, None]).sum(-1).mean()); w = np.zeros(G.shape[:2] + (12,)); q = suave(-.07, .07, xs); w[..., H["Cadera"]] = .5; w[..., H["MusloDer"]] = .5 * q; w[..., H["MusloIzq"]] = .5 * (1 - q); p.s.grilla(G, n, uv_caja((60, 130, 180, 260), np.linspace(0, 1, 21), np.linspace(0, 1, 9)), w, .7)
    return p.s.parte(), {"colores": ["#ffffff"], "tapado": {"pierna": .86, "tronco": [0, .10]}}


def pies(m):
    """botas altas de goma, por afuera del pantalón, con suela gruesa y cinta en la boca"""
    p = Prenda(m); alto = m.art["RodillaDer"][1] * .74; X, O, an, d = media(m, alto, lambda t, C: np.interp(t, [0, .10, .2, .45, .75, 1], [.036, .029, .023, .021, .021, .017]), .004); f, c = X.shape[:2]; N = afuera(norm_grilla(X), X, O)
    tb = m.art["TobilloDer"][1]; y = X[..., 1]; al = X[:, :1, 1] * 0 + O[:, :1, 1]
    q = .0035 * np.sin((al - tb) * 95 + .8 * np.cos(an)[None]) * np.exp(-((al - tb - .045) / .035) ** 2) + .0025 * ruido3(X, .07, 4); q = q + .0035 * np.exp(-((al - alto + .012) / .010) ** 2) * (O[:, :1, 1] > tb + .05); q[-3:] = 0
    # en el empeine las filas se pisaban y quedaba un pliegue roto: adelante, cada fila va más abajo y más afuera que la anterior
    X = X + N * q[..., None]; nc = d["nc"]; w = suave(.1, .6, np.cos(an))[None]; r = slice(nc - 4, -5)
    for e in (1, 2): X[r, :, e] += (np.minimum.accumulate(X[r, :, e], 0) - X[r, :, e]) * w
    liso = nd.gaussian_filter1d(X, 1.3, axis=0, mode="nearest"); z = np.zeros(f); z[nc - 3:nc + 9] = 1; z = nd.gaussian_filter1d(z, 1.); X += (liso - X) * z[:, None, None] * w[..., None]
    X[..., 1] = np.maximum(X[..., 1], .004); X[..., 0] = np.maximum(X[..., 0], .003)
    N = afuera(norm_grilla(X), X, O); U = uv_caja((0, 0, 1024, 700), np.linspace(0, 1, f), (an + np.pi) / (2 * np.pi)); W = rig(f, c); p.s.grilla(X, N, U, W, np.clip(.75 + .25 * suave(0, .05, X[..., 1]), 0, 1)); canto(X, W, U, O[0], p, .010, .06, ao=.4)
    a2 = circulo(49); c0, R = contorno(m, X, a2, .0015)
    pr = [(0., -.9, .98), (0., -.010, .92), (.001, .003, .86), (.010, .0075, .74), (.022, .0065, .60), (.025, .0035, .54), (.030, .0040, .48), (.044, .0050, .20), (.050, .0040, .08), (.050, -.006, .02)]
    aros(p, m, c0, R, a2, pr, (0, 716, 1024, 300), rig(len(pr), 49)); espejo(p)
    return p.s.parte(), {"colores": ["#ffffff"], "tapado": {"pie": .30, "corta": round(float(alto - .05), 3)}}


if __name__ == "__main__":
    ar = sys.argv[1:]; op = lambda k, d=None: ar[ar.index(k) + 1] if k in ar else d; cu = op("--cuerpos", ",".join(P.CUERPOS)).split(","); T = {"torso": torso, "piernas": piernas, "pies": pies}; tipos = [x for x in ar if x in T] or list(T); gr = []
    for c in cu:
        m = Maniqui(c); g = [(m.v, m.n, m.tri, (.85, .62, .5))]
        for t in tipos:
            r, d = T[t](m)
            if "--sin-guardar" not in ar: P.guardar_prenda(t + "_nuclear", c, {"tela": r}, d)
            print(t, c, len(r["v"]), len(r["tri"]), d["tapado"], flush=True)
            g.append((r["v"].astype(float), r["n"].astype(float), r["tri"], np.array({"torso": (.95, .93, .86), "piernas": (.82, .84, .88), "pies": (.95, .82, .4)}[t]) * r["col"][r["tri"][:, 0], :1]))
        gr.append(g)
    if op("--ver"): hoja(gr, op("--ver"), giros=(.35, 2.6), alto=620, ancho=.8)
