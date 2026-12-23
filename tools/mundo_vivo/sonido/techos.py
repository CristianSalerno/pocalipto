"""Sonidos de techos y escaleras (MS-techos): peldaños de hierro y de madera, trampillas, chapa y el golpe al caer.
Síntesis propia (numpy + scipy), nada de fuera. Uso: python3 tools/mundo_vivo/sonido/techos.py
-> assets/audio/mundo/techos/*.ogg   Sale siempre igual (semilla fija)."""
import os
import sys

import numpy as np
import soundfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import entorno as en
from entorno import filtro, joroba, lento, modos, poner, ruido, t

en.azar = np.random.default_rng(41)
azar = en.azar
SALIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "assets", "audio", "mundo", "techos")
HIERRO = [1, 2.31, 3.87, 5.42, 7.9, 10.3]
CHAPA = [1, 1.43, 2.12, 2.87, 3.71, 4.9, 6.3]


def hueco(seg):
    return np.zeros(int(en.HZ * seg))


def golpe(seg, bajo, alto, cae):
    return ruido(seg, bajo, alto) * np.exp(-t(seg) / cae)


def crujido(seg, f0, f1, cada=0.012):
    """Madera que se queja: muchos chasquidos seguidos que pasan por una caja que resuena."""
    x = hueco(seg)
    p = 0.0
    while p < seg - 0.03:
        k = p / seg
        poner(x, modos(0.03, f0 + (f1 - f0) * k, [1, 1.9, 3.1], 0.007), p, azar.uniform(0.4, 1.0))
        p += cada * azar.uniform(0.7, 1.4)
    return x * joroba(seg, seg * 0.25, seg * 0.45)


def guardar(nombre, x, pico=0.7):
    x = x * np.minimum(1, np.arange(len(x)) / 60) * np.minimum(1, np.arange(len(x))[::-1] / 900)
    x = x / np.max(np.abs(x)) * pico
    soundfile.write(os.path.join(SALIDA, nombre + ".ogg"), x.astype(np.float32), en.HZ, format="OGG", subtype="VORBIS")


def peldano_metal(base):
    x = hueco(0.7)
    poner(x, golpe(0.05, 200, 2500, 0.010), 0, 0.5)
    poner(x, modos(0.65, base, HIERRO, 0.16, 1.1), 0.004, 0.8)
    poner(x, golpe(0.12, 60, 260, 0.03), 0, 0.5)
    poner(x, modos(0.2, base * 3.1, [1, 1.7], 0.03), 0.07, 0.12)  # el tornillo flojo
    return x


def paso_metal(base):
    x = hueco(0.8)
    poner(x, golpe(0.14, 70, 420, 0.035), 0, 0.9)
    poner(x, modos(0.7, base, CHAPA, 0.13, 0.9), 0.003, 0.6)
    for k in range(5):
        poner(x, modos(0.05, base * azar.uniform(4, 7), [1, 1.6], 0.01), 0.03 + k * azar.uniform(0.01, 0.03), 0.1)
    return x


def peldano_madera(base):
    x = hueco(0.5)
    poner(x, golpe(0.1, 110, 900, 0.016), 0, 0.9)
    poner(x, modos(0.2, base, [1, 2.2, 3.4], 0.035), 0, 0.8)
    poner(x, crujido(0.3, 330, 420), 0.08, 0.35)
    return x


def trampilla(abre):
    x = hueco(1.5)
    n = 0.75
    a = t(n)
    f = np.cumsum(560 + 240 * lento(n, 0.08) + (120 if abre else -120) * a / n) / en.HZ
    chirrido = np.sign(np.sin(2 * np.pi * f)) * (0.35 + 0.65 * lento(n, 0.03))
    poner(x, filtro(chirrido, 700, 4200) * joroba(n, 0.12, 0.3), 0.05 if abre else 0.0, 0.22)
    g = 0.8 if abre else 0.62
    poner(x, golpe(0.3, 50, 700, 0.05), g, 1.0)
    poner(x, modos(0.5, 210, CHAPA, 0.09), g, 0.7)
    if abre:
        poner(x, golpe(0.04, 900, 5000, 0.006), 0.0, 0.6)
    return x


def forzar():
    x = hueco(0.9)
    poner(x, golpe(0.35, 45, 500, 0.07), 0, 1.2)
    poner(x, modos(0.8, 145, CHAPA, 0.17), 0, 0.9)
    for k in range(7):
        poner(x, modos(0.06, azar.uniform(1500, 3200), [1, 1.5], 0.012), 0.05 + k * 0.035 * azar.uniform(0.6, 1.3), 0.2)
    return x


def cede():
    x = hueco(1.3)
    poner(x, forzar(), 0, 1.0)
    poner(x, crujido(0.35, 500, 260, 0.008), 0.04, 0.9)
    poner(x, golpe(0.06, 1200, 7000, 0.01), 0.1, 1.0)
    for k in range(6):  # el cerrojo rebotando
        poner(x, modos(0.2, 1900 + 200 * k, HIERRO, 0.04), 0.35 + 0.5 * (1 - 0.62 ** k), 0.45 * 0.7 ** k)
    return x


def plegable():
    x = hueco(1.6)
    for k in range(9):
        poner(x, modos(0.1, 700 + 30 * k, HIERRO, 0.02), 0.08 + k * 0.085, 0.4)
    poner(x, crujido(0.8, 240, 340, 0.02), 0.05, 0.5)
    poner(x, golpe(0.3, 60, 600, 0.045), 0.95, 1.2)
    poner(x, modos(0.3, 190, [1, 2.2, 3.4], 0.05), 0.95, 0.9)
    return x


def tejado(base):
    x = hueco(0.5)
    poner(x, golpe(0.12, 100, 1100, 0.022), 0, 0.8)
    poner(x, modos(0.3, base, CHAPA, 0.045), 0, 0.5)
    poner(x, golpe(0.2, 1500, 6000, 0.05), 0.02, 0.12)
    return x


def resbala():
    n = 0.9
    x = ruido(n, 500, 3800) * joroba(n, 0.1, 0.5) * (0.4 + 0.6 * lento(n, 0.04))
    poner(x, tejado(230), 0.1, 2.0)
    return x


def caida():
    x = hueco(0.9)
    poner(x, golpe(0.4, 35, 220, 0.07), 0, 1.6)
    poner(x, golpe(0.2, 300, 2400, 0.03), 0.01, 0.5)
    poner(x, golpe(0.25, 700, 5000, 0.07), 0.05, 0.16)
    return x


if __name__ == "__main__":
    os.makedirs(SALIDA, exist_ok=True)
    for i, b in enumerate([310, 342, 287]):
        guardar("peldano_metal_%d" % (i + 1), peldano_metal(b), 0.55)
        guardar("paso_metal_%d" % (i + 1), paso_metal(b * 0.62), 0.55)
        guardar("peldano_madera_%d" % (i + 1), peldano_madera(b * 0.7), 0.55)
        guardar("tejado_%d" % (i + 1), tejado(b * 0.8), 0.5)
    guardar("trampilla_abre", trampilla(True))
    guardar("trampilla_cierra", trampilla(False))
    guardar("forzar", forzar(), 0.8)
    guardar("cede", cede(), 0.85)
    guardar("plegable", plegable())
    guardar("resbala", resbala(), 0.5)
    guardar("caida", caida(), 0.8)
