"""Sonidos de los garages: portón de chapa que se abre, que se cierra y que se lleva puesto un auto.
Síntesis propia, con las piezas de entorno.py y casas.py.
Uso: python3 tools/mundo_vivo/sonido/pueblos.py   -> assets/audio/mundo/pueblos/*.ogg"""
import os

import numpy as np

import entorno as E
from entorno import HZ, azar, filtro, guardar, modos, poner, ruido, t
from casas import gemido, pestillo

E.SALIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "assets", "audio", "mundo", "pueblos")


def chapa(seg, base, caida=0.16):
    return modos(seg, base, (1, 1.37, 2.12, 2.9, 3.71, 5.3), caida, 0.85) + ruido(seg, 200, 3500) * np.exp(-t(seg) * 26) * 0.5


for i in range(1, 4):
    x = np.zeros(int(1.9 * HZ))
    poner(x, pestillo(), 0.0, 1.0)
    poner(x, chapa(0.5, azar.uniform(120, 150), 0.09), 0.1, 0.5)
    poner(x, gemido(1.2, 38, azar.uniform(85, 125)), 0.18, 0.75)
    poner(x, chapa(0.6, azar.uniform(95, 120)), 1.25, 0.45)
    guardar("porton_abre_%d" % i, x, 0.6)
    x = np.zeros(int(1.9 * HZ))
    poner(x, gemido(1.0, azar.uniform(90, 120), 45), 0.0, 0.7)
    poner(x, chapa(0.8, azar.uniform(85, 110)), 1.0, 1.0)
    poner(x, chapa(0.5, azar.uniform(130, 160), 0.1), 1.09, 0.5)
    poner(x, pestillo(), 1.4, 0.8)
    guardar("porton_cierra_%d" % i, x, 0.65)
    x = np.zeros(int(2.0 * HZ))
    a = t(0.7)
    poner(x, np.sin(2 * np.pi * 55 * a) * np.exp(-a * 9) * 1.3, 0)
    for k in range(9):
        poner(x, chapa(0.8, azar.uniform(70, 260), 0.14), 0.02 + azar.exponential(0.2) if k else 0.0, azar.uniform(0.3, 1.0))
    guardar("porton_golpe_%d" % i, np.tanh(filtro(x, 40, 9000)), 0.9)
