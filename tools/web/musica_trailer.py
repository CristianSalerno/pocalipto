"""Marcha de combate del tráiler: compuesta y tocada por código, con los instrumentos de la radio del juego.
  python3 tools/web/musica_trailer.py SALIDA.wav [compases]
Empieza con 1,2 s de subida; el primer golpe (segundo 1,2) va con el primer disparo y el último, con el logo."""
import os
import sys
import wave

import numpy as np
from scipy.signal import butter, fftconvolve, sosfilt

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "propaganda"))
import locutor  # noqa: E402

locutor.HZ = 44100  # la radio va a 22050; el tráiler, con más brillo
import canciones as c  # noqa: E402

HZ = 44100
BPM = 144
T = 60 / BPM
SUBIDA = 1.2
COMPASES = int(sys.argv[2]) if len(sys.argv) > 2 else 33
TONO = 50  # re menor
azar = np.random.default_rng(1961)
LARGO = SUBIDA + COMPASES * 4 * T + 6.0
pistas = {k: np.zeros((int(LARGO * HZ), 2)) for k in ("tambor", "bajo", "metal", "coro", "cuerda")}


def nota(grado, octava=0):
    alza = 1 if grado.endswith("+") else 0
    g = int(grado.rstrip("+")) - 1
    return TONO + 12 * octava + c.MENOR[g % 7] + 12 * (g // 7) + alza


def pon(pista, y, tiempo, vol=1.0, pan=0.0):
    i = int((SUBIDA + tiempo * T) * HZ)
    x = pistas[pista]
    y = y[:max(0, len(x) - i)] * vol
    x[i:i + len(y), 0] += y * np.sqrt((1 - pan) / 2)
    x[i:i + len(y), 1] += y * np.sqrt((1 + pan) / 2)


def golpe(f, cae, clic=0.3):
    n = int(0.6 * HZ)
    t = np.arange(n) / HZ
    y = np.sin(2 * np.pi * (f * t + 5 * (1 - np.exp(-t * 35)))) * np.exp(-t * cae)
    return y + clic * c.banda(azar.standard_normal(n), 400, 4000) * np.exp(-t * 60)


BOMBO = golpe(48, 9)
TIMBAL = [golpe(f, 7, 0.2) for f in (72, 88, 108)]
CAJA = c.caja() * 2.2
PLATO = np.concatenate([c.platillo(), np.zeros(int(1.5 * HZ))])
_t = np.arange(len(PLATO)) / HZ
PLATO = c.banda(azar.standard_normal(len(PLATO)), 3500, 14000) * np.exp(-_t * 2.6) * 0.5

A = ["1:1 1:.5 2:.5 3:1 1:1", "5:2 4:1 3:1", "4:1 4:.5 3:.5 2:1 4:1", "3:4",
     "1:1 1:.5 2:.5 3:1 5:1", "8:2 7:1 6:1", "5:1 4:.5 3:.5 2:1 7+:1", "8:4"]
Aac = ["1", "1", "4", "1", "1", "6", "5", "1"]
B = ["8:1.5 8:.5 8:1 7:1", "6:2 4:2", "7:1.5 7:.5 7:1 6:1", "5:2 3:2", "6:1.5 6:.5 5:1 4:1", "5:1 6:1 5:2", "4:1 3:1 2:1 7+:1", "8:4"]
Bac = ["6", "4", "7", "3", "4", "5", "5", "1"]


def melodia(verso, compas, toca, pista, octava, vol, pan=0.0):
    p = compas * 4
    for x in verso.split():
        g, d = x.split(":")
        d = float(d)
        pon(pista, toca(nota(g, octava), d * T * 0.94), p, vol, pan)
        p += d


def base(compas, acorde, fuerza=1.0, relleno=False):
    p = compas * 4
    raiz = nota(acorde, -1)
    raiz -= 12 if raiz > 47 else 0
    for i in range(4):
        pon("tambor", BOMBO, p + i, 0.95 * fuerza)
    for q in (1, 3):
        pon("tambor", CAJA, p + q, 1.0 * fuerza, 0.1)
    for q in (0.5, 0.75, 1.5, 1.75, 2.5, 2.75, 3.5, 3.75):  # galope
        pon("tambor", CAJA, p + q, 0.28 * fuerza, 0.1)
    if relleno:
        for i in range(8):
            pon("tambor", TIMBAL[2 - i // 3], p + 2 + i * 0.25, 0.5 + 0.06 * i, 0.4 - 0.1 * i)
    for i in range(16):
        if i % 4 == 1:
            continue
        n = int(0.24 * T * HZ)
        y = c.sierra(c.hz(raiz), n, 16, 0.8) * c.sobre(n, 0.004, 0.03)
        pon("bajo", np.tanh(y * 1.6), p + i / 4, 0.3 * fuerza)
    g = int(acorde)
    for q in (0, 1.5, 3):
        for k, pan in ((0, -0.6), (2, 0.0), (4, 0.6)):
            alza = "+" if g == 5 and k == 2 else ""
            pon("cuerda", c.acordeon(nota(str((g + k - 1) % 7 + 1) + alza, 1), 0.42 * T), p + q, 0.55 * fuerza, pan)


def seccion(desde, verso, acordes, metal, coro, cuerda, fuerza=1.0, hasta=8):
    pon("tambor", PLATO, desde * 4, 0.9, 0.3)
    for i in range(hasta):
        if desde + i >= COMPASES:
            return
        base(desde + i, acordes[i], fuerza, relleno=(i % 8 == 7 or i == hasta - 1))
        if metal:
            melodia(verso[i], desde + i, c.metal, "metal", 1, metal, -0.25)
            melodia(verso[i], desde + i, c.metal, "metal", 0, metal * 0.8, 0.25)
        if coro:
            melodia(verso[i], desde + i, lambda m, s: c.coro(m, s, "ah", 5), "coro", 0, coro, 0.35)
            melodia(verso[i], desde + i, lambda m, s: c.coro(m, s, "oh", 5), "coro", 1, coro * 0.7, -0.35)
        if cuerda:
            melodia(verso[i], desde + i, c.balalaika, "cuerda", 1, cuerda, 0.5)


seccion(0, A, Aac, 1.0, 0.0, 0.5)
seccion(8, B, Bac, 0.8, 1.0, 0.0)
# respiro: queda el pulso, el bajo y el coro grave
for i in range(4):
    p = (16 + i) * 4
    for q in (0, 0.75, 2, 2.75):
        pon("tambor", TIMBAL[0], p + q, 0.9)
    for m in (nota("1"), nota("5"), nota(["3", "4", "2", "7+"][i])):
        pon("coro", c.coro(m, 4 * T * 0.97, "u", 5), p, 1.0, azar.uniform(-0.5, 0.5))
    melodia(["1:.5 3:.5 5:.5 3:.5 1:.5 3:.5 5:.5 3:.5", "1:.5 4:.5 6:.5 4:.5 1:.5 4:.5 6:.5 4:.5", "2:.5 4:.5 6:.5 4:.5 2:.5 4:.5 6:.5 4:.5", "2:.5 5:.5 7+:.5 5:.5 2:.5 5:.5 7+:.5 9:.5"][i],
            16 + i, lambda m, s: c.balalaika(m, s, False), "cuerda", 1, 1.0, 0.3)
for i in range(16):
    pon("tambor", CAJA, 19 * 4 + i / 4, 0.1 + 0.055 * i, 0.1)
seccion(20, A, Aac, 1.0, 0.6, 0.7)
seccion(28, B[:2] + B[5:], Bac[:2] + Bac[5:], 1.0, 1.1, 0.0, 1.05, hasta=5)
# golpe final, con el logo
fin = COMPASES * 4
pon("tambor", BOMBO, fin, 1.4); pon("tambor", TIMBAL[0], fin, 1.2); pon("tambor", PLATO, fin, 1.3)
for g, o in (("1", -1), ("1", 0), ("5", 0), ("3", 1), ("8", 1)):
    pon("metal", c.metal(nota(g, o), 3.2), fin, 1.0, azar.uniform(-0.4, 0.4))
    pon("coro", c.coro(nota(g, o), 3.6, "ah", 5), fin, 0.8, azar.uniform(-0.5, 0.5))

# niveles parejos por grupo, sala y mezcla
PESO = {"tambor": 0.135, "bajo": 0.07, "metal": 0.10, "coro": 0.075, "cuerda": 0.05}
mezcla = np.zeros_like(pistas["bajo"])
seco = np.zeros_like(mezcla)
for k, x in pistas.items():
    v = np.sqrt((x ** 2).mean()) + 1e-9
    mezcla += x / v * PESO[k]
    seco += x / v * PESO[k] * {"tambor": 0.5, "bajo": 0.0}.get(k, 1.0)
nr = int(1.5 * HZ)
for ch in (0, 1):
    sala = azar.standard_normal(nr) * np.exp(-np.arange(nr) / HZ * 4.0)
    sala = sosfilt(butter(2, [250, 6000], "band", fs=HZ, output="sos"), sala)
    sala /= np.sqrt((sala ** 2).sum())
    mezcla[:, ch] += 0.32 * fftconvolve(seco[:, ch], sala)[:len(mezcla)]
# subida de ruido antes del primer golpe
n = int(SUBIDA * HZ)
r = np.linspace(0, 1, n)
mezcla[:n] += (c.banda(azar.standard_normal(n), 500, 9000) * r ** 3 * 0.35)[:, None]
mezcla = sosfilt(butter(2, 32, "high", fs=HZ, output="sos"), mezcla, axis=0)
mezcla = np.tanh(mezcla * 1.5) * 0.85
mezcla[-int(1.5 * HZ):] *= np.linspace(1, 0, int(1.5 * HZ))[:, None]
with wave.open(sys.argv[1], "wb") as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(HZ)
    w.writeframes((np.clip(mezcla, -1, 1) * 32767).astype("<i2").tobytes())
print("LISTO %.2f s" % LARGO)
