"""Sonidos del equipo (mochilas, cinturones, chalecos y cascos): tela, hebilla, chapa, casco, papel, golpes y rotura.
Todo síntesis propia, nada de fuera. Uso: python3 tools/mundo_vivo/sonido/equipo.py -> assets/audio/mundo/equipo/*.ogg"""
import numpy as np

import invierno as I
import entorno as E
from entorno import HZ, filtro, joroba, lento, modos, poner, ruido, t

E.azar = I.azar = np.random.default_rng(1961)
azar = E.azar


def golpecito(seg, bajo, alto, caida):
    return ruido(seg, bajo, alto) * np.exp(-t(seg) / caida)


def roce(seg, bajo, alto):
    return ruido(seg, bajo, alto) * (0.2 + 0.8 * lento(seg, 0.05)) * joroba(seg, seg * 0.35, seg * 0.6)


def clic_metal(tono, seg=0.12, brillo=1.0):
    return modos(seg, tono, [1.0, 1.52, 2.31, 3.4], 0.03, brillo) + golpecito(seg, 2500, 9000, 0.004) * 0.3


def main():
    I.sale("equipo")
    for i in range(3):
        a = 1.0 + (i - 1) * 0.08
        x = np.zeros(int(HZ * 0.75))
        poner(x, roce(0.32, 300, 3200 * a), 0.0, 0.5)
        poner(x, roce(0.28, 250, 2400 * a), 0.3, 0.6)
        poner(x, golpecito(0.18, 60, 260, 0.04), 0.33, 0.7)  # cae sobre la espalda
        E.guardar(f"tela_{i + 1}", x, 0.6)

        x = np.zeros(int(HZ * 0.6))
        poner(x, roce(0.25, 500, 3500), 0.0, 0.25)
        poner(x, clic_metal(1900 * a), 0.24, 0.5)
        poner(x, clic_metal(1350 * a), 0.33, 0.8)
        poner(x, golpecito(0.1, 150, 700, 0.02), 0.33, 0.4)
        E.guardar(f"hebilla_{i + 1}", x, 0.6)

        x = np.zeros(int(HZ * 1.0))
        chapa = modos(0.8, 185 * a, [1.0, 1.71, 2.38, 3.17, 4.6, 6.1], 0.16, 1.0)
        poner(x, chapa, 0.05, 0.7)
        poner(x, modos(0.5, 230 * a, [1.0, 1.9, 2.7, 4.2], 0.08, 0.8), 0.22, 0.4)
        poner(x, golpecito(0.2, 800, 5000, 0.02), 0.05, 0.3)
        E.guardar(f"chapa_{i + 1}", x, 0.6)

        x = np.zeros(int(HZ * 0.6))
        poner(x, golpecito(0.2, 180, 900, 0.03), 0.05, 0.7)  # encaja en la cabeza, hueco
        poner(x, modos(0.3, 420 * a, [1.0, 1.6, 2.5], 0.05, 0.5), 0.05, 0.4)
        poner(x, clic_metal(1700 * a, 0.08), 0.3, 0.25)
        E.guardar(f"casco_{i + 1}", x, 0.6)

        x = np.zeros(int(HZ * 0.8))
        poner(x, I.granos(0.7, 90, 0.0, 0.65, 1800, 9000, 0.005), 0.0, 0.6)
        poner(x, roce(0.6, 1500, 8000), 0.0, 0.3)
        E.guardar(f"papel_{i + 1}", x, 0.55)

        # recibir golpes
        x = np.zeros(int(HZ * 0.9))
        poner(x, modos(0.85, 610 * a, [1.0, 1.48, 2.09, 2.93, 4.1, 5.4], 0.14, 1.0), 0.0, 0.8)
        poner(x, golpecito(0.12, 90, 500, 0.03), 0.0, 1.0)
        poner(x, golpecito(0.05, 2000, 9000, 0.006), 0.0, 0.5)
        E.guardar(f"golpe_casco_{i + 1}", x, 0.85, False)

        x = np.zeros(int(HZ * 1.0))
        poner(x, modos(0.95, 160 * a, [1.0, 1.63, 2.41, 3.3, 4.9, 6.6], 0.2, 1.1), 0.0, 0.8)
        poner(x, golpecito(0.15, 60, 400, 0.04), 0.0, 1.0)
        E.guardar(f"golpe_chapa_{i + 1}", x, 0.85, False)

        x = np.zeros(int(HZ * 0.4))
        poner(x, golpecito(0.3, 50, 300 * a, 0.05), 0.0, 1.0)
        poner(x, golpecito(0.15, 400, 2500, 0.02), 0.0, 0.35)
        E.guardar(f"golpe_tela_{i + 1}", x, 0.8, False)

    for i in range(2):  # se rompe: crujido, trozos y una pieza que rueda
        x = np.zeros(int(HZ * 1.3))
        poner(x, golpecito(0.25, 80, 900, 0.05), 0.0, 1.0)
        poner(x, I.granos(0.45, 40, 0.0, 0.4, 700, 6000, 0.012), 0.0, 0.8)
        for k in range(5):
            poner(x, clic_metal(900 + azar.random() * 1400, 0.15), 0.25 + 0.16 * k + azar.random() * 0.05, 0.45 * 0.75 ** k)
        E.guardar(f"rotura_{i + 1}", x, 0.85, False)


if __name__ == "__main__":
    main()
