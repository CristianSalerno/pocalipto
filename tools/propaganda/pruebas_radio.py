"""PRUEBAS DE CONCEPTO de la radio (GUIONES_RADIO.md): publicidades actuadas y una canción con voz de vocoder.
Las voces son de Kokoro (Apache 2.0); la música sale de código y los ruidos, del juego. No toca nada del juego.
  1) <python con kokoro_onnx> pruebas_radio.py voces <carpeta del modelo> <carpeta de trabajo>
  2) python3 pruebas_radio.py mezcla <carpeta de trabajo>      -> p1, p2, p3 y c1 en .mp3
"""
import os, subprocess, sys
import numpy as np

SR = 44100
AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.join(AQUI, "..", "..")
# personaje: (voz, velocidad)
VOZ = {"locutor": ("am_puck", 1.05), "chica": ("am_puck", 1.75), "vendedor": ("am_eric", 1.05), "cliente": ("bm_george", .92),
       "policia": ("am_onyx", .88), "conductor": ("am_fenrir", .95), "esposa": ("bf_emma", .95), "marido": ("am_michael", .78),
       "canta": ("af_bella", 1.0), "coro": ("am_fenrir", 1.0)}
# cada paso: ("ruido", archivo, segundos, volumen) · ("pausa", s) · ("jingle",) · (personaje, texto)
AVISOS = {
    "p1_lazya": [("ruido", "puerta_abre", 1.0, .6), ("cliente", "Good morning. I would like a car."),
        ("vendedor", "Congratulations! This is the new Lazya Offski."), ("cliente", "Where is the engine?"), ("pausa", .35),
        ("vendedor", "Very quiet, isn't it?"), ("cliente", "It has no brakes."), ("vendedor", "Comrade. It has no engine."), ("pausa", .8),
        ("cliente", "That is... actually very safe."), ("jingle",), ("locutor", "Lazya Offski! Zero to sixty. Eventually."),
        ("chica", "Sixty not included. Waiting time eleven years. Car may belong to somebody else on arrival.")],
    "p2_bribemobil": [("ruido", "sirena", 1.8, .4), ("ruido", "bici_frenazo", 1.0, .6), ("policia", "Do you know how fast you were going?"),
        ("pausa", .3), ("conductor", "I am parked."), ("pausa", .5), ("policia", "So you admit, you stopped in the road."), ("pausa", .7),
        ("conductor", "How much?"), ("policia", "How much do you have?"), ("ruido", "mueble_moneda", .6, .9), ("ruido", "mueble_moneda", .6, .9),
        ("policia", "Drive safely, comrade."), ("jingle",), ("locutor", "Bribemobil Officerov. Now with a bigger glove box."),
        ("chica", "Payment in coins or cigarettes. Receipts are a crime.")],
    "p3_hungover": [("ruido", "arranque_falla", 1.1, .8), ("pausa", .4), ("esposa", "Is that the car?"), ("pausa", .3), ("marido", "No. That was me."),
        ("ruido", "arranque_falla", 1.1, .9), ("ruido", "arranque_falla", 1.1, 1.), ("esposa", "And that?"), ("pausa", .8), ("marido", "Also me."),
        ("ruido", "arranque", .9, .8), ("ruido", "motor_bajo", 1.6, .6), ("jingle",),
        ("locutor", "Hungover Mornink. Starts slowly. Makes terrible noises. Never remembers where it was parked."),
        ("chica", "Do not drive the Hungover, while hungover.")],
}
# C1, Tax the Bad Man: (compás, voz, texto, notas MIDI: una por corchea)
E1 = [57, 57, 60, 60, 64, 64, 62, 60]
E2 = [57, 57, 60, 60, 62, 62, 59, 59]
E3 = [65, 65, 64, 64, 62, 62, 60, 60]
E4 = [59, 59, 60, 60, 62, 62, 64, 64]
G = [69, 69, 69, 67, 69, 69, 69, 69]
H = [67, 67, 67, 64, 67, 67, 67, 67]
ESTROFAS = [(4, ["He gets up early, what a crook!", "He wrote his name inside a book!", "He bought a chair, he owns a pan.", "It's very clear: he's a bad, bad man!"]),
            (12, ["We took his house, we took his hat.", "We took the mouse, we taxed the cat.", "Now he has nothing. What's the plan?", "Find someone else! He's the new bad man!"])]
ESTRIBILLO = ["Tax the bad man!", "Tax the bad man!", "Take his boots, and his frying pan.", "And share it all! Tax the bad man!"]
COMPAS = 4 * 60 / 118.0
ACORDES = [(45, [57, 60, 64]), (41, [57, 60, 65]), (48, [55, 60, 64]), (43, [55, 59, 62])]  # la menor, fa, do, sol


def lineas_cancion():
    s = []
    for c, versos in ESTROFAS:
        s += [(c + i, "canta", v, n, .95) for i, (v, n) in enumerate(zip(versos, [E1, E2, E3, E4]))]
    for c in (8, 16, 20):
        for i, (v, n) in enumerate(zip(ESTRIBILLO, [G, H, E3, [64, 64, 65, 65, 67, 67, 69, 69]])):
            s.append((c + i, "canta", v, n, .55 if i < 2 else .95))
            if i < 2:
                s.append((c + i + .6, "coro", "Tax him!", [m - 12 for m in n], .32))
    return s


def voces(modelo, sale):
    import soundfile as sf
    from kokoro_onnx import Kokoro
    k = Kokoro(os.path.join(modelo, "kokoro-v1.0.onnx"), os.path.join(modelo, "voices-v1.0.bin"))
    pedidos = [("%s_%02d" % (a, i), *p) for a, pasos in AVISOS.items() for i, p in enumerate(pasos) if p[0] in VOZ]
    vistos = {}
    for _, quien, texto, _, _ in lineas_cancion():
        vistos.setdefault((quien, texto), "c1_%02d" % len(vistos))
    pedidos += [(n, q, t) for (q, t), n in vistos.items()]
    for nombre, quien, texto in pedidos:
        voz, vel = VOZ[quien]
        x, sr = k.create(texto, voice=voz, speed=vel, lang="en-gb" if voz[0] == "b" else "en-us")
        f = np.flatnonzero(np.abs(x) > .015)
        sf.write(os.path.join(sale, nombre + ".wav"), x[max(f[0] - 300, 0):f[-1] + 1500], sr)
    print(len(pedidos), "voces")


def abrir(ruta, filtro="anull"):
    r = subprocess.run(["ffmpeg", "-v", "error", "-i", ruta, "-af", filtro, "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], check=True, capture_output=True)
    return np.frombuffer(r.stdout, np.float32).astype(float)


def igualar(x, nivel=.14):
    return x * nivel / np.sqrt(np.mean(x[np.abs(x) > .02] ** 2))


def escribir(x, ruta, filtro):
    x = x / max(np.abs(x).max(), 1e-6) * .9
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-af", filtro, "-b:a", "160k", ruta],
                   input=x.astype(np.float32).tobytes(), check=True)
    print(ruta, "%.1f s" % (len(x) / SR))


RADIO = "highpass=f=170,lowpass=f=5200,acompressor=threshold=-20dB:ratio=4:attack=4:release=120:makeup=2,loudnorm=I=-15:TP=-1.5"


def aviso(nombre, pasos, tmp, c):
    partes = []
    jing = np.zeros(int(2.2 * c.HZ))
    for i, (b, a) in enumerate([(48, [60, 64, 67]), (43, [59, 62, 67]), (48, [60, 64, 67]), (48, [64, 67, 72])]):
        c.poner(jing, c.tuba(b, .25) * .5, i * .4)
        for m in a:
            c.poner(jing, c.acordeon(m, .3 if i < 3 else .8) * .22, i * .4 + (.2 if i < 3 else 0))
    jing = np.interp(np.arange(int(2.2 * SR)) / SR, np.arange(len(jing)) / c.HZ, jing)
    for i, p in enumerate(pasos):
        if p[0] == "pausa":
            partes.append(np.zeros(int(p[1] * SR)))
        elif p[0] == "jingle":
            partes += [np.zeros(int(.25 * SR)), igualar(jing, .12)]
        elif p[0] == "ruido":
            x = abrir(os.path.join(RAIZ, "assets/audio/sfx", p[1] + ".wav"))[:int(p[2] * SR)].copy()
            x[-2000:] *= np.linspace(1, 0, 2000)
            partes.append(x / max(np.abs(x).max(), 1e-6) * .5 * p[3])
        else:
            partes += [igualar(abrir(os.path.join(tmp, "%s_%02d.wav" % (nombre, i)))) * (.85 if p[0] == "chica" else 1), np.zeros(int(.22 * SR))]
    escribir(np.concatenate(partes), os.path.join(tmp, nombre + ".mp3"), RADIO)


SECA = float(os.environ.get('SECA', .5))  # cuánta voz hablada se deja debajo de la cantada: más = se entiende mejor


def vocoder(voz, notas, dura):
    """La voz le presta la boca a un sintetizador que toca la melodía: canta sin cantante."""
    from scipy.signal import butter, sosfilt, sosfiltfilt
    n = len(voz)
    paso = COMPAS / 8 * SR
    idx = np.minimum((np.arange(n) / paso).astype(int), len(notas) - 1)
    f = 440 * 2 ** ((np.array(notas)[idx] - 69) / 12.0)
    f = np.convolve(np.pad(f, 600, mode="edge"), np.ones(1200) / 1200, "same")[600:-600]  # resbala entre notas
    f *= 1 + .006 * np.sin(2 * np.pi * 5.5 * np.arange(n) / SR)
    port = np.zeros(n)
    for des, g in ((1, 1), (1.006, .8), (.5, .5)):
        fase = np.cumsum(f * des) / SR
        port += (2 * (fase % 1) - 1) * g
    port += np.random.default_rng(3).normal(0, .25, n)
    bordes = np.geomspace(120, 9000, 33)
    suave = butter(2, 60, fs=SR, output="sos")
    s = np.zeros(n)
    for a, b in zip(bordes[:-1], bordes[1:]):
        sos = butter(2, [a, b], "band", fs=SR, output="sos")
        env = np.maximum(sosfiltfilt(suave, np.abs(sosfilt(sos, voz))), 0)
        p = sosfilt(sos, port)
        s += p / np.sqrt(np.mean(p ** 2) + 1e-9) * env
    agudo = sosfilt(butter(4, 5000, "high", fs=SR, output="sos"), voz)  # las eses, de la voz de verdad
    return igualar(s, .16) + igualar(voz, .16) * SECA + agudo * .9


def cancion(tmp, c):
    total = np.zeros(int((25 * COMPAS + 1.5) * SR))
    neg = COMPAS / 4
    rng = np.random.default_rng(8)
    def sint(m, s, brillo):
        t = np.arange(int(s * SR)) / SR
        f = 440 * 2 ** ((m - 69) / 12.0)
        x = sum(np.sin(2 * np.pi * f * h * t) / h * np.exp(-t * h * brillo) for h in range(1, 12) if f * h < 12000)
        return x * np.minimum(1, t * 300) * np.minimum(1, (s - t) * 60)
    def poner(x, seg, g):
        i = int(seg * SR)
        x = x[:len(total) - i]
        total[i:i + len(x)] += x * g
    for b in range(24):
        bajo, ac = ACORDES[b % 4]
        t0 = b * COMPAS
        for q in range(4):
            tb = np.arange(int(.22 * SR)) / SR
            poner(np.sin(2 * np.pi * (48 * tb + 9 * (1 - np.exp(-tb * 30)))) * np.exp(-tb * 14), t0 + q * neg, .55)
            for o in range(2):
                poner(sint(bajo + 12 * o - 0, neg * .45, 2.5), t0 + (q + o * .5) * neg, .2)
                h = rng.normal(0, 1, int(.05 * SR)) * np.exp(-np.arange(int(.05 * SR)) / 500.0)
                poner(np.diff(h, prepend=0), t0 + (q + o * .5) * neg, .05 if o else .025)
            if q % 2 and b >= 2:
                h = rng.normal(0, 1, int(.16 * SR)) * np.exp(-np.arange(int(.16 * SR)) / 1700.0)
                poner(h, t0 + q * neg, .1)
            if b >= 2:
                for m in ac:
                    poner(sint(m + 12, neg * .3, 5), t0 + (q + .5) * neg, .05)
        if b < 4 or b % 4 == 3:  # la alarma, a ritmo
            for q in range(4):
                poner(np.sign(sint(76 if q % 2 else 81, neg * .4, 1)) * .5, t0 + (q + .0) * neg, .045 if b < 4 else .02)
    poner(sint(45, 1.4, 1), 24 * COMPAS, .4)
    for m in (69, 72, 76):
        poner(sint(m, 1.4, 1), 24 * COMPAS, .1)
    total *= .5
    nombres = {}
    for comp, quien, texto, notas, ocupa in lineas_cancion():
        nombre = nombres.setdefault((quien, texto), "c1_%02d" % len(nombres))
        ruta = os.path.join(tmp, nombre + ".wav")
        largo = len(abrir(ruta)) / SR
        v = abrir(ruta, "atempo=%.4f" % np.clip(largo / (ocupa * COMPAS), .5, 2))
        poner(vocoder(v, notas, ocupa), comp * COMPAS, .95 if quien == "canta" else .7)
    escribir(np.tanh(total * .9), os.path.join(tmp, "c1_tax_the_bad_man.mp3"), "highpass=f=60,lowpass=f=9000,aecho=0.9:0.6:90:0.18,loudnorm=I=-14:TP=-1.5")


if __name__ == "__main__":
    if sys.argv[1] == "voces":
        voces(sys.argv[2], sys.argv[3])
    else:
        sys.path.insert(0, AQUI)
        import canciones as c
        for n, p in AVISOS.items():
            aviso(n, p, sys.argv[2], c)
        cancion(sys.argv[2], c)
