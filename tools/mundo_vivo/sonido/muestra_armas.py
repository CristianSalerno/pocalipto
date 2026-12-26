#!/usr/bin/env python3
"""MUESTRA para escuchar: por arma, tiro · ráfaga (o tiros seguidos) · recarga completa · vaina, primero en campo
y después en interior, con los mismos volúmenes que datos/armas_sonido.gd. Una sola pista de menos de 60 s.
Uso: python3 tools/mundo_vivo/sonido/muestra_armas.py salida.wav"""
import glob, sys, random
import numpy as np, soundfile as sf
from scipy.ndimage import minimum_filter1d, uniform_filter1d

HZ = 44100
D = 'assets/audio/mundo/armas/'
random.seed(3)
usadas = {}


def leer(nombre):
    a = [f for f in sorted(glob.glob(f'{D}{nombre}_*.*')) if not f.endswith('.import')
         and f.rsplit('_', 1)[1].split('.')[0].isdigit() and f.rsplit('/', 1)[1].rsplit('_', 1)[0] == nombre]
    f = random.choice([x for x in a if x not in usadas.get(nombre, [])] or a)
    usadas[nombre] = (usadas.get(nombre, []) + [f])[-2:]
    x, _ = sf.read(f)
    return np.repeat(x[:, None], 2, 1) if x.ndim == 1 else x


# tiro dB, cola dB, tiempos de los tiros seguidos, duración de la recarga y sus eventos (fracción, sonido), vaina
ARMAS = {
    'pistola': (0, -4, [0, .22, .44], 2.15, [(.11, 'agarra'), (.17, 'sacar'), (.66, 'meter'), (.80, 'corredera')], '9x18'),
    'asalto': (-.5, -5, [i * .105 for i in range(8)], 2.6, [(.11, 'agarra'), (.17, 'sacar'), (.66, 'meter'), (.77, 'corredera')], '545'),
    'doscanos': (.5, -2, [0, .35], 2.6, [(.10, 'abre'), (.15, 'sacar'), (.415, 'bala'), (.60, 'bala'), (.81, 'cierra')], '12'),
    'cerrojo': (.5, -2, [0], 2.6, [(.10, 'abre'), (.16, 'sacar'), (.44, 'peine'), (.49, 'empuja'), (.57, 'meter'),
                                   (.76, 'corredera'), (.81, 'cierra')], '762r'),
}
pista = np.zeros((HZ * 70, 2))


def poner(x, t, db=0.0, hasta=None):
    x = x * 10 ** (db / 20)
    if hasta is not None and hasta - t < len(x) / HZ:  # la cola se va cuando llega el tiro siguiente
        n, m = int((hasta - t) * HZ), int(.25 * HZ)
        g = np.ones(len(x)); g[n:n + m] = 10 ** (-40 * np.arange(len(g[n:n + m])) / m / 20); g[n + m:] = 0
        x = x * g[:, None]
    i = int(t * HZ)
    pista[i:i + len(x)] += x


t = .2
for lugar, aire in (('campo', 1.45), ('interior', .75)):
    for arma, (tdb, cdb, tiros, dura, eventos, vaina) in ARMAS.items():
        print(f'{t:5.1f} s  {arma} · {lugar}')
        grupo = [t] + [t + aire + x for x in tiros]
        for k, x in enumerate(grupo):
            poner(leer(arma + '_tiro'), x, tdb)
            poner(leer(f'{arma}_cola_{lugar}'), x, cdb, grupo[k + 1] if k + 1 < len(grupo) else None)
        t = grupo[-1] + aire
        if arma == 'cerrojo':  # el ciclo del cerrojo después de cada tiro
            for f, e in ((.41, 'sacar'), (.62, 'corredera')):
                poner(leer('cerrojo_' + e), t - .3 + f * 1.25)
            t += .9
        for f, e in eventos:
            poner(leer(f'{arma}_{e}'), t + f * dura)
        t += dura
        poner(leer(f"vaina_{vaina}_{'tierra' if lugar == 'campo' else 'madera'}"), t)
        if lugar == 'interior':
            t += .1
        t += .75
pista = pista[:int((t + .4) * HZ)] * 10 ** (2 / 20)  # el empuje del bus "Armas"…
pico = np.abs(pista).max(1)
tope = 10 ** (-1 / 20)                                # …y su limitador a −1 dB
g = minimum_filter1d(np.minimum(1, tope / np.maximum(pico, 1e-9)), 2 * int(.004 * HZ) + 1)
g = uniform_filter1d(g, int(.004 * HZ))
y = pista * g[:, None]
sf.write(sys.argv[1], y, HZ, subtype='PCM_16')
print(f'{len(y) / HZ:.1f} s · pico {np.abs(y).max():.2f}')
