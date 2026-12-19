# Redibuja la estampa de la remera ("Critical Hit / Natural 20 / Dice & Dungeons") nítida, con fondo transparente.
#   estampa.py -> trabajo/estampa.png (1024 x 1024)
import math

from PIL import Image, ImageDraw, ImageFont

FUENTE = "/Users/malborosinr/Projects/Games/pocalipto/assets/fuentes/RussoOne-Regular.ttf"
T = 1024
TEXTO = (94, 40, 36, 255)
ROJO = (172, 70, 62, 255)
ROJO_CLARO = (190, 88, 76, 255)
ROJO_OSC = (120, 44, 40, 255)
LINEA = (70, 28, 26, 255)
ORO = (232, 178, 92, 255)
HOJA = (165, 168, 168, 255)
HOJA_OSC = (110, 112, 114, 255)
MANGO = (120, 78, 52, 255)

im = Image.new("RGBA", (T, T), (0, 0, 0, 0))
d = ImageDraw.Draw(im)


def texto_arco(txt, cx, cy, radio, tam, ang_total, arriba=True):
    f = ImageFont.truetype(FUENTE, tam)
    anchos = [f.getlength(c) for c in txt]
    total = sum(anchos)
    ang_total = total / radio * 1.04
    ang = -ang_total / 2
    for c, w in zip(txt, anchos):
        a = ang + ang_total * (w / 2) / total
        ang += ang_total * w / total
        letra = Image.new("RGBA", (tam * 2, tam * 2), (0, 0, 0, 0))
        ImageDraw.Draw(letra).text((tam, tam), c, font=f, fill=TEXTO, anchor="mm")
        rot = letra.rotate(-math.degrees(a) if arriba else math.degrees(a), resample=Image.BICUBIC)
        if arriba:
            x = cx + radio * math.sin(a)
            y = cy - radio * math.cos(a)
        else:
            x = cx + radio * math.sin(-a)
            y = cy + radio * math.cos(a)
        im.alpha_composite(rot, (int(x - tam), int(y - tam)))


# espadas cruzadas detrás del dado
def espada(x0, y0, x1, y1):
    dx, dy = x1 - x0, y1 - y0
    L = math.hypot(dx, dy)
    ux, uy = dx / L, dy / L
    px, py = -uy, ux

    def pt(t, o):
        return (x0 + ux * t + px * o, y0 + uy * t + py * o)
    d.polygon([pt(0, -16), pt(L * 0.72, -16), pt(L * 0.78, 0), pt(L * 0.72, 16), pt(0, 16)], fill=HOJA, outline=LINEA, width=6)
    d.line([pt(0, 0), pt(L * 0.74, 0)], fill=HOJA_OSC, width=5)
    d.polygon([pt(-12, -48), pt(12, -48), pt(12, 48), pt(-12, 48)], fill=LINEA)       # guarda
    d.polygon([pt(-110, -15), pt(-12, -15), pt(-12, 15), pt(-110, 15)], fill=MANGO, outline=LINEA, width=5)
    cx, cy = pt(-130, 0)
    d.ellipse([cx - 30, cy - 30, cx + 30, cy + 30], fill=MANGO, outline=LINEA, width=6)
    d.arc([cx - 16, cy - 16, cx + 16, cy + 16], 0, 270, fill=LINEA, width=5)


cx, cy = T / 2, 515
espada(cx - 270, cy - 175, cx + 420, cy + 290)
espada(cx + 270, cy - 175, cx - 420, cy + 290)

# rayitos dorados alrededor
for k in range(16):
    a = 2 * math.pi * k / 16 + 0.1
    r0, r1 = 250, 285 + (k % 2) * 18
    d.line([(cx + math.cos(a) * r0, cy + math.sin(a) * r0), (cx + math.cos(a) * r1, cy + math.sin(a) * r1)], fill=ORO, width=7)

# dado de 20 caras: hexágono con la cara del 20 al centro
R = 215
hexa = [(cx + R * math.sin(math.radians(60 * k)), cy - R * math.cos(math.radians(60 * k))) for k in range(6)]
d.polygon(hexa, fill=ROJO, outline=LINEA, width=10)
tri = [(cx, cy - R * 0.55), (cx + R * 0.58, cy + R * 0.42), (cx - R * 0.58, cy + R * 0.42)]
d.polygon(tri, fill=ROJO_CLARO, outline=LINEA, width=8)
for v, h in [(tri[0], hexa[0]), (tri[0], hexa[1]), (tri[0], hexa[5]), (tri[1], hexa[1]), (tri[1], hexa[2]), (tri[1], hexa[3]),
             (tri[2], hexa[3]), (tri[2], hexa[4]), (tri[2], hexa[5])]:
    d.line([v, h], fill=LINEA, width=7)
# caras de los costados un poco más oscuras
for a, b, c in [(tri[0], hexa[0], hexa[1]), (tri[2], hexa[4], hexa[5]), (tri[1], hexa[2], hexa[3])]:
    d.polygon([a, b, c], fill=ROJO_OSC, outline=LINEA)
    d.line([a, b, c, a], fill=LINEA, width=7)
f = ImageFont.truetype(FUENTE, 120)
d.text((cx, cy + 25), "20", font=f, fill=ORO, anchor="mm")
f2 = ImageFont.truetype(FUENTE, 62)
d.text((cx, cy + R * 0.7), "8", font=f2, fill=ORO, anchor="mm")
for (x, y, n, a) in [(cx - R * 0.6, cy - R * 0.05, "13", 60), (cx + R * 0.6, cy - R * 0.05, "17", -60), (cx, cy - R * 0.72, "14", 0)]:
    l = Image.new("RGBA", (160, 160), (0, 0, 0, 0))
    ImageDraw.Draw(l).text((80, 80), n, font=ImageFont.truetype(FUENTE, 50), fill=ORO, anchor="mm")
    im.alpha_composite(l.rotate(a, resample=Image.BICUBIC), (int(x - 80), int(y - 80)))

texto_arco("CRITICAL HIT", cx, cy + 120, 520, 104, 0)
f3 = ImageFont.truetype(FUENTE, 104)
d.text((cx, cy + 340), "NATURAL 20", font=f3, fill=TEXTO, anchor="mm")
f4 = ImageFont.truetype(FUENTE, 66)
d.text((cx, cy + 438), "DICE & DUNGEONS", font=f4, fill=TEXTO, anchor="mm")

# desgaste: puntitos transparentes (estampa vieja y lavada)
import random
rnd = random.Random(3)
px = im.load()
for _ in range(9000):
    x, y = rnd.randrange(T), rnd.randrange(T)
    r, g, b, a = px[x, y]
    if a:
        for dx in range(rnd.randint(1, 4)):
            if x + dx < T:
                rr, gg, bb, aa = px[x + dx, y]
                px[x + dx, y] = (rr, gg, bb, int(aa * 0.35))
im.save("trabajo/estampa.png")
print("ok")
