# Música del reel: pulso grave tipo tráiler, golpes en los cambios y un dron oscuro (sintetizada).
import numpy as np, wave, sys
SR = 44100
dur = float(sys.argv[1]); cortes = [float(x) for x in sys.argv[2].split(',')]
n = int(SR * dur); t = np.arange(n) / SR
out = np.zeros(n)
rng = np.random.default_rng(1)
# dron: dos notas graves desafinadas que crecen
crece = np.clip(t / dur, 0, 1)
out += 0.12 * (np.sin(2 * np.pi * 55 * t) + 0.6 * np.sin(2 * np.pi * 55.4 * t) + 0.3 * np.sin(2 * np.pi * 82.4 * t)) * (0.4 + 0.6 * crece)
def golpe(t0, fuerza=1.0, f0=110):
    i = int(t0 * SR); L = int(1.2 * SR)
    if i >= n: return
    L = min(L, n - i); tt = np.arange(L) / SR
    f = f0 * np.exp(-tt * 9) + 38
    fase = 2 * np.pi * np.cumsum(f) / SR
    s = np.sin(fase) * np.exp(-tt * 3.2)
    s += rng.normal(0, 1, L) * np.exp(-tt * 18) * 0.35
    out[i:i + L] += s * 0.6 * fuerza
def latido(t0, fuerza=0.5):
    for d in (0, 0.18):
        i = int((t0 + d) * SR); L = int(0.3 * SR)
        if i + L >= n: return
        tt = np.arange(L) / SR
        out[i:i + L] += np.sin(2 * np.pi * (60 * np.exp(-tt * 12) + 40) * tt) * np.exp(-tt * 14) * fuerza * (1 if d == 0 else 0.7)
# latidos que se aceleran
b = 0.3
while b < cortes[-1] - 0.3:
    latido(b, 0.45 + 0.4 * b / dur)
    b += max(0.42, 0.9 - b * 0.02)
for c in cortes: golpe(c, 0.8)
golpe(cortes[-1], 1.6, 90)  # el título
# silencio antes del título
s0 = int((cortes[-1] - 0.35) * SR); s1 = int(cortes[-1] * SR)
out[s0:s1] *= np.linspace(1, 0.05, s1 - s0)
out[-int(SR * 1.0):] *= np.linspace(1, 0, int(SR * 1.0))
out = np.tanh(out * 1.6) * 0.8
st = np.stack([out, out], 1)
with wave.open('/home/claude/promo/out/musica.wav', 'wb') as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((st * 32767).astype(np.int16).tobytes())
