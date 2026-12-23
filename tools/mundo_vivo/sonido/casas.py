"""Sonidos de las casas nuevas (MS-01): puertas viejas, cristal, escalera de madera y la fuente de la plaza.
Síntesis propia, con las piezas de entorno.py.
Uso: python3 tools/mundo_vivo/sonido/casas.py   -> assets/audio/mundo/casas/*.ogg"""
import os

import numpy as np

import entorno as E
from entorno import HZ, azar, bucle, filtro, guardar, joroba, lento, modos, poner, ruido, t

E.SALIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "assets", "audio", "mundo", "casas")


def madera(seg, base, caida=0.05):
    return modos(seg, base, (1, 1.62, 2.41, 3.3, 4.7, 6.2), caida, 0.9)


def pestillo():
    x = np.zeros(int(0.16 * HZ))
    for en, c in ((0.0, 0.7), (0.05, 1.0)):
        poner(x, modos(0.09, azar.uniform(1500, 2300), (1, 1.7, 2.6, 4.1), 0.012, 0.6) + ruido(0.09, 900, 7000) * np.exp(-t(0.09) * 260) * 0.5, en, c)
    return x


def gemido(seg, f0, f1):
    """Bisagra sin aceite: muchos tironcitos seguidos que hacen sonar la madera de la hoja."""
    n = int(seg * HZ)
    ritmo = f0 + (f1 - f0) * lento(seg, seg / 3) + 9 * lento(seg, 0.06)
    fase = np.cumsum(ritmo) / HZ
    tiron = np.diff(np.floor(fase), prepend=0) * (0.5 + 0.5 * azar.random(n))
    y = np.zeros(n)
    for f, a, q in ((430, 1.0, 0.012), (910, 0.8, 0.009), (1530, 0.5, 0.006), (2700, 0.25, 0.004)):
        f *= azar.uniform(0.9, 1.1)
        k = t(0.06)
        y += np.convolve(tiron, np.sin(2 * np.pi * f * k) * np.exp(-k / q))[:n] * a
    return y * joroba(seg, 0.08, seg * 0.45) * (0.4 + 0.6 * lento(seg, 0.12))


def puertas():
    for i in range(1, 5):
        s = azar.uniform(0.75, 1.15)
        x = np.zeros(int((s + 0.25) * HZ))
        poner(x, pestillo(), 0, 0.5)
        g = gemido(s, 55, azar.uniform(120, 210))
        poner(x, g / np.abs(g).max(), 0.12, 0.6)
        guardar("puerta_abre_%d" % i, x, 0.6)
        x = np.zeros(int(0.95 * HZ))
        g = gemido(0.35, 160, 90)
        poner(x, g / np.abs(g).max(), 0, 0.3)
        a = t(0.5)
        poner(x, np.sin(2 * np.pi * azar.uniform(78, 100) * a) * np.exp(-a * 22) + madera(0.5, azar.uniform(150, 200)) * 0.7
              + ruido(0.5, 100, 1800) * np.exp(-a * 45) * 0.5, 0.33, 0.9)
        poner(x, pestillo(), 0.36, 0.35)
        guardar("puerta_cierra_%d" % i, x, 0.75)
    for i in range(1, 6):
        a = t(0.6)
        x = np.sin(2 * np.pi * azar.uniform(62, 88) * a) * np.exp(-a * 15) * 1.2 + madera(0.6, azar.uniform(120, 175), 0.07) + ruido(0.6, 80, 1400) * np.exp(-a * 35) * 0.6
        for _ in range(4):  # la cerradura que baila
            poner(x, modos(0.06, azar.uniform(1200, 2600), (1, 1.9, 3.2), 0.01), azar.uniform(0.02, 0.2), azar.uniform(0.08, 0.2))
        guardar("puerta_golpe_%d" % i, x, 0.85)
    for i in range(1, 4):
        x = np.zeros(int(1.5 * HZ))
        a = t(0.6)
        poner(x, np.sin(2 * np.pi * 65 * a) * np.exp(-a * 11) * 1.2 + ruido(0.6, 80, 5000) * np.exp(-a * 20), 0)
        for _ in range(26):  # tablas que se parten y astillas que caen
            en = azar.exponential(0.22)
            poner(x, madera(0.18, azar.uniform(260, 1100), 0.022) + ruido(0.18, 700, 8000) * np.exp(-t(0.18) * 130) * 0.7, min(en, 1.25), azar.uniform(0.15, 0.7) * np.exp(-en * 1.4))
        guardar("puerta_rota_%d" % i, np.tanh(x * 0.8), 0.9)


def cristal():
    for i in range(1, 5):
        x = np.zeros(int(1.6 * HZ))
        a = t(0.3)
        poner(x, ruido(0.3, 1500, 14000) * np.exp(-a * 30) + modos(0.3, 900, (1, 2.3, 3.9), 0.02) * 0.6, 0, 1.0)
        for _ in range(70):
            en = azar.exponential(0.28)
            if en < 1.4:
                poner(x, modos(0.16, azar.uniform(2300, 7500), (1, 1.47, 2.09), azar.uniform(0.012, 0.05), 0.5), en, azar.uniform(0.05, 0.35) * np.exp(-en * 1.2))
        guardar("cristal_%d" % i, x, 0.75)


def escalera():
    for i in range(1, 7):
        s = azar.uniform(0.25, 0.5)
        g = gemido(s, 40, azar.uniform(70, 130))
        guardar("escalon_%d" % i, filtro(g, 150, 2200), 0.4)


def fuente():
    s = 9.0
    canales = []
    for _ in range(2):
        def gota():
            d = azar.uniform(0.03, 0.09)
            a = t(d)
            f = azar.uniform(450, 1900)
            return np.sin(2 * np.pi * (f * a + f * 3.5 * a * a)) * np.exp(-a / d * 5)
        canales.append(E.gotas(s, 2600, gota, 2.2) * 0.75 + ruido(s, 500, 6500) * (0.4 + 0.15 * lento(s, 0.4)) + ruido(s, 120, 500) * 0.25)
    guardar("fuente", bucle(np.stack(canales, axis=1)), suave=False, rms=0.12)


if __name__ == "__main__":
    os.makedirs(E.SALIDA, exist_ok=True)
    for f in (puertas, cristal, escalera, fuente):
        f()
    print(len(os.listdir(E.SALIDA)), "sonidos")
