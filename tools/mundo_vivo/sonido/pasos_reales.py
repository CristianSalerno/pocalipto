"""Pasos de GRABACIONES REALES (CC0): corta pisadas, las suaviza y las deja todas igual de fuertes al oído.
Uso: python3 -I pasos_reales.py CARPETA_CON_LAS_GRABACIONES CARPETA_DE_SALIDA
Cada grabación está en CARPETA/<número de freesound>/a.ogg (los números y autores, en
assets/audio/mundo/CREDITOS_SONIDO_VIVO.md). De cada una elige las pisadas más "normales": ni las más
fuertes ni las raras, con el mínimo de fondo y sin notas musicales (lo que sonaba a "boing")."""
import os, subprocess, sys
import numpy as np
import site
sys.path.append(site.getusersitepackages())  # (con -I no se mira solo)
import soundfile as sf
from scipy.signal import butter, sosfiltfilt, sosfilt, welch

SR = 44100
NIVEL = -24.0  # sonoridad (con la curva del oído) del trozo más fuerte de 100 ms
# suelo: ([grabaciones], agudos hasta, graves desde, entrada en ms, largo máximo en ms)
SUELOS = {
    "nieve_honda": (["558555", "480621"], 3200, 70, 22, 460),
    "nieve_pisada": (["613849", "378056", "447126"], 3400, 80, 14, 380),
    "pasto": (["556042"], 3800, 80, 14, 380),
    "tierra": (["853198"], 3800, 80, 10, 330),
    "barro": (["548384", "349082"], 3200, 80, 12, 380),
    "grava": (["556002"], 4800, 80, 10, 360),
    "arena": (["564893"], 3600, 80, 18, 400),
    "asfalto": (["459964"], 4200, 80, 6, 300),
    "vereda": (["693242"], 2300, 80, 6, 300),
    "cemento": (["155858"], 3600, 80, 6, 320),
    "agua": (["531566", "553238", "787465", "861369"], 4200, 100, 14, 460),
    "madera": (["543685", "485421"], 3800, 70, 6, 320),
    "madera_hueca": (["735343"], 3600, 70, 6, 340),
    "baldosa": (["555868"], 4200, 80, 6, 300),
    "linoleo": (["546826", "881000"], 3400, 80, 7, 300),
    "alfombra": (["234855"], 2200, 70, 14, 320),
    "metal": (["696374"], 3400, 90, 7, 340),
    "chapa": (["466618"], 3200, 90, 7, 340),
    "teja": (["558812"], 3800, 80, 7, 320),
}
CUANTAS = 10


def leer(f):
    r = subprocess.run(["ffmpeg", "-v", "error", "-i", f, "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True).stdout
    return np.frombuffer(r, np.float32).astype(float)


def rms(x, ms):
    w = max(1, int(ms * SR / 1000))
    return np.sqrt(np.maximum(np.convolve(x ** 2, np.ones(w) / w, "same"), 1e-16))


def oido(x):  # curva K aproximada (la de los LUFS): menos graves, algo más de agudos
    y = sosfilt(butter(2, 60, "high", fs=SR, output="sos"), x)
    return y + 0.58 * sosfilt(butter(1, 1500, "high", fs=SR, output="sos"), y)


def fuerza(x):
    return 20 * np.log10(rms(oido(np.pad(x, 4410)), 100).max())


def tonal(x):  # cuánto asoma la nota más marcada sobre lo que la rodea
    f, P = welch(x, SR, nperseg=min(4096, len(x)), nfft=8192)
    peor = 0.0
    for i in np.where((f > 150) & (f < 4000))[0][::2]:
        if P[i] > P.max() * 0.1:
            peor = max(peor, 10 * np.log10(P[i] / np.median(P[(f > f[i] * 0.7) & (f < f[i] * 1.4)])))
    return peor


def forma(x):
    f, P = welch(x, SR, nperseg=1024)
    b = [P[(f >= a) & (f < a * 1.6)].sum() + 1e-15 for a in 100 * 1.6 ** np.arange(8)]
    v = 10 * np.log10(b)
    return v - v.mean()


def cortar(x, agudo, grave, entrada, largo):
    x = sosfiltfilt(butter(2, grave, "high", fs=SR, output="sos"), x)
    x = sosfiltfilt(butter(1, agudo, "low", fs=SR, output="sos"), x)  # quita la aspereza sin tapar
    e = rms(x, 20)
    m = e[:: SR // 1000]
    E = 20 * np.log10(m)
    piso, alto = np.percentile(E, 15), np.percentile(E, 97)
    centros = []
    for i in np.argsort(-E):
        if E[i] < piso + (alto - piso) * 0.5:
            break
        if all(abs(i - c) > 300 for c in centros):
            centros.append(i)
    paso = SR // 1000
    fuera = []
    centros.sort()
    for k, c in enumerate(centros):
        umbral = max(E[c] - 28, piso + 3)
        fin = min(c + largo, len(E) - 1, centros[k + 1] - 90 if k + 1 < len(centros) else 10 ** 9)  # sin pisar la siguiente
        a = c
        while a > c - 120 and a > 0 and E[a] > umbral:
            a -= 1
        b = c
        while b < fin and (E[b] > umbral or b < c + 140):
            b += 1
        a = max(0, a - 6)
        t = x[a * paso: b * paso].copy()
        if len(t) < 0.09 * SR or c < 60 or c > len(E) - 60:
            continue
        n = int(entrada * paso)
        t[:n] *= 0.5 - 0.5 * np.cos(np.pi * np.arange(n) / n)
        s = min(int(0.12 * SR), len(t) // 2)
        t[-s:] *= (0.5 + 0.5 * np.cos(np.pi * np.arange(s) / s)) ** 1.5
        fuera.append((t, E[c] - piso, E[c]))
    return fuera


def main(entrada, salida):
    os.makedirs(salida, exist_ok=True)
    for suelo, (fuentes, ag, gr, ent, largo) in SUELOS.items():
        todas = []
        for f in fuentes:
            ruta = f"{entrada}/{f}/a.ogg"
            if not os.path.exists(ruta):
                print("falta", f); continue
            l = cortar(leer(ruta), ag, gr, ent, largo)
            medio = np.median([q[2] for q in l])
            F = np.median([forma(q[0]) for q in l], axis=0)
            for t, snr, n in l:
                pena = np.abs(forma(t) - F).mean() + max(0, tonal(t) - 7) * 1.5 + abs(n - medio) * 0.3 - min(snr, 35) * 0.15
                todas.append((pena, f, t))
        # reparte entre las grabaciones, lo mejor de cada una
        cupo = {f: 0 for f in fuentes}
        limite = int(np.ceil(CUANTAS / len(fuentes)))
        elegidas = []
        for vuelta in (limite, 99):
            for q in sorted(todas, key=lambda q: q[0]):
                if len(elegidas) < CUANTAS and cupo[q[1]] < vuelta and not any(q is e for e in elegidas):
                    elegidas.append(q); cupo[q[1]] += 1
        datos = []
        for i, (_, f, t) in enumerate(elegidas):
            for _ in range(3):  # aplasta los golpes sueltos y vuelve a igualar
                t = t * 10 ** ((NIVEL - fuerza(t)) / 20)
                tope = 10 ** (-9 / 20)
                t = np.where(np.abs(t) > tope * 0.6, np.sign(t) * (tope * 0.6 + tope * 0.4 * np.tanh((np.abs(t) - tope * 0.6) / (tope * 0.4))), t)
            sf.write(f"{salida}/{suelo}_{i + 1}.ogg", t, SR, format="OGG", subtype="VORBIS")
            fr, P = welch(t, SR, nperseg=min(4096, len(t)))
            datos.append((len(t) / SR, fuerza(t), 20 * np.log10(np.abs(t).max()), (fr * P).sum() / P.sum(), 100 * P[fr > 4000].sum() / P.sum(), tonal(t)))
        d = np.median(datos, axis=0)
        print(f"{suelo:13} {len(elegidas):2} {dict(cupo)} dur {d[0]:.2f} sonoridad {d[1]:.1f} pico {d[2]:.1f} centro {d[3]:.0f} >4k {d[4]:.1f}% tonal {d[5]:.1f} (peor {max(q[5] for q in datos):.1f})")


main(sys.argv[1], sys.argv[2])
