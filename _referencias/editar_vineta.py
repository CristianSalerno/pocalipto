import cv2, numpy as np
from PIL import Image, ImageDraw, ImageFont
src = '/mnt/user-data/uploads/922e119d-image.png'
im = cv2.imread(src)
hsv = cv2.cvtColor(im, cv2.COLOR_BGR2HSV)
rng = np.random.default_rng(3)
def quitar(mask_total, rects):
    for (x0, y0, x1, y1) in rects:
        reg = hsv[y0:y1, x0:x1]
        h, s, v = reg[:, :, 0], reg[:, :, 1], reg[:, :, 2]
        azul = (h >= 95) & (h <= 128) & (s > 70) & (v > 60)
        amarillo = (h >= 19) & (h <= 36) & (s > 90) & (v > 90)
        m = (azul | amarillo).astype(np.uint8) * 255
        m = cv2.dilate(m, np.ones((7, 7), np.uint8))  # también el contorno negro de las letras
        mask_total[y0:y1, x0:x1] = np.maximum(mask_total[y0:y1, x0:x1], m)
# 1) Camiseta: quitar el logo y el personaje (protegidos). Cada píxel del logo se rellena con
#    la media de la tela que tiene alrededor (sin contar el logo), y luego un poco de grano.
mask = np.zeros(im.shape[:2], np.uint8)
quitar(mask, [(220, 278, 386, 399), (222, 1243, 405, 1302)])
# las patas del personaje, que tienen poco color
sub = hsv[340:392, 290:360]
mask[340:392, 290:360] = np.maximum(mask[340:392, 290:360], cv2.dilate(((sub[:, :, 1] > 60) | (sub[:, :, 2] < 90)).astype(np.uint8) * 255, np.ones((5, 5), np.uint8)))
m = (mask > 0).astype(float)
fuera = 1.0 - m
img = im.astype(float)
for k in (201, 101, 51, 21):
    num = cv2.GaussianBlur(img * fuera[:, :, None], (k, k), 0)
    den = cv2.GaussianBlur(fuera, (k, k), 0)[:, :, None]
    relleno = num / np.maximum(den, 1e-3)
    img = np.where((m[:, :, None] > 0) & (den > 0.02), relleno, img)
img += rng.normal(0, 4, img.shape[:2])[:, :, None] * m[:, :, None]
borde = cv2.GaussianBlur(m, (5, 5), 0)[:, :, None]
im = (im * (1 - borde) + img * borde).clip(0, 255).astype(np.uint8)
# 2) Bocadillos: borrar las letras inglesas sin que se note
mask_b = np.zeros(im.shape[:2], np.uint8)
gris = cv2.cvtColor(im, cv2.COLOR_BGR2GRAY)
for (x0, y0, x1, y1) in [(378, 33, 612, 153), (645, 852, 820, 974)]:
    m = (gris[y0:y1, x0:x1] < 200).astype(np.uint8) * 255
    mask_b[y0:y1, x0:x1] = cv2.dilate(m, np.ones((5, 5), np.uint8))
im = cv2.inpaint(im, mask_b, 5, cv2.INPAINT_TELEA)
rgb = Image.fromarray(cv2.cvtColor(im, cv2.COLOR_BGR2RGB))
# 3) El dibujo del juego en la camiseta del panel 1, como estampado gastado (multiplicado)
estampa = Image.open('/home/claude/proyecto/assets/personaje/camiseta.png').convert('RGBA').resize((104, 104), Image.LANCZOS).rotate(-9, expand=True, resample=Image.BICUBIC)
e = np.array(estampa).astype(float) / 255.0
x, y = 270, 276
zona = np.array(rgb).astype(float)[y:y + e.shape[0], x:x + e.shape[1]] / 255.0
alfa = e[:, :, 3:4] * 0.82
mult = zona * (e[:, :, :3] * 0.9 + 0.1)
mezcla = zona * (1 - alfa) + mult * alfa
arr = np.array(rgb)
arr[y:y + e.shape[0], x:x + e.shape[1]] = (mezcla * 255).astype(np.uint8)
rgb = Image.fromarray(arr)
# 4) Texto en español (letra de cómic Bangers, licencia OFL)
d = ImageDraw.Draw(rgb)
def escribir(lineas, cx, y0, tam, alto):
    f = ImageFont.truetype('/tmp/fuente/Bangers.ttf', tam)
    for i, l in enumerate(lineas):
        w = d.textlength(l, font=f)
        d.text((cx - w / 2, y0 + i * alto), l, font=f, fill=(22, 20, 18))
escribir(['¡POR FIN...', 'UN REFUGIO!', '¡GRACIAS A DIOS!'], 493, 37, 37, 38)
escribir(['¿¡PERO QUÉ', 'DEMONIOS', 'PASA AQUÍ?!'], 731, 858, 36, 37)
rgb.save('/home/claude/vinetas/fabrica.png')
