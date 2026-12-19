# Herramientas comunes para construir a Guido en Blender por código.
# Mundo: mira a -Y, su izquierda = +X, pies en z = 0, metros.
import math

import bmesh
import bpy
from mathutils import Matrix, Vector

COLORES = {
    "piel": "#e2ac8c", "piel_sombra": "#c98f72", "barba_sombra": "#cf9a82", "labio": "#b8746a", "parpado": "#d09a7e",
    "pelo": "#3e2e27", "bigote": "#33211b", "ceja": "#33231d",
    "ojo_blanco": "#f2ece0", "iris": "#4a3426", "pupila": "#1a1412", "montura": "#2e2420",
    "remera": "#e6d9bf", "remera_sucia": "#cbbb9c", "estampa_rojo": "#a9473f", "estampa_osc": "#5e2a26",
    "estampa_texto": "#8e3c33", "estampa_metal": "#9b8c78",
    "short": "#4d4a3f", "short_osc": "#3b3930", "media": "#4f4a42", "zapa": "#857761", "zapa_osc": "#5a5044",
    "suela": "#5a5148", "cordon": "#a39578",
    "mochila": "#6f6442", "mochila_osc": "#544b33", "mochila_claro": "#7d7350", "correa": "#4a432f",
    "colchon": "#7a6e51", "hebilla": "#3a3530", "pin_azul": "#5e86a8", "pin_rojo": "#b2574c", "pin_verde": "#7d9a64",
    "reloj": "#2b2826", "reloj_pantalla": "#6f7d6a", "una": "#e9c1aa",
    "remera_mancha": "#cdb994", "short_claro": "#5f5a4a", "barro": "#4f4233", "mochila_sucia": "#4f4630",
}


def hex_a_rgb(h):
    h = h.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c]


def material(nombre):
    m = bpy.data.materials.get(nombre)
    if m:
        return m
    m = bpy.data.materials.new(nombre)
    m.use_nodes = True
    p = m.node_tree.nodes["Principled BSDF"]
    p.inputs["Base Color"].default_value = (*hex_a_rgb(COLORES[nombre]), 1)
    p.inputs["Roughness"].default_value = 0.85 if nombre not in ("montura", "ojo_blanco", "hebilla") else 0.45
    m.diffuse_color = (*hex_a_rgb(COLORES[nombre]), 1)
    return m


def limpiar():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def obj_de_bm(nombre, bm, mat=None, coleccion=None):
    me = bpy.data.meshes.new(nombre)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(nombre, me)
    (coleccion or bpy.context.scene.collection).objects.link(o)
    if mat:
        o.data.materials.append(material(mat))
    return o


def elipsoide(bm, centro, radios, seg=24, anillos=16, rot=None):
    """Suma un elipsoide al bmesh (esfera escalada, girada y movida)."""
    tmp = bmesh.new()
    bmesh.ops.create_uvsphere(tmp, u_segments=seg, v_segments=anillos, radius=1.0)
    m = Matrix.Translation(Vector(centro))
    if rot is not None:
        m = m @ rot.to_4x4()
    m = m @ Matrix.Diagonal((*radios, 1.0))
    bmesh.ops.transform(tmp, matrix=m, verts=tmp.verts)
    _sumar(bm, tmp)


def tubo(bm, puntos, radios, seg=16, tapas=True):
    """Tubo que sigue una lista de puntos con un radio (o (rx, rz)) por punto."""
    tmp = bmesh.new()
    import math
    anillos = []
    n = len(puntos)
    for i, p in enumerate(puntos):
        p = Vector(p)
        a = Vector(puntos[min(i + 1, n - 1)]) - Vector(puntos[max(i - 1, 0)])
        a.normalize()
        ref = Vector((0, 0, 1)) if abs(a.z) < 0.9 else Vector((0, 1, 0))
        u = a.cross(ref).normalized()
        v = a.cross(u).normalized()
        r = radios[i]
        rx, ry = (r, r) if not isinstance(r, (tuple, list)) else r
        anillo = []
        for k in range(seg):
            t = 2 * math.pi * k / seg
            anillo.append(tmp.verts.new(p + u * math.cos(t) * rx + v * math.sin(t) * ry))
        anillos.append(anillo)
    for i in range(n - 1):
        for k in range(seg):
            a0, a1 = anillos[i][k], anillos[i][(k + 1) % seg]
            b0, b1 = anillos[i + 1][k], anillos[i + 1][(k + 1) % seg]
            tmp.faces.new((a0, a1, b1, b0))
    if tapas:
        tmp.faces.new(list(reversed(anillos[0])))
        tmp.faces.new(anillos[-1])
    bmesh.ops.recalc_face_normals(tmp, faces=tmp.faces)
    _sumar(bm, tmp)


def caja(bm, centro, medidas, rot=None, bisel=0.0):
    tmp = bmesh.new()
    bmesh.ops.create_cube(tmp, size=1.0)
    if bisel > 0:
        bmesh.ops.bevel(tmp, geom=list(tmp.edges), offset=bisel / max(min(medidas), 1e-4), segments=2, affect="EDGES")
    m = Matrix.Translation(Vector(centro))
    if rot is not None:
        m = m @ rot.to_4x4()
    m = m @ Matrix.Diagonal((*medidas, 1.0))
    bmesh.ops.transform(tmp, matrix=m, verts=tmp.verts)
    _sumar(bm, tmp)


def _sumar(bm, tmp):
    me = bpy.data.meshes.new("_tmp")
    tmp.to_mesh(me)
    tmp.free()
    bm.from_mesh(me)
    bpy.data.meshes.remove(me)


def aplicar(o, tipo, **kw):
    m = o.modifiers.new(tipo, tipo)
    for k, v in kw.items():
        setattr(m, k, v)
    with bpy.context.temp_override(object=o, active_object=o, selected_objects=[o]):
        bpy.ops.object.modifier_apply(modifier=m.name)
    return o


def fundir(o, voxel=0.006, suave=6, factor=0.5):
    """Une todo lo que se toca (vóxeles) y alisa: aspecto de piel/plastilina."""
    aplicar(o, "REMESH", mode="VOXEL", voxel_size=voxel, use_smooth_shade=True)
    if suave:
        aplicar(o, "LAPLACIANSMOOTH", iterations=suave, lambda_factor=factor, use_volume_preserve=True)
    for p in o.data.polygons:
        p.use_smooth = True
    return o


def suavizar_sombreado(o):
    for p in o.data.polygons:
        p.use_smooth = True


# --- piezas que se apoyan sobre otra malla (rayos) ---
from mathutils.bvhtree import BVHTree  # noqa: E402


def arbol(o):
    dg = bpy.context.evaluated_depsgraph_get()
    return BVHTree.FromObject(o.evaluated_get(dg), dg)


def rayo(bvh, origen, dir_):
    hit = bvh.ray_cast(Vector(origen), Vector(dir_).normalized())
    return (None, None) if hit[0] is None else (hit[0], hit[1])


def arbol_union(objs):
    bm = bmesh.new()
    dg = bpy.context.evaluated_depsgraph_get()
    for o in objs:
        me = o.evaluated_get(dg).to_mesh()
        tmp = bmesh.new()
        tmp.from_mesh(me)
        tmp.transform(o.matrix_world)
        me2 = bpy.data.meshes.new("_u")
        tmp.to_mesh(me2)
        tmp.free()
        bm.from_mesh(me2)
        bpy.data.meshes.remove(me2)
        o.evaluated_get(dg).to_mesh_clear()
    t = BVHTree.FromBMesh(bm)
    bm.free()
    return t


def parche(bvh, nombre, mat, col, origen_uv, dir_, inflar, nu=18, nv=14, grosor=0.008, extra=0.003):
    """Pieza de tela pegada a la superficie: rejilla de rayos; inflar(u, v) la abulta (u, v en 0..1)."""
    bm = bmesh.new()
    vs = []
    for j in range(nv + 1):
        fila = []
        for i in range(nu + 1):
            u, v = i / nu, j / nv
            p, nrm = rayo(bvh, origen_uv(u, v), dir_)
            if p is None:
                fila.append(None)
                continue
            fila.append(bm.verts.new(p + nrm * (extra + inflar(u, v))))
        vs.append(fila)
    for j in range(nv):
        for i in range(nu):
            q = (vs[j][i], vs[j][i + 1], vs[j + 1][i + 1], vs[j + 1][i])
            if all(q):
                bm.faces.new(q)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = obj_de_bm(nombre, bm, mat, col)
    aplicar(o, "SOLIDIFY", thickness=grosor, offset=0 if grosor < 0 else -1, use_even_offset=True)
    aplicar(o, "SUBSURF", levels=1)
    suavizar_sombreado(o)
    return o


def cinta(bm, pts, nrms, ancho, grosor):
    """Cinta chata que sigue puntos de una superficie (ancho de costado, grosor según la normal; números o listas)."""
    n = len(pts)
    ancho = ancho if isinstance(ancho, (list, tuple)) else [ancho] * n
    grosor = grosor if isinstance(grosor, (list, tuple)) else [grosor] * n
    caras = []
    for i in range(n):
        t = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        nr = nrms[i].normalized()
        lado = t.cross(nr).normalized()
        caras.append([bm.verts.new(pts[i] + lado * sx * ancho[i] / 2 + nr * sy * grosor[i] / 2)
                      for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    for i in range(n - 1):
        for k in range(4):
            bm.faces.new((caras[i][k], caras[i][(k + 1) % 4], caras[i + 1][(k + 1) % 4], caras[i + 1][k]))
    bm.faces.new(list(reversed(caras[0])))
    bm.faces.new(caras[-1])


def bulto(u, v, alto, borde=0.18):
    """Almohadón: 0 en el borde, alto en el medio, con la forma redonda de un bolsillo lleno."""
    fu = min(1.0, min(u, 1 - u) / borde)
    fv = min(1.0, min(v, 1 - v) / borde)
    return alto * math.sin(fu * math.pi / 2) * math.sin(fv * math.pi / 2)




# --- suciedad y desgaste pintados por vértice (pasan a Godot como COLOR_0) ---
from mathutils import noise as _ruido  # noqa: E402


def ruido(p, escala, octavas=4):
    """Ruido suave entre 0 y 1."""
    return max(0.0, min(1.0, 0.5 + 0.5 * _ruido.fractal(Vector(p) * escala, 0.55, 2.0, octavas)))


def material_vc(nombre, rugosidad=0.88):
    m = bpy.data.materials.get(nombre + "_vc")
    if m:
        return m
    m = bpy.data.materials.new(nombre + "_vc")
    m.use_nodes = True
    nt = m.node_tree
    p = nt.nodes["Principled BSDF"]
    vc = nt.nodes.new("ShaderNodeVertexColor")
    vc.layer_name = "Color"
    nt.links.new(vc.outputs["Color"], p.inputs["Base Color"])
    p.inputs["Roughness"].default_value = rugosidad
    return m


def ensuciar(o, base, sucio, cantidad, claro=None, gastado=None):
    """Pinta cada vértice: base -> sucio según cantidad(p, normal) (0..1); opcional: claro según gastado(p, n)."""
    me = o.data
    me.calc_normals_split() if hasattr(me, "calc_normals_split") else None
    attr = me.color_attributes.get("Color") or me.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
    me.color_attributes.active_color = attr
    b, s = Vector(hex_a_rgb(COLORES[base])), Vector(hex_a_rgb(COLORES[sucio]))
    c_cl = Vector(hex_a_rgb(COLORES[claro])) if claro else None
    for v in me.vertices:
        p = o.matrix_world @ v.co
        a = max(0.0, min(1.0, cantidad(p, v.normal)))
        col = b.lerp(s, a)
        if claro and gastado:
            col = col.lerp(c_cl, max(0.0, min(1.0, gastado(p, v.normal))))
        attr.data[v.index].color = (*col, 1.0)
    me.materials.clear()
    me.materials.append(material_vc(base))
