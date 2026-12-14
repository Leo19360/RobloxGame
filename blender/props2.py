# Hook RNG phase 1 - stylised low-poly environment kit (smooth, matches the cars2 style).
# Pieces with a "_Paint" mesh are tinted in Roblox (MeshPart.Color); every other mesh uses the
# palette texture. Origin = base centre, front = -Y (Roblox -Z). Export: assets/env2.fbx
import bpy, bmesh, json, math, os, random
from mathutils import Vector, Matrix, noise

OUT = r"D:\Claude_rblx\assets"
COLL = "HookRNG_env2"
PAL = [
    "5BC236", "7FDB4A", "3E9A2A", "7A4A26",   # 0 leaf, 1 leaf light, 2 leaf dark, 3 trunk
    "9A9AA6", "C8C8D2", "6E6E7A", "FFFFFF",   # 4 rock, 5 rock light, 6 rock dark, 7 white
    "2A2A30", "FFD54A", "E23B3B", "42E8FF",   # 8 dark metal, 9 gold, 10 red, 11 glow cyan
    "A86C3C", "7E4E2A", "FF8AC8", "B07CFF",   # 12 dirt, 13 dirt dark, 14 pink, 15 purple
]
COLS = 16
SW = 8


def palette():
    name = "HookRNG_env2_palette"
    img = bpy.data.images.get(name)
    if img: bpy.data.images.remove(img)
    img = bpy.data.images.new(name, SW * COLS, SW, alpha=False)
    px = []
    for y in range(SW):
        for x in range(SW * COLS):
            h = PAL[x // SW]
            px += [int(h[0:2], 16) / 255, int(h[2:4], 16) / 255, int(h[4:6], 16) / 255, 1.0]
    img.pixels = px
    img.filepath_raw = os.path.join(OUT, "env2_palette.png"); img.file_format = "PNG"; img.save()
    m = bpy.data.materials.get("HookRNG_env2") or bpy.data.materials.new("HookRNG_env2")
    m.use_nodes = True
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tex = next((n for n in nt.nodes if n.type == "TEX_IMAGE"), None) or nt.nodes.new("ShaderNodeTexImage")
    tex.image = img; tex.interpolation = "Closest"
    nt.links.new(tex.outputs[0], bsdf.inputs[0])
    paint = bpy.data.materials.get("HookRNG_env2_paint") or bpy.data.materials.new("HookRNG_env2_paint")
    return m, paint


class Mesh:
    def __init__(self):
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.new("UV")

    def add(self, bm, ci, flat=True):
        me = bpy.data.meshes.new("tmp"); bm.to_mesh(me); bm.free()
        start = len(self.bm.faces)
        self.bm.from_mesh(me); bpy.data.meshes.remove(me)
        self.bm.faces.ensure_lookup_table()
        u = (ci + 0.5) / COLS
        for i in range(start, len(self.bm.faces)):
            for l in self.bm.faces[i].loops:
                l[self.uv].uv = (u, 0.5)

    def box(self, c, s, ci, bevel=0.0, rot=None):
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0)
        for v in bm.verts:
            v.co = Vector((v.co.x * s[0], v.co.y * s[1], v.co.z * s[2]))
        if bevel:
            bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(bevel, min(s) * 0.3), segments=2, affect="EDGES", clamp_overlap=True)
        m = Matrix.Translation(c) @ (rot or Matrix.Identity(4))
        bmesh.ops.transform(bm, matrix=m, verts=bm.verts)
        self.add(bm, ci)

    def cyl(self, c, r1, r2, h, ci, seg=10, rot=None):
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r1, radius2=r2, depth=h)
        m = Matrix.Translation(c) @ (rot or Matrix.Identity(4)) @ Matrix.Translation((0, 0, 0))
        bmesh.ops.transform(bm, matrix=m, verts=bm.verts)
        self.add(bm, ci)

    def blob(self, c, r, ci, sub=2, jitter=0.12, seed=0, squash=1.0):
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1.0)
        rng = random.Random(seed)
        for v in bm.verts:
            d = 1 + rng.uniform(-jitter, jitter)
            v.co = Vector((c[0] + v.co.x * r[0] * d, c[1] + v.co.y * r[1] * d, c[2] + v.co.z * r[2] * d * squash))
        self.add(bm, ci)

    def finish(self, name, mat, coll, smooth_angle=35):
        me = bpy.data.meshes.new(name)
        self.bm.to_mesh(me); self.bm.free()
        me.materials.append(mat)
        for p in me.polygons:
            p.use_smooth = True
        try:
            me.set_sharp_from_angle(angle=math.radians(smooth_angle))
        except Exception:
            pass
        ob = bpy.data.objects.new(name, me); coll.objects.link(ob)
        return ob


# ---------------------------------------------------------------- pieces

def tree_round(m, seed):
    rng = random.Random(seed)
    m.cyl((0, 0, 3.5), 0.9, 0.6, 7, 3, 8)
    m.blob((0, 0, 9), (5, 5, 4), 0, 3, 0.1, seed)
    m.blob((2.5, 1.5, 11), (3, 3, 2.6), 1, 1, 0.12, seed + 1)
    m.blob((-2.4, -1.2, 8), (3, 3, 2.4), 2, 1, 0.12, seed + 2)


def tree_pine(m, seed):
    m.cyl((0, 0, 2), 0.7, 0.5, 4, 3, 8)
    for i, (r, z) in enumerate(((4.6, 5), (3.6, 8), (2.5, 10.8))):
        m.cyl((0, 0, z), r, 0.3, 4.2, 2 if i % 2 == 0 else 0, 9)


def tree_palm(m, seed):
    rng = random.Random(seed)
    for i in range(6):  # curved trunk segments
        m.cyl((i * 0.25, 0, 1 + i * 2), 0.75 - i * 0.05, 0.7 - i * 0.05, 2.1, 3 if i % 2 else 12, 8)
    top = Vector((1.5, 0, 12.5))
    for k in range(7):
        a = k / 7 * math.tau
        rot = Matrix.Rotation(a, 4, "Z") @ Matrix.Rotation(math.radians(-25), 4, "Y")
        m.box(top + (rot @ Vector((3, 0, 0, 1))).to_3d() - Vector((0, 0, 0.6)), (6, 1.6, 0.25), 0 if k % 2 else 2, 0, rot)
    m.blob(top, (1, 1, 0.8), 3, 1, 0.1, seed)


def tree_blossom(m, seed):
    m.cyl((0, 0, 3.5), 0.9, 0.6, 7, 3, 8)
    m.blob((0, 0, 9), (5, 5, 3.8), 14, 3, 0.1, seed)
    m.blob((2.2, -1.5, 10.6), (2.8, 2.8, 2.2), 7, 1, 0.12, seed + 1)


def bush(m, seed):
    m.blob((0, 0, 1.6), (2.6, 2.2, 1.8), 0, 3, 0.08, seed)
    m.blob((1.8, 0.8, 1.2), (1.6, 1.6, 1.3), 1, 1, 0.1, seed + 1)


def rock(m, seed):
    m.blob((0, 0, 1.0), (2.6, 2.0, 1.6), 4, 1, 0.25, seed)
    m.blob((1.6, 0.6, 0.6), (1.4, 1.2, 1.0), 5, 1, 0.25, seed + 1)


def lamp(m, seed):
    m.cyl((0, 0, 0.3), 0.9, 0.9, 0.6, 8, 10)
    m.cyl((0, 0, 7), 0.28, 0.22, 13.4, 8, 8)
    m.box((0.9, 0, 13.6), (2.4, 0.5, 0.4), 8, 0.08)
    m.box((1.9, 0, 13.2), (1.3, 1.1, 0.5), 8, 0.1)
    m.box((1.9, 0, 12.85), (1.1, 0.9, 0.2), 9, 0.05)


def barrier(m, seed):  # 8 studs long, white railing with red caps
    for x in (-3.8, 3.8):
        m.box((x, 0, 1.6), (0.5, 0.5, 3.2), 7, 0.08)
        m.box((x, 0, 3.3), (0.6, 0.6, 0.25), 10, 0.05)
    m.box((0, 0, 2.6), (7.6, 0.25, 0.5), 7, 0.08)
    m.box((0, 0, 1.3), (7.6, 0.25, 0.5), 10, 0.08)


def crystal(m, seed):
    rng = random.Random(seed)
    for k in range(5):
        a = k / 5 * math.tau + rng.uniform(-0.3, 0.3)
        h = rng.uniform(3, 7) if k else 9
        r = 0 if k == 0 else rng.uniform(1.2, 2.2)
        tilt = Matrix.Rotation(rng.uniform(0.15, 0.4) if k else 0, 4, Vector((-math.sin(a), math.cos(a), 0)))
        base = Vector((math.cos(a) * r, math.sin(a) * r, 0))
        m.cyl(base + (tilt @ Vector((0, 0, h * 0.4, 1))).to_3d(), 0.9 if k else 1.4, 0.9 if k else 1.4, h * 0.8, 15 if k % 2 else 11, 6, tilt)
        m.cyl(base + (tilt @ Vector((0, 0, h * 0.8 + 0.6, 1))).to_3d(), 0.9 if k else 1.4, 0.05, 1.2 + (0.5 if not k else 0), 15 if k % 2 else 11, 6, tilt)
    m.blob((0, 0, 0.2), (3, 3, 0.8), 6, 1, 0.2, seed)


def tires(m, seed):
    for i, (x, y) in enumerate(((0, 0), (2.3, 0.3), (1.1, 1.9))):
        for k in range(3 if i == 0 else 2):
            m.cyl((x, y, 0.45 + k * 0.9), 1.1, 1.1, 0.85, 8, 12)
            m.cyl((x, y, 0.45 + k * 0.9), 0.55, 0.55, 0.9, 10 if k % 2 else 7, 10)


def flag(m, seed):  # checkered racing flag on a pole
    m.cyl((0, 0, 5), 0.18, 0.15, 10, 8, 8)
    for i in range(4):
        for j in range(3):
            m.box((0.5 + i * 0.8, 0, 9.3 - j * 0.8), (0.8, 0.12, 0.8), 7 if (i + j) % 2 == 0 else 8, 0)


def cone(m, seed):
    m.box((0, 0, 0.1), (1.6, 1.6, 0.2), 10, 0.05)
    m.cyl((0, 0, 1.1), 0.7, 0.15, 1.9, 10, 10)
    m.cyl((0, 0, 1.2), 0.52, 0.42, 0.35, 7, 10)


def bench(m, seed):
    for x in (-1.8, 1.8):
        m.box((x, 0, 0.8), (0.3, 1.4, 1.6), 8, 0.05)
    m.box((0, 0, 1.6), (4.6, 1.5, 0.25), 12, 0.06)
    m.box((0, 0.7, 2.4), (4.6, 0.25, 1.1), 12, 0.06)


def fountain(m, seed):
    m.cyl((0, 0, 0.6), 6, 6.3, 1.2, 5, 16)
    m.cyl((0, 0, 1.15), 5.2, 5.2, 0.2, 11, 16)
    m.cyl((0, 0, 2.5), 0.9, 1.1, 3, 5, 10)
    m.cyl((0, 0, 4.1), 2.6, 1.0, 0.6, 9, 12)
    m.blob((0, 0, 5.2), (0.8, 0.8, 1.4), 11, 1, 0.05, seed)


def island(m, seed):
    """Floating island underside: unit size (1 x 1 footprint, 1 deep), top at z=0, scaled in Roblox."""
    rng = random.Random(seed)
    seg = 14
    rings = [(0.0, 1.0, 13), (-0.12, 1.0, 12), (-0.35, 0.82, 12), (-0.6, 0.55, 13), (-0.82, 0.28, 13), (-1.0, 0.05, 6)]
    bm = bmesh.new()
    vrings = []
    for z, r, ci in rings:
        ring = []
        for k in range(seg):
            a = k / seg * math.tau
            j = 1 + (rng.uniform(-0.12, 0.08) if 0 < z > -1 or z < 0 else 0)
            rr = r * (1 if z == 0 else j)
            # square-ish top so it fits rectangular floors
            sx = math.cos(a); sy = math.sin(a)
            n = max(abs(sx), abs(sy))
            k2 = 0.55 if z > -0.2 else 0.15
            sx = sx * (1 - k2) + sx / n * k2 if n else sx
            sy = sy * (1 - k2) + sy / n * k2 if n else sy
            ring.append(bm.verts.new((sx * rr * 0.5 * (1.0 if z == 0 else 1.0), sy * rr * 0.5, z + (rng.uniform(-0.04, 0.04) if z < 0 else 0))))
        vrings.append((ring, ci))
    faces = []
    for i in range(len(vrings) - 1):
        a, ca = vrings[i]; b, _ = vrings[i + 1]
        for k in range(seg):
            f = bm.faces.new([a[k], a[(k + 1) % seg], b[(k + 1) % seg], b[k]])
            faces.append((f, ca))
    top = bm.faces.new(list(reversed(vrings[0][0]))) if False else bm.faces.new(vrings[0][0])
    bot = bm.faces.new(list(reversed(vrings[-1][0])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    uv = bm.loops.layers.uv.new("UV")
    for f, ci in faces + [(top, 0), (bot, 13)]:
        for l in f.loops:
            l[uv].uv = ((ci + 0.5) / COLS, 0.5)
    me = bpy.data.meshes.new("tmp"); bm.to_mesh(me); bm.free()
    m.bm.from_mesh(me); bpy.data.meshes.remove(me)
    # from_mesh merges the UV layer by name: copy "UV" values onto our layer
    return


def arch_paint(m, seed):  # tinted per zone; 60 wide inside, 26 tall
    for s in (-1, 1):
        m.box((s * 32, 0, 13), (4.5, 4.5, 26), 0, 0.35)
        m.box((s * 32, 0, 1.0), (6, 6, 2), 0, 0.35)
    m.box((0, 0, 27.5), (70, 5, 4), 0, 0.4)
    m.box((0, 0, 31.5), (26, 3.5, 5), 0, 0.4)


def arch_trim(m, seed):
    for s in (-1, 1):
        m.box((s * 32, -2.3, 13), (0.6, 0.3, 22), 11, 0.05)
        m.box((s * 32, 2.3, 13), (0.6, 0.3, 22), 11, 0.05)
        m.box((s * 32, 0, 26.6), (5.2, 5.2, 0.6), 9, 0.1)
        m.blob((s * 32, 0, 35.0), (1.6, 1.6, 1.6), 9, 1, 0.0, seed)
        m.cyl((s * 32, 0, 33.0), 0.5, 0.5, 4, 9, 8)
    m.box((0, -2.6, 27.5), (68, 0.3, 0.5), 11, 0.05)
    m.box((0, -1.85, 31.5), (24, 0.3, 4.2), 8, 0.1)     # sign board (text added in Roblox)
    m.box((0, -1.8, 34.3), (26.5, 0.4, 0.4), 9, 0.05)


def building_paint(m, seed):  # 16 x 16 x 24, walls tinted
    m.box((0, 0, 12), (16, 16, 24), 0, 0.3)
    m.box((0, 0, 24.5), (17, 17, 1), 0, 0.2)


def building_trim(m, seed):
    for floor in range(4):
        z = 4 + floor * 5.4
        for i in range(3):
            x = -5 + i * 5
            for side in (-1, 1):
                m.box((x, side * 8.05, z), (3, 0.2, 3), 11 if (floor + i) % 3 else 9, 0.04)
                m.box((side * 8.05, x, z), (0.2, 3, 3), 11 if (floor + i) % 2 else 9, 0.04)
    m.box((0, -8.1, 1.8), (4, 0.3, 3.6), 8, 0.05)
    m.box((0, -8.6, 4.0), (5.5, 1.4, 0.3), 10, 0.05)
    m.box((4, 4, 25.6), (3, 3, 1.4), 6, 0.1)


PIECES = [
    ("TreeRound", tree_round, 1), ("TreeRound2", tree_round, 5), ("TreePine", tree_pine, 2),
    ("TreePalm", tree_palm, 3), ("TreeBlossom", tree_blossom, 4), ("Bush", bush, 6), ("Rock", rock, 7),
    ("Lamp", lamp, 0), ("Barrier", barrier, 0), ("Crystal", crystal, 9), ("Tires", tires, 0),
    ("Flag", flag, 0), ("Cone", cone, 0), ("Bench", bench, 0), ("Fountain", fountain, 0),
    ("Arch_Paint", arch_paint, 0), ("Arch_Trim", arch_trim, 0),
    ("Building_Paint", building_paint, 0), ("Building_Trim", building_trim, 0),
]


def build():
    c = bpy.data.collections.get(COLL) or bpy.data.collections.new(COLL)
    if c.name not in bpy.context.scene.collection.children:
        bpy.context.scene.collection.children.link(c)
    for o in list(c.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    mat, paint = palette()
    obs = []
    for name, fn, seed in PIECES:
        m = Mesh(); fn(m, seed)
        obs.append(m.finish("Env_" + name, paint if name.endswith("_Paint") else mat, c))
    # island: own bmesh path (keeps its UVs)
    m = Mesh(); island(m, 11)
    ob = m.finish("Env_Island", mat, c, smooth_angle=50)
    # fix UVs: from_mesh put them in the mesh's own layer; keep only that layer as active
    if len(ob.data.uv_layers) > 1:
        keep = ob.data.uv_layers[-1].name
        for l in list(ob.data.uv_layers):
            if l.name != keep:
                ob.data.uv_layers.remove(l)
    obs.append(ob)
    meta = {}
    for o in obs:
        vs = [v.co for v in o.data.vertices]
        mn = [min(v[i] for v in vs) for i in range(3)]; mx = [max(v[i] for v in vs) for i in range(3)]
        meta[o.name] = {"center": [-(mn[0] + mx[0]) / 2, (mn[2] + mx[2]) / 2, (mn[1] + mx[1]) / 2],
                        "size": [mx[0] - mn[0], mx[2] - mn[2], mx[1] - mn[1]],
                        "tris": sum(len(p.vertices) - 2 for p in o.data.polygons)}
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs:
        o.location = (0, 0, 0); o.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, "env2.fbx"), use_selection=True, object_types={'MESH'},
        global_scale=1.0, apply_unit_scale=True, apply_scale_options='FBX_SCALE_UNITS',
        axis_forward='-Z', axis_up='Y', bake_space_transform=True, use_mesh_modifiers=True,
        mesh_smooth_type='FACE', use_triangles=True, colors_type='NONE', add_leaf_bones=False,
        bake_anim=False, path_mode='COPY', embed_textures=True)
    with open(os.path.join(OUT, "env2_meta.json"), "w") as f:
        json.dump(meta, f, indent=1)
    x = 0
    for o in obs:
        w = meta[o.name]["size"][0]
        if o.name == "Env_Island":
            o.scale = (30, 30, 14)
            w = 30
        if o.name.endswith("_Trim"):
            o.location = obs[obs.index(o) - 1].location
            continue
        o.location = (x + w / 2, 160, 0); x += w + 6
    print({k: (v["tris"], [round(s, 1) for s in v["size"]]) for k, v in meta.items()})


build()
