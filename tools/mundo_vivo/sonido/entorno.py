"""Sonidos del entorno (SO-10): lo que suena suelto en cada lugar, la lluvia según dónde cae, las manos de los
infectados en el auto y el susto de la linterna. Todo es síntesis propia (numpy + scipy), nada de fuera.
Uso: python3 tools/mundo_vivo/sonido/entorno.py   -> assets/audio/mundo/entorno/*.ogg  (necesita soundfile)
Sale siempre igual (semilla fija)."""
import os

import numpy as np
import soundfile
from scipy.signal import butter, fftconvolve, sosfiltfilt

HZ = 44100
SALIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "assets", "audio", "mundo", "entorno")
azar = np.random.default_rng(23)


def t(seg):
    return np.arange(int(HZ * seg)) / HZ


def filtro(x, bajo, alto):
    return sosfiltfilt(butter(2, [bajo, min(alto, 20000)], "band", fs=HZ, output="sos"), x)


def ruido(seg, bajo, alto):
    x = filtro(azar.standard_normal(int(HZ * seg)), bajo, alto)
    return x / (np.sqrt(np.mean(x * x)) + 1e-9)


def lento(seg, cada):
    """Curva suave al azar, de 0 a 1, que cambia cada `cada` segundos."""
    n = int(seg / cada) + 3
    a = t(seg) / cada
    i = a.astype(int)
    f = a - i
    f = f * f * (3 - 2 * f)
    v = azar.random(n)
    return v[i] * (1 - f) + v[i + 1] * f


def joroba(seg, sube, baja):
    a = t(seg)
    e = np.clip(a / sube, 0, 1) * np.clip((seg - a) / baja, 0, 1)
    return e * e * (3 - 2 * e)


def modos(seg, base, razones, caida, brillo=1.0):
    """Algo duro que vibra (chapa, vidrio): varios tonos que no son múltiplos entre sí, cada uno con su apagado."""
    a = t(seg)
    y = np.zeros(len(a))
    for k, r in enumerate(razones):
        f = base * r * azar.uniform(0.985, 1.015)
        if f > 16000:
            continue
        y += np.sin(2 * np.pi * f * a + azar.random() * 6) * np.exp(-a / (caida / (1 + 0.35 * k))) / (1 + k) ** brillo
    return y


def poner(x, y, en, cuanto=1.0):
    k = int(en * HZ)
    n = min(len(y), len(x) - k)
    if n > 0:
        x[k:k + n] += y[:n] * cuanto


def lejos(x, corte=1100, cola=2.2, mezcla=0.55):
    """Como llega de lejos: sin agudos y con la cola del valle."""
    n = int(cola * HZ)
    r = azar.standard_normal(n) * np.exp(-np.arange(n) / HZ / (cola / 5))
    r /= np.sqrt(np.sum(r * r))
    x = np.concatenate([x, np.zeros(n)])
    y = x * (1 - mezcla) + fftconvolve(x, r)[:len(x)] * mezcla
    return sosfiltfilt(butter(2, corte, "low", fs=HZ, output="sos"), y)


def bucle(x, cruce=1.0):
    c = int(cruce * HZ)
    a = np.linspace(0, 1, c)
    if x.ndim > 1:
        a = a[:, None]
    return np.concatenate([x[:c] * np.sqrt(a) + x[-c:] * np.sqrt(1 - a), x[c:-c]])


def guardar(nombre, x, pico=0.8, suave=True, rms=0.0):
    if suave:
        n = int(0.01 * HZ)
        x = x.copy()
        x[:int(0.002 * HZ)] *= np.linspace(0, 1, int(0.002 * HZ))
        x[-n:] *= np.linspace(1, 0, n)
    x = x / np.abs(x).max() * pico
    if rms:  # los fondos se igualan por fuerza media, no por el pico
        x = np.tanh(x / np.sqrt(np.mean(x * x)) * rms / 0.9) * 0.9
    canales = 1 if x.ndim == 1 else x.shape[1]
    with soundfile.SoundFile(os.path.join(SALIDA, nombre + ".ogg"), "w", HZ, canales, "VORBIS", format="OGG") as f:
        for i in range(0, len(x), 8192):  # por partes: de una sola vez, los largos cuelgan la librería
            f.write(x[i:i + 8192])


# ------------------------------------------------------------------------------------ viento en las cosas

def soplo(seg, bajo, alto, grano):
    """Una racha que llega, mueve las hojas y se va. `grano`: cuánto se notan las hojas sueltas."""
    x = ruido(seg, bajo, alto) * (0.35 + 0.65 * lento(seg, 0.35))
    hojas = ruido(seg, 2500, 9000) * np.clip(lento(seg, 0.03) - 0.55, 0, 1) * 2.2 * grano
    grave = ruido(seg, 90, 320) * 0.35
    return (x + hojas + grave) * joroba(seg, seg * 0.42, seg * 0.5)


def viento_en_cosas():
    for i in range(1, 5):
        guardar("soplo_arboles_%d" % i, soplo(azar.uniform(5, 8), 350, 3200, 0.8), 0.7)
    for i in range(1, 4):
        guardar("soplo_pasto_%d" % i, soplo(azar.uniform(3.5, 6), 1300, 6500, 0.4), 0.55)
    for i in range(1, 4):  # el viento que silba al pasar por una rendija o un cable
        s = azar.uniform(4, 6)
        f = azar.uniform(330, 520) * (1 + 0.16 * (lento(s, 0.8) - 0.5))
        tono = np.sin(2 * np.pi * np.cumsum(f) / HZ + 1.5 * lento(s, 0.05))
        guardar("silbido_%d" % i, (tono * 0.5 * lento(s, 0.5) + ruido(s, 300, 900) * 0.3) * joroba(s, s * 0.4, s * 0.5), 0.5)


# ------------------------------------------------------------------------------------ el barrio

def chirrido(seg, f0, f1):
    """Metal que roza contra metal: engancha y suelta muchas veces por segundo."""
    f = f0 + (f1 - f0) * np.sin(np.linspace(0, np.pi, int(seg * HZ))) + 25 * lento(seg, 0.05)
    fase = 2 * np.pi * np.cumsum(f) / HZ
    y = sum(np.sin(fase * k * d) / k ** 1.1 for k, d in ((1, 1), (2, 1.003), (3, 0.997), (5, 1.01)))
    return y * (0.35 + 0.65 * lento(seg, 0.04)) * joroba(seg, 0.08, seg * 0.4)


def barrio():
    for i in range(1, 4):  # un cartel colgado que se balancea
        x = np.zeros(int(3.4 * HZ))
        for k in range(3):
            poner(x, chirrido(azar.uniform(0.35, 0.6), azar.uniform(620, 800), azar.uniform(850, 1100)), 0.2 + k * 1.0, 0.8 - k * 0.22)
        guardar("cartel_%d" % i, x, 0.5)
    for i in range(1, 4):  # una persiana de metal que tiembla con el viento
        x = np.zeros(int(2.6 * HZ))
        en = 0.05
        while en < 1.9:
            poner(x, modos(0.35, azar.uniform(170, 260), (1, 1.62, 2.41, 3.3, 5.1, 7.7), 0.07, 0.6), en, azar.uniform(0.2, 1) * np.sin(np.pi * en / 2.0))
            en += azar.uniform(0.05, 0.16)
        guardar("persiana_%d" % i, x + ruido(2.6, 900, 4000) * 0.03 * joroba(2.6, 0.6, 1.2), 0.6)
    for i in range(1, 4):  # un papel o una bolsa que arrastra el viento por la calle
        s = azar.uniform(1.8, 2.8)
        guardar("papel_%d" % i, ruido(s, 1800, 9000) * np.clip(lento(s, 0.05) - 0.45, 0, 1) ** 1.5 * joroba(s, 0.4, 0.9), 0.4)
    for i in range(1, 3):  # una canilla o un caño que golpetea
        x = np.zeros(int(2.5 * HZ))
        for k in range(azar.integers(3, 6)):
            poner(x, modos(0.6, 410 + 30 * i, (1, 2.76, 5.4, 8.9), 0.14, 0.9), 0.1 + k * azar.uniform(0.28, 0.42), azar.uniform(0.3, 1))
        guardar("cano_%d" % i, x, 0.5)
    # Agua que cae por la canaleta (bucle, para poner en las paredes cuando llueve)
    s = 9.0
    x = ruido(s, 500, 5000) * (0.5 + 0.5 * lento(s, 0.06)) * 0.4
    for _ in range(420):
        f = azar.uniform(500, 1900)
        a = t(0.05)
        poner(x, np.sin(2 * np.pi * f * a * (1 + 2.5 * a)) * np.exp(-a * 90), azar.uniform(0, s - 0.1), azar.uniform(0.3, 1.6))
    guardar("canaleta", bucle(x), suave=False, rms=0.1)


# ------------------------------------------------------------------------------------ el lago

def lago():
    s = 25.0
    canales = []
    for _ in range(2):  # olitas que llegan a la orilla cada tantos segundos, nunca iguales
        x = ruido(s, 200, 900) * 0.05
        en = 0.3
        while en < s - 3:
            d = azar.uniform(1.6, 2.8)
            ola = ruido(d, 300, azar.uniform(1500, 2800)) * joroba(d, d * 0.3, d * 0.65) * (0.5 + 0.5 * lento(d, 0.06))
            poner(x, ola, en, azar.uniform(0.25, 0.8))
            for _ in range(azar.integers(2, 7)):
                a = t(0.07)
                poner(x, np.sin(2 * np.pi * azar.uniform(350, 900) * a * (1 + 3 * a)) * np.exp(-a * 60), en + azar.uniform(0.3, d), azar.uniform(0.3, 1.1))
            en += azar.uniform(1.4, 3.6)
        canales.append(x)
    guardar("orilla", bucle(np.stack(canales, axis=1)), suave=False, rms=0.09)
    for i in range(1, 4):  # un pez que salta
        x = np.zeros(int(1.3 * HZ))
        poner(x, ruido(0.5, 500, 5000) * np.exp(-t(0.5) * 14), 0.02, 0.35)
        for _ in range(9):
            a = t(0.12)
            poner(x, np.sin(2 * np.pi * azar.uniform(280, 750) * a * (1 + 4 * a)) * np.exp(-a * 38), 0.02 + azar.exponential(0.12), azar.uniform(0.3, 1))
        guardar("pez_%d" % i, x, 0.6)


# ------------------------------------------------------------------------------------ medio misteriosos, muy lejos

def misterio():
    for i in range(1, 4):  # un metal enorme que se queja (un puente, un tanque)
        s = 4.5
        f = azar.uniform(62, 95) * (1 + 0.10 * lento(s, 1.3))
        fase = 2 * np.pi * np.cumsum(f) / HZ
        y = sum(np.sin(fase * k + 2.5 * lento(s, 0.1)) / k ** 0.8 for k in (1, 2.02, 3.05, 4.4, 6.3, 8.1))
        guardar("metal_lejos_%d" % i, lejos(y * (0.3 + 0.7 * lento(s, 0.12)) * joroba(s, 1.2, 2.2), 900), 0.7)
    for i in range(1, 4):  # golpes: una puerta, algo pesado que cae
        x = np.zeros(int(2.4 * HZ))
        for k in range([1, 2, 3][i - 1]):
            g = ruido(0.4, 50, 420) * np.exp(-t(0.4) * 16) + modos(0.4, 85, (1, 1.7, 2.9), 0.1) * 0.8
            poner(x, g, 0.05 + k * azar.uniform(0.5, 0.75), 1 - 0.2 * k)
        guardar("golpe_lejos_%d" % i, lejos(x, 750, 3.0, 0.6), 0.75)
    for i in range(1, 3):  # disparos que rebotan en las lomas
        x = np.zeros(int(1.8 * HZ))
        for k in range([1, 3][i - 1]):
            poner(x, ruido(0.25, 80, 5000) * np.exp(-t(0.25) * 42), 0.02 + k * azar.uniform(0.35, 0.6))
        guardar("disparo_lejos_%d" % i, lejos(x, 1500, 3.6, 0.7), 0.7)
    for i in range(1, 4):  # un lamento: ¿viento o alguien?
        s = azar.uniform(3.2, 4.4)
        f = azar.uniform(170, 240) * (1 + 0.35 * np.sin(np.pi * np.clip(t(s) / s * 1.2, 0, 1)) ** 2) * (1 + 0.012 * np.sin(2 * np.pi * 5.1 * t(s)))
        fase = 2 * np.pi * np.cumsum(f) / HZ
        voz = sum(np.sin(fase * k) / k for k in range(1, 14))
        voz = filtro(voz, 380, 820) * 1.4 + filtro(voz, 900, 1300) * 0.5 + ruido(s, 400, 1500) * 0.08
        guardar("lamento_%d" % i, lejos(voz * joroba(s, 0.9, 1.9), 1100, 3.4, 0.75), 0.6)
    for i in range(1, 3):  # una campana olvidada
        x = np.zeros(int(6 * HZ))
        for k in range(i + 1):
            poner(x, modos(4, 262 - 20 * i, (0.5, 1, 1.19, 1.5, 2.0, 2.74, 3.76), 1.7, 0.7), 0.05 + k * 1.9, 1 - 0.3 * k)
        guardar("campana_%d" % i, lejos(x, 1500, 2.5, 0.5), 0.5)


# ------------------------------------------------------------------------------------ lluvia según dónde cae

def gotas(seg, cuantas, hacer, dibujo=1.6):
    """Miles de gotas distintas: se hacen 60 y se reparten al azar, unas pocas fuertes y casi todas flojas."""
    banco = [hacer() for _ in range(60)]
    x = np.zeros(int(seg * HZ))
    for _ in range(cuantas):
        poner(x, banco[azar.integers(60)], azar.uniform(0, seg - 0.12), azar.random() ** dibujo)
    return x / (np.sqrt(np.mean(x * x)) + 1e-9)


def lluvias():
    s = 15.0
    hoja = lambda: ruido(0.03, 900, azar.uniform(2500, 7000)) * np.exp(-t(0.03) * azar.uniform(160, 400))
    piso = lambda: ruido(0.02, 1800, 10000) * np.exp(-t(0.02) * azar.uniform(350, 800))
    chapa = lambda: (modos(0.09, azar.uniform(380, 900), (1, 1.83, 2.9, 4.3, 6.1), 0.018, 0.7)
                     + ruido(0.09, 1500, 8000) * np.exp(-t(0.09) * 500) * 0.8)
    for nombre, g, n, bajo, alto, fondo in (("lluvia_hojas", hoja, 5200, 300, 3000, 0.45), ("lluvia_calle", piso, 9000, 900, 9000, 0.6),
                                            ("lluvia_chapa", chapa, 1700, 120, 900, 0.35)):
        canales = [gotas(s, n, g) + ruido(s, bajo, alto) * fondo for _ in range(2)]
        guardar(nombre, bucle(np.stack(canales, axis=1)), suave=False, rms=0.12)
    for i in range(1, 5):  # la gota gorda que cae de una rama después de llover
        a = t(0.2)
        guardar("gota_hoja_%d" % i, ruido(0.2, 500, 3500) * np.exp(-a * 70) + np.sin(2 * np.pi * azar.uniform(500, 900) * a) * np.exp(-a * 60) * 0.7, 0.4)


# ------------------------------------------------------------------------------------ manos en el auto

def auto():
    for i in range(1, 6):  # palmazo en la chapa
        x = ruido(0.6, 70, 1500) * np.exp(-t(0.6) * 38) * 0.6 + modos(0.6, azar.uniform(72, 105), (1, 1.58, 2.3, 3.4, 5.2, 8.3), 0.10, 0.8)
        guardar("mano_chapa_%d" % i, x, 0.8)
    for i in range(1, 4):  # palmazo en el vidrio
        x = ruido(0.4, 150, 2600) * np.exp(-t(0.4) * 60) * 0.7 + modos(0.4, azar.uniform(210, 290), (1, 2.1, 3.7, 6.2), 0.035, 0.8)
        guardar("mano_vidrio_%d" % i, x, 0.7)
    for i in range(1, 5):  # uñas que rascan la pintura
        s = azar.uniform(0.7, 1.3)
        x = np.zeros(int(s * HZ))
        for _ in range(3):
            f = azar.uniform(1700, 3100) * (1 - 0.18 * t(s) / s) * (1 + 0.03 * lento(s, 0.02))
            x += np.sin(2 * np.pi * np.cumsum(f) / HZ + 3 * lento(s, 0.006)) * (lento(s, 0.012) ** 2)
        x = x * 0.5 + ruido(s, 1400, 6500) * 0.5 * lento(s, 0.015)
        guardar("rasguno_%d" % i, x * joroba(s, 0.06, s * 0.4), 0.5)
    for i in range(1, 4):  # el motor que se enfría: tic... tic
        guardar("tic_motor_%d" % i, modos(0.15, azar.uniform(1900, 2900), (1, 1.9, 3.1), 0.022), 0.4)


# ------------------------------------------------------------------------------------ el susto de la linterna

def susto():
    for i in range(1, 5):
        s = 2.2
        a = t(s)
        golpe = ruido(s, 40, 220) * np.exp(-a * 7) * 0.8 + np.sin(2 * np.pi * (48 * a + 9 * (1 - np.exp(-a * 9)))) * np.exp(-a * 5) * 1.3
        cuerdas = np.zeros(len(a))  # muchas cuerdas desafinadas a la vez
        raiz = azar.uniform(430, 620)
        for _ in range(14):
            f = raiz * azar.choice([1, 1.06, 1.41, 1.5, 2.12, 2.83]) * azar.uniform(0.98, 1.02) * (1 + 0.05 * np.exp(-a * 6)) * (1 + 0.012 * np.sin(2 * np.pi * azar.uniform(5, 8) * a + azar.random() * 6))
            fase = 2 * np.pi * np.cumsum(f) / HZ
            cuerdas += sum(np.sin(fase * k) / k for k in range(1, 7))
        cuerdas *= (1 - np.exp(-a * 220)) * np.exp(-a * 3.2) / 9
        aire = ruido(s, 1500, 9000) * np.exp(-a * 11) * 0.35
        guardar("susto_%d" % i, np.tanh((golpe + cuerdas + aire) * 0.9) * np.clip((s - a) / 0.4, 0, 1), 0.85)


if __name__ == "__main__":
    os.makedirs(SALIDA, exist_ok=True)
    for f in (viento_en_cosas, barrio, lago, misterio, lluvias, auto, susto):
        f()
    print(len([f for f in os.listdir(SALIDA) if f.endswith(".ogg")]), "sonidos")
