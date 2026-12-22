"""Motor de auto fluido: TRES bucles largos (6 s) sin costura, a pocas, medias y muchas vueltas.
El juego los cruza según las revoluciones (vehiculo_3d.gd), así ninguno se estira demasiado.
Y el zumbido del auto eléctrico, también largo. Todo sintetizado aquí (nada de nadie).

Sin costura de verdad: todas las ondas dan vueltas enteras en 6 s, y el ruido y los vaivenes se
arman por frecuencias, así que el final empalma solo con el principio (sin fundidos).

    python3 tools/sonidos_fisica/motor_fluido.py
"""
import os
import wave

import numpy as np

SR = 44100
SEG = 6
N = SR * SEG
T = np.arange(N) / SR
SALIDA = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "audio", "sfx")
rnd = np.random.default_rng(11)
HZ = np.fft.rfftfreq(N, 1 / SR)


def ruido(forma):
    """Ruido que se repite sin costura, con el volumen de cada frecuencia dado por forma(hz)."""
    x = np.fft.irfft(forma(HZ) * np.exp(2j * np.pi * rnd.random(len(HZ))), N)
    return x / x.std()


def vaiven(hasta):
    """Un vaivén lento e irregular (frecuencias por debajo de "hasta"), que también empalma."""
    return ruido(lambda f: ((f > 0) & (f < hasta)).astype(float))


def bulto(f, centro, ancho):
    return np.exp(-(np.log2(np.maximum(f, 1.0) / centro) / ancho) ** 2)


def motor(explosiones, brillo, soplido):
    """explosiones por segundo (4 cilindros): 28 = ralentí, 70 = media, 140 = alta."""
    ciclo = explosiones / 4.0   # vuelta completa de los 4 cilindros
    fase = 2 * np.pi * ciclo * T + 0.05 * vaiven(3.0)
    fases = np.random.default_rng(3).random(4000) * 2 * np.pi   # las mismas en los tres: suenan al mismo motor
    x = np.zeros(N)
    for k in range(1, int(brillo * 2.5 / ciclo)):
        f = k * ciclo
        orden = 1.0 if k % 4 == 0 else (0.3 if k % 2 == 0 else 0.13)   # las explosiones mandan; el resto da el "lope"
        tapa = (0.55 * bulto(f, 85, 0.9) + 0.4 * bulto(f, 210, 0.7) + 0.16 * bulto(f, 520, 0.8) + 0.03) / (1 + (f / brillo) ** 3)
        x += orden * tapa * np.sin(k * fase + fases[k])
    x /= x.std()
    # El escape sopla con cada explosión
    pulso = 0.5 + 0.5 * np.cos(4 * fase)
    aire = ruido(lambda f: bulto(f, 260, 1.1) / (1 + (f / brillo) ** 2))
    x = x * (1 + 0.05 * vaiven(2.0)) + soplido * aire * (0.4 + 0.9 * pulso ** 2)
    return np.tanh(x * 0.45)


def electrico():
    x = np.zeros(N)
    for f, a in ((90, 0.6), (180, 0.4), (270, 0.16), (540, 0.12), (1080, 0.04)):
        x += a * (1 + 0.15 * vaiven(1.5)) * np.sin(2 * np.pi * f * T + 0.25 * vaiven(2.0))
    return x + 0.12 * ruido(lambda f: bulto(f, 400, 1.2))


def guardar(nombre, x, rms):
    x = x - x.mean()
    x = x / x.std() * rms
    print(nombre, "pico %.2f" % np.abs(x).max(), "salto en el empalme %.4f" % abs(x[0] - x[-1]))
    with wave.open(os.path.join(SALIDA, nombre + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype(np.int16).tobytes())


guardar("motor_bajo", motor(28, 420, 0.22), 0.2)
guardar("motor_medio", motor(70, 700, 0.25), 0.2)
guardar("motor_alto", motor(140, 1100, 0.3), 0.2)
guardar("motor_electrico_largo", electrico(), 0.16)
