"""SONIDOS DE LAS LUCES QUE FALLAN (hechos por nosotros, sin grabaciones de fuera).

Uso:  python3 tools/sonidos_luces/hacer_sonidos_luces.py
Escribe en assets/audio/sfx/:
  - luz_zumbido.wav      bucle de 2 s: el zumbido de la corriente (100 Hz con armónicos, como un
                         tubo o una bombilla vieja) y un chisporroteo fino encima
  - luz_clic.wav         el "tac" seco cuando la luz se corta un instante
  - luz_chispazo_1/2/3   chispazos: crujidos eléctricos cortos (para las luces muy rotas)
Se usan en scripts/3d/luces_terror.gd.
"""
import wave
from pathlib import Path

import numpy as np

FRECUENCIA = 44100
SALIDA = Path(__file__).resolve().parents[2] / "assets" / "audio" / "sfx"
rng = np.random.default_rng(7)


def guardar(nombre, senal):
    senal = senal / max(1e-9, np.max(np.abs(senal))) * 0.85
    datos = (senal * 32767).astype(np.int16)
    with wave.open(str(SALIDA / nombre), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(FRECUENCIA)
        w.writeframes(datos.tobytes())
    print("escrito", nombre)


def pasa_altos(x, a=0.97):
    y = np.zeros_like(x)
    for i in range(1, len(x)):
        y[i] = a * (y[i - 1] + x[i] - x[i - 1])
    return y


def zumbido():
    # 2 s exactos: 100 Hz hace 200 vueltas enteras, así el bucle no tiene costura
    t = np.arange(FRECUENCIA * 2) / FRECUENCIA
    s = np.zeros_like(t)
    for n, fuerza in [(1, 1.0), (2, 0.7), (3, 0.45), (4, 0.3), (5, 0.18), (6, 0.12), (8, 0.06), (10, 0.04)]:
        s += fuerza * np.sin(2 * np.pi * 100 * n * t + n * 0.7)
    s = np.tanh(s * 1.6)  # algo saturado: suena a transformador, no a tono limpio
    # Latido lento del volumen (2 Hz y 0.5 Hz: también enteros en 2 s)
    s *= 0.85 + 0.1 * np.sin(2 * np.pi * 2 * t) + 0.05 * np.sin(2 * np.pi * 0.5 * t)
    # Chisporroteo fino: ruido agudo que va y viene al ritmo de la corriente
    fino = pasa_altos(rng.normal(0, 1, len(t)), 0.9) * (0.5 + 0.5 * np.abs(np.sin(2 * np.pi * 100 * t)))
    s = s + 0.12 * fino
    # Que empiece y acabe igual (fundido de 10 ms cruzado con el principio)
    n = int(FRECUENCIA * 0.01)
    rampa = np.linspace(0, 1, n)
    s[-n:] = s[-n:] * (1 - rampa) + s[:n] * rampa
    guardar("luz_zumbido.wav", s)


def clic():
    n = int(FRECUENCIA * 0.06)
    t = np.arange(n) / FRECUENCIA
    golpe = rng.normal(0, 1, n) * np.exp(-t * 180)
    tono = np.sin(2 * np.pi * 1900 * t) * np.exp(-t * 120) * 0.4
    guardar("luz_clic.wav", pasa_altos(golpe, 0.8) + tono)


def chispazo(nombre, semilla):
    r = np.random.default_rng(semilla)
    dur = r.uniform(0.25, 0.4)
    n = int(FRECUENCIA * dur)
    s = np.zeros(n)
    # Varios crujidos muy cortos seguidos (cada uno, ruido con un golpe seco al principio)
    pos = 0
    while pos < n - 2000:
        largo = int(FRECUENCIA * r.uniform(0.004, 0.025))
        t = np.arange(largo) / FRECUENCIA
        trozo = r.normal(0, 1, largo) * np.exp(-t * r.uniform(80, 250)) * r.uniform(0.4, 1.0)
        s[pos:pos + largo] += trozo[: max(0, min(largo, n - pos))]
        pos += largo + int(FRECUENCIA * r.uniform(0.002, 0.04))
    s = pasa_altos(s, 0.9)
    # Un zumbido grave que "arranca" debajo del chispazo
    t = np.arange(n) / FRECUENCIA
    s += 0.25 * np.tanh(3 * np.sin(2 * np.pi * 100 * t)) * np.exp(-t * 9)
    s *= np.minimum(1, (n - np.arange(n)) / (FRECUENCIA * 0.03))  # cola sin corte brusco
    guardar(nombre, s)


if __name__ == "__main__":
    SALIDA.mkdir(parents=True, exist_ok=True)
    zumbido()
    clic()
    for i, semilla in enumerate([11, 23, 37], start=1):
        chispazo(f"luz_chispazo_{i}.wav", semilla)
