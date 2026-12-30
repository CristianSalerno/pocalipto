"""TANQUE DE AIRE del equipo nuclear (espalda): dos botellones amarillos con su trébol, arnés negro y manguera.
python3 equipo_nuclear.py [textura] [cuerpos]"""
from equipo_comun import *
from equipo_mochilas import cerrar, manija, Z, PI
TANQUE = dict(placa=(0, 0, .40, .36), fondo=(.42, 0, .60, .16), logo=(.62, 0, .98, .36), tanque=(0, .38, 1, .66), hombro=(.42, .18, .60, .34), cinta=(0, .69, 1, .74), acolchado=(0, .75, 1, .82),
              goma=(0, .84, .5, .90), metal=(0, .91, .3, 1), dial=(.52, .84, .66, .98), rojo=(.70, .84, .84, .98))


def tanque(c):
    b = Saco(c, a=.80, d=.42, y0=.02, y1=.92, ex=8, arruga=0, perfil=([0, .03, .97, 1], [.92, 1, 1, .92], [.9, 1, 1, .9])); e = b.e
    f = b.cuerpo("placa", nt=33, h=[0, .012, .035, .35, .70, .965, .988, 1.]); D = b.seccion(.5)[1]; L = b.alto
    zt = lambda x, k, fuera=0.: np.array([x * b.a, b.y(k), b.atras(x * b.a, b.y(k)) + fuera])
    r = min(.056 * e, b.a * .50); z = float(b.espalda(b.y(.5)) + D + r * .62); valv = []
    for l in (1, -1):
        p = np.array([l * (r + .004 * e), b.y(.5), z]); h = L * .5
        # el cuerpo del botellón (con su dibujo) y las puntas redondas aparte, para que el trébol no se estire
        f.append(torno(p, [0, 1, 0], Z, np.array([[r * .985, -h * .80], [r, -h * .78], [r, h * .70], [r * .985, h * .72]]), "tanque", 26))
        f.append(torno(p, [0, 1, 0], Z, np.array([[.001, -h * .97], [r * .60, -h * .95], [r * .88, -h * .88], [r * .985, -h * .80]]), "hombro", 26))
        f.append(torno(p, [0, 1, 0], Z, np.array([[r * .985, h * .72], [r * .90, h * .82], [r * .66, h * .91], [r * .30, h * .965], [r * .28, h * 1.02]]), "hombro", 26))
        for k in (-.52, .46): f.append(torno(p + [0, h * k, 0], [0, 1, 0], Z, np.array([[r * 1.0, -.011 * e], [r * 1.05, -.010 * e], [r * 1.05, .010 * e], [r * 1.0, .011 * e]]), "goma", 26))
        v = p + [0, h * 1.02, 0]; f.append(torno(v, [0, 1, 0], Z, np.array([[.015, -.004], [.016, .0], [.016, .020], [.011, .024], [.001, .025]]) * e, "metal", 14)); valv.append(v + [0, .012 * e, 0])
        f.append(torno(v + np.array([l * .016, .012, 0]) * e, [l, 0, 0], [0, 1, 0], np.array([[.006, 0], [.006, .008], [.015, .009], [.016, .013], [.015, .018], [.001, .019]]) * e, "rojo", 12))
    # el puente entre las dos válvulas, el reloj de presión y la manguera que sube hacia la máscara
    f.append(tubo(np.linspace(valv[1], valv[0], 7), .0075 * e, "metal", 9)); m = (valv[0] + valv[1]) / 2
    f.append(torno(m, Z, [0, 1, 0], np.array([[.022, -.010], [.024, -.006], [.024, .012], [.021, .015], [.0205, .012]]) * e, "metal", 20)); a = np.linspace(0, 2 * PI, 21)[:-1]
    o = m + Z * .0125 * e + np.stack([np.cos(a), np.sin(a), 0 * a], -1) * .0208 * e; f.append(Te.tapa(o, M.al_rect(np.stack([.5 + .5 * np.cos(a), .5 - .5 * np.sin(a)], -1), "dial"), Z))
    for l in (1, -1):
        A = m + np.array([l * .010, .010, -.004]) * e; B = np.array([l * .078 * e, b.y1 + .055 * e, b.espalda(b.y1) + .030 * e]); t = np.linspace(0, 1, 17)[:, None]
        C = (1 - t) ** 3 * A + 3 * (1 - t) ** 2 * t * (A + np.array([0, .050, .012]) * e) + 3 * (1 - t) * t ** 2 * (B + np.array([-l * .01, .012, .045]) * e) + t ** 3 * B
        f.append(tubo(C, .0088 * e * (1 + .10 * np.cos(np.arange(17) * PI)), "goma", 9))
    # chapa redonda con el trébol, atravesada entre los dos botellones
    q = np.array([0, b.y(.50), z + r * 1.02]); R = r * 1.02; f.append(torno(q, Z, [0, 1, 0], np.array([[R, -r * .55], [R * 1.03, -r * .5], [R * 1.03, .002 * e], [R * .97, .006 * e]]), "metal", 28)); a = np.linspace(0, 2 * PI, 29)[:-1]
    o = q + Z * .0055 * e + np.stack([np.cos(a), np.sin(a), 0 * a], -1) * R * .985; f.append(Te.tapa(o, M.al_rect(np.stack([.5 + .5 * np.cos(a), .5 - .5 * np.sin(a)], -1), "logo"), Z))
    return cerrar(c, b, f, correas(c, b, pesos_saco(c, b), .031, .013))


def trebol(d, cx, cy, r, k):
    for a in (270, 30, 150): d.pieslice([cx - r, cy - r, cx + r, cy + r], a - 30, a + 30, fill=k)
    d.ellipse([cx - r * .30, cy - r * .30, cx + r * .30, cy + r * .30], fill="#ffe000"); d.ellipse([cx - r * .19, cy - r * .19, cx + r * .19, cy + r * .19], fill=k)


def tanque_t():
    l = Lienzo(77); A, N, B = "#ffe000", "#1d1d1f", "#eceae0"
    l.metal("placa", B, 0, .5, 0.).metal("fondo", N, 0, .6, 0.).metal("tanque", A, .02, .32, .05, A, .02).metal("hombro", A, .02, .32, .05, A, .02).metal("logo", A, 0, .34, 0.)
    l.lona("cinta", "#2a2b2d", 1.4).lona("acolchado", "#2f3033", 1.2).ribete("acolchado", A, 5, "0011").cuero("goma", "#26262a", .6); i, xx, yy, w, h = l.r("goma"); l.alt[i] += 3 * np.sin(yy * 1.1)
    l.metal("metal", "#a9aaa6", .06, .30, .9).metal("rojo", "#c4261a", 0, .35, 0.).lona("dial", "#f4efdc", .1); i, *_ = l.r("dial"); l.rug[i] = .2
    def dial(d, w, h, im):
        [d.line([w * (.5 + .34 * np.cos(a)), h * (.58 - .34 * np.sin(a)), w * (.5 + .43 * np.cos(a)), h * (.58 - .43 * np.sin(a))], fill=N, width=3) for a in np.linspace(.2, PI - .2, 7)]
        d.line([w * .5, h * .58, w * .78, h * .36], fill="#c4261a", width=5); d.ellipse([w * .43, h * .51, w * .57, h * .65], fill=N); texto(d, (w * .5, h * .80), "O2?", h * .20, N)
    l.dibujar("dial", dial, .02)
    l.dibujar("logo", lambda d, w, h, im: (d.ellipse([w * .02, h * .02, w * .98, h * .98], outline=N, width=int(w * .045)), trebol(d, w / 2, h / 2, w * .37, N)), .05, .35, 0.)
    def cuerpo(d, w, h, im):
        paso = w / 24
        for y in (.03, .87):
            for k in range(-1, 25): d.polygon([(k * paso, h * (y + .10)), ((k + .5) * paso, h * (y + .10)), ((k + 1) * paso, h * y), ((k + .5) * paso, h * y)], fill=N)
        for x in (.0, .25, .5, .75, 1.): trebol(d, w * x, h * .50, h * .17, N)
    l.dibujar("tanque", cuerpo, .06, .32, 0.); l.mugre("tanque", .10, .8, "#5a4a22").mugre("placa", .15, .8, "#5a4a32"); l.guardar("espalda_nuclear", 1.4)


PIEZAS = {"espalda_nuclear": (TANQUE, tanque, tanque_t, {})}
if __name__ == "__main__": correr(PIEZAS)
