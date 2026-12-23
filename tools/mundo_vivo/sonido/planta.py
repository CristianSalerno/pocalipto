"""Sonidos de la planta nuclear (MS-10): sirena, torno, cadenas, tapa, generador, zumbido del reactor, vapor, fusibles.
Todo síntesis propia, nada de fuera. Uso: python3 tools/mundo_vivo/sonido/planta.py -> assets/audio/mundo/planta/*.ogg"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import entorno as E
from entorno import HZ, bucle, chirrido, filtro, guardar, joroba, lejos, lento, modos, poner, ruido, t

E.azar = np.random.default_rng(1986)
azar = E.azar
E.SALIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "assets", "audio", "mundo", "planta")
os.makedirs(E.SALIDA, exist_ok=True)


def fase(f):
    return 2 * np.pi * np.cumsum(f) / HZ


def sirena():
    """Sirena de motor: dos coronas de agujeros que cortan el aire; sube, se queda y vuelve a caer. Da la vuelta sola."""
    s = 9.0
    a = t(s)
    f = 215 + 205 * (0.5 - 0.5 * np.cos(2 * np.pi * a / s)) ** 0.65
    x = np.zeros(len(a))
    for vuelta, k in ((1.0, 1.0), (1.2, 0.7)):
        p = np.sin(fase(f * vuelta))
        x += k * (np.tanh(p * 3.2) + 0.25 * np.sin(2 * fase(f * vuelta)))
    x *= 0.75 + 0.25 * np.sin(2 * np.pi * 6.1 * a)
    x = filtro(x, 260, 3300) + ruido(s, 400, 2200) * 0.05
    guardar("sirena", bucle(lejos(x, 3000, 1.6, 0.35)[:len(a)], 0.6), suave=False, rms=0.2)


def torno():
    for i in range(1, 6):  # el trinquete: diente de acero que cae
        x = modos(0.5, azar.uniform(310, 380), (1, 1.63, 2.7, 4.1, 6.6), 0.055, 0.5) + ruido(0.5, 80, 900) * np.exp(-t(0.5) * 45) * 0.6
        poner(x, modos(0.3, 820, (1, 1.8, 2.9), 0.02), 0.05, 0.4)
        guardar("trinquete_%d" % i, x, 0.75)
    for i in range(1, 4):  # el eje sin aceite
        s = azar.uniform(0.9, 1.3)
        x = chirrido(s, azar.uniform(260, 330), azar.uniform(430, 560)) + ruido(s, 60, 260) * joroba(s, 0.2, 0.5) * 0.35
        guardar("eje_%d" % i, x, 0.6)
    s = 5.0  # la cadena que corre
    x = np.zeros(int(s * HZ))
    en = 0.0
    while en < s - 0.2:
        poner(x, modos(0.16, azar.uniform(480, 760), (1, 1.5, 2.6, 3.9), 0.03, 0.6), en, azar.uniform(0.3, 1))
        en += azar.uniform(0.07, 0.12)
    guardar("cadena", bucle(x + ruido(s, 50, 300) * 0.12, 0.4), suave=False, rms=0.12)


def tapa():
    s = 7.0  # ciento cincuenta toneladas que asientan
    x = ruido(s, 22, 110) * np.exp(-t(s) * 1.1) * 1.3
    x += modos(s, 41, (1, 1.52, 2.27, 3.1, 4.6, 6.2), 1.5, 0.7) * 0.9
    x += ruido(s, 200, 2600) * np.exp(-t(s) * 7) * 0.7
    poner(x, ruido(3.0, 500, 5000) * joroba(3.0, 0.3, 2.4), 0.25, 0.16)
    for _ in range(40):
        poner(x, modos(0.2, azar.uniform(300, 1400), (1, 1.7, 2.6), 0.02), azar.uniform(0.2, 2.6), azar.uniform(0.02, 0.12))
    guardar("tapa_cierra", x, 0.95)


def maquinas():
    s = 6.0  # el diésel: cuatro golpes por vuelta, casi parejos
    x = np.zeros(int(s * HZ))
    paso, n = 1 / 13.0, int(s * 13)
    for i in range(n):
        g = ruido(0.12, 45, 300) * np.exp(-t(0.12) * 48) + modos(0.12, 68, (1, 2.1, 3.3), 0.03) * 0.8 + ruido(0.12, 900, 3800) * np.exp(-t(0.12) * 150) * 0.22
        poner(x, g, i * paso, 1.0 if i % 4 == 0 else azar.uniform(0.6, 0.8))
    guardar("generador", bucle(x + ruido(s, 60, 700) * 0.1, 6 / 13), suave=False, rms=0.16)
    s = 3.4  # el arranque: tose, tose y prende
    x = np.zeros(int(s * HZ))
    en, paso = 0.05, 0.26
    while en < s - 0.2:
        poner(x, ruido(0.18, 45, 420) * np.exp(-t(0.18) * 34) + ruido(0.18, 900, 3000) * np.exp(-t(0.18) * 90) * 0.2, en, azar.uniform(0.5, 1))
        en += paso
        paso = max(1 / 13.0, paso * azar.uniform(0.82, 0.96))
    guardar("arranque", x, 0.85)
    s = 12.0  # el reactor: un zumbido hondo que late
    a = t(s)
    x = sum(np.sin(2 * np.pi * f * a + azar.random() * 6) * k for f, k in ((50, 1), (50.5, 0.8), (75, 0.45), (100, 0.5), (151, 0.28), (302, 0.07)))
    x = x * (0.7 + 0.3 * np.sin(2 * np.pi * a / 3)) + ruido(s, 30, 160) * 0.35 + ruido(s, 1800, 6000) * 0.05 * lento(s, 0.3)
    guardar("reactor", bucle(x, 1.0), suave=False, rms=0.15)
    s = 5.0
    guardar("vapor", bucle(ruido(s, 1100, 9000) * (0.75 + 0.25 * lento(s, 0.12)) + ruido(s, 250, 900) * 0.3, 0.5), suave=False, rms=0.11)


def electrico():
    s = 1.6  # la palanca grande y los relés que van cayendo
    x = modos(s, 210, (1, 1.7, 2.8, 4.4), 0.09, 0.5) + ruido(s, 60, 700) * np.exp(-t(s) * 30)
    for k in range(9):
        poner(x, ruido(0.03, 1200, 6500) * np.exp(-t(0.03) * 260), 0.25 + k * 0.09 + azar.uniform(0, 0.03), 0.5)
    guardar("palanca", x, 0.85)
    for i in range(1, 4):
        s = 0.5
        x = ruido(s, 1500, 9000) * np.exp(-t(s) * 60) * 0.7
        poner(x, modos(0.2, 640, (1, 1.9, 3.1), 0.03), 0.02, 0.8)
        chispa = np.sign(np.sin(2 * np.pi * 100 * t(0.25))) * ruido(0.25, 1800, 9000) * np.exp(-t(0.25) * 14)
        poner(x, chispa, 0.08, 0.5)
        guardar("fusible_%d" % i, x, 0.7)
    s = 2.0  # el pitido del altavoz antes de mentir: tres notas de carillón gastado
    x = np.zeros(int(s * HZ))
    for k, f in enumerate((523, 659, 392)):
        poner(x, modos(1.1, f, (1, 2.01, 3.02), 0.4, 1.6), 0.05 + k * 0.42)
    guardar("carillon", np.tanh(filtro(x, 380, 3000) * 1.6), 0.6)
    s = 1.0
    x = np.sign(np.sin(2 * np.pi * 440 * t(s))) * (t(s) % 0.5 < 0.25)
    guardar("alarma", filtro(x, 380, 3500), 0.5)
    s = 0.7  # negado: el zumbador de "vuelva mañana"
    guardar("negado", filtro(np.sign(np.sin(2 * np.pi * 118 * t(s))), 110, 1800) * joroba(s, 0.01, 0.05), 0.6)
    s = 1.8  # se rompen los sellos del traje, cierre y resuello
    x = np.zeros(int(s * HZ))
    for k in range(60):
        poner(x, ruido(0.012, 1800, 9000) * np.exp(-t(0.012) * 400), 0.1 + k * 0.012, 0.5)
    poner(x, ruido(0.7, 300, 1800) * joroba(0.7, 0.3, 0.35), 1.0, 0.4)
    guardar("traje", x, 0.6)
    for i in range(1, 3):  # respirar por el filtro
        s = 3.6
        x = np.zeros(int(s * HZ))
        poner(x, ruido(1.3, 500, 1900) * joroba(1.3, 0.5, 0.5), 0.1, 0.7)
        poner(x, ruido(1.5, 180, 900) * joroba(1.5, 0.3, 1.0), 1.8, 1.0)
        guardar("respira_%d" % i, x, 0.5)


for f in (sirena, torno, tapa, maquinas, electrico):
    f()
print(sorted(os.listdir(E.SALIDA)))
