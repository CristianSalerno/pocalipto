"""Genera los sonidos de la lluvia: limpiaparabrisas, gotas y lluvia sobre el agua.

Todo se SINTETIZA con numpy + scipy (no hay grabaciones de nadie): nada que apuntar en CREDITOS.md.
Se guardan en assets/audio/mundo/lluvia/ como .wav mono de 44,1 kHz.

Uso (desde la carpeta del proyecto):
    python3 tools/sonidos_lluvia/generar.py
"""
import os
import wave

import numpy as np
from scipy import signal

SR = 44100
SALIDA = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "audio", "lluvia")
rnd = np.random.default_rng(30)


def guardar(nombre, x, pico=0.8):
    x = np.asarray(x, dtype=np.float64)
    x = x - np.mean(x)
    x = x / (np.max(np.abs(x)) or 1.0) * pico
    os.makedirs(SALIDA, exist_ok=True)
    with wave.open(os.path.join(SALIDA, nombre + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())
    print("ok", nombre, f"{len(x) / SR:.2f} s")


def filtro(x, hz, tipo, orden=2):
    return signal.sosfilt(signal.butter(orden, np.array(hz) / (SR / 2), tipo, output="sos"), x)


def ruido(n):
    return rnd.standard_normal(n)


def campana(n, sube, baja):
    """0 → 1 → 0 con subida y bajada en partes del total."""
    t = np.linspace(0, 1, n)
    return np.clip(t / sube, 0, 1) ** 1.5 * np.clip((1 - t) / baja, 0, 1) ** 1.5


def gota(tono, dura, plop=1.0, salpica=0.3):
    """Una gota que cae en agua: la burbuja 'plop' (tono que sube al cerrarse) y un poco de salpicadura."""
    n = int(dura * SR)
    t = np.arange(n) / SR
    f = tono * (1.0 + 0.55 * np.clip(t / (dura * 0.6), 0, 1) ** 1.6)
    b = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / (dura * 0.17)) * np.clip(t / 0.0012, 0, 1)
    s = filtro(ruido(n), [2200, 9000], "band") * np.exp(-t / 0.006)
    return b * plop + s * salpica


# --- Limpiaparabrisas: la goma barre agua (siseo) y el motorcito empuja, sin chillar
for i in (1, 2):
    n = int(0.62 * SR)
    t = np.arange(n) / SR
    e = campana(n, 0.35, 0.45)
    agua = filtro(ruido(n), [500 if i == 1 else 420, 3200], "band") * e
    agua *= 1.0 + 0.25 * filtro(ruido(n), 30, "low") * 12
    goma = filtro(ruido(n), [170, 330], "band") * e * 1.6
    zumba = (np.sin(2 * np.pi * 92 * t) + 0.4 * np.sin(2 * np.pi * 184 * t)) * campana(n, 0.15, 0.2) * 0.07
    tope = np.zeros(n)
    m = int(0.09 * SR)
    ini = n - int(0.13 * SR)
    tt = np.arange(m) / SR
    tope[ini:ini + m] = np.sin(2 * np.pi * (120 if i == 1 else 98) * tt) * np.exp(-tt / 0.018) * 0.5
    x = agua * 0.5 + goma * 0.5 + zumba + tope
    guardar(f"escobilla_{i}", x * np.clip((1 - np.linspace(0, 1, n)) / 0.04, 0, 1), 0.7)

# --- Gotas sueltas en un charco
for i, (tono, dura) in enumerate([(620, 0.16), (840, 0.13), (1080, 0.11), (720, 0.15), (1340, 0.10)]):
    x = gota(tono, dura)
    otra = gota(tono * 1.5, dura * 0.6) * 0.35  # la gotita que rebota
    n = len(x) + int(0.05 * SR) + len(otra)
    y = np.zeros(n)
    y[:len(x)] += x
    y[-len(otra):] += otra
    guardar(f"gota_charco_{i + 1}", y, 0.6)


def lecho(segundos, por_segundo, tonos, soplo, brillo):
    """Muchas gotas sobre agua, en bucle sin costura (lo que se pasa del final entra por el principio)."""
    n = int(segundos * SR)
    x = np.zeros(n)
    for _ in range(int(por_segundo * segundos)):
        g = gota(np.exp(rnd.uniform(np.log(tonos[0]), np.log(tonos[1]))), rnd.uniform(0.03, 0.10), 1.0, 0.5)
        g *= rnd.uniform(0.05, 1.0) ** 2.2
        i = rnd.integers(n)
        x[(np.arange(len(g)) + i) % n] += g
    f = int(0.5 * SR)
    r = filtro(ruido(n + f + SR), brillo, "band")[SR:]
    k = np.linspace(0, 1, f)
    r[:f] = r[:f] * np.sin(k * np.pi / 2) + r[n:] * np.cos(k * np.pi / 2)
    return x / np.std(x) + r[:n] / np.std(r) * soplo


# --- Lluvia sobre el lago o el mar, lluvia sobre charcos y el goteo de cuando ya paró
guardar("lluvia_agua", lecho(11.0, 420, (700, 3200), 0.75, [900, 7000]), 0.75)
guardar("lluvia_charcos", lecho(9.0, 90, (550, 2100), 0.22, [1500, 8000]), 0.75)
guardar("goteo", lecho(13.0, 7, (480, 1500), 0.0, [900, 4000]), 0.65)
