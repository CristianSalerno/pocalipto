"""Los mullets de las aldeas (AL-02): corto adelante y a los costados, cortina larga atrás.
Reutiliza la base de "corto" y las ayudas de cabeza_pelo. Uso: python3 aldea_pelo.py [mullet mullet_largo]"""
import sys
import numpy as np
import cabeza_comun as K
import cabeza_pelo as Pe
from cabeza_comun import suave, mezcla, uni, nacimiento

D = Pe.D


def base_corta():
    """el casquete y los mechones de "corto", sin guardarlos"""
    guardado = {}; antes = Pe.cerrar
    def agarrar(nombre, cap, mech, base, *a, **k): guardado.update(cap=cap, mech=mech)
    Pe.cerrar = agarrar
    try: Pe.corto()
    finally: Pe.cerrar = antes
    return guardado["cap"], guardado["mech"]


def despegar(m, aire, solo=None, radio=.02):
    """aleja la cortina de las seis espaldas; aire(y) = holgura para que quepan un chaleco o una camisa"""
    v0 = m["v"].copy(); libre = suave(.0005, .002, D(v0)); y = v0[:, 1]; n = D.normal(v0)
    atras = suave(1.56, 1.49, y)[:, None]; n = uni(n * (1 - atras) + np.array([0, .10, 1.]) * atras)   # abajo empuja derecho para atrás
    piso = .0015 + aire(y); K.anclar_a(m, radio, solo, None)
    for _ in range(6):
        falta = np.max([np.maximum(piso - K.dist(cu, ca)(K.acomodar(m, cu, ca)), 0) for cu, ca in K.PARES], 0) * libre
        m["v"] = m["v"] + n * falta[:, None] * .8
    d = np.clip(((m["v"] - v0) * n).sum(-1), 0, mezcla(.014, .062, suave(1.58, 1.48, y))); m["v"] = v0 + n * d[:, None]
    print("   despegado: máximo %.1f mm" % (1000 * d.max())); return m


def mullet(nombre, fin, disparejo, semilla, ondas=.12, capas=2):
    g = np.random.default_rng(semilla); k = dict(frente=1.732, nuca=1.560); cap, mech = base_corta()
    cortina = []; SEG = 11
    for capa in range(capas):
        v, n = Pe.raices(lambda v: (nacimiento(v, **k) > .003) & (v[:, 2] > mezcla(-.062, -.020, suave(1.67, 1.72, v[:, 1]))) & (v[:, 1] < 1.728) & (v[:, 1] > (1.585 if capa == 0 else 1.655)), .0190 if capa == 0 else .0215, semilla + 3 + capa); M = len(v)
        abajo = g.normal(fin, disparejo, M) + .022 * capa + .35 * np.maximum(np.abs(v[:, 0]) - .045, 0); largo = np.clip(v[:, 1] - abajo, .06, .46) * 1.06
        e = (.0060 + .0060 * capa) * g.uniform(.7, 1.4, M); fase = g.random(M) * 6; onda = g.normal(0, .07, (M, 3)); s = v[:, 0] / .08
        def campo(p, t, onda=onda, fase=fase, e=e, s=s):
            libre = suave(1.640, 1.590, p[:, 1])[:, None]; w = np.sin(t * 9 + fase)[:, None] * ondas
            atras = np.stack([p[:, 0] * -.3, np.full(len(p), -.8), np.full(len(p), .75)], -1)
            cae = ABAJO + onda + np.concatenate([w + s[:, None] * .10, w * 0, np.abs(w) * .4 + .10], -1)
            return (Pe.tangente(atras, p) + Pe.pegar(p, e, .005)) * (1 - libre) + cae * libre
        C = K.crecer(v - n * .001, uni(Pe.tangente(np.stack([v[:, 0] * -.2, np.full(M, -.5), np.full(M, .8)], -1), v, n) + n * .28), largo, SEG, campo, lambda t: e * min(1, t * 4) + .0022, .30, D, lambda t, p: e + mezcla(.050, .0075, suave(1.60, 1.66, p[:, 1])))
        t = np.linspace(0, 1, SEG + 1)
        cortina.append(K.tiras(C, D.normal(C), g.uniform(.034, .048, M)[:, None] * np.interp(t, [0, .12, .55, .85, 1], [.65, 1, 1.05, .9, .5]), .22, g.integers(0, 8, M), g.uniform(.74, 1.16, M) * (.82 if capa == 0 else 1), .85, 1 + capa, raiz_a=.74))
    cortina = [despegar(m, lambda y: .034 * suave(1.535, 1.445, y)) for m in cortina]
    antes = len(cap["v"]) + sum(len(m["v"]) for m in mech)
    def aplastado(v, a):
        """bajo un sombrero se aplasta lo de arriba; la cortina sale por debajo y baja entera"""
        a = a.copy(); q = suave(1.690, 1.655, v[antes:, 1])[:, None]; a[antes:] = a[antes:] * (1 - q) + v[antes:] * q; return a
    Pe.cerrar(nombre, cap, mech + cortina, [None] * (len(mech) + len(cortina)), .012, aplastado=aplastado)
    print("  ", nombre, "triángulos", len(cap["tri"]) + sum(len(m["tri"]) for m in mech + cortina))


ABAJO = Pe.ABAJO
TODOS = dict(mullet=lambda: mullet("mullet", 1.440, .012, 41), mullet_largo=lambda: mullet("mullet_largo", 1.345, .026, 57, .16),
             melena_larga=lambda: Pe.melena("melena_larga", .105, .0085, lambda m: despegar(m, lambda y: .030 * suave(1.535, 1.445, y))))
if __name__ == "__main__":
    for q in sys.argv[1:] or TODOS: TODOS[q]()
