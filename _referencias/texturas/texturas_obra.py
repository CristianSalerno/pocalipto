# Texturas para las construcciones nuevas: hormigón (con marcas de encofrado), chapa oxidada
# (ondulada) y metal pintado (puerta blindada). Repetibles, con relieve.
import numpy as np, sys, os
from PIL import Image
SAL = sys.argv[1]; os.makedirs(SAL, exist_ok=True)
N = 512

def ruido(n, escalas=(4, 8, 16, 32, 64), pesos=None, semilla=0):
    r = np.random.default_rng(semilla)
    total = np.zeros((n, n)); pesos = pesos or [1/(i+1) for i in range(len(escalas))]
    for e, p in zip(escalas, pesos):
        base = np.tile(r.random((e, e)), (3, 3))
        img = Image.fromarray((base * 255).astype(np.uint8)).resize((n * 3, n * 3), Image.BICUBIC)
        total += p * np.asarray(img, dtype=float)[n:2 * n, n:2 * n] / 255
    total -= total.min(); total /= total.max()
    return total

def guardar(nombre, rgb, alto, fuerza=2.0):
    Image.fromarray(np.clip(rgb * 255, 0, 255).astype(np.uint8)).save(f"{SAL}/{nombre}.png")
    gy, gx = np.gradient(alto)
    nx, ny = -gx * fuerza * 30, gy * fuerza * 30
    nz = np.ones_like(nx); l = np.sqrt(nx**2 + ny**2 + nz**2)
    normal = np.stack([nx/l, ny/l, nz/l], -1) * 0.5 + 0.5
    Image.fromarray((normal * 255).astype(np.uint8)).save(f"{SAL}/{nombre}_relieve.png")

y, x = np.mgrid[0:N, 0:N]
rng = np.random.default_rng(3)
# ---------- Hormigón: gris con manchas, poros, juntas de encofrado y agujeros de las varillas ----------
manchas = ruido(N, (3, 6, 12), semilla=11)
grano = ruido(N, (64, 128, 256), semilla=12)
alto = 0.6 + grano * 0.15
base = 0.56 + (manchas - 0.5) * 0.16 + (grano - 0.5) * 0.08
# juntas del encofrado: horizontal a media altura y vertical en el borde (tablero de 1 x 0,5)
junta = np.zeros((N, N))
for fila in (0, N // 2):
    junta += np.exp(-((y - fila) % N) ** 2 / 3.0) + np.exp(-((N - (y - fila)) % N) ** 2 / 3.0)
junta += np.exp(-(x % N) ** 2 / 3.0) + np.exp(-((N - x) % N) ** 2 / 3.0)
junta = np.clip(junta, 0, 1)
alto -= junta * 0.25; base -= junta * 0.07
# agujeros de las varillas (dos por tablero)
for cy in (N // 4, 3 * N // 4):
    for cx in (N // 4, 3 * N // 4):
        d = np.sqrt((x - cx) ** 2 + (y - cy) ** 2)
        a = np.clip(1 - d / 9, 0, 1)
        alto -= a * 0.5; base -= a * 0.18
# poros
for _ in range(450):
    cx, cy = rng.integers(0, N, 2); r = rng.uniform(0.8, 1.8)
    d = np.sqrt(((x - cx + N // 2) % N - N // 2) ** 2 + ((y - cy + N // 2) % N - N // 2) ** 2)
    a = np.clip(1 - d / r, 0, 1)
    alto -= a * 0.2; base -= a * 0.06
# chorretones de humedad
chorro = ruido(N, (32, 64), semilla=14)
humedad = np.clip((chorro - 0.6) * 3, 0, 1) * np.clip(manchas * 1.4 - 0.3, 0, 1)
base -= humedad * 0.08
rgb = np.stack([base * 1.0, base * 0.99, base * 0.95], -1)
guardar("hormigon", rgb, alto, 1.6)

# ---------- Chapa ondulada oxidada ----------
onda = np.sin(x / N * 2 * np.pi * 8) * 0.5 + 0.5
oxido = ruido(N, (4, 8, 16, 32), semilla=21)
picado = ruido(N, (64, 128, 256), semilla=22)
mezcla = np.clip((oxido - 0.35) * 2.2 + (picado - 0.5) * 0.6, 0, 1)
gris = np.stack([0.5, 0.51, 0.52]) * (0.85 + onda[..., None] * 0.15)
roja = np.stack([0.45, 0.24, 0.12]) * (0.7 + picado[..., None] * 0.5)
rgb = gris * (1 - mezcla[..., None]) + roja * mezcla[..., None]
# chorretones verticales de óxido
v = ruido(N, (32, 64), semilla=23)
lineas = np.clip((np.sin(x / N * 2 * np.pi * 23 + v * 6) - 0.85) * 6, 0, 1) * np.clip(1 - y / N * 0.8, 0, 1)
rgb = rgb * (1 - lineas[..., None] * 0.5) + np.array([0.4, 0.2, 0.1]) * lineas[..., None] * 0.5
alto = onda * 0.8 + picado * 0.15
guardar("chapa_oxidada", rgb, alto, 2.5)

# ---------- Metal pintado de verde, rayado y desconchado ----------
pintura = ruido(N, (4, 8, 16), semilla=31)
desconchado = np.clip((ruido(N, (16, 32, 64), semilla=32) - 0.72) * 8, 0, 1)
rayas = np.zeros((N, N))
for _ in range(60):
    cx, cy = rng.integers(0, N, 2); ang = rng.uniform(-0.4, 0.4); lar = rng.integers(20, 90)
    for t in range(lar):
        px = int(cx + t * np.cos(ang)) % N; py = int(cy + t * np.sin(ang)) % N
        rayas[py, px] = 1
verde = np.stack([0.24, 0.3, 0.22]) * (0.85 + pintura[..., None] * 0.25)
acero = np.array([0.45, 0.45, 0.47])
m = np.clip(desconchado + rayas * 0.8, 0, 1)
rgb = verde * (1 - m[..., None]) + acero * m[..., None]
alto = 0.7 - desconchado * 0.2 - rayas * 0.1 + pintura * 0.05
guardar("metal_pintado", rgb, alto, 1.5)
print("ok")
