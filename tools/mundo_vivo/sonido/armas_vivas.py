"""SONIDO DE LAS ARMAS SOVIÉTICAS (interruptor "tiros_vivos"): tiro por capas, colas por lugar, tiro lejano, mecánica,
vainas por calibre y suelo, impactos, bala cercana y marca de acierto. Todo es síntesis propia (numpy + scipy).
Los sonidos de antes siguen en armas.py y sovietico.py (los usan las armas viejas y el interruptor apagado).
Uso: python3 tools/mundo_vivo/sonido/armas_vivas.py [grupo...]    -> assets/audio/mundo/armas/  (necesita soundfile)
     grupos: tiros mecanica vainas impactos estilo   (sin nada: todos)
Cada archivo tiene su propia semilla (sale del nombre): rehacer uno no cambia los demás.

Cómo se arma un tiro (lo que hace una explosión de verdad, exagerado como lo oye quien dispara):
  chasquido  onda de choque de menos de 1 ms con mucho agudo (en la Makarov no es supersónica: es solo la boca)
  cuerpo     ruido por octavas; cada octava se apaga a su ritmo (los agudos primero): eso da el "crac-bum"
  peso       un grave que cae de tono
  suelo      la misma onda rebotada en el piso, unos milisegundos después
  mecánica   corredera o portacerrojo que va y vuelve (escopeta y Mosin no tienen)
  cola       archivo APARTE, en estéreo: el mismo tiro pasado por campo, calle o interior. Suena a la vez que el tiro."""
import os
import sys
import zlib

import numpy as np
import soundfile
from scipy.signal import butter, fftconvolve, resample_poly, sosfilt, sosfiltfilt

HZ = 44100
SALIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "assets", "audio", "mundo", "armas")
OCTAVAS = [(30, 60), (60, 120), (120, 250), (250, 500), (500, 1000), (1000, 2000), (2000, 4000), (4000, 8000), (8000, 17000)]
azar = np.random.default_rng(0)


# ------------------------------------------------------------------------------------------------ herramientas

def t(seg):
    return np.arange(int(HZ * seg)) / HZ


def filtro(x, tipo, f, orden=2):
    return sosfilt(butter(orden, f, tipo, fs=HZ, output="sos"), x, axis=0)


def banda(seg, bajo, alto, canales=0):
    """Ruido entre dos frecuencias, de fuerza media 1 y ya en marcha desde la primera muestra."""
    n, m = int(HZ * seg), 4000
    x = azar.standard_normal((n + m, canales) if canales else n + m)
    x = sosfiltfilt(butter(2, [bajo, min(alto, 20000)], "band", fs=HZ, output="sos"), x, axis=0)[m // 2:m // 2 + n]
    return x / (np.sqrt(np.mean(x * x)) + 1e-9)


def poner(x, y, en, cuanto=1.0):
    k = int(en * HZ)
    n = min(len(y), len(x) - k)
    if n > 0:
        x[k:k + n] += y[:n] * cuanto


def apretar(x, fuerza):
    """Satura (como una cinta o un micrófono al límite) a 4 veces la frecuencia, para que no ensucie los agudos."""
    y = np.tanh(resample_poly(x, 4, 1, axis=0) * fuerza)
    return resample_poly(y, 1, 4, axis=0)[:len(x)]


def vario(x, cuanto):
    return x * azar.uniform(1 - cuanto, 1 + cuanto)


def db(x):
    return 10 ** (x / 20)


def modos(seg, base, n, caida, abre=6.0, cae=0.7):
    """Metal que canta: `n` tonos sin relación musical entre sí, de `base` a `base`×`abre`; los agudos duran menos."""
    a = t(seg)
    y = np.zeros(len(a))
    for k in range(n):
        f = base * (1 + (abre - 1) * (k / max(1, n - 1)) ** 1.3) * azar.uniform(0.94, 1.06)
        if f < 17000:
            y += np.sin(2 * np.pi * f * a + azar.random() * 6.28) * np.exp(-a / (caida * (base / f) ** 0.6)) \
                * azar.uniform(0.4, 1.0) / (1 + k) ** cae
    return y


def toque(seg, bajo, alto, caida, sube=0.0001):
    a = t(seg)
    return banda(seg, bajo, alto) * np.exp(-a / caida) * np.minimum(1, (a + 1 / HZ) / sube)


def granos(seg, cuantos, bajo, alto, largo, desde=0.0, reparte=1.6):
    """Muchos golpecitos sueltos (tierra, esquirlas, vidrio): más al principio, menos al final."""
    x = np.zeros(int(seg * HZ))
    for en in desde + (seg - desde) * azar.random(cuantos) ** reparte:
        f = azar.uniform(bajo, alto)
        poner(x, toque(0.03, f * 0.6, f * 1.6, vario(largo, 0.5)), en, azar.uniform(0.15, 1.0) * (1 - en / seg) ** 1.2)
    return x


def con(x, y, cuanto):
    poner(x, y, 0, cuanto)
    return x


def guardar(nombre, x, pico):
    """`pico` = lo más alto que llega (1 = tope). Lo largo va en OGG, lo corto en WAV (arranca sin gastar)."""
    x = filtro(x, "high", 28)
    n = min(len(x), int(0.02 * HZ))
    x[-n:] *= np.linspace(1, 0, n) if x.ndim == 1 else np.linspace(1, 0, n)[:, None]
    x = x / np.abs(x).max() * pico
    if len(x) <= 1.2 * HZ and x.ndim == 1:
        soundfile.write(os.path.join(SALIDA, nombre + ".wav"), x, HZ, "PCM_16")
        return
    with soundfile.SoundFile(os.path.join(SALIDA, nombre + ".ogg"), "w", HZ, 1 if x.ndim == 1 else 2, "VORBIS", format="OGG",
                             compression_level=0.5) as f:
        for i in range(0, len(x), 8192):
            f.write(x[i:i + 8192])


def serie(nombre, cuantas, hacer, pico):
    global azar
    for i in range(1, cuantas + 1):
        azar = np.random.default_rng(zlib.crc32(("%s_%d" % (nombre, i)).encode()))
        guardar("%s_%d" % (nombre, i), hacer(), pico)


# ------------------------------------------------------------------------------------------------ piezas de metal

def pieza(base, caida=0.02, cuerpo=420, peso=0.5, brillo=1.0, botes=3, seg=0.3):
    """Dos piezas de acero que se encuentran. No es un "clin" limpio: pega, rebota en milésimas y suena el arma entera."""
    x = np.zeros(int(seg * HZ))
    en, fuerza = 0.0, 1.0
    for _ in range(botes):
        g = toque(0.05, 1800, 12000, 0.0009) * 0.75 * brillo + toque(0.05, 700, 5000, 0.003) * 0.5
        poner(x, g, en, fuerza)
        poner(x, modos(seg * 0.9, vario(base, 0.03), 9, caida), en, fuerza * 0.42)
        en += azar.uniform(0.003, 0.009)
        fuerza *= azar.uniform(0.3, 0.5)
    poner(x, modos(seg * 0.9, vario(cuerpo, 0.04), 5, 0.016, 4.0, 0.5), 0.0, peso)
    poner(x, toque(0.12, 110, 420, 0.014), 0.0, peso * 0.6)
    return x


def roce(seg, bajo, alto, forma=(0.3, 0.3), grano=0.6):
    """Metal que corre sobre metal: ruido áspero, a tirones."""
    x = banda(seg, bajo, alto)
    a = np.abs(banda(seg, 25, 190))
    n = len(x)
    e = np.minimum(1, np.linspace(0, 1, n) / forma[0]) * np.minimum(1, np.linspace(1, 0, n) / forma[1])
    return x * (1 - grano + grano * a) * e


def tela(seg, fuerza=1.0):
    """Mano, manga y correa."""
    n = int(seg * HZ)
    e = np.sin(np.linspace(0, np.pi, n)) ** 1.5 * (0.45 + 0.55 * np.minimum(1, np.abs(banda(seg, 3, 14))))
    return (banda(seg, 250, 1500) * 0.7 + banda(seg, 1500, 6000) * 0.3) * e * fuerza


def juntar(seg, *partes):
    """(sonido, cuándo, cuánto)..."""
    x = np.zeros(int(seg * HZ))
    for y, en, cuanto in partes:
        poner(x, y / (np.abs(y).max() + 1e-9), en, cuanto)
    return x


# ------------------------------------------------------------------------------------------------ el tiro

# "nivel": dB de cada octava (30-60, 60-120 ... 8-17 kHz). "cae": milisegundos que tarda cada una en irse.
# "choque": [fuerza del chasquido, ms de la onda]. "peso": [fuerza, Hz al empezar, Hz al final, ms que tarda, ms que dura]
# "aprieta": saturación. "bajo_el_golpe": hasta dónde llega el cuerpo (el chasquido llega a 1). "cola": cuánto larga sigue el cuerpo grave después del golpe [fuerza, ms]
TIROS = {
    "pistola": {"nivel": [-24, -11, -4, -1, 0, 1, 0, -4, -9], "cae": [30, 38, 34, 27, 20, 14, 9, 6, 4],
        "choque": [1.6, 0.20], "peso": [1.0, 260, 92, 11, 32], "aprieta": 1.5, "bajo_el_golpe": 0.68, "sigue": [0.10, 65], "seg": 0.42},
    "asalto": {"nivel": [-26, -14, -7, -6, -3, 1, 4, 3, -2], "cae": [30, 40, 34, 26, 21, 18, 14, 10, 7],
        "choque": [3.0, 0.24], "peso": [1.15, 210, 74, 9, 34], "aprieta": 1.8, "bajo_el_golpe": 0.72, "sigue": [0.13, 80], "seg": 0.45},
    "doscanos": {"nivel": [-5, 3, 5, 4, 2, -1, -5, -10, -16], "cae": [120, 125, 95, 68, 44, 27, 16, 10, 6],
        "choque": [1.1, 0.55], "peso": [2.7, 135, 38, 34, 125], "aprieta": 1.9, "bajo_el_golpe": 0.72, "sigue": [0.26, 190], "seg": 0.85},
    "cerrojo": {"nivel": [-9, -1, 1, 0, 0, 1, 3, 2, -2], "cae": [85, 95, 80, 60, 44, 32, 23, 15, 10],
        "choque": [3.8, 0.42], "peso": [1.9, 175, 50, 20, 78], "aprieta": 2.0, "bajo_el_golpe": 0.66, "sigue": [0.24, 160], "seg": 0.8},
}


def choque(ms):
    """La onda de una explosión (Friedlander): sube de golpe, baja y pasa a negativo."""
    a = t(ms * 8 / 1000)
    p = a / (ms / 1000)
    return (1 - p) * np.exp(-p)


def seco(arma, mecanica=True):
    d = TIROS[arma]
    seg = d["seg"]
    a = t(seg)
    x = np.zeros(len(a))
    for (bajo, alto), nivel, cae in zip(OCTAVAS, d["nivel"], d["cae"]):
        cae = vario(cae, 0.14) / 1000
        sigue = np.exp(-a / (d["sigue"][1] / 1000 * (cae * 1000 / d["cae"][3]) ** 0.35)) * d["sigue"][0]
        x += banda(seg, bajo, alto) * db(nivel + azar.uniform(-1.6, 1.6)) * (np.exp(-a / cae) + sigue)
    x *= 0.75
    # Gas que sale a borbotones: chispazos irregulares en las primeras centésimas (da grano, quita lo "soplado")
    poner(x, granos(0.05, 26, 900, 6500, 0.0012), 0.001, 1.5)
    # Peso: el grave que cae
    f0, f1, baja, dura = d["peso"][1:]
    f = vario(f1, 0.05) + (vario(f0, 0.07) - f1) * np.exp(-a / (baja / 1000))
    x += np.sin(2 * np.pi * np.cumsum(f) / HZ + 0.5) * np.exp(-a / (dura / 1000)) * d["peso"][0]
    # Chasquido
    c = choque(vario(d["choque"][1], 0.08))
    poner(x, c, 0.0, d["choque"][0])
    # El piso devuelve la onda a los 5-8 ms, más oscura
    x = x + 0.0
    rebote = filtro(x, "low", 5200, 1)
    poner(x, rebote, azar.uniform(0.0048, 0.0082), azar.uniform(0.32, 0.46))
    x = apretar(x, vario(d["aprieta"], 0.06) / 2.2)
    # El pico tiene que ser el PRIMER golpe: el cuerpo queda un poco por debajo y el chasquido va encima, sin aplastar
    x *= d["bajo_el_golpe"] / np.abs(x).max()
    golpe = c * 0.75 + toque((len(c) + 0.5) / HZ, 1500, 14000, d["choque"][1] / 1000 * 2.2, 0.00004) * 0.22
    poner(x, golpe * np.exp(-np.arange(len(c)) / HZ / 0.004), 0.0, 1.0)
    if mecanica:
        ruidos_del_arma(arma, x)
    return x


def ruidos_del_arma(arma, x):
    if arma == "pistola":  # la corredera: atrás a los 25 ms, adelante a los 60
        poner(x, pieza(2300, 0.012, 620, 0.4, 1.0, 2), vario(0.026, 0.1), 0.16)
        poner(x, pieza(1900, 0.018, 540, 0.5, 1.0, 3), vario(0.062, 0.08), 0.24)
    elif arma == "asalto":  # el portacerrojo golpea atrás y vuelve, y la tapa de chapa traquetea
        poner(x, pieza(1250, 0.02, 380, 0.7, 0.9, 3), vario(0.034, 0.08), 0.24)
        poner(x, pieza(1650, 0.026, 460, 0.7, 1.1, 4), vario(0.074, 0.05), 0.30)
        poner(x, modos(0.2, 2900, 7, 0.03, 3.0), 0.036, 0.05)
    elif arma == "cerrojo":  # solo la madera y el acero que se quejan
        poner(x, modos(0.3, 310, 6, 0.04, 5.0), 0.02, 0.05)


# ------------------------------------------------------------------------------------------------ lugares

def lugar_campo(lejos=False):
    """Campo y bosque: no hay paredes. Vuelven, uno detrás de otro, el monte, la línea de árboles y el valle, cada vez
    más oscuros y más borrosos."""
    seg = 3.6
    a = t(seg)
    llegan = []
    en = azar.uniform(0.11, 0.17)
    while en < 2.1:
        llegan.append((en, azar.uniform(0.6, 1.2) * np.exp(-en / 0.62), 0.012 + en * azar.uniform(0.05, 0.10), azar.uniform(-0.8, 0.8)))
        en += azar.uniform(0.10, 0.20) * (1 + en * 0.7)
    r = np.zeros((len(a), 2))
    for bajo, alto in OCTAVAS[1:]:
        medio = np.sqrt(bajo * alto)
        ruido = banda(seg, bajo, alto, 2)
        e = np.zeros((len(a), 2))
        aire = 0.20 + 0.75 / (1 + (medio / 700) ** 0.9)  # segundos que aguanta esa octava
        fondo = np.minimum(1, a / 0.05) * np.exp(-a / (aire * 0.72)) * 0.20
        e += fondo[:, None]
        for en, fuerza, ancho, lado in llegan:
            p = np.clip(a - en, 0, None) / ancho
            g = p * np.exp(1 - p) * fuerza * np.exp(-en * medio / 8000) * np.sqrt(0.02 / ancho)
            e += np.stack([g * np.sqrt((1 - lado) / 2), g * np.sqrt((1 + lado) / 2)], 1) * 1.7
        r += ruido * e * (medio / 1000) ** -0.18
    return r


def lugar_calle():
    """Entre edificios: la fachada de enfrente contesta enseguida, después la otra, y las ventanas repiten."""
    seg = 2.0
    a = t(seg)
    r = np.zeros((len(a), 2))
    ancho = azar.uniform(0.042, 0.06)
    golpes = []
    for k in range(1, 11):
        golpes.append((ancho * k * azar.uniform(0.94, 1.06), 0.95 * 0.66 ** (k - 1), 0.75 * (-1) ** k * azar.uniform(0.6, 1)))
        golpes.append((ancho * k * azar.uniform(1.15, 1.6), 0.5 * 0.68 ** (k - 1), azar.uniform(-1, 1)))
    for bajo, alto in OCTAVAS[1:]:
        medio = np.sqrt(bajo * alto)
        ruido = banda(seg, bajo, alto, 2)
        dura = 0.13 + 0.26 / (1 + (medio / 1800) ** 1.1)
        e = np.repeat((np.minimum(1, a / 0.03) * np.exp(-a / dura) * 0.13)[:, None], 2, 1)
        for en, fuerza, lado in golpes:
            p = np.clip(a - en, 0, None) / 0.0016
            g = p * np.exp(1 - p) * fuerza * np.exp(-en * medio / 2600)
            e += np.stack([g * np.sqrt((1 - lado) / 2), g * np.sqrt((1 + lado) / 2)], 1) * 1.1
        r += ruido * e
    return r


def lugar_interior():
    """Un cuarto chico: las paredes pegan en milésimas, el grave se queda encerrado y todo termina enseguida."""
    seg = 0.95
    a = t(seg)
    r = np.zeros((len(a), 2))
    for bajo, alto in OCTAVAS:
        medio = np.sqrt(bajo * alto)
        dura = 0.040 + 0.055 / (1 + (medio / 900) ** 0.8)
        r += banda(seg, bajo, alto, 2) * (np.minimum(1, a / 0.003) * np.exp(-a / dura))[:, None] * 0.5
    for _ in range(14):  # primeros rebotes, sueltos
        k = int(azar.uniform(0.0025, 0.026) * HZ)
        r[k] += azar.choice([-1, 1]) * azar.uniform(2.0, 5.0) * np.array([azar.uniform(0.2, 1), azar.uniform(0.2, 1)])
    for f in azar.uniform([38, 55, 74, 96], [46, 66, 88, 120]):  # el cuarto retumba en sus notas
        r += (np.sin(2 * np.pi * f * a + azar.random() * 6) * np.exp(-a / 0.11) * 0.16)[:, None]
    return r


def cola(arma, lugar):
    x = seco(arma, False)
    r = {"campo": lugar_campo, "calle": lugar_calle, "interior": lugar_interior}[lugar]()
    y = np.stack([fftconvolve(x, r[:, c]) for c in (0, 1)], 1)
    n = {"campo": 3.3, "calle": 1.7, "interior": 0.85}[lugar]
    n *= {"pistola": 0.8, "asalto": 0.9, "doscanos": 1.0, "cerrojo": 1.1}[arma]
    y = y[:int(n * HZ)]
    y = y - filtro(y, "low", 240, 1) * 0.82  # sin tanto retumbo: si no, tapa el tiro siguiente y embarra
    y = y / np.abs(y).max()
    y = apretar(y, 1.5)  # junta lo fuerte con lo flojo: la cola se oye entera
    fin = np.linspace(1, 0, int(len(y) * 0.35)) ** 2
    y[-len(fin):] *= fin[:, None]
    return y


def lejano(arma):
    """A varios cientos de metros: el aire se comió los agudos; queda el golpe y el valle que rueda."""
    x = seco(arma, False)
    r = lugar_campo()
    r = r.mean(1)[:int(2.6 * HZ)]
    y = np.concatenate([x, np.zeros(int(2.6 * HZ))])
    corte = {"pistola": 1500, "asalto": 2300, "doscanos": 800, "cerrojo": 1700}[arma]
    y = filtro(y, "low", corte, 2)
    # el golpe llega borroso: unas pocas copias en 25 ms
    b = np.zeros(int(0.03 * HZ))
    b[0] = 1
    for _ in range(7):
        b[int(azar.uniform(0.002, 0.029) * HZ)] += azar.uniform(-0.5, 0.6)
    y = fftconvolve(y, b)[:len(y)]
    eco = filtro(fftconvolve(x, r)[:len(y)], "low", corte * 0.8, 2)
    y = y[:len(eco)] / np.abs(y).max() + eco[:len(y)] / np.abs(eco).max() * 0.55
    y = apretar(y, 1.2)
    n = int({"pistola": 1.7, "asalto": 2.0, "doscanos": 2.5, "cerrojo": 2.8}[arma] * HZ)
    y = y[:n]
    fin = np.linspace(1, 0, int(n * 0.4)) ** 2
    y[-len(fin):] *= fin
    return y


def tiros():
    for arma, cuantas in (("pistola", 6), ("asalto", 8), ("doscanos", 5), ("cerrojo", 5)):
        serie(arma + "_tiro", cuantas, lambda: seco(arma), 0.96)
        for lugar in ("campo", "calle", "interior"):
            serie("%s_cola_%s" % (arma, lugar), 3, lambda: cola(arma, lugar), 0.85)
        serie(arma + "_lejos", 4, lambda: lejano(arma), 0.85)


# ------------------------------------------------------------------------------------------------ mecánica

def mecanica():
    """Los golpes caen donde datos/armas_animacion.gd pone el evento (la pieza llega a tope EN el evento o unos
    milisegundos después), así que aquí el golpe importante va al principio y el roce, si hay, detrás."""
    P, J = pieza, juntar
    # ---- Makarov: chica, liviana, aguda
    serie("pistola_sacar", 3, lambda: J(0.36, (P(2500, 0.009, 700, 0.3, 1, 2), 0.0, 0.8),  # el talón del cargador
        (roce(0.13, 1300, 6500), 0.02, 0.22), (P(1700, 0.012, 500, 0.4, 0.6, 2), 0.14, 0.3)), 0.55)
    serie("pistola_meter", 3, lambda: J(0.32, (P(1500, 0.014, 430, 0.8, 0.9, 3), 0.004, 1.0), (P(2700, 0.01, 700, 0.2), 0.017, 0.5)), 0.62)
    serie("pistola_toque", 2, lambda: J(0.25, (toque(0.1, 160, 900, 0.012, 0.0005), 0.0, 1.0), (P(1600, 0.01, 430, 0.5, 0.4, 2), 0.003, 0.4)), 0.45)
    serie("pistola_corredera", 3, lambda: J(0.42, (P(2400, 0.008, 620, 0.2, 0.8, 1), 0.0, 0.3), (roce(0.05, 1600, 8000, (0.2, 0.1)), 0.004, 0.3),
        (P(1650, 0.02, 480, 0.8, 1.1, 4), 0.052, 1.0)), 0.68)
    # ---- AK: chapa estampada, hueca, con traqueteo
    serie("asalto_sacar", 3, lambda: J(0.5, (P(1500, 0.012, 400, 0.5, 0.9, 2), 0.0, 0.8), (roce(0.1, 700, 4000), 0.02, 0.3),
        (P(900, 0.016, 300, 0.9, 0.5, 3), 0.10, 0.55), (tela(0.25), 0.15, 0.10)), 0.6)
    serie("asalto_meter", 3, lambda: J(0.45, (P(1000, 0.02, 290, 1.1, 0.9, 3), 0.003, 1.0), (P(2200, 0.014, 520, 0.3, 1, 2), 0.015, 0.6),
        (modos(0.2, 2700, 6, 0.02, 3.0), 0.016, 0.07)), 0.68)
    serie("asalto_toque", 2, lambda: J(0.3, (toque(0.12, 120, 700, 0.016, 0.0005), 0.0, 1.0), (P(950, 0.014, 290, 0.8, 0.4, 3), 0.003, 0.5)), 0.5)
    serie("asalto_corredera", 3, lambda: J(0.45, (P(1150, 0.02, 340, 0.8, 0.9, 3), 0.0, 0.75), (roce(0.05, 1000, 7000), 0.03, 0.3),
        (P(1350, 0.028, 380, 1.0, 1.1, 4), 0.082, 1.0), (modos(0.25, 2700, 7, 0.035, 3.0), 0.084, 0.12)), 0.74)
    serie("asalto_selector", 2, lambda: J(0.25, (roce(0.05, 1500, 7000), 0.0, 0.25), (P(1900, 0.02, 450, 0.5, 1.1, 3), 0.035, 1.0)), 0.5)
    # ---- Dos caños: acero macizo y madera
    serie("doscanos_abre", 3, lambda: J(0.5, (P(1400, 0.014, 330, 0.6, 0.8, 2), 0.0, 0.6), (roce(0.1, 400, 2600, (0.3, 0.3), 0.8), 0.02, 0.22),
        (P(620, 0.03, 190, 1.5, 0.5, 3), 0.125, 1.0)), 0.66)
    serie("doscanos_sacar", 3, lambda: J(0.36, (roce(0.1, 450, 2600, (0.1, 0.6), 0.4), 0.0, 0.7), (P(1800, 0.01, 420, 0.4, 0.7, 2), 0.01, 0.4),
        (toque(0.1, 250, 1100, 0.012), 0.085, 0.6)), 0.5)
    serie("doscanos_bala", 4, lambda: J(0.28, (toque(0.1, 180, 900, 0.014), 0.0, 1.0), (P(2100, 0.008, 480, 0.4, 0.5, 2), 0.003, 0.4),
        (roce(0.05, 500, 3000, (0.1, 0.6), 0.4), 0.004, 0.25)), 0.5)
    serie("doscanos_cierra", 3, lambda: J(0.45, (P(700, 0.034, 170, 1.8, 0.8, 3), 0.0, 1.0), (P(1700, 0.02, 420, 0.4, 1, 2), 0.009, 0.5)), 0.78)
    # ---- Mosin: cerrojo largo y pesado, cuatro tiempos (sube, atrás, adelante, baja)
    serie("cerrojo_abre", 3, lambda: J(0.35, (P(1500, 0.018, 420, 0.7, 0.9, 3), 0.0, 1.0), (roce(0.10, 800, 5200, (0.2, 0.15)), 0.05, 0.35)), 0.6)
    serie("cerrojo_sacar", 3, lambda: J(0.4, (roce(0.025, 800, 5200, (0.2, 0.15)), 0.0, 0.35), (P(1050, 0.03, 310, 1.0, 0.9, 3), 0.012, 1.0)), 0.68)
    serie("cerrojo_corredera", 3, lambda: J(0.4, (P(1150, 0.022, 330, 0.9, 0.8, 3), 0.0, 1.0), (P(1600, 0.02, 400, 0.6, 0.9, 2), 0.042, 0.5)), 0.68)
    serie("cerrojo_cierra", 3, lambda: J(0.35, (P(1650, 0.024, 400, 0.9, 1.0, 3), 0.0, 1.0)), 0.66)
    serie("cerrojo_bala", 4, lambda: J(0.28, (P(2300, 0.014, 480, 0.6, 0.8, 3), 0.0, 1.0), (roce(0.05, 1200, 6000), 0.004, 0.2)), 0.5)
    serie("cerrojo_peine", 3, lambda: J(0.3, (P(2400, 0.02, 520, 0.5, 0.9, 3), 0.0, 1.0)), 0.5)  # el peine calza en su guía
    serie("cerrojo_empuja", 3, lambda: J(0.4, (roce(0.2, 900, 5000, (0.1, 0.1)), 0.0, 0.3),  # el pulgar baja las cinco de un envión
        *[(P(vario(2000 - 90 * k, 0.05), 0.010, 450, 0.6, 0.7, 2), 0.012 + 0.038 * k + azar.uniform(0, 0.009), 0.6 + 0.09 * k) for k in range(5)]), 0.58)
    serie("cerrojo_meter", 3, lambda: J(0.55, (P(1300, 0.016, 380, 1.0, 0.7, 3), 0.0, 1.0), (modos(0.2, 3100, 5, 0.05, 2.6), 0.17, 0.16)), 0.6)  # y salta el peine
    serie("cerrojo_destraba", 2, lambda: J(0.8, (P(1050, 0.03, 310, 1.0, 0.9, 3), 0.0, 0.9), (roce(0.1, 800, 5000, (0.15, 0.2)), 0.09, 0.35),
        (P(1150, 0.022, 330, 0.9, 0.8, 3), 0.21, 0.9), (P(1650, 0.024, 400, 0.9, 1.0, 3), 0.33, 0.9)), 0.7)
    # ---- Lo que todas comparten, con el timbre de cada una
    for arma, base, cuerpo, pesa in (("pistola", 2500, 620, 0.3), ("asalto", 1500, 380, 0.6), ("doscanos", 1200, 300, 0.7), ("cerrojo", 1700, 400, 0.6)):
        madera = arma in ("doscanos", "cerrojo", "asalto")
        serie(arma + "_vacio", 3, lambda: J(0.2, (P(base * 1.3, 0.006, cuerpo * 1.2, 0.2, 0.6, 1), 0.0, 0.3), (P(base, 0.011, cuerpo, pesa, 0.9, 2), 0.018, 1.0)), 0.45)
        largo = 0.22 if arma == "pistola" else 0.36
        serie(arma + "_equipar", 3, lambda: J(largo + 0.2, (tela(largo), 0.0, 0.75), (P(base * 0.8, 0.012, cuerpo, pesa, 0.5, 3), largo * 0.55, 0.55),
            (modos(0.15, 260, 5, 0.018, 4.0) if madera else tela(0.1), largo * 0.8, 0.45), (P(base * 1.1, 0.01, cuerpo, 0.3, 0.6, 2), largo * 0.9, 0.35)), 0.42)
        serie(arma + "_guardar", 3, lambda: J(largo + 0.15, (tela(largo), 0.03, 0.8), (P(base * 0.9, 0.01, cuerpo, pesa, 0.4, 2), 0.0, 0.3),
            (toque(0.1, 140, 700, 0.02), largo * 0.75, 0.6)), 0.36)
        serie(arma + "_agarra", 3, lambda: J(0.16, (toque(0.08, 200, 1300, 0.010, 0.001), 0.0, 1.0), (tela(0.12), 0.0, 0.5)), 0.2)
        serie(arma + "_apuntar", 3, lambda: J(0.24, (tela(0.2), 0.0, 0.8), (P(base * 1.2, 0.007, cuerpo, 0.2, 0.4, 2), 0.09, 0.22)), 0.2)
    serie("pistola_atasco", 2, lambda: J(0.35, (P(2000, 0.01, 560, 0.4, 0.8, 2), 0.0, 0.8), (roce(0.09, 900, 4500), 0.03, 0.3), (P(1300, 0.01, 380, 0.9, 0.5, 2), 0.12, 0.7)), 0.55)
    serie("asalto_atasco", 2, lambda: J(0.35, (P(1200, 0.012, 350, 0.7, 0.8, 2), 0.0, 0.8), (roce(0.09, 700, 4000), 0.03, 0.3), (P(900, 0.01, 280, 1.1, 0.5, 2), 0.12, 0.8)), 0.6)


# ------------------------------------------------------------------------------------------------ vainas

# calibre: [Hz de la nota más grave, segundos que canta, cuánto pesa, cuánto canta]
VAINAS = {"9x18": (4700, 0.050, 0.25, 1.0), "545": (3500, 0.020, 0.35, 0.7), "762r": (2350, 0.080, 0.6, 1.0), "12": (900, 0.007, 0.8, 0.12)}
# suelo: [cuánto deja cantar, tope de agudos, rebotes, cuánto conserva cada salto]
SUELOS = {"hormigon": (1.0, 16000, 6, 0.56), "madera": (0.55, 9000, 5, 0.50), "tierra": (0.10, 2600, 2, 0.30), "metal": (0.9, 16000, 6, 0.58)}


def vaina(calibre, suelo):
    base, canta, pesa, brillo = VAINAS[calibre]
    deja, tope, rebotes, salta = SUELOS[suelo]
    base = vario(base, 0.05)
    x = np.zeros(int(1.15 * HZ))
    en, salto, fuerza = 0.0, azar.uniform(0.10, 0.17) * (1.15 if calibre == "762r" else 1.0), 1.0
    if calibre == "12":
        rebotes = min(rebotes, 4)
    for k in range(rebotes):
        g = np.zeros(int(0.32 * HZ))
        # cada golpe pega con otra parte de la vaina: cambian las notas que salen
        poner(g, modos(0.3, base * azar.uniform(0.96, 1.05), 5, canta * (0.35 + 0.65 * deja), 3.1, azar.uniform(0.2, 0.9)), 0, brillo * deja * 0.6)
        poner(g, toque(0.03, 2500, 14000, 0.0010), 0, 0.35 * deja * brillo + 0.05)
        if calibre == "12":  # cartón: "toc" hueco, y el culote de latón apenas
            poner(g, toque(0.08, 380, 1700, 0.007), 0, 0.9)
            poner(g, modos(0.08, vario(520, 0.08), 4, 0.010, 4.0), 0, 0.55)
            poner(g, modos(0.1, vario(4300, 0.05), 3, 0.012, 2.2), 0, 0.10 * deja)
        if suelo == "madera":
            poner(g, modos(0.15, vario(230, 0.1), 5, 0.022, 5.0, 0.6), 0, 0.5 * pesa + 0.2)
        elif suelo == "tierra":
            poner(g, toque(0.1, 90, 480, 0.016), 0, 0.5 * pesa + 0.3)
            poner(g, granos(0.09, 9, 900, 3800, 0.003), 0.002, 0.35)
        elif suelo == "metal":
            poner(g, modos(0.3, vario(480, 0.12), 9, 0.075, 7.0, 0.35), 0, 0.30 * pesa + 0.14)
        else:
            poner(g, toque(0.05, 500, 2400, 0.004), 0, 0.3 * pesa)
        poner(x, g, en, fuerza)
        en += salto
        salto *= azar.uniform(salta - 0.07, salta + 0.07)
        fuerza *= azar.uniform(0.42, 0.62)
    if suelo in ("hormigon", "madera", "metal") and calibre != "12" and azar.random() < 0.7:  # y rueda un poco
        dura = azar.uniform(0.18, 0.4)
        rueda = banda(dura, base * 0.9, base * 1.6) * (0.3 + np.abs(banda(dura, 14, 40))) * np.linspace(1, 0, int(dura * HZ)) ** 1.5
        poner(x, rueda, en * 0.85, 0.02 * deja)
    x = filtro(x, "low", tope, 2)
    vale = np.nonzero(np.abs(x) > np.abs(x).max() * 0.002)[0][-1]
    return x[:min(len(x), vale + int(0.03 * HZ))]


def vainas():
    for calibre in VAINAS:
        for suelo in SUELOS:
            serie("vaina_%s_%s" % (calibre, suelo), 4, lambda: vaina(calibre, suelo), 0.5 if suelo != "tierra" else 0.32)


# ------------------------------------------------------------------------------------------------ impactos

def impactos():
    def tierra():
        x = juntar(0.55, (toque(0.2, 60, 260, 0.032), 0, 1.0), (toque(0.12, 300, 2200, 0.012), 0, 0.7), (toque(0.05, 2000, 8000, 0.002), 0, 0.3))
        return con(x, granos(0.55, 60, 500, 4200, 0.004, 0.015), 0.22)

    def asfalto():
        x = juntar(0.5, (toque(0.06, 1200, 9000, 0.004), 0, 1.0), (toque(0.12, 180, 900, 0.014), 0, 0.7), (modos(0.1, 1300, 6, 0.006, 5), 0, 0.3))
        return con(x, granos(0.45, 34, 1800, 7500, 0.0022, 0.02), 0.24)

    def hormigon():
        x = juntar(0.7, (toque(0.08, 900, 12000, 0.006), 0, 1.0), (toque(0.15, 110, 600, 0.022), 0, 0.8), (modos(0.12, 780, 7, 0.010, 6), 0, 0.35),
            (banda(0.4, 2500, 9000) * np.exp(-t(0.4) / 0.09), 0.004, 0.13))
        return con(x, granos(0.7, 40, 1400, 6500, 0.003, 0.05, 1.2), 0.26)  # los pedazos que caen

    def madera():
        x = juntar(0.45, (toque(0.05, 700, 7000, 0.003), 0, 0.8), (modos(0.25, vario(240, 0.15), 8, 0.024, 6.0, 0.3), 0, 1.0), (toque(0.12, 100, 420, 0.02), 0, 0.6))
        return con(x, granos(0.2, 22, 1200, 5500, 0.0018, 0.004), 0.35)  # astillas

    def metal():
        return juntar(0.9, (toque(0.04, 1500, 14000, 0.0025), 0, 1.0), (modos(0.85, vario(410, 0.2), 14, vario(0.17, 0.3), 14.0, 0.25), 0, 0.85),
            (toque(0.1, 130, 700, 0.016), 0, 0.5))

    def rebote():  # la bala deformada se va dando vueltas: "piiiuuu"
        seg = azar.uniform(0.55, 0.9)
        a = t(seg)
        f = azar.uniform(1500, 2100) * np.exp(-a / azar.uniform(0.55, 1.1)) + azar.uniform(500, 900)
        vueltas = 1 + 0.05 * np.sin(2 * np.pi * np.cumsum(np.linspace(azar.uniform(38, 60), 20, len(a))) / HZ)
        fase = 2 * np.pi * np.cumsum(f * vueltas) / HZ
        tono = np.sin(fase) + 0.45 * np.sin(2.01 * fase) + 0.2 * np.sin(3.02 * fase)
        e = np.minimum(1, a / 0.03) * np.exp(-a / (seg * 0.3))
        aire = banda(seg, 1500, 5500) * 0.5
        x = (tono * (0.6 + 0.4 * np.abs(banda(seg, 20, 70))) + aire) * e * 0.5
        poner(x, toque(0.04, 1500, 12000, 0.002), 0, 0.5)
        return x

    def vidrio():
        x = juntar(1.1, (toque(0.08, 2500, 15000, 0.008), 0, 1.0), (toque(0.08, 400, 2000, 0.008), 0, 0.4))
        for en in 0.01 + 0.95 * azar.random(34) ** 1.8:
            poner(x, modos(0.14, azar.uniform(2600, 6500), 4, 0.022, 2.6), en, 0.24 * azar.random() * (1.15 - en))
        return x

    def agua():
        x = juntar(0.75, (toque(0.1, 300, 3500, 0.012, 0.0004), 0, 1.0), (toque(0.2, 70, 260, 0.04), 0, 0.7),
            (banda(0.4, 1500, 8000) * np.exp(-t(0.4) / 0.08) * np.minimum(1, t(0.4) / 0.02), 0.01, 0.3))
        for _ in range(9):  # burbujas: cada una sube de tono al cerrarse
            s = azar.uniform(0.02, 0.06)
            a = t(s)
            poner(x, np.sin(2 * np.pi * azar.uniform(380, 1100) * (a + 6 * a * a)) * np.exp(-a / (s / 3)) * np.minimum(1, a / 0.002), azar.uniform(0.04, 0.5), azar.uniform(0.08, 0.25))
        return x

    def humedo(seg, bajo, alto, caida):
        """Mojado: ruido medio cortado a tirones rápidos."""
        return banda(seg, bajo, alto) * np.clip(np.abs(banda(seg, 60, 240)) - 0.25, 0, 2) * np.exp(-t(seg) / caida)

    def carne():
        return juntar(0.35, (toque(0.2, 65, 260, 0.03), 0, 1.0), (toque(0.05, 500, 3200, 0.006), 0, 0.75), (humedo(0.25, 500, 2600, 0.045), 0.004, 0.6),
            (humedo(0.2, 1500, 5000, 0.03), 0.02, 0.2))

    def cabeza():  # hueso que parte (seco, medio) y enseguida lo mojado: no se parece a ningún otro impacto
        x = juntar(0.6, (toque(0.04, 1200, 9000, 0.0022), 0, 1.0), (modos(0.12, vario(880, 0.08), 7, 0.013, 4.0, 0.25), 0, 0.95), (toque(0.2, 70, 230, 0.036), 0, 0.85),
            (modos(0.08, vario(1350, 0.08), 5, 0.007, 3.0), azar.uniform(0.011, 0.017), 0.6), (humedo(0.4, 600, 3400, 0.085), 0.018, 0.7))
        return con(x, granos(0.5, 14, 900, 3000, 0.004, 0.08), 0.14)

    for nombre, hacer, pico in (("tierra", tierra, 0.6), ("asfalto", asfalto, 0.62), ("hormigon", hormigon, 0.68), ("madera", madera, 0.65),
            ("metal", metal, 0.65), ("rebote", rebote, 0.4), ("vidrio", vidrio, 0.6), ("agua", agua, 0.55), ("carne", carne, 0.72), ("cabeza", cabeza, 0.85)):
        serie("impacto_" + nombre, 5, hacer, pico)

    # Marca de acierto: casi nada, un "tk" seco. En la cabeza, dos y más arriba.
    serie("acierto", 3, lambda: juntar(0.09, (modos(0.08, 1500, 3, 0.008, 1.9), 0, 1.0), (toque(0.03, 2000, 6000, 0.0015), 0, 0.4)), 0.22)
    serie("acierto_cabeza", 3, lambda: juntar(0.16, (modos(0.08, 1900, 3, 0.010, 1.9), 0, 0.8), (modos(0.1, 2850, 3, 0.016, 1.9), 0.045, 1.0),
        (toque(0.03, 2500, 8000, 0.0015), 0, 0.4)), 0.28)

    def silbido():  # bala lenta (pistola, perdigón): "fsss" que pasa
        seg = 0.32
        a = t(seg) - 0.075
        lejos = 1 + (a / vario(0.021, 0.3)) ** 2
        f = 2600 - 1100 * np.tanh(a / 0.02)
        zumba = np.sin(2 * np.pi * np.cumsum(vario(f, 0.1)) / HZ)
        return (banda(seg, 1200, 6500) + 0.55 * zumba) / lejos

    def latigazo():  # bala más rápida que el sonido: el "¡tac!" va primero y el siseo detrás
        seg = 0.35
        x = np.zeros(int(seg * HZ))
        n = int(vario(0.00026, 0.15) * HZ)
        poner(x, np.linspace(1, -1, max(n, 6)), 0, 2.6)
        poner(x, toque(0.05, 2500, 16000, 0.0016), 0, 0.8)
        poner(x, toque(0.05, 1200, 8000, 0.003), azar.uniform(0.004, 0.011), 0.4)
        poner(x, banda(0.3, 1500, 7000) * np.exp(-t(0.3) / 0.045), 0.002, 0.15)
        return x

    serie("bala_silbido", 5, silbido, 0.6)
    serie("bala_latigazo", 5, latigazo, 0.85)


def estilo():
    """Las recargas con estilo (datos/armas_estilo.gd): todo suave, es ropa, aire y mano."""
    def aire(seg, bajo, alto, golpes):  # el arma que corta el aire: un soplido por media vuelta, cada vez más corto
        a = t(seg)
        x = np.zeros(len(a))
        for i in range(golpes):
            en = seg * (i + 0.5) / golpes
            forma = np.exp(-((a - en) / (seg / golpes * 0.27)) ** 2)
            x += banda(seg, vario(bajo, 0.1), vario(alto, 0.1)) * forma * azar.uniform(0.7, 1.0)
        return x

    def giro():
        return aire(0.42, 350, 1500, 4) + 0.12 * tela(0.42)

    def lanza():  # la tela de la manga y el tirón
        x = np.zeros(int(0.28 * HZ))
        poner(x, aire(0.24, 250, 1100, 1), 0.02, 0.8)
        poner(x, toque(0.06, 120, 700, 0.012), 0.0, 0.8)
        poner(x, tela(0.25), 0.0, 0.4)
        return x

    def atrapa():  # piel contra acero: golpe seco y sordo, y el arma que cruje un poco
        x = np.zeros(int(0.3 * HZ))
        poner(x, toque(0.12, 90, 420, 0.022, 0.0008), 0.0, 1.0)
        poner(x, toque(0.06, 500, 2600, 0.006, 0.0004), 0.0, 0.8)
        poner(x, pieza(vario(1500, 0.1), 0.012, 380, 0.4, 0.4, 2, 0.2), 0.006, 0.22)
        return x

    def soplo():  # fuuu
        a = t(0.34)
        forma = np.minimum(1, a / 0.05) * np.clip((0.34 - a) / 0.2, 0, 1) ** 1.4
        return (banda(0.34, 500, 2200) + 0.45 * banda(0.34, 2200, 7000)) * forma

    def palmada():
        x = np.zeros(int(0.22 * HZ))
        poner(x, toque(0.09, 160, 800, 0.014, 0.0006), 0.0, 0.9)
        poner(x, toque(0.05, 900, 4200, 0.005, 0.0003), 0.0, 0.9)
        poner(x, pieza(vario(1100, 0.1), 0.01, 420, 0.5, 0.4, 2, 0.15), 0.003, 0.3)
        return x

    serie("estilo_giro", 3, giro, 0.4)
    serie("estilo_lanza", 3, lanza, 0.4)
    serie("estilo_atrapa", 3, atrapa, 0.6)
    serie("estilo_soplo", 3, soplo, 0.4)
    serie("estilo_palmada", 3, palmada, 0.6)


if __name__ == "__main__":
    os.makedirs(SALIDA, exist_ok=True)
    grupos = {"tiros": tiros, "mecanica": mecanica, "vainas": vainas, "impactos": impactos, "estilo": estilo}
    for g in sys.argv[1:] or grupos:
        grupos[g]()
    archivos = [os.path.join(SALIDA, f) for f in os.listdir(SALIDA) if f.endswith((".wav", ".ogg"))]
    print(len(archivos), "sonidos,", round(sum(map(os.path.getsize, archivos)) / 1e6, 1), "MB")
