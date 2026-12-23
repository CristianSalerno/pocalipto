"""Sonidos de las tiendas, la comida y las curas (MS-05). Síntesis propia, con las herramientas de sonidos.py.
Uso: python3 tools/muebles/sonidos_tiendas.py   -> assets/audio/sfx/tienda_*.wav"""
import os
import sys

import numpy as np
import soundfile

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "mundo_vivo", "sonido"))
sys.dont_write_bytecode = True
from entorno import HZ, filtro, joroba, lento, modos, ruido, t  # noqa: E402

SALIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio", "sfx")
az = np.random.default_rng(1963)
CHAPA = (1, 1.47, 2.09, 2.56, 3.39, 4.4, 5.6)


def guardar(nombre, x, pico=0.8, cierra=True):
    x = np.asarray(x, dtype=float)
    x = x / (np.max(np.abs(x)) + 1e-9) * pico
    if cierra:
        n = min(len(x) // 8, 300)
        x[-n:] *= np.linspace(1, 0, n)
    soundfile.write(os.path.join(SALIDA, "tienda_%s.wav" % nombre), x, HZ, subtype="PCM_16")


def vacio(s):
    return np.zeros(int(HZ * s))


def mete(y, x, s, v=1.0):
    i = int(s * HZ)
    n = min(len(x), len(y) - i)
    if n > 0:
        y[i:i + n] += x[:n] * v


def toque(s, f, caida, bajo, alto, soplo=1.0, r=CHAPA):
    return modos(s, f, r, caida) + ruido(s, bajo, alto) * np.exp(-t(s) / (caida * 0.35)) * soplo


def tubo(f, s, cur, aspero=0.3):
    """Voz o tripa: una sierra con tono que se mueve, por filtros."""
    fase = np.cumsum(f) / HZ
    g = (fase % 1.0) * 2 - 1
    y = sum(filtro(g, lo, hi) * w for lo, hi, w in cur)
    return y + aspero * ruido(s, cur[0][0], cur[-1][1]) * (0.4 + 0.6 * lento(s, 0.05))


# persiana: listones que pasan uno tras otro por la guía, y el golpe del tope
y = vacio(1.9)
pos = 0.0
for i in range(46):
    mete(y, toque(0.16, 210 * az.uniform(0.85, 1.2), 0.03, 700, 6500, 1.1), pos, az.uniform(0.5, 1.0) * (0.6 + 0.4 * i / 46))
    pos += 0.045 * az.uniform(0.6, 1.1) * (1.15 - i / 75)
y += filtro(ruido(1.9, 300, 3000), 300, 3000) * joroba(1.9, 0.2, 0.4) * 0.25
mete(y, toque(0.45, 120, 0.12, 100, 3500, 1.4), 1.4, 2.2)
guardar("persiana", y, 0.85)

# alarma: timbre eléctrico viejo que se ahoga (bucle de 2 s exactos)
a = t(2.0)
camp = sum(np.sin(2 * np.pi * f * a) / (k + 1) for k, f in enumerate((1180.0, 2790.0, 4410.0, 5230.5)))
mart = 0.35 + 0.65 * np.exp(-((a * 22) % 1.0) * 3.2)
ahogo = 0.72 + 0.28 * np.sin(2 * np.pi * 0.5 * a) + 0.1 * np.sin(2 * np.pi * 3 * a)
guardar("alarma", camp * mart * ahogo + 0.12 * np.sin(2 * np.pi * 100 * a), 0.6, False)

# puerta de la cámara: palanca, goma que se despega, y peso
y = vacio(1.5)
mete(y, toque(0.3, 340, 0.07, 500, 5000), 0.0, 0.9)
mete(y, ruido(0.6, 200, 2600) * joroba(0.6, 0.06, 0.45), 0.16, 0.8)
mete(y, toque(0.7, 62, 0.25, 40, 700, 1.0), 0.75, 1.5)
guardar("camara", y)

# masticar
y = vacio(1.4)
for i in range(5):
    s = 0.18
    mete(y, ruido(s, 250, 2600) * joroba(s, 0.03, 0.12) * (0.5 + 0.5 * lento(s, 0.012)), 0.06 + i * 0.26 * az.uniform(0.95, 1.05), az.uniform(0.6, 1))
guardar("comer", y, 0.6)

# crujiente: muchas roturas pequeñas en cada mordisco
y = vacio(1.4)
for i in range(4):
    for k in range(26):
        mete(y, ruido(0.02, 1200, 9000) * np.exp(-t(0.02) / 0.003), 0.05 + i * 0.32 + az.exponential(0.035), az.uniform(0.2, 1) * (1.2 if i == 0 else 0.7))
guardar("crujiente", y, 0.65)

# beber: tragos (gota que sube de tono en la garganta)
y = vacio(1.6)
for i in range(5):
    s = 0.15
    f = np.linspace(170, 420 * az.uniform(0.9, 1.1), int(HZ * s))
    mete(y, np.sin(2 * np.pi * np.cumsum(f) / HZ) * joroba(s, 0.03, 0.09), 0.1 + i * 0.28, 0.9)
    mete(y, ruido(0.12, 300, 1600) * joroba(0.12, 0.03, 0.08), 0.03 + i * 0.28, 0.35)
guardar("beber", y, 0.6)

# abrelatas: mordisco, vueltas con diente, tapa
y = vacio(1.3)
mete(y, toque(0.15, 900, 0.03, 1500, 8000), 0.0, 1.0)
for i in range(9):
    mete(y, toque(0.12, 620 + 30 * (i % 3), 0.025, 1200, 7000, 1.4), 0.16 + i * 0.09, 0.5)
mete(y, toque(0.3, 700, 0.1, 900, 7000, 0.6), 1.0, 0.9)
guardar("abrelatas", y, 0.6)

# fritura
s = 3.3
y = ruido(s, 1800, 9500) * (0.35 + 0.65 * lento(s, 0.08)) * 0.5
for i in range(120):
    mete(y, ruido(0.012, 2000, 11000) * np.exp(-t(0.012) / 0.002), az.uniform(0, s - 0.1), az.uniform(0.3, 1.6))
guardar("fritura", y * joroba(s, 0.35, 0.7), 0.6)

# eructo
s = 1.0
f = 74 + 26 * lento(s, 0.16) - 18 * t(s)
guardar("eructo", tubo(f, s, ((130, 480, 1.0), (500, 1050, 0.7), (1100, 2000, 0.2)), 0.12) * joroba(s, 0.05, 0.45) * (0.55 + 0.45 * lento(s, 0.03)), 0.85)

# tripas: burbujas graves que suben y bajan
s = 1.8
y = vacio(s)
for i in range(16):
    d = az.uniform(0.07, 0.2)
    f0 = az.uniform(70, 190)
    f = np.linspace(f0, f0 * az.uniform(1.2, 2.2), int(HZ * d))
    mete(y, np.sin(2 * np.pi * np.cumsum(f) / HZ) * joroba(d, d * 0.3, d * 0.6), az.uniform(0, s - 0.25), az.uniform(0.4, 1))
guardar("tripas", y, 0.75)

# vómito: arcada y salpicadura
s = 1.7
f = np.interp(t(s), (0, 0.25, 0.7, 1.7), (95, 170, 120, 80)) * (1 + 0.1 * (lento(s, 0.04) - 0.5))
y = tubo(f, s, ((250, 750, 1.0), (800, 1700, 0.8), (1800, 3000, 0.3)), 0.35) * np.interp(t(s), (0, 0.1, 0.55, 0.8, 1.7), (0, 1, 0.8, 0.1, 0))
mete(y, ruido(0.9, 350, 4200) * joroba(0.9, 0.05, 0.6) * (0.3 + 0.7 * lento(0.9, 0.02)), 0.5, 0.8)
guardar("vomito", y, 0.7)

# pastillas: sonajero y trago
y = vacio(1.2)
for i in range(16):
    mete(y, modos(0.05, az.uniform(1900, 3400), (1, 2.7, 4.1), 0.006), az.uniform(0, 0.45), az.uniform(0.3, 1))
f = np.linspace(180, 430, int(HZ * 0.15))
mete(y, np.sin(2 * np.pi * np.cumsum(f) / HZ) * joroba(0.15, 0.03, 0.09), 0.85, 0.8)
guardar("pastillas", y, 0.6)

# jeringa: chasquidos con la uña, pinchazo, émbolo
y = vacio(1.1)
for s0 in (0.0, 0.13):
    mete(y, modos(0.06, 2400, (1, 2.32, 4.2), 0.008), s0, 0.8)
mete(y, ruido(0.05, 900, 7000) * np.exp(-t(0.05) / 0.01), 0.42, 1.2)
mete(y, ruido(0.4, 1500, 6000) * joroba(0.4, 0.05, 0.2), 0.48, 0.45)
guardar("jeringa", y, 0.6)

# vendar: tela que da vueltas y un desgarro
y = vacio(1.6)
for i in range(4):
    mete(y, ruido(0.3, 700, 5200) * joroba(0.3, 0.1, 0.18), i * 0.3, 0.5)
des = ruido(0.28, 1000, 9000) * (np.sign(np.sin(2 * np.pi * 95 * t(0.28))) * 0.4 + 0.6)
mete(y, des, 1.25, 1.0)
guardar("vendar", y, 0.6)

# escozor: siseo entre dientes
s = 1.0
guardar("escozor", ruido(s, 3200, 9500) * joroba(s, 0.08, 0.5) + 0.25 * ruido(s, 500, 1500) * joroba(s, 0.05, 0.3), 0.55)
print("LISTO")
