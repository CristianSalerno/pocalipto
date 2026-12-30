"""EL NARRADOR DEL TRAILER con emoción: Chatterbox (Resemble AI, MIT) sí tiene mando de emoción (exageración).
La voz de muestra es sintética (Kokoro am_onyx, hecha acá): no se copia la voz de ninguna persona.

Uso: <python con chatterbox> tools/voces/narrador_emocion.py <muestra.wav> <carpeta de tomas> [frases, por ejemplo 3a 3b]
Deja varias tomas por frase (<frase>_<toma>.wav). Va en la CPU y se corta solo si la compu se queda sin memoria.
"""
import os, re, subprocess, sys
import torch
import torchaudio as ta
from chatterbox.mtl_tts import ChatterboxMultilingualTTS

TOMAS = 4
# nombre: (texto, exageración 0..1+, guía (baja = más lento y suelto), temperatura)
FRASES = {  # un cuento contado por un relator de cine: lento, grave, sin gritar nunca
    "1a": ("This is the story...", .6, .25, .75),
    "1b": ("Of how communism... finally worked.", .65, .25, .75),
    "2a": ("Everyone is happy.", .6, .25, .75),                # tibio, sonriendo
    "2b": ("Nobody has to work.", .6, .25, .75),
    "2c": ("Except... Guido.", .6, .2, .7),                    # se pone serio
    "2d": ("The only one, paying his taxes.", .5, .25, .7),    # con pena
    "3a": ("So Guido decided...", .6, .25, .75),               # nace el héroe
    "3b": ("That everything, belongs to everyone.", .7, .25, .75),
    "3c": ("Especially... the bullets.", .65, .2, .7),         # grave, seco
}


def libre():
    s = subprocess.run(["memory_pressure"], capture_output=True, text=True).stdout
    return int(re.search(r"free percentage: (\d+)", s).group(1))


def cuidar():
    if libre() < 10:
        print("CORTE: queda poca memoria libre", flush=True)
        sys.exit(3)


if __name__ == "__main__":
    muestra, salida = sys.argv[1:3]
    os.makedirs(salida, exist_ok=True)
    torch.set_num_threads(4)
    cargar = torch.load
    torch.load = lambda *a, **k: cargar(*a, **{**k, "map_location": torch.device("cpu")})
    voz = ChatterboxMultilingualTTS.from_pretrained(device="cpu")
    torch.load = cargar
    voz.prepare_conditionals(muestra, exaggeration=.6)
    tope = [100]
    inferir = voz.t3.inference
    voz.t3.inference = lambda *a, **k: inferir(*a, **{**k, "max_new_tokens": tope[0]})
    print("modelo cargado, memoria libre %d %%" % libre(), flush=True)
    for nombre, (texto, emocion, guia, temp) in FRASES.items():
        if sys.argv[3:] and nombre not in sys.argv[3:]:
            continue
        tope[0] = int(25 * (2.5 + .13 * len(texto)))  # 25 fichas = 1 segundo: que no siga hablando de más
        for toma in range(TOMAS):
            cuidar()
            torch.manual_seed(100 * toma + sum(map(ord, texto)))
            with torch.inference_mode():
                x = voz.generate(texto, language_id="en", exaggeration=emocion, cfg_weight=guia, temperature=temp)
            ta.save(os.path.join(salida, "%s_%d.wav" % (nombre, toma)), x.detach().cpu(), voz.sr, encoding="PCM_S", bits_per_sample=16)
            print("%s_%d %.1f s" % (nombre, toma, x.shape[-1] / voz.sr), flush=True)
