"""Sonidos de las armas: el tiro, el clic en vacío, el cargador, la corredera y el casquillo al caer.
Todo es síntesis propia (numpy + scipy), nada de fuera. Semilla fija: sale siempre igual.
Uso: python3 tools/mundo_vivo/sonido/armas.py   -> assets/audio/sfx/*.wav  (necesita soundfile)"""
import os

import numpy as np
import soundfile
from scipy.signal import butter, fftconvolve, sosfilt

import entorno
from entorno import HZ, modos, poner, ruido, t

entorno.azar = azar = np.random.default_rng(45)
SALIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "assets", "audio", "sfx")


def guardar(nombre, x, pico):
    x = x.copy()
    n = int(0.02 * HZ)
    x[-n:] *= np.linspace(1, 0, n)
    soundfile.write(os.path.join(SALIDA, nombre + ".wav"), x / np.abs(x).max() * pico, HZ, "PCM_16")


def golpe(seg, bajo, alto, caida):
    return ruido(seg, bajo, alto) * np.exp(-t(seg) / caida)


def clic(base, caida=0.012, cuerpo=0.5):
    """Pieza de acero que encaja: un chasquido y el metal que apenas canta."""
    x = golpe(0.12, 1500, 9000, 0.0035) * 0.5
    return x + modos(0.12, base, (1, 1.63, 2.41, 3.3), caida, 0.7) * cuerpo


def tiro():
    seg = 1.5
    a = t(seg)
    # El estallido: arranca de golpe, con todo el espectro, y se apaga en centésimas
    x = golpe(seg, 500, 14000, 0.011) * 1.5 + golpe(seg, 180, 2600, 0.04) * 1.1
    # El golpe en el pecho: un grave que cae de tono
    f = 58 + 130 * np.exp(-a / 0.018)
    x += np.sin(2 * np.pi * np.cumsum(f) / HZ) * np.exp(-a / 0.06) * 2.4
    x *= np.minimum(1, a / 0.0004)
    x = np.tanh(x * 1.5 * azar.uniform(0.92, 1.08))
    # La corredera que va y vuelve, casi tapada
    poner(x, clic(1900 * azar.uniform(0.95, 1.05)), 0.045, 0.12)
    poner(x, clic(1450 * azar.uniform(0.95, 1.05)), 0.085, 0.14)
    # El eco de la calle: rebotes sueltos en las casas y una cola que pierde agudos
    r = np.zeros(int(1.3 * HZ))
    for en in np.sort(azar.uniform(0.03, 0.4, 9)):
        r[int(en * HZ)] += azar.choice([-1, 1]) * 0.35 * np.exp(-en / 0.16)
    n = len(r)
    r += azar.standard_normal(n) * np.exp(-np.arange(n) / HZ / 0.22) * 0.011
    eco = sosfilt(butter(2, 2300, "low", fs=HZ, output="sos"), fftconvolve(x, r)[:len(x)])
    return x + eco * 0.6


def casquillo():
    """Latón contra el asfalto: tintinea, rebota cada vez más seguido y rueda un poco."""
    x = np.zeros(int(0.75 * HZ))
    base = azar.uniform(3900, 4700)
    en, salto, fuerza = 0.0, azar.uniform(0.13, 0.19), 1.0
    while salto > 0.012:
        poner(x, modos(0.2, base * azar.uniform(0.97, 1.03), (1, 1.52, 2.27, 2.9), 0.035, 0.6)
              + golpe(0.2, 2500, 12000, 0.002) * 0.5, en, fuerza)
        en += salto
        salto *= azar.uniform(0.5, 0.64)
        fuerza *= 0.55
    return x


def vacio():
    x = np.zeros(int(0.18 * HZ))
    poner(x, clic(2300, 0.008, 0.35), 0.0, 0.45)
    poner(x, clic(1700, 0.010, 0.5), 0.028)
    return x


def cargador_sale():
    x = np.zeros(int(0.42 * HZ))
    poner(x, clic(2100, 0.01), 0.0, 0.7)
    roce = ruido(0.17, 1100, 5200) * np.sin(np.linspace(0, np.pi, int(0.17 * HZ))) ** 2
    poner(x, roce, 0.04, 0.16)
    poner(x, golpe(0.12, 250, 1300, 0.018), 0.2, 0.25)
    return x


def cargador_entra():
    x = np.zeros(int(0.42 * HZ))
    roce = ruido(0.13, 900, 4600) * np.linspace(0, 1, int(0.13 * HZ)) ** 2
    poner(x, roce, 0.0, 0.16)
    poner(x, golpe(0.15, 160, 1100, 0.022), 0.13, 0.6)
    poner(x, clic(1500, 0.014), 0.13)
    return x


def corredera():
    x = np.zeros(int(0.45 * HZ))
    poner(x, ruido(0.09, 1500, 7000) * np.linspace(0.2, 1, int(0.09 * HZ)), 0.0, 0.15)
    poner(x, clic(1750, 0.012), 0.09, 0.6)
    poner(x, golpe(0.15, 220, 1600, 0.018), 0.21, 0.55)
    poner(x, clic(1250, 0.02, 0.7), 0.21)
    return x


if __name__ == "__main__":
    for i in range(1, 5):
        guardar("pistola_tiro_%d" % i, tiro(), 0.95)
        guardar("casquillo_%d" % i, casquillo(), 0.5)
    guardar("pistola_vacio", vacio(), 0.5)
    guardar("pistola_cargador_sale", cargador_sale(), 0.55)
    guardar("pistola_cargador_entra", cargador_entra(), 0.6)
    guardar("pistola_corredera", corredera(), 0.65)
