# Découpe assets/carmesh/carmesh_ext.fbx (45 Mo, trop gros pour un envoi Open Cloud de 20 Mo)
# en un FBX par zone : assets/carmesh/ext_zone_<N>.fbx. Aucune géométrie n'est recalculée :
# le fichier est relu avec les réglages d'axes de l'export puis réécrit avec le même appel,
# donc les maillages arrivent dans Roblox exactement comme ceux de carmesh_ext.fbx.
# Lancer : blender -b --python blender/split_ext.py
import os
import re

import bpy

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "assets", "carmesh", "carmesh_ext.fbx")
ROSTER = os.path.join(ROOT, "src", "shared", "Config", "CarRosterExt.luau")


def zones():
    out = {}
    with open(ROSTER, encoding="utf-8") as f:
        for m in re.finditer(r'\{ "([a-z0-9_]+)", "[^"]*", "[A-Za-z]+", (\d+),', f.read()):
            out.setdefault(int(m.group(2)), []).append(m.group(1))
    return out


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=SRC, axis_forward="-Z", axis_up="Y", global_scale=1.0)
objs = {ob.name: ob for ob in bpy.data.objects}
for z, ids in sorted(zones().items()):
    bpy.ops.object.select_all(action="DESELECT")
    n = 0
    for cid in ids:
        emp = objs[cid]
        emp.select_set(True)
        for ch in emp.children:
            ch.select_set(True)
            n += 1
    path = os.path.join(ROOT, "assets", "carmesh", "ext_zone_%d.fbx" % z)
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, object_types={"MESH", "EMPTY"},
                             global_scale=1.0, apply_unit_scale=True, apply_scale_options="FBX_SCALE_UNITS",
                             axis_forward="-Z", axis_up="Y", bake_space_transform=True, use_mesh_modifiers=True,
                             mesh_smooth_type="FACE", use_triangles=True, colors_type="NONE", add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", embed_textures=False)
    print("ZONE", z, len(ids), "voitures", n, "pièces", os.path.getsize(path) // 1024, "Ko")

# contrôle : boîte de sand_scooter après relecture (doit valoir x 6.2, y 11.227, z 6.459)
lo = [1e9] * 3
hi = [-1e9] * 3
for ch in objs["sand_scooter"].children:
    for v in ch.bound_box:
        w = ch.matrix_world @ __import__("mathutils").Vector(v)
        for i in range(3):
            lo[i], hi[i] = min(lo[i], w[i]), max(hi[i], w[i])
print("CHECK sand_scooter", [round(hi[i] - lo[i], 3) for i in range(3)], "min z", round(lo[2], 3))
