"""LAS VOCES DEL TRAILER de la página: el narrador y los tres zombies que piden "Spare change".
Misma receta que narrador_inicio.py y zombi_moneda.py (Kokoro-82M, Apache 2.0, sin internet).

Uso: <python con kokoro_onnx> tools/voces/trailer.py <carpeta del modelo> <carpeta de salida>
"""
import os, subprocess, sys
import numpy as np
import soundfile as sf
from kokoro_onnx import Kokoro
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from zombi_moneda import zombi

FRASES = [
    "This is the story of how communism finally worked.",
    "World population: eight billion.",
    "Employed: one. Guido.",
    "He earned one hundred coins. Tax: one hundred and four.",
    "So we hunted him. Day and night.",
    "Then the plant had an accident, which did not happen.",
    "Now we are dead.",
    "We still want...",
]
REMATE = "Everything belongs to everyone. Especially the bullets."
LIMPIA = "highpass=f=65,equalizer=f=170:t=q:w=1:g=3,equalizer=f=3000:t=q:w=1:g=1.5,acompressor=threshold=-22dB:ratio=3:attack=8:release=180"
# nombre: voz, idioma, velocidad, filtro
NARRADORES = {
    "A_documental": ("bm_george", "en-gb", .86, LIMPIA),
    "B_trailer_grave": ("am_onyx", "en-us", .84, "asetrate=24000*0.92,aresample=24000," + LIMPIA + ",aecho=0.9:0.5:60|110:0.12|0.07"),
    "C_altavoz_estado": ("bm_george", "en-gb", .86, "highpass=f=320,lowpass=f=3400,acompressor=threshold=-26dB:ratio=6:attack=3:release=90,volume=6dB,asoftclip=type=tanh,aecho=0.8:0.6:140|310:0.28|0.14"),
}
# nombre: frase, voz, velocidad, semilla, garganta
ZOMBIES = {
    "1_gordo": ("Spare change?", "am_fenrir", .8, 17, dict(f0=60, boca=.82, lento=2.3, aire=.35, rasp=.95, gemido=.7, caida=.3)),
    "2_flaco": ("Spare change?", "am_puck", .8, 23, dict(f0=112, boca=1.06, lento=2.6, aire=.55, rasp=.8, gemido=.4, tembleque=.4)),
    "3_viejo": ("Spare... change?", "bm_lewis", .8, 31, dict(f0=80, boca=.94, lento=2.1, aire=.8, rasp=.85, gemido=.6, tembleque=.6)),
    "4_monstruo": ("SPARE CHANGE!", "am_fenrir", .75, 41, dict(f0=46, boca=.76, lento=2.8, aire=.4, rasp=1.0, gemido=1.0, caida=.35)),
}


def ff(entra, sale, filtro):
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", entra, "-af", filtro + ",loudnorm=I=-17:TP=-2:LRA=8,aresample=44100", "-ac", "1", sale], check=True)


if __name__ == "__main__":
    modelo, salida = sys.argv[1:3]
    os.makedirs(salida, exist_ok=True)
    k = Kokoro(os.path.join(modelo, "kokoro-v1.0.onnx"), os.path.join(modelo, "voices-v1.0.bin"))
    tmp = os.path.join(salida, "_tmp.wav")
    for nombre, (voz, idioma, vel, filtro) in NARRADORES.items():
        junto = []
        for i, frase in enumerate(FRASES + [REMATE], 1):
            x, sr = k.create(frase, voice=voz, speed=vel, lang=idioma)
            sf.write(tmp, x, sr)
            ff(tmp, os.path.join(salida, "narrador_%s_%d.wav" % (nombre, i)), filtro)
            junto += [x, np.zeros(int(sr * (.9 if i != 8 else 1.6)))]
        sf.write(tmp, np.concatenate(junto), sr)
        ff(tmp, os.path.join(salida, "narrador_%s.wav" % nombre), filtro)
        print(nombre, flush=True)
    for nombre, (frase, voz, vel, semilla, garganta) in ZOMBIES.items():
        x, sr = k.create(frase, voice=voz, speed=vel, lang="en-gb" if voz[0] == "b" else "en-us")
        y = zombi(x.astype(float), sr, semilla, **garganta)
        sf.write(tmp, y, sr)
        ff(tmp, os.path.join(salida, "zombi_%s.wav" % nombre), "bass=g=4:f=110,aecho=0.85:0.5:70|160:0.18|0.1")
        print(nombre, round(len(y) / sr, 2), flush=True)
    os.remove(tmp)
