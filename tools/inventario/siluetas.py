#!/usr/bin/env python3
"""Hace las figuras lisas de las ranuras vacias del inventario a partir de los iconos de assets/objetos."""
import sys
from PIL import Image
for t in sys.argv[1:]:
    a = Image.open(f"assets/objetos/{t}.png").convert("RGBA").getchannel("A").resize((128, 128), Image.LANCZOS)
    im = Image.new("RGBA", (128, 128), (255, 255, 255, 0))
    im.putalpha(a)
    im.save(f"assets/hud/siluetas/{t}.png")
