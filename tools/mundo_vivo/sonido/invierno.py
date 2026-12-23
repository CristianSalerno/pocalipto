"""Sonidos del invierno y de los vicios (MS-06 y MS-08): pasos en la nieve, dientes que castañetean, tela,
encendedor, calada, tos, tragos, eructos, hipo, vómito y botella rota. Todo síntesis propia, nada de fuera.
Uso: python3 tools/mundo_vivo/sonido/invierno.py -> assets/audio/mundo/{pasos,invierno,vicios}/*.ogg"""
import os
import sys

import numpy as np
from scipy.signal import butter, lfilter, sosfiltfilt

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import entorno as E
from entorno import HZ, filtro, joroba, lento, modos, poner, ruido, t

E.azar = np.random.default_rng(1957)
azar = E.azar


def sale(carpeta):
    E.SALIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "assets", "audio", "mundo", carpeta)
    os.makedirs(E.SALIDA, exist_ok=True)


def resonar(x, f, ancho):
    r = np.exp(-np.pi * ancho / HZ)
    a = [1, -2 * r * np.cos(2 * np.pi * f / HZ), r * r]
    return lfilter([1 - r], a, x)


def garganta(fuente, formantes):
    """Pasa una fuente (cuerdas vocales o aire) por la boca: tres o cuatro resonancias."""
    y = np.zeros(len(fuente))
    for f, ancho, k in formantes:
        z = resonar(fuente, f, ancho)
        y += k * z / (np.sqrt(np.mean(z * z)) + 1e-9)
    return y


def cuerdas(tono, rasposo=0.2):
    """Pulsos de voz con el tono que cambia (lista por muestra) y algo de temblor."""
    n = len(tono)
    tono = tono * (1 + rasposo * 0.12 * (lento(n / HZ, 0.012)[:n] - 0.5))
    fase = np.cumsum(tono) / HZ
    p = fase % 1.0
    x = np.where(p < 0.6, np.sin(np.pi * p / 0.6) ** 2, 0) - 0.35
    x += rasposo * azar.standard_normal(n) * (p < 0.6) * 0.5
    return np.diff(x, prepend=x[0])


def granos(seg, cuantos, desde, hasta, bajo, alto, dura=0.004, forma=1.0):
    y = np.zeros(int(HZ * seg))
    for _ in range(cuantos):
        d = dura * azar.uniform(0.5, 1.8)
        n = int(d * HZ * 5)
        g = azar.standard_normal(n) * np.exp(-np.arange(n) / HZ / d)
        en = desde + (hasta - desde) * azar.random() ** forma
        poner(y, g, en, azar.uniform(0.2, 1.0) ** 2)
    return filtro(y, bajo, alto)


def pasos_nieve():
    sale("pasos")
    for i in range(6):
        seg = 0.42
        # la nieve se aprieta: miles de cristales que se rompen, primero el talón y después la punta
        x = granos(seg, 420, 0.0, 0.15, 900, 7500, 0.0022, 0.8) * 1.0
        x += granos(seg, 260, 0.13, 0.30, 1400, 9000, 0.0018, 1.2) * 0.7
        # el quejido seco de la nieve fría
        a = t(seg)
        f = azar.uniform(620, 860) * (1 + 0.35 * a / seg)
        q = np.sin(2 * np.pi * np.cumsum(f * (1 + 0.05 * (lento(seg, 0.004)[:len(a)] - .5))) / HZ) * lento(seg, 0.005)[:len(a)] ** 2
        q = filtro(np.sign(q) * np.abs(q) ** .6, 500, 3500) * joroba(seg, 0.06, 0.22)
        golpe = filtro(azar.standard_normal(len(a)), 60, 240) * np.exp(-a / 0.03)
        y = x / np.abs(x).max() + 0.22 * q / np.abs(q).max() + 0.4 * golpe / np.abs(golpe).max()
        E.guardar("nieve_%d" % (i + 1), y, 0.7)


def frio():
    sale("invierno")
    for i in range(3):
        seg = 1.5
        y = np.zeros(int(HZ * seg))
        en = 0.02
        while en < seg - 0.15:
            d = modos(0.05, azar.uniform(1900, 2500), [1, 1.7, 2.6, 3.9], 0.006)
            poner(y, d, en, azar.uniform(0.5, 1.0))
            en += azar.uniform(0.055, 0.085) if azar.random() < 0.93 else 0.2
        aire = ruido(seg, 900, 4200) * 0.03 * lento(seg, 0.2)[:len(y)]
        E.guardar("dientes_%d" % (i + 1), y + aire, 0.5)
    for i in range(3):  # aliento helado
        seg = 1.1
        x = garganta(ruido(seg, 200, 9000), [(650, 200, 1), (1500, 300, .8), (3100, 500, .6)]) * joroba(seg, 0.18, 0.8)
        E.guardar("aliento_%d" % (i + 1), x, 0.35)
    for i in range(4):  # ponerse o sacarse ropa gruesa
        seg = 0.75
        x = ruido(seg, 250, 3800) * (joroba(seg, 0.12, 0.5) * lento(seg, 0.05)[:int(HZ * seg)] ** 1.5)
        x += granos(seg, 60, 0.05, 0.6, 1500, 8000, 0.002) * 0.6
        E.guardar("ropa_%d" % (i + 1), x, 0.5)
    for i in range(3):  # el auto patina en el hielo
        seg = 1.0
        x = ruido(seg, 700, 5200) * lento(seg, 0.02)[:int(HZ * seg)] * joroba(seg, 0.1, 0.5)
        x += granos(seg, 500, 0, 0.9, 1200, 8000, 0.002) * 1.2
        E.guardar("patina_%d" % (i + 1), x, 0.6)
    # ventisca: aullido largo de viento, en bucle
    seg = 14.0
    n = int(HZ * seg)
    y = np.zeros(n)
    for f0, k in [(260, 1.0), (410, 0.8), (690, 0.5), (1150, 0.25)]:
        v = lento(seg, 1.3)[:n]
        banda = azar.standard_normal(n)
        paso = 2048
        z = np.zeros(n)
        vent = np.hanning(paso * 2)
        for j in range(0, n - paso * 2, paso):
            f = f0 * (0.75 + 0.7 * v[j])
            trozo = resonar(banda[j:j + paso * 2], f, 26 + f * 0.03)
            z[j:j + paso * 2] += trozo * vent
        z /= np.sqrt(np.mean(z * z))
        y += k * z * (0.15 + v ** 2)
    y += 0.7 * ruido(seg, 80, 700) * (0.3 + lento(seg, 0.9)[:n]) + 0.16 * ruido(seg, 3000, 9000) * lento(seg, 0.6)[:n]
    E.guardar("ventisca_bucle", E.bucle(y, 2.0), 0.6, False)


def vicios():
    sale("vicios")
    for i in range(3):  # encendedor: tapa, rueda, chispa y la llama que sopla
        seg = 1.0
        y = np.zeros(int(HZ * seg))
        poner(y, modos(0.12, 3300, [1, 1.52, 2.3, 3.4], 0.03), 0.0, 0.5)
        raspa = granos(0.09, 90, 0, 0.07, 2500, 11000, 0.0012)
        poner(y, raspa / np.abs(raspa).max(), 0.2, 1.0)
        poner(y, modos(0.05, 2400, [1, 1.9, 2.8], 0.008), 0.27, 0.4)
        llama = ruido(0.7, 120, 1500) * joroba(0.7, 0.03, 0.55) * (0.5 + lento(0.7, 0.03)[:int(HZ * .7)])
        poner(y, llama, 0.28, 0.12)
        E.guardar("encendedor_%d" % (i + 1), y, 0.55)
    for i in range(2):  # chispa que no prende
        seg = 0.4
        y = np.zeros(int(HZ * seg))
        raspa = granos(0.09, 90, 0, 0.07, 2500, 11000, 0.0012)
        poner(y, raspa / np.abs(raspa).max(), 0.02)
        poner(y, modos(0.05, 2400, [1, 1.9, 2.8], 0.008), 0.1, 0.4)
        E.guardar("chispa_%d" % (i + 1), y, 0.5)
    for i in range(3):  # calada: aire que entra y el papel que cruje
        seg = 1.3
        x = ruido(seg, 1300, 6500) * joroba(seg, 0.35, 0.3) * 0.5
        x += granos(seg, 220, 0.15, 1.1, 2500, 12000, 0.0009) * 2.2
        E.guardar("calada_%d" % (i + 1), x, 0.38)
    for i in range(3):  # soltar el humo
        seg = 1.7
        x = garganta(ruido(seg, 200, 9000), [(500, 250, 1), (1400, 400, .9), (2900, 700, .7)]) * joroba(seg, 0.12, 1.4)
        E.guardar("soltar_%d" % (i + 1), x, 0.35)
    for i in range(4):  # tos
        golpes = azar.integers(2, 5)
        seg = 0.33 * golpes + 0.3
        y = np.zeros(int(HZ * seg))
        en = 0.02
        for g in range(golpes):
            d = azar.uniform(0.17, 0.28)
            m = int(d * HZ)
            tono = np.linspace(azar.uniform(170, 230), 95, m)
            f = cuerdas(tono, 1.2) * 1.0 + 0.35 * azar.standard_normal(m)
            c = garganta(f, [(720, 120, 1), (1250, 180, .8), (2700, 350, .4)]) * np.exp(-np.arange(m) / HZ / (d * .33))
            c[:60] *= np.linspace(0, 1, 60)
            poner(y, c, en, azar.uniform(0.6, 1.0))
            en += d + azar.uniform(0.03, 0.12)
        E.guardar("tos_%d" % (i + 1), y, 0.7)
    for i in range(3):  # tragos: glú, glú
        seg = 1.25
        y = np.zeros(int(HZ * seg))
        en = 0.05
        for g in range(3):
            d = 0.13
            a = t(d)
            f = np.linspace(azar.uniform(210, 260), azar.uniform(420, 560), len(a))
            glu = np.sin(2 * np.pi * np.cumsum(f) / HZ) * np.exp(-a / 0.035) * np.clip(a / 0.006, 0, 1)
            poner(y, glu, en, 1.0)
            poner(y, ruido(0.05, 500, 2500) * joroba(0.05, .01, .03), en + 0.09, 0.12)
            en += azar.uniform(0.3, 0.38)
        E.guardar("trago_%d" % (i + 1), y, 0.6)
    seg = 0.5  # sacar el corcho
    y = np.zeros(int(HZ * seg))
    poner(y, ruido(0.18, 700, 3000) * joroba(0.18, .1, .03) * lento(.18, .01)[:int(HZ * .18)], 0.0, 0.15)
    a = t(0.2)
    poner(y, np.sin(2 * np.pi * np.cumsum(np.linspace(380, 640, len(a))) / HZ) * np.exp(-a / 0.028), 0.2, 1.0)
    E.guardar("corcho", y, 0.6)
    for i in range(3):  # "¡ahh!" después del trago
        seg = 0.9
        n = int(seg * HZ)
        f = cuerdas(np.linspace(150, 105, n), .7) * .5 + 0.35 * azar.standard_normal(n)
        E.guardar("ahh_%d" % (i + 1), garganta(f, [(760, 110, 1), (1180, 140, .8), (2600, 260, .4)]) * joroba(seg, 0.06, 0.7), 0.5)
    for i in range(3):  # eructo
        seg = azar.uniform(0.55, 1.1)
        n = int(seg * HZ)
        tono = 62 + 38 * lento(seg, 0.09)[:n]
        x = garganta(cuerdas(tono, 1.6), [(330, 80, 1), (690, 110, .9), (1500, 260, .35)]) * joroba(seg, 0.04, 0.25)
        x *= 0.6 + 0.4 * lento(seg, 0.03)[:n]
        E.guardar("eructo_%d" % (i + 1), x, 0.7)
    for i in range(4):  # hipo
        seg = 0.3
        n = int(0.16 * HZ)
        y = np.zeros(int(HZ * seg))
        x = garganta(cuerdas(np.linspace(190, azar.uniform(330, 420), n), .4), [(480, 90, 1), (1700, 160, .6), (2600, 260, .25)])
        x *= np.clip(np.arange(n) / 500, 0, 1) * np.exp(-np.arange(n) / HZ / 0.05)
        poner(y, x, 0.02)
        poner(y, filtro(azar.standard_normal(1500), 300, 1500) * np.exp(-np.arange(1500) / 200), 0.13, 1.5)
        E.guardar("hipo_%d" % (i + 1), y, 0.6)
    for i in range(2):  # vómito (sin detalle: arcada y chorro)
        seg = 1.9
        n = int(0.6 * HZ)
        y = np.zeros(int(HZ * seg))
        x = garganta(cuerdas(90 + 60 * joroba(0.6, .2, .3)[:n], 1.5), [(420, 90, 1), (880, 140, .8), (2100, 300, .3)]) * joroba(0.6, 0.1, 0.25)
        poner(y, x, 0.0, 0.8)
        ch = granos(1.1, 260, 0.0, 0.9, 200, 2600, 0.008) 
        poner(y, ch / np.abs(ch).max(), 0.5, 1.2)
        poner(y, ruido(0.9, 300, 1800) * joroba(0.9, 0.08, 0.6), 0.5, 0.12)
        E.guardar("vomito_%d" % (i + 1), y, 0.7)
    for i in range(3):  # botella que se rompe
        seg = 1.3
        y = np.zeros(int(HZ * seg))
        poner(y, filtro(azar.standard_normal(3000), 900, 12000) * np.exp(-np.arange(3000) / 500), 0.0, 1.4)
        for _ in range(26):
            en = 0.01 + azar.random() ** 2.2 * 0.8
            poner(y, modos(0.25, azar.uniform(2200, 5200), [1, 1.47, 2.09, 2.9], azar.uniform(0.015, 0.05)), en, azar.uniform(0.1, 0.55) * (1 - en))
        E.guardar("botella_%d" % (i + 1), y, 0.8)
    for i in range(3):  # rodillas que crujen y tela al agacharse
        seg = 0.7
        x = ruido(seg, 300, 3000) * joroba(seg, 0.2, 0.35) * lento(seg, 0.05)[:int(HZ * seg)] * 0.35
        for _ in range(3):
            poner(x, modos(0.03, azar.uniform(700, 1300), [1, 2.2, 3.7], 0.004), azar.uniform(0.15, 0.5), 0.9)
        E.guardar("rodillas_%d" % (i + 1), x, 0.4)
    seg = 0.5  # pisar la colilla
    E.guardar("colilla", granos(seg, 160, 0.02, 0.4, 700, 6000, 0.003), 0.35)


if __name__ == "__main__":
    pasos_nieve()
    frio()
    vicios()
