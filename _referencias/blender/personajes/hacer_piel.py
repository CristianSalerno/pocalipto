"""Cuerpo esculpido + piel pintada. python3 hacer_piel.py <salida> [cuerpos...]
Deja <cuerpo>.npz (malla fina, para Blender), <cuerpo>_piel.npz (mallas livianas) y las texturas png."""
import sys, os, time
A = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.join(A, "comun"), os.path.join(A, "cuerpos")]
import numpy as np
import piel, cuerpos

PIELES = dict(
    neutro=dict(viejo=.5, rojo=.6, ojeras=.65, vello=.45, sombra_barba=.55, lunares=26, semilla=3),
    gordo=dict(viejo=.55, grasa=1., rojo=1., ojeras=.8, vello=.8, sombra_barba=.75, semilla=5, calzon=(.55, .56, .60)),
    flaco=dict(viejo=.8, flaco=1., rojo=.55, ojeras=1., vello=.35, sombra_barba=.65, semilla=8, calzon=(.42, .36, .30)),
    enano=dict(viejo=.7, grasa=.4, rojo=.8, ojeras=.7, vello=.8, sombra_barba=.8, semilla=11, calzon=(.30, .36, .32)),
    gorda=dict(hombre=False, viejo=.55, grasa=1., rojo=.9, ojeras=.7, labios=.6, color_labios=(.84, .47, .42), semilla=14, calzon=(.50, .42, .44)),
    flaca=dict(hombre=False, viejo=.75, flaco=.8, rojo=.5, ojeras=1., labios=.55, color_labios=(.80, .46, .42), pecas=.6, semilla=17, calzon=(.40, .42, .46)))


def uno(n, sal):
    t = time.time(); S, Q1, M = cuerpos.topologia(); b = cuerpos.TODOS[n](); cuerpos.guardar(os.path.join(sal, n + ".npz"), b)
    r = piel.hacer(n, b.v, Q1, S, dict(PIELES[n], _M=M), os.path.join(sal, "texturas"))
    d = {}
    for h, x in r.items():
        for k, w in x.items(): d[h + "_" + k] = w
    for k, w in b.art.items(): d["art_" + k] = w
    d["W"] = S @ cuerpos.pesos()[:cuerpos.NC]; d["ojo_v"], q, _ = cuerpos.ojos(b); d["ojo_q"] = np.array(q)
    np.savez(os.path.join(sal, n + "_piel.npz"), **d); print(n, round(time.time() - t, 1), "s", {h: len(x["v"]) for h, x in r.items()}, flush=True)


if __name__ == "__main__":
    os.makedirs(sys.argv[1], exist_ok=True)
    for n in sys.argv[2:] or PIELES: uno(n, sys.argv[1])
