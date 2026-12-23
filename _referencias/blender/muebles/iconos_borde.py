# Termina los iconos: recorta, sube color, contorno oscuro grueso y guarda 256x256 (mismo acabado que los de energía).
# Uso: python3 iconos_borde.py <repo> <carpeta con los renders de iconos_piezas.py>
import glob
import os
import sys

from PIL import Image, ImageChops, ImageEnhance, ImageFilter

REPO, CARPETA = sys.argv[1], sys.argv[2]
CONTORNO = (24, 18, 20)

for ruta in sorted(glob.glob(os.path.join(CARPETA, "*.png"))):
    im = Image.open(ruta).convert("RGBA")
    im = im.crop(im.getchannel("A").point(lambda a: 255 if a > 24 else 0).getbbox())
    e = 452 / max(im.size)
    im = im.resize((max(1, round(im.width * e)), max(1, round(im.height * e))), Image.LANCZOS)
    lienzo = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
    lienzo.paste(im, ((512 - im.width) // 2, (512 - im.height) // 2))
    a = lienzo.getchannel("A")
    rgb = lienzo.convert("RGB").point(lambda v: min(255, int(255 * (v / 255.0) ** 0.85)))
    rgb = ImageEnhance.Contrast(ImageEnhance.Color(rgb).enhance(1.25)).enhance(1.1)
    borde = a.point(lambda v: 255 if v > 60 else 0).filter(ImageFilter.MaxFilter(17)).filter(ImageFilter.GaussianBlur(2.2))
    borde = borde.point(lambda v: max(0, min(255, (v - 90) * 4)))
    sal = Image.new("RGBA", (512, 512), CONTORNO + (0,))
    sal.putalpha(ImageChops.lighter(borde, a))
    dib = rgb.convert("RGBA")
    dib.putalpha(a)
    sal.alpha_composite(dib)
    sal.resize((256, 256), Image.LANCZOS).save(os.path.join(REPO, "assets", "objetos", os.path.basename(ruta)))
    print("icono", os.path.basename(ruta))
