# Termina los iconos: recorta el render transparente, sube color, dibuja contorno oscuro grueso y guarda 256x256.
# Uso: python3 iconos.py <repo> <carpeta con los renders de fotos.py icono:...>
import os
import sys

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter

REPO, CARPETA = sys.argv[1], sys.argv[2]
NOMBRES = ("bidon_lleno", "bidon_vacio", "kit_mecanico", "rueda_auxilio", "bateria_auto", "pieza_motor", "panel_solar")
CONTORNO = (24, 18, 20)


def gota(im):
    """Gota de nafta amarilla abajo a la derecha: así se distingue el bidón lleno del vacío."""
    k = 4
    cap = Image.new("RGBA", (512 * k, 512 * k), (0, 0, 0, 0))
    d = ImageDraw.Draw(cap)
    cx, cy, r = 408 * k, 408 * k, 62 * k
    for (extra, color) in ((13 * k, CONTORNO + (255,)), (0, (245, 178, 34, 255))):
        q = r + extra
        d.ellipse((cx - q, cy - q, cx + q, cy + q), fill=color)
        d.polygon([(cx, cy - 2.25 * q), (cx - q * 0.90, cy - q * 0.43), (cx + q * 0.90, cy - q * 0.43)], fill=color)
    d.ellipse((cx - 36 * k, cy - 12 * k, cx - 14 * k, cy + 26 * k), fill=(255, 226, 130, 255))
    im.alpha_composite(cap.resize((512, 512), Image.LANCZOS))


for n in NOMBRES:
    im = Image.open(os.path.join(CARPETA, n + ".png")).convert("RGBA")
    im = im.crop(im.getchannel("A").point(lambda a: 255 if a > 24 else 0).getbbox())
    lado = 452
    e = lado / max(im.size)
    im = im.resize((max(1, round(im.width * e)), max(1, round(im.height * e))), Image.LANCZOS)
    lienzo = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
    lienzo.paste(im, ((512 - im.width) // 2, (512 - im.height) // 2))
    a = lienzo.getchannel("A")
    rgb = lienzo.convert("RGB").point(lambda v: min(255, int(255 * (v / 255.0) ** 0.72)))
    rgb = ImageEnhance.Contrast(ImageEnhance.Color(rgb).enhance(1.35)).enhance(1.12)
    if n == "bidon_vacio":
        rgb = ImageEnhance.Brightness(ImageEnhance.Color(rgb).enhance(0.45)).enhance(0.92)
    borde = a.point(lambda v: 255 if v > 60 else 0).filter(ImageFilter.MaxFilter(17)).filter(ImageFilter.GaussianBlur(2.2))
    borde = borde.point(lambda v: max(0, min(255, (v - 90) * 4)))
    sal = Image.new("RGBA", (512, 512), CONTORNO + (0,))
    sal.putalpha(ImageChops.lighter(borde, a))
    dib = rgb.convert("RGBA")
    dib.putalpha(a)
    sal.alpha_composite(dib)
    if n == "bidon_lleno":
        gota(sal)
    sal.resize((256, 256), Image.LANCZOS).save(os.path.join(REPO, "assets", "objetos", n + ".png"))
    print("icono", n)
