"""SONIDOS DE AGUA hechos por nosotros (sin grabaciones de fuera).

El agua suena a dos cosas mezcladas:
  - un "shhh" de ruido filtrado (el agua que se mueve o cae),
  - muchas burbujas: tonos cortitos que suben un poco de nota y se apagan rápido.
Con eso se fabrican:
  agua_chapoteo_1..4  pasos dentro del agua (cortos)
  agua_chapuzon_1..2  meterte de golpe (largo, con gotas que vuelven a caer)
  agua_fuente         la fuente de la plaza (bucle de 6 s que empalma sin corte)
Uso:  python3 tools/sonidos_agua/sintetizar.py
Salen en assets/audio/sfx/ (WAV mono de 16 bits, como el resto de sonidos).
"""
import os
import wave

import numpy as np
from scipy.signal import butter, sosfilt

FS = 44100
CARPETA = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "audio", "sfx")


def pasa_banda(x, bajo, alto, orden=4):
    sos = butter(orden, [bajo / (FS / 2), alto / (FS / 2)], btype="band", output="sos")
    return sosfilt(sos, x)


def pasa_bajo(x, corte, orden=4):
    sos = butter(orden, corte / (FS / 2), btype="low", output="sos")
    return sosfilt(sos, x)


def envolvente(n, ataque, caida):
    t = np.arange(n) / FS
    e = np.minimum(t / max(ataque, 1e-4), 1.0) * np.exp(-np.maximum(t - ataque, 0) / caida)
    return e


def burbuja(rnd, largo, f0=None, tau=None, sube=None):
    """Una burbuja: un tono que sube de nota y se apaga (como suena una burbuja de verdad)."""
    f0 = f0 or rnd.uniform(500, 2600)
    tau = tau or rnd.uniform(0.012, 0.05)
    sube = sube if sube is not None else rnd.uniform(0.05, 0.25)
    n = int(min(largo, tau * 6) * FS)
    t = np.arange(n) / FS
    f = f0 * (1 + sube * t / tau)
    fase = 2 * np.pi * np.cumsum(f) / FS
    return np.sin(fase) * np.exp(-t / tau) * np.minimum(t / 0.0015, 1.0)


def mezclar(destino, sonido, en):
    i = int(en * FS)
    if i >= len(destino):
        return
    fin = min(len(destino), i + len(sonido))
    destino[i:fin] += sonido[: fin - i]


def guardar(nombre, x, pico=0.7):
    x = x / (np.max(np.abs(x)) + 1e-9) * pico
    datos = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    ruta = os.path.join(CARPETA, nombre + ".wav")
    with wave.open(ruta, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(FS)
        w.writeframes(datos.tobytes())
    print("ok", ruta, f"{len(x) / FS:.2f} s")


def chapoteo(semilla):
    rnd = np.random.default_rng(semilla)
    largo = 0.45
    n = int(largo * FS)
    x = np.zeros(n)
    ruido = rnd.standard_normal(n)
    # El "chof": agua que se aparta (medios) y un roce más agudo al principio
    x += pasa_banda(ruido, 250, 1600) * envolvente(n, 0.012, 0.09) * 0.9
    x += pasa_banda(ruido, 2500, 9000) * envolvente(n, 0.004, 0.035) * 0.35
    # La pierna empuja el agua: un golpe sordo
    x += pasa_bajo(rnd.standard_normal(n), 220) * envolvente(n, 0.01, 0.06) * 1.2
    for _ in range(rnd.integers(4, 9)):
        mezclar(x, burbuja(rnd, 0.2) * rnd.uniform(0.15, 0.45), rnd.uniform(0.01, 0.22))
    return x


def chapuzon(semilla):
    rnd = np.random.default_rng(semilla)
    largo = 1.3
    n = int(largo * FS)
    x = np.zeros(n)
    ruido = rnd.standard_normal(n)
    x += pasa_bajo(rnd.standard_normal(n), 160) * envolvente(n, 0.015, 0.12) * 2.2  # el golpe
    x += pasa_banda(ruido, 300, 2500) * envolvente(n, 0.02, 0.25) * 1.0
    x += pasa_banda(ruido, 2500, 11000) * envolvente(n, 0.006, 0.12) * 0.5
    for _ in range(40):
        mezclar(x, burbuja(rnd, 0.25, f0=rnd.uniform(300, 1800)) * rnd.uniform(0.1, 0.5), rnd.uniform(0.02, 0.7))
    # Gotas que vuelven a caer
    for _ in range(18):
        mezclar(x, burbuja(rnd, 0.1, f0=rnd.uniform(1800, 4200), tau=rnd.uniform(0.006, 0.015)) * rnd.uniform(0.08, 0.25),
                rnd.uniform(0.35, 1.1))
    return x


def fuente():
    rnd = np.random.default_rng(77)
    largo = 7.0
    cruce = 1.0
    n = int(largo * FS)
    t = np.arange(n) / FS
    x = np.zeros(n)
    ruido = rnd.standard_normal(n)
    # La cortina de agua: un "shhh" ancho que respira un poco
    ola = 1.0 + 0.12 * np.sin(2 * np.pi * 0.31 * t) + 0.08 * np.sin(2 * np.pi * 0.73 * t + 1.0)
    x += pasa_banda(ruido, 400, 7000) * 0.5 * ola
    x += pasa_banda(rnd.standard_normal(n), 120, 500) * 0.35  # el agua que golpea el estanque
    # Burbujas y gotas sin parar
    for _ in range(int(largo * 70)):
        mezclar(x, burbuja(rnd, 0.15, f0=rnd.uniform(600, 3200), tau=rnd.uniform(0.006, 0.03)) * rnd.uniform(0.05, 0.3),
                rnd.uniform(0, largo))
    # Empalme: el último segundo se funde con el principio, así el bucle no se nota
    k = int(cruce * FS)
    m = n - k
    salida = x[:m].copy()
    rampa = np.linspace(0, 1, k)
    salida[:k] = x[:k] * rampa + x[m:] * (1 - rampa)
    return salida


if __name__ == "__main__":
    for i in range(4):
        guardar("agua_chapoteo_%d" % (i + 1), chapoteo(10 + i), 0.6)
    for i in range(2):
        guardar("agua_chapuzon_%d" % (i + 1), chapuzon(50 + i), 0.75)
    guardar("agua_fuente", fuente(), 0.45)
