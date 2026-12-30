# TALLER DE LUGARES NUEVOS (27/12/2026): el de las casas más dos materiales: "neon" (se enciende de noche) y "vitral"
# (cristal de color). Las piezas van a assets/casas, como las demás de los edificios.
#   blender -b -P piezas_x.py            (o:  python piezas_x.py  con el módulo bpy)     solo=nombre,otro  para unas pocas
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "casas"))
from taller_casas import *  # noqa: E402,F401,F403
from taller_casas import T, lin, rng  # noqa: E402,F401

for _k, _v in {"neon": 1., "vitral": 1.}.items():
    T.MAT[_k] = (_v, None, None, None)

TINTA, PAPEL, HOLLIN, VERDE_O, AZUL = "2b2724", "d8cfb6", "1a1715", "3f5a48", "3f5b78"


def hacer(todas, suelo=(), economia=()):
    """Hornea y guarda cada pieza de la lista (con solo=a,b en la línea de comandos, solo esas)."""
    pide = [a[5:].split(",") for a in sys.argv if a.startswith("solo=")]
    for f in todas:
        if pide and f.__name__ not in pide[0]:
            continue
        reiniciar(7)
        T.ECONOMIA[0] = f in economia
        f()
        armar(f.__name__, alcance=.8, mugre=.4 if f in suelo else 0, fuerza=.6, rayos=14, suelo=f in suelo)
