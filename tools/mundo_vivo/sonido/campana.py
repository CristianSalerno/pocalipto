"""Sonidos de la campaña (MS-11): la parada del comienzo (buzón, maleta, teléfono, banco, letrero que chirría, zumbido de los cables),
el sello de las cuotas y la fanfarria oxidada de un decreto nuevo. Todo síntesis propia, nada de fuera.
Uso: python3 tools/mundo_vivo/sonido/campana.py -> assets/audio/mundo/campana/*.ogg"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import entorno as E
from entorno import HZ, bucle, filtro, joroba, lento, modos, poner, ruido, t

E.azar = np.random.default_rng(1340)
azar = E.azar
E.SALIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "assets", "audio", "mundo", "campana")
os.makedirs(E.SALIDA, exist_ok=True)


def chirrido(seg, f0, f1, tirones=14, rasca=0.25):
    """Bisagra seca: roce que se agarra y se suelta, con el tono que sube y baja."""
    a = t(seg)
    f = f0 + (f1 - f0) * np.sin(np.pi * a / seg) + 40 * (lento(seg, 0.05)[:len(a)] - 0.5)
    fase = 2 * np.pi * np.cumsum(f) / HZ
    y = sum(np.sin(fase * k) / k ** 1.2 for k in (1, 2, 3, 5))
    e = lento(seg, 1.0 / tirones)[:len(a)] ** 2
    return (y * 0.5 + ruido(seg, 1500, 7000) * rasca) * e * joroba(seg, 0.05, 0.12)


def golpe(seg, base, razones, caida, seco=0.5, bajo=200, alto=5000):
    n = int(seg * HZ)
    y = modos(seg, base, razones, caida)[:n]
    y += filtro(azar.standard_normal(n), bajo, alto) * np.exp(-np.arange(n) / HZ / 0.012) * seco
    return y


def papel(seg, cuanto=12):
    y = np.zeros(int(seg * HZ))
    for _ in range(cuanto):
        d = azar.uniform(0.02, 0.09)
        poner(y, ruido(d, 1800, 9000) * joroba(d, d * 0.3, d * 0.6), azar.uniform(0, seg - d - 0.01), azar.uniform(0.2, 1))
    return y


def cosas():
    y = np.zeros(int(1.3 * HZ))                                   # puerta del buzón: pestillo, bisagra y tope
    poner(y, golpe(0.25, 1450, [1, 1.7, 2.9, 4.1], 0.03), 0.0, 0.6)
    poner(y, chirrido(0.75, 620, 1150), 0.1, 0.8)
    poner(y, golpe(0.45, 310, [1, 1.62, 2.41, 3.3, 5.2], 0.11), 0.82, 1.0)
    E.guardar("buzon", y, 0.6)
    y = papel(0.7, 16)
    E.guardar("papel", y, 0.4)
    y = np.zeros(int(1.2 * HZ))                                   # dos cierres de maleta y la tapa
    for en in (0.0, 0.16):
        poner(y, golpe(0.12, 2300, [1, 1.51, 2.3, 3.6], 0.018), en, 0.8)
        poner(y, golpe(0.1, 1300, [1, 1.9, 3.1], 0.012), en + 0.035, 0.5)
    poner(y, chirrido(0.4, 330, 520, 20, 0.5), 0.32, 0.35)
    poner(y, golpe(0.3, 120, [1, 1.8, 2.7], 0.05, 0.8, 80, 1500), 0.72, 0.9)
    E.guardar("maleta", y, 0.6)
    for i in range(2):                                            # sentarse en las tablas
        y = np.zeros(int(0.9 * HZ))
        poner(y, golpe(0.3, 95, [1, 2.1, 3.3], 0.05, 0.9, 80, 1200), 0.0, 0.9)
        poner(y, chirrido(0.5, 210 + 60 * i, 300, 26, 0.35), 0.1, 0.4)
        E.guardar("banco_%d" % (i + 1), y, 0.5)
    y = np.zeros(int(4.2 * HZ))                                   # descolgar, tono, línea rota y alguien que respira
    poner(y, golpe(0.15, 900, [1, 1.6, 2.7], 0.02, 1.0), 0.0, 0.7)
    a = t(3.6)
    linea = ruido(3.6, 350, 3000) * (0.10 + 0.25 * (lento(3.6, 0.09)[:len(a)] > 0.82))
    tono = np.sin(2 * np.pi * 425 * a) * ((a % 0.75) < 0.38) * (a < 1.6) * 0.5
    todo = linea + tono
    poner(todo, ruido(0.8, 500, 1900) * joroba(0.8, 0.35, 0.35), 1.8, 0.32)
    poner(todo, ruido(0.9, 350, 1300) * joroba(0.9, 0.3, 0.5), 2.65, 0.36)
    poner(y, filtro(todo, 350, 3200) * joroba(3.6, 0.02, 0.1), 0.15, 0.9)
    poner(y, golpe(0.2, 760, [1, 1.7, 2.6], 0.025, 1.0), 3.85, 0.6)
    E.guardar("telefono", y, 0.5)
    y = np.zeros(int(0.9 * HZ))                                   # sello de goma: palanca, golpe en la mesa, muelle
    poner(y, golpe(0.08, 1700, [1, 1.6, 2.4], 0.01), 0.0, 0.3)
    poner(y, golpe(0.4, 88, [1, 1.7, 2.6, 4.2], 0.07, 1.5, 60, 2600), 0.07, 1.0)
    poner(y, modos(0.35, 1150, [1, 1.34, 2.2], 0.05), 0.12, 0.12)
    poner(y, papel(0.25, 4), 0.28, 0.12)
    E.guardar("sello", y, 0.7)
    for i in range(3):                                            # chapa que se mece
        E.guardar("chirrido_%d" % (i + 1), chirrido(1.5 + 0.4 * i, 480 + 90 * i, 760 + 120 * i, 9, 0.15), 0.35)
    seg = 9.0                                                     # viento flojo metiéndose en el refugio
    a = t(seg + 1)
    v = ruido(seg + 1, 90, 520) * (0.35 + 0.65 * lento(seg + 1, 1.4)[:len(a)])
    silbo = ruido(seg + 1, 640, 720) * lento(seg + 1, 1.1)[:len(a)] ** 3 * 0.35
    zum = sum(np.sin(2 * np.pi * 100 * k * a) / k for k in (1, 2, 3, 5)) * 0.10 * (0.6 + 0.4 * lento(seg + 1, 0.8)[:len(a)])
    E.guardar("refugio_bucle", bucle(v + silbo + zum, 1.0), 0.5, False, 0.09)


def metal(f, seg, golpe_aire=0.02, desafina=0.0):
    """Trompeta de banda municipal con la boquilla oxidada."""
    a = t(seg)
    vib = 1 + 0.004 * np.sin(2 * np.pi * 5.3 * a) * np.clip(a * 3 - 0.5, 0, 1) - 0.035 * np.exp(-a / 0.03) + desafina
    fase = 2 * np.pi * np.cumsum(f * vib) / HZ
    e = np.clip(a / 0.035, 0, 1) * np.clip((seg - a) / 0.07, 0, 1)
    y = sum(np.sin(fase * k + 0.3 * k) * np.exp(-((k * f - 1300) / 1500) ** 2 / 2) * (e ** (0.6 + 0.22 * k)) for k in range(1, 13))
    return y + ruido(seg, 900, 4200)[:len(a)] * e * golpe_aire


def fanfarria():
    n = [(0.0, 0.16, 392), (0.18, 0.16, 392), (0.36, 0.34, 523.3), (0.72, 0.16, 392), (0.9, 0.34, 523.3), (1.26, 1.3, 659.3)]
    y = np.zeros(int(3.4 * HZ))
    for en, seg, f in n:
        poner(y, metal(f, seg, 0.05), en, 0.6)
        poner(y, metal(f * 0.75 if f != 392 else 329.6, seg, 0.05, 0.006), en + 0.012, 0.45)
        poner(y, metal(f / 2, seg, 0.04, -0.005), en + 0.02, 0.5)
    for en in (0.0, 0.36, 0.72, 0.9, 1.26, 1.62, 1.8, 1.98):
        poner(y, golpe(0.3, 74, [1, 1.6, 2.3], 0.09, 0.5, 60, 900), en, 0.7)
    pl = filtro(azar.standard_normal(int(1.7 * HZ)), 3500, 12000) * np.exp(-t(1.7) / 0.35)
    poner(y, pl, 1.26, 0.22)
    poner(y, metal(622, 0.35, 0.09, -0.03), 2.5, 0.28)            # el de la trompeta que entra tarde
    E.guardar("fanfarria", np.tanh(y * 0.6), 0.7)


if __name__ == "__main__":
    cosas()
    fanfarria()
