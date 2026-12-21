"""Sonidos de las ruedas de la bici según el suelo (21/12/2026, interruptor "bici_suelo").

Pablo: «el sonido de bici es muy monótono y cortito; si cambio de piso, que cambie de ruido (al menos
2 o 3), más sutiles, apenas se escuchen; alguna piedrita cada tanto, también sutil».

Deja en assets/audio/mundo/bici/:
  rueda_asfalto.wav  siseo suave de goma sobre asfalto (síntesis nuestra: ruido filtrado)
  rueda_tierra.wav   crujido de tierra (de sfx/rodadura_bici.wav, SpliceSound, CC0), más suave
  rueda_grava.wav    grava (de sfx/rodadura.wav, OBXJohn, CC0), aligerado para que suene a rueda fina
  rueda_pasto.wav    pasto que roza (pedacitos de pasos/pasto_*.wav, Fission9, CC0, + siseo nuestro)
  piedrita_1..6.wav  una piedrita o un clic suelto (pedacitos de pasos/grava_* y pasos/piedra_*, CC0)

Los bucles se arman "en círculo" (el final empalma con el principio sin costura).
Uso: python3 tools/mundo_vivo/sonido/bici_suelo.py
"""
import os

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt, sosfiltfilt

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
SFX = os.path.join(RAIZ, "assets", "audio", "sfx")
PASOS = os.path.join(RAIZ, "assets", "audio", "mundo", "pasos")
SALIDA = os.path.join(RAIZ, "assets", "audio", "mundo", "bici")
SR = 44100
rng = np.random.default_rng(2112)


def leer(ruta):
    sr, x = wavfile.read(ruta)
    x = x.astype(np.float32)
    if x.ndim > 1:
        x = x.mean(axis=1)
    x /= 32768.0
    assert sr == SR, ruta
    return x


def guardar(nombre, x):
    x = np.clip(x, -1.0, 1.0)
    wavfile.write(os.path.join(SALIDA, nombre), SR, (x * 32767).astype(np.int16))


def rms(x, objetivo):
    return x * (objetivo / max(np.sqrt(np.mean(x ** 2)), 1e-6))


def filtro(x, tipo, corte, orden=2):
    sos = butter(orden, corte, btype=tipo, fs=SR, output="sos")
    return sosfiltfilt(sos, x)


def en_circulo(x, cruce):
    """Cruza el final con el principio para que el bucle no tenga costura."""
    n = len(x) - cruce
    y = x[:n].copy()
    t = np.linspace(0.0, 1.0, cruce)
    y[:cruce] = x[:cruce] * np.sqrt(t) + x[n:] * np.sqrt(1.0 - t)
    return y


def ruido_circular(n, f_baja, f_alta, inclinacion=-0.5):
    """Ruido con el espectro que queremos, hecho en frecuencias (ya empalma solo)."""
    espectro = np.fft.rfft(rng.standard_normal(n))
    f = np.fft.rfftfreq(n, 1.0 / SR)
    f[0] = 1.0
    forma = (f / 1000.0) ** inclinacion
    forma *= 1.0 / (1.0 + (f_baja / f) ** 4)  # corta lo grave
    forma *= 1.0 / (1.0 + (f / f_alta) ** 4)  # corta lo agudo
    return np.fft.irfft(espectro * forma, n)


def vaiven_circular(n, cuanto, ciclos=(1, 3, 7)):
    """Volumen que sube y baja despacio, con vueltas enteras (empalma)."""
    t = np.arange(n) / n
    m = np.zeros(n)
    for c in ciclos:
        m += np.sin(2 * np.pi * (c * t + rng.random()))
    return 1.0 + cuanto * m / len(ciclos)


def asfalto():
    n = SR * 6
    x = ruido_circular(n, 180.0, 2600.0, -0.6)
    x += 0.35 * ruido_circular(n, 2500.0, 6000.0, 0.0)  # un poquito de "sss" de la goma
    x *= vaiven_circular(n, 0.18)
    guardar("rueda_asfalto.wav", rms(x, 0.12))


def tierra():
    x = leer(os.path.join(SFX, "rodadura_bici.wav"))
    x = filtro(x, "lowpass", 4500.0)
    guardar("rueda_tierra.wav", rms(en_circulo(x, SR // 4), 0.12))


def grava():
    x = leer(os.path.join(SFX, "rodadura.wav"))
    x = filtro(x, "highpass", 350.0)  # sin el retumbe de rueda de coche
    x = filtro(x, "lowpass", 7000.0)
    guardar("rueda_grava.wav", rms(en_circulo(x, SR // 4), 0.12))


def pasto():
    n = SR * 6
    trozos = [filtro(leer(os.path.join(PASOS, "pasto_%d.wav" % i)), "highpass", 1200.0) for i in range(1, 7)]
    x = np.zeros(n)
    for _ in range(int(6 * 9)):  # unos 9 roces por segundo, al azar
        t = trozos[rng.integers(len(trozos))]
        largo = int(SR * rng.uniform(0.06, 0.18))
        ini = rng.integers(0, max(1, len(t) - largo))
        pedazo = t[ini:ini + largo] * np.hanning(largo) * rng.uniform(0.25, 1.0)
        donde = rng.integers(n)
        idx = (donde + np.arange(largo)) % n  # en círculo
        x[idx] += pedazo
    x = rms(x, 1.0)
    x += 0.5 * rms(ruido_circular(n, 1800.0, 7000.0, 0.0), 1.0) * vaiven_circular(n, 0.4, (2, 5, 11))
    guardar("rueda_pasto.wav", rms(x, 0.12))


def piedritas():
    fuentes = [("grava", 1), ("grava", 2), ("piedra", 1), ("piedra", 3), ("grava", 1), ("piedra", 5)]
    for k, (tipo, i) in enumerate(fuentes):
        x = filtro(leer(os.path.join(PASOS, "%s_%d.wav" % (tipo, i))), "highpass", 1500.0)
        # El golpecito más fuerte, cortito (unos 60-90 ms) y con la cola apagada
        env = np.abs(x)
        picos = np.argsort(env)[::-1]
        pico = int(picos[min(k * 150, len(picos) - 1)])  # (cada uno, un pico distinto)
        largo = int(SR * rng.uniform(0.06, 0.09))
        ini = max(0, pico - int(SR * 0.004))
        p = x[ini:ini + largo].copy()
        caida = np.exp(-np.linspace(0, 6, len(p)))
        caida[: int(SR * 0.002)] *= np.linspace(0, 1, int(SR * 0.002))
        p *= caida
        p /= max(np.max(np.abs(p)), 1e-6)
        guardar("piedrita_%d.wav" % (k + 1), p * 0.5)


if __name__ == "__main__":
    os.makedirs(SALIDA, exist_ok=True)
    asfalto()
    tierra()
    grava()
    pasto()
    piedritas()
    print("listo:", sorted(os.listdir(SALIDA)))
