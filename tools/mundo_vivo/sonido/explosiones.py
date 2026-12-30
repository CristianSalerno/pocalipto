"""Sonidos de la destrucción: explosiones, paredes que caen, casas que crujen y se derrumban, cohete, mecha y maza.
Todo es síntesis propia (numpy + scipy), nada de fuera. Semilla fija: sale siempre igual.
Uso: python3 tools/mundo_vivo/sonido/explosiones.py   -> assets/audio/sfx/*.wav"""
import numpy as np

import armas
import entorno
from armas import golpe, guardar
from entorno import HZ, modos, poner, ruido, t


def sembrar(n):
    entorno.azar = armas.azar = np.random.default_rng(n)
    return entorno.azar


def satura(x, k):
    return np.tanh(x / (np.abs(x).max() + 1e-9) * k)


def piedras(seg, cuantas, desde, azar, bajo=350, alto=3800):
    """Cascotes que caen: muchos al principio, cada vez menos."""
    y = np.zeros(int(seg * HZ))
    for _ in range(cuantas):
        d = min(desde + azar.exponential(seg * 0.22), seg - 0.2)
        f = np.exp(azar.uniform(np.log(bajo), np.log(alto)))
        g = golpe(0.12, f * 0.6, min(f * 2.0, 15000), azar.uniform(0.006, 0.03)) * azar.uniform(0.1, 1.0) ** 2
        poner(y, g, d)
        if azar.random() < 0.5:
            poner(y, g * 0.4, min(d + azar.uniform(0.05, 0.14), seg - 0.15))
    return y


def explosion(semilla, seg=3.6):
    azar = sembrar(semilla)
    x = t(seg)
    f = 34 + 62 * np.exp(-x / 0.07)
    bajo = np.sin(2 * np.pi * np.cumsum(f) / HZ) * np.exp(-x / 0.42)
    chasquido = golpe(seg, 900, 14000, 0.016)
    cuerpo = golpe(seg, 60, 900, 0.17)
    cola = ruido(seg, 30, 260) * np.exp(-x / 0.85) * (1 - np.exp(-x / 0.03))
    eco = np.zeros_like(x)
    for d, v in ((0.21, 0.3), (0.38, 0.2), (0.62, 0.12)):
        n = int(d * HZ)
        eco[n:] += (cuerpo + cola)[:-n] * v
    y = satura(bajo * 1.3 + chasquido * 0.9 + cuerpo * 1.4 + cola * 0.8 + eco, 2.6)
    return y + piedras(seg, 70, 0.35, azar) * 0.3


def lejos(semilla, seg=4.0):
    sembrar(semilla)
    x = t(seg)
    y = ruido(seg, 25, 170) * np.exp(-x / 0.9) * (1 - np.exp(-x / 0.05))
    return y + np.sin(2 * np.pi * 38 * x) * np.exp(-x / 0.5) * 0.5


def pared(semilla, seg=2.2):
    azar = sembrar(semilla)
    y = golpe(seg, 70, 700, 0.09) * 1.3 + golpe(seg, 300, 4000, 0.03) * 0.7
    return satura(y, 1.8) + piedras(seg, 60, 0.03, azar) * 0.8


def derrumbe(semilla, seg=7.0):
    azar = sembrar(semilla)
    x = t(seg)
    env = np.interp(x, [0, 0.5, 1.4, 3.0, 5.0, seg], [0.05, 0.6, 1.0, 0.45, 0.14, 0.0])
    temblor = 1 + 0.5 * np.interp(x, np.linspace(0, seg, 90), azar.uniform(-1, 1, 90))
    y = (ruido(seg, 28, 240) * 1.3 + ruido(seg, 200, 1500) * 0.45) * env * temblor
    for d in (0.35, 0.8, 1.15, 1.6, 2.1):
        poner(y, golpe(1.0, 35, 420, 0.16) * azar.uniform(2.0, 3.6), d)
    y = satura(y, 2.0)
    return y + piedras(seg, 260, 0.4, azar) * 0.5


def crujido(semilla, seg=1.7):
    azar = sembrar(semilla)
    y = np.zeros(int(seg * HZ))
    d = 0.0
    while d < seg - 0.35:
        base = azar.uniform(130, 420)
        poner(y, modos(0.3, base, (1, 1.71, 2.6, 3.9), 0.03, 0.7) * azar.uniform(0.2, 1.0) + golpe(0.3, 600, 5000, 0.006) * 0.5, d)
        d += azar.exponential(0.07) + 0.012
    x = t(seg)
    return y + ruido(seg, 40, 160) * np.linspace(0.1, 0.8, len(x)) * 0.6


def cohete_sale(seg=1.3):
    sembrar(601)
    x = t(seg)
    soplo = ruido(seg, 180, 7000) * (np.exp(-x / 0.24) + 0.25 * np.exp(-x / 0.7))
    return satura(soplo + golpe(seg, 40, 380, 0.09) * 2.0 + golpe(seg, 2000, 14000, 0.008), 2.0)


def bucle(seg, bajo, alto, aleteo):
    c = int(0.15 * HZ)
    y = ruido(seg + 0.15, bajo, alto)
    x = np.arange(len(y)) / HZ
    y = y * (1 + 0.35 * np.sin(2 * np.pi * aleteo * x))
    r = np.linspace(0, 1, c)
    return np.concatenate([y[:c] * np.sqrt(r) + y[-c:] * np.sqrt(1 - r), y[c:-c]])


def maza(semilla, seg=0.9):
    azar = sembrar(semilla)
    y = golpe(seg, 80, 900, 0.04) * 1.5 + golpe(seg, 1500, 8000, 0.006)
    y = y + modos(seg, 610, (1, 2.7, 5.1), 0.05, 0.6) * 0.25
    return y + piedras(seg, 16, 0.05, azar) * 0.6


def rebota():
    sembrar(640)
    return modos(0.35, 880, (1, 1.9, 3.1, 4.6), 0.035, 0.7) + golpe(0.35, 700, 6000, 0.008)


def pip():
    """El reloj de la carga: un pitido corto y barato, de parlantito de radio soviética."""
    t = np.arange(int(HZ * 0.13)) / HZ
    x = np.sin(2 * np.pi * 1870 * t) + 0.35 * np.sign(np.sin(2 * np.pi * 1870 * t)) + 0.2 * np.sin(2 * np.pi * 3740 * t)
    return x * np.minimum(1, t / 0.002) * np.exp(-np.maximum(0, t - 0.05) * 60)


def anilla():
    sembrar(641)
    y = np.zeros(int(0.5 * HZ))
    poner(y, modos(0.3, 2300, (1, 1.6, 2.7), 0.02, 0.7), 0.0)
    poner(y, modos(0.3, 3100, (1, 1.5, 2.2), 0.05, 0.7) * 0.6, 0.13)
    return y


if __name__ == "__main__":
    for i in range(3):
        guardar("explosion_%d" % (i + 1), explosion(501 + i), 0.97)
        guardar("pared_cae_%d" % (i + 1), pared(521 + i), 0.9)
    for i in range(2):
        guardar("explosion_lejos_%d" % (i + 1), lejos(511 + i), 0.8)
        guardar("derrumbe_%d" % (i + 1), derrumbe(531 + i), 0.97)
        guardar("casa_cruje_%d" % (i + 1), crujido(541 + i), 0.85)
        guardar("maza_%d" % (i + 1), maza(551 + i), 0.9)
    guardar("cohete_sale_1", cohete_sale(), 0.95)
    guardar("granada_rebota", rebota(), 0.7)
    guardar("granada_anilla", anilla(), 0.6)
    guardar("carga_pip", pip(), 0.5)
    sembrar(620)
    # (los bucles no llevan apagado al final)
    import os
    import soundfile
    for nombre, x in (("cohete_vuela", bucle(1.6, 200, 3500, 23)), ("mecha", bucle(1.2, 2600, 12000, 31))):
        soundfile.write(os.path.join(armas.SALIDA, nombre + ".wav"), x / np.abs(x).max() * 0.7, HZ, "PCM_16")
