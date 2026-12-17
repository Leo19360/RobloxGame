# Throw the Car - planche des accessoires assemblés d'une zone (les pièces « Nom__partie » réunies).
#   blender -b assets/kits/scenekit_z4.blend --python blender/scenekit_preview.py -- --zone=4
# Sortie : assets/renders/scenekit_z<N>_props.png
import bpy, json, math, os, sys

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ZONE = next((int(a.split("=")[1]) for a in ARGS if a.startswith("--zone=")), 0)
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
meta = json.load(open(os.path.join(ROOT, "assets", "kits", "scenekit_z%d_meta.json" % ZONE), encoding="utf-8"))
sc = bpy.context.scene
props = {}
for ob in sc.objects:
    if ob.type != "MESH" or ob.name not in meta:
        continue
    m = meta[ob.name]
    mat = bpy.data.materials.new(ob.name + "_m")
    mat.use_nodes = True
    bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    col = [(c / 255) ** 2.2 for c in m["color"]] + [1]
    bsdf.inputs["Base Color"].default_value = col
    bsdf.inputs["Roughness"].default_value = 0.7
    if m["mat"] == "neon":
        bsdf.inputs["Emission Color"].default_value = col
        bsdf.inputs["Emission Strength"].default_value = 1.1
    ob.data.materials.clear()
    ob.data.materials.append(mat)
    props.setdefault(ob.name.split("__")[0], []).append(ob)

names = list(props)
boxes = {}
for n in names:
    lo = [1e9] * 3
    hi = [-1e9] * 3
    for ob in props[n]:
        for v in ob.data.vertices:
            for k in range(3):
                lo[k] = min(lo[k], v.co[k])
                hi[k] = max(hi[k], v.co[k])
    boxes[n] = (lo, hi)
cols = 7
cell = 15.0
for i, n in enumerate(names):
    lo, hi = boxes[n]
    big = max(hi[k] - lo[k] for k in range(3))
    s = min(1.0, 12.0 / big) if big > 0 else 1
    if big < 3:
        s = 3.0 / big
    for ob in props[n]:
        ob.scale = (s, s, s)
        ob.location = ((i % cols) * cell - (hi[0] + lo[0]) / 2 * s, -(i // cols) * cell * 1.15 - (hi[1] + lo[1]) / 2 * s, -lo[2] * s)
rows = (len(names) + cols - 1) // cols
W, H = cols * cell, rows * cell * 1.15 * math.cos(math.radians(50)) + 12
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
sc.collection.objects.link(cam)
cam.data.type = "ORTHO"
res_x = 2400
res_y = int(res_x * H / W)
cam.data.ortho_scale = max(W, H) * 1.04
cx = (cols - 1) * cell / 2
cy = -(rows - 1) * cell * 1.15 / 2
tilt = math.radians(50)
cam.location = (cx, cy - 150 * math.sin(tilt), 150 * math.cos(tilt) + 4)
cam.rotation_euler = (tilt, 0, 0)
cam.data.clip_end = 600
sc.camera = cam
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
sun.data.energy = 3.2
sun.rotation_euler = (math.radians(50), math.radians(10), math.radians(-35))
sc.collection.objects.link(sun)
world = bpy.data.worlds.new("W")
world.use_nodes = True
bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs[0].default_value = (0.20, 0.23, 0.30, 1)
bg.inputs[1].default_value = 1.0
sc.world = world
try:
    sc.render.engine = "BLENDER_EEVEE"
except TypeError:
    pass
sc.render.resolution_x = res_x
sc.render.resolution_y = res_y
sc.render.filepath = os.path.join(ROOT, "assets", "renders", "scenekit_z%d_props.png" % ZONE)
bpy.ops.render.render(write_still=True)
print("PROPS", len(names), names)
