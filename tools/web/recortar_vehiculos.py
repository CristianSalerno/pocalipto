"""Recorta las fotos de tools/web/fotos_vehiculos.gd y las guarda en webp de 480x320.
Uso: uv run --no-project --with pillow python tools/web/recortar_vehiculos.py carpeta_png carpeta_webp"""
import sys
from pathlib import Path
from PIL import Image

de, a = Path(sys.argv[1]), Path(sys.argv[2])
a.mkdir(parents=True, exist_ok=True)
for f in sorted(de.glob("*.png")):
    im = Image.open(f).convert("RGBA")
    # Los textos de versión y depuración quedan en las esquinas: se borran antes de medir
    an, al = im.size
    for caja in ((0, 0, int(an * .3), int(al * .12)), (int(an * .7), int(al * .9), an, al)):
        im.paste((0, 0, 0, 0), caja)
    im = im.crop(im.getchannel("A").point(lambda v: 255 if v > 12 else 0).getbbox())
    im.thumbnail((464, 304), Image.LANCZOS)
    hoja = Image.new("RGBA", (480, 320))
    hoja.paste(im, ((480 - im.width) // 2, 312 - im.height))
    hoja.save(a / f"{f.stem}.webp", quality=82, method=6)
