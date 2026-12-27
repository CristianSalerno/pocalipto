"""EL NARRADOR DEL COMIENZO (Kokoro-82M, Apache 2.0; corre sin internet). Los textos son los de datos/historia.gd:
si cambias una frase allí, cámbiala aquí y vuelve a generarla.

Uso: <python con kokoro_onnx> tools/voces/narrador_inicio.py <carpeta del modelo> assets/audio/historia
"""
import os, subprocess, sys, tempfile
import soundfile as sf
from kokoro_onnx import Kokoro

FRASES = {
    "1": "This is the story of the last person who worked on Earth.",
    "2": "In a beautiful communist world, where everything belonged to everyone.",
    "3": "Everyone was paid by the State. One by one, the companies left.",
    "4": "Fewer and fewer people paid for it all. Until there was one.",
    "5": "Guzman Barbato still went to work.",
    "5_otro": "One person still went to work.",       # cuando el personaje se llama de otra manera
    "6": "And the money, of course, had to be shared. Because it belonged to everyone.",
}
# Voz de documental: sin graves de más, pareja de volumen
FILTRO = ("highpass=f=75,equalizer=f=220:t=q:w=1:g=1.5,equalizer=f=3000:t=q:w=1:g=1.5,"
          "acompressor=threshold=-20dB:ratio=2.5:attack=8:release=160,loudnorm=I=-18:TP=-2:LRA=6,aresample=44100")

modelo, salida = sys.argv[1:3]
os.makedirs(salida, exist_ok=True)
k = Kokoro(os.path.join(modelo, "kokoro-v1.0.onnx"), os.path.join(modelo, "voices-v1.0.bin"))
for clave, frase in FRASES.items():
    x, sr = k.create(frase, voice="bm_george", speed=.9, lang="en-gb")
    with tempfile.NamedTemporaryFile(suffix=".wav") as t:
        sf.write(t.name, x, sr)
        r = os.path.join(salida, "narrador_%s.wav" % clave)
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", t.name, "-af", FILTRO, "-ac", "1", r], check=True)
    y, sr = sf.read(r)
    os.remove(r)
    sf.write(r[:-4] + ".ogg", y, sr, format="OGG", subtype="VORBIS")
    print(clave, round(len(y) / sr, 2), frase, flush=True)
