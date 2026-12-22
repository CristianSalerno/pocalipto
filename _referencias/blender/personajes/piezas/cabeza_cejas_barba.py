"""Cejas (finas, gruesas, unicejo) y barbas (bigote, barba, chiva): una base pegada a la piel + mechoncitos.
   python3 cabeza_cejas_barba.py [finas gruesas unicejo bigote barba chiva]"""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cabeza_comun as K
from cabeza_comun import P, suave, mezcla, uni
D = K.dist(); DATOS = {"textura": "mechones", "corte": .5}


def en_la_piel(x, y):
    """punto de la cara visto de frente"""
    p = np.stack([x, y, np.full(len(x), -.26)], -1)
    for _ in range(40): p[:, 2] += np.maximum(D(p), 0) * .7
    return p


def cerrar(nombre, cap, tiras, radio):
    ps = [K.anclar_a(t, radio, K.FUERA, b) for t, b in tiras]; p = K.juntar(*([cap] if cap else []), *ps); K.revisar(nombre, p); P.guardar_pieza(nombre, {"pelo": p}, DATOS)


# ---------------------------------------------------------------- cejas
def ceja(nombre, grueso, largo, cant, semilla, junta=False, caos=.2, arco=0.):
    """la línea de la ceja: del lado de la nariz a la cola; los pelos salen para arriba y se acuestan hacia afuera"""
    g = np.random.default_rng(semilla); X = np.array([.0 if junta else .011, .020, .034, .047, .058]); Y = np.array([1.6625, 1.6655, 1.6705 + arco, 1.6690 + arco, 1.6610]); A = grueso * np.array([.75 if junta else .9, 1.05, 1, .8, .25])
    R = []
    for s in (1, -1):
        t = (np.arange(cant) + g.uniform(.1, .9, cant)) / cant; x = np.interp(t, [0, 1], [X[0], X[-1] - .004]); y = np.interp(x, X, Y) + g.uniform(-.5, .3, cant) * np.interp(x, X, A); p = en_la_piel(x * s, y); n = D.normal(p)
        q = suave(.004, .024, x)[:, None]; cola = suave(.036, .058, x)[:, None]; d = np.array([[0, 1., 0]]) * (1 - q) + np.array([[s * 1., .22, 0]]) * q + np.array([[0, -.75, 0]]) * cola + np.array([[s * .45, 0, 0]]) + g.normal(0, caos, (cant, 3)); d = uni(d - n * (d * n).sum(-1, keepdims=True))
        l = largo * g.uniform(.75, 1.25, cant) * mezcla(1, .8, cola[:, 0]); e = g.uniform(.0008, .0022, cant)
        C = K.crecer(p - n * .0006, uni(d + n * .35), l, 3, lambda p, t: d + np.array([[0, -.25 * t, 0]]), lambda t: .0004 + e * np.sin(t * 2.6), .5, D, lambda t, p: .0010 + e)
        R.append((K.tiras(C, D.normal(C), np.interp(x, X, A)[:, None] * .40 * np.array([[.6, 1, .9, .5]]), .12, g.integers(0, 8, cant), g.uniform(.75, 1.05, cant), .85, v0=.5, raiz_a=1., lados=1, pelos=g.uniform(.72, .95, cant)), np.repeat(p, 1, 0)))
    for i, (t, b) in enumerate(R): R[i] = (t, np.repeat(b, 4 * 2, 0))
    cap = K.casquete(lambda p: np.where(p[..., 2] < -.13, suave(1.15, .25, np.abs(p[..., 1] - np.interp(np.abs(p[..., 0]), X, Y)) / np.interp(np.abs(p[..., 0]), X, A * .8)) * suave(X[-1] + .002, X[-1] - .010, np.abs(p[..., 0])) * (1 if junta else suave(X[0] - .003, X[0] + .005, np.abs(p[..., 0]))) * .97, 0), .0005, .3, tono=.75, nivel=1)
    cerrar("cejas_" + nombre, cap, R, .006)


# ---------------------------------------------------------------- barbas
def boca(p):
    """> 0 lejos de los labios"""
    return np.sqrt((p[..., 0] / .031) ** 2 + ((p[..., 1] - 1.5665) / .0125) ** 2) - 1


def mechones(p, g, largo, ancho, dirs, saca, seg=4, tono=(.7, 1.12), caos=.2, sombra=.6, alto=.24, punta=.65, v0=.5, pelos=None, lados=2):
    M = len(p); n = D.normal(p); d = dirs(p) + g.normal(0, caos, (M, 3)); d = uni(d - n * (d * n).sum(-1, keepdims=True) * .8)
    def campo(q, t): v = dirs(q) + (d - uni(dirs(p))) * .6; return v
    C = K.crecer(p - n * .0008, uni(d + n * .55), largo, seg, campo, lambda t: saca * np.minimum(1, t * 2) + .0008, .5, D); t = np.linspace(0, 1, seg + 1)
    return K.tiras(C, D.normal(C), ancho[:, None] * np.interp(t, [0, .3, .65, 1], [.7, 1, .9, punta]), alto, g.integers(0, 8, M), g.uniform(*tono, M), sombra, v0=v0, raiz_a=1., pelos=pelos, lados=lados), np.repeat(p, (seg + 1) * (lados + 1), 0)


def zona_bigote(p):
    x = np.abs(p[..., 0]); arriba = np.interp(x, [0, .010, .022, .034, .040], [1.5815, 1.5835, 1.5815, 1.5720, 1.5640]); abajo = np.interp(x, [0, .02, .036, .046], [1.5745, 1.5735, 1.5630, 1.560]); d = np.minimum(arriba - p[..., 1], p[..., 1] - abajo); return np.where(p[..., 2] < -.15, np.minimum(d, (.037 - x) * .7), -1)


def raices(zona, r, semilla):
    v, n = K.piel_densa(); c = zona(v) > 0; v = v[c]; i = K.poisson(v, r, semilla); i = i[np.argsort(-v[i, 1])]; return v[i]


def bigote(frondoso=True):
    g = np.random.default_rng(3); R = []
    dirs = lambda q: np.stack([np.sign(q[:, 0] + 1e-5) * mezcla(.25, .8, suave(.002, .02, np.abs(q[:, 0]))), -mezcla(1., .95, suave(.0, .025, np.abs(q[:, 0]))), q[:, 0] * 0], -1)
    for capa, (r, sa) in enumerate([(.0056, .0025), (.0066, .0060)]):
        p = raices(zona_bigote, r, 5 + capa); M = len(p); x = np.abs(p[:, 0]); R.append(mechones(p, g, g.uniform(.013, .019, M) * mezcla(1, .95, suave(.015, .04, x)), g.uniform(.009, .013, M), dirs, sa * g.uniform(.6, 1.3, M) * mezcla(1, .6, suave(.02, .045, x)), 4, caos=.16))
    cap = K.casquete(lambda p: suave(-.0015, .003, zona_bigote(p)), .0006, .3, tono=.55); cerrar("barba_bigote", cap, R, .007)


def zona_barba(p):
    x, y, z = np.abs(p[..., 0]), p[..., 1], p[..., 2]; mejilla = np.interp(z, [-.20, -.175, -.155, -.135, -.115, -.095, -.080], [1.583, 1.577, 1.582, 1.590, 1.606, 1.632, 1.645]); cuello = np.interp(z, [-.19, -.15, -.11, -.08], [1.512, 1.512, 1.528, 1.565])
    ruido = .003 * np.sin(p[..., 0] * 230 + 1) + .003 * np.sin(z * 310) ; d = np.minimum(np.minimum(mejilla - y + ruido, y - cuello + ruido), (-.090 - z)); d = np.minimum(d, np.maximum(boca(p) * .012, zona_bigote(p)))
    return np.where((z < -.188) & (x < .024), np.minimum(d, 1.576 - y), d)   # la nariz queda limpia


def barba():
    g = np.random.default_rng(6); R = []; parche = lambda p: np.sin(p[:, 0] * 120 + 2) * np.sin(p[:, 1] * 150 + p[:, 2] * 90)
    dirs = lambda q: np.stack([np.sign(q[:, 0]) * -.12 + q[:, 0] * 3, np.full(len(q), -1.), np.full(len(q), -.18)], -1)
    dentro = lambda v: np.where(zona_bigote(v) > 0, -1, zona_barba(v)); a = raices(lambda v: dentro(v) - .013, .0152, 4)
    b = raices(lambda v: np.where(dentro(v) > .013, -1, np.minimum(dentro(v) - .002, np.where(v[:, 1] > 1.585, -.106 - v[:, 2], 1))), .0128, 14)
    for p, seg, lados in ((a, 3, 2), (b, 2, 1)):
        M = len(p); hondo = suave(0, .018, zona_barba(p)); menton = suave(.05, .01, np.abs(p[:, 0])) * suave(1.56, 1.53, p[:, 1]); largo = (mezcla(.014, .026, hondo) + .014 * menton) * g.uniform(.7, 1.35, M) * (1 + .3 * parche(p))
        R.append(mechones(p, g, largo, mezcla(.0065, .019, hondo) * g.uniform(.8, 1.2, M), dirs, mezcla(.0008, .0060, hondo) * g.uniform(.5, 1.5, M), seg, pelos=mezcla(.88, .98, hondo), caos=.22, punta=.28, lados=lados))
    db = lambda q: np.stack([np.sign(q[:, 0] + 1e-5) * .8, np.full(len(q), -.8), q[:, 0] * 0], -1); p = raices(zona_bigote, .0055, 9); p = p[(np.abs(p[:, 0]) > .007) | (p[:, 1] < 1.578)]; M = len(p); R.append(mechones(p, g, g.uniform(.013, .018, M), g.uniform(.009, .0125, M), db, .0042 * g.uniform(.6, 1.4, M), 3))
    cap = K.casquete(lambda p: suave(-.003, .010, zona_barba(p)), .0008, .5, tono=.8, nivel=1); cerrar("barba_barba", cap, R, .008)


def chiva():
    g = np.random.default_rng(8); z = lambda p: np.where(p[..., 2] < -.14, np.minimum(np.minimum(.021 - np.abs(p[..., 0]) + .002 * np.sin(p[..., 1] * 400), 1.5535 - p[..., 1] + .004 * (np.abs(p[..., 0]) < .005)), p[..., 1] - 1.514), -1); R = []
    dirs = lambda q: np.stack([-q[:, 0] * 14, np.full(len(q), -1.), np.full(len(q), -.22)], -1)
    for capa, r in enumerate([.0062, .0075]):
        p = raices(z, r, 5 + capa); M = len(p); c = suave(.022, .004, np.abs(p[:, 0])); R.append(mechones(p, g, mezcla(.020, .044, c) * g.uniform(.7, 1.2, M), g.uniform(.008, .012, M), dirs, (.002 + .005 * capa) * g.uniform(.6, 1.4, M), 5, caos=.13, punta=.3))
    cap = K.casquete(lambda p: suave(-.003, .005, z(p)), .0007, .3, tono=.6); cerrar("barba_chiva", cap, R, .008)


TODOS = dict(finas=lambda: ceja("finas", .0088, .0125, 40, 2, arco=.0012, caos=.20), gruesas=lambda: ceja("gruesas", .0120, .0145, 42, 3, caos=.16), unicejo=lambda: ceja("unicejo", .0105, .0140, 43, 7, True, .22), bigote=bigote, barba=barba, chiva=chiva)
if __name__ == "__main__":
    for q in sys.argv[1:] or TODOS: TODOS[q]()
