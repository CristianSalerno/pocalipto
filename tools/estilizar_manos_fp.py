"""Genera solo las mallas de piel para la variante de Guido.

Desde la raíz: blender -b --python tools/estilizar_manos_fp.py
Los originales no se modifican. Las mallas nuevas se intercambian por nombre
en Godot; las poses, las transformaciones y el resto de los objetos se conservan.
"""
from pathlib import Path
import bpy
from mathutils import Matrix

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets" / "personaje"

def color_lineal(hex_rgb):
    canales = (int(hex_rgb[i:i + 2], 16) / 255 for i in (0, 2, 4))
    return (*(x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in canales), 1.0)

bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
piel = bpy.data.materials.new("PielCaricatura")
piel.use_nodes = True
bsdf = piel.node_tree.nodes.get("Principled BSDF")
bsdf.inputs["Base Color"].default_value = color_lineal("dba178")
bsdf.inputs["Roughness"].default_value = .86
bsdf.inputs["Specular IOR Level"].default_value = .19

mallas = []
for archivo, objetivo in (("brazos_fp.glb", 540), ("manos_fp.glb", 1050)):
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(ASSETS / archivo))
    nuevos = set(bpy.data.objects) - antes
    for original in sorted(nuevos, key=lambda o: o.name):
        if original.type != "MESH" or not any(m and m.name.split(".")[0] == "Piel" for m in original.data.materials):
            continue
        nombre = original.name
        original.name = "__original_" + nombre
        malla = bpy.data.objects.new(nombre, original.data.copy())
        bpy.context.collection.objects.link(malla)
        malla.matrix_basis = Matrix.Identity(4)
        bpy.ops.object.select_all(action="DESELECT")
        malla.select_set(True)
        bpy.context.view_layer.objects.active = malla
        # Simplificar el volumen sin modificar el agarre ni los puntos de contacto.
        d = malla.modifiers.new("Caras amplias", "DECIMATE")
        d.ratio = min(1.0, objetivo / len(malla.data.polygons))
        bpy.ops.object.modifier_apply(modifier=d.name)
        for poligono in malla.data.polygons:
            poligono.use_smooth = False
            poligono.material_index = 0
        malla.data.materials.clear()
        malla.data.materials.append(piel)
        for atributo in list(malla.data.color_attributes):
            malla.data.color_attributes.remove(atributo)
        mallas.append(malla)
    for o in nuevos:
        bpy.data.objects.remove(o, do_unlink=True)

assert len(mallas) == 10, [o.name for o in mallas]
bpy.ops.object.select_all(action="DESELECT")
for m in mallas:
    m.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(ASSETS / "manos_caricatura.glb"), export_format="GLB",
                          use_selection=True, export_materials="EXPORT", export_texcoords=False, export_tangents=False)
