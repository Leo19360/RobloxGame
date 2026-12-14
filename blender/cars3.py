# Hook RNG - detailed "semi-realistic" cars (phase 1, v3).
# Each car: a lofted body cage (cross-sections along the length) smoothed by subdivision, wheel
# arches cut by booleans, a greenhouse with framed windows, detailed wheels (tyre, spoked rim,
# brake), and details placed on the body by ray casts (lights, grille, mirrors, scoop, wing...).
# Output per car: <id>_Body (paint, tinted in Roblox) and <id>_Trim (palette texture).
# Blender axes: length on Y (front = -Y), width X, up Z. 1 unit = 1 stud. Export -> assets/cars3.fbx
import bpy, bmesh, json, math, os
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

OUT = r"D:\Claude_rblx\assets"
COLL = "HookRNG_cars3"

SW = ["1A2230", "1C1C20", "C9CDD6", "2E3138", "F4F7FF", "D3202A", "16181C", "F2F2F2",
      "E6E9EE", "FFA21F", "42E8FF", "2A2C30", "0F1012", "E8B84A", "C0262A", "FF5AD2"]
GLASS, TYRE, RIM, RIM_DARK, HEAD, TAIL, GRILLE, STRIPE, CHROME, AMBER, GLOW, UNDER, BLACK, GOLD, CALIPER, GLOW2 = range(16)
PAINT = -1
COLS = 16


def slot(sw):
    return 0 if sw == PAINT else sw + 1


# ------------------------------------------------------------------ materials
def materials():
    img = bpy.data.images.get("HookRNG_car3_palette")
    if img:
        bpy.data.images.remove(img)
    S = 8
    img = bpy.data.images.new("HookRNG_car3_palette", S * COLS, S, alpha=False)
    px = []
    for y in range(S):
        for x in range(S * COLS):
            h = SW[x // S]
            px += [int(h[0:2], 16) / 255, int(h[2:4], 16) / 255, int(h[4:6], 16) / 255, 1.0]
    img.pixels = px
    img.filepath_raw = os.path.join(OUT, "car3_palette.png"); img.file_format = "PNG"; img.save()
    trim = bpy.data.materials.get("HookRNG_car3_trim") or bpy.data.materials.new("HookRNG_car3_trim")
    trim.use_nodes = True
    nt = trim.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tex = next((n for n in nt.nodes if n.type == "TEX_IMAGE"), None) or nt.nodes.new("ShaderNodeTexImage")
    tex.image = img; tex.interpolation = "Closest"
    nt.links.new(tex.outputs[0], bsdf.inputs[0])
    paint = bpy.data.materials.get("HookRNG_car3_paint") or bpy.data.materials.new("HookRNG_car3_paint")
    # one material per slot while building (keeps the swatch through subsurf / booleans)
    slots = [paint]
    for i, h in enumerate(SW):
        m = bpy.data.materials.get("car3_sw%d" % i) or bpy.data.materials.new("car3_sw%d" % i)
        m.use_nodes = True
        b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        b.inputs[0].default_value = tuple((int(h[k:k + 2], 16) / 255) ** 2.2 for k in (0, 2, 4)) + (1,)
        slots.append(m)
    return paint, trim, slots


# ------------------------------------------------------------------ mesh helpers
def new_obj(name, bm, slots, coll):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me); bm.free()
    for m in slots:
        me.materials.append(m)
    ob = bpy.data.objects.new(name, me)
    coll.objects.link(ob)
    return ob


def loft(bm, rings, face_mat, close_start=False, close_end=False, skip=None, crease=None):
    """rings: list of lists of Vector (same count, closed loops). face_mat(i, j) -> slot.
    skip(i, j) -> True to leave a face out. crease(i, j) -> value for the edge along the length
    between ring vertex j of section i and i+1."""
    vs = [[bm.verts.new(p) for p in ring] for ring in rings]
    n = len(rings[0])
    faces = {}
    cl = bm.edges.layers.float.get("crease_edge") or bm.edges.layers.float.new("crease_edge")
    for i in range(len(rings) - 1):
        for j in range(n):
            if skip and skip(i, j):
                continue
            a, b = vs[i][j], vs[i][(j + 1) % n]
            c, d = vs[i + 1][(j + 1) % n], vs[i + 1][j]
            try:
                f = bm.faces.new([a, d, c, b])
            except ValueError:
                continue
            f.material_index = face_mat(i, j)
            faces[(i, j)] = f
    if crease:
        bm.edges.ensure_lookup_table()
        for i in range(len(rings) - 1):
            for j in range(n):
                v = crease(i, j)
                if v:
                    e = bm.edges.get([vs[i][j], vs[i + 1][j]])
                    if e:
                        e[cl] = v
    if close_start:
        f = bm.faces.new(list(reversed(vs[0])))
        f.material_index = face_mat(-1, 0)
    if close_end:
        f = bm.faces.new(vs[-1])
        f.material_index = face_mat(len(rings) - 1, 0)
    return vs, faces


def box(bm, center, size, sw, rot=None):
    r = bmesh.ops.create_cube(bm, size=1.0)
    m = Matrix.Translation(center) @ (rot or Matrix.Identity(4)) @ Matrix.Diagonal((size[0], size[1], size[2], 1))
    bmesh.ops.transform(bm, matrix=m, verts=r["verts"])
    for f in {f for v in r["verts"] for f in v.link_faces}:
        f.material_index = slot(sw)
    return r["verts"]


def cyl(bm, center, radius, depth, sw, axis="X", segs=20, r2=None, rot=None):
    r = bmesh.ops.create_cone(bm, cap_ends=True, segments=segs, radius1=radius, radius2=radius if r2 is None else r2, depth=depth)
    base = {"X": Matrix.Rotation(math.radians(90), 4, "Y"), "Y": Matrix.Rotation(math.radians(90), 4, "X"), "Z": Matrix.Identity(4)}[axis]
    m = Matrix.Translation(center) @ (rot or Matrix.Identity(4)) @ base
    bmesh.ops.transform(bm, matrix=m, verts=r["verts"])
    for f in {f for v in r["verts"] for f in v.link_faces}:
        f.material_index = slot(sw)
    return r["verts"]


def oriented(normal, up=Vector((0, 0, 1))):
    """Rotation whose local Z = normal."""
    z = normal.normalized()
    x = up.cross(z)
    if x.length < 1e-4:
        x = Vector((1, 0, 0))
    x.normalize()
    y = z.cross(x)
    return Matrix((x, y, z)).transposed().to_4x4()


def smoothstep(e0, e1, x):
    t = max(0.0, min(1.0, (x - e0) / (e1 - e0)))
    return t * t * (3 - 2 * t)


def interp(keys, t):
    """keys: sorted list of (t, value); smooth interpolation."""
    if t <= keys[0][0]:
        return keys[0][1]
    for (t0, v0), (t1, v1) in zip(keys, keys[1:]):
        if t <= t1:
            return v0 + (v1 - v0) * smoothstep(t0, t1, t)
    return keys[-1][1]


# ------------------------------------------------------------------ car
def car(spec, slots, coll):
    name = spec["id"]
    L, W = spec["L"], spec["W"]
    r = spec["r"]                     # wheel radius
    ride = spec.get("ride", 0.45)      # ground clearance under the sills
    belt = spec["belt"]               # height of the shoulder / deck
    nose = spec.get("nose", belt - 0.6)
    tail = spec.get("tail", belt - 0.1)
    hood_end = spec.get("hood", 0.36)  # windshield base (0 = front, 1 = rear)
    flare = spec.get("flare", 0.16)
    axF = spec.get("axF", 0.18)
    axR = spec.get("axR", 0.80)
    hw0 = W / 2
    yof = lambda t: -L / 2 + t * L

    # ---- body cage
    ts = sorted(set([0.0, 0.025, 0.07, 0.12, axF - 0.08, axF, axF + 0.08, hood_end - 0.06, hood_end,
                     0.5, 0.62, axR - 0.08, axR, axR + 0.08, 0.9, 0.955, 1.0]))
    top_keys = spec.get("top_keys") or [(0.0, nose - 0.15), (0.035, nose), (hood_end, belt), (0.9, belt), (0.975, tail), (1.0, tail - 0.25)]
    bot_keys = [(0.0, ride + 0.55), (0.06, ride + 0.25), (0.16, ride), (0.86, ride), (0.95, ride + 0.25), (1.0, ride + 0.5)]
    width_keys = [(0.0, 0.80), (0.04, 0.93), (0.1, 0.97), (0.5, 1.0), (0.9, 0.97), (0.96, 0.93), (1.0, 0.84)]

    def half_ring(t):
        zt = interp(top_keys, t)
        zb = interp(bot_keys, t)
        f = flare * (math.exp(-((t - axF) / 0.07) ** 2) + math.exp(-((t - axR) / 0.07) ** 2))
        hw = hw0 * interp(width_keys, t) - flare + f
        h = zt - zb
        sh = spec.get("shoulder", 0.62)
        return [(0.0, zb), (hw * 0.78, zb), (hw * 0.98, zb + 0.16 * h), (hw, zb + 0.42 * h), (hw * 0.985, zb + sh * h),
                (hw * 0.86, zt - 0.08 * h), (hw * 0.48, zt - 0.005), (0.0, zt + 0.02 * h)], hw, zt

    rings = []
    for t in ts:
        half, _, _ = half_ring(t)
        full = half + [(-x, z) for x, z in reversed(half[1:-1])]
        rings.append([Vector((x, yof(t), z)) for x, z in full])
    n = len(rings[0])
    stripe = spec.get("stripe")

    def body_mat(i, j):
        if i < 0 or i >= len(ts) - 1:
            return slot(PAINT)
        if j == 0 or j == n - 1:
            return slot(UNDER)
        return slot(PAINT)

    bm = bmesh.new()
    loft(bm, rings, body_mat, close_start=True, close_end=True,
         crease=lambda i, j: 0.55 if j in (4, n - 4) else (0.9 if j in (1, n - 1) else 0.0))
    body = new_obj(name + "_bodycage", bm, slots, coll)
    sub = body.modifiers.new("sub", "SUBSURF"); sub.levels = 2; sub.render_levels = 2
    # wheel arches
    cutters = []
    for ax in (axF, axR):
        cb = bmesh.new()
        cyl(cb, Vector((0, yof(ax), r - 0.05)), r + 0.38, W + 4, UNDER, "X", 28)
        c = new_obj(name + "_arch", cb, slots, coll)
        c.hide_render = True; c.hide_viewport = True
        cutters.append(c)
        bo = body.modifiers.new("arch", "BOOLEAN"); bo.object = c; bo.operation = "DIFFERENCE"; bo.solver = "EXACT"
        bo.material_mode = "TRANSFER"
    if spec.get("bed"):
        cb = bmesh.new()
        box(cb, Vector((0, yof(0.77), belt + 0.4)), (W - 0.7, L * 0.36, 1.6), BLACK)
        c = new_obj(name + "_bed", cb, slots, coll); c.hide_render = True; c.hide_viewport = True
        cutters.append(c)
        bo = body.modifiers.new("bed", "BOOLEAN"); bo.object = c; bo.operation = "DIFFERENCE"; bo.solver = "EXACT"; bo.material_mode = "TRANSFER"
    dg = bpy.context.evaluated_depsgraph_get()
    body_eval = body.evaluated_get(dg)
    body_mesh = bpy.data.meshes.new_from_object(body_eval)
    bvh = BVHTree.FromObject(body, dg)

    # stripes: top-facing faces in a band
    if stripe:
        x0, x1 = stripe
        for p in body_mesh.polygons:
            c = p.center
            if p.normal.z > 0.45 and x0 <= abs(c.x) <= x1 and p.material_index == 0:
                p.material_index = slot(STRIPE)

    pieces = [body_mesh]
    det = bmesh.new()

    def hit(origin, direction):
        loc, nor, idx, d = bvh.ray_cast(Vector(origin), Vector(direction).normalized(), 50)
        return loc, nor

    # ---- greenhouse
    cab = spec.get("cab")
    if cab:
        ws, rf, rb, re, roofH, cwb, cwt = cab
        hw_at = lambda t: half_ring(t)[1]
        zt_at = lambda t: interp(top_keys, t)
        secs = [ws, rf, (rf + rb) / 2, rb, re]
        crings = []
        for k, t in enumerate(secs):
            zb = zt_at(t) - 0.45
            hwb = hw_at(t) * cwb
            if k in (0, 4):
                zt_ = zt_at(t) + 0.02
                hwt = hwb * 0.97
            else:
                zt_ = roofH
                hwt = hw_at(t) * cwt
            crings.append([Vector(p) for p in [(-hwb, yof(t), zb), (-hwb, yof(t), zt_at(t) - 0.02),
                                               (-hwt, yof(t), zt_ - 0.14 if k not in (0, 4) else zt_),
                                               (-hwt * 0.55, yof(t), zt_), (hwt * 0.55, yof(t), zt_),
                                               (hwt, yof(t), zt_ - 0.14 if k not in (0, 4) else zt_),
                                               (hwb, yof(t), zt_at(t) - 0.02), (hwb, yof(t), zb)]])

        def cmat(i, j):
            if i in (1, 2) and j in (2, 3, 4):
                return slot(PAINT) if cab_roof_paint else slot(GLASS)
            return slot(GLASS)
        cab_roof_paint = spec.get("roof", True)
        cbm = bmesh.new()
        vs, faces = loft(cbm, crings, cmat, skip=lambda i, j: j == 7 or j == 0,
                         crease=lambda i, j: 0.8 if j in (2, 6, 1, 7) else 0.0)
        # framed windows: inset glass faces, the border becomes paint (pillars, frames)
        cl = cbm.edges.layers.float.get("crease_edge")
        side = [f for (i, j), f in faces.items() if j in (1, 5) and i in (1, 2)]
        if side:
            res = bmesh.ops.inset_individual(cbm, faces=side, thickness=0.2, depth=-0.03)
            for f in res["faces"]:
                f.material_index = slot(PAINT) if cab_roof_paint else slot(BLACK)
        for band in (0, 3):
            grp = [f for (i, j), f in faces.items() if i == band and j in (2, 3, 4)]
            if grp:
                res = bmesh.ops.inset_region(cbm, faces=grp, thickness=0.16, depth=-0.02)
                for f in res["faces"]:
                    f.material_index = slot(PAINT) if cab_roof_paint else slot(BLACK)
        # A-pillar / C-pillar side faces become paint
        for (i, j), f in faces.items():
            if j in (1, 5) and i in (0, 3):
                f.material_index = slot(PAINT) if cab_roof_paint else slot(BLACK)
        for e in cbm.edges:
            if e.is_boundary:
                e[cl] = 1.0
        cobj = new_obj(name + "_cabcage", cbm, slots, coll)
        cs = cobj.modifiers.new("sub", "SUBSURF"); cs.levels = 2
        pieces.append(bpy.data.meshes.new_from_object(cobj.evaluated_get(bpy.context.evaluated_depsgraph_get())))
        bpy.data.objects.remove(cobj, do_unlink=True)

    # ---- wheels
    tw = spec.get("tw", 1.0)
    rim_sw = spec.get("rim", RIM)
    spokes = spec.get("spokes", 5)
    for ax in (axF, axR):
        for sx in (-1, 1):
            if spec.get("hover"):
                cyl(det, Vector((sx * (hw0 - 0.9), yof(ax), ride + 0.15)), r * 0.0 + 0.9, 0.3, GLOW, "Z", 16)
                continue
            cx = sx * (hw0 - flare - tw / 2 + 0.12)
            c = Vector((cx, yof(ax), r))
            v = cyl(det, c, r, tw, TYRE, "X", 24)
            bmesh.ops.bevel(det, geom=[e for e in det.edges if e.verts[0] in v and e.verts[1] in v and abs((e.verts[0].co - e.verts[1].co).x) < 1e-3], offset=0.16, segments=2, affect="EDGES")
            o = sx * (tw / 2 + 0.005)
            cyl(det, c + Vector((o, 0, 0)), r * 0.68, 0.06, rim_sw, "X", 24)
            cyl(det, c + Vector((o + sx * 0.02, 0, 0)), r * 0.58, 0.06, BLACK, "X", 20)
            for k in range(spokes):
                a = k / spokes * math.tau
                rot = Matrix.Rotation(a, 4, "X")
                box(det, c + Vector((o + sx * 0.05, 0, 0)) + (rot @ Vector((0, 0, r * 0.31, 1))).to_3d(), (0.08, 0.22, r * 0.56), rim_sw, rot)
            cyl(det, c + Vector((o + sx * 0.07, 0, 0)), r * 0.15, 0.08, CHROME, "X", 12)
            box(det, c + Vector((o - sx * 0.12, 0.25 if ax == axF else -0.25, r * 0.28)), (0.18, 0.5, 0.45), CALIPER)

    # ---- details placed on the body
    beltz = belt
    # headlights
    hl = spec.get("head", (0.62, nose - 0.25, 1.1, 0.32))
    for sx in (-1, 1):
        loc, nor = hit((sx * hw0 * hl[0], -L, hl[1]), (0, 1, 0))
        if loc:
            box(det, loc + nor * 0.02, (hl[2], hl[3], 0.12), HEAD, oriented(nor))
        loc, nor = hit((sx * hw0 * 0.66, L, tail - 0.3), (0, -1, 0))
        if loc:
            box(det, loc + nor * 0.02, (1.2, 0.3, 0.12), TAIL, oriented(nor))
    # grille and rear panel
    loc, nor = hit((0, -L, ride + 0.75), (0, 1, 0))
    if loc:
        box(det, loc + nor * 0.03, (hw0 * 0.9, 0.55, 0.12), GRILLE, oriented(nor))
        for sx in (-1, 1):
            box(det, loc + nor * 0.04 + Vector((sx * hw0 * 0.62, 0, -0.1)), (0.45, 0.2, 0.1), AMBER, oriented(nor))
    loc, nor = hit((0, L, ride + 0.55), (0, -1, 0))
    if loc:
        box(det, loc + nor * 0.03, (hw0 * 1.1, 0.4, 0.12), BLACK, oriented(nor))
        for sx in (-1, 1):
            cyl(det, loc + nor * 0.05 + Vector((sx * hw0 * 0.45, 0, -0.2)), 0.16, 0.5, CHROME, "Y", 10)
    # side skirts
    for sx in (-1, 1):
        box(det, Vector((sx * (hw0 - flare - 0.02), yof((axF + axR) / 2), ride + 0.12)), (0.1, (axR - axF) * L - 2 * r - 0.4, 0.22), BLACK)
    # mirrors
    if cab:
        t = cab[0] + 0.03
        for sx in (-1, 1):
            loc, nor = hit((sx * W, yof(t), belt - 0.05), (-sx, 0, 0))
            if loc:
                box(det, loc + Vector((sx * 0.3, 0, 0.25)), (0.5, 0.25, 0.32), BLACK)
    # extras
    ex = spec.get("ex", ())
    if "scoop" in ex:
        loc, nor = hit((0, yof(hood_end * 0.55), 10), (0, 0, -1))
        if loc:
            box(det, loc + Vector((0, 0, 0.15)), (1.5, 1.6, 0.4), PAINT, oriented(nor))
            box(det, loc + Vector((0, -0.75, 0.18)), (1.2, 0.08, 0.26), BLACK, oriented(nor))
    if "wing" in ex:
        loc, nor = hit((0, yof(0.95), 10), (0, 0, -1))
        if loc:
            for sx in (-1, 1):
                box(det, loc + Vector((sx * hw0 * 0.6, 0.1, 0.35)), (0.15, 0.35, 0.7), BLACK)
            box(det, loc + Vector((0, 0.25, 0.75)), (W * 0.92, 0.9, 0.12), PAINT, Matrix.Rotation(math.radians(-8), 4, "X"))
            for sx in (-1, 1):
                box(det, loc + Vector((sx * W * 0.46, 0.25, 0.6)), (0.08, 1.0, 0.5), BLACK)
    if "lip" in ex:
        loc, nor = hit((0, yof(0.985), 10), (0, 0, -1))
        if loc:
            box(det, loc + Vector((0, 0, 0.1)), (W * 0.8, 0.35, 0.18), PAINT, Matrix.Rotation(math.radians(-12), 4, "X"))
    if "rack" in ex and cab:
        z = cab[4] + 0.12
        for sx in (-1, 1):
            box(det, Vector((sx * hw0 * cab[6] * 0.75, yof((cab[1] + cab[2]) / 2), z)), (0.12, (cab[2] - cab[1]) * L * 0.9, 0.12), BLACK)
        for k in range(3):
            box(det, Vector((0, yof(cab[1] + (k + 0.5) / 3 * (cab[2] - cab[1])), z + 0.08)), (hw0 * cab[6] * 1.5, 0.12, 0.08), BLACK)
    if "lightbar" in ex and cab:
        box(det, Vector((0, yof(cab[1] + 0.02), cab[4] + 0.2)), (hw0 * 1.2, 0.3, 0.3), BLACK)
        for k in range(4):
            box(det, Vector((-hw0 * 0.45 + k * hw0 * 0.3, yof(cab[1] + 0.02) - 0.16, cab[4] + 0.2)), (0.32, 0.05, 0.22), HEAD)
    if "bull" in ex:
        loc, nor = hit((0, -L, ride + 0.9), (0, 1, 0))
        if loc:
            box(det, loc + Vector((0, -0.45, 0.1)), (W * 0.8, 0.18, 0.18), BLACK)
            for sx in (-1, 1):
                box(det, loc + Vector((sx * W * 0.25, -0.4, 0.4)), (0.18, 0.18, 1.2), BLACK)
    if "fins" in ex:
        for sx in (-1, 1):
            loc, nor = hit((sx * hw0 * 0.7, yof(0.9), 10), (0, 0, -1))
            if loc:
                box(det, loc + Vector((0, 0.3, 0.35)), (0.12, 1.4, 0.7), PAINT, Matrix.Rotation(math.radians(20), 4, "X"))
    if "neon" in ex:
        for sx in (-1, 1):
            box(det, Vector((sx * (hw0 - flare - 0.06), yof(0.5), ride + 0.02)), (0.08, L * 0.55, 0.08), GLOW2 if spec.get("neon2") else GLOW)
    if "hood_vents" in ex:
        for k in range(2):
            loc, nor = hit((0, yof(hood_end * (0.4 + k * 0.25)), 10), (0, 0, -1))
            if loc:
                box(det, loc + nor * 0.02, (1.8, 0.18, 0.05), BLACK, oriented(nor))
    dobj = new_obj(name + "_det", det, slots, coll)
    pieces.append(bpy.data.meshes.new_from_object(dobj))
    bpy.data.objects.remove(dobj, do_unlink=True)

    # cleanup helper objects
    for c in cutters:
        bpy.data.objects.remove(c, do_unlink=True)
    bpy.data.objects.remove(body, do_unlink=True)
    return pieces


# ------------------------------------------------------------------ split + UV
def finalize(name, pieces, paint, trim, coll):
    bm = bmesh.new()
    for me in pieces:
        bm.from_mesh(me)
        bpy.data.meshes.remove(me)
    uv = bm.loops.layers.uv.get("UVMap") or bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        if f.material_index > 0:
            u = (f.material_index - 1 + 0.5) / COLS
            for l in f.loops:
                l[uv].uv = (u, 0.5)
    out = []
    for part, keep in (("Body", lambda f: f.material_index == 0), ("Trim", lambda f: f.material_index > 0)):
        b2 = bm.copy()
        bmesh.ops.delete(b2, geom=[f for f in b2.faces if not keep(f)], context="FACES")
        for f in b2.faces:
            f.material_index = 0
        me = bpy.data.meshes.new(name + "_" + part)
        b2.to_mesh(me); b2.free()
        me.materials.append(paint if part == "Body" else trim)
        for p in me.polygons:
            p.use_smooth = True
        try:
            me.set_sharp_from_angle(angle=math.radians(48))
        except Exception:
            pass
        ob = bpy.data.objects.new(name + "_" + part, me)
        coll.objects.link(ob)
        out.append(ob)
    bm.free()
    return out


def build(specs, export=True, layout=True):
    c = bpy.data.collections.get(COLL) or bpy.data.collections.new(COLL)
    if c.name not in bpy.context.scene.collection.children:
        bpy.context.scene.collection.children.link(c)
    for o in list(c.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    paint, trim, slots = materials()
    objs = []
    meta = {}
    for spec in specs:
        pieces = car(spec, slots, c)
        parts = finalize(spec["id"], pieces, paint, trim, c)
        objs += parts
        for o in parts:
            vs = [v.co for v in o.data.vertices]
            mn = [min(v[i] for v in vs) for i in range(3)]; mx = [max(v[i] for v in vs) for i in range(3)]
            meta[o.name] = {"center": [-(mn[0] + mx[0]) / 2, (mn[2] + mx[2]) / 2, (mn[1] + mx[1]) / 2],
                            "tris": sum(len(p.vertices) - 2 for p in o.data.polygons),
                            "length": spec["L"], "width": spec["W"]}
    if export:
        bpy.ops.object.select_all(action="DESELECT")
        for o in objs:
            o.location = (0, 0, 0); o.select_set(True)
        bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, "cars3.fbx"), use_selection=True, object_types={'MESH'},
            global_scale=1.0, apply_unit_scale=True, apply_scale_options='FBX_SCALE_UNITS',
            axis_forward='-Z', axis_up='Y', bake_space_transform=True, use_mesh_modifiers=True,
            mesh_smooth_type='FACE', use_triangles=True, colors_type='NONE', add_leaf_bones=False,
            bake_anim=False, path_mode='COPY', embed_textures=True)
        with open(os.path.join(OUT, "car3_meta.json"), "w") as f:
            json.dump(meta, f, indent=1)
    if layout:
        for k, spec in enumerate(specs):
            for o in objs:
                if o.name.startswith(spec["id"] + "_"):
                    o.location = ((k % 5) * 9, -300 - (k // 5) * 18, 0)
    return meta


PROTO = [dict(id="thunder", L=13.0, W=6.0, r=1.2, ride=0.55, belt=2.75, nose=2.15, tail=2.6, hood=0.43, flare=0.22,
              axF=0.17, axR=0.80, cab=(0.43, 0.53, 0.70, 0.93, 4.05, 0.84, 0.70), stripe=(0.35, 0.85),
              rim=RIM_DARK, spokes=5, ex=("scoop", "lip"))]
