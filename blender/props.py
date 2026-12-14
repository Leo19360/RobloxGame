# Hook RNG - voxel decor kit (trees, bushes, rocks, fence, stall) + checker textures.
# Run inside Blender (MCP execute or `blender -b --python props.py`).
# 1 Blender unit = 1 stud. Pieces are built at the origin, base centre at (0,0,0), front = -Y.
# Export: FBX, Blender (x,y,z) -> Roblox (-x, z, y).
import bpy, bmesh, random, os

OUT_DIR = r"D:\Claude_rblx\assets"
COLL = "HookRNG_assets"

PALETTE = [
    "7A4A26", "5E3818", "4CC22C", "6FDB3A",  # 0 trunk, 1 trunk dark, 2 leaf, 3 leaf light
    "2E9A22", "8E8E96", "34343C", "C08A4E",  # 4 leaf dark, 5 rock, 6 rock dark, 7 wood
    "8E5E30", "E23B3B", "F4F4F4", "3E8EE6",  # 8 wood dark, 9 red, 10 white, 11 blue
    "2F7D3A", "F5C542", "A9A9B2", "1E5E2A",  # 12 pine, 13 yellow, 14 rock light, 15 pine dark
    "A86C3C", "8A5530", "82E23E", "62C92E",  # 16 dirt light, 17 dirt dark, 18 grass light, 19 grass dark
    "FF7FC8", "FFE14D", "F29A2E", "B67CFF",  # 20 pink, 21 flower yellow, 22 orange leaf, 23 purple
    "6E4224", "93EC4E", "3FA526", "C9F27A",  # 24 dirt deep, 25 leaf top, 26 leaf shade, 27 leaf highlight
    "D94040", "FFFFFF", "4A2C16", "2B8A3E",  # 28 mushroom red, 29 white, 30 trunk deep, 31 pine light
]
SW = 16  # swatch pixels, 8x4 grid -> 128x64 image
COLS, ROWS = 8, 4


def coll():
    c = bpy.data.collections.get(COLL)
    if not c:
        c = bpy.data.collections.new(COLL)
        bpy.context.scene.collection.children.link(c)
    for o in list(c.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    return c


def palette_image():
    name = "HookRNG_palette"
    img = bpy.data.images.get(name)
    if img:
        bpy.data.images.remove(img)
    img = bpy.data.images.new(name, SW * COLS, SW * ROWS, alpha=False)
    px = [0.0] * (SW * COLS * SW * ROWS * 4)
    for i, hx in enumerate(PALETTE):
        r, g, b = (int(hx[k:k + 2], 16) / 255 for k in (0, 2, 4))
        cx, cy = i % COLS, i // COLS
        for y in range(SW):
            for x in range(SW):
                p = ((cy * SW + y) * SW * COLS + cx * SW + x) * 4
                px[p:p + 4] = [r, g, b, 1.0]
    img.pixels = px
    img.filepath_raw = os.path.join(OUT_DIR, "hookrng_palette.png")
    img.file_format = "PNG"
    img.save()
    return img


def material(img):
    m = bpy.data.materials.get("HookRNG_mat") or bpy.data.materials.new("HookRNG_mat")
    m.use_nodes = True
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tex = next((n for n in nt.nodes if n.type == "TEX_IMAGE"), None) or nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    tex.interpolation = "Closest"
    nt.links.new(tex.outputs[0], bsdf.inputs[0])
    return m


def swatch_uv(ci):
    cx, cy = ci % COLS, ci // COLS
    return ((cx + 0.5) / COLS, (cy + 0.5) / ROWS)


DIRS = [((1, 0, 0), [(1, 0, 0), (1, 1, 0), (1, 1, 1), (1, 0, 1)]),
        ((-1, 0, 0), [(0, 1, 0), (0, 0, 0), (0, 0, 1), (0, 1, 1)]),
        ((0, 1, 0), [(1, 1, 0), (0, 1, 0), (0, 1, 1), (1, 1, 1)]),
        ((0, -1, 0), [(0, 0, 0), (1, 0, 0), (1, 0, 1), (0, 0, 1)]),
        ((0, 0, 1), [(0, 0, 1), (1, 0, 1), (1, 1, 1), (0, 1, 1)]),
        ((0, 0, -1), [(0, 1, 0), (1, 1, 0), (1, 0, 0), (0, 0, 0)])]


def voxel_object(name, grid, size, mat, c):
    """grid: {(i,j,k): colour index}. Only faces with an empty neighbour are emitted.
    Base centre of the voxel box at origin."""
    xs = [k[0] for k in grid]; ys = [k[1] for k in grid]; zs = [k[2] for k in grid]
    ox = (min(xs) + max(xs) + 1) / 2; oy = (min(ys) + max(ys) + 1) / 2; oz = min(zs)
    bm = bmesh.new()
    uvl = bm.loops.layers.uv.new("UV")
    cache = {}
    def vert(p):
        v = cache.get(p)
        if v is None:
            v = bm.verts.new(((p[0] - ox) * size, (p[1] - oy) * size, (p[2] - oz) * size))
            cache[p] = v
        return v
    for (i, j, k), ci in grid.items():
        for d, corners in DIRS:
            if (i + d[0], j + d[1], k + d[2]) in grid:
                continue
            f = bm.faces.new([vert((i + a, j + b, k + cc)) for a, b, cc in corners])
            uv = swatch_uv(ci)
            for l in f.loops:
                l[uvl].uv = uv
    bm.normal_update()
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me); bm.free()
    me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    c.objects.link(ob)
    return ob


def box(grid, x0, x1, y0, y1, z0, z1, ci):
    for i in range(x0, x1):
        for j in range(y0, y1):
            for k in range(z0, z1):
                grid[(i, j, k)] = ci() if callable(ci) else ci


def leafy(rng, shades=(2, 3, 4), w=(5, 3, 2)):
    return lambda: rng.choices(shades, weights=w)[0]


def tree_round(rng):
    g = {}
    box(g, 3, 5, 3, 5, 0, 7, lambda: rng.choice((0, 0, 1)))       # trunk 2x2x7
    box(g, 0, 8, 0, 8, 7, 10, leafy(rng))                        # big canopy block
    box(g, 1, 7, 1, 7, 10, 12, leafy(rng))                       # top
    box(g, 2, 5, 2, 6, 12, 13, leafy(rng))
    for _ in range(6):                                           # hanging bits
        i, j = rng.randrange(0, 8), rng.choice((0, 7))
        if rng.random() < 0.5: i, j = j, i
        g[(i, j, 6)] = rng.choice((2, 4))
    return g


def tree_tall(rng):
    g = {}
    box(g, 3, 5, 3, 5, 0, 10, lambda: rng.choice((0, 1)))
    g[(5, 3, 6)] = 0; g[(6, 3, 7)] = 0; g[(2, 4, 7)] = 0; g[(1, 4, 8)] = 0   # branches
    box(g, 5, 9, 1, 6, 8, 10, leafy(rng))
    box(g, -1, 3, 2, 7, 9, 11, leafy(rng))
    box(g, 1, 7, 1, 7, 10, 13, leafy(rng))
    box(g, 2, 6, 2, 6, 13, 14, leafy(rng))
    return g


def tree_flat(rng):  # savanna / baobab style
    g = {}
    box(g, 3, 6, 3, 6, 0, 3, lambda: rng.choice((0, 1)))
    box(g, 3, 5, 3, 5, 3, 9, lambda: rng.choice((0, 1)))
    g[(5, 4, 8)] = 0; g[(2, 4, 8)] = 0
    box(g, -1, 10, 0, 8, 9, 11, leafy(rng, (2, 3, 4), (4, 4, 2)))
    box(g, 1, 8, 1, 7, 11, 12, leafy(rng, (3, 2), (3, 2)))
    return g


def pine(rng):
    g = {}
    box(g, 3, 5, 3, 5, 0, 4, 1)
    for n, (a, b) in enumerate(((0, 8), (1, 7), (2, 6), (3, 5))):
        box(g, a, b, a, b, 4 + n * 3, 6 + n * 3, leafy(rng, (12, 15), (3, 1)))
        if n < 3:
            box(g, a + 1, b - 1, a + 1, b - 1, 6 + n * 3, 7 + n * 3, leafy(rng, (12, 15), (3, 1)))
    g[(3, 3, 16)] = 12; g[(4, 4, 16)] = 12; g[(3, 4, 16)] = 15; g[(4, 3, 16)] = 12
    return g


def bush(rng):
    g = {}
    box(g, 0, 5, 0, 4, 0, 2, leafy(rng))
    box(g, 1, 4, 0, 3, 2, 3, leafy(rng))
    g[(0, 0, 1)] = 4
    return g


def rock(rng):
    g = {}
    box(g, 0, 4, 0, 3, 0, 2, lambda: rng.choice((5, 5, 6, 14)))
    box(g, 1, 3, 0, 2, 2, 3, lambda: rng.choice((5, 14)))
    g[(4, 1, 0)] = 6
    return g


def fence():  # voxel 0.5 stud: 8 studs long, 3.5 tall
    g = {}
    for x0 in (0, 14):
        box(g, x0, x0 + 2, 0, 2, 0, 7, 8)
        g[(x0, 0, 7)] = 8; g[(x0 + 1, 1, 7)] = 8; g[(x0, 1, 7)] = 8; g[(x0 + 1, 0, 7)] = 8
    box(g, 2, 14, 0, 1, 2, 3, 7)
    box(g, 2, 14, 0, 1, 5, 6, 7)
    return g


def stall():  # voxel 0.5 stud: 9 x 6 studs, awning red/white stripes
    g = {}
    box(g, 0, 18, 0, 6, 0, 5, 7)            # counter
    box(g, 0, 18, 0, 1, 4, 5, 8)
    for x0 in (0, 16):                       # posts
        box(g, x0, x0 + 2, 6, 8, 0, 13, 8)
        box(g, x0, x0 + 2, 0, 2, 5, 13, 8)
    box(g, 0, 18, 8, 12, 0, 5, 7)            # back shelf
    for i in range(-1, 19):                  # sloped awning
        ci = 9 if (i // 2) % 2 == 0 else 10
        for j, k in ((-2, 13), (-1, 13), (0, 14), (1, 14), (2, 14), (3, 15), (4, 15), (5, 15), (6, 16), (7, 16), (8, 16), (9, 17), (10, 17), (11, 17)):
            g[(i, j, k)] = ci
        g[(i, -2, 12)] = ci                  # valance
    box(g, 5, 13, 1, 5, 5, 6, 13)            # goods (coins)
    return g


# ---------- v2: finer voxels (1 stud), rounded blobs, shading by height ----------

def blob(g, rng, c, r, pal=("hi", "mid", "lo"), fill=1.0):
    """Ellipsoid of leaves. c centre (voxels), r radii. Colour from top (light) to bottom (shade)."""
    shades = {
        "leaf": ((27, 25), (3, 2, 25), (2, 26, 4)),
        "pink": ((29, 20), (20, 20, 29), (20, 23)),
        "orange": ((21, 22), (22, 13), (22, 1)),
        "pine": ((31, 12), (12, 31, 15), (15, 12)),
        "rock": ((14, 29), (5, 14), (5, 6)),
    }[pal if isinstance(pal, str) else "leaf"]
    cx, cy, cz = c
    rx, ry, rz = r
    for i in range(int(cx - rx) - 1, int(cx + rx) + 2):
        for j in range(int(cy - ry) - 1, int(cy + ry) + 2):
            for k in range(int(cz - rz) - 1, int(cz + rz) + 2):
                d = ((i + .5 - cx) / rx) ** 2 + ((j + .5 - cy) / ry) ** 2 + ((k + .5 - cz) / rz) ** 2
                if d <= 1.0 + rng.uniform(-0.12, 0.08) and rng.random() <= fill:
                    t = (k + .5 - (cz - rz)) / (2 * rz)
                    band = shades[0] if t > 0.72 else shades[1] if t > 0.3 else shades[2]
                    g[(i, j, k)] = rng.choice(band)


def trunk(g, rng, x, y, h, w=2, z0=0):
    for k in range(z0, z0 + h):
        for i in range(x, x + w):
            for j in range(y, y + w):
                g[(i, j, k)] = rng.choice((0, 0, 1, 30)) if k < z0 + h - 1 else 1
    for p in ((x - 1, y, z0), (x + w, y + 1, z0), (x + 1, y - 1, z0), (x, y + w, z0)):  # roots
        if rng.random() < 0.7:
            g[p] = 1


def limb(g, a, b, ci=0):
    (x0, y0, z0), (x1, y1, z1) = a, b
    n = max(abs(x1 - x0), abs(y1 - y0), abs(z1 - z0), 1)
    for s in range(n + 1):
        p = (round(x0 + (x1 - x0) * s / n), round(y0 + (y1 - y0) * s / n), round(z0 + (z1 - z0) * s / n))
        g[p] = ci
        g[(p[0] + 1, p[1], p[2])] = ci


def hang(g, rng, n=10):
    """Leaves hanging under the canopy edge."""
    leaves = [p for p in g if g[p] in (2, 26, 4, 3, 25) and (p[0], p[1], p[2] - 1) not in g]
    for p in rng.sample(leaves, min(n, len(leaves))):
        for d in range(1, rng.randint(1, 3) + 1):
            g[(p[0], p[1], p[2] - d)] = rng.choice((26, 4, 2))


def tree_round2(rng):
    g = {}
    trunk(g, rng, -1, -1, 11)
    limb(g, (0, 0, 7), (3, 1, 10)); limb(g, (-1, 0, 8), (-4, -1, 11))
    blob(g, rng, (0, 0, 14), (7, 7, 4.5), "leaf")
    blob(g, rng, (4, 2, 12), (4, 4, 3), "leaf")
    blob(g, rng, (-4, -2, 13), (4, 4, 3), "leaf")
    blob(g, rng, (-1, 3, 17), (4, 4, 2.5), "leaf")
    hang(g, rng, 14)
    return g


def tree_tall2(rng):
    g = {}
    trunk(g, rng, -1, -1, 15)
    limb(g, (0, 0, 9), (4, 0, 12)); limb(g, (0, 0, 11), (-4, 1, 15))
    blob(g, rng, (4, 0, 13), (3.5, 3.5, 2.5), "leaf")
    blob(g, rng, (-4, 1, 16), (3.5, 3.5, 2.5), "leaf")
    blob(g, rng, (0, 0, 19), (5.5, 5.5, 4), "leaf")
    hang(g, rng, 8)
    return g


def tree_flat2(rng):  # savanna: forked trunk, wide flat crown
    g = {}
    trunk(g, rng, -1, -1, 7)
    limb(g, (0, 0, 6), (-5, 0, 12)); limb(g, (0, 0, 6), (5, 1, 13)); limb(g, (0, 0, 7), (0, -3, 12))
    blob(g, rng, (-5, 0, 13.5), (6, 5, 2), "leaf")
    blob(g, rng, (5, 1, 14.5), (6, 5, 2), "leaf")
    blob(g, rng, (0, -2, 15.5), (5, 4, 1.6), "leaf")
    return g


def tree_pine2(rng):
    g = {}
    trunk(g, rng, -1, -1, 6)
    z = 4
    for r, h in ((6.5, 4), (5.2, 4), (4, 3.5), (2.8, 3), (1.6, 2.5)):
        blob(g, rng, (0, 0, z + h * 0.6), (r, r, h * 0.7), "pine")
        z += h * 0.85
    g[(0, 0, int(z) + 1)] = 31
    return g


def tree_pink(rng):
    g = {}
    trunk(g, rng, -1, -1, 9)
    limb(g, (0, 0, 6), (4, 2, 10)); limb(g, (0, 0, 7), (-4, -1, 11))
    blob(g, rng, (0, 0, 13), (6, 6, 4), "pink")
    blob(g, rng, (4, 2, 11), (3.5, 3.5, 2.5), "pink")
    blob(g, rng, (-4, -1, 12), (3.5, 3.5, 2.5), "pink")
    return g


def tree_orange(rng):
    g = {}
    trunk(g, rng, -1, -1, 10)
    blob(g, rng, (0, 0, 14), (6, 6, 5), "orange")
    blob(g, rng, (3, -2, 11), (3, 3, 2.5), "orange")
    return g


def bush2(rng):
    g = {}
    blob(g, rng, (0, 0, 2.2), (3.5, 3, 2.4), "leaf")
    blob(g, rng, (2.5, 1, 1.8), (2.2, 2.2, 1.8), "leaf")
    tops = [p for p in g if (p[0], p[1], p[2] + 1) not in g]
    for p in rng.sample(tops, min(5, len(tops))):
        g[(p[0], p[1], p[2] + 1)] = rng.choice((20, 21, 29, 23))
    return {p: c for p, c in g.items() if p[2] >= 0}


def rock2(rng):
    g = {}
    blob(g, rng, (0, 0, 1.2), (3.5, 2.6, 2.2), "rock")
    blob(g, rng, (2.2, 1, 0.8), (2, 2, 1.5), "rock")
    tops = [p for p in g if (p[0], p[1], p[2] + 1) not in g and p[2] >= 2]
    for p in rng.sample(tops, min(4, len(tops))):  # moss
        g[p] = rng.choice((2, 3))
    return {p: c for p, c in g.items() if p[2] >= 0}


def flowers(rng):  # voxel 0.5: tufts of grass and flowers, about 6 x 6 studs
    g = {}
    for _ in range(18):
        x, y = rng.randint(-6, 6), rng.randint(-6, 6)
        h = rng.randint(1, 3)
        for k in range(h):
            g[(x, y, k)] = rng.choice((2, 19, 26))
        if rng.random() < 0.55:
            col = rng.choice((20, 21, 29, 23, 9))
            g[(x, y, h)] = col
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if rng.random() < 0.6:
                    g[(x + dx, y + dy, h)] = col
            g[(x, y, h + 1)] = 21 if col != 21 else 13
    return g


def mushroom(rng):  # voxel 0.5
    g = {}
    box(g, -1, 1, -1, 1, 0, 3, 29)
    box(g, -3, 3, -3, 3, 3, 4, 28)
    box(g, -2, 2, -2, 2, 4, 5, 28)
    for p in ((-2, 1, 4), (1, -2, 4), (2, 2, 3), (-3, -1, 3), (0, 0, 5)):
        g[p] = 29
    return g


def cliff_wall(rng, L=16, D=5, H=20):
    """Voxel 2 studs: 32 x 10 x 40 studs. Front (-Y) shows a dirt checker, a grass lip that
    overhangs one voxel and grass drips. Tiles side by side along X."""
    g = {}
    for i in range(L):
        for j in range(D):
            for k in range(H):
                if k == H - 1:
                    g[(i, j, k)] = 18 if (i + j) % 2 == 0 else 19
                else:
                    c = 16 if (i + k) % 2 == 0 else 17
                    if rng.random() < 0.04:
                        c = 24
                    g[(i, j, k)] = c
        if rng.random() < 0.08:                                   # dirt bumps on the face
            k = rng.randint(2, H - 4)
            g[(i, -1, k)] = 17 if (i + k) % 2 else 16
        g[(i, -1, H - 1)] = 18 if i % 2 == 0 else 19             # overhanging lip
        if rng.random() < 0.55:                                   # drips
            for d in range(1, rng.randint(1, 3) + 1):
                g[(i, -1, H - 1 - d)] = 19 if (i + d) % 2 else 2
    return g


def build():
    rng = random.Random(7)
    c = coll()
    mat = material(palette_image())
    pieces = [
        ("Tree_Round", tree_round2(rng), 1.0),
        ("Tree_Tall", tree_tall2(rng), 1.0),
        ("Tree_Flat", tree_flat2(rng), 1.0),
        ("Tree_Pine", tree_pine2(rng), 1.0),
        ("Tree_Pink", tree_pink(rng), 1.0),
        ("Tree_Orange", tree_orange(rng), 1.0),
        ("Bush", bush2(rng), 1.0),
        ("Rock", rock2(rng), 1.0),
        ("Flowers", flowers(rng), 0.5),
        ("Mushroom", mushroom(rng), 0.5),
        ("Fence", fence(), 0.5),
        ("Stall", stall(), 0.5),
        ("Cliff_A", cliff_wall(random.Random(1)), 2.0),
        ("Cliff_B", cliff_wall(random.Random(2)), 2.0),
        ("Cliff_C", cliff_wall(random.Random(3)), 2.0),
    ]
    obs = []
    x = 0.0
    for name, grid, size in pieces:
        ob = voxel_object(name, grid, size, mat, c)
        w = ob.dimensions.x
        ob["layout_x"] = x + w / 2
        x += w + 4
        obs.append(ob)
    for ob in obs:  # spread out for viewing only (export resets to origin)
        ob.location = (ob["layout_x"] - x / 2, 40, 0)
    print([(o.name, len(o.data.polygons) * 2, tuple(round(v, 1) for v in o.dimensions)) for o in obs])
    return obs


def export(obs):
    saved = [tuple(o.location) for o in obs]
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs:
        o.location = (0, 0, 0)
        o.select_set(True)
    out = os.path.join(OUT_DIR, "hookrng_props.fbx")
    bpy.ops.export_scene.fbx(filepath=out, use_selection=True, object_types={'MESH'},
        global_scale=1.0, apply_unit_scale=True, apply_scale_options='FBX_SCALE_UNITS',
        axis_forward='-Z', axis_up='Y', bake_space_transform=True, use_mesh_modifiers=True,
        mesh_smooth_type='FACE', use_triangles=True, colors_type='NONE', add_leaf_bones=False,
        bake_anim=False, path_mode='COPY', embed_textures=True)
    for o, l in zip(obs, saved):
        o.location = l
    print("exported", out)


def checker_texture(name, light, dark, studs=4, size=256):
    """2x2 checker, each cell carries studs x studs round bumps (light top, dark bottom edge)."""
    def hx(h): return [int(h[k:k + 2], 16) / 255 for k in (0, 2, 4)]
    L, D = hx(light), hx(dark)
    img = bpy.data.images.get(name)
    if img: bpy.data.images.remove(img)
    img = bpy.data.images.new(name, size, size, alpha=False)
    cell = size // 2
    pitch = cell / studs
    rad = pitch * 0.32
    px = [0.0] * (size * size * 4)
    for y in range(size):
        for x in range(size):
            base = L if ((x // cell) + (y // cell)) % 2 == 0 else D
            lx = (x % cell) % pitch - pitch / 2
            ly = (y % cell) % pitch - pitch / 2
            d = (lx * lx + ly * ly) ** 0.5
            f = 1.0
            if d < rad:
                f = 1.07 if ly > -rad * 0.35 else 1.0          # stud top
            elif d < rad + 1.6:
                f = 0.86 if ly < 0 else 1.04                    # shadow below, rim above
            if (x % cell) in (0, cell - 1) or (y % cell) in (0, cell - 1):
                f *= 0.94
            p = (y * size + x) * 4
            px[p:p + 4] = [min(1, base[0] * f), min(1, base[1] * f), min(1, base[2] * f), 1]
    img.pixels = px
    img.filepath_raw = os.path.join(OUT_DIR, name + ".png")
    img.file_format = "PNG"
    img.save()
    print("saved", img.filepath_raw)


def textures():
    # Neutral grey: tinted in Roblox with Texture.Color3 (grass, dirt, path, zone colours).
    checker_texture("tex_studs", "FFFFFF", "D4D4D4")
    checker_texture("tex_studs_big", "FFFFFF", "D9D9D9", studs=2)


if __name__ == "__main__" or True:
    obs = build()
    textures()
    export(obs)
