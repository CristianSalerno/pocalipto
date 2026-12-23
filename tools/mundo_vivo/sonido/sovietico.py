"""Sonidos de MS-07: la tos de la Lata, las seis armas nuevas, el cuerpo a cuerpo, la balalaika y la botella.
Todo es síntesis propia (numpy + scipy), nada de fuera. Semilla fija: sale siempre igual.
Uso: python3 tools/mundo_vivo/sonido/sovietico.py   -> assets/audio/sfx/*.wav  (necesita soundfile)"""
import numpy as np
from scipy.signal import butter, fftconvolve, sosfilt

import armas
import entorno
from armas import clic, golpe, guardar
from entorno import HZ, modos, poner, ruido, t

entorno.azar = armas.azar = azar = np.random.default_rng(1917)


# ------------------------------------------------------------------ la Lata
def explosion_motor(fuerza=1.0, grave=62):
    """Una explosión suelta de un cilindro: golpe grave y chapa que tiembla."""
    seg = 0.16
    a = t(seg)
    x = np.sin(2 * np.pi * np.cumsum(grave + 70 * np.exp(-a / 0.012)) / HZ) * np.exp(-a / 0.035)
    x += golpe(seg, 90, 900, 0.02) * 0.7
    x += modos(seg, 210, (1, 1.7, 2.9), 0.03, 0.5) * 0.25
    return x * fuerza


def tos(veces, corte):
    """El arranque que gira y gira (rrr-rrr-rrr), dos toses y nada."""
    seg = corte + 1.0
    x = np.zeros(int(seg * HZ))
    en, k = 0.02, 0
    while en < corte:
        lento = 1 + 0.35 * en / corte   # la batería va cansándose
        poner(x, ruido(0.075, 300, 2600) * np.hanning(int(0.075 * HZ)) * 0.5
              + modos(0.075, 430 / lento, (1, 2.02, 3.1), 0.03, 0.7) * 0.3, en, 0.55 if k % 2 else 0.8)
        en += 0.083 * lento
        k += 1
    for i in range(veces):
        poner(x, explosion_motor(1.0 - i * 0.18, azar.uniform(50, 66)), corte + i * azar.uniform(0.13, 0.2), 1.3)
    poner(x, ruido(0.5, 200, 1500) * np.exp(-t(0.5) / 0.12), corte + 0.3, 0.18)   # el suspiro final
    return np.tanh(x * 1.3)


def petardeo():
    """El escape que explota: seco, con el tubo que resuena."""
    x = np.zeros(int(0.9 * HZ))
    poner(x, golpe(0.5, 200, 8000, 0.012) * 1.6 + golpe(0.5, 70, 900, 0.05), 0.0)
    poner(x, modos(0.5, 128, (1, 2.0, 3.02, 4.1), 0.07, 0.6), 0.0, 0.9)
    poner(x, explosion_motor(0.7), 0.13, 0.8)
    poner(x, explosion_motor(0.5), 0.24, 0.8)
    return np.tanh(x * 1.6)


# ------------------------------------------------------------------ los tiros
def tiro(seg, brillo, cuerpo, grave, largo, eco_seg, apriete=1.5):
    """La misma receta que la pistola, con otra garganta para cada arma."""
    a = t(seg)
    x = golpe(seg, 500, 14000, 0.011 * largo) * brillo + golpe(seg, 160, 2600, 0.04 * largo) * cuerpo
    f = grave + grave * 2.2 * np.exp(-a / 0.018)
    x += np.sin(2 * np.pi * np.cumsum(f) / HZ) * np.exp(-a / (0.06 * largo)) * 2.4
    x *= np.minimum(1, a / 0.0004)
    x = np.tanh(x * apriete * azar.uniform(0.92, 1.08))
    r = np.zeros(int(min(seg, 1.4) * HZ))
    for en in np.sort(azar.uniform(0.03, 0.45, 10)):
        r[int(en * HZ)] += azar.choice([-1, 1]) * 0.35 * np.exp(-en / eco_seg)
    n = len(r)
    r += azar.standard_normal(n) * np.exp(-np.arange(n) / HZ / (eco_seg * 1.4)) * 0.011
    eco = sosfilt(butter(2, 2100, "low", fs=HZ, output="sos"), fftconvolve(x, r)[:len(x)])
    return x + eco * 0.6


def con_mecanismo(x, base, en=(0.04, 0.075), cuanto=0.13):
    for i, e in enumerate(en):
        poner(x, clic(base * azar.uniform(0.94, 1.06) * (1 - i * 0.2)), e, cuanto)
    return x


# ------------------------------------------------------------------ recargas
def serie(seg, *cosas):
    x = np.zeros(int(seg * HZ))
    for y, en, cuanto in cosas:
        poner(x, y, en, cuanto)
    return x


def roce(seg, bajo, alto):
    return ruido(seg, bajo, alto) * np.sin(np.linspace(0, np.pi, int(seg * HZ))) ** 2


def trinquete(n, base, paso):
    x = np.zeros(int((n * paso + 0.15) * HZ))
    for i in range(n):
        poner(x, clic(base * azar.uniform(0.97, 1.03), 0.006, 0.4), i * paso, 0.6)
    return x


# ------------------------------------------------------------------ cuerpo a cuerpo
def silbido(seg, bajo, alto):
    x = ruido(seg, bajo, alto)
    e = np.linspace(0, 1, len(x))
    return x * np.exp(-((e - 0.45) / 0.17) ** 2)


def filo():
    """Hoja que entra: silbido corto, chasquido húmedo y el acero que canta."""
    return serie(0.45, (silbido(0.12, 2500, 9000), 0.0, 0.3), (golpe(0.2, 120, 1100, 0.03), 0.06, 1.0),
                 (golpe(0.2, 1200, 5000, 0.012), 0.06, 0.4), (modos(0.35, 2900, (1, 1.51, 2.3), 0.06, 0.6), 0.06, 0.16))


def mazazo(base, caida):
    """Hierro contra algo blando que no lo esperaba."""
    return serie(0.5, (golpe(0.25, 70, 700, 0.035), 0.0, 1.2), (modos(0.45, base, (1, 1.58, 2.44, 3.6), caida, 0.7), 0.0, 0.5),
                 (golpe(0.1, 1500, 7000, 0.004), 0.0, 0.4))


def cuerda(f, seg, brillo=0.5):
    """Cuerda pulsada (Karplus-Strong): un ruido que da vueltas y se va redondeando."""
    n = int(HZ / f)
    b = azar.uniform(-1, 1, n)
    sal = np.zeros(int(seg * HZ))
    for i in range(0, len(sal), n):
        m = min(n, len(sal) - i)
        sal[i:i + m] = b[:m]
        b = 0.996 * (brillo * b + (1 - brillo) * np.roll(b, 1))
    return sal


def balalaika(notas, rota=False):
    """Rasgueo de tres cuerdas y la caja triangular que recibe el golpe."""
    seg = 1.5
    x = np.zeros(int(seg * HZ))
    for i, f in enumerate(notas):
        poner(x, cuerda(f, seg - 0.1, 0.62), 0.012 + i * 0.014, 0.42)
    caja = modos(0.4, 215, (1, 1.93, 2.7, 3.9), 0.05, 0.6)
    poner(x, caja, 0.0, 0.9)
    poner(x, golpe(0.2, 200, 2500, 0.014), 0.0, 0.7)
    x += sosfilt(butter(2, [300, 900], "band", fs=HZ, output="sos"), x) * 0.8
    if rota:
        poner(x, cuerda(notas[-1] * 2.7, 0.6, 0.8), 0.1, 0.5)
    return x


# ------------------------------------------------------------------ la botella
def mecha():
    x = np.zeros(int(0.8 * HZ))
    poner(x, golpe(0.2, 1800, 9000, 0.03), 0.0, 0.7)      # el fósforo
    y = ruido(0.7, 300, 5000) * np.exp(-((t(0.7) - 0.14) / 0.16) ** 2)
    poner(x, y, 0.06, 0.9)
    return x


def incendio():
    """Vidrio que revienta y el alcohol que prende de golpe (fuuuum)."""
    seg = 1.8
    a = t(seg)
    x = np.zeros(int(seg * HZ))
    for _ in range(14):
        poner(x, modos(0.3, azar.uniform(2600, 7200), (1, 1.4, 2.2), 0.03, 0.7), abs(azar.normal(0, 0.06)), azar.uniform(0.08, 0.3))
    poner(x, golpe(0.3, 1500, 12000, 0.012), 0.0, 0.8)
    f = ruido(seg, 60, 900) * (np.minimum(1, a / 0.09)) * np.exp(-a / 0.42)
    x += f * 1.8 + np.sin(2 * np.pi * np.cumsum(44 + 50 * np.exp(-a / 0.2)) / HZ) * np.exp(-a / 0.25) * np.minimum(1, a / 0.05) * 0.8
    return np.tanh(x)


if __name__ == "__main__":
    for i, (veces, corte) in enumerate([(2, 0.75), (3, 0.95), (1, 1.2)], 1):
        guardar("lata_tos_%d" % i, tos(veces, corte), 0.7)
    for i in (1, 2):
        guardar("lata_petardeo_%d" % i, petardeo(), 0.85)
    for i in (1, 2, 3):
        guardar("comisaria_tiro_%d" % i, con_mecanismo(tiro(1.3, 1.7, 0.9, 64, 0.85, 0.15), 2100), 0.92)
        guardar("revolver_tiro_%d" % i, tiro(1.6, 1.4, 1.3, 52, 1.25, 0.19), 0.95)
        guardar("escopeta_tiro_%d" % i, tiro(2.0, 1.2, 2.0, 40, 1.9, 0.26, 1.9), 0.97)
        guardar("cerrojo_tiro_%d" % i, tiro(2.4, 2.0, 1.4, 46, 1.35, 0.42, 1.8), 0.97)
        guardar("asalto_tiro_%d" % i, con_mecanismo(tiro(1.2, 1.6, 1.4, 54, 0.95, 0.2, 1.7), 1300, (0.03, 0.06), 0.2), 0.93)
        guardar("tambor_tiro_%d" % i, con_mecanismo(tiro(0.9, 1.5, 1.0, 72, 0.7, 0.13), 1700, (0.025, 0.05), 0.2), 0.9)
        guardar("filo_%d" % i, filo(), 0.7)
        guardar("casquillo_carton_%d" % i, serie(0.5, (modos(0.2, 900 * azar.uniform(0.9, 1.1), (1, 1.7, 2.6), 0.018, 0.5), 0.0, 1.0),
                (modos(0.2, 980, (1, 1.7, 2.6), 0.015, 0.5), 0.15, 0.5), (modos(0.2, 1040, (1, 1.7), 0.012, 0.5), 0.23, 0.25)), 0.4)
    # Mi menor, la, y una que suena mal a propósito
    for i, notas in enumerate([(329.6, 392.0, 493.9), (329.6, 440.0, 523.3), (293.7, 370.0, 440.0), (311.1, 340.0, 480.0)], 1):
        guardar("balalaika_%d" % i, balalaika(notas, i == 4), 0.8)
    guardar("mazazo_1", mazazo(620, 0.05), 0.8)
    guardar("mazazo_2", mazazo(540, 0.07), 0.8)
    guardar("mazazo_cano", mazazo(410, 0.22), 0.8)          # el caño canta
    guardar("sarten_hoz_martillo", serie(1.6, (modos(1.5, 1180, (1, 1.49, 2.37, 3.41, 4.6), 0.45, 0.75), 0.0, 1.0),
            (golpe(0.1, 2000, 10000, 0.004), 0.0, 0.6)), 0.7)  # hoz contra martillo: ¡clang!
    guardar("aire_pesado", silbido(0.32, 250, 2400), 0.4)
    guardar("aire_filo", silbido(0.24, 1400, 7500), 0.35)
    guardar("arma_atasco", serie(0.4, (clic(900, 0.01), 0.0, 0.8), (roce(0.12, 900, 4000), 0.05, 0.25), (golpe(0.15, 200, 1500, 0.015), 0.16, 0.6)), 0.6)
    guardar("arma_destraba", serie(0.55, (armas.corredera(), 0.0, 1.0), (clic(2600, 0.02), 0.34, 0.4)), 0.65)
    guardar("revolver_abre", serie(0.5, (clic(1500), 0.0, 0.8), (trinquete(4, 2600, 0.035), 0.1, 0.4)), 0.55)
    guardar("revolver_bala", serie(0.25, (roce(0.07, 1500, 6000), 0.0, 0.3), (clic(2300, 0.008), 0.07, 0.8)), 0.45)
    guardar("revolver_cierra", serie(0.6, (trinquete(6, 2700, 0.028), 0.0, 0.45), (clic(1150, 0.02, 0.8), 0.24, 1.0)), 0.6)
    guardar("escopeta_abre", serie(0.5, (clic(950, 0.018, 0.8), 0.0, 1.0), (golpe(0.2, 150, 900, 0.03), 0.1, 0.6)), 0.65)
    guardar("escopeta_cartucho", serie(0.3, (roce(0.12, 500, 2600), 0.0, 0.35), (golpe(0.1, 250, 1500, 0.014), 0.12, 0.8)), 0.45)
    guardar("escopeta_cierra", serie(0.5, (golpe(0.2, 120, 1200, 0.025), 0.0, 1.0), (clic(820, 0.025, 0.9), 0.0, 1.0)), 0.75)
    guardar("cerrojo_abre", serie(0.5, (clic(1400), 0.0, 0.8), (roce(0.14, 900, 5000), 0.05, 0.35), (clic(1050, 0.018), 0.2, 0.9)), 0.6)
    guardar("cerrojo_cierra", serie(0.5, (roce(0.13, 900, 5000), 0.0, 0.35), (clic(1200, 0.018), 0.13, 0.9), (clic(1700), 0.24, 0.7)), 0.65)
    guardar("peine_entra", serie(0.6, (trinquete(5, 1900, 0.045), 0.0, 0.7), (golpe(0.15, 200, 1200, 0.02), 0.25, 0.6)), 0.55)
    guardar("fusil_cargador_sale", serie(0.5, (clic(1250, 0.016), 0.0, 1.0), (roce(0.15, 700, 3200), 0.04, 0.25), (golpe(0.12, 150, 900, 0.022), 0.22, 0.5)), 0.6)
    guardar("fusil_cargador_entra", serie(0.5, (roce(0.12, 700, 3200), 0.0, 0.25), (golpe(0.2, 110, 900, 0.028), 0.13, 1.0), (clic(980, 0.02, 0.8), 0.14, 1.0)), 0.7)
    guardar("fusil_cerrojo", serie(0.5, (roce(0.1, 900, 5000), 0.0, 0.3), (clic(1100, 0.015), 0.1, 0.8), (golpe(0.15, 160, 1300, 0.02), 0.2, 0.8), (clic(900, 0.024, 0.8), 0.2, 1.0)), 0.7)
    guardar("botella_mecha", mecha(), 0.5)
    guardar("botella_incendio", incendio(), 0.95)
