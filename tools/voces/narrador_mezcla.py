"""EL NARRADOR DEL TRAILER, paso 2: junta las tomas elegidas de narrador_emocion.py con pausas y sala de cine.

Uso: <python con numpy y soundfile> tools/voces/narrador_mezcla.py <tomas> <salida> 1a_0 1b_2 2a_1 ...
Deja p1..p3.wav (una por pantalla) y narrador.wav / .mp3 con todo seguido.
"""
import os, subprocess, sys
import numpy as np
import soundfile as sf

SR = 44100
# silencio después de cada frase (segundos) y volumen (dB)
PAUSA = {"1a": .7, "1b": 1.6, "2a": .8, "2b": 1.3, "2c": .9, "2d": 1.6, "3a": .8, "3b": 1.3, "3c": 1.5}
VOLUMEN = {"2c": -1, "2d": -1.5, "3c": -.5}
# algunas tomas dejan un ruido suelto después de la última palabra: segundo donde se corta
FIN = {"1b_0": 2.68, "1b_3": 2.62, "2a_0": 1.42, "2c_1": 1.45}
# silencio que se agrega dentro de una pausa que ya existe: (segundo, cuánto)
ALARGAR = {"2c_0": (.64, .35)}
FILTRO = ("asetrate=%d*0.95,aresample=44100,highpass=f=55,equalizer=f=115:t=q:w=1:g=4,equalizer=f=3000:t=q:w=1:g=1.5,"
          "acompressor=threshold=-22dB:ratio=2.5:attack=8:release=200,apad=pad_dur=0.4,"
          "aecho=0.9:0.6:60|120|210:0.08|0.05|0.03")


def frase(entra, tmp):
    x, sr = sf.read(entra)
    toma = os.path.basename(entra)[:-4]
    x = x[:int(FIN.get(toma, 99) * sr)]
    if toma in ALARGAR:
        donde, cuanto = (int(v * sr) for v in ALARGAR[toma])
        borde = np.linspace(1, 0, 240)
        x[donde - 240:donde] *= borde
        x[donde:donde + 240] *= borde[::-1]
        x = np.concatenate([x[:donde], np.zeros(cuanto), x[donde:]])
    fuerte = np.flatnonzero(np.abs(x) > .008)
    x = x[max(fuerte[0] - 900, 0):fuerte[-1] + 2400]
    x[:120] *= np.linspace(0, 1, 120)
    x[-1500:] *= np.linspace(1, 0, 1500)
    sf.write(tmp, x, sr)
    sale = tmp + "_f.wav"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", tmp, "-af", FILTRO % sr, "-ac", "1", sale], check=True)
    y, _ = sf.read(sale)
    os.remove(sale)
    y[-4000:] *= np.linspace(1, 0, 4000)  # que la sala se apague sin escalón
    return y * .13 / np.sqrt(np.mean(y[np.abs(y) > .02] ** 2))


if __name__ == "__main__":
    tomas, salida, elegidas = sys.argv[1], sys.argv[2], sys.argv[3:]
    os.makedirs(salida, exist_ok=True)
    tmp = os.path.join(salida, "_tmp.wav")
    pantallas = {}
    for toma in elegidas:
        n = toma[:2]
        y = frase(os.path.join(tomas, toma + ".wav"), tmp) * 10 ** (VOLUMEN.get(n, 0) / 20)
        pantallas.setdefault(n[0], []).extend([y, np.zeros(int((PAUSA[n] - .4) * SR))])
        print(toma, "%.2f s" % (len(y) / SR - .4))
    os.remove(tmp)
    todo = []
    for n, partes in pantallas.items():
        junto = np.tanh(np.concatenate(partes) * 1.1) / 1.1
        sf.write(os.path.join(salida, "p%s.wav" % n), junto, SR)
        print("pantalla", n, "%.2f s, pico %.2f" % (len(junto) / SR, abs(junto).max()))
        todo.append(junto)
    final = os.path.join(salida, "narrador.wav")
    sf.write(final, np.concatenate(todo), SR)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", final, "-b:a", "192k", final[:-4] + ".mp3"], check=True)
