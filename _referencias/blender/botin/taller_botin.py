# TALLER DEL BOTÍN (23/12/2026): el taller del mar (mismos materiales y letras) con salida en assets/botin.
# Correr: Blender --background --python piezas_botin.py -- <repo> [nombres...]   (sin nombres, todas)
import os, sys
sys.dont_write_bytecode = True
AQUI_BOTIN = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI_BOTIN, "..", "mar"))
import taller_mar as M  # noqa: E402
from taller_mar import *  # noqa: E402,F401,F403
from taller_mar import hacer, letras, soga, SOLO, T, C  # noqa: E402,F401

T.SALIDA = os.path.join(C.REPO, "assets", "botin")
os.makedirs(T.SALIDA, exist_ok=True)
