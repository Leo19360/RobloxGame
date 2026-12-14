# Hook RNG - voxel cars, one pair of meshes per body shape:
#   Car_<shape>_Body : paint, untextured in Roblox (MeshPart.Color = car colour)
#   Car_<shape>_Trim : wheels, windows, lights, bumpers (palette texture)
# Sizes follow src/shared/CarBuilder.luau SHAPES. 1 unit = 1 stud, voxel 0.5 stud.
# Origin = ground centre of the car, front = -Y (Roblox -Z). Writes assets/car_meta.json with
# each mesh's bbox centre in Roblox coordinates (x, y, z) = (-bx, bz, by).
import bpy, json, os

exec(open(r"D:\Claude_rblx\blender\props.py", encoding="utf-8").read().split("if __name__")[0])

V = 0.5
SHAPES = {
    "compact": dict(length=7, height=1.8, width=4.4, cabinLength=4, cabinHeight=1.8, cabinOffset=0.5, wheel=1.6, clearance=0.6),
    "sedan": dict(length=9, height=1.8, width=5, cabinLength=4.6, cabinHeight=1.7, cabinOffset=0.4, wheel=1.8, clearance=0.6),
    "pickup": dict(length=10, height=2.2, width=5.2, cabinLength=3.6, cabinHeight=2, cabinOffset=-1.6, wheel=2.2, clearance=1),
    "van": dict(length=10, height=2, width=5.4, cabinLength=8, cabinHeight=3, cabinOffset=0.8, wheel=1.9, clearance=0.7),
    "sport": dict(length=9.5, height=1.4, width=5, cabinLength=3.6, cabinHeight=1.3, cabinOffset=0.6, wheel=1.8, clearance=0.4),
    "muscle": dict(length=10, height=1.8, width=5.2, cabinLength=4, cabinHeight=1.5, cabinOffset=1, wheel=2, clearance=0.5),
    "super": dict(length=10, height=1.2, width=5.6, cabinLength=3.2, cabinHeight=1.2, cabinOffset=0.2, wheel=1.8, clearance=0.35),
    "future": dict(length=10, height=1.2, width=5.6, cabinLength=4, cabinHeight=1.1, cabinOffset=0, wheel=0, clearance=1.2, hover=True),
    "truck": dict(length=13, height=2.6, width=6, cabinLength=4, cabinHeight=2.6, cabinOffset=-4, wheel=2.6, clearance=1),
    "bus": dict(length=16, height=2, width=6, cabinLength=15, cabinHeight=4, cabinOffset=0.2, wheel=2.4, clearance=0.8),
}
# palette indices (props.py PALETTE): 15 dark, 14 grey, 11 blue glass, 13 yellow, 9 red, 10 white
TIRE, HUB, GLASS, LAMP, TAIL, BUMPER = 6, 14, 11, 13, 9, 5


def n(v):  # studs -> voxel count (at least 1)
    return max(1, round(v / V))


def car_grids(s):
    W, L = n(s["width"]), n(s["length"])
    cl, h = n(s["clearance"]), n(s["height"])
    body, trim = {}, {}
    x0, y0 = -W // 2, -L // 2          # voxel index ranges centred on 0
    x1, y1 = x0 + W, y0 + L
    # main body
    for i in range(x0, x1):
        for j in range(y0, y1):
            for k in range(cl, cl + h):
                top = k == cl + h - 1
                edge_x = i in (x0, x1 - 1)
                edge_y = j in (y0, y1 - 1)
                if top and (edge_x or edge_y):
                    continue                   # chamfered top edge
                body[(i, j, k)] = 0
    # bumpers + lights
    for i in range(x0 + 1, x1 - 1):
        trim[(i, y0 - 1, cl)] = BUMPER
        trim[(i, y1, cl)] = BUMPER
    for side in (x0 + 1, x1 - 2):
        for dx in (0, 1 if side == x0 + 1 else -1):
            trim[(side + dx, y0 - 1, cl + h - 2)] = LAMP
            trim[(side + dx, y1, cl + h - 2)] = TAIL
    # cabin: glass band with a body-coloured roof
    cw = max(2, W - 2)
    cL, cH = n(s["cabinLength"]), n(s["cabinHeight"])
    off = round(s["cabinOffset"] / V)
    cx0 = -cw // 2
    cy0 = off - cL // 2
    for i in range(cx0, cx0 + cw):
        for j in range(cy0, cy0 + cL):
            for k in range(cl + h, cl + h + cH):
                if k == cl + h + cH - 1:
                    body[(i, j, k)] = 0             # roof
                elif i in (cx0, cx0 + cw - 1) or j in (cy0, cy0 + cL - 1):
                    pillar = j in (cy0, cy0 + cL - 1) and i in (cx0, cx0 + cw - 1)
                    if pillar:
                        body[(i, j, k)] = 0
                    else:
                        trim[(i, j, k)] = GLASS
                else:
                    body[(i, j, k)] = 0             # hidden interior (culled)
    # wheels
    if not s.get("hover"):
        d = n(s["wheel"])
        ax = n(s["length"] / 2 - s["wheel"] / 2 - 0.4)
        for sx in (x0 - 1, x1):                       # wheels stick out one voxel
            for sy in (-ax, ax):
                for a in range(d):
                    for b in range(d):
                        corner = a in (0, d - 1) and b in (0, d - 1) and d > 2
                        if corner:
                            continue
                        hub = d > 2 and a in (d // 2 - 1 + d % 2, d // 2) and b in (d // 2 - 1 + d % 2, d // 2)
                        trim[(sx, sy - d // 2 + a, b)] = HUB if hub else TIRE
                        # inner wheel layer under the body
                        ix = sx + 1 if sx < 0 else sx - 1
                        if (ix, sy - d // 2 + a, b) not in body:
                            trim[(ix, sy - d // 2 + a, b)] = TIRE
    return body, trim


def grid_object(name, grid, mat, c):
    """Like voxel_object, but voxel (i,j,k) spans [i*V,(i+1)*V] so all meshes of a car share one origin."""
    import bmesh
    bm = bmesh.new()
    uvl = bm.loops.layers.uv.new("UV")
    cache = {}
    def vert(p):
        v = cache.get(p)
        if v is None:
            v = bm.verts.new((p[0] * V, p[1] * V, p[2] * V)); cache[p] = v
        return v
    for (i, j, k), ci in grid.items():
        for d, corners in DIRS:
            if (i + d[0], j + d[1], k + d[2]) in grid:
                continue
            f = bm.faces.new([vert((i + a, j + b, k + cc)) for a, b, cc in corners])
            for l in f.loops:
                l[uvl].uv = swatch_uv(ci)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    me.materials.append(mat)
    ob = bpy.data.objects.new(name, me); c.objects.link(ob)
    return ob


def build_cars():
    c = bpy.data.collections.get("HookRNG_cars") or bpy.data.collections.new("HookRNG_cars")
    if c.name not in bpy.context.scene.collection.children:
        bpy.context.scene.collection.children.link(c)
    for o in list(c.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    mat = material(palette_image())
    white = bpy.data.materials.get("HookRNG_paint") or bpy.data.materials.new("HookRNG_paint")
    obs, meta = [], {}
    for name, s in SHAPES.items():
        body, trim = car_grids(s)
        # body voxels hidden by trim keep their faces culled only within one mesh: fine
        b = grid_object("Car_%s_Body" % name, body, white, c)
        t = grid_object("Car_%s_Trim" % name, trim, mat, c)
        for o in (b, t):
            o.data.update()
            vs = [v.co for v in o.data.vertices]
            mn = [min(v[i] for v in vs) for i in range(3)]
            mx = [max(v[i] for v in vs) for i in range(3)]
            cen = [(mn[i] + mx[i]) / 2 for i in range(3)]
            meta[o.name] = {"center": [-cen[0], cen[2], cen[1]], "size": [mx[0] - mn[0], mx[2] - mn[2], mx[1] - mn[1]], "tris": len(o.data.polygons) * 2}
            obs.append(o)
    # export at origin
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs:
        o.location = (0, 0, 0); o.select_set(True)
    out = os.path.join(OUT_DIR, "hookrng_cars.fbx")
    bpy.ops.export_scene.fbx(filepath=out, use_selection=True, object_types={'MESH'},
        global_scale=1.0, apply_unit_scale=True, apply_scale_options='FBX_SCALE_UNITS',
        axis_forward='-Z', axis_up='Y', bake_space_transform=True, use_mesh_modifiers=True,
        mesh_smooth_type='FACE', use_triangles=True, colors_type='NONE', add_leaf_bones=False,
        bake_anim=False, path_mode='COPY', embed_textures=True)
    with open(os.path.join(OUT_DIR, "car_meta.json"), "w") as f:
        json.dump(meta, f, indent=1)
    # lay out for viewing
    for idx, name in enumerate(SHAPES):
        for o in obs:
            if o.name.startswith("Car_%s_" % name):
                o.location = ((idx % 5) * 20 - 40, 80 + (idx // 5) * 22, 0)
    print({k: v["tris"] for k, v in meta.items()})


build_cars()
