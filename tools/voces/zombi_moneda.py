"""LA VOZ DE LOS ZOMBIES QUE PIDEN MONEDA ("Spare change?").

Dos pasos:
  1. Una voz limpia dice la frase (Kokoro-82M, licencia Apache 2.0, corre sin internet en esta compu).
  2. Un vocoder propio la deshace y la vuelve a armar con OTRA garganta: se queda solo con la forma de la boca
     (los formantes, que es lo que se entiende) y cambia el sonido de las cuerdas por un ronquido grave, roto y con aire.
     Las vocales se estiran; las consonantes (s, p, ch, nj) quedan casi enteras, que es lo que hace que se entienda.

Uso (con el Python que tiene kokoro_onnx, numpy y soundfile):
  <python> tools/voces/zombi_moneda.py <carpeta del modelo Kokoro> <carpeta de salida> [números...]
"""
import sys, os
import numpy as np
import soundfile as sf

N, SALTO = 1024, 96

# n, frase, voz de Kokoro, garganta:
#   f0 = tono del ronquido (Hz)   caida = cuánto baja al final   boca = tamaño (menos de 1: garganta más grande)
#   lento = cuánto se estiran las vocales   aire, rasp = soplido y ronquera   gemido = segundos de quejido antes
VARIANTES = [
    (1, "Spare change?", "am_fenrir", dict(f0=72, boca=0.86, lento=1.7, aire=.25, rasp=.75, gemido=.0)),       # gordo
    (2, "Any... change?", "am_fenrir", dict(f0=66, boca=0.86, lento=1.8, aire=.3, rasp=.8, gemido=.55)),
    (3, "Any spare change?", "am_michael", dict(f0=70, boca=0.88, lento=1.45, aire=.25, rasp=.7, gemido=.0)),
    (4, "Spare change?", "am_puck", dict(f0=108, boca=1.05, lento=2.3, aire=.45, rasp=.55, gemido=.0)),      # flaco
    (5, "Got any change?", "am_puck", dict(f0=98, boca=1.04, lento=1.5, aire=.45, rasp=.6, gemido=.0)),
    (6, "Spare... change?", "am_fenrir", dict(f0=112, boca=1.06, lento=1.6, aire=.5, rasp=.65, gemido=.4)),
    (7, "Spare change?", "bm_lewis", dict(f0=86, boca=0.98, lento=1.6, aire=.7, rasp=.6, gemido=.35, tembleque=.5)),  # viejo
    (8, "Spare some change?", "bm_lewis", dict(f0=82, boca=0.97, lento=1.4, aire=.65, rasp=.6, gemido=.0, tembleque=.6)),
    (9, "Change... spare change?", "bm_lewis", dict(f0=90, boca=0.99, lento=1.4, aire=.75, rasp=.5, gemido=.0, tembleque=.5)),
    (10, "Spare change?", "af_heart", dict(f0=138, boca=1.0, lento=1.8, aire=.45, rasp=.6, gemido=.0)),      # mujer
    (11, "Got any spare change?", "bf_emma", dict(f0=128, boca=0.98, lento=1.4, aire=.5, rasp=.65, gemido=.0)),
    (12, "Spare... change?", "af_heart", dict(f0=122, boca=0.97, lento=1.7, aire=.55, rasp=.6, gemido=.5)),
]


def envolvente(mag, corte):
    """La forma de la boca, sin las cuerdas: cepstrum alisado varias veces hasta que pasa por los picos."""
    logm = np.log(mag + 1e-7)
    e = logm.copy()
    for _ in range(12):
        c = np.fft.irfft(np.maximum(e, logm) if _ else e)
        c[corte:-corte] = 0
        e = np.fft.rfft(c).real
    return e


def zombi(x, sr, semilla, f0, boca, lento, aire, rasp, gemido, caida=.22, tembleque=.12):
    az = np.random.default_rng(semilla)
    v = np.hanning(N + 1)[:N]
    x = np.concatenate([np.zeros(N), x, np.zeros(N)])
    cuantos = (len(x) - N) // SALTO
    fr = np.fft.rfftfreq(N, 1 / sr)
    corte = int(sr / 330)
    env, sonora, energia = [], [], []
    for i in range(cuantos):
        t = x[i * SALTO:i * SALTO + N] * v
        m = np.abs(np.fft.rfft(t))
        env.append(envolvente(m, corte))
        p = m ** 2
        sonora.append(p[fr < 1200].sum() / (p[fr >= 2500].sum() + p[fr < 1200].sum() + 1e-9))
        energia.append(np.sqrt(np.mean(t ** 2)))
    env, sonora, energia = np.array(env), np.array(sonora), np.array(energia)
    tope = energia.max()
    son = np.clip((sonora - .55) / .3, 0, 1) * (energia > tope * .06)
    son = np.convolve(son, np.ones(5) / 5, "same")
    # Reloj: las vocales duran más, las consonantes casi igual
    dura = np.where(son > .8, lento, 1.12)
    dura = np.convolve(dura, np.ones(7) / 7, "same")
    vivos = np.where(energia > tope * .02)[0]
    dura[:vivos[0]] = .0; dura[vivos[-1] + 6:] = .0
    donde = np.interp(np.arange(0, dura.sum()), np.cumsum(dura), np.arange(cuantos))
    if gemido > 0:  # el quejido: la vocal más fuerte, con la boca casi cerrada
        k = int(np.argmax(energia * (son > .8)))
        g = np.full(int(gemido * sr / SALTO), float(k))
        n_g = len(g)
        donde = np.concatenate([g, donde])
    else:
        n_g = 0
    M = len(donde)
    largo = M * SALTO + N
    # Las cuerdas rotas: pulsos graves desparejos, uno sí y uno más flojo
    prog = np.linspace(0, 1, largo)
    lentito = np.interp(np.arange(largo), np.arange(0, largo + 2400, 2400), az.normal(0, 1, len(np.arange(0, largo + 2400, 2400))))
    tono = f0 * (1.08 - caida * prog) * (1 + .05 * lentito + tembleque * .12 * np.sin(2 * np.pi * 5.3 * np.arange(largo) / sr))
    pulsos = np.zeros(largo)
    p, par = 0.0, 0
    while p < largo - 1:
        T = sr / tono[int(p)] * (1 + rasp * .07 * az.normal())
        fuerza = (1 - .55 * rasp * (par % 2)) * (1 + rasp * .25 * az.normal())
        pulsos[int(p)] += fuerza * np.sqrt(T)
        if rasp > .3:  # segundo golpe de la cuerda falsa: el "grrr"
            q = int(p + T * (.42 + .1 * az.random()))
            if q < largo: pulsos[q] += .4 * rasp * np.sqrt(T) * az.random()
        p += max(T, 20); par += 1
    ruido = az.normal(0, 1, largo)
    # el aire late con las cuerdas
    late = np.convolve(np.abs(pulsos), np.hanning(int(sr / f0 * .8)), "same")
    late = .35 + .65 * late / (late.max() + 1e-9)
    sal, peso = np.zeros(largo), np.zeros(largo)
    for j, d in enumerate(donde):
        a = int(d); b = min(a + 1, cuantos - 1); q = d - a
        e = env[a] * (1 - q) + env[b] * q
        s = son[a] * (1 - q) + son[b] * q
        b_ = boca if s > .5 else 1 + (boca - 1) * .3   # la s y la ch no se agrandan: se dejarían de entender
        e = np.interp(fr / b_, fr, e)
        H = np.exp(e) / np.sqrt(np.sum(v ** 2))
        if j < n_g:
            u = np.sin(np.pi * min(1, (j + 1) / n_g)) ** .7
            H = H * .5 * u / (1 + (fr / 700) ** 2)
        else:
            H = H * (1 + .9 * np.exp(-((fr - 5000) / 2300) ** 2) * (1 - s))  # consonantes un poco más marcadas
        i0 = j * SALTO
        trozo = slice(i0, i0 + N)
        alto = np.clip((fr - 1800) / 3500, 0, 1)  # arriba, casi todo aire
        P = np.fft.rfft(pulsos[trozo] * v)
        R = np.fft.rfft(ruido[trozo] * (late[trozo] if s > .5 else 1.) * v)
        ga = np.clip(aire * .55 + alto * .5, 0, 1)
        X = s * (P * np.sqrt(1 - ga ** 2) + R * ga) + (1 - s) * R
        sal[trozo] += np.fft.irfft(X * H) * v
        peso[trozo] += v ** 2
    y = sal / np.maximum(peso, .3)
    # el cuerpo entero ronca (aspereza de 28 Hz) y satura un poco
    y *= 1 - rasp * .28 * (.5 + .5 * np.sin(2 * np.pi * np.cumsum(28 + 6 * lentito) / sr))
    y /= np.abs(y).max() + 1e-9
    y = np.tanh(2.2 * y)
    F = np.fft.rfft(y); f = np.fft.rfftfreq(len(y), 1 / sr)
    y = np.fft.irfft(F * (f > 55), len(y))
    n = int(.02 * sr); y[:n] *= np.linspace(0, 1, n)
    n = int(.12 * sr); y[-n:] *= np.linspace(1, 0, n)
    y *= .15 / np.sqrt(np.mean(y[np.abs(y) > .02] ** 2))
    return y / max(1, np.abs(y).max() / .89)


if __name__ == "__main__":
    from kokoro_onnx import Kokoro
    modelo, salida = sys.argv[1:3]
    solo = [int(a) for a in sys.argv[3:]]
    os.makedirs(salida, exist_ok=True)
    k = Kokoro(os.path.join(modelo, "kokoro-v1.0.onnx"), os.path.join(modelo, "voices-v1.0.bin"))
    for n, frase, voz, g in VARIANTES:
        if solo and n not in solo: continue
        x, sr = k.create(frase, voice=voz, speed=.85, lang="en-gb" if voz[0] == "b" else "en-us")
        y = zombi(x.astype(float), sr, n * 17, **g)
        sf.write(os.path.join(salida, "moneda_%02d.ogg" % n), y, sr, format="OGG", subtype="VORBIS")
        print(n, frase, round(len(y) / sr, 2), flush=True)
