"""Los pelos de Villa Consigna (AL-08): melena con flequillo que cambia de color hacia las puntas, melena corta tipo
casco mitad y mitad, y corto parado con la nuca de otro color. El segundo color va en el verde del color de vértice.
Uso: python3 consigna_pelo.py [flequillo_largo flequillo_corto parado]"""
import sys
import numpy as np
import cabeza_comun as K
import cabeza_pelo as Pe
import aldea_pelo as Al
from cabeza_comun import suave, mezcla, uni, nacimiento

D = Pe.D; ABAJO = Pe.ABAJO


EJE = np.array([0, 1.690, -.090])                       # el eje de la cabeza: todo el casco cae alrededor de él


def rayo_afuera(o, d, e):
    """desde lejos hacia la cabeza por el rayo o + d*r: el r donde queda e de aire (orejas incluidas); 0 si no hay cabeza"""
    r = np.full(len(d), .24)
    for _ in range(60): r = np.maximum(r - np.maximum(D(o + d * r[:, None]) - e, 0) * .9, 0)
    return r


def casco(fin, cara, frente, semilla, aire=.004, disparejo=.006, cuantos=(50, 44), abre=.0):
    """mechones que salen de la coronilla para todos lados: adelante son flequillo hasta las cejas, a los costados tapan
    las orejas y bajan hasta fin(vuelta). `cara` = media abertura de la cara, en radianes"""
    g = np.random.default_rng(semilla); salen = []; SEG = 12;   # 48 triángulos: con más de 50 la versión liviana lo toma por casquete y lo saca
    t = np.linspace(0, 1, SEG + 1)
    for capa, M in enumerate(cuantos):
        a = ((np.arange(M) + g.uniform(-.35, .35, M)) / M * 2 - 1) * np.pi + (.5 if capa else 0) * 2 * np.pi / M; a = (a + np.pi) % (2 * np.pi) - np.pi
        e = (aire + .0050 * capa) * g.uniform(.8, 1.3, M); adelante = np.abs(a) < cara
        abajo = np.where(adelante, frente + .05 * (np.abs(a) / cara) ** 2 * -.12, fin(np.abs(a))) + g.normal(0, disparejo, M) + .006 * capa
        d = np.stack([np.sin(a), a * 0, -np.cos(a)], -1); R = []; Y = []
        for k in np.linspace(1.40, .12, 9):              # de la coronilla al costado, en abanico
            q = d * np.cos(k) + np.array([0, np.sin(k), 0]); r = rayo_afuera(EJE, q, e); R.append(r * np.cos(k)); Y.append(EJE[1] + r * np.sin(k))
        y0 = Y[-1]
        for s in np.linspace(0, 1, 17)[1:]:              # y de ahí para abajo, sin volver a meterse hacia el cuello
            y = y0 + (abajo - y0) * s; o = EJE * [1, 0, 1] + np.stack([y * 0, y, y * 0], -1); r = rayo_afuera(o, d, e); r[r > .125] = 0
            R.append(np.maximum(r, R[-1] - (y0 - abajo) / 16 * .10 + abre * (y0 - abajo) / 16)); Y.append(y)
        R, Y = np.stack(R, 1), np.stack(Y, 1); o = np.argsort(a); q = R[o]   # las vecinas de la oreja también se abren: sin huecos
        for _ in range(2): v = (np.roll(q, 1, 0) + 2 * q + np.roll(q, -1, 0)) / 4; q = np.where(np.linspace(0, 1, 25)[None] > .3, np.maximum(q, v), q)
        R[o] = q; L = np.concatenate([np.zeros((M, 1)), np.cumsum(np.hypot(np.diff(R), np.diff(Y)), 1)], 1); C = np.zeros((M, SEG + 1, 3)); N = C.copy()
        for i in range(M):
            x = t * L[i, -1]; r, y = np.interp(x, L[i], R[i]), np.interp(x, L[i], Y[i]); v = a[i] + g.normal(0, .035) * t + .025 * np.sin(t * 6 + g.random() * 6) * t
            u = np.stack([np.sin(v), v * 0, -np.cos(v)], -1); C[i] = EJE * [1, 0, 1] + u * r[:, None]; C[i, :, 1] = y
            dr, dy = np.gradient(r), np.gradient(y); N[i] = uni(u * -dy[:, None] + np.array([0, 1., 0]) * dr[:, None])
        grosor = np.array([2 * np.pi / M * .085 * 2.1] * M) * g.uniform(.9, 1.25, M)
        abanico = np.interp(t, [0, .12, .30, .7, .92, 1], [.25, .65, 1, 1.05, 1.1, 1.0])
        m = K.tiras(C, N, grosor[:, None] * abanico, .18, g.integers(0, 8, M), g.uniform(.78, 1.15, M) * (.85 if capa == 0 else 1), .45, 2, raiz_a=1.)
        salen.append(m); print("   casco", M)
    cap = K.casquete(lambda p: Pe.cubre(frente=1.742, nuca=1.565, patilla=1.668)(p), .0012, tono=.7, nivel=1)
    return cap, salen


def teñir(partes, cuanto):
    for p in partes: p["col"] = np.array(p["col"], float); p["col"][:, 1] = cuanto(p["v"])


def largo():
    """Luna: azul arriba, rosa hacia las puntas; adelante cae sobre el pecho"""
    cap, mech = casco(lambda a: mezcla(1.482, 1.448, suave(1.5, 2.4, a)), .74, 1.673, 71, .0035, .010)
    mech = [Al.despegar(m, lambda y: .026 * suave(1.535, 1.445, y), solo=None) for m in mech]
    teñir([cap] + mech, lambda v: suave(1.665, 1.530, v[:, 1] + .012 * np.sin(np.arctan2(v[:, 0], v[:, 2]) * 23)))
    guardar("flequillo_largo", cap, mech)


def corto():
    """Kiki: casco hasta la mandíbula, la derecha de un color y la izquierda del otro"""
    cap, mech = casco(lambda a: mezcla(1.572, 1.556, suave(1.2, 2.2, a)), .70, 1.673, 83, .0070, .004)
    teñir([cap] + mech, lambda v: suave(.0045, .0005, v[:, 0]))
    guardar("flequillo_corto", cap, mech)


def guardar(nombre, cap, mech, base=None):
    base = base or [None] * len(mech); Pe.cerrar(nombre, cap, mech, base, .02)
    print("  ", nombre, "triángulos", len(cap["tri"]) + sum(len(m["tri"]) for m in mech))


def parado():
    """Río: costados y nuca cortos; arriba, mechones en punta para cualquier lado"""
    g = np.random.default_rng(29); cap, mech = Al.base_corta(); zona = lambda v: nacimiento(v, frente=1.732, nuca=1.560)
    v, n = Pe.raices(lambda v: (zona(v) > .003) & (v[:, 1] > 1.716), lambda v: mezcla(.0095, .0135, suave(.002, .018, zona(v))), 6); M = len(v)
    arriba = suave(1.705, 1.755, v[:, 1]); r0 = Pe.desde_coronilla(v); torcido = g.normal(0, .30, (M, 3)); L = mezcla(.024, .046, arriba) * g.uniform(.75, 1.25, M); SEG = 4
    d0 = uni(n * mezcla(.55, 1.05, arriba)[:, None] + r0 * .45 + np.array([0, .35, -.10]) + torcido)
    X = [v - n * .001]; d = d0
    for s in range(SEG): d = uni(d + (r0 * .16 + ABAJO * .05)); X.append(X[-1] + d * (L / SEG)[:, None])
    C = np.stack(X, 1); N = uni(np.cross(np.gradient(C, axis=1), np.cross(np.gradient(C, axis=1), n[:, None] + r0[:, None] * -.8))) * -1
    t = np.linspace(0, 1, SEG + 1); w = mezcla(.0085, .0150, arriba) * g.uniform(.8, 1.2, M)
    p = K.tiras(C, N, w[:, None] * np.interp(t, [0, .3, .7, 1], [.85, 1, .7, .10]), .34, g.integers(0, 8, M), g.uniform(.85, 1.2, M), .75, 2, v0=.52, raiz_a=.9)
    todo = [cap] + mech + [p]
    teñir(todo, lambda v: suave(1.700, 1.672, v[:, 1] + .5 * np.minimum(-.045 - v[:, 2], .0) + .006 * np.sin(v[:, 0] * 120)) * suave(-.085, -.050, v[:, 2]))
    guardar("parado", cap, mech + [p], [None] * (len(mech) + 1))


TODOS = dict(flequillo_largo=largo, flequillo_corto=corto, parado=parado)
if __name__ == "__main__":
    for q in sys.argv[1:] or TODOS: TODOS[q]()
