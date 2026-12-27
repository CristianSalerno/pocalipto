"""EL NARRADOR DEL TRAILER, frase por frase: Kokoro no tiene mando de emociones, así que cada trozo lleva
su propia velocidad, tono, volumen, eco y silencio. Voz grave de locutor de película (am_onyx, Apache 2.0).

Uso: <python con kokoro_onnx> tools/voces/narrador_trailer.py <carpeta del modelo> <carpeta de salida>
Deja un wav por pantalla (n1..n5) y todo seguido en narrador_final.wav y .mp3 (con el zombie si está en la carpeta).
"""
import os, subprocess, sys
import numpy as np
import soundfile as sf
from kokoro_onnx import Kokoro

SR = 44100
# pantalla: [(texto, velocidad, tono (1 = normal), volumen en dB, eco 0..1, silencio de después en segundos)]
PANTALLAS = {
    "n1": [("This is the story...", .78, .92, 0, .7, .55),            # solemne
           ("of how communism finally worked!", .76, .94, 1, .8, 1.2)],  # orgullo
    "n2": [("World population: eight billion!", .8, .93, 1.5, 1., .8),  # enorme
           ("Employed...", .8, .91, -1, .4, 1.1),
           ("one.", .75, .9, -6, .1, 1.),                              # vergüenza
           ("Guido.", .7, .9, 0, .7, 1.3)],                            # el héroe
    "n3": [("He earned one hundred coins.", .92, .93, -2, .1, .5),      # neutro
           ("Tax: one hundred and four.", .92, .93, -2, .1, 1.),
           ("So, we hunted him.", .74, .87, 0, .5, .7),                # amenaza
           ("Day...", .7, .86, 0, .7, .5),
           ("and night.", .66, .84, 1, 1., 1.3)],
    "n4": [("Then... the plant had an accident...", .76, .9, -3, .5, .45),  # trágico
           ("which did not happen.", 1.12, .97, 0, 0., 1.1),           # comunicado oficial
           ("Now, we are dead.", .74, .87, -3, .4, 1.6),               # resignado
           ("We still want...", .68, .84, -7, .3, .5)],                # hambre, casi un susurro
    "n5": [("Everything belongs to everyone.", .8, .95, 0, .5, 1.),     # cálido
           ("Especially the bullets.", .78, .87, 0, .3, 1.)],          # seco
}


def frase(k, tmp, texto, vel, tono, db, eco):
    x, sr = k.create(texto, voice="am_onyx", speed=min(vel / tono, 1.3), lang="en-us")
    fuerte = np.flatnonzero(np.abs(x) > .012)
    x = x[max(fuerte[0] - 700, 0):fuerte[-1] + 1800]
    x[-1200:] *= np.linspace(1, 0, 1200)
    sf.write(tmp, x, sr)
    filtro = ("asetrate=%d*%f,aresample=%d,highpass=f=55,equalizer=f=120:t=q:w=1:g=4,equalizer=f=3200:t=q:w=1:g=2,"
              "acompressor=threshold=-22dB:ratio=3:attack=8:release=180,apad=pad_dur=0.45" % (sr, tono, SR))
    if eco:
        filtro += ",aecho=0.9:0.6:70|130|220:%.3f|%.3f|%.3f" % (.2 * eco, .13 * eco, .08 * eco)
    sale = tmp[:-4] + "_f.wav"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", tmp, "-af", filtro, "-ac", "1", sale], check=True)
    y, _ = sf.read(sale)
    voz = y[np.abs(y) > .02]
    return y * (.13 / np.sqrt(np.mean(voz ** 2))) * 10 ** (db / 20)


if __name__ == "__main__":
    modelo, salida = sys.argv[1:3]
    os.makedirs(salida, exist_ok=True)
    k = Kokoro(os.path.join(modelo, "kokoro-v1.0.onnx"), os.path.join(modelo, "voices-v1.0.bin"))
    tmp = os.path.join(salida, "_tmp.wav")
    todo, t = [], 0.
    zombi = os.path.join(salida, "zombi_1_gordo.wav")
    for nombre, trozos in PANTALLAS.items():
        partes = []
        for texto, vel, tono, db, eco, calla in trozos:
            y = frase(k, tmp, texto, vel, tono, db, eco)
            print("%s %6.2f s  dura %.2f  pico %.2f  %s" % (nombre, t + sum(map(len, partes)) / SR, len(y) / SR - .45, abs(y).max(), texto))
            partes += [y, np.zeros(int(max(calla - .45, 0) * SR))]
        junto = np.concatenate(partes)
        junto = np.tanh(junto * 1.1) / 1.1
        sf.write(os.path.join(salida, nombre + ".wav"), junto, SR)
        todo.append(junto)
        t += len(junto) / SR
        if nombre == "n4" and os.path.exists(zombi):
            z, _ = sf.read(zombi)
            todo += [z, np.zeros(SR)]
            t += len(z) / SR + 1
    final = os.path.join(salida, "narrador_final.wav")
    sf.write(final, np.concatenate(todo), SR)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", final, "-b:a", "192k", final[:-4] + ".mp3"], check=True)
    for f in (tmp, tmp[:-4] + "_f.wav"):
        os.remove(f)
