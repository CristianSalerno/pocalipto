"""Sonidos hechos con números (numpy + scipy) para lo que no se consigue grabado o conviene controlar a mano:
fondos de interior y de barrio, capas de tensión, latidos, ramitas que se quiebran, botellas...
Cada función recibe la frecuencia de muestreo y devuelve (muestras, es_bucle). Mono = vector; estéreo = (n, 2).
La usa armar.py. Todo es aleatorio pero con semilla fija: sale siempre igual.
"""
import numpy as np
from scipy.signal import butter, sosfilt, sosfiltfilt


def _ruido(n: int, semilla: int) -> np.ndarray:
    return np.random.default_rng(semilla).standard_normal(n)


def _filtro(x: np.ndarray, sr: int, tipo: str, hz) -> np.ndarray:
    return sosfiltfilt(butter(2, hz, tipo, fs=sr, output="sos"), x, axis=0)


def _marron(n: int, semilla: int) -> np.ndarray:
    """Ruido grave y redondo (como un cuarto vacío o el rumor lejano de una ciudad)."""
    x = np.cumsum(_ruido(n, semilla))
    x -= np.convolve(x, np.ones(4096) / 4096, mode="same")  # sin la deriva que tiene la suma
    return x / (np.abs(x).max() + 1e-9)


def _cerrar_bucle(y: np.ndarray, sr: int, cruce=0.5) -> np.ndarray:
    """Cruza el final con el principio para que el bucle no tenga costura."""
    c = int(cruce * sr)
    t = np.linspace(0, 1, c)
    if y.ndim > 1:
        t = t[:, None]
    cabeza = y[:c] * np.sqrt(t) + y[-c:] * np.sqrt(1 - t)
    return np.concatenate([cabeza, y[c:-c]])


def _normal(y: np.ndarray, rms: float) -> np.ndarray:
    y = y * rms / (np.sqrt(np.mean(y * y)) + 1e-9)
    pico = np.abs(y).max()
    return y * (0.95 / pico) if pico > 0.95 else y


def _estereo(sr: int, largo: float, semilla: int, hacer) -> np.ndarray:
    n = int(largo * sr)
    return np.stack([hacer(n, semilla), hacer(n, semilla + 1)], axis=1)


# ---------------------------------------------------------------------------------------------- ambientes

def interior(sr: int):
    """Tono de habitación: aire quieto, un zumbido eléctrico muy suave y algún crujido lejano."""
    largo = 20.5

    def canal(n, s):
        aire = _filtro(_marron(n, s), sr, "low", 400.0) * 0.6
        t = np.arange(n) / sr
        zumbido = (np.sin(2 * np.pi * 50 * t) * 0.03 + np.sin(2 * np.pi * 100 * t) * 0.02) * (1 + 0.3 * np.sin(t * 0.7))
        return aire + zumbido
    y = _estereo(sr, largo, 10, canal)
    return _normal(_cerrar_bucle(y, sr), 0.05), True


def barrio(sr: int):
    """Barrio abandonado: rumor grave que sube y baja, viento colándose entre casas y un silbido lejano."""
    largo = 24.5

    def canal(n, s):
        t = np.arange(n) / sr
        rumor = _filtro(_marron(n, s), sr, "low", 180.0)
        ola = 0.6 + 0.4 * np.sin(2 * np.pi * t / 11.0 + s)
        viento = _filtro(_ruido(n, s + 7), sr, "band", [300.0, 1200.0]) * 0.08 * (0.5 + 0.5 * np.sin(2 * np.pi * t / 7.3 + s * 2))
        silbido = np.sin(2 * np.pi * (620 + 15 * np.sin(t * 0.9)) * t) * 0.012 * np.clip(np.sin(2 * np.pi * t / 12.0), 0, 1) ** 3
        return rumor * ola + viento + silbido
    y = _estereo(sr, largo, 20, canal)
    return _normal(_cerrar_bucle(y, sr), 0.08), True


# ---------------------------------------------------------------------------------------------- ruiditos y cuerpo

def ramita(sr: int, semilla: int):
    """Una ramita que se quiebra bajo un pie: dos o tres chasquidos secos muy seguidos y un crujido corto."""
    rng = np.random.default_rng(100 + semilla)
    y = np.zeros(int(0.35 * sr))
    t0 = 0.01
    for k in range(rng.integers(2, 4)):
        n = int(rng.uniform(0.006, 0.02) * sr)
        golpe = _ruido(n, semilla * 10 + k) * np.exp(-np.linspace(0, 9, n))
        golpe = _filtro(golpe, sr, "band", [rng.uniform(900, 1600), rng.uniform(4000, 7000)])
        a = int(t0 * sr)
        y[a:a + n] += golpe * rng.uniform(0.5, 1.0)
        t0 += rng.uniform(0.015, 0.06)
    cola = _filtro(_ruido(len(y), semilla + 77), sr, "band", [600, 3000]) * np.exp(-np.linspace(0, 14, len(y))) * 0.15
    y += cola
    return y / np.abs(y).max() * 0.8, False


def botella(sr: int, semilla: int):
    """Una botella que alguien toca o patea: tintineo de vidrio y, a veces, cómo rueda un poco."""
    rng = np.random.default_rng(200 + semilla)
    largo = 1.4
    t = np.arange(int(largo * sr)) / sr
    y = np.zeros(len(t))
    base = rng.uniform(1700, 2600)
    golpes = [0.0] + ([0.18, 0.33] if semilla != 1 else [0.12])
    for k, t0 in enumerate(golpes):
        tt = np.clip(t - t0, 0, None)
        env = np.exp(-tt * rng.uniform(9, 16)) * (t >= t0)
        for parcial, peso in ((1.0, 1.0), (2.76, 0.5), (5.4, 0.25)):
            y += np.sin(2 * np.pi * base * parcial * tt) * env * peso * (0.6 ** k)
    rodar = _filtro(_ruido(len(t), semilla + 9), sr, "band", [2000, 6000]) * 0.04 * np.exp(-t * 2) * (t > 0.3)
    y += rodar
    return y / np.abs(y).max() * 0.7, False


def latido(sr: int):
    """Un latido (pum-pum) grave y sordo. El juego lo repite más rápido o más lento según el susto."""
    t = np.arange(int(0.6 * sr)) / sr
    y = np.zeros(len(t))
    for t0, f, fuerza in ((0.0, 55.0, 1.0), (0.2, 48.0, 0.7)):
        tt = np.clip(t - t0, 0, None)
        env = (1 - np.exp(-tt * 300)) * np.exp(-tt * 18) * (t >= t0)
        y += np.sin(2 * np.pi * f * tt * (1 + 0.3 * np.exp(-tt * 30))) * env * fuerza
    return y / np.abs(y).max() * 0.9, False
