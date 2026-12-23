"""Sonidos de atropellar infectados: el cuerpo (golpe sordo, con peso) y la chapa que se hunde y vibra.
Todo es síntesis propia (numpy + scipy), nada de fuera. Usa las mismas piezas que entorno.py.
Uso: python3 tools/mundo_vivo/sonido/atropellos.py   -> assets/audio/sfx/atropello_*.wav
Sale siempre igual (semilla fija)."""
import os

import numpy as np
import soundfile

import entorno
from entorno import HZ, filtro, modos, poner, ruido, t

entorno.azar = np.random.default_rng(47)
SALIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "assets", "audio", "sfx")


def golpe_sordo(seg, desde, hasta, caida):
    """El peso: un tono grave que baja muy deprisa."""
    a = t(seg)
    f = hasta + (desde - hasta) * np.exp(-a / 0.035)
    return np.sin(2 * np.pi * np.cumsum(f) / HZ) * np.exp(-a / caida)


def carne(seg, corte, caida):
    """Lo blando: ruido sin agudos que se apaga enseguida."""
    a = t(seg)
    return ruido(seg, 70, corte) * np.exp(-a / caida) * (1 - np.exp(-a / 0.002))


def chapa(seg, base, caida):
    """La chapa que se hunde: modos bajos y un chasquido."""
    a = t(seg)
    y = modos(seg, base, [1, 1.47, 2.09, 2.71, 3.6, 4.4, 5.9], caida, 0.8)
    return y + ruido(seg, 900, 5000) * np.exp(-a / 0.012) * 0.7


def cuerpo_chapa(seg, fuerza, base):
    x = np.zeros(int(HZ * seg))
    poner(x, golpe_sordo(seg, 130 + 40 * fuerza, 48, 0.09 + 0.07 * fuerza), 0.0, 1.0)
    poner(x, carne(seg, 700 + 900 * fuerza, 0.045 + 0.03 * fuerza), 0.0, 0.42)
    poner(x, chapa(seg, base, 0.1 + 0.12 * fuerza), 0.004, 0.10 + 0.28 * fuerza)
    if fuerza > 0.4:  # brazos y piernas llegan un poco después
        for _ in range(2 if fuerza < 0.8 else 4):
            en = entorno.azar.uniform(0.05, 0.2)
            poner(x, golpe_sordo(0.2, 150, 70, 0.04), en, 0.35)
            poner(x, chapa(0.25, base * entorno.azar.uniform(1.1, 1.6), 0.07), en, 0.12 * fuerza)
    if fuerza > 0.8:  # crujido
        for _ in range(7):
            poner(x, ruido(0.03, 700, 3800) * np.exp(-t(0.03) / 0.005), entorno.azar.uniform(0.01, 0.11), 0.4)
    return x


def guardar(nombre, x, pico):
    x = filtro(np.tanh(x * 1.4), 32, 12000)
    n = int(0.03 * HZ)
    x[-n:] *= np.linspace(1, 0, n)
    x = x / np.abs(x).max() * pico
    soundfile.write(os.path.join(SALIDA, nombre + ".wav"), x, HZ, subtype="PCM_16")
    print(nombre, "%.2f s" % (len(x) / HZ), "rms %.2f" % np.sqrt(np.mean(x * x)))


for i, base in enumerate([172, 151], 1):
    guardar("atropello_suave_%d" % i, cuerpo_chapa(0.4, 0.1, base), 0.7)
    guardar("atropello_medio_%d" % i, cuerpo_chapa(0.65, 0.55, base * 0.9), 0.88)
    guardar("atropello_fuerte_%d" % i, cuerpo_chapa(0.95, 1.0, base * 0.78), 0.96)

# Las ruedas por encima: dos golpes blandos (una rueda y otra), sin chapa
p = np.zeros(int(HZ * 0.6))
for en, cuanto in [(0.0, 1.0), (0.16, 0.8)]:
    poner(p, golpe_sordo(0.35, 110, 42, 0.09), en, cuanto)
    poner(p, carne(0.3, 900, 0.05), en, 0.5 * cuanto)
guardar("atropello_pisado", p, 0.9)
