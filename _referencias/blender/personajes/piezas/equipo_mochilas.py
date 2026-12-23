"""MOCHILAS del equipo: red avoska, ranets de pionero, bolso de cartero, veshmeshok, mochila militar y la del liquidador.
python3 equipo_mochilas.py [textura] [espalda_avoska ...] [cuerpos]"""
from equipo_comun import *
Z = np.array([0, 0, 1.]); PI = np.pi


def solapa(b, medio, hasta, uv, alto=.009, nu=13, nv=13, desde=.12, despega=.002, panza=.05, sem=2, pico=0., dura=12):
    """tapa que nace arriba contra la espalda, dobla y cae por atrás hasta la altura `hasta` (0..1). pico = cuánto baja más en el medio"""
    kk = np.linspace(0, 1, 40)
    def linea(sx):
        x = np.clip(np.abs(sx) * medio, 0, .97) * b.a; A, D = b.seccion(.985); z0 = b.espalda(b.y1); fin = hasta - pico * (1 - np.abs(sx)); y = np.linspace(b.y(.985), b.y(fin), 30); z = b.atras(np.minimum(x, b.seccion((y - b.y0) / b.alto)[0] * .975), y)
        L = np.concatenate([np.stack([np.full(10, b.y1), np.linspace(z0 + D * desde, max(z[0] - .012, z0 + D * (desde + .1)), 10)], -1), np.stack([y, z], -1)]); L = gaussian_filter1d(L, 1.1, axis=0, mode="nearest"); q = np.r_[0, np.cumsum(np.hypot(*np.diff(L, axis=0).T))]; return np.stack([np.interp(kk * q[-1], q, L[:, j]) for j in (0, 1)], -1)
    def base(S, Tt):
        X = np.zeros(S.shape + (3,))
        for i in range(S.shape[0]):
            L = linea(S[i, 0]); F = (1 - Tt[i]) / 2; X[i] = np.stack([S[i] * medio * b.a, np.interp(F, kk, L[:, 0]), np.interp(F, kk, L[:, 1])], -1)
        return X
    def normal(S, Tt):
        X = base(S, Tt); t = np.gradient(X, axis=1); n = uni(np.stack([0 * t[..., 0], t[..., 2], -t[..., 1]], -1)); return n * np.sign((n * np.array([0, .6, .8])).sum(-1, keepdims=True))
    p = M.almohada(lambda S, Tt: base(S, Tt) + normal(S, Tt) * despega, normal, alto, uv, nu, nv, panza, sem, dura); return p


def manija(b, ancho=.036, alto=.034, uv="cinta", zf=.12, r=.0036):
    e = b.e; t = np.linspace(0, PI, 11); C = np.stack([np.cos(t) * ancho * e, b.y1 - .008 + np.sin(t) ** .7 * alto * e, np.full(11, b.espalda(b.y1) + b.seccion(.97)[1] * zf)], -1); return tubo(C, r, uv, 6)


def cerrar(c, b, fijo, corr, pesar=None):
    pesar = pesar or pesos_saco(c, b); rig = K.juntar(*fijo); rig["W"] = pesar(rig["v"][:, 1]); return K.juntar(rig, *corr)


def base_z(m, z, n): return np.stack([m[0], m[1], z], -1)


# ---------------------------------------------------------------- AVOSKA: red con el mandado adentro
AVOSKA = dict(red=(0, 0, .5, .12), cinta=(0, .13, .5, .20), pan=(0, .22, .5, .55), diario=(.5, 0, 1, .42), repollo=(.5, .43, 1, .80), vidrio=(0, .57, .3, .86), tapita=(.32, .57, .48, .72), metal=(.32, .74, .48, .86), etiqueta=(.5, .82, 1, 1), pepino=(0, .88, .48, 1))


def avoska(c):
    b = Saco(c, a=.86, d=.95, y0=-.10, y1=.90, ex=2.2, arruga=0, perfil=([0, .08, .22, .42, .62, .80, .93, 1], [.20, .62, .92, 1, .90, .62, .34, .20], [.25, .66, .95, 1, .88, .62, .40, .30])); e = b.e; ps = []
    # la red: hilos en diagonal hacia los dos lados, con un nudo de cordón arriba
    n = 13; h = np.linspace(.0, 1, 17)
    for s in (1, -1):
        for i in range(n): ps.append(tubo(b.punto(((i / n) + s * h * .52) % 1.0, h), .0021 * e, "red", 4, False))
    for hh, r in ((.985, .0045), (.02, .003)): t = np.linspace(0, 1, 25); C = b.punto(t, np.full(25, hh)); C[-1] = C[0]; ps.append(tubo(C, r * e, "cinta", 6, False))
    # el mandado
    def en(x, k, zf): y = b.y(k); return np.array([x * b.a, y, b.espalda(y) + b.d * zf])
    ps.append(bola(en(-.34, .27, .56), np.array([.078, .074, .072]) * e, "repollo", giro(.3, .4, .2), 14, 10, .05, 2))
    ps.append(caja(en(.36, .30, .54), np.array([.044, .092, .050]) * e, "pan", giro(.05, .25, -.14), .28))
    ps.append(tubo(np.array([en(.10, .22, .72), en(.04, .5, .66), en(-.03, .86, .56)]) , .021 * e, "diario", 10))
    B = en(-.20, .50, .42); ej = np.array([-.20, 1, .05]); ps.append(torno(B, ej, Z, np.array([[.002, -.0], [.027, .0], [.028, .010], [.028, .082], [.013, .115], [.013, .135], [.016, .136], [.016, .148], [.001, .149]]) * e, "vidrio", 12))
    ps.append(torno(B + uni(ej) * .136 * e, ej, Z, np.array([[.0168, -.004], [.0168, .014], [.001, .0145]]) * e, "tapita", 12)); ps.append(torno(B, ej, Z, np.array([[.0287, .026], [.0287, .066]]) * e, "etiqueta", 12))
    for x, k, g in ((.06, .13, .5), (-.02, .11, -.7), (.42, .60, 1.2)): q = en(x, k, .55); d = np.array([np.cos(g), np.sin(g) * .4, .3]) * .045 * e; ps.append(tubo(np.array([q - d, q - d * .75, q, q + d * .75 + [0, .004, 0], q + d + [0, .006, 0]]), np.array([.005, .013, .016, .013, .005]) * e, "pepino", 8))
    return cerrar(c, b, ps, correas(c, b, pesos_saco(c, b), .0075, .0065, None))


def avoska_t():
    l = Lienzo(3); l.lona("red", "#cfc4a2", .6).lona("cinta", "#b9a87c", 1.4).metal("metal", "#8a8880", .3); i, xx, yy, w, h = l.r("red"); l.C[i] *= (.80 + .25 * np.sin(xx * .9 + yy * .5) ** 2)[..., None]; i, xx, yy, w, h = l.r("cinta"); l.C[i] *= (.74 + .3 * np.sin(xx * .5 + yy * .6) ** 2)[..., None]; l.alt[i] += 2.5 * np.sin(xx * .5 + yy * .6) ** 2
    l.cuero("pan", "#8a5226", .8); i, xx, yy, w, h = l.r("pan"); l.C[i] *= (.80 + .5 * suave(.3, .75, l.mu[i]))[..., None]; l.alt[i] += 5 * raya((xx - w * .5) - 6 * np.sin(yy * .1), 3) * -1
    l.lona("diario", "#d9d0b6", .1)
    def dia(d, w, h, im):
        g = np.random.default_rng(4); d.rectangle([w * .05, h * .04, w * .95, h * .13], fill="#8f2219"); texto(d, (w * .5, h * .085), "ПРАВДА? НЕТ", h * .065, "#e6d9b8")
        for col in range(3):
            for f in range(26):
                if col == 1 and 6 < f < 15: continue
                x = w * (.05 + .31 * col); y = h * (.17 + .031 * f); d.rectangle([x, y, x + w * (.28 - .08 * g.random() ** 3), y + h * .012], fill="#4a463d")
        d.rectangle([w * .37, h * .37, w * .63, h * .62], fill="#6d685c"); d.polygon(estrella(w * .5, h * .49, h * .08), fill="#b8ae92")
    l.dibujar("diario", dia, .25); l.pliegues("diario", 6, 3, 1.5); l.cuero("repollo", "#7f9b57", .6); i, xx, yy, w, h = l.r("repollo"); ve = np.abs(np.sin(xx * .055 + 1.4 * np.sin(yy * .04))) ** 14 + .6 * np.abs(np.sin(xx * .13 + yy * .08)) ** 20; l.C[i] = l.C[i] * (.85 + .4 * l.m2[i])[..., None] + (.22 * ve)[..., None]; l.alt[i] += 2.5 * ve
    l.metal("vidrio", "#dfe3dc", 0, .16, 0.); l.metal("tapita", "#6f8f6a", 0, .35, .7); l.lona("etiqueta", "#d8cfb4", .1); l.dibujar("etiqueta", lambda d, w, h, im: (d.rectangle([0, h * .12, w, h * .3], fill="#39608a"), [texto(d, (w * (.17 + .33 * k), h * .62), "КЕФИР", h * .36, "#39608a") for k in range(3)]), .2); l.cuero("pepino", "#4d6b2c", .45); l.guardar("espalda_avoska")


# ---------------------------------------------------------------- RANETS DE PIONERO
PIONERO = dict(cuero=(0, 0, 1, .27), fondo=(0, .28, .3, .46), tapa=(.31, .28, 1, .74), bolsillo=(0, .47, .3, .68), cinta=(0, .76, 1, .81), acolchado=(0, .82, 1, .88), metal=(0, .69, .3, .75), reflector=(0, .89, .14, 1), estrella=(.15, .89, .29, 1), regla=(.30, .89, 1, .94), lapiz=(.30, .95, 1, 1))


def pionero(c):
    b = Saco(c, a=.98, d=.74, y0=.06, y1=.80, ex=9, arruga=.15, perfil=([0, .04, .96, 1], [.96, 1, 1, .97], [.94, 1, 1, .95])); e = b.e; f = b.cuerpo("cuero", nt=41, h=[0, .02, .06, .3, .6, .9, .97, 1.])
    f.append(solapa(b, 1.0, .30, "tapa", .007, 13, 15, .02, .001, .03, 3)); f.append(manija(b, .045, .030, "cinta", .3, .0058))
    zt = lambda x, k: np.array([x * b.a, b.y(k), float(b.atras(np.array(x * b.a), np.array(b.y(k)))) + .009])
    for l in (1, -1):
        f.append(caja(zt(l * .52, .30) + Z * .003, np.array([.017, .027, .006]) * e, "metal", None, .25)); f.append(caja(zt(l * .52, .315) + Z * .010, np.array([.006, .010, .004]) * e, "metal", None, .3)); f.append(caja(zt(l * .52, .16) + Z * -.004, np.array([.013, .030, .005]) * e, "cinta", None, .2))
        f.append(torno(zt(l * .74, .74), Z, [0, 1, 0], np.array([[.019, 0], [.019, .005], [.015, .007], [.001, .009]]) * e, "reflector", 16)); f.append(b.lateral(l, .06, .58, .022 * e, "bolsillo", 9, 8, .12, 4, 9, .34))
    f.append(torno(zt(0, .56), Z, [0, 1, 0], np.array([[.030, 0], [.030, .004], [.027, .0065], [.001, .0075]]) * e, "estrella", 20))
    # regla y lápiz asoman por un costado
    p = b.costado(.42, b.y(.62), 1); f.append(caja(p + np.array([.012, .055, 0]) * e, np.array([.002, .105, .012]) * e, "regla", giro(.06, 0, -.05))); p = b.costado(.68, b.y(.60), 1); f.append(tubo(np.array([p + [.013, 0, 0], p + np.array([.017, .11, .01]) * e]), .0042 * e, "lapiz", 6)); f.append(tubo(np.array([p + np.array([.017, .11, .01]) * e, p + np.array([.0176, .127, .0115]) * e]), np.array([.0042, .0006]) * e, "regla", 6, False))
    return cerrar(c, b, f, correas(c, b, pesos_saco(c, b), .0165, .0045, None))


def pionero_t():
    l = Lienzo(11); [l.cuero(n, k, .42) for n, k in (("cuero", "#7e1c16"), ("fondo", "#5e1712"), ("tapa", "#96231a"), ("bolsillo", "#86201a"), ("cinta", "#5b3a22"), ("acolchado", "#5b3a22"))]; l.ribete("tapa", "#5b1812", 9, "1111", .6).ribete("bolsillo", "#5b1812", 7).ribete("cinta", None, 2, "0011", .5); i, xx, yy, w, h = l.r("cinta"); q = raya(np.hypot((xx % 26) - 13, yy - h / 2), 2.6); l.C[i] *= (1 - .8 * q)[..., None]; l.alt[i] -= 3 * q
    def d1(d, w, h, im): texto(d, (w * .5, h * .845), "ГОТОВ К УРОКАМ", h * .075, "#d9b264"); d.line([w * .14, h * .905, w * .86, h * .905], fill="#d9b264", width=int(h * .008))
    l.dibujar("tapa", d1, .5, .5); l.mugre("cuero", .4, .6).mugre("tapa", .25, .8); l.metal("metal", "#b9b4a4", .25, .34, .9).metal("reflector", "#c3301f", 0, .16, 0.); i, xx, yy, w, h = l.r("reflector"); l.alt[i] += 2.4 * (np.abs(np.sin(xx * .5)) + np.abs(np.sin(yy * .5))); l.C[i] *= (.75 + .4 * np.abs(np.sin(xx * .5) * np.sin(yy * .5)))[..., None]
    l.metal("estrella", "#c8a03c", .1, .3, .9); i, xx, yy, w, h = l.r("estrella"); q = (yy < h * .12)[..., None]; l.C[i] = np.where(q, l.C[i], rgb("#a8261c") * (.8 + .3 * l.mu[i])[..., None]); l.lona("regla", "#c9a563", .1); l.dibujar("regla", lambda d, w, h, im: [d.line([w * k / 40, 0, w * k / 40, h * (.6 if k % 5 == 0 else .35)], fill="#3a2a18", width=5) for k in range(40)], .1); l.metal("lapiz", "#c98f2b", 0, .5, 0.); l.guardar("espalda_pionero")


# la estrella dorada va en relieve: se agrega como malla aparte
def estrella3(c, r, alto, uv, eje=(0, 0, 1.)):
    q = np.array(estrella(0, 0, r)); q[:, 1] *= -1; ps = []; c = np.asarray(c, float); u0, v0, u1, v1 = M.R[uv]
    for i in range(10): a, b_ = q[i], q[(i + 1) % 10]; f = np.array([[0, 0, alto], [a[0], a[1], alto * .25], [b_[0], b_[1], alto * .25]]); n = uni(np.cross(f[1] - f[0], f[2] - f[0])); n = n * np.sign(n[2]); ps.append(K.al_derecho(dict(v=c + f, n=np.tile(n, (3, 1)), uv=np.stack([mezcla(u0, u1, .3 + .4 * (f[:, 0] / r * .5 + .5)), mezcla(v0, v1, .3 + .4 * (f[:, 1] / r * .5 + .5))], -1), tri=np.array([[0, 1, 2]]))))
    return K.juntar(*ps)


# ---------------------------------------------------------------- BOLSO DE CARTERO
CARTERO = dict(cuero=(0, 0, 1, .25), fondo=(0, .26, .3, .44), tapa=(.31, .26, 1, .74), carta=(0, .45, .3, .62), carta2=(0, .63, .3, .78), cinta=(0, .80, 1, .87), metal=(0, .89, .3, 1), diario=(.32, .76, .6, .79), acolchado=(.31, .89, 1, 1))


def cartero(c):
    b = Saco(c, a=1.18, d=.62, y0=-.16, y1=.46, ex=5, arruga=.7, perfil=([0, .05, .5, .95, 1], [.90, .97, 1, .97, .94], [.95, 1.08, 1, .80, .72])); e = b.e; f = b.cuerpo("cuero", nt=37); f.append(solapa(b, 1.0, .26, "tapa", .008, 15, 15, .02, .002, .06, 5, .10)); zt = lambda x, k: np.array([x * b.a, b.y(k), float(b.atras(np.array(x * b.a), np.array(b.y(k)))) + .010])
    for x, k, g, uv, s in ((-.45, 1.08, .16, "carta", .9), (-.10, 1.12, -.10, "carta2", 1.), (.28, 1.06, .07, "carta", 1.1), (.52, 1.03, -.22, "carta2", .8), (.10, 1.05, .25, "carta", .85)): f.append(caja(np.array([x * b.a, b.y(k), b.espalda(b.y1) + b.seccion(.95)[1] * (.10 + .025 * s)]), np.array([.056 * s, .038 * s, .0014]) * e, uv, giro(.12, 0, g)))
    for l in (1, -1): p, C, N = b.bajada(l * .55, .62, .02, .011 * e, "cinta", .013, .003); f.append(p); f.append(caja(zt(l * .55, .22) + Z * .008, np.array([.018, .014, .004]) * e, "metal", None, .3)); f.append(torno(b.costado(.5, b.y(.86), l), [l, 0, 0], [0, 1, 0], np.array([[.016, -.002], [.016, .004], [.010, .006], [.001, .006]]) * e, "metal", 12))
    # una sola correa, cruzada
    H = c.art["HombroDer"]; h = lambda k: mezcla(b.y1, H[1], k); G = [b.costado(.5, b.y(.86), -1), c.punto(-PI * .62, h(.12), .01), c.punto(-PI * .36, h(.24), .01), c.punto(-.35, h(.52), .01), c.punto(.28, h(.86), .012), np.array([H[0] * .56, H[1] + .055 * e, H[2] - .02]), np.array([H[0] * .58, H[1] + .05 * e, H[2] + .04]), c.punto(PI - .62, h(.80), .01), c.punto(PI - .95, h(.35), .01), b.costado(.5, b.y(.86), 1)]
    C, N = tender(c, G, 80); s = M.cinta(C + N * .002, N, .021 * e ** .5, "cinta", .004); o, n = tramo(C, N, 0, 1e-6 + np.linalg.norm(np.diff(C, axis=0), axis=1).sum(), 60); i = 26; tg = uni(o[i + 1] - o[i]); nn = uni(n[i] - tg * (n[i] @ tg)); s = K.juntar(s, M.bloque(o[i] + nn * .006, (np.cross(tg, nn), tg, nn), np.array([.027, .019, .005]) * e ** .5, uv="metal"))
    pesar = pesos_saco(c, b); W = c.pesos(s["v"]); k = suave(.09, 0, np.minimum(np.linalg.norm(s["v"] - C[0], axis=1), np.linalg.norm(s["v"] - C[-1], axis=1)))[:, None]; s["W"] = W * (1 - k) + pesar(s["v"][:, 1]) * k; return cerrar(c, b, f, [s], pesar)


def cartero_t():
    l = Lienzo(21); [l.cuero(n, k, .5) for n, k in (("cuero", "#5f3c21"), ("fondo", "#4a2e1a"), ("tapa", "#74492a"), ("cinta", "#4e3220"), ("acolchado", "#4e3220"))]; l.ribete("tapa", "#4a2d1a", 9, "1111", .7).ribete("cinta", None, 3, "0011", .6)
    def d1(d, w, h, im):
        k = "#dcb765"; g = int(h * .022); cx, cy = w * .5, h * .56; d.ellipse([cx - h * .11, cy - h * .12, cx + h * .09, cy + h * .08], outline=k, width=g); d.line([cx - h * .02, cy + h * .07, cx + h * .22, cy + h * .07], fill=k, width=g); d.polygon([(cx + h * .20, cy + h * .06), (cx + h * .34, cy - h * .02), (cx + h * .34, cy + h * .16), (cx + h * .20, cy + h * .08)], fill=k); d.line([cx - h * .02, cy - h * .11, cx - h * .24, cy - h * .11], fill=k, width=g); d.ellipse([cx - h * .27, cy - h * .135, cx - h * .22, cy - h * .085], fill=k); texto(d, (w * .5, h * .80), "ПОЧТА", h * .13, k)
    l.dibujar("tapa", d1, .5, .5); l.mugre("tapa", .3, .75).mugre("cuero", .45, .55).metal("metal", "#a8935c", .2, .36, .9); l.lona("diario", "#d9d0b6")
    for n, k, se in (("carta", "#e0d3ae", "#a8261c"), ("carta2", "#c9b48a", "#39608a")): l.lona(n, k, .1); l.dibujar(n, lambda d, w, h, im: (d.rectangle([w * .78, h * .08, w * .94, h * .36], fill=se), [d.line([w * .1, h * (.5 + .13 * q), w * (.62 - .1 * q), h * (.5 + .13 * q)], fill="#54483a", width=6) for q in range(3)], d.ellipse([w * .6, h * .1, w * .82, h * .42], outline="#3b3a44", width=5)), .1); l.ribete(n, None, 1, "1111", .1, 0)
    l.guardar("espalda_cartero")


# ---------------------------------------------------------------- VESHMESHOK: la bolsa de lona atada con sus propias correas
VESH = dict(lona=(0, 0, 1, .46), fondo=(0, .47, .28, .72), parche=(.30, .47, .55, .68), parche2=(.57, .47, .80, .66), cuello=(0, .74, 1, .84), cinta=(0, .86, 1, .92), metal=(.82, .47, 1, .6), cuerda=(0, .94, 1, 1))


def veshmeshok(c):
    b = Saco(c, a=1.10, d=1.12, y0=-.10, y1=1.02, ex=2.7, arruga=2.2, perfil=([0, .05, .16, .36, .56, .72, .82, .87, .90, .95, 1], [.62, .86, .99, 1.02, .98, .84, .55, .30, .22, .34, .44], [.66, .88, 1, 1.03, .96, .80, .50, .28, .20, .32, .42])); e = b.e
    t = np.linspace(0, 1, 49); h = np.array([0, .02, .06, .14, .26, .40, .54, .66, .75, .81, .85, .88, .90, .92, .955, 1.]); A, Hh = np.meshgrid(t, h, indexing="ij"); X = b.punto(A, Hh); ce = X[:-1].mean(0, keepdims=True); fr = suave(.45, .86, Hh) * (.10 + .16 * suave(.80, .9, Hh)); X = ce + (X - ce) * (1 + fr * np.sin(A * 2 * PI * 12) + .03 * np.sin(A * 2 * PI * 3 + Hh * 9) * suave(0, .2, Hh))[..., None]
    for i in range(X.shape[0]):   # que lo fruncido no se meta en la espalda
        X[i, :, 2] = np.maximum(X[i, :, 2], b.espalda(X[i, :, 1]) - .004)
    f = [Te.malla(X, M.al_rect(np.stack([A, 1 - Hh], -1), "lona"), True, ref=X.mean((0, 1)))]; o = X[:-1, 0]; q = (o - o.min(0)) / np.ptp(o, axis=0).clip(1e-6); f.append(Te.tapa(o, M.al_rect(q[:, [0, 2]], "fondo"), [0, -1, 0])); o = X[:-1, -1] - [0, .012 * e, 0]; q = (o - o.min(0)) / np.ptp(o, axis=0).clip(1e-6); f.append(Te.tapa(o, M.al_rect(q[:, [0, 2]], "fondo"), [0, 1, 0]))
    for hh, r in ((.895, .0065), (.912, .006)): t = np.linspace(0, 1, 25); C = b.punto(t, np.full(25, hh)); m = C[:-1].mean(0); C = m + (C - m) * 1.12; C[-1] = C[0]; f.append(tubo(C, r * e, "cuerda", 7, False))
    n0 = b.punto(np.array(.5), np.array(.90)) + Z * .006
    for l in (1, -1): f.append(tubo(n0 + np.array([[0, 0, 0], [l * .018, -.012, .012], [l * .028, -.05, .022], [l * .034, -.10, .030], [l * .030, -.135, .034]]) * e, .0042 * e, "cuerda", 6)); f.append(bola(n0 + np.array([l * .030, -.140, .034]) * e, np.full(3, .0085 * e), "cuerda", None, 8, 6))
    f.append(b.bolsillo(.30, .30, .12, .36, .004, "parche", 9, 9, .0, 3, 14, .004)); f.append(b.bolsillo(-.38, .24, .40, .58, .004, "parche2", 9, 9, .0, 4, 14, .006)); return cerrar(c, b, f, correas(c, b, pesos_saco(c, b), .0185, .0045, None))


def veshmeshok_t():
    l = Lienzo(31); l.lona("lona", "#77704c", 1.5).lona("fondo", "#5d573b", 1.5).lona("parche", "#8b7f63", 1.6).lona("parche2", "#5d6b58", 1.4).lona("cuello", "#77704c").lona("cinta", "#6b6444", 1.6).lona("cuerda", "#a99868", 1.).metal("metal", "#8a8778", .5, .5, .8)
    i, xx, yy, w, h = l.r("lona"); fr = suave(.50, .12, yy / h) * (.5 + .5 * np.sin(xx / w * 2 * PI * 12 + PI)); l.C[i] *= (1 - .38 * fr)[..., None]; l.alt[i] -= 3 * fr; l.pliegues("lona", 16, 4, 3.2).mugre("lona", .55, .62)
    def sello(d, w, h, im): k = "#2c2a22"; [(d.rectangle([w * x - h * .22, h * .60, w * x + h * .22, h * .82], outline=k, width=6), texto(d, (w * x, h * .67), "№ 3 / ШТ. 1", h * .055, k), texto(d, (w * x, h * .76), "НЕ ЖАЛОВАТЬСЯ", h * .038, k)) for x in (.62,)]
    l.dibujar("lona", lambda d, w, h, im: im.alpha_composite(espejo(sello, w, h)), .5)
    for n, g in (("parche", 5), ("parche2", 4)):
        i, xx, yy, w, h = l.r(n); d = np.minimum.reduce([xx, w - 1 - xx, yy, h - 1 - yy]); a = np.where(np.minimum(xx, w - xx) < np.minimum(yy, h - yy), yy, xx); q = raya(d - g, 1.5) * ((a % 9) < 5); l.C[i] = l.C[i] * (1 - .8 * q[..., None]) + np.array([.80, .74, .58]) * .8 * q[..., None]; l.alt[i] += 2 * q
    i, xx, yy, w, h = l.r("cuerda"); q = np.sin(xx * .45 + yy * .5) ** 2; l.C[i] *= (.62 + .5 * q)[..., None]; l.alt[i] += 3 * q; l.ribete("cinta", None, 2, "0011", .4, .1).guardar("espalda_veshmeshok")


def espejo(f, w, h):
    """las paredes del saco se leen espejadas: se dibuja y se da vuelta"""
    im = Image.new("RGBA", (w, h)); f(ImageDraw.Draw(im), w, h, im); return im.transpose(Image.FLIP_LEFT_RIGHT)


# ---------------------------------------------------------------- MOCHILA MILITAR GRANDE
MILITAR = dict(lona=(0, 0, 1, .28), fondo=(0, .29, .24, .47), tapa=(.25, .29, .72, .56), bolsillo=(.73, .29, 1, .50), solapita=(.73, .51, 1, .58), lado=(0, .48, .24, .70), manta=(.25, .57, .72, .76), espiral=(.73, .59, .92, .76), cinta=(0, .78, 1, .82), acolchado=(0, .83, 1, .89), metal=(0, .90, .3, 1), olla=(.31, .90, .7, 1), madera=(.71, .90, 1, .945), hierro=(.71, .95, 1, 1))


def militar(c):
    b = Saco(c, a=1.08, d=1.06, y0=-.12, y1=1.12, ex=4, arruga=1.2, perfil=([0, .05, .3, .8, .95, 1], [.86, .97, 1, .97, .90, .82], [.88, 1, 1.02, .92, .84, .74])); e = b.e; f = b.cuerpo("lona", nt=33); f.append(solapa(b, .99, .74, "tapa", .012, 13, 13, .05, .002, .08, 2))
    ya = lambda k: b.y(k)
    f.append(b.bolsillo(0, .80, .05, .36, .044 * e, "bolsillo", 13, 11, .16, 1)); f.append(b.bolsillo(0, .82, .29, .385, .008, "solapita", 11, 5, .05, 2, 10, .044 * e))
    for l in (1, -1):
        f.append(b.lateral(l, .05, .42, .036 * e, "lado", 9, 9, .2, 4 + l)); f.append(b.lateral(l, .50, .76, .026 * e, "lado", 9, 7, .2, 7 + l))
        p, C, N = b.bajada(l * .50, .90, .26, .0115 * e ** .5, "cinta", .010, .0026, 22, lambda k: .040 * e * suave(.40, .355, k)); f.append(p)
        for k, m in ((.70, (.017, .013, .006)), (.31, (.015, .010, .005))): i = int(np.argmin(np.abs(C[:, 1] - ya(k)))); f.append(M.bloque(C[i] + N[i] * .001, (np.array([1., 0, 0]), uni(np.cross(N[i], [1., 0, 0])), N[i]), np.array(m) * e ** .5, uv="metal"))
    # manta enrollada arriba, con dos correas
    r = .050 * e; an = b.a * 1.12; y = b.y1 + r * .86; z = b.espalda(b.y1) + b.seccion(.98)[1] * .46; xs = np.linspace(-an, an, 13); C = np.stack([xs, y + .004 * np.sin(xs * 31) - .010 * (xs / an) ** 2, z + .004 * np.sin(xs * 23 + 1)], -1); f.append(tubo(C, r * (1 - .10 * raya(np.abs(xs) - an * .55, .014)), "manta", 16, True, "espiral"))
    for l in (1, -1): t = np.linspace(0, 2 * PI, 21); f.append(barrido_cinto(np.stack([np.full(21, l * an * .55), y + np.cos(t) * r * 1.0 - .003, z + np.sin(t) * r * 1.0], -1), np.stack([0 * t, np.cos(t), np.sin(t)], -1), .0105 * e, .0032, "cinta", .4))
    # olla colgada a un costado y palita de zapador atrás
    p = b.costado(.55, ya(.30), -1) + np.array([-.052 * e, 0, 0]); f.append(torno(p, uni(np.array([-.15, -1, .12])), Z, np.array([[.001, -.052], [.046, -.052], [.050, -.046], [.050, .040], [.044, .046], [.001, .046]]) * e, "olla", 18)); t = np.linspace(0, PI, 9); f.append(tubo(p + np.stack([.0 * t, .050 + .030 * np.sin(t), np.cos(t) * .050], -1) * e, .0022 * e, "metal", 5))
    q = b.costado(.62, ya(.66), 1) + np.array([.030 * e, 0, 0]); f.append(tubo(np.array([q + np.array([.004, -.20, 0]) * e, q + np.array([.0, .06, .004]) * e]), .0125 * e, "madera", 9)); f.append(caja(q + np.array([.006, .125, .004]) * e, np.array([.0032, .078, .056]) * e, "hierro", giro(0, 0, .03), .35))
    return cerrar(c, b, f, correas(c, b, pesos_saco(c, b), .030, .012))


def militar_t():
    l = Lienzo(41); [l.lona(n, k, 1.3) for n, k in (("lona", "#4e5436"), ("fondo", "#383c28"), ("tapa", "#565c3b"), ("bolsillo", "#515738"), ("solapita", "#5b613f"), ("lado", "#4b5134"), ("acolchado", "#474c33"), ("cinta", "#766b45"))]; l.lona("manta", "#7d7a72", 2.2).lona("espiral", "#6d6a63", 1.5)
    for n, a in (("tapa", 8), ("bolsillo", 7), ("solapita", 5), ("lado", 6)): l.ribete(n, "#3f4429", a)
    l.ribete("acolchado", "#33372a", 4, "0011").ribete("cinta", None, 2, "0011", .4, .12).pliegues("lona", 14, 2).pliegues("lado", 5, 3).mugre("lona", .45, .6).mugre("bolsillo", .35, .7)
    l.dibujar("tapa", lambda d, w, h, im: (d.polygon(estrella(w * .5, h * .66, h * .15), fill="#a8261c"), texto(d, (w * .5, h * .885), "КУХНЯ №7", h * .085, "#cfc4a0")), .5); i, xx, yy, w, h = l.r("manta"); q = np.abs(xx / w - .5); b_ = ((q > .36) & (q < .42)) | ((q > .44) & (q < .46)); l.C[i] = np.where(b_[..., None], rgb("#8c2b22") * (.8 + .35 * l.mu[i])[..., None], l.C[i]); l.alt[i] += 1.5 * np.sin(yy * .4)
    i, xx, yy, w, h = l.r("espiral"); d = np.hypot(xx - w / 2, yy - h / 2); a = np.arctan2(yy - h / 2, xx - w / 2); q = np.abs(np.sin(d * .33 - a / 2)) ** 5; l.C[i] *= (1.05 - .75 * q)[..., None]; l.alt[i] -= 4 * q
    l.metal("metal", "#8d8a78", .3, .4, .85).metal("olla", "#6f746a", .35, .42, .8, "#55604a", .5).metal("hierro", "#5c5c5a", .5, .45, .85); l.cuero("madera", "#8b6236", .7); i, xx, yy, w, h = l.r("madera"); l.C[i] *= (.8 + .3 * np.sin(yy * 1.3 + 2 * l.mu[i] * 6) ** 2)[..., None]; l.guardar("espalda_militar")


# ---------------------------------------------------------------- MOCHILA DE LIQUIDADOR
LIQUI = dict(chapa=(0, 0, 1, .26), fondo=(0, .27, .22, .45), frente=(.23, .27, .62, .66), tapa=(.63, .27, 1, .46), cinta=(0, .70, 1, .75), acolchado=(0, .76, 1, .83), goma=(0, .84, .5, .90), metal=(0, .91, .3, 1), dial=(.63, .47, .80, .64), tanque=(.31, .91, .7, 1), luz=(.82, .47, .92, .57), aviso=(.52, .84, 1, .90), franja=(0, .46, .22, .69))


def liquidador(c):
    b = Saco(c, a=1.04, d=.90, y0=-.02, y1=1.0, ex=8, arruga=0, perfil=([0, .03, .97, 1], [.94, 1, 1, .95], [.92, 1, 1, .94])); e = b.e; f = b.cuerpo("chapa", nt=41, h=[0, .012, .035, .35, .70, .965, .988, 1.]); zt = lambda x, k: np.array([x * b.a, b.y(k), float(b.atras(np.array(x * b.a), np.array(b.y(k))))]); D = b.d
    f.append(caja(zt(0, .37) + Z * .010, np.array([b.a * .84, b.alto * .30, .014 * e]), "frente", None, .3)); f.append(caja(np.array([0, b.y1 + .006, b.espalda(b.y1) + D * .5]), np.array([b.a * 1.0, .013 * e, D * .52]), "tapa", None, .3))
    for l in (1, -1):
        for k in (.985, .03): f.append(caja(np.array([l * b.a * .93, b.y(k), b.espalda(b.y(k)) + D * .93]), np.array([.017, .022, .017]) * e, "metal", None, .3))
        f.append(caja(zt(l * .62, .90) + Z * .006, np.array([.014, .034, .006]) * e, "metal", None, .3))
        # tanque al costado, con sus aros
        p = b.costado(.5, b.y(.45), l) + np.array([l * .030 * e, 0, 0]); f.append(torno(p, [0, 1, 0], Z, np.array([[.001, -.150], [.020, -.146], [.034, -.128], [.034, .118], [.022, .138], [.010, .144], [.010, .162], [.001, .163]]) * e, "tanque", 14))
        for dy in (-.085, .075): f.append(torno(p + np.array([0, dy, 0]) * e, [0, 1, 0], Z, np.array([[.036, -.008], [.0365, -.008], [.0365, .008], [.036, .008]]) * e, "metal", 14))
        # manguera: del tanque a la tapa
        A = p + np.array([0, .160, 0]) * e; B = zt(l * .30, .80) + Z * .012; m = (A + B) / 2 + np.array([l * .01, .050, .050]) * e; t = np.linspace(0, 1, 15)[:, None]; C = (1 - t) ** 3 * A + 3 * (1 - t) ** 2 * t * (A + [0, .06 * e, 0]) + 3 * (1 - t) * t ** 2 * (B + np.array([l * .02, .03, .07]) * e) + t ** 3 * B; f.append(tubo(C, .0095 * e * (1 + .10 * np.cos(np.arange(15) * PI)), "goma", 9)); f.append(torno(B, Z, [0, 1, 0], np.array([[.015, -.010], [.015, .008], [.010, .010]]) * e, "metal", 12))
    f.append(torno(zt(0, .80), Z, [0, 1, 0], np.array([[.030, -.006], [.030, .010], [.026, .013], [.0255, .010]]) * e, "metal", 20)); u0, v0, u1, v1 = M.R["dial"]; a = np.linspace(0, 2 * PI, 21)[:-1]; o = zt(0, .80) + Z * .011 * e + np.stack([np.cos(a), np.sin(a), 0 * a], -1) * .026 * e; f.append(Te.tapa(o, M.al_rect(np.stack([.5 + .5 * np.cos(a), .5 - .5 * np.sin(a)], -1), "dial"), Z))
    p = np.array([b.a * .60, b.y1 + .020 * e, b.espalda(b.y1) + D * .6]); f.append(torno(p, [0, 1, 0], Z, np.array([[.016, -.002], [.016, .006], [.013, .007], [.013, .022], [.008, .030], [.001, .032]]) * e, "luz", 12)); f.append(manija(b, .05, .046, "goma", .25, .0062)); f.append(tubo(np.array([[-b.a * .62, b.y1, b.espalda(b.y1) + D * .3], [-b.a * .64, b.y1 + .17 * e, b.espalda(b.y1) + D * .34]]), np.array([.0030, .0016]) * e, "metal", 5)); f.append(bola(np.array([-b.a * .64, b.y1 + .172 * e, b.espalda(b.y1) + D * .34]), np.full(3, .006 * e), "luz", None, 8, 6))
    return cerrar(c, b, f, correas(c, b, pesos_saco(c, b), .031, .013))


def trebol(d, cx, cy, r, k, f):
    d.ellipse([cx - r * 1.22, cy - r * 1.22, cx + r * 1.22, cy + r * 1.22], fill=f, outline=k, width=max(2, int(r * .07)))
    for a in (270, 30, 150): d.pieslice([cx - r, cy - r, cx + r, cy + r], a - 30, a + 30, fill=k)
    d.ellipse([cx - r * .32, cy - r * .32, cx + r * .32, cy + r * .32], fill=f); d.ellipse([cx - r * .19, cy - r * .19, cx + r * .19, cy + r * .19], fill=k)


def liquidador_t():
    l = Lienzo(51); [l.metal(n, "#77756e", .32, .45, .75, k, .30) for n, k in (("chapa", "#8d918c"), ("fondo", "#70746f"), ("frente", "#9a9e98"), ("tapa", "#868a85"))]; i, xx, yy, w, h = l.r("frente"); d = np.minimum.reduce([xx, w - 1 - xx, yy, h - 1 - yy]); l.C[i] *= (1 - .5 * raya(d - 9, 1.5))[..., None]; l.alt[i] -= 3 * raya(d - 9, 1.5)
    for x in (.06, .94):
        for y in (.05, .5, .95): q = raya(np.hypot(xx - x * w, yy - y * h), 3.2); l.alt[i] += 5 * q; l.C[i] *= (1 - .25 * q)[..., None]
    l.dibujar("frente", lambda d, w, h, im: (trebol(d, w * .5, h * .36, h * .185, "#26241f", "#d9a21f"), texto(d, (w * .5, h * .70), "ЛИКВИДАТОР", h * .082, "#7f1d15"), texto(d, (w * .5, h * .80), "РУКАМИ НЕ ТРОГАТЬ", h * .048, "#26241f"), [d.polygon([(w * (.06 + .11 * k), h * .95), (w * (.115 + .11 * k), h * .95), (w * (.155 + .11 * k), h * .875), (w * (.10 + .11 * k), h * .875)], fill="#d9a21f") for k in range(8)]), .35, .5, 0.); l.mugre("frente", .3, .8, "#5a3a22").mugre("chapa", .5, .6, "#5a3a22")
    l.lona("cinta", "#c99a22", 1.4).ribete("cinta", None, 2, "0011", .4, .1).lona("acolchado", "#b98a1f", 1.2).ribete("acolchado", "#3b382f", 5, "0011").cuero("goma", "#26262a", .6); i, xx, yy, w, h = l.r("goma"); l.alt[i] += 3 * np.sin(yy * 1.1); l.metal("metal", "#8c8b84", .3, .38, .85).metal("tanque", "#77756e", .3, .4, .75, "#5f7a63", .32); i, xx, yy, w, h = l.r("tanque"); q = (np.abs(yy / h - .5) < .10)[..., None]; l.C[i] = np.where(q, rgb("#e6d9b8") * (.75 + .3 * l.mu[i])[..., None], l.C[i])
    l.lona("dial", "#ddd6bf", .1); i, *_ = l.r("dial"); l.rug[i] = .2
    def dial(d, w, h, im): [d.line([w * (.5 + .34 * np.cos(a)), h * (.62 - .34 * np.sin(a)), w * (.5 + .43 * np.cos(a)), h * (.62 - .43 * np.sin(a))], fill="#26241f", width=5) for a in np.linspace(.2, PI - .2, 9)]; d.arc([w * .1, h * .22, w * .9, h * 1.02], 305, 350, fill="#a8261c", width=14); d.line([w * .5, h * .62, w * .80, h * .40], fill="#a8261c", width=8); d.ellipse([w * .45, h * .57, w * .55, h * .67], fill="#26241f"); texto(d, (w * .5, h * .80), "Р/ч", h * .13, "#26241f")
    l.dibujar("dial", dial, .05); l.metal("luz", "#e08a1e", 0, .2, 0.); l.guardar("espalda_liquidador", 1.6)


PIEZAS = {"espalda_avoska": (AVOSKA, avoska, avoska_t, {}), "espalda_pionero": (PIONERO, pionero, pionero_t, {}), "espalda_cartero": (CARTERO, cartero, cartero_t, {}), "espalda_veshmeshok": (VESH, veshmeshok, veshmeshok_t, {}), "espalda_militar": (MILITAR, militar, militar_t, {}), "espalda_liquidador": (LIQUI, liquidador, liquidador_t, {})}
if __name__ == "__main__": correr(PIEZAS)
