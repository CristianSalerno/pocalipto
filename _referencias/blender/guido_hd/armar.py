# Arma a Guido entero (cabeza + cuerpo + mochila) y guarda trabajo/guido.blend
import os, sys
import bpy
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import comun as C, cabeza, cuerpo  # noqa: E401
C.limpiar()
cuerpo.construir()
cabeza.construir()
try:
    import mochila
    mochila.construir()
except ImportError:
    pass
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(os.path.dirname(os.path.abspath(__file__)), "trabajo", "guido.blend"))
print("guardado")
