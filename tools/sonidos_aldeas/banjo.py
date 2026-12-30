"""El banjo de Earl con estática (AL-05), hecho entero con cuentas: cuerda pulsada (Karplus-Strong) + ruido de radio.
   python3 tools/sonidos_aldeas/banjo.py      ->  assets/audio/radio/papaw_fm.ogg"""
import subprocess
import numpy as np

R, DURA = 44100, 16.0
az = np.random.default_rng(7)


def cuerda(nota, dura=0.9):
    f = 440.0 * 2 ** ((nota - 69) / 12)
    n = int(R / f)
    x = az.uniform(-1, 1, n)
    x = x - np.roll(x, max(1, n // 9))  # pulsada cerca del puente: suena a chapa
    sale = np.empty(int(R * dura))
    for i in range(0, len(sale), n):
        sale[i:i + n] = x[: len(sale[i:i + n])]
        x = 0.985 * (0.72 * x + 0.28 * np.roll(x, 1))
    return sale * np.exp(-np.arange(len(sale)) / R * 4.5)


acordes = {"G": [55, 59, 62, 67], "C": [55, 60, 64, 67], "D": [57, 62, 66, 69]}
rueda = [1, 2, 0, 3, 2, 1, 3, 2]
total = np.zeros(int(R * DURA) + R)
paso, t, k = 0.142, 1.0, 0
orden = "GGCGGDGG"
while t < DURA - 1.4:
    ac = acordes[orden[(k // 8) % len(orden)]]
    n = 74 if k % 4 == 3 else ac[rueda[k % 8]] + 12 * (k % 16 == 0)
    c = cuerda(n) * (0.9 if k % 4 == 0 else 0.6)
    i = int((t + az.uniform(-0.006, 0.006)) * R)
    total[i:i + len(c)] += c
    t += paso
    k += 1
total = total[: int(R * DURA)]
tt = np.arange(len(total)) / R
total *= 0.42 * (0.8 + 0.2 * np.sin(tt * 1.7))          # la señal va y viene
ruido = az.normal(0, 1, len(total))
puntas = np.exp(-tt * 2.2) + np.exp(-(DURA - tt) * 2.2)   # más estática al entrar y al salir
total += ruido * (0.018 + 0.16 * puntas)
F = np.fft.rfft(total)
fr = np.fft.rfftfreq(len(total), 1 / R)
F *= 1 / (1 + (300 / np.maximum(fr, 1)) ** 4) / (1 + (fr / 3400) ** 6)  # por un parlante chico
total = np.fft.irfft(F, len(total))
total *= np.minimum(1, tt / 0.05) * np.minimum(1, (DURA - tt) / 0.1)
total = np.tanh(total / np.abs(total).max() * 1.4) * 0.6
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(R), "-ac", "1", "-i", "-", "-ac", "2", "-c:a", "vorbis", "-strict", "-2",
                "-q:a", "4", "assets/audio/radio/papaw_fm.ogg"], input=(total * 32767).astype("<i2").tobytes(), check=True)
