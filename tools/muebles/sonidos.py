"""Sonidos de los muebles soviéticos (MS-02). Todo síntesis propia (numpy + scipy), nada de fuera.
Uso: python3 tools/muebles/sonidos.py   -> assets/audio/sfx/mueble_*.wav   Sale siempre igual (semilla fija)."""
import os
import sys

import numpy as np
import soundfile

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "mundo_vivo", "sonido"))
sys.dont_write_bytecode = True
from entorno import HZ, bucle, filtro, joroba, lento, modos, poner, ruido, t  # noqa: E402

SALIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio", "sfx")
az = np.random.default_rng(1917)


def guardar(nombre, x, pico=0.8, mate=None):
    x = np.asarray(x, dtype=float)
    if mate:
        x = filtro(x, 30, mate)
    x = x / (np.max(np.abs(x)) + 1e-9) * pico
    n = min(len(x) // 8, 200)
    if not nombre.endswith("_bucle"):
        x[-n:] *= np.linspace(1, 0, n)
    soundfile.write(os.path.join(SALIDA, "mueble_%s.wav" % nombre), x, HZ, subtype="PCM_16")


def vacio(seg):
    return np.zeros(int(HZ * seg))


def golpe(seg, base, razones, caida, bajo, alto, soplo, brillo=1.0):
    """Golpe corto: el cuerpo que vibra más el chasquido del contacto."""
    y = modos(seg, base, razones, caida, brillo)
    r = ruido(seg, bajo, alto) * np.exp(-t(seg) / (caida * 0.35))
    return y + r * soplo


MADERA = (1, 2.3, 3.9, 5.2, 7.4)
CHAPA = (1, 1.47, 2.09, 2.56, 3.39, 4.4, 5.6)
VIDRIO = (1, 2.32, 4.25, 6.63, 9.38)


def crujido(seg, f0, f1, dientes, aspero=0.5):
    """Bisagra: tirones muy seguidos que excitan la madera (adhesión y resbalón)."""
    a = t(seg)
    f = f0 + (f1 - f0) * lento(seg, seg / 5)
    ritmo = np.cumsum(dientes * (0.5 + lento(seg, 0.07))) / HZ
    pulso = (np.diff(np.floor(ritmo), prepend=0) > 0).astype(float)
    cola = np.exp(-t(0.03) / 0.006)
    exc = np.convolve(pulso, cola)[:len(a)]
    y = np.sin(2 * np.pi * np.cumsum(f) / HZ) * exc + 0.5 * np.sin(2 * np.pi * np.cumsum(f * 2.7) / HZ) * exc
    return (y + aspero * exc * ruido(seg, 600, 5000) * 0.4) * joroba(seg, seg * 0.15, seg * 0.4)


def voz(seg, tono=120, prisa=6.5, abre=1.0):
    """Alguien habla y no se le entiende nada: garganta por tres filtros que cambian con cada sílaba."""
    a = t(seg)
    f = tono * (1 + 0.16 * (lento(seg, 0.35) - 0.5))
    fase = np.cumsum(f) / HZ
    g = (fase % 1.0) * 2 - 1
    g = np.diff(g, prepend=0) * -1 + 0.4 * g
    silabas = np.clip(np.sin(2 * np.pi * prisa * a + 3 * lento(seg, 0.6)) + 0.35, 0, 1) * (lento(seg, 0.9) > 0.28)
    y = np.zeros(len(a))
    for lo, hi, w in ((300, 800, 1.0), (850, 2100, 0.7 * abre), (2300, 3200, 0.3 * abre)):
        m = lento(seg, 0.13)
        y += (filtro(g, lo, (lo + hi) / 2) * (1 - m) + filtro(g, (lo + hi) / 2, hi) * m) * w
    y += ruido(seg, 3000, 7000) * 0.02 * (lento(seg, 0.09) > 0.75)
    k = int(0.012 * HZ)
    return y * np.convolve(silabas, np.ones(k) / k, "same")


def nota(f, seg, clase="valvula"):
    a = t(seg)
    if clase == "cuerda":
        y = sum(np.sin(2 * np.pi * f * k * (1 + 0.0004 * k * k) * a) * np.exp(-a * (1.6 + 0.9 * k)) / k for k in range(1, 9))
    elif clase == "piano":
        y = sum(np.sin(2 * np.pi * f * d * k * (1 + 0.0003 * k * k) * a) * np.exp(-a * (1.1 + 0.6 * k)) / k ** 1.3
                for k in range(1, 8) for d in (1, 1.008))
    elif clase == "fuelle":
        y = sum(np.sin(2 * np.pi * f * d * k * a) / k ** 0.8 for k in range(1, 12) for d in (1, 1.006)) * joroba(seg, 0.05, 0.08)
    else:
        y = sum(np.sin(2 * np.pi * f * k * a + 0.3 * np.sin(2 * np.pi * 5.2 * a)) / k ** 1.4 for k in range(1, 6)) * joroba(seg, 0.03, min(0.2, seg / 3))
    return y


# Melodía propia (inventada aquí): una marcha lenta y solemne que siempre tropieza en el mismo sitio.
MARCHA = [(0, 1.5), (0, .5), (5, 1), (7, 1), (8, 1.5), (7, .5), (5, 2), (3, 1), (5, 1), (7, 1), (3, 1), (2, 2), (0, 2)]


def melodia(pulso, base, clase="valvula", adorno=True):
    total = sum(d for _, d in MARCHA) * pulso
    y = vacio(total + 0.5)
    en = 0.0
    for s, d in MARCHA:
        f = base * 2 ** (s / 12)
        poner(y, nota(f, d * pulso * 1.05, clase), en, 0.6)
        if adorno:
            poner(y, nota(f / 2, d * pulso, clase), en, 0.35)
            poner(y, nota(base / 2 * 2 ** (7 / 12), pulso * 0.4, clase), en, 0.25)
        en += d * pulso
    return y[:int(total * HZ)]


def main():
    for i in (1, 2, 3):
        guardar("madera_%d" % i, golpe(0.35, 150 + 45 * i, MADERA, 0.055, 200, 3500, 0.5), 0.8)
        guardar("loza_%d" % i, golpe(0.4, 900 + 260 * i, (1, 1.83, 2.9, 4.1), 0.09, 1500, 9000, 0.25), 0.6)
        guardar("vidrio_%d" % i, golpe(0.6, 1500 + 420 * i, VIDRIO, 0.16, 3000, 12000, 0.12), 0.55)
        guardar("lata_%d" % i, golpe(0.4, 520 + 170 * i, CHAPA, 0.08, 1000, 9000, 0.4), 0.65)
        guardar("chapa_%d" % i, golpe(0.7, 130 + 40 * i, CHAPA, 0.2, 200, 6000, 0.35), 0.8)
        guardar("blando_%d" % i, ruido(0.28, 60, 420 + 60 * i) * np.exp(-t(0.28) / 0.05), 0.8)
        p = ruido(0.4, 1500, 9000) * lento(0.4, 0.02) ** 3 * joroba(0.4, 0.02, 0.25)
        guardar("papel_%d" % i, p, 0.45)
        guardar("tecla_%d" % i, golpe(0.18, 1100 + 200 * i, CHAPA, 0.02, 1500, 9000, 0.9), 0.6)
        guardar("goma_%d" % i, golpe(0.3, 85 + 20 * i, (1, 1.9, 2.7), 0.07, 80, 900, 0.6), 0.75)
    # abrir y cerrar
    y = crujido(0.75, 420, 900, 55)
    poner(y, golpe(0.2, 240, MADERA, 0.04, 300, 4000, 0.6), 0.0, 2.2)
    guardar("puerta", y, 0.7)
    y = ruido(0.55, 180, 2600) * joroba(0.55, 0.05, 0.12) * (0.6 + 0.4 * lento(0.55, 0.03))
    poner(y, golpe(0.25, 180, MADERA, 0.05, 200, 3000, 0.7), 0.42, 6)
    guardar("cajon", y, 0.7)
    y = crujido(0.7, 700, 1500, 80, 0.8) * 0.5
    poner(y, golpe(0.5, 210, CHAPA, 0.13, 300, 6000, 0.5), 0.0, 1.6)
    guardar("chapa_abre", y, 0.75)
    y = vacio(0.9)
    poner(y, golpe(0.25, 320, CHAPA, 0.05, 400, 6000, 0.9), 0.0, 1.5)
    poner(y, ruido(0.35, 150, 1200) * joroba(0.35, 0.03, 0.25), 0.07, 0.5)
    for k in range(4):
        poner(y, golpe(0.3, 1700 + 210 * k, VIDRIO, 0.1, 3000, 9000, 0.1), 0.2 + 0.11 * k, 0.25)
    guardar("heladera", y, 0.8)
    y = crujido(1.0, 260, 520, 38, 0.7)
    poner(y, golpe(0.4, 110, MADERA, 0.09, 80, 1500, 0.7), 0.78, 2.5)
    guardar("tapa", y, 0.75)
    guardar("carton", ruido(0.6, 250, 3800) * lento(0.6, 0.03) ** 2 * joroba(0.6, 0.04, 0.3), 0.6)
    y = vacio(1.1)
    for k in range(7):
        poner(y, golpe(0.06, 2100, CHAPA, 0.008, 2000, 9000, 0.8), 0.09 * k, 0.5)
    poner(y, golpe(0.5, 95, CHAPA, 0.16, 80, 2500, 0.7), 0.66, 2.2)
    guardar("caja_fuerte", y, 0.8)
    # sentarse y camas: muelles que se quejan
    y = vacio(0.9)
    for k, f in enumerate((310, 420, 365, 510)):
        a = t(0.5)
        poner(y, np.sin(2 * np.pi * (f * a + 60 * np.sin(2 * np.pi * 7 * a) / 7)) * np.exp(-a / 0.12), 0.05 + 0.13 * k, 0.4)
    poner(y, ruido(0.4, 60, 500) * np.exp(-t(0.4) / 0.09), 0.0, 1.2)
    guardar("resorte", y, 0.6)
    # agua, gas, inodoro
    a = 3.2
    y = ruido(a, 500, 7000) * (0.5 + 0.5 * lento(a, 0.04)) * joroba(a, 0.25, 0.5)
    y += ruido(a, 90, 260) * lento(a, 0.12) ** 2 * joroba(a, 0.02, 0.6) * 0.9
    poner(y, crujido(0.3, 900, 1300, 60), 0.0, 1.5)
    guardar("canilla", y, 0.55)
    y = vacio(5.0)
    poner(y, golpe(0.3, 700, CHAPA, 0.05, 900, 7000, 0.7), 0.0, 2.0)
    b = 4.6
    poner(y, ruido(b, 120, 2400) * joroba(b, 0.25, 3.2) * (0.55 + 0.45 * lento(b, 0.09)), 0.25, 1.3)
    f = 140 + 60 * lento(b, 0.2)
    poner(y, np.sin(2 * np.pi * np.cumsum(f) / HZ) * lento(b, 0.1) ** 3 * joroba(b, 1.5, 1.5), 0.25, 1.4)
    guardar("inodoro", y, 0.75)
    y = vacio(1.6)
    for k in range(3):
        poner(y, golpe(0.05, 2600, CHAPA, 0.006, 3000, 12000, 1.0), 0.16 * k, 0.8)
    poner(y, ruido(1.1, 90, 900) * joroba(1.1, 0.05, 0.9), 0.4, 0.8)
    guardar("gas", y, 0.6)
    # teléfonos
    y = vacio(1.5)
    for k in range(9):
        poner(y, golpe(0.04, 1500, CHAPA, 0.007, 1200, 8000, 1.0), 0.28 + 0.075 * k, 0.7)
    poner(y, ruido(0.28, 900, 5000) * joroba(0.28, 0.03, 0.05), 0.0, 0.25)
    poner(y, golpe(0.2, 800, CHAPA, 0.03, 900, 6000, 0.8), 1.05, 1.0)
    guardar("disco", y, 0.55)
    y = np.concatenate([np.sin(2 * np.pi * 425 * t(0.9)) * joroba(0.9, 0.01, 0.01) * 0.6, vacio(0.5), voz(4.6, 105)])
    guardar("telefono", filtro(y, 380, 3000) + ruido(len(y) / HZ + 0.001, 400, 3000)[:len(y)] * 0.015, 0.45)
    # aparatos (bucles)
    m = melodia(0.62, 174.6)
    seg = len(m) / HZ
    est = ruido(seg, 500, 5000) * (0.05 + 0.10 * lento(seg, 0.8) ** 4)
    guardar("radio_bucle", bucle(filtro(m, 250, 3400) + est + 0.05 * np.sin(2 * np.pi * 100 * t(seg)), 0.3), 0.5)
    v = voz(11, 96, 5.0)
    v = v / np.max(np.abs(v))
    guardar("radio_voz_bucle", bucle(filtro(v, 280, 3000) + ruido(11, 500, 4000) * 0.02, 0.3), 0.5)
    v = voz(9, 118, 5.6)
    v = v / np.max(np.abs(v))
    guardar("tele_bucle", bucle(v * 0.8 + ruido(9, 1500, 9000) * 0.03 + 0.04 * np.sin(2 * np.pi * 50 * t(9)) + 0.012 * np.sin(2 * np.pi * 15600 * t(9)), 0.3), 0.45)
    m = melodia(0.52, 233.1, "piano")
    seg = len(m) / HZ
    chis = np.zeros(len(m))
    for en in az.uniform(0, seg - 0.05, 110):
        poner(chis, ruido(0.004, 1500, 9000), en, az.uniform(0.05, 0.5))
    vai = np.interp(t(seg) + 0.0035 * np.sin(2 * np.pi * 0.55 * t(seg)), t(seg), m)
    guardar("tocadiscos_bucle", bucle(filtro(vai, 180, 5200) + chis + ruido(seg, 300, 6000) * 0.03, 0.3), 0.5)
    # instrumentos (mal tocados, a propósito)
    y = vacio(2.6)
    for k, s in enumerate((0, 3, 7, 6.7, 12)):
        poner(y, nota(130.8 * 2 ** (s / 12), 2.0, "piano"), 0.16 * k)
    guardar("piano", y, 0.6)
    y = vacio(2.4)
    for k, s in enumerate((0, 7, 12, 14.6, 19, 24.3)):
        poner(y, nota(82.4 * 2 ** (s / 12), 2.2, "cuerda"), 0.035 * k)
    guardar("guitarra", y, 0.6)
    y = vacio(2.2)
    for en, d, ss in ((0, .5, (0, 4, 7)), (.55, .3, (2, 5, 9)), (.9, 1.2, (0, 4.4, 7))):
        for s in ss:
            poner(y, nota(220 * 2 ** (s / 12), d, "fuelle"), en, 0.3)
    guardar("acordeon", y, 0.5)
    # tienda y oficina
    y = vacio(1.4)
    for k in range(4):
        poner(y, golpe(0.06, 900, CHAPA, 0.012, 900, 7000, 1.0), 0.05 * k, 0.7)
    poner(y, modos(1.1, 2350, (1, 2.4, 3.9), 0.35), 0.24, 1.0)
    poner(y, golpe(0.3, 260, CHAPA, 0.07, 200, 3000, 0.6), 0.3, 1.4)
    guardar("registradora", y, 0.65)
    y = vacio(0.9)
    for k in range(6):
        poner(y, golpe(0.07, 800 + 60 * k, MADERA, 0.012, 1200, 8000, 0.6), 0.07 * k + az.uniform(0, 0.03), 0.8)
    guardar("abaco", y, 0.6)
    y = golpe(0.4, 95, MADERA, 0.06, 80, 1600, 1.2)
    poner(y, golpe(0.1, 1300, CHAPA, 0.015, 1500, 7000, 0.4), 0.0, 0.5)
    guardar("sello", y, 0.85)
    y = vacio(1.3)
    for k in range(9):
        poner(y, golpe(0.06, 1000 + az.uniform(0, 500), CHAPA, 0.01, 1500, 9000, 0.9), 0.075 * k + az.uniform(0, 0.03), 0.7)
    poner(y, modos(0.5, 3100, (1, 2.7), 0.2), 0.78, 0.8)
    guardar("maquina_escribir", y, 0.6)
    y = vacio(2.6)
    poner(y, golpe(0.15, 2600, VIDRIO, 0.05, 3000, 12000, 0.3), 0.0, 0.7)
    poner(y, golpe(0.4, 160, CHAPA, 0.12, 150, 3000, 0.6), 0.35, 1.3)
    poner(y, ruido(1.7, 900, 9000) * joroba(1.7, 0.1, 0.5) * (0.6 + 0.4 * lento(1.7, 0.03)), 0.6, 0.6)
    guardar("soda", y, 0.6)
    y = vacio(0.6)
    for k in range(4):
        poner(y, golpe(0.3, 3300 + 300 * k, VIDRIO, 0.06, 4000, 12000, 0.1), 0.08 * k, 0.8 / (k + 1))
    guardar("moneda", y, 0.5)
    # varios
    guardar("reloj", np.concatenate([golpe(0.5, 1500, MADERA, 0.012, 1500, 8000, 0.7), golpe(0.5, 1250, MADERA, 0.012, 1200, 7000, 0.7)] * 2), 0.45)
    y = vacio(1.6)
    for k in range(22):
        poner(y, modos(0.12, 2500 if k % 2 else 2900, (1, 2.4, 3.8), 0.05), 0.045 * k, 0.6)
    guardar("despertador", y, 0.55)
    y = vacio(2.2)
    poner(y, crujido(0.8, 900, 1500, 90, 0.3), 0.0)
    poner(y, crujido(0.9, 700, 1250, 80, 0.3), 1.05)
    guardar("chirrido", y, 0.5)
    y = vacio(1.5)
    for k in range(3):
        poner(y, golpe(0.12, 420, CHAPA, 0.03, 300, 4000, 0.6), 0.4 * k, 0.8)
        poner(y, ruido(0.3, 300, 3500) * joroba(0.3, 0.05, 0.1), 0.4 * k + 0.08, 0.35)
    guardar("bomba", y, 0.6)
    guardar("globo", crujido(1.4, 500, 800, 26, 0.2) * np.linspace(1, 0.1, int(HZ * 1.4)), 0.4)
    guardar("peluche", np.sin(2 * np.pi * np.cumsum(np.linspace(900, 1500, int(HZ * 0.22))) / HZ) * joroba(0.22, 0.03, 0.08), 0.35)


main()
