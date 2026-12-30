"""Villa Consigna, lo de la cabeza: boina con estrella (Ernesto) y aros de argolla (Sol; van como "lentes" porque se enganchan a las orejas).
   python3 consigna_cabeza.py [boina] [aros]"""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cabeza_comun as K, cabeza_tela as Te, cabeza_sombrero as So, cabeza_lentes as Le, cabeza_invierno as Inv
from cabeza_comun import P, suave, uni
from aldea_cabeza import anillo, esfera, cano, muestras, MEDIO


def boina():
    a = anillo(44); M = len(a); filas = []; vv = [.985, .96, .93, .905, .80, .68, .52, .38, .22, .10, .02]
    # (altura, cuánto sale, cuánto cuelga hacia su izquierda): tira pegada a la cabeza y encima la tela inflada
    for k, e, cae in ((.17, .0030, 0), (.17, .0085, 0), (.215, .0105, 0), (.255, .0095, 0), (.262, .024, .010), (.31, .037, .020), (.42, .041, .024), (.55, .035, .020), (.72, .026, .012), (.88, .020, .004), (1., .018, 0)):
        d = So.direcciones(a, np.full(M, k)); lado = np.sin(a); atras = -np.cos(a)
        r = So.rayo(d, e + .0016 * np.sin(a * 7 + k * 9) * (e > .02))
        p = MEDIO + d * r[:, None]; p[:, 0] -= cae * (.6 + .4 * lado); p[:, 1] -= cae * .55 * np.clip(-np.sign(1) * p[:, 0] / .10, -.4, 1); p[:, 2] += cae * .35 * np.clip(atras, 0, 1); filas.append(p)
    X = np.stack(filas, 1); U = np.stack(np.broadcast_arrays((a / (2 * np.pi) + .5)[:, None], np.array(vv)[None]), -1)
    partes = [Te.malla(X, U, True, False, MEDIO + [0, .03, 0])]
    punta = X[:, -1].mean(0); partes.append(cano([punta - [0, .004, 0], punta + [0, .006, 0], punta + [.002, .013, .001]], .0024, (.1, .1, .2, .2), 6))
    # la estrella, adelante y sobre su derecha
    i = int(np.argmin(np.linalg.norm(X[:, 5] - (MEDIO + [.030, .10, -.14]), axis=1))); c = X[i, 5]; n = uni(np.cross(X[(i + 1) % M, 5] - X[i - 1, 5], X[i, 6] - X[i, 4])); n = n * np.sign(n @ (c - MEDIO))
    e = Inv.estrella(); v = e["v"]; o = (v.min(0) + v.max(0)) / 2; z0 = uni(np.array([0, .10, -1.])); x0 = np.array([1., 0, 0]); y0 = np.cross(x0, z0); y0 *= np.sign(y0[1]); y1 = uni(np.array([0, 1., 0]) - n * n[1]); x1 = np.cross(y1, n); x1 *= np.sign(x1[0])
    gira = lambda q: (q @ x0)[:, None] * x1 + (q @ y0)[:, None] * y1 + (q @ z0)[:, None] * n
    e["v"] = c + n * .005 + gira(v - o) * 1.12; e["n"] = gira(e["n"]); e["uv"] = np.tile([[.30, .994]], (len(v), 1)); partes.append(K.al_derecho(e))
    So.cerrar("boina_estrella", partes, {"colores": ["#1d1d20", "#c8322b"], "pelo": "aplastado"})
    def detalle(x, y, C, alt, Z, fino, mu):
        tira = (y > .90) & (y < .988); pelusa = suave(.55, .85, Te.ruido(21, 12, 40)); C = np.where(tira, C * .72, C * (1 - .14 * pelusa)); return C, alt + np.where(tira, 1.5 * np.sin(x * 512 * .8), .6 * fino), Z
    muestras("sombrero_boina_estrella", [(0, 0, 1, .988, 1., .95, 0, 0), (0, .988, 1, 1, 1., .38, .3, 1)], detalle)


def aros():
    partes = []
    for s in (1, -1):
        R = .0215; lob = np.array([s * .1005, 1.6105, -.0700]); t = np.linspace(0, 2 * np.pi, 25); u = uni(np.array([s * .72, 0, -.70]))   # abiertos hacia adelante: se ven de frente y de costado
        C = lob - np.array([0, R - .002, 0]) + np.cos(t)[:, None] * np.array([0, R, 0]) + np.sin(t)[:, None] * u * R
        n = uni(np.cross(u, [0, 1., 0])); fuera = uni(C - C[:-1].mean(0)); partes.append(Le.anclar(Te.barrido(C, fuera, Te.biselado(.0030, .0024, .0012), (.02, .02), (.98, .98), True), 1.))
        b = esfera(lob + [s * .001, .001, 0], (.0038,) * 3, (.1, .1, .3, .3), 8, 5); partes.append(Le.anclar(b, 1.))
    P.guardar_pieza("lentes_aros", {"armazon": K.juntar(*partes)}, {"colores": ["#d8322b"]}); print("aros", sum(len(p["tri"]) for p in partes))
    muestras("lentes_aros", [(0, 0, 1, 1, 1., .28, 0, 0)])


TODOS = dict(boina=boina, aros=aros)
if __name__ == "__main__":
    for q in sys.argv[1:] or TODOS: TODOS[q]()
