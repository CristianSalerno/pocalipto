"""Genera los sonidos de la lluvia: limpiaparabrisas, gotas y la lluvia según dónde cae.

Los FONDOS (calle, hojas, chapa, charcos, agua) salen de grabaciones reales que ya están en el juego, todas CC0
(assets/audio/clima/lluvia.wav, lluvia_techo.wav y assets/audio/mundo/ambiente/lluvia.ogg): se ecualizan para cada
lugar. Antes eran miles de gotas sintéticas y sonaban a chicharra. Las GOTAS sueltas y la escobilla se sintetizan.
Se guardan en assets/audio/mundo/lluvia/ (.wav) y en assets/audio/mundo/entorno/ (.ogg).

Uso (desde la carpeta del proyecto; necesita ffmpeg):
    python3 tools/sonidos_lluvia/generar.py
"""
import os
import subprocess
import wave

import numpy as np
import soundfile
from scipy import signal

SR = 44100
AUDIO = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio")
SALIDA = os.path.join(AUDIO, "mundo", "lluvia")
ENTORNO = os.path.join(AUDIO, "mundo", "entorno")
rnd = np.random.default_rng(30)


def guardar(nombre, x, pico=0.8):
    x = np.asarray(x, dtype=np.float64)
    x = x - np.mean(x)
    x = x / (np.max(np.abs(x)) or 1.0) * pico
    os.makedirs(SALIDA, exist_ok=True)
    with wave.open(os.path.join(SALIDA, nombre + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())
    print("ok", nombre, f"{len(x) / SR:.2f} s")


def filtro(x, hz, tipo, orden=2):
    return signal.sosfilt(signal.butter(orden, np.array(hz) / (SR / 2), tipo, output="sos"), x)


def ruido(n):
    return rnd.standard_normal(n)


def campana(n, sube, baja):
    """0 → 1 → 0 con subida y bajada en partes del total."""
    t = np.linspace(0, 1, n)
    return np.clip(t / sube, 0, 1) ** 1.5 * np.clip((1 - t) / baja, 0, 1) ** 1.5


def gota(cuerpo, brillo, dura=0.16, burbuja=0.35):
    """Una gota: el golpecito apagado del agua y, un instante después, una burbuja corta y grave casi sin tono.
    (La de antes era un tono que subía: sonaba a "piu" de videojuego.)"""
    n = int(dura * SR)
    t = np.arange(n) / SR
    golpe = filtro(ruido(n + 500), [cuerpo * 0.6, brillo], "band")[500:] * np.exp(-t / rnd.uniform(0.004, 0.009))
    golpe /= np.max(np.abs(golpe))
    cola = filtro(ruido(n + 500), [cuerpo, brillo * 0.6], "band")[500:] * np.exp(-t / 0.028)
    cola /= np.max(np.abs(cola))
    b = np.zeros(n)
    for _ in range(3):  # tres burbujas flojas y desafinadas entre sí: ninguna nota manda
        ini = int(rnd.uniform(0.004, 0.022) * SR)
        tt = t[:n - ini]
        f = cuerpo * rnd.uniform(0.7, 1.6) * (1.0 + 0.08 * np.clip(tt / 0.03, 0, 1))
        b[ini:] += np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-tt / rnd.uniform(0.006, 0.014)) * np.clip(tt / 0.002, 0, 1) * rnd.uniform(0.4, 1.0)
    x = golpe + cola * 0.18 + b * burbuja
    return x * np.clip(t / 0.0006, 0, 1) * np.clip((dura - t) / 0.03, 0, 1)


# --- Limpiaparabrisas: la goma barre agua (siseo) y el motorcito empuja, sin chillar
for i in (1, 2):
    n = int(0.62 * SR)
    t = np.arange(n) / SR
    e = campana(n, 0.35, 0.45)
    agua = filtro(ruido(n), [500 if i == 1 else 420, 3200], "band") * e
    agua *= 1.0 + 0.25 * filtro(ruido(n), 30, "low") * 12
    goma = filtro(ruido(n), [170, 330], "band") * e * 1.6
    zumba = (np.sin(2 * np.pi * 92 * t) + 0.4 * np.sin(2 * np.pi * 184 * t)) * campana(n, 0.15, 0.2) * 0.07
    tope = np.zeros(n)
    m = int(0.09 * SR)
    ini = n - int(0.13 * SR)
    tt = np.arange(m) / SR
    tope[ini:ini + m] = np.sin(2 * np.pi * (120 if i == 1 else 98) * tt) * np.exp(-tt / 0.018) * 0.5
    x = agua * 0.5 + goma * 0.5 + zumba + tope
    guardar(f"escobilla_{i}", x * np.clip((1 - np.linspace(0, 1, n)) / 0.04, 0, 1), 0.7)

def leer(ruta):
    """Una grabación del juego, en mono y a 44,1 kHz."""
    crudo = subprocess.run(["ffmpeg", "-v", "error", "-i", os.path.join(AUDIO, ruta), "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
        capture_output=True, check=True).stdout
    return np.frombuffer(crudo, np.float32).astype(np.float64)


def color(x, puntos):
    """Ecualiza: puntos = [(hz, dB), ...], con rectas entre uno y otro."""
    f = np.fft.rfftfreq(len(x), 1 / SR)
    hz, db = zip(*puntos)
    return np.fft.irfft(np.fft.rfft(x) * 10 ** (np.interp(np.log10(np.maximum(f, 1)), np.log10(hz), db) / 20), len(x))


def bucle(x, seg, desde):
    """Un trozo que empalma consigo mismo (1,5 s de mezcla pareja)."""
    n, f = int(seg * SR), int(1.5 * SR)
    r = np.take(x, np.arange(int(desde * SR), int(desde * SR) + n + f), mode="wrap").copy()
    k = np.linspace(0, np.pi / 2, f)
    r[:f] = r[:f] * np.sin(k) + r[n:] * np.cos(k)
    return r[:n]


def nivel(x, rms, techo=0.7):
    """Al volumen pedido, con los picos redondeados (ninguna gota salta por encima)."""
    x = x / np.sqrt(np.mean(x * x)) * rms
    return np.tanh(x / techo) * techo


def guardar_ogg(nombre, x):
    soundfile.write(os.path.join(ENTORNO, nombre + ".ogg"), x.astype(np.float32), SR, format="OGG", subtype="VORBIS")
    print("ok", nombre)


def reparte(seg, cuantas, hacer, dibujo=2.0):
    """Gotas sueltas al azar, en bucle sin costura; casi todas flojas."""
    x = np.zeros(int(seg * SR))
    for _ in range(cuantas):
        g = hacer() * rnd.uniform(0.15, 1.0) ** dibujo
        x[(np.arange(len(g)) + rnd.integers(len(x))) % len(x)] += g
    return x


# --- Gotas sueltas: en un charco y la gorda que cae de una rama
for i, (cuerpo, brillo) in enumerate([(420, 2600), (520, 3200), (640, 3600), (460, 2900), (750, 4000)]):
    guardar(f"gota_charco_{i + 1}", gota(cuerpo, brillo, 0.2), 0.45)
for i, (cuerpo, brillo) in enumerate([(300, 1900), (360, 2300), (430, 2600), (330, 2100)]):
    x = gota(cuerpo, brillo, 0.16, 0.12)
    guardar_ogg(f"gota_hoja_{i + 1}", x / np.max(np.abs(x)) * 0.35)

# --- La lluvia según dónde cae: la grabación real con el color de cada lugar
campo = leer("clima/lluvia.wav")
fina = leer("mundo/ambiente/lluvia.ogg")
techo = leer("clima/lluvia_techo.wav")
SIN_GRAVES = [(20, -60), (90, -30), (200, -8)]  # el retumbo del micrófono, afuera
CALLE = SIN_GRAVES + [(500, -1), (2500, 1), (6000, 0), (12000, -8)]
HOJAS = SIN_GRAVES + [(400, 1), (1500, 1), (3500, -5), (9000, -16)]
for nombre, puntos, rms in (("lluvia_calle", CALLE, 0.10), ("lluvia_hojas", HOJAS, 0.10)):
    guardar_ogg(nombre, np.stack([nivel(bucle(color(campo if lado else fina, puntos), 14.0, 2.0 + 5.0 * lado), rms) for lado in (0, 1)], axis=1))
# En el auto: el tamborileo grave del techo grabado y, muy por detrás, la lluvia de afuera
sordo = color(techo, [(20, -60), (70, -20), (160, 0), (700, 3), (1200, 0)])
lejos = color(campo, SIN_GRAVES + [(900, -3), (2500, -9), (8000, -22)])
guardar_ogg("lluvia_chapa", np.stack([nivel(nivel(bucle(sordo, 14.0, 1.0 + 4.0 * lado), 0.10) + nivel(bucle(lejos, 14.0, 3.0 + 6.0 * lado), 0.05), 0.10)
    for lado in (0, 1)], axis=1))


def guardar_fondo(nombre, x, rms):
    x = nivel(x, rms)
    guardar(nombre, x, np.max(np.abs(x)))


# --- Sobre el lago (pareja y suave), sobre charcos (con alguna gota cerca) y el goteo de cuando ya paró
guardar_fondo("lluvia_agua", bucle(color(fina, SIN_GRAVES + [(400, 2), (1200, 0), (4000, -5), (10000, -14)]), 14.0, 6.0), 0.10)
charcos = nivel(bucle(color(campo, SIN_GRAVES + [(600, 0), (3000, 0), (9000, -8)]), 13.0, 11.0), 0.08)
sueltas = reparte(13.0, 90, lambda: gota(rnd.uniform(380, 800), rnd.uniform(2200, 4200), 0.16))
guardar_fondo("lluvia_charcos", charcos + sueltas * 0.10, 0.08)
goteo = reparte(17.0, 60, lambda: gota(rnd.uniform(280, 620), rnd.uniform(1700, 3400), 0.18, 0.2))
guardar("goteo", goteo, 0.40)
