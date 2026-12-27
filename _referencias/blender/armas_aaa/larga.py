"""Arma larga de principio a fin. geo_<clave>.py pone las formas, taller_pbr.py los materiales, el horno y la salida.
TALLER_TEMP=/ruta Blender -b -t 4 --python larga.py -- <doscanos|cerrojo> <fotos|horno|salida> [vista,vista] [nodo:df,dy,dx,cabeceo,ladeo | nodo:no ...]
  fotos  = sin hornear, para mirar formas · horno = hornea, guarda el .blend y exporta · salida = usa el .blend ya horneado"""
import sys, os, math, importlib, bpy
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import taller_pbr as T
import formas_largas as F
from mathutils import Matrix, Vector
a = sys.argv[sys.argv.index("--") + 1:]; clave, modo = a[0], a[1]
vistas = a[2].split(",") if len(a) > 2 and a[2] else []; poses = [s for s in a[3:] if ":" in s]
FOTOS = os.environ.get("FOTOS", T.TEMP); BLEND = os.path.join(T.TEMP, clave + ".blend")

# mis nombres de material sobre las recetas comunes
T.variante("nogal", "madera_barnizada", **({"color": (.165, .056, .019), "rug": .34, "desgaste": .72, "suciedad": .75} if clave == "cerrojo" else {"color": (.120, .047, .020), "rug": .30, "desgaste": .55, "suciedad": .6}))
T.variante("acero_gastado", "acero_mecanizado", color=(.36, .35, .335), rug=.31, marcas=.6)
T.variante("bascula", "acero_mecanizado", color=(.30, .29, .275), rug=.33, marcas=0, suciedad=.95, grano=.3, oxido=.4)
T.variante("laton_vaina", "laton", desgaste=.2, suciedad=.25)
T.variante("hueco", "acero_oscuro", color=(.006, .006, .006), rug=.9)
T.variante("acero_frente", "acero_pavonado", color=(.030, .032, .037), rug=.58, desgaste=.45)     # frente fresado del puente: mira al techo y brillaba casi blanco
T.variante("carton", "goma", color=(.33, .022, .014), rug=.46, desgaste=.35, suciedad=.45)
NOMBRES = ["nogal", "acero_frente", "acero_pavonado", "acero_gastado", "acero_oscuro", "bascula", "laton_vaina", "cobre", "hueco", "carton", "baquelita_oscura", "moleteado"]
T.variante("moleteado", "acero_gastado")

# cada grupo de materiales lleva sus propios lienzos: así el moleteado del cerrojo no marca la madera de abajo
GRUPOS = {"nogal": "madera", "moleteado": "moleteado", "acero_pavonado": "acero", "acero_gastado": "acero", "bascula": "bascula"}
POR_GRUPO = {}
_armar = T._armar
def armar_con_grupo(m):
    T.LIENZOS.clear(); T.LIENZOS.update(POR_GRUPO.get(GRUPOS.get(m.name.split(".")[0]), {})); _armar(m)
T._armar = armar_con_grupo


def aparato():
    """CPU por defecto: con la GPU de Mac cada material nuevo tarda minutos en compilarse. GPU=1 la usa."""
    if "GPU" not in os.environ: bpy.context.scene.cycles.device = "CPU"
    bpy.context.scene.render.threads_mode = "FIXED"; bpy.context.scene.render.threads = 2


def construir():
    T.nuevo(); aparato(); F.NODOS.clear(); F.MARCAS.clear()
    for n in NOMBRES: T.material(n)
    for gr in set(GRUPOS.values()):
        T.LIENZOS.clear()
        for lado in ("der", "izq", "sup"):
            r = os.path.join(T.TEMP, "%s_%s_%s.npy" % (clave, gr, lado))
            if os.path.exists(r): T.lienzo(lado, r)
        POR_GRUPO[gr] = dict(T.LIENZOS)
    g = importlib.import_module("geo_" + clave); T.ROCES.clear(); [T.roce(*z) for z in g.ROCES]; g.hacer()
    for n, d in F.NODOS.items():
        for o in d["mallas"]: o.data.transform(Matrix.Scale(1000, 4)); o.modifiers.clear()
        if "CENSO" in os.environ:
            for o in d["mallas"]:
                t = T.triangulos([o])
                if t > 250:
                    c = [T.Vector(q) for q in o.bound_box]; print("   ", n, o.data.materials[0].name, t, "f %.0f..%.0f y %.0f..%.0f" % (min(q.y for q in c), max(q.y for q in c), min(q.z for q in c), max(q.z for q in c)))
        p = d["pivote"] * 1000
        T.pieza(n, d["mallas"], (p.y, p.z, p.x), d["padre"], getattr(g, "NITIDEZ", {}).get(n, 1.0))
    for n, (p, pa) in F.MARCAS.items(): T.vacio(n, (p.y * 1000, p.z * 1000, p.x * 1000), pa)
    usados = {m.name for o in T.PIEZAS.values() for m in o.data.materials}
    for n in list(T._MATS):
        if n not in usados: bpy.data.materials.remove(T._MATS.pop(n))
    T.preparar()


import bpy
def posar(lista):
    """Pone las piezas en una pose, con sus hijos detrás."""
    mov = {}
    for s in lista:
        n, t = s.split(":")
        if t == "no":
            for k, o in T.PIEZAS.items(): o.hide_render = o.hide_render or k == n or o["padre"] == n
        else: mov[n] = [float(q) for q in t.split(",")]
    base = {k: o.location.copy() for k, o in T.PIEZAS.items()}
    def mundo(k):
        o = T.PIEZAS[k]; pa = o["padre"]; df, dy, dx, gx, gf = mov.get(k, (0,) * 5)
        L = Matrix.Translation(base[k] - (base[pa] if pa else Vector()) + T.V(df, dy, dx)) @ Matrix.Rotation(math.radians(gx), 4, "X") @ Matrix.Rotation(math.radians(-gf), 4, "Y")
        return (mundo(pa) if pa else Matrix()) @ L
    for k, M in {k: mundo(k) for k in T.PIEZAS}.items(): T.PIEZAS[k].matrix_world = M


VIS = {"lado": dict(ojo=(330, 0, 2500), mira=(330, 0, 0), orto=1290, tam=(2000, 520)), "izq": dict(ojo=(330, 0, -2500), mira=(330, 0, 0), orto=1290, tam=(2000, 520)),
       "medio": dict(ojo=(130, 0, 1500), mira=(130, 0, 0), orto=400, tam=(1600, 800)), "medioi": dict(ojo=(130, 0, -1500), mira=(130, 0, 0), orto=400, tam=(1600, 800)),
       "culata": dict(ojo=(-140, 0, 1500), mira=(-140, -20, 0), orto=380, tam=(1600, 800)), "arriba": dict(ojo=(120, 1500, 1), mira=(120, 0, 0), orto=420, tam=(1600, 500)),
       "tres": dict(ojo=(-160, 330, 430), mira=(170, 20, 0), fov=38, tam=(1600, 950)), "tresi": dict(ojo=(-120, 280, -400), mira=(170, 20, 0), fov=38, tam=(1600, 950)),
       "delante": dict(ojo=(560, 200, 430), mira=(200, 20, 0), fov=40, tam=(1600, 950)), "punta": dict(ojo=(1080, 150, 200), mira=(850, 45, 0), fov=40, tam=(1600, 950)),
       "accion": dict(ojo=(0, 210, 150), mira=(140, 45, 0), fov=42, tam=(1600, 1000)), "abajo": dict(ojo=(40, -260, 270), mira=(110, 10, 0), fov=42, tam=(1600, 950)),
       "fp": dict(ojo=(-190, 190, -110), mira=(400, 25, 10), fov=55, tam=(1600, 900)), "mira": dict(ojo=(-190, 71.7, 0), mira=(900, 71, 0), fov=40, tam=(1600, 900)),
       "recamara": dict(ojo=(-60, 240, 60), mira=(130, 50, 0), fov=40, tam=(1600, 1000)), "icono": dict(ojo=(330, 0, 2500), mira=(330, -10, 0), orto=1100, tam=(900, 900), giro=-40, transparente=True, luces="icono")}


def fotos():
    posar(poses)
    suf = "_abierta" if any(not s.endswith(":no") for s in poses) else ""
    for v in vistas: T.foto(os.path.join(FOTOS, clave + "_" + v + suf + (".png" if v == "icono" else ".jpg")), muestras=int(os.environ.get('MUESTRAS', '16')), **VIS[v])


if modo == "salida":
    bpy.ops.wm.open_mainfile(filepath=BLEND); aparato()
    for o in bpy.data.objects:
        if o.type == "MESH" and "padre" in o: T.PIEZAS[o.name] = o
        elif o.type == "EMPTY" and "padre" in o: T.VACIOS[o.name] = o
    fotos()
else:
    construir()
    if modo == "fotos": T.armar_materiales(); fotos()
    else:
        T.desplegar(tam=4096, escala_mat={"hueco": .3, "acero_oscuro": .5}); T.hornear(clave, tam=4096, muestras=int(os.environ.get("MUESTRAS", "24")))
        T.material_horneado(clave); T.exportar(clave); T.exportar(clave + "_lejos", tope=3600)
        bpy.ops.wm.save_as_mainfile(filepath=BLEND, compress=True)
