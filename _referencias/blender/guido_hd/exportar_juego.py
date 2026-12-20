# Exporta Guido (rondas de fidelidad) para el juego:
#   blender -b trabajo/guido.blend --python exportar_juego.py -- <repo del juego>
# 1) alivia las mallas (de ~1 millón a ~45 mil triángulos), 2) las junta en partes que se prenden y apagan
# (Gafas, Bigote, Mochila, Estampa...), 3) gira y escala al tamaño del juego (frente = -Z en Godot,
# cadera a 0,95 m), 4) arma un esqueleto con los MISMOS nombres que las articulaciones del juego
# (Cadera, Tronco, Pecho, Cabeza, Muslo/Rodilla/Hombro/Codo Izq/Der) y reparte el peso de cada vértice,
# 4b) agrega las complexiones Delgado y Fuerte como formas (formas.py),
# 5) guarda assets/personaje/guido_hd/guido_hd.glb y scripts/3d/guido_hd_datos.gd (posición de cada hueso).
import json
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

REPO = sys.argv[sys.argv.index("--") + 1]
ESCALA = 1.08            # cadera de Guido (0,88 m) -> 0,95 m, la altura de la cadera del juego
M = Matrix.Scale(ESCALA, 4) @ Matrix.Rotation(math.pi, 4, "Z")   # mira a +Y en Blender = -Z en Godot

# --- 1) triángulos por pieza (los que no figuran: como mucho 400) ---
OBJETIVO = {"pelo": 7000, "piel": 9000, "remera": 6000, "zapatillas": 2200, "cabeza": 5500, "short": 4000,
            "punteras": 700, "mochila": 2600, "bigote": 1600, "suelas": 700, "estampa": 1800, "orejas": 700}

# --- 2) partes del juego ---
PARTES = {
    "Cuerpo": ["piel", "unas_izq", "unas_der"],
    "Cara": ["cabeza", "orejas", "orejas_hueco", "ojo_blanco", "iris", "pupila", "brillo_ojo", "parpado", "ceja"],
    "Pelo": ["pelo"],
    "Bigote": ["bigote"],
    "Gafas": ["anteojos"],
    "Remera": ["remera"],
    "Estampa": ["estampa"],
    "Short": ["short", "bolsillo_cargo", "bolsillo_atras_", "tapa_cargo", "tapa_atras", "cordon_short"],
    "Zapatillas": ["medias", "zapatillas", "suelas", "punteras", "lengueta", "cuello_zapa", "cordones", "franjas"],
    "Reloj": ["reloj"],
    "Mochila": ["mochila", "bolsillo_atras", "bolsillo_arriba", "bolsillo_costado", "tapa_bolsillo", "tapa_arriba",
                "pin_", "colchoneta", "tiras", "hebillas"],
}


def parte_de(nombre):
    base = nombre.split(".")[0]
    mejor = None
    for parte, prefijos in PARTES.items():
        for p in prefijos:
            if base == p or base.startswith(p):
                if mejor is None or len(p) > mejor[1]:
                    mejor = (parte, len(p))
    return mejor[0] if mejor else None


def G(v):
    """Blender (ya girado y escalado) -> coordenadas de Godot."""
    return [round(v.x, 4), round(v.z, 4), round(-v.y, 4)]


def tris(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)


# --- articulaciones del modelo (medidas en cuerpo.py, antes de girar/escalar) ---
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cuerpo as K  # noqa: E402


def T(v):
    return (M @ Vector(v).to_4d()).to_3d()


# lado del juego: Izq = -X en Godot = su izquierda. Su izquierda en cuerpo.py es +X; al girar 180° queda en -X.
J = {}
J["Cadera"] = Vector((0, 0, 0.95))
J["Tronco"] = Vector((0, 0, 0.97))
J["Pecho"] = Vector((0, 0, 1.19))
J["Cabeza"] = T((0, 0.0, 1.45))
for lado, s in (("Izq", 1), ("Der", -1)):
    J["Muslo" + lado] = T(K.espejar(K.CADERA, s))
    J["Rodilla" + lado] = T(K.espejar(K.RODILLA, s))
    J["Hombro" + lado] = T(K.espejar(K.HOMBRO, s))
    J["Codo" + lado] = T(K.espejar(K.CODO, s))
MUNECA = {lado: T(K.espejar(K.MUNECA, s)) for lado, s in (("Izq", 1), ("Der", -1))}
TOBILLO = {lado: T(K.espejar(K.TOBILLO, s)) for lado, s in (("Izq", 1), ("Der", -1))}
PADRE = {"Cadera": None, "Tronco": "Cadera", "Pecho": "Tronco", "Cabeza": "Pecho",
         "MusloIzq": "Cadera", "RodillaIzq": "MusloIzq", "MusloDer": "Cadera", "RodillaDer": "MusloDer",
         "HombroIzq": "Pecho", "CodoIzq": "HombroIzq", "HombroDer": "Pecho", "CodoDer": "HombroDer"}

# Segmentos para repartir el peso: (desde, hasta, grosor típico)
SEG = {
    "Cadera": (Vector((0, 0, 0.86)), Vector((0, 0, 1.0)), 0.24),
    "Tronco": (Vector((0, 0, 1.0)), Vector((0, 0, 1.22)), 0.28),
    "Pecho": (Vector((0, 0, 1.22)), Vector((0, 0, 1.55)), 0.24),
    "Cabeza": (Vector((0, 0, 1.55)), Vector((0, 0, 1.9)), 0.12),
}
for lado in ("Izq", "Der"):
    mano = MUNECA[lado] + (MUNECA[lado] - J["Codo" + lado]).normalized() * 0.17
    SEG["Muslo" + lado] = (J["Muslo" + lado], J["Rodilla" + lado], 0.13)
    SEG["Rodilla" + lado] = (J["Rodilla" + lado], TOBILLO[lado] + Vector((0, 0, -0.12)), 0.085)
    SEG["Hombro" + lado] = (J["Hombro" + lado], J["Codo" + lado], 0.085)
    SEG["Codo" + lado] = (J["Codo" + lado], mano, 0.075)

AMBOS = lambda b: [b + "Izq", b + "Der"]  # noqa: E731
CANDIDATOS = {
    "Cuerpo": AMBOS("Muslo") + AMBOS("Rodilla") + AMBOS("Hombro") + AMBOS("Codo"),
    "Cara": ["Cabeza"], "Pelo": ["Cabeza"], "Bigote": ["Cabeza"], "Gafas": ["Cabeza"],
    "Remera": ["Cadera", "Tronco", "Pecho"] + AMBOS("Hombro"),
    "Estampa": ["Cadera", "Tronco", "Pecho"],
    "Short": ["Cadera", "Tronco"] + AMBOS("Muslo"),
    "Zapatillas": AMBOS("Rodilla"),
    "Reloj": AMBOS("Codo"),
    "Mochila": ["Pecho"],
}


def dist_seg(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / ab.length_squared))
    return (p - (a + ab * t)).length


def pesos(p, candidatos):
    # el short y la piel de las piernas: de la entrepierna para abajo, solo la pierna (si no, la piel asoma)
    piernas = [h for h in candidatos if h.startswith(("Muslo", "Rodilla"))]
    if piernas and p.z < 0.8 and any(h in candidatos for h in ("Cadera", "Tronco")):
        candidatos = piernas
    # la mano cuelga al lado del muslo: cada vértice es o de brazo o de pierna, nunca de los dos
    brazos = [h for h in candidatos if h.startswith(("Hombro", "Codo"))]
    piernas = [h for h in candidatos if h.startswith(("Muslo", "Rodilla"))]
    if brazos and piernas:
        cerca = lambda hs: min(dist_seg(p, SEG[h][0], SEG[h][1]) / SEG[h][2] for h in hs)  # noqa: E731
        quitar = piernas if cerca(brazos) < cerca(piernas) else brazos
        candidatos = [h for h in candidatos if h not in quitar]
    w = {}
    for h in candidatos:
        a, b, r = SEG[h]
        d = max(dist_seg(p, a, b), 1e-4) / r
        w[h] = d ** -6
    tot = sum(w.values())
    w = {h: v / tot for h, v in w.items()}
    w = dict(sorted(w.items(), key=lambda kv: -kv[1])[:4])
    w = {h: v for h, v in w.items() if v > 0.02}
    tot = sum(w.values())
    return {h: v / tot for h, v in w.items()}


def separar_manos_del_muslo(o):
    """Al fundir la piel, la punta de los dedos quedó pegada al muslo donde se tocan: se cortan esas
    caras-puente (si no, al levantar el brazo se estira un hilo de piel hasta la pierna)."""
    manos = manos_por_conexion(o)
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bm.verts.ensure_lookup_table()
    def de_pierna(v):
        return v.co.z < MUNECA["Der"].z
    puente = [e for e in bm.edges
              if (e.verts[0].index in manos) != (e.verts[1].index in manos)
              and de_pierna(e.verts[1] if e.verts[0].index in manos else e.verts[0])]
    bmesh.ops.delete(bm, geom=puente, context="EDGES")
    print("BORDES PUENTE mano-muslo borrados:", len(puente))
    # los pedacitos que quedaron sueltos (restos de la unión) se van
    bm.verts.ensure_lookup_table()
    visto, sueltos = set(), []
    for v0 in bm.verts:
        if v0.index in visto:
            continue
        isla, pila = [v0], [v0]
        visto.add(v0.index)
        while pila:
            v = pila.pop()
            for e in v.link_edges:
                w = e.other_vert(v)
                if w.index not in visto:
                    visto.add(w.index)
                    isla.append(w)
                    pila.append(w)
        if len(isla) < 60:
            sueltos += isla
    bmesh.ops.delete(bm, geom=sueltos, context="VERTS")
    print("PEDACITOS SUELTOS borrados:", len(sueltos), "vértices")
    bm.to_mesh(o.data)
    bm.free()


def quitar_piel_tapada(o):
    """La piel del muslo y la cadera que queda tapada por el short (y la remera) se borra: con la pierna
    adelante se mueve distinto que la tela y la atravesaba (manchas de piel en el short al caminar).
    Se deja un poco por encima del borde del short, para que mirando por la pernera se vea pierna."""
    manos = manos_por_conexion(o)
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bm.verts.ensure_lookup_table()
    brazo = {lado: (J["Hombro" + lado], MUNECA[lado]) for lado in ("Izq", "Der")}
    fuera = [v for v in bm.verts
             if 0.64 < v.co.z < 1.02 and v.index not in manos
             and min(dist_seg(v.co, *brazo[l]) for l in brazo) > 0.1]
    bmesh.ops.delete(bm, geom=fuera, context="VERTS")
    print("PIEL TAPADA borrada:", len(fuera), "vértices")
    bm.to_mesh(o.data)
    bm.free()


def manos_por_conexion(o):
    """Vértices de cada mano (van 100% al antebrazo): los que están cerca de la mano Y unidos a la muñeca
    por la malla. Así la punta de un dedo que en reposo roza el muslo no se queda pegada a la pierna."""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bm.verts.ensure_lookup_table()
    res = {}
    for lado in ("Izq", "Der"):
        mu = MUNECA[lado]
        eje = (mu - J["Codo" + lado]).normalized()
        fin = mu + eje * 0.2
        zona = {v.index for v in bm.verts if dist_seg(v.co, mu - eje * 0.02, fin) < 0.11}
        semilla = min(zona, key=lambda i: (bm.verts[i].co - mu).length)
        visto, pila = {semilla}, [semilla]
        while pila:
            v = bm.verts[pila.pop()]
            for e in v.link_edges:
                w = e.other_vert(v).index
                if w in zona and w not in visto:
                    visto.add(w)
                    pila.append(w)
        print("MANO", lado, len(visto), "de", len(zona), "vértices cerca")
        for i in visto:
            res[i] = "Codo" + lado
    bm.free()
    return res


def main():
    # 1) aliviar
    for o in list(bpy.data.objects):
        if o.type != "MESH":
            continue
        if parte_de(o.name) is None:
            print("SIN PARTE (se descarta):", o.name)
            bpy.data.objects.remove(o)
            continue
        t, obj = tris(o), OBJETIVO.get(o.name.split(".")[0], 400)
        if t > obj:
            m = o.modifiers.new("aliviar", "DECIMATE")
            m.ratio = obj / t
            with bpy.context.temp_override(object=o, active_object=o, selected_objects=[o]):
                bpy.ops.object.modifier_apply(modifier=m.name)
        # girar y escalar a la medida del juego
        o.data.transform(M @ o.matrix_world)
        o.matrix_world = Matrix()
    # 2) juntar por partes
    grupos = {}
    for o in bpy.data.objects:
        if o.type == "MESH":
            grupos.setdefault(parte_de(o.name), []).append(o)
    partes = {}
    for parte, objs in grupos.items():
        base = objs[0]
        if len(objs) > 1:
            with bpy.context.temp_override(object=base, active_object=base, selected_objects=objs,
                                           selected_editable_objects=objs):
                bpy.ops.object.join()
        base.name = parte
        base.data.name = parte
        ca = base.data.color_attributes
        if ca.get("Color") is not None:   # que se exporte la suciedad pintada (al juntar puede quedar otra activa)
            ca.active_color = ca["Color"]
            ca.render_color_index = ca.find("Color")
            for v_col in ca["Color"].data:   # las piezas que no tenían color quedan en negro: que sean neutras
                pass
        partes[parte] = base
    # 3) esqueleto: huesos verticales (así en Godot quedan sin giro de reposo)
    arm_d = bpy.data.armatures.new("Esqueleto")
    arm = bpy.data.objects.new("Guido", arm_d)
    bpy.context.scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    for h in PADRE:
        b = arm_d.edit_bones.new(h)
        b.head = J[h]
        b.tail = J[h] + Vector((0, 0, 0.08))
        b.roll = 0.0
    for h, p in PADRE.items():
        if p:
            arm_d.edit_bones[h].parent = arm_d.edit_bones[p]
            arm_d.edit_bones[h].use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    # 4) pesos
    separar_manos_del_muslo(partes["Cuerpo"])
    quitar_piel_tapada(partes["Cuerpo"])
    manos = manos_por_conexion(partes["Cuerpo"])
    for parte, o in partes.items():
        cand = CANDIDATOS[parte]
        grupos_v = {h: o.vertex_groups.new(name=h) for h in cand}
        for v in o.data.vertices:
            if parte == "Cuerpo" and v.index in manos:
                grupos_v[manos[v.index]].add([v.index], 1.0, "REPLACE")
                continue
            c = cand
            if parte == "Cuerpo" and v.co.z < MUNECA["Der"].z:   # más abajo que la muñeca y no es mano: pierna
                c = AMBOS("Muslo") + AMBOS("Rodilla")
            for h, w in pesos(v.co, c).items():
                grupos_v[h].add([v.index], w, "REPLACE")
        mod = o.modifiers.new("Esqueleto", "ARMATURE")
        mod.object = arm
        o.parent = arm
        print("PARTE", parte, tris(o), "triángulos")
    # 4b) complexiones (Delgado, Fuerte) como formas que el juego mezcla
    import formas
    formas.aplicar(partes, J, MUNECA, TOBILLO)
    for o in partes.values():   # Godot pide UV para las tangentes de las formas: las piezas sin textura llevan una vacía
        if not o.data.uv_layers:
            o.data.uv_layers.new(name="UV")
    total = sum(tris(o) for o in partes.values())
    print("TOTAL", total)
    # 5) exportar
    destino = os.path.join(REPO, "assets", "personaje", "guido_hd")
    os.makedirs(destino, exist_ok=True)
    kw = dict(filepath=os.path.join(destino, "guido_hd.glb"), export_format="GLB", use_selection=False,
              export_skins=True, export_animations=False, export_yup=True, export_apply=False)
    try:
        bpy.ops.export_scene.gltf(**kw, export_vertex_color="ACTIVE")
    except TypeError:
        bpy.ops.export_scene.gltf(**kw)
    agarre = MUNECA["Der"] + (MUNECA["Der"] - J["CodoDer"]).normalized() * 0.075
    datos = {"ARTICULACIONES": {h: G(J[h]) for h in PADRE}, "AGARRE_DER": G(agarre), "TRIANGULOS": total}
    with open(os.path.join(REPO, "scripts", "3d", "guido_hd_datos.gd"), "w") as f:
        f.write("extends RefCounted\n")
        f.write("## GENERADO por _referencias/blender/guido_hd/exportar_juego.py: no tocar a mano.\n")
        f.write("## Dónde está cada articulación del Guido nuevo (coordenadas del muñeco, metros; frente = -Z).\n\n")
        f.write("const ARTICULACIONES := {\n")
        for h, p in datos["ARTICULACIONES"].items():
            f.write(f'\t"{h}": Vector3({p[0]}, {p[1]}, {p[2]}),\n')
        f.write("}\n")
        f.write("const PADRES := {\n")
        for h, p in PADRE.items():
            f.write(f'\t"{h}": "{p or ""}",\n')
        f.write("}\n")
        a = datos["AGARRE_DER"]
        f.write(f"## Donde agarra la mano derecha (pistola, pala)\nconst AGARRE_DER := Vector3({a[0]}, {a[1]}, {a[2]})\n")
        f.write(f"const TRIANGULOS := {total}\n")
    print(json.dumps(datos))


main()
