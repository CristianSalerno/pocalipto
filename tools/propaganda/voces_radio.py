"""LAS VOCES DE LA RADIO, con Kokoro (Apache 2.0): lee datos/radio.gd y deja un .ogg por texto en
assets/audio/radio/voz/. Cada emisora tiene su locutor y todo pasa por un filtro de radio vieja (sin graves ni
agudos, algo saturada). La letra chica de los anuncios se lee aparte, a toda velocidad.

Uso: <python con kokoro_onnx> tools/propaganda/voces_radio.py <carpeta del modelo> [id id ...]   (sin id: todas)
"""
import os, re, subprocess, sys, tempfile
import numpy as np
import soundfile as sf
from kokoro_onnx import Kokoro

SR = 44100
RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
SALIDA = os.path.join(RAIZ, "assets/audio/radio/voz")
# quién: (voz de Kokoro, velocidad, tono: menos de 1 = más grave)
VOCES = {
    "noticias": ("am_onyx", .92, .93),
    "musica": ("am_michael", .95, .95),
    "anuncio": ("am_puck", 1.05, 1.),
    "charla": ("bm_george", .92, .97),
    "vecino": ("am_fenrir", .9, .92),
    "vecina": ("bf_emma", .9, 1.),
}


def leer():
    """(id, quién, texto, letra chica) de cada entrada de datos/radio.gd"""
    lista, tema = [], ""
    for r in open(os.path.join(RAIZ, "datos/radio.gd"), encoding="utf-8"):
        m = re.match(r"const (\w+) := \[", r)
        if m:
            tema = m[1]
        m = re.search(r'\{"id": "(\w+)", "texto": "([^"]*)"', r)
        if not m:
            continue
        chica, voz = re.search(r'"chica": "([^"]*)"', r), re.search(r'"voz": "(\w+)"', r)
        lista.append((m[1], voz[1] if voz else "anuncio" if tema == "ANUNCIOS" else "noticias", m[2], chica[1] if chica else ""))
    return lista


def decir(k, texto, voz, vel, tono):
    x, sr = k.create(texto, voice=voz, speed=vel / tono, lang="en-gb" if voz[0] == "b" else "en-us")
    fuerte = np.flatnonzero(np.abs(x) > .012)
    return x[max(fuerte[0] - 500, 0):fuerte[-1] + 1800], sr


def hacer(k, tmp, nombre, quien, texto, chica):
    voz, vel, tono = VOCES[quien]
    x, sr = decir(k, texto, voz, vel, tono)
    if chica:
        y, _ = decir(k, chica, voz, 1.75, tono)
        x = np.concatenate([x, np.zeros(int(sr * .12)), y * .8])
    wav = os.path.join(tmp, "x.wav")
    x = x * (.14 / np.sqrt(np.mean(x[np.abs(x) > .02] ** 2)))
    sf.write(wav, np.clip(x, -1, 1), sr)
    filtro = ("asetrate=%d,aresample=%d,highpass=f=260,lowpass=f=4300,equalizer=f=1700:t=q:w=1:g=4,"
              "acompressor=threshold=-20dB:ratio=5:attack=4:release=120:makeup=2,alimiter=limit=0.8" % (sr * tono, SR))
    # libvorbis no está en todos los ffmpeg: el .ogg lo escribe soundfile
    sale = os.path.join(tmp, "y.wav")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", wav, "-af", filtro, "-ac", "1", sale], check=True)
    y, _ = sf.read(sale)
    y = np.tanh(y * 1.5) / 1.5
    y += np.random.default_rng(len(texto)).normal(0, .0025, len(y))  # el soplido
    y *= .15 / np.sqrt(np.mean(y[np.abs(y) > .02] ** 2))
    y = np.clip(y, -.95, .95)
    with sf.SoundFile(os.path.join(SALIDA, nombre + ".ogg"), "w", SR, 1, format="OGG", subtype="VORBIS") as f:
        for i in range(0, len(y), 8192):  # a trozos: de una vez, soundfile se cae con los largos
            f.write(y[i:i + 8192])
    print("%s  %-8s %5.2f s  %s" % (nombre, quien, len(y) / SR, texto), flush=True)


if __name__ == "__main__":
    modelo, pedidos = sys.argv[1], sys.argv[2:]
    k = Kokoro(os.path.join(modelo, "kokoro-v1.0.onnx"), os.path.join(modelo, "voices-v1.0.bin"))
    with tempfile.TemporaryDirectory() as tmp:
        for nombre, quien, texto, chica in leer():
            if not pedidos or nombre in pedidos:
                hacer(k, tmp, nombre, quien, texto, chica)
