"""Sonidos del mar (MS-09): rompiente, oleaje, gaviotas, boya, bocina del puerto, casco, caña. Síntesis propia.
Uso: python3 tools/mundo_vivo/sonido/mar.py   -> assets/audio/mundo/mar/*.ogg"""
import os

import numpy as np

import entorno as E
from entorno import HZ, bucle, filtro, guardar, joroba, lejos, lento, modos, poner, ruido, t

E.azar = np.random.default_rng(909)
azar = E.azar
E.SALIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "assets", "audio", "mar")
os.makedirs(E.SALIDA, exist_ok=True)


def rompiente():
    """La ola que llega, rompe y se retira por la arena."""
    s = 30.0
    canales = []
    llegadas = np.cumsum(azar.uniform(4.2, 7.0, 5)) - 4.0
    for c in range(2):
        x = ruido(s, 60, 420) * 0.16 * (0.6 + 0.4 * lento(s, 2.5))
        for en in llegadas:
            d = 6.0
            fuerte = azar.uniform(0.7, 1.0)
            golpe = ruido(d, 70, 1300) * joroba(d, 1.7, 3.6) ** 1.6
            espuma = ruido(d, 1200, 8000) * joroba(d, 2.4, 3.2) ** 1.4 * 0.5 * (0.6 + 0.4 * lento(d, 0.05))
            resaca = ruido(d, 2500, 9500) * joroba(d, 4.2, 1.6) ** 2 * 0.2 * lento(d, 0.02)
            y = (golpe + espuma + resaca) * fuerte
            k = min(len(y), len(x) - int((en + c * 0.05) * HZ))
            if k > 0:
                poner(x, y[:k] * np.minimum(1, np.linspace(k / HZ / 1.0, 0, k)), en + c * 0.05, 0.75)
        canales.append(x)
    guardar("rompiente", bucle(np.stack(canales, axis=1), 1.5), suave=False, rms=0.1)


def mar_adentro():
    s = 24.0
    canales = []
    for _ in range(2):
        x = ruido(s, 40, 260) * (0.35 + 0.65 * lento(s, 2.2)) + ruido(s, 400, 2600) * 0.16 * lento(s, 0.8) ** 2
        canales.append(x)
    guardar("mar_adentro", bucle(np.stack(canales, axis=1), 1.5), suave=False, rms=0.08)


def casco():
    """El agua que golpea debajo de los tablones y de los cascos amarrados."""
    s = 16.0
    x = ruido(s, 200, 900) * 0.03
    en = 0.4
    while en < s - 1.2:
        d = azar.uniform(0.3, 0.6)
        poner(x, ruido(d, 120, 900) * joroba(d, 0.03, d * 0.9) + modos(d, azar.uniform(90, 140), (1, 1.6, 2.4), 0.08, 0.6) * 0.5, en, azar.uniform(0.3, 0.8))
        for _ in range(azar.integers(1, 5)):
            a = t(0.08)
            poner(x, np.sin(2 * np.pi * azar.uniform(300, 800) * a * (1 + 3 * a)) * np.exp(-a * 50), en + azar.uniform(0.1, 0.6), azar.uniform(0.2, 0.7))
        en += azar.uniform(0.7, 1.9)
    guardar("casco", bucle(x), suave=False, rms=0.07)


def grito(d, f0, f1, aspero=0.25):
    a = t(d)
    k = a / d
    f = f0 + (f1 - f0) * np.sin(np.pi * np.clip(k * 1.15, 0, 1)) ** 0.7
    f *= 1 + 0.012 * np.sin(2 * np.pi * 38 * a)
    fase = 2 * np.pi * np.cumsum(f) / HZ
    y = np.sin(fase) + 0.55 * np.sin(2 * fase + 0.4) + 0.4 * np.sin(3 * fase) + 0.18 * np.sin(4 * fase)
    y = np.tanh(y * 1.4) + aspero * ruido(d, 1500, 5000) * 0.4
    return filtro(y, 600, 6500) * joroba(d, 0.03, d * 0.45)


def gaviotas():
    for i in range(1, 6):
        x = np.zeros(int(2.8 * HZ))
        en = 0.02
        if i <= 3:  # llamada larga: un quejido y luego carcajadas cada vez más cortas
            poner(x, grito(0.55, 820, 1250 + 60 * i), en, 0.8)
            en += 0.62
            for k in range(3 + i):
                d = 0.24 - 0.012 * k
                poner(x, grito(d, 900 + 20 * i, 1420 - 25 * k), en, 0.75 - 0.07 * k)
                en += d + 0.05
        else:
            poner(x, grito(0.4 + 0.1 * (i - 4), 1000, 1550), en, 0.8)
            poner(x, grito(0.3, 950, 1350), en + 0.7, 0.55)
        guardar("gaviota_%d" % i, x + lejos(x, 3000, 1.2, 0.18)[:len(x)], 0.55)
    for i in range(1, 3):  # aleteo al salir volando
        x = np.zeros(int(1.4 * HZ))
        for k in range(9):
            poner(x, ruido(0.1, 250, 2600) * joroba(0.1, 0.03, 0.06), 0.02 + k * 0.125, 0.9 * 0.86 ** k)
        guardar("aleteo_%d" % i, x, 0.5)


def boya():
    """Campana de la boya que mueve la ola."""
    for i in range(1, 4):
        x = np.zeros(int(4.5 * HZ))
        for en, v in ((0.02, 1.0), (azar.uniform(0.6, 1.1), 0.55), (azar.uniform(1.6, 2.2), 0.3)):
            poner(x, modos(2.4, 410 + 6 * i, (1, 1.51, 2.01, 2.66, 3.2, 4.4), 0.9, 0.7), en, v)
        guardar("boya_%d" % i, x + lejos(x, 2200, 2.0, 0.25)[:len(x)], 0.5)


def bocina():
    """La bocina de niebla del faro: dos notas graves y larguísimas."""
    s = 5.5
    a = t(s)
    y = np.zeros(len(a))
    for f, v in ((92, 1.0), (138.6, 0.7)):
        fase = 2 * np.pi * np.cumsum(f * (1 - 0.05 * np.clip((a - 3.3) / 1.2, 0, 1))) / HZ
        y += v * np.tanh(2.2 * (np.sin(fase) + 0.4 * np.sin(2 * fase)))
    y = filtro(y, 60, 900) * joroba(s, 0.35, 1.6)
    guardar("bocina_faro", y + lejos(y, 700, 3.0, 0.5)[:len(y)], 0.6)


def grua():
    for i in range(1, 4):
        x = E.chirrido(2.6, 170 + 40 * i, 260 + 50 * i) * 0.5 + modos(2.6, 66 + 5 * i, (1, 1.7, 2.9, 4.6), 0.8, 0.6) * 0.4
        guardar("grua_%d" % i, x + lejos(x, 1200, 2.4, 0.5)[:len(x)], 0.4)


def pesca():
    s = 1.0
    a = t(s)
    x = ruido(s, 900, 6000) * joroba(s, 0.08, 0.25) * 0.4
    for k in range(26):  # el carrete suelta hilo
        poner(x, modos(0.03, 1900, (1, 1.9, 3.1), 0.01, 1.0), 0.16 + k * 0.025, 0.35 * (1 - k / 30))
    guardar("cana_tirar", x, 0.5)
    x = np.zeros(int(1.6 * HZ))
    for k in range(34):
        poner(x, modos(0.04, 1300 + 12 * k, (1, 1.7, 2.8), 0.014, 0.9), 0.02 + k * 0.045, 0.5)
    guardar("cana_recoger", x, 0.45)
    x = np.zeros(int(0.7 * HZ))
    for k in range(3):
        b = t(0.14)
        poner(x, np.sin(2 * np.pi * (420 + 120 * k) * b * (1 + 5 * b)) * np.exp(-b * 30), 0.02 + 0.13 * k, 0.8)
    guardar("pique", x, 0.6)


def salir_del_agua():
    x = ruido(1.6, 300, 3800) * joroba(1.6, 0.12, 1.2) * 0.7
    for _ in range(26):
        b = t(0.09)
        poner(x, np.sin(2 * np.pi * azar.uniform(600, 1700) * b * (1 + 3 * b)) * np.exp(-b * 55), 0.3 + azar.exponential(0.35) % 1.1, azar.uniform(0.2, 0.7))
    guardar("salir", x, 0.55)
    for i in range(1, 4):  # una brazada
        d = 0.9
        x = ruido(d, 200, 1900) * joroba(d, 0.16, 0.6) * 0.8 + ruido(d, 1800, 6000) * joroba(d, 0.05, 0.3) * 0.25
        guardar("brazada_%d" % i, x, 0.4)


if __name__ == "__main__":
    for f in (rompiente, mar_adentro, casco, gaviotas, boya, bocina, grua, pesca, salir_del_agua):
        f()
        print(f.__name__)
