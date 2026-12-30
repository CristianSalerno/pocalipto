"""Hace todos los sonidos nuevos de los vehículos (VR-01): motores (8 bucles por tipo), rodar por tierra,
golpe de suspensión y el "clac" de la caja.
  python3 tools/sonido_motores/generar.py            -> assets/audio/motores/*.wav (y los golpes, en assets/audio/sfx/)
  python3 tools/sonido_motores/generar.py --medir    -> además compara con las grabaciones de antes"""
import os, subprocess, sys, tempfile, wave
from concurrent.futures import ThreadPoolExecutor
import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.dirname(os.path.dirname(AQUI))
SALE = os.path.join(RAIZ, "assets/audio/motores")
SR = 32000
GOLPES = os.path.join(RAIZ, "assets/audio/sfx")
CAPAS = 4  # ralentí, bajo, medio, alto

# vueltas: ralentí y corte. cil: [desfase del ciclo, fuerza, largo del caño (m)]. Los mismos números de vueltas están en
# datos/motores.gd (lo escribe este archivo).
def parejos(n, largo=0.6, fuerza=1.0):
    return [[i / n, fuerza, largo * (1 + 0.12 * ((i * 7) % 3 - 1))] for i in range(n)]

T = {
    "cuatro":      dict(r=850, c=5600, cil=parejos(4), quema=2.2, qt=.10, golpeteo=.0, adm=.30, esc=.6, recto=1.3, sil=[.35, .52], corte=3800, falla=.02),
    # dos tiempos: explota en cada vuelta, caños cortos que cantan, ralentí que salta (ring-ding-ding)
    "dos_tiempos": dict(r=900, c=5200, cil=parejos(4, .32), quema=2.6, qt=.06, golpeteo=.0, adm=.40, esc=.7, recto=.55, sil=[.22, .27], corte=5200, falla=.22),
    "seis":        dict(r=700, c=5200, cil=parejos(6, .7), quema=2.0, qt=.11, golpeteo=.0, adm=.25, esc=.6, recto=1.8, sil=[.5, .7], corte=3000, falla=.01),
    # v8 de cigüeñal cruzado: una bancada tiene el caño más largo y le toca despareja (I D D I D I I D): ese es el gorgoteo
    "v8":          dict(r=650, c=5400, cil=[[i / 8, 1.15 if b else .8, 1.35 if b else .5] for i, b in enumerate([0, 1, 1, 0, 1, 0, 0, 1])], quema=2.6, qt=.12, golpeteo=.0, adm=.25, esc=.75, recto=1.6, sil=[.6, .85], corte=3000, falla=.03),
    "moto":        dict(r=1300, c=8500, cil=[[0, 1, .5]], quema=3.4, qt=.09, golpeteo=.0, adm=.35, esc=.8, recto=.5, sil=[.25, .33], corte=5600, falla=.05),
    "chico":       dict(r=1500, c=3800, cil=[[0, 1, .15]], quema=2.6, qt=.09, golpeteo=.03, adm=.45, esc=.6, recto=.2, sil=[.12, .17], corte=4800, falla=.08),
    "boxer":       dict(r=800, c=4800, cil=[[0, 1, .5], [.5, .85, .56]], quema=3.0, qt=.11, golpeteo=.02, adm=.35, esc=.7, recto=.8, sil=[.35, .42], corte=4000, falla=.06),
    "tractor":     dict(r=520, c=2100, cil=[[0, 1, .5], [.5, .9, .55]], quema=3.6, qt=.07, golpeteo=.22, adm=.25, esc=.9, recto=1.1, sil=[.3, .45], corte=3200, falla=.03),
    "diesel":      dict(r=750, c=3900, cil=parejos(4, .6), quema=2.6, qt=.06, golpeteo=.20, adm=.30, esc=.6, recto=1.8, sil=[.45, .6], corte=3600, falla=.02),
    "camion":      dict(r=550, c=2600, cil=parejos(6, .8), quema=3.0, qt=.07, golpeteo=.22, adm=.30, esc=.7, recto=2.4, sil=[.7, .95], corte=2800, falla=.02),
}


def vueltas(t, i):
    return t["r"] * (t["c"] / t["r"]) ** (i / (CAPAS - 1))


def pasa_bajo(x, hz, veces=2):
    f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(np.fft.rfft(x) / (1 + (f / hz) ** 2) ** (veces / 2), len(x))


def pasa_alto(x, hz):
    f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(np.fft.rfft(x) * (f / hz) ** 2 / (1 + (f / hz) ** 2), len(x))


def salida(x, hz):
    f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(np.fft.rfft(x) * (f / 80) ** 2 / (1 + (f / 80) ** 2) * (f / hz) / np.sqrt(1 + (f / hz) ** 2), len(x))


def bucle(x, n, cruce):
    """n muestras que se repiten sin costura: el final se funde con lo que venía antes del principio."""
    a = x[cruce:cruce + n].copy()
    t = np.linspace(0, 1, cruce)
    a[-cruce:] = a[-cruce:] * (1 - t) + x[:cruce] * t
    return a


def guardar(nombre, x, rms=None, pico=None, donde=SALE):
    x = x - x.mean()
    if rms:
        x = x * rms / np.sqrt((x ** 2).mean())
    if pico:
        x = x * pico / np.abs(x).max()
    m = np.abs(x)
    x = np.where(m > .7, np.sign(x) * (.7 + .28 * np.tanh((m - .7) / .28)), x)
    with wave.open(os.path.join(donde, nombre + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    return x


def motor(bin_, nombre, i, gas):
    t = T[nombre]
    rpm = vueltas(t, i)
    alto = i / (CAPAS - 1)
    ciclo = 120.0 / rpm * SR
    ciclos = max(4, round((2.4 if i == 0 else 1.5) * SR / ciclo))
    n = round(ciclos * ciclo)
    rpm = 120.0 * SR * ciclos / n  # (que entren vueltas justas)
    cruce = round(ciclo * max(1, round(.12 * SR / ciclo)))
    datos = [SR, (n + cruce * 2) / SR + .1, rpm, len(t["cil"]),
        t["quema"] * (1.5 if gas else .45), t["qt"], 1.6 if gas else 2.2, (.9 + .9 * alto) if gas else .25,
        .012 * (1 - alto) + .003, t["falla"] * (1 - alto) * (.4 if gas else 1.0), t["golpeteo"] * (1.6 if gas else .8) * (3.2 - 2 * alto),
        t["adm"] * (1.3 if gas else .5), t["esc"], .035, .32, t["recto"], .35]
    for c in t["cil"]:
        datos += c
    datos += [len(t["sil"])] + t["sil"]
    crudo = subprocess.run([bin_], input=" ".join("%g" % d for d in datos).encode(), capture_output=True, check=True)
    x = np.frombuffer(crudo.stdout, "<f4").astype(float)
    assert np.isfinite(x).all(), nombre
    x = pasa_bajo(x, t["corte"] * (.75 + .5 * alto) * (1.0 if gas else .5), 2)
    # La boca del caño: un caño angosto irradia mal los graves (y los parlantes chicos ni los oyen)
    x = salida(x, t.get("boca", 230))
    x /= np.sqrt((x ** 2).mean()) + 1e-9
    x = np.tanh(x * (.75 if gas else .4))  # con gas, el escape "raspa"
    x = bucle(x, n, cruce)
    guardar("%s_%d%s" % (nombre, i, "g" if gas else "s"), x, rms=.2)
    return nombre, i, gas, rpm


def otros():
    az = np.random.default_rng(7)
    # Rodar por tierra: ruido grave que late y piedritas sueltas
    n = SR * 4; cr = SR // 4; m = n + cr * 2
    r = az.standard_normal(m)
    x = pasa_bajo(r, 260, 3) * 5 * (1 + .5 * pasa_bajo(az.standard_normal(m), 5, 2) * 60) + pasa_alto(pasa_bajo(r, 2600), 700) * .35
    for _ in range(420):
        p = az.integers(0, m - 900); k = np.arange(800)
        x[p:p + 800] += np.sin(k * az.uniform(900, 3600) * 2 * np.pi / SR) * np.exp(-k / az.uniform(20, 90)) * az.exponential(.35)
    guardar("rodar_tierra", bucle(x, n, cr), rms=.13, donde=GOLPES)
    # Suspensión a fondo: un golpe grave y la chapa que se queja
    for j in (1, 2, 3):
        k = np.arange(int(SR * .42)) / SR; f = (96, 84, 110)[j - 1]
        x = np.sin(2 * np.pi * (f * k + 26 * (1 - np.exp(-k * 38)) / 38)) * np.exp(-k * 15)
        x += pasa_bajo(az.standard_normal(len(k)), 500) * np.exp(-k * 32) * 5
        for h in (311, 537, 823, 1290):
            x += .09 * np.sin(2 * np.pi * h * az.uniform(.93, 1.07) * k + j) * np.exp(-k * az.uniform(18, 34))
        guardar("amortiguador_%d" % j, x * np.minimum(1, k * 900) * np.minimum(1, (k[-1] - k) * 60), pico=.8, donde=GOLPES)
    # La caja: dos clics de metal pegados
    for j in (1, 2):
        k = np.arange(int(SR * .2)) / SR; x = np.zeros(len(k))
        for t0, a in ((0, .6), (.045 + .012 * j, 1.0)):
            q = np.maximum(k - t0, 0); on = k >= t0
            x += a * on * (np.sin(2 * np.pi * 145 * q) * np.exp(-q * 55) + .4 * np.sin(2 * np.pi * (940 + 130 * j) * q) * np.exp(-q * 120)
                + .5 * pasa_bajo(az.standard_normal(len(k)), 2400) * np.exp(-q * 170))
        guardar("caja_%d" % j, x * np.minimum(1, (k[-1] - k) * 60), pico=.6, donde=GOLPES)


def leer(ruta):
    with wave.open(ruta) as w:
        x = np.frombuffer(w.readframes(w.getnframes()), "<i2").astype(float) / 32768
        return x[::w.getnchannels()], w.getframerate()


def medir(ruta):
    x, sr = leer(ruta)
    e = np.abs(np.fft.rfft(x * np.hanning(len(x)))) ** 2; f = np.fft.rfftfreq(len(x), 1 / sr)
    b = [e[(f >= a) & (f < z)].sum() / e.sum() * 100 for a, z in ((0, 80), (80, 250), (250, 800), (800, 2500), (2500, 16000))]
    # costura: el salto entre el final y el principio contra los saltos normales
    salto = abs(x[0] - x[-1]) / (np.abs(np.diff(x)).mean() * 6 + 1e-9)
    return "centro %5.0f Hz  bandas %s  pico %.2f rms %.2f costura %.2f" % ((e * f).sum() / e.sum(), " ".join("%3.0f" % q for q in b), np.abs(x).max(), x.std(), salto)


if __name__ == "__main__":
    os.makedirs(SALE, exist_ok=True)
    with tempfile.TemporaryDirectory() as d:
        b = os.path.join(d, "motor")
        subprocess.run(["cc", "-O2", "-o", b, os.path.join(AQUI, "motor.c"), "-lm"], check=True)
        with ThreadPoolExecutor(6) as p:
            hechos = list(p.map(lambda a: motor(b, *a), [(n, i, g) for n in T for i in range(CAPAS) for g in (True, False)]))
    otros()
    with open(os.path.join(RAIZ, "datos/motores.gd"), "w") as f:
        f.write("extends RefCounted\n## Vueltas por minuto a las que se grabó cada bucle de assets/audio/motores/ (ralentí, bajo, medio, alto).\n"
            "## Lo escribe tools/sonido_motores/generar.py: no tocar a mano.\n\nconst VUELTAS := {\n")
        for n in T:
            f.write('\t"%s": [%s],\n' % (n, ", ".join("%.1f" % [h[3] for h in hechos if h[0] == n and h[1] == i][0] for i in range(CAPAS))))
        f.write("}\n")
    if "--medir" in sys.argv:
        for v in ("bajo", "medio", "alto"):
            print("ANTES %-14s" % v, medir(os.path.join(RAIZ, "assets/audio/sfx/motor_%s.wav" % v)))
        for a in sorted(os.listdir(SALE)):
            if a.endswith(".wav"):
                print("%-20s" % a[:-4], medir(os.path.join(SALE, a)))
