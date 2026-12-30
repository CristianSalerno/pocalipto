"""Hace todas las armas: Blender --background --python haz.py -- <repo> <carpeta de fotos> [clave…]"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import taller as T, armas_fuego as F, armas_golpe as G, armas_explosivas as X
import armas_mano as M
args = sys.argv[sys.argv.index("--") + 1:]
LADO, ARR = (1, .25, -.35), (.8, .25, -.6)
TODAS = {
    "comisaria": (F.comisaria, LADO, 0), "revolver": (F.revolver, LADO, 0), "doscanos": (F.doscanos, LADO, -35), "cerrojo": (F.cerrojo, LADO, -35),
    "asalto": (F.asalto, LADO, -30), "tambor": (F.tambor, LADO, -30),
    "hoz": (G.hoz, LADO, 0), "martillo": (G.martillo, LADO, 30), "llave": (G.llave, LADO, 40), "zapador": (G.zapador, (.5, .2, -1), 40), "hacha": (G.hacha, LADO, 40),
    "cano": (G.cano_, LADO, 40), "balalaika": (G.balalaika, (.35, .15, -1), 140), "botella": (G.botella, (.25, .15, -1), 0),
    "balas_pistola": (G.balas_pistola, (.5, .8, -1), 0), "cartuchos": (G.cartuchos, (.5, .8, -1), 0), "balas_fusil": (G.balas_fusil, (.3, 1.2, .5), 0),
    # armas de mano que se encuentran (armas_mano.py)
    "cuchillo": (M.cuchillo, LADO, 40), "bayoneta": (M.bayoneta, LADO, 40), "cuchilla": (M.cuchilla, LADO, 20), "sable": (M.sable, LADO, 40),
    "espadon": (M.espadon, LADO, 40), "hachuela": (M.hachuela, LADO, 30), "hacha_bombero": (M.hacha_bombero, LADO, 40), "palanca": (M.palanca, LADO, 40),
    "cabilla": (M.cabilla, LADO, 40), "tabla": (M.tabla, (.7, .2, -.8), 40), "sarten": (M.sarten, (.5, .2, 1), 40),
    "hockey": (M.hockey, LADO, 40), "senal": (M.senal, (.4, .15, -1), 30), "rodillo": (M.rodillo, LADO, 40), "sopapa": (M.sopapa, LADO, 40),
    "lanzacohetes": (X.lanzacohetes, LADO, -35), "cohete": (X.cohete, (1, .5, -.2), -35), "dinamita": (X.dinamita, (1, .45, -.35), 20), "granada": (X.granada, (.9, .3, -.6), 0),
    "maza": (X.maza, LADO, 40), "carga": (X.carga, (1, .4, -.45), 0),
}
for clave in (args[2:] or TODAS):
    f, vista, giro = TODAS[clave]
    T.N.empezar(); f(); T.N.terminar(clave, fotos=False)
    T.icono(clave, args[1], vista, giro)
