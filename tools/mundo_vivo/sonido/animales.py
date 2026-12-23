"""Voces de los animales (MS-03): todo síntesis propia (numpy + scipy), nada de fuera.
Una garganta (armónicos de un tono que se mueve) pasa por una boca (formantes que también se mueven) y se le suma
aire y aspereza. 3 variantes de cada una.
Uso: python3 tools/mundo_vivo/sonido/animales.py [filtro]  -> assets/audio/mundo/animales/*.ogg"""
import os
import sys

import numpy as np
from scipy.signal import istft, stft

import entorno as E
from entorno import HZ, filtro, joroba, lejos, lento, poner, ruido, t

E.SALIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "assets", "audio", "mundo", "animales")
os.makedirs(E.SALIDA, exist_ok=True)
azar = E.azar
FILTRO = sys.argv[1] if len(sys.argv) > 1 else ""


def curva(seg, puntos):
    """[(momento 0..1, valor)...] suavizada."""
    a = np.linspace(0, 1, int(HZ * seg))
    y = np.interp(a, [p[0] for p in puntos], [p[1] for p in puntos])
    n = max(3, int(0.012 * HZ)) | 1
    k = np.hanning(n); k /= k.sum()
    return np.convolve(np.pad(y, n // 2, mode="edge"), k, "valid")[:len(a)]


def boca(f, formantes):
    """Cuánto deja pasar la boca a la frecuencia f. formantes: (frecuencia, ancho, fuerza), cada una número o curva."""
    y = 0.0
    for fr, an, fu in formantes:
        y = y + fu / (1 + ((f - fr) / (an * .5)) ** 2)
    return y


def garganta(seg, tono, formantes, inclina=1.0, temblor=.006, aspero=0.0, aspero_hz=45, medio=0.0):
    n = int(HZ * seg)
    f0 = tono * (1 + temblor * 2 * (lento(seg, .018)[:n] - .5) + temblor * (lento(seg, .11)[:n] - .5))
    fase = 2 * np.pi * np.cumsum(f0) / HZ
    y = np.zeros(n)
    for k in range(1, int(min(70, 13000 / f0.min())) + 1):
        fk = k * f0
        y += np.sin(k * fase + azar.random() * 6) * boca(fk, formantes) * k ** -inclina * (fk < 15000)
    if medio:  # voz quebrada: medio tono por debajo
        for k in range(1, 24):
            fk = (k - .5) * f0
            y += medio * np.sin((k - .5) * fase + azar.random() * 6) * boca(fk, formantes) * k ** -inclina
    if aspero:
        v = np.clip(.5 + .5 * np.sin(2 * np.pi * np.cumsum(aspero_hz * (.75 + .5 * lento(seg, .05)[:n])) / HZ), 0, 1) ** 1.6
        y *= 1 - aspero + aspero * v * (.6 + .8 * lento(seg, .02)[:n])
    return y / (np.sqrt(np.mean(y * y)) + 1e-9)


def aire(seg, formantes):
    """Ruido que pasa por la misma boca."""
    n = int(HZ * seg)
    f, tt, Z = stft(azar.standard_normal(n), HZ, nperseg=512, noverlap=384)
    i = np.clip((tt * HZ).astype(int), 0, n - 1)
    fs = [tuple(np.broadcast_to(v, (n,))[i][None, :] if np.ndim(v) else v for v in x) for x in formantes]
    _, y = istft(Z * boca(f[:, None], fs), HZ, nperseg=512, noverlap=384)
    y = np.pad(y, (0, max(0, n - len(y))))[:n]
    return y / (np.sqrt(np.mean(y * y)) + 1e-9)


def sale(nombre, hacer, veces=3, pico=.8):
    if FILTRO and FILTRO not in nombre:
        return
    for i in range(veces):
        E.guardar("%s_%d" % (nombre, i + 1), hacer(i), pico)
    print(nombre, flush=True)


def v(a, b):
    return azar.uniform(a, b)


# ------------------------------------------------------------------------------------------------- perro
def ladrido(i, alto=1.0, seg=.2):
    s = seg * v(.85, 1.15); g = alto * v(.92, 1.1)
    f0 = curva(s, [(0, 260 * g), (.18, 480 * g), (.45, 430 * g), (1, 210 * g)])
    fo = [(curva(s, [(0, 420), (.25, 950), (.6, 820), (1, 420)]) * g ** .4, 420, 1.0), (curva(s, [(0, 1100), (.3, 1750), (1, 1100)]), 600, .65), (3100, 1200, .28)]
    e = curva(s, [(0, 0), (.06, 1), (.35, .85), (.7, .25), (1, 0)])
    y = garganta(s, f0, fo, .55, .03, .45, 85, .35) + .55 * aire(s, fo)
    golpe = np.sin(2 * np.pi * np.cumsum(curva(s, [(0, 190), (1, 80)])) / HZ) * np.exp(-t(s) / .035)[:len(y)] * .9
    return np.concatenate([np.tanh((y + golpe) * e * .9), np.zeros(int(.03 * HZ))])


def grunido(i, f=78, seg=1.3, fo=((330, 260, 1.0), (850, 420, .45), (2100, 900, .14))):
    s = seg * v(.85, 1.2); f *= v(.9, 1.1)
    y = garganta(s, curva(s, [(0, f), (.4, f * 1.18), (1, f * .92)]), list(fo), .45, .05, .85, 27, .5) + .35 * aire(s, list(fo))
    return y * joroba(s, .12, .25) * (.6 + .4 * lento(s, .15))


def lloro(i):
    s = v(.55, .95); g = v(.9, 1.15)
    f0 = curva(s, [(0, 620 * g), (.3, 1050 * g), (.6, 980 * g), (1, 560 * g)]) * (1 + .018 * np.sin(2 * np.pi * 11 * t(s)))
    fo = [(1000, 700, 1.0), (2300, 700, .22)]
    return (garganta(s, f0, fo, 1.7, .012) + .05 * aire(s, fo)) * joroba(s, .08, .25)


def jadeo(i):
    s = 1.35; x = np.zeros(int(s * HZ)); p = .02
    while p < s - .16:
        for fr, d, q in ((1350, .085, 1.0), (2100, .07, .55)):
            fo = [(fr * v(.92, 1.08), 700, 1.0), (fr * 2.1, 1500, .35), (520, 300, .25)]
            poner(x, aire(d, fo) * joroba(d, .02, .05), p, q * v(.8, 1.1)); p += d + .012
    return x


def quejido(i):
    s = v(.22, .34); g = v(.9, 1.15)
    fo = [(1500, 900, 1.0), (3000, 1000, .4)]
    return garganta(s, curva(s, [(0, 900 * g), (.12, 1650 * g), (1, 720 * g)]), fo, 1.1, .02, .2, 60) * joroba(s, .012, .16)


def aullido(i, base=1.0, seg=2.6, eco=False):
    s = seg * v(.9, 1.15); g = base * v(.93, 1.08)
    f0 = curva(s, [(0, 290 * g), (.14, 560 * g), (.32, 640 * g), (.7, 600 * g), (1, 330 * g)]) * (1 + .010 * np.sin(2 * np.pi * 4.6 * t(s)))
    fo = [(curva(s, [(0, 420), (.3, 720), (1, 480)]), 420, 1.0), (1250, 500, .25)]
    y = (garganta(s, f0, fo, 1.35, .008) + .06 * aire(s, fo)) * joroba(s, .25, .8)
    return lejos(y, 2600, 2.4, .4) if eco else y


def comer(i):
    x = np.zeros(int(1.2 * HZ))
    for p in np.arange(.02, 1.0, .19):
        d = .09; poner(x, ruido(d, 500, 3800) * joroba(d, .01, .07) * (.4 + .9 * lento(d, .008)), p + v(0, .03), v(.7, 1))
        poner(x, ruido(.06, 180, 700) * joroba(.06, .01, .04), p + .1, .7)
    return x


def olfateo(i):
    x = np.zeros(int(.9 * HZ)); p = .02
    for _ in range(5):
        d = v(.07, .11); poner(x, ruido(d, 1800, 6500) * joroba(d, .03, .04), p, v(.5, 1)); p += d + v(.05, .09)
    return x


def mordida(i):
    s = .32; x = ruido(s, 250, 1800) * joroba(s, .01, .25) * (.3 + lento(s, .02)) * .7
    poner(x, E.modos(.06, 1300 * v(.8, 1.2), [1, 1.7, 2.9], .012), .03, 2.4)
    poner(x, ruido(.04, 1500, 8000) * joroba(.04, .002, .03), .03, 1.1)
    return x


def caricia(i):
    s = .8; return ruido(s, 900, 5200) * joroba(s, .3, .4) * (.4 + .6 * lento(s, .05))


# ------------------------------------------------------------------------------------------------- granja
def mugido(i):
    s = v(1.6, 2.3); g = v(.9, 1.1)
    f0 = curva(s, [(0, 88 * g), (.2, 128 * g), (.55, 172 * g), (.8, 160 * g), (1, 105 * g)])
    fo = [(curva(s, [(0, 230), (.3, 300), (.55, 620), (.85, 560), (1, 350)]), 240, 1.0), (curva(s, [(0, 750), (.55, 1050), (1, 800)]), 320, .42), (2300, 800, .12)]
    return (garganta(s, f0, fo, .75, .012, .22, 33, .12) + .10 * aire(s, fo)) * joroba(s, .28, .45)


def balido(i, f=250, hz=8.5, hondo=.42, seg=1.0, fo2=1750):
    s = seg * v(.8, 1.25); f *= v(.9, 1.12); a = t(s)
    tr = np.sin(2 * np.pi * hz * v(.92, 1.08) * a) * np.clip(a / .15, 0, 1)
    fo = [(curva(s, [(0, 420), (.15, 780), (.8, 720), (1, 480)]), 330, 1.0), (fo2, 450, .75), (2900, 700, .4)]
    return (garganta(s, curva(s, [(0, f * .9), (.15, f * 1.08), (1, f * .86)]) * (1 + .055 * tr), fo, .35, .015, .15, 55) + .16 * aire(s, fo)) * (1 - hondo * (.5 + .5 * tr)) * joroba(s, .05, .22)


def oink(i, g=1.0):
    x = np.zeros(int(1.0 * HZ)); p = .02
    for _ in range(3 if i else 2):
        d = v(.13, .24); f = 105 * g * v(.85, 1.2)
        fo = [(curva(d, [(0, 380), (.5, 620), (1, 420)]) * g ** .5, 260, 1.0), (1350, 500, .5), (2500, 900, .25)]
        poner(x, (garganta(d, curva(d, [(0, f), (.5, f * 1.4), (1, f)]), fo, .3, .06, .8, 38, .4) + .8 * aire(d, fo)) * joroba(d, .03, .07), p, v(.7, 1)); p += d + v(.05, .14)
    return x


def chillido(i, g=1.0):
    s = v(.6, .95); f = 980 * g * v(.9, 1.15)
    fo = [(1500, 900, 1.0), (3000, 900, .8), (4600, 1500, .4)]
    return np.tanh((garganta(s, curva(s, [(0, f * .7), (.15, f * 1.25), (.6, f * 1.35), (1, f * .8)]), fo, .5, .04, .5, 75, .4) + .35 * aire(s, fo)) * joroba(s, .04, .2))


def cacareo(i):
    x = np.zeros(int(1.5 * HZ)); p = .02
    def nota(d, a, b):
        fo = [(1150, 600, 1.0), (2400, 800, .5)]
        return (garganta(d, curva(d, [(0, a), (.35, b), (1, a * .9)]), fo, .7, .03, .35, 65) + .2 * aire(d, fo)) * joroba(d, .012, d * .5)
    for _ in range(3 + i):
        poner(x, nota(v(.055, .085), 420 * v(.9, 1.1), 610 * v(.95, 1.1)), p, v(.45, .75)); p += v(.14, .24)
    if i != 1:
        poner(x, nota(v(.3, .42), 560, 960 * v(.95, 1.1)), p, 1.0)
    return x


def alboroto(i):
    x = np.zeros(int(1.3 * HZ)); p = .0
    fo = [(1500, 800, 1.0), (3100, 1000, .6)]
    while p < 1.1:
        d = v(.08, .17); poner(x, (garganta(d, curva(d, [(0, 700), (.3, 1250 * v(.9, 1.15)), (1, 800)]), fo, .5, .04, .5, 70) + .3 * aire(d, fo)) * joroba(d, .01, d * .5), p, v(.6, 1)); p += d * v(.9, 1.4)
    for q in np.arange(0, 1.1, .075):
        poner(x, ruido(.05, 300, 2600) * joroba(.05, .01, .035), q, .55)
    return x


def relincho(i):
    s = v(1.4, 1.9); a = t(s); g = v(.92, 1.1)
    vib = np.sin(2 * np.pi * np.cumsum(curva(s, [(0, 9), (1, 13)])) / HZ) * np.clip(a / .2, 0, 1)
    f0 = curva(s, [(0, 620 * g), (.12, 1180 * g), (.45, 980 * g), (.8, 560 * g), (1, 330 * g)]) * (1 + .085 * vib)
    fo = [(1100, 700, 1.0), (2300, 800, .6), (3600, 1100, .3)]
    return (garganta(s, f0, fo, .7, .02, .3, 45, .2) + .16 * aire(s, fo)) * (1 - .35 * (.5 + .5 * vib)) * joroba(s, .06, .5)


def bufido(i):
    s = v(.6, .9); a = t(s); fl = np.clip(np.sin(2 * np.pi * np.cumsum(curva(s, [(0, 30), (1, 17)])) / HZ), 0, 1)
    fo = [(420, 400, 1.0), (1500, 900, .5), (3200, 1500, .25)]
    return aire(s, fo) * (.25 + .75 * fl) * joroba(s, .03, .35)


def casco(i):
    s = .14; y = E.modos(s, 330 * v(.85, 1.15), [1, 1.6, 2.7, 4.1], .022) + .8 * np.sin(2 * np.pi * 95 * t(s)) * np.exp(-t(s) / .03)
    return y + ruido(s, 600, 4000) * np.exp(-t(s) / .012) * .5


def ordenar(i):
    x = np.zeros(int(1.5 * HZ))
    for k, p in enumerate(np.arange(.03, 1.35, .33)):
        d = .24; poner(x, ruido(d, 1800, 7000) * joroba(d, .05, .1), p, .7)
        poner(x, E.modos(.25, 610 * v(.95, 1.05), [1, 2.3, 3.9], .06), p + .05, .35)
    return x


# ------------------------------------------------------------------------------------------------- salvajes
def rugido(i, f=72, seg=1.7):
    s = seg * v(.85, 1.15); f *= v(.9, 1.1)
    fo = [(curva(s, [(0, 280), (.25, 560), (.7, 480), (1, 280)]), 330, 1.0), (1150, 500, .5), (2500, 1100, .22)]
    y = garganta(s, curva(s, [(0, f * .8), (.25, f * 1.5), (.7, f * 1.25), (1, f * .8)]), fo, .25, .06, .7, 34, .7) + .75 * aire(s, fo)
    return np.tanh(y * curva(s, [(0, 0), (.12, .8), (.3, 1), (.75, .7), (1, 0)]) * .9)


def maullido(i):
    s = v(.6, 1.0); g = v(.9, 1.15)
    fo = [(curva(s, [(0, 420), (.35, 1050), (.7, 900), (1, 450)]), 380, 1.0), (curva(s, [(0, 2300), (.4, 1900), (1, 1200)]), 500, .55), (3600, 900, .2)]
    return (garganta(s, curva(s, [(0, 470 * g), (.35, 720 * g), (1, 430 * g)]), fo, .8, .012) + .06 * aire(s, fo)) * joroba(s, .1, .25)


def siseo(i):
    s = v(.5, .8); return aire(s, [(2600, 1800, 1.0), (5200, 2500, .8), (900, 500, .3)]) * joroba(s, .03, .35)


def rata(i):
    x = np.zeros(int(.45 * HZ)); p = .01
    for _ in range(2 + i % 2):
        d = v(.05, .09); f = 3300 * v(.85, 1.2); poner(x, garganta(d, curva(d, [(0, f * .85), (.4, f * 1.2), (1, f)]), [(3800, 2500, 1.0)], 1.2, .02) * joroba(d, .01, .03), p, v(.6, 1)); p += d + v(.03, .07)
    return x


def zorro(i):
    s = v(.3, .5); g = v(.9, 1.1); fo = [(1250, 600, 1.0), (2700, 900, .7)]
    return (garganta(s, curva(s, [(0, 560 * g), (.3, 900 * g), (1, 500 * g)]), fo, .5, .05, .65, 80, .5) + .6 * aire(s, fo)) * joroba(s, .02, .2)


def bramido(i):
    s = v(.9, 1.4); f = 150 * v(.9, 1.12); fo = [(curva(s, [(0, 380), (.4, 650), (1, 420)]), 320, 1.0), (1300, 500, .5)]
    return (garganta(s, curva(s, [(0, f * .8), (.3, f * 1.2), (1, f * .75)]), fo, .5, .04, .55, 30, .4) + .3 * aire(s, fo)) * joroba(s, .1, .35)


def graznido(i):
    s = v(.3, .42); f = 470 * v(.9, 1.12); fo = [(1250, 500, 1.0), (2050, 600, .8), (3400, 1200, .3)]
    return (garganta(s, curva(s, [(0, f * .9), (.25, f * 1.12), (1, f * .82)]), fo, .25, .04, .75, 92, .45) + .5 * aire(s, fo)) * joroba(s, .025, .14)


# ------------------------------------------------------------------------------------------------- loro
def loro(i):
    s = v(.28, .5); f = 1250 * v(.9, 1.15); fo = [(2500, 1200, 1.0), (4200, 1500, .6)]
    return np.tanh((garganta(s, curva(s, [(0, f * .8), (.2, f * 1.3), (1, f * .75)]), fo, .4, .05, .7, 88, .5) + .4 * aire(s, fo)) * joroba(s, .02, .15) * 1.1)


VOCALES = {"a": (850, 1500), "e": (560, 2100), "i": (380, 2600), "o": (560, 980), "u": (400, 850)}


def habla(i):
    """El loro repite una consigna: no se entiende del todo, pero se reconoce que está hablando."""
    frase = ["oaie", "eoaiou", "aieoae"][i]; x = np.zeros(int((len(frase) * .19 + .3) * HZ)); p = .02
    for k, c in enumerate(frase):
        d = v(.13, .2) * (1.5 if k == len(frase) - 1 else 1); f1, f2 = VOCALES[c]; f = 430 * v(.88, 1.2) * (1.15 if k == 1 else 1)
        fo = [(curva(d, [(0, 320), (.3, f1), (1, f1 * .85)]) * 1.25, 260, 1.0), (curva(d, [(0, 1500), (.35, f2), (1, f2)]) * 1.2, 330, .85), (3900, 900, .35)]
        poner(x, (garganta(d, curva(d, [(0, f), (.4, f * 1.12), (1, f * .9)]), fo, .3, .03, .5, 95, .2) + .15 * aire(d, fo)) * joroba(d, .02, .05), p, v(.75, 1))
        if k % 2: poner(x, ruido(.03, 2500, 7500) * joroba(.03, .004, .02), p - .02, .5)
        p += d + v(.0, .03)
    return x


# ------------------------------------------------------------------------------------------------- infectados y silbido
def podrido(i, f=62, seg=1.4):
    s = seg * v(.85, 1.2); fo = [(curva(s, [(0, 300), (.5, 520), (1, 300)]), 260, 1.0), (980, 350, .6), (2600, 900, .25)]
    y = garganta(s, curva(s, [(0, f), (.3, f * v(1.2, 1.6)), (1, f * .8)]), fo, .2, .10, .9, 19, .9) + .8 * aire(s, fo) * (.3 + .7 * lento(s, .03))
    for _ in range(14):  # gorgoteo
        d = .035; poner(y, np.sin(2 * np.pi * np.cumsum(curva(d, [(0, v(180, 400)), (1, v(500, 900))])) / HZ) * joroba(d, .008, .02), v(.05, s - .1), 1.1)
    return y * joroba(s, .1, .3)


def ataque_podrido(i):
    s = v(.45, .65); fo = [(700, 500, 1.0), (1600, 600, .7), (3000, 1200, .35)]
    return np.tanh((garganta(s, curva(s, [(0, 170), (.2, 340), (1, 130)]), fo, .2, .08, .8, 41, .8) + .8 * aire(s, fo)) * joroba(s, .02, .25))


def silbido(i):
    """Se silba con los dedos: sube, corta y vuelve a subir."""
    x = np.zeros(int(1.15 * HZ)); g = v(.95, 1.06)
    for p, d, a, b, c in ((.02, .32, 1350, 2350, 2250), (.42, .62, 1700, 2750, 1500)):
        f0 = curva(d, [(0, a * g), (.4, b * g), (.7, b * g), (1, c * g)]) * (1 + .006 * np.sin(2 * np.pi * 6 * t(d)))
        y = np.sin(2 * np.pi * np.cumsum(f0) / HZ) + .08 * np.sin(4 * np.pi * np.cumsum(f0) / HZ) + .10 * ruido(d, 1500, 6000)
        poner(x, y * joroba(d, .04, .09), p)
    return lejos(x, 7000, 1.2, .25)


if __name__ == "__main__":
    sale("perro_ladrido", ladrido, 4); sale("perro_grunido", grunido); sale("perro_lloro", lloro); sale("perro_jadeo", jadeo, pico=.5)
    sale("perro_quejido", quejido); sale("perro_aullido", aullido); sale("perro_comer", comer, pico=.6); sale("perro_olfateo", olfateo, pico=.45); sale("perro_caricia", caricia, pico=.35)
    sale("mordida", mordida)
    sale("lobo_aullido", lambda i: aullido(i, .78, 4.2, True)); sale("lobo_grunido", lambda i: grunido(i, 62, 1.5))
    sale("vaca_voz", mugido); sale("oveja_voz", balido); sale("cabra_voz", lambda i: balido(i, 370, 13, .6, .85, 2050))
    sale("cerdo_voz", oink); sale("cerdo_chillido", chillido); sale("jabali_voz", lambda i: oink(i, .72)); sale("jabali_chillido", lambda i: chillido(i, .72))
    sale("gallina_voz", cacareo); sale("gallina_susto", alboroto)
    sale("caballo_voz", relincho); sale("caballo_bufido", bufido); sale("casco", casco, 4); sale("ordenar", ordenar)
    sale("oso_rugido", rugido); sale("oso_grunido", lambda i: grunido(i, 52, 1.4, ((260, 220, 1.0), (640, 360, .5), (1800, 900, .15))))
    sale("gato_voz", maullido); sale("gato_bufido", siseo); sale("rata_voz", rata); sale("zorro_voz", zorro); sale("ciervo_voz", bramido)
    sale("cuervo_voz", graznido); sale("loro_voz", loro); sale("loro_habla", habla)
    sale("infectado_grunido", podrido); sale("infectado_ataque", ataque_podrido); sale("silbido", silbido)
