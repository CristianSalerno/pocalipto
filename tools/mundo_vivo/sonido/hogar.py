"""Sonidos de la casa que se usa (MS hogar): ventanas (forzar, abrir, limpiar vidrios, trepar, cortarse), agua
(tragos, llenar, desagotar, baldazo) y fuego que se apaga. Síntesis propia, con las piezas de entorno.py.
Uso: python3 tools/mundo_vivo/sonido/hogar.py   -> assets/audio/mundo/hogar/*.ogg"""
import os

import numpy as np

import entorno as E
from entorno import HZ, azar, bucle, filtro, guardar, joroba, lento, modos, poner, ruido, t

E.SALIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "assets", "audio", "mundo", "hogar")


def nada(s):
    return np.zeros(int(s * HZ))


def madera(seg, base, caida=0.05):
    return modos(seg, base, (1, 1.62, 2.41, 3.3, 4.7, 6.2), caida, 0.9)


def tintin(seg=0.16, f0=2300, f1=7500):
    return modos(seg, azar.uniform(f0, f1), (1, 1.47, 2.09), azar.uniform(0.012, 0.05), 0.5)


def tela(s):
    return ruido(s, 250, 3800) * joroba(s, s * 0.3, s * 0.5) * (0.4 + 0.6 * lento(s, 0.05))


def burbuja(f0=300, f1=1100, d0=0.03, d1=0.09, sube=3.0):
    d = azar.uniform(d0, d1)
    a = t(d)
    f = azar.uniform(f0, f1)
    return np.sin(2 * np.pi * (f * a + f * sube * a * a)) * np.exp(-a / d * 5)


def ventanas():
    for i in range(1, 4):  # la hoja que cede: roce de madera pintada y el marco que tiembla
        s = azar.uniform(0.5, 0.75)
        x = nada(s + 0.5)
        roce = ruido(s, 300, 2600) * (lento(s, 0.03) ** 2) * joroba(s, 0.06, s * 0.4)
        poner(x, roce, 0.12, 0.5)
        poner(x, modos(0.09, azar.uniform(1500, 2200), (1, 1.7, 2.6), 0.012, 0.6), 0.0, 0.5)
        poner(x, madera(0.3, azar.uniform(210, 290), 0.04), 0.12 + s * 0.9, 0.5)
        for _ in range(4):
            poner(x, tintin(0.08, 1700, 2900), azar.uniform(0.1, s), 0.07)
        guardar("ventana_abre_%d" % i, x, 0.42)
    for i in range(1, 4):  # trabada: dos tirones secos y el vidrio que vibra
        x = nada(0.75)
        for en in (0.0, azar.uniform(0.2, 0.28)):
            poner(x, madera(0.25, azar.uniform(180, 250), 0.035), en, 0.7)
            for k in range(6):
                poner(x, tintin(0.06, 1300, 2100), en + 0.012 * k, 0.16 * np.exp(-k * 0.3))
        guardar("ventana_trabada_%d" % i, x, 0.5)
    for i in range(1, 6):  # sacar los vidrios del marco, de a uno
        x = nada(0.8)
        poner(x, ruido(0.12, 2500, 9000) * joroba(0.12, 0.03, 0.06), 0, 0.22)
        poner(x, tintin(0.2, 2000, 3800), 0.1, 0.5)
        for _ in range(9):
            poner(x, tintin(), 0.28 + azar.exponential(0.09), azar.uniform(0.05, 0.22))
        guardar("vidrio_limpia_%d" % i, x, 0.42)
    for i in range(1, 4):  # trepar: tela, manos en la madera, botas que raspan, caer
        x = nada(1.45)
        poner(x, madera(0.2, azar.uniform(150, 200), 0.03), 0.06, 0.4)
        poner(x, tela(0.5), 0.12, 0.35)
        poner(x, ruido(0.16, 200, 2200) * joroba(0.16, 0.04, 0.1), 0.42, 0.5)
        poner(x, tela(0.35), 0.62, 0.3)
        a = t(0.3)
        for en, c in ((1.0, 0.9), (1.09, 0.6)):
            poner(x, np.sin(2 * np.pi * 85 * a) * np.exp(-a * 24) + ruido(0.3, 80, 1500) * np.exp(-a * 40) * 0.6, en, c)
        guardar("trepar_%d" % i, x, 0.55)
    for i in range(1, 4):  # cortarse: el desgarro y un quejido entre dientes
        x = nada(0.95)
        s = 0.16
        poner(x, ruido(s, 900, 7500) * joroba(s, 0.015, 0.1) * (0.5 + 0.5 * lento(s, 0.012)), 0, 0.8)
        poner(x, tintin(0.15), 0.02, 0.2)
        s = azar.uniform(0.4, 0.5)
        a = t(s)
        f = azar.uniform(128, 150) * (1 + 0.32 * np.exp(-((a - 0.08) / 0.07) ** 2) - 0.25 * a / s)
        pulso = (np.cumsum(f) / HZ) % 1.0
        voz = np.sign(np.sin(2 * np.pi * pulso)) * 0.3 + (pulso - 0.5) + ruido(s, 200, 3000) * 0.18
        voz = filtro(voz, 380, 720) * 1.0 + filtro(voz, 1000, 1450) * 0.6 + filtro(voz, 2300, 2900) * 0.2
        poner(x, voz / np.abs(voz).max() * joroba(s, 0.03, 0.3), 0.09, 0.75)
        poner(x, ruido(0.3, 1800, 6500) * joroba(0.3, 0.12, 0.14), 0.6, 0.12)
        guardar("corte_%d" % i, x, 0.7)


def agua():
    for i in range(1, 4):  # tres tragos
        x = nada(1.7)
        for k in range(3):
            en = 0.1 + k * azar.uniform(0.42, 0.5)
            a = t(0.13)
            f = azar.uniform(210, 260)
            poner(x, np.sin(2 * np.pi * (f * a + f * 2.2 * a * a)) * joroba(0.13, 0.02, 0.09), en, 0.8)
            poner(x, ruido(0.06, 300, 1800) * joroba(0.06, 0.01, 0.04), en - 0.03, 0.3)
            poner(x, burbuja(500, 1300), en + 0.12, 0.2)
        poner(x, ruido(0.35, 700, 4200) * joroba(0.35, 0.05, 0.28), 1.32, 0.13)
        guardar("trago_%d" % i, x, 0.5)
    for i in range(1, 3):  # lavarse: manos que baten el agua
        x = nada(1.9)
        for k in range(7):
            s = azar.uniform(0.12, 0.25)
            en = azar.uniform(0, 1.55)
            poner(x, ruido(s, 500, 6500) * joroba(s, 0.03, s * 0.7), en, azar.uniform(0.2, 0.45))
            for _ in range(5):
                poner(x, burbuja(500, 1900), en + azar.uniform(0, 0.25), 0.25)
        guardar("lavarse_%d" % i, x, 0.5)
    canales = []  # chorro que cae en agua: una bañera o un balde que se llena
    s = 6.0
    for _ in range(2):
        canales.append(E.gotas(s, 900, lambda: burbuja(220, 900, 0.04, 0.12), 2.2) * 0.9 + ruido(s, 300, 3200) * (0.3 + 0.1 * lento(s, 0.3)) + ruido(s, 90, 320) * 0.35)
    guardar("llenar", bucle(np.stack(canales, axis=1)), suave=False, rms=0.12)
    x = nada(3.6)  # el desagüe: gorgoteo que se acelera y el sorbo final
    for _ in range(90):
        en = 3.0 * azar.random() ** 0.7
        poner(x, burbuja(110, 420, 0.05, 0.16, 2.0), en, azar.uniform(0.2, 0.6))
    for k in range(7):
        poner(x, ruido(0.16, 180, 1300) * joroba(0.16, 0.05, 0.1), 2.4 + k * 0.14, 0.35)
    poner(x, ruido(3.2, 150, 900) * joroba(3.2, 0.3, 1.2), 0, 0.22)
    guardar("desague", x, 0.5)
    for i in range(1, 4):  # el baldazo
        x = nada(1.5)
        a = t(0.9)
        poner(x, ruido(0.9, 200, 6500) * joroba(0.9, 0.05, 0.75) * np.exp(-a * 3), 0.0, 0.9)
        poner(x, ruido(0.4, 60, 420) * np.exp(-t(0.4) * 10), 0.05, 0.8)
        for _ in range(45):
            poner(x, burbuja(300, 1700), 0.12 + azar.exponential(0.3), azar.uniform(0.08, 0.35))
        guardar("baldazo_%d" % i, x, 0.75)
    for i in range(1, 4):  # la manija y la lata del balde
        x = nada(0.8)
        poner(x, modos(0.7, azar.uniform(380, 460), (1, 1.83, 2.71, 3.9, 5.3), 0.09, 0.7), 0.0, 0.7)
        poner(x, modos(0.2, azar.uniform(1700, 2100), (1, 2.1, 3.3), 0.02, 0.6), 0.07, 0.35)
        guardar("balde_%d" % i, x, 0.5)


def fuego():
    for i in range(1, 4):  # agua sobre brasas: golpe de vapor, siseo que se muere y crujidos
        s = 3.0
        x = nada(s)
        a = t(s)
        poner(x, ruido(s, 1800, 13000) * np.exp(-a * 1.6) * (0.65 + 0.35 * lento(s, 0.05)), 0, 0.8)
        poner(x, ruido(s, 120, 900) * np.exp(-a * 4.5), 0, 0.7)
        for _ in range(26):
            en = azar.exponential(0.7)
            if en < 2.8:
                poner(x, ruido(0.03, 900, 8000) * np.exp(-t(0.03) * 260), en, azar.uniform(0.2, 0.7))
        guardar("vapor_%d" % i, x, 0.7)


if __name__ == "__main__":
    os.makedirs(E.SALIDA, exist_ok=True)
    for f in (ventanas, agua, fuego):
        f()
    print(len(os.listdir(E.SALIDA)), "sonidos")
