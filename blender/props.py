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
]
SW = 16  # swatch pixels, 4x4 grid -> 64x64 image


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
    img = bpy.data.images.new(name, SW * 4, SW * 4, alpha=False)
    px = [0.0] * (SW * 4 * SW * 4 * 4)
    for i, hx in enumerate(PALETTE):
        r, g, b = (int(hx[k:k + 2], 16) / 255 for k in (0, 2, 4))
        cx, cy = i % 4, i // 4
        for y in range(SW):
            for x in range(SW):
                p = ((cy * SW + y) * SW * 4 + cx * SW + x) * 4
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
    cx, cy = ci % 4, ci // 4
    return ((cx + 0.5) / 4, (cy + 0.5) / 4)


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


def build():
    rng = random.Random(7)
    c = coll()
    mat = material(palette_image())
    pieces = [
        ("Tree_Round", tree_round(rng), 1.5),
        ("Tree_Tall", tree_tall(rng), 1.5),
        ("Tree_Flat", tree_flat(rng), 1.5),
        ("Tree_Pine", pine(rng), 1.5),
        ("Bush", bush(rng), 1.5),
        ("Rock", rock(rng), 1.5),
        ("Fence", fence(), 0.5),
        ("Stall", stall(), 0.5),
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
