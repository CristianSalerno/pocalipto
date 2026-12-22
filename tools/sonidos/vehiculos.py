"""Fabrica los sonidos nuevos de los vehículos (todo sintetizado aquí, nada de fuera).
Uso: python3 tools/sonidos/vehiculos.py   -> assets/audio/sfx/*.wav"""
import os
import wave

import numpy as np

HZ = 44100
AQUI = os.path.dirname(os.path.abspath(__file__))
SALIDA = os.path.join(AQUI, "..", "..", "assets", "audio", "sfx")
azar = np.random.default_rng(7)


def t(seg):
    return np.arange(int(HZ * seg)) / HZ


def filtro(x, bajo, alto):
    """Pasa banda por Fourier (deja la vuelta del bucle perfecta)."""
    f = np.fft.rfftfreq(len(x), 1 / HZ)
    g = 1 / (1 + (bajo / np.maximum(f, 1e-3)) ** 4) / (1 + (f / alto) ** 4)
    return np.fft.irfft(np.fft.rfft(x) * g, len(x))


def ruido(seg, bajo, alto):
    x = filtro(azar.standard_normal(int(HZ * seg)), bajo, alto)
    return x / np.abs(x).max()


def guardar(nombre, x, pico=0.8):
    x = x / np.abs(x).max() * pico
    with wave.open(os.path.join(SALIDA, nombre + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(HZ)
        w.writeframes((x * 32767).astype("<i2").tobytes())


# Bocina: dos cornetas (400 y 500 Hz) con lengüeta áspera. 1 s exacto: el bucle no salta.
a = t(1.0)
b = sum(np.sin(2 * np.pi * f * n * a + n) / n ** 0.8 for f in (400, 500) for n in range(1, 12))
guardar("bocina", np.tanh(b * 0.7), 0.7)

# Sirena que sube y baja: 4 s, con un número entero de vueltas
a = t(4.0)
f = 900 - 420 * np.cos(2 * np.pi * a / 4.0)
fase = 2 * np.pi * np.cumsum(f) / HZ
fase *= 2 * np.pi * round(fase[-1] / (2 * np.pi)) / fase[-1]
guardar("sirena", np.tanh(1.6 * (np.sin(fase) + 0.4 * np.sin(2 * fase) + 0.25 * np.sin(3 * fase))), 0.6)

# Vidrios: el golpe y una lluvia de pedacitos que suenan agudos
for i in range(1, 4):
    a = t(1.1)
    x = ruido(1.1, 1500, 14000) * np.exp(-a * 26) * 1.3
    for _ in range(60):
        ini = azar.exponential(0.16)
        if ini > 0.9:
            continue
        k = int(ini * HZ)
        s = a[: len(a) - k]
        x[k:] += (np.sin(2 * np.pi * azar.uniform(2600, 9500) * s) * np.exp(-s * azar.uniform(35, 110))
                  * azar.uniform(0.05, 0.4) * np.exp(-ini * 2.5))
    guardar("vidrio_roto_%d" % i, x, 0.75)


def crepitar(seg, golpes, bajo, alto):
    """Chasquidos sueltos que dan la vuelta en el bucle."""
    x = np.zeros(int(HZ * seg))
    for _ in range(golpes):
        n = int(HZ * azar.uniform(0.004, 0.03))
        g = azar.standard_normal(n) * np.exp(-np.linspace(0, 6, n)) * azar.uniform(0.1, 1.0) ** 2
        k = azar.integers(len(x))
        x[(np.arange(n) + k) % len(x)] += g
    return filtro(x, bajo, alto)


# Fuego: soplido grave que respira + chasquidos
a = t(4.0)
soplo = ruido(4.0, 60, 700) * (1 + 0.35 * np.sin(2 * np.pi * a * 1.25) + 0.2 * np.sin(2 * np.pi * a * 3.5))
guardar("fuego", soplo * 0.8 + crepitar(4.0, 150, 700, 9000) * 1.4, 0.7)

# Agua contra el casco
olas = 0.45 + 0.3 * np.sin(2 * np.pi * a * 0.75) + 0.25 * np.sin(2 * np.pi * a * 1.75 + 1)
guardar("agua_andar", ruido(4.0, 200, 2600) * olas + ruido(4.0, 60, 260) * 0.5, 0.55)


def burro(seg, prende):
    """Motor de arranque: gira a los tirones; si prende, el motor toma el mando."""
    a = t(seg)
    pulso = 0.5 + 0.5 * np.sin(2 * np.pi * 9.5 * a)
    x = sum(np.sin(2 * np.pi * f * a * (1 + 0.0 * a)) / k for k, f in ((1, 142), (2, 284), (2, 431), (3, 890)))
    x = x * (0.35 + 0.65 * pulso ** 2) + ruido(seg, 300, 4000) * 0.5 * pulso
    if prende:
        f = 34 + 40 * np.exp(-((a - seg * 0.72) / 0.13) ** 2)
        m = np.tanh(3 * np.sin(2 * np.pi * np.cumsum(f) / HZ)) + ruido(seg, 60, 600) * 0.6
        sube = np.clip((a - seg * 0.5) / 0.1, 0, 1)
        x = x * (1 - sube) + m * sube * 1.6
    else:
        x *= np.linspace(1, 0.45, len(a))
    return x * np.clip(a / 0.02, 0, 1) * np.clip((seg - a) / 0.12, 0, 1)


guardar("arranque", burro(0.9, True), 0.7)
guardar("arranque_falla", burro(1.1, False), 0.6)
print("listo")
