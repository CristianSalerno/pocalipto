"""CHALECOS (lugar "pecho") y CINTURONES (lugar "cintura"). python3 equipo_torso.py [cuerpo...] [pieza...]; ver equipo_comun.py"""
from equipo_comun import *
from equipo_comun import _capa
PI = np.pi; Y_ = np.array([0, 1., 0])


def alturas(c): return c.art["Cadera"][1], c.art["HombroDer"][1]
def cp(c, p, tieso=0.):
    """pesos del cuerpo sin los brazos; tieso = cuánto se mueve toda la pieza junta"""
    W = c.pesos(p["v"]); W[:, 3:8] = 0; W /= W.sum(1, keepdims=True); p["W"] = W * (1 - tieso) + W.mean(0) * tieso; return p


def tirantes(c, th, yf, yb, ancho, grueso, uv, fuera=.012, x=.60, n=22, aire=AIRE):
    """dos tiras del borde de adelante al de atrás, por arriba del hombro"""
    H = c.art["HombroDer"]; ps = []
    for l in (1, -1):
        a, b = c.punto(l * th, yf, fuera), c.punto(l * (PI - th), yb, fuera); m = np.array([l * H[0] * x, H[1] + .10 * c.e, (a[2] + b[2]) / 2])
        a2 = np.array([l * H[0] * x, H[1] - .02 * c.e, a[2] * .9]); b2 = np.array([l * H[0] * x, H[1] - .02 * c.e, b[2] * .9])
        C, N = tender(c, np.stack([a, a2, m, b2, b]), aire=aire); C, N = tramo(C, N, 0, np.linalg.norm(np.diff(C, axis=0), axis=1).sum(), n); ps.append(cp(c, M.cinta(C + N * .002, N, ancho, uv, grueso)))
    return ps


def aro(c, y, fuera, r, uv, n=49, caida=0., plano=None):
    """soga (o cinta, si plano=medio ancho) alrededor del tronco; fuera(th) = cuánto se separa"""
    t = np.linspace(-PI, PI, n); R = gaussian_filter1d(c.radio(t, y) + fuera(t), 1.4, mode="wrap"); R[-1] = R[0]; C = c.punto(t, y + caida * np.cos(t), 0, R); C[-1] = C[0]
    if plano is None: return cp(c, tubo(C, r, uv, 6, False))
    q = np.gradient(C, axis=0); q[0] = q[-1] = (C[1] - C[-2]); N = uni(np.cross(q, Y_)); s = np.sign((N * np.stack([np.sin(t), 0 * t, -np.cos(t)], -1)).sum(1, keepdims=True)); return cp(c, barrido_cinto(C, N * s, plano, r, uv))


def en_panel(base, normal, s, t):
    S, Tt = np.meshgrid([s - .04, s, s + .04], [t - .04, t, t + .04], indexing="ij"); return base(S, Tt)[1, 1], normal(S, Tt)[1, 1]


# ---------------------------------------------------------------- DIARIOS
DIARIOS = dict(tapa=(0, 0, .5, .62), dorso=(.5, 0, 1, .62), chica=(0, .63, .40, .95), chica2=(.41, .63, .80, .95), hilo=(.82, .63, .88, 1), cinta=(.90, .63, 1, 1))


def diarios(c):
    e = c.e; a, h = alturas(c); y0, y1 = a + .12 * e, h - .055 * e; f = []; g = .020
    for th, uv, uv2, s in ((0, "tapa", "chica", 1), (PI, "dorso", "chica2", 5)):
        p, *_ = panel(c, y0 + .02 * e, y1, th, .86, g, uv, 17, 15, .006, .8, .05, s, 14, lambda t: 1 - .16 * suave(.35, 1, t)); f.append(cp(c, p, .2))
        for l, dy, w in ((1, 0., .40), (-1, .035, .44)):  # fajos sueltos abajo, torcidos
            p, *_ = panel(c, y0 - .035 * e + dy * e, y0 + (.125 + dy) * e, th + l * .44, w, .014, uv2, 11, 9, .006 + g * .9, .85, .1, s + 2 + l, 12); f.append(cp(c, p, .3))
    for l in (1, -1):  # costados
        p, *_ = panel(c, y0 + .01 * e, h - .175 * e, l * PI / 2, .50, .013, "chica2", 9, 9, .004, .8, .05, 9 + l, 12); f.append(cp(c, p))
    fu = lambda t: .026 + .010 * np.abs(np.cos(t)) ** .5
    for dy, k in ((.075, .010), (.205, -.012)): f.append(aro(c, y0 + dy * e, fu, .0042, "hilo", 57, k)); f.append(aro(c, y0 + (dy + .012) * e, fu, .0038, "hilo", 57, -k * .6))
    f += tirantes(c, .42, y1 - .015 * e, y1 - .015 * e, .034 * e ** .5, .010, "cinta", .016)
    o = c.punto(.12, y0 + .083 * e, .050); f += [cp(c, bola(o, np.array([.013, .010, .010]), "hilo", None, 8, 6), 1.)]
    for l in (1, -1): t = np.linspace(0, 1, 9)[:, None]; f.append(cp(c, tubo(o + np.array([l * -.050, 0, -.004]) * np.sin(t * PI) + np.array([l * -.012, -.055, .0]) * t ** 2, .0034, "hilo", 5), .8))
    return K.juntar(*f)


def hoja(d, w, h, sem, titulo=None, foto=True, col=3):
    g = np.random.default_rng(sem); k = "#2b2822"; y = h * .03
    if titulo: texto(d, (w * .5, h * .085), titulo, h * .085, "#8f2016"); d.line([w * .04, h * .145, w * .96, h * .145], fill=k, width=8); texto(d, (w * .5, h * .172), "ОРГАН ОЧЕРЕДИ · ЦЕНА 2 КОП. · №" + str(100 + sem), h * .024, k); d.line([w * .04, h * .195, w * .96, h * .195], fill=k, width=4); y = h * .215
    else: texto(d, (w * .5, h * .06), ["ХЛЕБ БУДЕТ ЗАВТРА", "ПЛАН ПОЧТИ ВЫПОЛНЕН", "ВСЁ ХОРОШО"][sem % 3], h * .07, k); y = h * .12
    cw = w * .92 / col
    for i in range(col):
        x = w * .04 + i * cw; yy = y
        if foto and i < 2:
            if i == 0: d.rectangle([x, yy, x + cw * 1.92, yy + h * .24], fill="#8b867a"); d.polygon([(x, yy + h * .24), (x + cw * .5, yy + h * .09), (x + cw * .9, yy + h * .17), (x + cw * 1.3, yy + h * .06), (x + cw * 1.92, yy + h * .24)], fill="#4a463e"); [d.rectangle([x + cw * q, yy + h * .03, x + cw * (q + .16), yy + h * .20], fill="#38352f") for q in (.55, .85)]
            yy += h * .26
        while yy < h * .95:
            if g.random() < .07: d.rectangle([x + 6, yy, x + cw * g.uniform(.6, .9), yy + h * .022], fill=k); yy += h * .036; continue
            d.line([x + 6, yy, x + cw * (.93 if g.random() < .8 else g.uniform(.3, .8)), yy], fill="#5b564b", width=5); yy += h * .0155


def diarios_t():
    l = Lienzo(61); [l.lona(n, "#cfc3a0", .15) for n in ("tapa", "dorso", "chica", "chica2")]
    l.dibujar("tapa", lambda d, w, h, im: hoja(d, w, h, 17, "ВЧЕРАШНИЕ НОВОСТИ"), .22).dibujar("dorso", lambda d, w, h, im: hoja(d, w, h, 19, None), .22).dibujar("chica", lambda d, w, h, im: hoja(d, w, h, 18, None, False, 2), .22).dibujar("chica2", lambda d, w, h, im: hoja(d, w, h, 20, None, False, 2), .22)
    for n, k in (("tapa", 16), ("dorso", 14), ("chica", 7), ("chica2", 7)):
        i, xx, yy, w, h = l.r(n); d = np.minimum.reduce([xx, w - 1 - xx, yy, h - 1 - yy]); q = d < 7; l.C[i] = np.where(q[..., None], rgb("#b9a983") * (.72 + .5 * (np.sin(d * 2.6) > 0) + .2 * (l.mu[i] - .5))[..., None], l.C[i]); l.alt[i] += np.where(q, 2 * np.sin(d * 2.6), 0)
        l.C[i] *= (1 - .10 * raya(yy - h * .5, 3))[..., None]; l.alt[i] -= 3 * raya(yy - h * .5, 2); l.pliegues(n, k, 5, 3.2).mugre(n, .45, .55, "#6b4f2c")
        q = suave(.62, .70, l.mu[i] * .6 + l.m2[i] * .5); l.C[i] *= (1 - .22 * q)[..., None]
    l.lona("hilo", "#9c7b48", 2.); i, xx, yy, w, h = l.r("hilo"); s = np.sin((yy + xx * 1.6) * .9); l.C[i] *= (.82 + .25 * s)[..., None]; l.alt[i] += 3 * s; l.lona("cinta", "#c4b792", .2).ribete("cinta", None, 2, "0011", .5, 0.).pliegues("cinta", 9, 2, 3.); l.dibujar("cinta", lambda d, w, h, im: [d.line([w * .12, y, w * .88, y], fill="#5b564b", width=5) for y in np.arange(h * .02, h, h * .017)], .3); l.guardar("pecho_diarios")


# ---------------------------------------------------------------- ALFOMBRA DE PARED
ALFOMBRA = dict(frente=(0, 0, .5, .66), espalda=(.5, 0, 1, .66), hombro=(0, .67, .62, .86), fleco=(.64, .67, .80, 1), soga=(.82, .67, .90, 1), costado=(0, .87, .62, 1))


def alfombra(c):
    e = c.e; a, h = alturas(c); y0, y1 = a + .075 * e, h - .035 * e; f = []
    for th, uv, s in ((0, "frente", 2), (PI, "espalda", 6)):
        cor = lambda t: 1 - .22 * suave(.25, 1, t) + .03 * suave(-.4, -1, t); p, B, N = panel(c, y0, y1, th, 1.02, .013, uv, 21, 17, .007, .72, 0, s, 18, cor); f.append(cp(c, p))
        t = th + np.linspace(-.97, .97, 27); C = c.punto(t, np.full(27, y0 + .004 * e), .006); O = uni(np.stack([np.sin(t), 0 * t, -np.cos(t)], -1)); g = np.random.default_rng(s)
        for q, o in zip(C, O): q = q + o * .006; L = .040 * e * g.uniform(.8, 1.15); d = np.array([g.uniform(-.006, .006), -L, 0]) + o * g.uniform(.001, .006); f.append(cp(c, tubo(np.stack([q, q + d * .22, q + d * .3, q + d]), np.array([.0036, .0052, .0030, .0068]) * e ** .5, "fleco", 5), 1.))
    f += tirantes(c, .46, y1 - .03 * e, y1 - .03 * e, .050 * e ** .5, .012, "hombro", .008, .58)
    fu = lambda t: .012 + .012 * suave(.3, .7, np.abs(np.cos(t)))
    for dy in (.10, .215):
        for l in (1, -1):  # atadas a los costados con soga
            t = np.linspace(-.62, .62, 13); C = c.punto(l * PI / 2 + t, y0 + dy * e, .012 + .016 * np.abs(t / .62) ** 2); f.append(cp(c, tubo(C, .0048, "soga", 6)))
            o = c.punto(l * PI / 2, y0 + dy * e, .018); f.append(cp(c, bola(o, np.array([.010, .009, .012]), "soga", None, 7, 5), 1.))
            f.append(cp(c, tubo(o + np.array([[0, 0, 0], [l * .010, -.02, .004], [l * .008, -.055, .010]]), .0038, "soga", 5), 1.))
    return K.juntar(*f)


def tapiz(l, n, sem):
    """alfombra de pared: campo rojo, medallón, esquinas y guardas"""
    i, xx, yy, w, h = l.r(n); u, v = np.abs(xx / w - .5) * 2, np.abs(yy / h - .5) * 2; d = np.minimum((1 - u) * w / 2, (1 - v) * h / 2) / w; C = np.zeros((h, w, 3)); R, B, O, N_, V = [rgb(k) for k in ("#8e1f1b", "#ded0a4", "#c08a2e", "#1f2438", "#4c6446")]
    C[:] = R; m = np.hypot(u * w / h * 1.55, v * 1.12); a = np.arctan2(v * h, u * w); r = m * (1 + .10 * np.cos(a * 8)) * (1 + .05 * np.cos(a * 16))
    # hojitas del campo
    q = (np.sin(u * 26) * np.sin(v * 34) > .72); C[q] = O; q = (np.sin(u * 26 + 1.6) * np.sin(v * 34 + 1.6) > .82); C[q] = V
    for lim, k in ((.66, N_), (.62, B), (.585, N_), (.42, O), (.385, R), (.25, B), (.215, V), (.10, O), (.05, R)): C[r < lim] = k
    q = (r < .57) & (r > .44) & (np.cos(a * 16) > .35); C[q] = B; q = (r < .37) & (r > .27) & (np.cos(a * 8) > .5); C[q] = O
    m2 = np.hypot((1 - u) * w / h * 1.4, (1 - v)) * (1 + .08 * np.cos(np.arctan2((1 - v) * h, (1 - u) * w + 1e-3) * 12))
    for lim, k in ((.56, N_), (.53, B), (.50, V), (.36, O), (.33, V)): C[(m2 < lim) & (r > .68)] = k
    for lim, k in ((.115, B), (.107, N_), (.040, O), (.033, R), (.012, B)): C[d < lim] = k
    s = np.where((1 - u) * w < (1 - v) * h, yy, xx); q = (d < .098) & (d > .050); z = np.abs(((s / w * 15) % 1) - .5) * 2; k = np.abs((d - .074) / .024); C[q & (z + k < .85)] = R; C[q & (z + k < .45)] = B; q = (d < .032) & (d > .014) & ((s % 9) < 4); C[q] = B
    gris = np.round(l.m3[i] * 4) / 4; l.C[i] = C * (.80 + .22 * l.fino[i] + .24 * gris + .35 * (l.mu[i] - .5))[..., None] * .92 + .02; nudo = np.sin(xx * 2.1) * np.sin(yy * 2.1); l.alt[i] = .9 * nudo + 1.4 * l.fino[i] + 2 * l.m2[i]; l.rug[i] = .97
    q = suave(.66, .74, l.mu[i] * .65 + l.m3[i] * .4)[..., None]; l.C[i] = l.C[i] * (1 - .55 * q) + rgb("#8d7a58") * .55 * q  # pelada


def alfombra_t():
    l = Lienzo(66); tapiz(l, "frente", 1); tapiz(l, "espalda", 2)
    for n in ("frente", "espalda"): l.mugre(n, .3, .7)
    for n in ("hombro", "costado"):
        l.lona(n, "#8e1f1b", .4); i, xx, yy, w, h = l.r(n); v = np.abs(yy / h - .5) * 2; u = np.abs(((xx / w * 13) % 1) - .5) * 2; C = l.C[i]; f = (.8 + .22 * l.fino[i] + .3 * l.mu[i])[..., None]
        C[v > .60] = (rgb("#1f2438") * f)[v > .60]; q = (v > .60) & (v < .66); C[q] = (rgb("#ded0a4") * f)[q]; q = (v > .82) & (v < .88); C[q] = (rgb("#c08a2e") * f)[q]
        for lim, k in ((.95, "#ded0a4"), (.75, "#1f2438"), (.45, "#c08a2e")): q = (v < .55) & (v / .55 + u < lim); C[q] = (rgb(k) * f)[q]
        l.alt[i] += np.sin(xx * 2.1) * np.sin(yy * 2.1); l.rug[i] = .97
    for n, k in (("fleco", "#d3c493"), ("soga", "#8f7142")): l.lona(n, k, 1.4); i, xx, yy, w, h = l.r(n); s = np.sin(xx * 1.4) if n == "fleco" else np.sin((yy + xx * 1.6) * .8); l.C[i] *= (.84 + .2 * s)[..., None]; l.alt[i] += 2.6 * s
    l.guardar("pecho_alfombra")


# ---------------------------------------------------------------- CARTEL DE TRÁNSITO
CARTEL = dict(stop=(0, 0, .55, .55), otro=(0, .56, .55, .96), correa=(.57, 0, .67, .75), metal=(.69, 0, .84, .3), dorso=(.69, .32, 1, .7), costado=(.86, 0, 1, .3))


def cartel(c):
    e = c.e; a, h = alturas(c); y0, y1 = a + .125 * e, h - .045 * e; f = []; oc = lambda t: 1 - .60 * np.clip((np.abs(t) - .40) / .60, 0, 1)
    p, B, N = panel(c, y0, y1, 0, .98, .010, "stop", 21, 21, .016, .97, 0, 3, 60, oc); f.append(cp(c, p, .75)); fr = []
    for s, t in ((-.40, .70), (.40, .70), (-.40, -.70), (.40, -.70)):
        o, n = en_panel(B, N, s, t); f.append(cp(c, torno(o + n * .008, n, Y_, np.array([[.011, -.004], [.011, .004], [.0075, .0055], [.0075, .011], [.001, .012]]), "metal", 6), 1.)); fr.append(o)
    p, B, N = panel(c, y0 + .045 * e, y1 - .01 * e, PI, .92, .009, "otro", 19, 13, .015, .97, 0, 5, 60); f.append(cp(c, p, .75))
    for s, t in ((-.84, .72), (.84, .72), (-.84, -.72), (.84, -.72)): o, n = en_panel(B, N, s, t); f.append(cp(c, torno(o + n * .008, n, Y_, np.array([[.010, -.004], [.010, .004], [.007, .0055], [.007, .010], [.001, .011]]), "metal", 6), 1.))
    f += tirantes(c, .36, y1 - .040 * e, y1 - .035 * e, .017 * e ** .5, .005, "correa", .012, .60)
    fu = lambda t: .006 + .006 * np.abs(np.cos(t))
    for dy in (.075, .195): f.append(aro(c, y0 + dy * e, fu, .0045, "correa", 45, 0., .0135))
    for l in (1, -1):
        for dy in (.075, .195): t = l * PI / 2; o = c.punto(t, y0 + dy * e, .012); f.append(cp(c, M.bloque(o, (np.array([0, 0, 1.]), Y_, np.array([l * 1., 0, 0])), np.array([.013, .018, .004]), uv="metal"), 1.))
    return K.juntar(*f)


def cartel_t():
    l = Lienzo(71); l.metal("stop", "#8b8a86", .30, .4, .8, "#a3231a", .30).metal("otro", "#8b8a86", .16, .4, .8, "#d8ccab", .30).metal("metal", "#85837a", .35, .4, .85).metal("dorso", "#8b8a86", .3).cuero("correa", "#4a2e1c").ribete("correa", None, 2, "0011", .5, .25)
    def st(d, w, h, im): d.rectangle([w * .035, h * .035, w * .965, h * .965], outline="#e9e0c8", width=int(w * .028)); texto(d, (w * .5, h * .5), "СТОП", h * .36, "#e9e0c8")
    l.dibujar("stop", st, .22, .5, 0., 1.)
    def ot(d, w, h, im): d.rectangle([w * .03, h * .04, w * .97, h * .96], outline="#26241f", width=int(h * .035)); texto(d, (w * .5, h * .27), "СВЕТЛОЕ БУДУЩЕЕ", h * .165, "#26241f"); texto(d, (w * .5, h * .53), "ОБЪЕЗД", h * .20, "#a8261c"); d.polygon([(w * .16, h * .80), (w * .27, h * .70), (w * .27, h * .765), (w * .84, h * .765), (w * .84, h * .835), (w * .27, h * .835), (w * .27, h * .90)], fill="#26241f")
    l.dibujar("otro", ot, .25, .5, 0., 1.); g = np.random.default_rng(4)
    for n in ("stop", "otro"):
        i, xx, yy, w, h = l.r(n); C = l.C[i]
        for _ in range(9):  # abolladuras y dos o tres perdigonadas
            x, y, r = g.uniform(.1, .9) * w, g.uniform(.1, .9) * h, g.uniform(12, 30); q = np.exp(-(np.hypot(xx - x, yy - y) / r) ** 2); l.alt[i] -= 7 * q; C *= (1 - .12 * q)[..., None]
        for _ in range(7): x, y = g.uniform(.12, .88) * w, g.uniform(.12, .88) * h; d = np.hypot(xx - x, yy - y); q = (d < 3.2)[..., None]; C[:] = np.where(q, .05, C); q = raya(d - 5, 1.8)[..., None]; C[:] = C * (1 - q) + rgb("#7a4426") * q; l.alt[i] -= 6 * (d < 3.2)
        l.mugre(n, .4, .7, "#5a3a22")
    i, xx, yy, w, h = l.r("correa"); q = (np.abs(xx - w / 2) < 2.4) & ((yy % 26) < 5); l.C[i][q] *= .3; l.guardar("pecho_cartel", 1.8)


# ---------------------------------------------------------------- CHALECO DE LA MILICIA
MILICIANO = dict(base=(0, 0, .30, .40), placa=(.31, 0, .56, .22), placa2=(.31, .23, .56, .40), letrero=(0, .42, .62, .56), letrero2=(0, .57, .62, .80), hombro=(.58, 0, .72, .40), cinta=(.74, 0, .82, .60), metal=(.84, 0, 1, .16), bolsillo=(.64, .62, .90, .86), costado=(0, .81, .40, 1))


def miliciano(c):
    e = c.e; a, h = alturas(c); y0, y1 = a + .105 * e, h - .035 * e; f = []; g = .012; yy = lambda k: mezcla(y0, y1, k)
    cor = lambda t: 1 - .20 * suave(.35, 1, t)
    for th, let, s in ((0, "letrero", 2), (PI, "letrero2", 6)):
        p, *_ = panel(c, y0, y1, th, 1.0, g, "base", 19, 15, .006, .85, 0, s, 18, cor); f.append(cp(c, p, .25))
        filas = [(.03, .30), (.335, .605)] if th == 0 else [(.03, .33), (.365, .62)]
        for j, (k0, k1) in enumerate(filas):
            for m in (-1, 0, 1): p, *_ = panel(c, yy(k0), yy(k1), th + m * .60, .275, .013, "placa" if j == 0 else "placa2", 9, 8, .006 + g * .85, .9, 0, s + m + j * 3, 9); f.append(cp(c, p, .45))
        k0, k1 = (.655, .795) if th == 0 else (.665, .90); p, *_ = panel(c, yy(k0), yy(k1), th, .80, .006, let, 17, 7, .006 + g * .9, .9, 0, s, 24); f.append(cp(c, p, .35))
    p, *_ = panel(c, yy(.815), yy(.965), -.40, .24, .015, "bolsillo", 9, 8, .006 + g * .85, .9, .1, 3, 8); f.append(cp(c, p, .6))
    f += tirantes(c, .44, y1 - .02 * e, y1 - .02 * e, .040 * e ** .5, .015, "hombro", .010, .58)
    for l in (1, -1):
        p, *_ = panel(c, y0 + .015 * e, y0 + .215 * e, l * PI / 2, .60, .009, "costado", 9, 9, .003, .85, 0, 7, 14); f.append(cp(c, p))
        for dy in (.055, .165):
            t = np.linspace(-.80, .80, 17); R = c.radio(l * PI / 2 + t, y0 + dy * e) + .015 + .012 * suave(.35, .75, np.abs(t)); C = c.punto(l * PI / 2 + t, y0 + dy * e, 0, R); N = uni(np.stack([np.sin(l * PI / 2 + t), 0 * t, -np.cos(l * PI / 2 + t)], -1)); f.append(cp(c, M.cinta(C, N, .0145, "cinta", .003)))
            i = 5 if l > 0 else 11; tg = uni(C[i + 1] - C[i - 1]); n = uni(N[i] - tg * (N[i] @ tg)); f.append(cp(c, M.bloque(C[i] + n * .004, (tg, np.cross(n, tg), n), np.array([.012, .019, .0035]), uv="metal"), 1.))
    return K.juntar(*f)


def miliciano_t():
    l = Lienzo(76); az = "#38414b"
    for n, k in (("base", "#2f373f"), ("placa", az), ("placa2", "#3c4650"), ("hombro", "#343c45"), ("bolsillo", "#414b55"), ("costado", "#2c3339")): l.lona(n, k, 1.5).ribete(n, "#262c32" if n != "base" else "#4a545d", 6, "1111", .55, .2)
    for n in ("placa", "placa2"): i, xx, yy, w, h = l.r(n); q = raya(np.abs(xx - w * .5) - np.abs(yy - h * .5) * w / h, 1.2); l.C[i] *= (1 - .3 * q)[..., None]; l.alt[i] -= 2.5 * q; l.pliegues(n, 5, 3).mugre(n, .3, .7, "#5d5140")
    l.lona("letrero", "#e6d9b8", .8).ribete("letrero", None, 3, "1111", .7, 0).dibujar("letrero", lambda d, w, h, im: texto(d, (w * .5, h * .5), "МИЛИЦИЯ", h * .70, "#8f1d15"), .4).mugre("letrero", .35, .6, "#5d5140")
    l.lona("letrero2", "#e6d9b8", .8).ribete("letrero2", None, 3, "1111", .7, 0).dibujar("letrero2", lambda d, w, h, im: (texto(d, (w * .5, h * .37), "МИЛИЦИЯ", h * .56, "#8f1d15"), texto(d, (w * .5, h * .81), "СТРЕЛЯТЬ ТОЛЬКО С РАЗРЕШЕНИЯ", h * .155, "#2b2822")), .35).mugre("letrero2", .35, .6, "#5d5140")
    l.dibujar("bolsillo", lambda d, w, h, im: (d.line([w * .05, h * .36, w * .95, h * .36], fill="#20262b", width=14), d.polygon(estrella(w * .5, h * .68, h * .20), fill="#c98f2b")), .3); l.lona("cinta", "#23282d", 1.5).ribete("cinta", None, 2, "0011", .4, .1).metal("metal", "#7d7f80", .25, .38, .85); l.guardar("pecho_miliciano")


# ---------------------------------------------------------------- CINTURONES
def cinto_y(c): return c.art["Cadera"][1] + .035 * c.e


CONSCRIPTO = dict(cinto=(0, 0, .12, 1), hebilla=(.14, 0, .44, .24), metal=(.14, .26, .30, .40), bolsa=(.46, 0, .74, .30), solapa=(.76, 0, 1, .18), funda=(.14, .42, .44, .84), correa=(.46, .32, .54, .7), cuero=(.56, .32, .9, .6))


def armar_cinto(c, medio, grueso, uv, fuera=.005, n=64):
    p, en = lazo(c, cinto_y(c), fuera, medio, grueso, uv, n, .018 * c.e); return cp(c, p), en


def bolsita(c, en, t, m, alto, uv, baja=0., fuera=.007, solapa=None, k=.5, **o):
    p, q, n, u, l = colgado(en, t, m, alto, uv, baja, fuera=fuera, **o); ps = [p]
    if solapa: p2, *_ = colgado(en, t, (m[0] * 1.06, m[1] * k), .009, solapa, baja + m[1] * (1.02 - k), fuera=fuera + alto * .80, dura=10); ps.append(p2)
    r = K.juntar(*ps); return rigido(c, r, q), q, n, u, l


def conscripto(c):
    p, en = armar_cinto(c, .021, .006, "cinto"); f = [p]; e = c.e
    (o,), (n,), _ = en(np.array([0.])); u = Y_; l = uni(np.cross(u, n)); G = np.stack([l, u, n], 1)
    f.append(cp(c, caja(o + n * .011, np.array([.035, .027, .005]), "hebilla", G, .4), 1.))
    for t, s in ((.72, 1), (-.72, 2), (-1.12, 3)): r, q, *_ = bolsita(c, en, t, (.036, .040), .034, "bolsa", -.012, .007, "solapa", .55, sem=s); f.append(r)
    r, q, n, u, l = bolsita(c, en, 2.25, (.044, .062), .046, "funda", -.050, .007, None, dura=4, nu=11, nv=10); f.append(r); w = cp(c, torno(q + u * .060 + n * .024, u, n, np.array([[.015, -.012], [.015, .004], [.018, .005], [.018, .024], [.001, .026]]), "metal", 12), 1.); f.append(w)
    for s in (-1, 1): h = np.linspace(-.060, .066, 9); C = q + u * h[:, None] + l * (s * .018) + n * (.049 * np.sqrt(np.clip(1 - (h / .075) ** 4, .02, 1)))[:, None]; f.append(rigido(c, M.cinta(C, np.tile(n, (9, 1)), .007, "correa", .003), q))
    return K.juntar(*f)


def conscripto_t():
    l = Lienzo(81); l.cuero("cinto", "#5a3820", .5).ribete("cinto", None, 2, "0011", .5, .2).cuero("bolsa", "#4d301c", .55).ribete("bolsa", None, 3, "1111", .7, .25).cuero("solapa", "#58371f", .5).ribete("solapa", None, 3, "1111", .7, .25).cuero("correa", "#4a2e1c").cuero("cuero", "#4d301c"); i, xx, yy, w, h = l.r("cinto"); q = ((yy % 40) < 5) & (np.abs(np.abs(xx - w / 2) - 7) < 2.6); l.C[i][q] *= .3; l.alt[i][q] -= 3
    l.metal("hebilla", "#c39a3e", .12, .32, .9).metal("metal", "#87857c", .3, .4, .85).lona("funda", "#5d6240", 1.6).ribete("funda", "#4b5034", 5).pliegues("funda", 6, 2).mugre("funda", .4, .6)
    i, xx, yy, w, h = l.r("hebilla"); d = np.minimum.reduce([xx, w - 1 - xx, yy, h - 1 - yy]); l.alt[i] += 4 * (d < 9); l.C[i] *= (1 - .4 * raya(d - 10, 2))[..., None]
    l.dibujar("hebilla", lambda d, w, h, im: (d.polygon(estrella(w * .5, h * .5, h * .34), fill="#7d5a1c"), d.polygon(estrella(w * .5, h * .5, h * .27), fill="#dcb556")), 0., .3, .9, 5.); l.dibujar("solapa", lambda d, w, h, im: d.ellipse([w * .45, h * .66, w * .55, h * .82], fill="#c39a3e"), 0., .35, .9, 5.)
    l.dibujar("funda", lambda d, w, h, im: texto(d, (w * .5, h * .55), "НЕ ВОДА", h * .10, "#cfc4a0"), .4); l.guardar("cintura_conscripto")


HERRAMIENTAS = dict(cinto=(0, 0, .12, 1), hebilla=(.14, 0, .30, .14), hierro=(.32, 0, .62, .16), madera=(.64, 0, .74, .40), rojo=(.76, 0, .86, .40), bolsa=(.14, .42, .50, .86), bolsita=(.52, .42, .80, .74), azul=(.88, 0, .98, .40), rollo=(.52, .76, .80, 1), metal=(.14, .18, .30, .34))


def herramientas(c):
    p, en = armar_cinto(c, .025, .007, "cinto"); f = [p]
    (o,), (n,), _ = en(np.array([0.])); u = Y_; l = uni(np.cross(u, n)); G = np.stack([l, u, n], 1); f.append(cp(c, caja(o + n * .010, np.array([.026, .030, .0045]), "hebilla", G, .4), 1.))
    def pz(ps, q): f.append(rigido(c, K.juntar(*ps), q))
    # bolsa grande derecha con martillo y destornilladores
    for t, s in ((.86, 1), (-.86, 2)):
        r, q, n, u, l = bolsita(c, en, t, (.058, .066), .040, "bolsa", -.050, .008, None, sem=s, dura=6, nu=11, nv=10); f.append(r)
        r, *_ = bolsita(c, en, t, (.043, .036), .022, "bolsita", -.078, .042, None, sem=s + 3, dura=6); f.append(r)
        if s == 1:
            a = q + l * .024 + n * .024; pz([tubo(np.stack([a - u * .01, a + u * .135]), .0095, "madera", 8), caja(a + u * .142, np.array([.044, .013, .013]), "hierro", np.stack([l, u, n], 1), .3), torno(a + u * .142 + l * .040, l, n, np.array([[.015, 0], [.017, .004], [.017, .018], [.001, .019]]), "hierro", 10)], q)
            for dl, k in ((-.018, "rojo"), (-.040, "azul")): a = q + l * dl + n * .022; pz([torno(a + u * .058, u, n, np.array([[.004, -.01], [.010, .004], [.0085, .014], [.011, .026], [.011, .046], [.006, .054], [.001, .055]]), k, 9)], q)
        else:
            a = q - l * .022 + n * .022; pz([caja(a + u * .075, np.array([.0105, .062, .0045]), "hierro", np.stack([l, u, n], 1), .3), caja(a + u * .140 - l * .010, np.array([.022, .010, .007]), "hierro", np.stack([l, u, n], 1) @ giro(0, 0, .45), .3), caja(a + u * .162 + l * .012, np.array([.009, .018, .007]), "hierro", np.stack([l, u, n], 1) @ giro(0, 0, .45), .3)], q)
            a = q + l * .026 + n * .022
            pz([tubo(np.stack([a + l * s2 * .004 + u * .05, a + l * s2 * .016 + u * .085, a + l * s2 * .010 + u * .125]), np.array([.0065, .0075, .0065]), "rojo", 7) for s2 in (1, -1)], q)
    # rollo de cinta aislante colgado
    r, q, n, u, l = bolsita(c, en, 2.15, (.018, .030), .010, "bolsita", -.022, .007, None); f.append(r); o = q - u * .050 + n * .020; pz([torno(o, n, u, np.array([[.026, -.013], [.044, -.013], [.044, .013], [.026, .013], [.026, -.013]]), "rollo", 18)], q)
    r, q, n, u, l = bolsita(c, en, -2.2, (.040, .046), .030, "bolsita", -.030, .007, None, sem=8); f.append(r)
    return K.juntar(*f)


def herramientas_t():
    l = Lienzo(86); l.cuero("cinto", "#7a5230", .55).ribete("cinto", None, 2, "0011", .6, .25).cuero("bolsa", "#8a5f38", .65).ribete("bolsa", "#5a3a20", 6).mugre("bolsa", .5, .5).cuero("bolsita", "#7c532f", .6).ribete("bolsita", "#5a3a20", 5).mugre("bolsita", .4, .6); i, xx, yy, w, h = l.r("cinto"); q = ((yy % 44) < 5) & (np.abs(xx - w / 2) < 3); l.C[i][q] *= .3
    l.metal("hebilla", "#96948a", .3, .36, .85).metal("hierro", "#6c6c6a", .4, .38, .88).metal("metal", "#96948a", .3).cuero("madera", "#a5774a", .65).cuero("rojo", "#a8261c", .35).cuero("azul", "#c98f2b", .35); i, xx, yy, w, h = l.r("madera"); l.C[i] *= (.8 + .3 * np.sin(yy * 1.2 + 12 * l.mu[i]) ** 2)[..., None]
    l.cuero("rollo", "#26384a", .4); i, xx, yy, w, h = l.r("rollo"); l.alt[i] += 1.4 * np.sin(yy * 2.2); l.dibujar("bolsa", lambda d, w, h, im: (d.line([w * .08, h * .13, w * .92, h * .13], fill="#4a2e1c", width=10), [d.ellipse([w * x - 14, h * y - 14, w * x + 14, h * y + 14], fill="#b99a55") for x in (.12, .88) for y in (.08, .92)]), 0., .4, .3, 2.); l.guardar("cintura_herramientas")


CANANA = dict(cinto=(0, 0, .16, 1), hebilla=(.18, 0, .38, .16), lazos=(.40, 0, .66, .12), vaina=(.68, 0, .82, .5), cobre=(.84, 0, .94, .5), bolsa=(.18, .20, .50, .54), solapa=(.18, .56, .50, .74))


def canana(c):
    p, en = armar_cinto(c, .028, .006, "cinto"); f = [p]; (o,), (n,), _ = en(np.array([0.])); u = Y_; l = uni(np.cross(u, n)); G = np.stack([l, u, n], 1); f.append(cp(c, caja(o + n * .009, np.array([.024, .032, .0045]), "hebilla", G, .4), 1.))
    s = np.linspace(-PI, PI, 721); C, *_ = en(s); q = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]; paso = .0245
    for lado in (1, -1):
        for k in range(11):
            t = float(np.interp(q[360] + lado * (.050 + k * paso), q, s)); (o,), (n,), _ = en(np.array([t])); g = np.random.default_rng(k + 20 * lado + 40); falta = (k * 7 + lado) % 11 == 3; o = o + n * .0165
            ps = [torno(o, u, n, np.array([[.0112, -.0135], [.0122, -.013], [.0122, .013], [.0112, .0135]]), "lazos", 8)]
            if not falta: y = g.uniform(-.004, .005); ps += [torno(o + u * (y - .034), u, n, np.array([[.001, 0], [.0108, .0], [.0108, .003], [.0095, .0035], [.0095, .018]]), "cobre", 8), torno(o + u * (y - .016), u, n, np.array([[.0095, 0], [.0095, .046], [.007, .049], [.001, .0485]]), "vaina", 8)]
            f.append(rigido(c, K.juntar(*ps), o))
    for t, s2 in ((2.25, 1), (-2.25, 2)): r, *_ = bolsita(c, en, t, (.046, .044), .040, "bolsa", -.014, .007, "solapa", .55, sem=s2); f.append(r)
    return K.juntar(*f)


def canana_t():
    l = Lienzo(91); l.lona("cinto", "#6d6844", 1.8).ribete("cinto", "#555134", 5, "0011").mugre("cinto", .2, .5).lona("lazos", "#5a5638", 1.8).lona("bolsa", "#6d6844", 1.6).ribete("bolsa", "#555134", 5).pliegues("bolsa", 5).mugre("bolsa", .4, .6).lona("solapa", "#767049", 1.6).ribete("solapa", "#555134", 5).metal("hebilla", "#7b7a72", .35, .4, .85).metal("cobre", "#c39a3e", .15, .3, .9).cuero("vaina", "#a3231a", .42)
    i, xx, yy, w, h = l.r("vaina"); q = ((yy / h < .12) | ((yy / h > .5) & (yy / h < .56)))[..., None]; l.C[i] = np.where(q, rgb("#d9cda9") * .85, l.C[i]); l.dibujar("solapa", lambda d, w, h, im: d.ellipse([w * .46, h * .62, w * .54, h * .78], fill="#c39a3e"), 0., .35, .9, 5.); l.guardar("cintura_canana")


PIEZAS = {"pecho_diarios": (DIARIOS, diarios, diarios_t, {}), "pecho_alfombra": (ALFOMBRA, alfombra, alfombra_t, {}), "pecho_cartel": (CARTEL, cartel, cartel_t, {}), "pecho_miliciano": (MILICIANO, miliciano, miliciano_t, {}), "cintura_conscripto": (CONSCRIPTO, conscripto, conscripto_t, {}), "cintura_herramientas": (HERRAMIENTAS, herramientas, herramientas_t, {}), "cintura_canana": (CANANA, canana, canana_t, {})}
if __name__ == "__main__": correr(PIEZAS)
