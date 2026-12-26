"""Sonidos de las averías de los vehículos (VH-08), sintetizados aquí: nada de fuera.
Uso: python3 tools/sonidos/averias.py   -> assets/audio/sfx/*.wav"""
import os
import wave

import numpy as np

HZ = 44100
SALIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio", "sfx")
azar = np.random.default_rng(88)


def t(seg):
    return np.arange(int(HZ * seg)) / HZ


def filtro(x, bajo, alto):
    f = np.fft.rfftfreq(len(x), 1 / HZ)
    g = 1 / (1 + (bajo / np.maximum(f, 1e-3)) ** 4) / (1 + (f / alto) ** 4)
    return np.fft.irfft(np.fft.rfft(x) * g, len(x))


def ruido(seg, bajo, alto):
    x = filtro(azar.standard_normal(int(HZ * seg)), bajo, alto)
    return x / np.abs(x).max()


def guardar(nombre, x, pico):
    x = x / np.abs(x).max() * pico
    with wave.open(os.path.join(SALIDA, nombre + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(HZ)
        w.writeframes((x * 32767).astype("<i2").tobytes())


def clic(x, cuando, hz, dura, vol):
    """Un golpecito de metal en el segundo `cuando`."""
    k = int(cuando * HZ)
    s = np.arange(min(len(x) - k, int(dura * 8 * HZ))) / HZ
    for n, v in ((1.0, 1.0), (2.31, 0.5), (3.87, 0.3)):
        x[k:k + len(s)] += np.sin(2 * np.pi * hz * n * s) * np.exp(-s / dura) * vol * v


# Frenos gastados: hierro contra hierro. Chillido que tiembla + raspado. 2 s, bucle perfecto
a = t(2.0)
temblor = 14 * np.sin(2 * np.pi * 3 * a) + 9 * np.sin(2 * np.pi * 7 * a)
fase = 2 * np.pi * np.cumsum(1740 + temblor) / HZ
fase *= 2 * np.pi * round(fase[-1] / (2 * np.pi)) / fase[-1]
chilla = np.sin(fase) + 0.45 * np.sin(2 * fase + 0.6) + 0.2 * np.sin(3 * fase)
chilla *= 0.75 + 0.25 * np.sin(2 * np.pi * 11 * a)
guardar("freno_gastado", np.tanh(chilla * 0.9) * 0.55 + ruido(2.0, 700, 5200) * 0.8, 0.6)

# Cadena que se sale: tres saltos en los dientes, el latigazo y los eslabones contra el piso
x = np.zeros(int(HZ * 1.1))
for i, c in enumerate((0.0, 0.07, 0.13)):
    clic(x, c, 1500 + 260 * i, 0.012, 0.8)
clic(x, 0.2, 760, 0.05, 1.2)
for _ in range(34):
    c = 0.26 + azar.exponential(0.14)
    if c < 0.95:
        clic(x, c, azar.uniform(1900, 4600), azar.uniform(0.004, 0.012), azar.uniform(0.15, 0.6) * np.exp(-(c - 0.26) * 3))
x += ruido(1.1, 300, 3000) * np.exp(-t(1.1) * 14) * 0.5
guardar("cadena_salta", x, 0.75)

# Cadena que vuelve a su lugar: carraca corta y el clac final
x = np.zeros(int(HZ * 0.8))
for i in range(9):
    clic(x, 0.02 + i * 0.045, 2100 + azar.uniform(-200, 200), 0.007, 0.45)
clic(x, 0.5, 980, 0.03, 1.2)
clic(x, 0.53, 1650, 0.02, 0.7)
guardar("cadena_pone", x, 0.7)

# Gotera de nafta: gotas gordas sobre un charco. 3 s, bucle (las gotas dan la vuelta)
x = np.zeros(int(HZ * 3.0))
for i in range(11):
    k = int(HZ * (i * 3.0 / 11 + azar.uniform(0, 0.1)))
    s = t(0.12)
    sube = azar.uniform(620, 1050) * (1 + 3.2 * s)
    gota = np.sin(2 * np.pi * np.cumsum(sube) / HZ) * np.exp(-s * 42) * azar.uniform(0.5, 1.0)
    idx = (k + np.arange(len(s))) % len(x)
    x[idx] += gota
guardar("nafta_gotea", x, 0.5)

# Prende la nafta: el "fuuum"
a = t(1.4)
soplo = ruido(1.4, 45, 900) * np.minimum(a / 0.09, 1) * np.exp(-a * 3.2)
grave = np.sin(2 * np.pi * np.cumsum(38 + 60 * np.exp(-a * 7)) / HZ) * np.minimum(a / 0.05, 1) * np.exp(-a * 4.5)
guardar("nafta_prende", soplo + grave * 0.8, 0.8)

# Empujar un auto: suelas que resbalan y la chapa que cruje
a = t(1.0)
x = ruido(1.0, 250, 1800) * np.exp(-((a - 0.35) / 0.2) ** 2) * 0.8
fase = 2 * np.pi * np.cumsum(190 + 70 * np.sin(2 * np.pi * 1.3 * a)) / HZ
x += np.sign(np.sin(fase)) * ruido(1.0, 200, 1500) * np.exp(-((a - 0.55) / 0.16) ** 2) * 0.7
guardar("empujar_auto", x * np.minimum(1, (1.0 - a) / 0.1), 0.55)
print("listo")
