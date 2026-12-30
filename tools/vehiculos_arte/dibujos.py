"""Dibujos propios para los vehículos (VR-01): letras del costado de la cubierta y haz de los faros.
Uso: python3 tools/vehiculos_arte/dibujos.py assets/fuentes/RussoOne-Regular.ttf"""
import sys, glob
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

SAL = "assets/texturas/vehiculos/"
FUENTE = sys.argv[1]

# --- tira que da la vuelta entera al costado (u = ángulo, v = del talón al hombro)
im = Image.new("L", (2048, 128), 0)
d = ImageDraw.Draw(im)
f = ImageFont.truetype(FUENTE, 92)
f2 = ImageFont.truetype(FUENTE, 54)
d.text((60, 8), "КРАСНЫЙ ПУТЬ", font=f, fill=255)
d.text((1090, 26), "175/70 R13", font=f2, fill=200)
d.text((1500, 26), "ГОСТ 4754", font=f2, fill=170)
d.polygon([(960 + 40 * np.sin(k * np.pi / 5) * (1 if k % 2 == 0 else .42), 64 - 40 * np.cos(k * np.pi / 5) * (1 if k % 2 == 0 else .42)) for k in range(10)], fill=255)
im.save(SAL + "cubierta_letras.png")

# --- haz de luz baja: ancho, corte arriba, mancha fuerte apenas a la derecha y rayas del vidrio
n = 512
y, x = np.mgrid[0:n, 0:n]
x = (x / (n - 1) - .5) * 2
y = (y / (n - 1) - .5) * 2   # y>0 = abajo
r = np.hypot(x, y)
corte = 1 / (1 + np.exp(-(y + .10 + np.clip(x, 0, .5) * .22) * 26))
ancho = np.exp(-(x / .62) ** 2 - ((y - .18) / .34) ** 2)
punto = np.exp(-((x - .08) / .24) ** 2 - ((y - .02) / .13) ** 2)
raya = 1 + .10 * np.sin(x * 46) + .06 * np.sin(x * 97 + 1)
v = (ancho * .62 + punto * .75) * corte * raya + .035 * np.exp(-(r / .7) ** 2)
v *= np.clip((1 - r) / .15, 0, 1)
v = np.clip(v / v.max(), 0, 1)
rgb = np.stack([v, v * (.965 + .035 * v), v * (.90 + .10 * v)], -1)
Image.fromarray((rgb ** (1 / 2.2) * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(2)).save(SAL + "haz_faro.png")
