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


# ---------------------------------------------------------------------------------------------- capas de tensión (lote 10)

def _envolver(y: np.ndarray, n: int) -> np.ndarray:
    """Deja `n` muestras exactas: lo que sobra al final se suma al principio (los ecos de la vuelta)."""
    sale = y[:n].copy()
    resto = y[n:]
    sale[:len(resto)] += resto[:n]
    return sale


def _bombo(sr: int, f=50.0, largo=0.45) -> np.ndarray:
    t = np.arange(int(largo * sr)) / sr
    return np.sin(2 * np.pi * f * t * (1 + 1.5 * np.exp(-t * 40))) * np.exp(-t * 9) * (1 - np.exp(-t * 800))


def _tambor(sr: int, f: float, semilla: int, largo=0.3) -> np.ndarray:
    t = np.arange(int(largo * sr)) / sr
    cuerpo = np.sin(2 * np.pi * f * t * (1 + 0.4 * np.exp(-t * 25))) * np.exp(-t * 14)
    piel = _filtro(_ruido(len(t), semilla), sr, "band", [f * 2, f * 8]) * np.exp(-t * 40) * 0.4
    return cuerpo + piel


def fondo(sr: int):
    """Base inquietante permanente: un zumbido grave que late despacio, aire que sube y baja y quejidos de metal lejos."""
    largo = 40.5

    def canal(n, s):
        t = np.arange(n) / sr
        dron = sum(np.sin(2 * np.pi * f * t + s) * a for f, a in ((41.2, 0.5), (41.6, 0.4), (61.7, 0.25), (82.9, 0.12)))
        dron *= 0.7 + 0.3 * np.sin(2 * np.pi * t / 13.5 + s)
        aire = _filtro(_ruido(n, s + 30), sr, "band", [180.0, 700.0]) * 0.25 * (0.5 + 0.5 * np.sin(2 * np.pi * t / 9.0 + s * 3))
        metal = np.zeros(n)
        rng = np.random.default_rng(s + 40)
        for t0 in rng.uniform(2, largo - 6, 3):
            a, b = int(t0 * sr), int((t0 + 5) * sr)
            tt = t[a:b] - t0
            f0 = rng.uniform(300, 520)
            metal[a:b] += np.sin(2 * np.pi * (f0 + 12 * np.sin(tt * 1.3)) * tt) * np.sin(np.pi * tt / 5) ** 2 * 0.08
        return dron + aire + metal
    y = _estereo(sr, largo, 50, canal)
    return _normal(_cerrar_bucle(y, sr, 1.0), 0.06), True


def inquietud(sr: int):
    """Tono de inquietud: notas agudas pegadas (segundas menores) que tiemblan, y un roce de arco que crece y se va."""
    largo = 30.5

    def canal(n, s):
        t = np.arange(n) / sr
        nube = sum(np.sin(2 * np.pi * f * t + s * k) * (0.6 + 0.4 * np.sin(2 * np.pi * t / (5.0 + k) + s)) for k, f in
                   enumerate((830.6, 880.0, 932.3, 587.3)))
        temblor = 1 + 0.25 * np.sin(2 * np.pi * 5.5 * t)
        arco = _filtro(_ruido(n, s + 60), sr, "band", [1100.0, 1500.0]) * 2.0 * np.sin(np.pi * t / largo) ** 2
        return nube * temblor * 0.25 + arco
    y = _estereo(sr, largo, 60, canal)
    return _normal(_cerrar_bucle(y, sr, 1.0), 0.05), True


def pulso(sr: int):
    """Pulso: un golpe grave como un corazón grande, a 66 por minuto, con un tic apagado entre medio."""
    bpm, tiempos = 66.0, 16
    paso = 60.0 / bpm
    n = int(round(paso * tiempos * sr))
    y = np.zeros(n + sr)
    for k in range(tiempos):
        a = int(k * paso * sr)
        b = _bombo(sr, 46.0, 0.6) * (1.0 if k % 4 == 0 else 0.7)
        y[a:a + len(b)] += b
        tic = _filtro(_ruido(int(0.04 * sr), k), sr, "band", [2500, 5000]) * np.exp(-np.linspace(0, 8, int(0.04 * sr))) * 0.08
        c = int((k + 0.5) * paso * sr)
        y[c:c + len(tic)] += tic
    t = np.arange(len(y)) / sr
    y += np.sin(2 * np.pi * 41.2 * t) * 0.08
    y = _envolver(y, n)
    return _normal(np.stack([y, y], axis=1), 0.09), True


def persecucion(sr: int):
    """Persecución: tambores a 132 por minuto, un bajo que machaca y golpes de metal en cada compás."""
    bpm, tiempos = 132.0, 32
    paso = 60.0 / bpm
    n = int(round(paso * tiempos * sr))
    izq, der = np.zeros(n + sr), np.zeros(n + sr)
    patron = [1, 0, 0.6, 0, 1, 0.5, 0.6, 0.3]
    for k in range(tiempos * 2):  # corcheas
        a = int(k * paso / 2 * sr)
        fuerza = patron[k % 8]
        if fuerza:
            tom = _tambor(sr, 90.0 if k % 4 == 0 else 130.0, k) * fuerza
            izq[a:a + len(tom)] += tom * (1.0 if k % 2 == 0 else 0.6)
            der[a:a + len(tom)] += tom * (0.6 if k % 2 == 0 else 1.0)
        bajo_t = np.arange(int(paso / 2 * 0.9 * sr)) / sr
        nota = 41.2 if (k // 8) % 4 != 3 else 46.2
        bajo = np.sign(np.sin(2 * np.pi * nota * bajo_t)) * np.exp(-bajo_t * 6) * 0.35
        bajo = _filtro(bajo, sr, "low", 300.0)
        izq[a:a + len(bajo)] += bajo
        der[a:a + len(bajo)] += bajo
        if k % 16 == 0:
            mt = np.arange(int(1.2 * sr)) / sr
            metal = sum(np.sin(2 * np.pi * f * mt) for f in (523.0, 739.0, 1187.0)) * np.exp(-mt * 4) * 0.12
            izq[a:a + len(metal)] += metal
            der[a:a + len(metal)] += metal * 0.8
    y = np.stack([_envolver(izq, n), _envolver(der, n)], axis=1)
    return _normal(y, 0.12), True


def subida(sr: int):
    """Subida para los sustos falsos: ruido y una nota que suben durante 5 s y se cortan de golpe (y no pasa nada)."""
    largo = 5.0
    n = int(largo * sr)
    t = np.arange(n) / sr
    fuerza = (t / largo) ** 2.5
    f = 200 * (8 ** (t / largo))
    nota = np.sin(2 * np.pi * np.cumsum(f) / sr) * 0.3
    soplo = _filtro(_ruido(n, 70), sr, "band", [400.0, 3000.0]) * 0.6
    y = (nota + soplo) * fuerza
    y[-int(0.01 * sr):] *= np.linspace(1, 0, int(0.01 * sr))
    y = np.stack([y, np.roll(y, 120)], axis=1)
    return y / np.abs(y).max() * 0.7, False


def alivio(sr: int):
    """Alivio: un acorde suave y cálido que aparece despacio y se va (después de escapar)."""
    largo = 9.0
    n = int(largo * sr)
    t = np.arange(n) / sr
    env = np.sin(np.pi * np.clip(t / largo, 0, 1)) ** 2
    acorde = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((220.0, 0.5), (277.2, 0.35), (329.6, 0.35), (440.0, 0.15)))
    y = acorde * env
    y = np.stack([y, np.roll(y, 300)], axis=1)
    return _normal(y, 0.06), False
