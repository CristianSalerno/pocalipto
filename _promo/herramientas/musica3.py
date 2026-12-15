# Música del reel v3 (sintetizada): 100 pulsaciones por minuto.
#  - Intro (hasta el primer golpe fuerte): dron grave y latidos.
#  - Desde la lluvia ácida: batería (bombo, caja, charles), bajo distorsionado en La menor
#    y chasquidos de Geiger mezclados en la parte de la radiación.
#  - Subida de ruido antes del título, silencio y un gran golpe con cola.
# Uso: python3 musica3.py duracion cortes(coma) inicio_bateria inicio_radiacion fin_radiacion titulo
import numpy as np, wave, sys
SR = 44100
dur = float(sys.argv[1]); cortes = [float(x) for x in sys.argv[2].split(',')]
t_bat, t_rad0, t_rad1, t_tit = [float(x) for x in sys.argv[3:7]]
BEAT = 0.6
n = int(SR * dur); t = np.arange(n) / SR
out = np.zeros(n)
rng = np.random.default_rng(3)

def poner(i0, s, g=1.0):
    i = int(i0 * SR)
    if i >= n or i + len(s) <= 0: return
    L = min(len(s), n - i)
    out[i:i + L] += s[:L] * g

def bombo(f=1.0):
    L = int(0.45 * SR); tt = np.arange(L) / SR
    fr = 50 + 110 * np.exp(-tt * 30)
    return np.sin(2 * np.pi * np.cumsum(fr) / SR) * np.exp(-tt * 7) * f

def caja(f=1.0):
    L = int(0.3 * SR); tt = np.arange(L) / SR
    s = rng.normal(0, 1, L) * np.exp(-tt * 16) * 0.6 + np.sin(2 * np.pi * 190 * tt) * np.exp(-tt * 22) * 0.5
    return s * f

def charles(f=1.0):
    L = int(0.06 * SR); tt = np.arange(L) / SR
    s = rng.normal(0, 1, L)
    s = np.diff(np.concatenate([[0], s]))  # agudo
    return s * np.exp(-tt * 60) * 0.25 * f

def nota_bajo(freq, largo):
    L = int(largo * SR); tt = np.arange(L) / SR
    s = np.sign(np.sin(2 * np.pi * freq * tt)) * 0.5 + np.sin(2 * np.pi * freq * tt)
    s = np.tanh(s * 2.2) * np.minimum(1, tt * 60) * np.exp(-tt * 1.2)
    return s * 0.28

def golpe(fuerza=1.0, f0=110, cola=1.6):
    L = int(cola * SR); tt = np.arange(L) / SR
    fr = f0 * np.exp(-tt * 9) + 36
    s = np.sin(2 * np.pi * np.cumsum(fr) / SR) * np.exp(-tt * 2.6)
    s += rng.normal(0, 1, L) * np.exp(-tt * 14) * 0.4
    return s * 0.65 * fuerza

def latido(f=0.5):
    L = int(0.3 * SR); tt = np.arange(L) / SR
    return np.sin(2 * np.pi * (60 * np.exp(-tt * 12) + 40) * tt) * np.exp(-tt * 14) * f

# Dron grave todo el rato (crece)
crece = np.clip(t / t_tit, 0, 1)
dron = (np.sin(2 * np.pi * 55 * t) + 0.6 * np.sin(2 * np.pi * 55.35 * t) + 0.35 * np.sin(2 * np.pi * 82.4 * t)) * (0.35 + 0.65 * crece)
dron *= np.where(t < t_tit - 0.3, 1.0, 0.0)
out += 0.1 * dron
# Latidos en la intro
b = 0.0
while b < t_bat - 0.1:
    poner(b, latido(0.5 + 0.3 * b / t_bat)); poner(b + 0.2, latido(0.35 + 0.2 * b / t_bat))
    b += BEAT * 2
# Batería y bajo desde la lluvia ácida hasta el título
raices = [55.0, 43.65, 65.41, 49.0]  # La, Fa, Do, Sol (graves)
b = t_bat; i = 0
while b < t_tit - 1.2:
    compas = int((b - t_bat) / (BEAT * 4))
    tiempo = i % 4
    poner(b, bombo(1.0))
    if tiempo in (1, 3): poner(b, caja(0.9))
    if tiempo == 2 and compas % 2 == 1: poner(b + BEAT / 2, bombo(0.7))
    for h in (0, 0.5):
        poner(b + h * BEAT, charles(1.0 if h == 0 else 0.6))
    if tiempo == 0:
        poner(b, nota_bajo(raices[compas % 4], BEAT * 4))
    b += BEAT; i += 1
# Chasquidos de Geiger en la parte de la radiación (cada vez más)
tt = t_rad0
while tt < t_rad1:
    ritmo = 6 + 40 * (tt - t_rad0) / max(0.1, t_rad1 - t_rad0)
    tt += rng.exponential(1.0 / ritmo)
    L = int(0.003 * SR)
    poner(tt, rng.normal(0, 1, L) * np.linspace(1, 0, L) * 0.5)
# Golpes en cada corte
for c in cortes[1:]:
    poner(c, golpe(0.45, 120, 0.8))
# Subida de ruido antes del título
L = int(1.4 * SR); s = rng.normal(0, 1, L) * np.linspace(0, 1, L) ** 2 * 0.35
filtro = np.cumsum(s) ; filtro -= np.convolve(filtro, np.ones(200) / 200, 'same')
poner(t_tit - 1.4 - 0.3, filtro * 0.06 + s * 0.4)
# Silencio y golpe final
s0 = int((t_tit - 0.3) * SR); s1 = int(t_tit * SR)
out[s0:s1] *= np.linspace(1, 0.03, s1 - s0)
poner(t_tit, golpe(1.8, 90, 3.5))
poner(t_tit, bombo(1.5))
# Acorde largo y oscuro debajo del título (La menor), que se va apagando
i0 = int(t_tit * SR); tt = np.arange(n - i0) / SR
pad = sum(np.sin(2 * np.pi * f * tt) * g for f, g in [(110, 0.5), (130.81, 0.35), (164.81, 0.3), (220, 0.15), (110.4, 0.3)])
pad *= np.minimum(1, tt / 0.6) * 0.16
out[i0:] += pad
out[-int(SR * 1.2):] *= np.linspace(1, 0, int(SR * 1.2))
out = np.tanh(out * 1.5) * 0.85
st = np.stack([out, out], 1)
with wave.open('/home/claude/promo/out3/musica.wav', 'wb') as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((st * 32767).astype(np.int16).tobytes())
print('ok', dur)
