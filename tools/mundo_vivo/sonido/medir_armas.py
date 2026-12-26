"""Mide los sonidos de las armas (no los reproduce) y dibuja sus espectrogramas.
Uso: python3 tools/mundo_vivo/sonido/medir_armas.py [carpeta donde dejar los dibujos]"""
import glob
import os
import sys

import numpy as np
import soundfile
from scipy.signal import butter, sosfiltfilt, stft

AQUI = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "assets", "audio", "mundo", "armas")
ARMAS = ["pistola", "asalto", "doscanos", "cerrojo"]


def lee(f):
    x, hz = soundfile.read(f)
    return x, hz


def db(v):
    return 20 * np.log10(v + 1e-9)


def fuerte(x, hz, ms):
    """La fuerza de los `ms` más fuertes, en dB (con un filtro parecido al del oído: quita graves muy hondos)."""
    x = sosfiltfilt(butter(1, 60, "high", fs=hz, output="sos"), x)
    c = np.concatenate([[0], np.cumsum(x * x)])
    n = min(int(hz * ms / 1000), len(x))
    return db(np.sqrt((c[n:] - c[:-n]).max() / n))


def medir(patron):
    """sube = ataque medio / el peor. g/m/a = reparto de energía: graves (<250 Hz), medios y agudos (>2 kHz).
    dif = cuánto cambia el timbre de una variante a otra (media por tercio de octava)."""
    filas, espectros = [], []
    for f in sorted(glob.glob(os.path.join(AQUI, patron + "_[0-9]*"))):
        if f.endswith(".import"):
            continue
        x, hz = lee(f)
        x = x if x.ndim == 1 else x.mean(1)
        env = np.abs(x)
        # ataque: del primer 10 % al primer 70 % del pico
        sube = (int(np.nonzero(env > env.max() * 0.7)[0][0]) - int(np.nonzero(env > env.max() * 0.1)[0][0])) / hz * 1000
        S = np.abs(np.fft.rfft(x, 1 << 17)) ** 2
        fr = np.fft.rfftfreq(1 << 17, 1 / hz)
        g, m, a = [S[(fr >= p) & (fr < q)].sum() for p, q in ((20, 250), (250, 2000), (2000, 20000))]
        tot = g + m + a
        centro = (S * fr).sum() / S.sum()
        n = int(hz * 0.01)
        e = db(np.sqrt(np.convolve(x * x, np.ones(n) / n)[::n]))
        dura = np.nonzero(e > e.max() - 40)[0][-1] * 0.01
        filas.append([env.max(), sube, fuerte(x, hz, 50), 100 * g / tot, 100 * m / tot, 100 * a / tot, centro, dura])
        espectros.append(db(np.sqrt([S[(fr >= 50 * 2 ** (b / 3)) & (fr < 50 * 2 ** ((b + 1) / 3))].sum() for b in range(26)])))
    v = np.array(filas)
    dif = np.mean([np.abs((p - p.mean()) - (q - q.mean())).mean() for i, p in enumerate(espectros) for q in espectros[:i]]) if len(espectros) > 1 else 0
    p = v.mean(0)
    print("%-26s n%d pico %.2f sube %5.2f/%5.2f ms  fuerza %6.1f  g/m/a %2.0f/%2.0f/%2.0f  centro %5.0f Hz  -40dB %.2f s  dif %.1f dB"
          % (patron, len(v), v[:, 0].max(), p[1], v[:, 1].max(), p[2], p[3], p[4], p[5], p[6], p[7], dif))


def dibujar(destino):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt

    def hoja(nombre, lista, columnas, seg, alto=None):
        filas = (len(lista) + columnas - 1) // columnas
        fig, ejes = plt.subplots(filas, columnas, figsize=(4.2 * columnas, 2.5 * filas), squeeze=False)
        for eje, base in zip(ejes.flat, lista):
            f = [g for g in glob.glob(os.path.join(AQUI, base + "_1.*")) if not g.endswith(".import")][0]
            x, hz = lee(f)
            x = x if x.ndim == 1 else x.mean(1)
            n = 512 if seg < 1 else 1024
            fr, tt, Z = stft(np.concatenate([np.zeros(n), x]), hz, nperseg=n, noverlap=n * 7 // 8)
            Z = db(np.abs(Z))
            eje.pcolormesh(tt - n / hz, fr[1:], Z[1:], vmin=Z.max() - 70, vmax=Z.max(), cmap="magma", shading="auto")
            eje.set_yscale("log")
            eje.set_ylim(60, 18000)
            eje.set_xlim(0, seg)
            eje.set_title(base, fontsize=9)
        fig.tight_layout()
        fig.savefig(os.path.join(destino, nombre), dpi=65)
        plt.close(fig)

    hoja("espectro_tiros.png", [a + "_tiro" for a in ARMAS], 4, 0.5)
    hoja("espectro_colas.png", [a + "_" + c for c in ("cola_campo", "cola_calle", "cola_interior", "lejos") for a in ARMAS], 4, 3.0)
    hoja("espectro_mecanica.png", ["pistola_corredera", "asalto_corredera", "asalto_meter", "doscanos_abre", "doscanos_cierra", "cerrojo_sacar", "cerrojo_empuja", "asalto_equipar"], 4, 0.5)
    hoja("espectro_vainas_impactos.png", ["vaina_%s_%s" % (c, s) for c in ("9x18", "545", "762r", "12") for s in ("hormigon", "madera", "tierra", "metal")]
         + ["impacto_" + m for m in ("tierra", "asfalto", "madera", "metal", "hormigon", "vidrio", "agua", "carne", "cabeza", "rebote")] + ["bala_silbido", "bala_latigazo"], 7, 0.8)


if __name__ == "__main__":
    nombres = sorted({os.path.basename(f).rsplit(".", 1)[0].rsplit("_", 1)[0] for f in glob.glob(os.path.join(AQUI, "*.*")) if not f.endswith(".import")})
    for nombre in nombres:
        medir(nombre)
    if len(sys.argv) > 1:
        dibujar(sys.argv[1])
