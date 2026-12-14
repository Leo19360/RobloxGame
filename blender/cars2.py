# Hook RNG phase 1 - 20 original stylised low-poly cars (smooth, bevelled, not voxel).
# Each car = 2 meshes sharing one origin (ground centre, front = -Y in Blender = -Z in Roblox):
#   <Id>_Body : paint, untextured in Roblox, tinted with MeshPart.Color from CarConfig
#   <Id>_Trim : glass, tyres, rims, lights, grille (small palette texture)
# Writes assets/cars2.fbx, assets/car2_palette.png and assets/car2_meta.json (bbox centres in
# Roblox axes: (x, y, z) = (-bx, bz, by)).
import bpy, bmesh, json, math, os
from mathutils import Vector, Matrix

OUT = r"D:\Claude_rblx\assets"
COLL = "HookRNG_cars2"

TRIM = ["1C222C", "222226", "C8CCD4", "FFF4CC", "E02828", "2B2B30", "FFB020", "42E8FF"]
GLASS, TYRE, RIM, HEAD, TAIL, GRILLE, AMBER, GLOW = range(8)
SW = 16


def palette():
    name = "HookRNG_car2_palette"
    img = bpy.data.images.get(name)
    if img: bpy.data.images.remove(img)
    img = bpy.data.images.new(name, SW * 8, SW, alpha=False)
    px = []
    for y in range(SW):
        for x in range(SW * 8):
            h = TRIM[x // SW]
            px += [int(h[0:2], 16) / 255, int(h[2:4], 16) / 255, int(h[4:6], 16) / 255, 1.0]
    img.pixels = px
    img.filepath_raw = os.path.join(OUT, "car2_palette.png"); img.file_format = "PNG"; img.save()
    m = bpy.data.materials.get("HookRNG_car2_trim") or bpy.data.materials.new("HookRNG_car2_trim")
    m.use_nodes = True
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tex = next((n for n in nt.nodes if n.type == "TEX_IMAGE"), None) or nt.nodes.new("ShaderNodeTexImage")
    tex.image = img; tex.interpolation = "Closest"
    nt.links.new(tex.outputs[0], bsdf.inputs[0])
    paint = bpy.data.materials.get("HookRNG_car2_paint") or bpy.data.materials.new("HookRNG_car2_paint")
    paint.use_nodes = True
    return m, paint


class Builder:
    """Collects pieces into one bmesh, each face tagged with a trim colour (or None = paint)."""
    def __init__(self):
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.new("UV")
        self.trim = self.bm.faces.layers.int.new("trim")

    def _tag(self, faces, ci):
        u = ((ci if ci is not None else 0) + 0.5) / 8
        for f in faces:
            for l in f.loops:
                l[self.uv].uv = (u, 0.5)

    def profile(self, pts, width, ci=None, taper=0.9, bevel=0.22, x0=0.0, segs=3):
        """Side profile [(y, z)] (convex, counter-clockwise seen from +X) extruded along X."""
        bm = bmesh.new()
        vs = [bm.verts.new((x0 - width / 2, y, z)) for y, z in pts]
        f = bm.faces.new(vs)
        r = bmesh.ops.extrude_face_region(bm, geom=[f])
        nv = [e for e in r["geom"] if isinstance(e, bmesh.types.BMVert)]
        bmesh.ops.translate(bm, verts=nv, vec=(width, 0, 0))
        zs = [p[1] for p in pts]; zmin, zmax = min(zs), max(zs)
        for v in bm.verts:  # narrower at the top
            t = (v.co.z - zmin) / max(0.01, zmax - zmin)
            s = 1 - (1 - taper) * t
            v.co.x = x0 + (v.co.x - x0) * s
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        if bevel > 0:
            bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=segs, affect="EDGES", profile=0.5, clamp_overlap=True)
        self._merge(bm, ci)

    def box(self, c, s, ci=None, bevel=0.06):
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        for v in bm.verts:
            v.co = Vector((c[0] + v.co.x * s[0], c[1] + v.co.y * s[1], c[2] + v.co.z * s[2]))
        if bevel > 0:
            bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(bevel, min(s) * 0.3), segments=1, affect="EDGES", clamp_overlap=True)
        self._merge(bm, ci)

    def wheel(self, c, r, w, rim=True):
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=16, radius1=r, radius2=r, depth=w)
        bmesh.ops.bevel(bm, geom=[e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > 0.8], offset=0.12, segments=2, affect="EDGES", clamp_overlap=True)
        rot = Matrix.Rotation(math.pi / 2, 4, "Y")
        bmesh.ops.transform(bm, matrix=Matrix.Translation(c) @ rot, verts=bm.verts)
        self._merge(bm, TYRE)
        if rim:
            side = 1 if c[0] > 0 else -1
            bm = bmesh.new()
            bmesh.ops.create_cone(bm, cap_ends=True, segments=12, radius1=r * 0.58, radius2=r * 0.58, depth=0.12)
            bmesh.ops.transform(bm, matrix=Matrix.Translation(Vector(c) + Vector((side * (w / 2 + 0.03), 0, 0))) @ rot, verts=bm.verts)
            self._merge(bm, RIM)

    def _merge(self, bm, ci):
        me = bpy.data.meshes.new("tmp"); bm.to_mesh(me); bm.free()
        start = len(self.bm.faces)
        self.bm.from_mesh(me)
        bpy.data.meshes.remove(me)
        self.bm.faces.ensure_lookup_table()
        new = [self.bm.faces[i] for i in range(start, len(self.bm.faces))]
        self._tag(new, ci)
        for f in new:
            f[self.trim] = -1 if ci is None else ci


def car(spec):
    """spec: L, W, H(body height), cl(clearance), nose, tail (front/rear deck heights above body bottom),
    fr, rr (front/rear rake), cab=(start y, end y, height, front slope, rear slope, width factor), wheel r,
    extras."""
    b = Builder()
    L, W, cl = spec["L"], spec["W"], spec["cl"]
    H, nose, tail = spec["H"], spec["nose"], spec["tail"]
    fr, rr = spec.get("fr", 1.2), spec.get("rr", 0.6)
    y0, y1 = -L / 2, L / 2
    z0 = cl
    body = [(y0, z0 + 0.25), (y0 + 0.3, z0), (y1 - 0.3, z0), (y1, z0 + 0.25), (y1, z0 + tail * 0.75),
            (y1 - rr, z0 + tail), (y0 + fr, z0 + nose), (y0, z0 + nose * 0.6)]
    # make sure the order is counter-clockwise seen from +X (y right, z up) -> reverse if needed
    area = sum(body[i][0] * body[(i + 1) % len(body)][1] - body[(i + 1) % len(body)][0] * body[i][1] for i in range(len(body)))
    if area < 0: body.reverse()
    b.profile(body, W, None, taper=spec.get("taper", 0.9), bevel=spec.get("bevel", 0.55))
    # cabin (glass) + roof (paint)
    cs, ce, ch, cf, cr, cw = spec["cab"]
    base = z0 + min(nose, tail) - 0.15
    top = z0 + max(nose, tail) + ch
    cab = [(cs, base), (ce, base), (ce - cr, top), (cs + cf, top)]
    area = sum(cab[i][0] * cab[(i + 1) % 4][1] - cab[(i + 1) % 4][0] * cab[i][1] for i in range(4))
    if area < 0: cab.reverse()
    b.profile(cab, W * cw, GLASS, taper=0.84, bevel=0.32)
    if spec.get("roof", True):
        rt = 0.22
        roof = [(cs + cf - 0.1, top - 0.05), (ce - cr + 0.1, top - 0.05), (ce - cr - 0.05, top + rt), (cs + cf + 0.05, top + rt)]
        area = sum(roof[i][0] * roof[(i + 1) % 4][1] - roof[(i + 1) % 4][0] * roof[i][1] for i in range(4))
        if area < 0: roof.reverse()
        b.profile(roof, W * cw * 0.9, None, taper=0.95, bevel=0.08)
    # lights and grille
    hz = z0 + nose * 0.62
    tz = z0 + tail * 0.62
    for s in (-1, 1):
        b.box((s * (W / 2 - 0.7), y0 + 0.05, hz), (0.9, 0.2, 0.32), HEAD, 0.04)
        b.box((s * (W / 2 - 0.65), y1 - 0.05, tz), (1.0, 0.2, 0.28), TAIL, 0.04)
    b.box((0, y0 + 0.02, z0 + nose * 0.35), (W * 0.45, 0.16, nose * 0.3), GRILLE, 0.04)
    # wheels
    if not spec.get("hover"):
        r = spec["r"]
        ax = spec.get("axle", L / 2 - r - 0.55)
        for sx in (-1, 1):
            for sy in (-1, 1):
                b.wheel(Vector((sx * (W / 2 - 0.25), sy * ax + spec.get("axle_off", 0), r)), r, spec.get("tw", 0.8))
                fz = r * 2 - 0.3
                b.box((sx * (W / 2 - 0.5), sy * ax + spec.get("axle_off", 0), fz), (1.0, 2 * r + 0.5, 0.65), None, 0.3)
    else:
        b.box((0, 0, cl - 0.35), (W * 0.75, L * 0.7, 0.25), GLOW, 0.08)
        for s in (-1, 1):
            b.box((s * (W / 2 + 0.05), 0, z0 + nose * 0.5), (0.12, L * 0.7, 0.18), GLOW, 0.03)
    # extras
    ex = spec.get("ex", ())
    if "wing" in ex:
        for s in (-1, 1):
            b.box((s * W * 0.3, y1 - 0.7, z0 + tail + 0.35), (0.2, 0.3, 0.7), GRILLE, 0.03)
        b.box((0, y1 - 0.7, z0 + tail + 0.75), (W * 0.95, 0.9, 0.14), None, 0.05)
    if "ducktail" in ex:
        b.box((0, y1 - 0.5, z0 + tail + 0.08), (W * 0.85, 0.7, 0.2), None, 0.08)
    if "rack" in ex:
        for s in (-1, 1):
            b.box((s * W * cw * 0.35, (cs + ce) / 2, top + 0.4), (0.12, (ce - cs) * 0.7, 0.12), GRILLE, 0.02)
    if "scoop" in ex:
        b.box((0, y0 + fr + 1.0, z0 + nose + 0.12), (W * 0.25, 1.2, 0.25), GRILLE, 0.06)
    if "bar" in ex:
        b.box((0, y0 - 0.2, z0 + nose * 0.45), (W * 0.9, 0.25, nose * 0.5), RIM, 0.06)
    if "bed" in ex:  # pickup bed walls
        for s in (-1, 1):
            b.box((s * (W / 2 - 0.2), (ce + y1) / 2, z0 + tail + 0.35), (0.3, (y1 - ce) - 0.3, 0.7), None, 0.06)
        b.box((0, y1 - 0.15, z0 + tail + 0.35), (W - 0.2, 0.3, 0.7), None, 0.06)
    if "fins" in ex:
        for s in (-1, 1):
            b.box((s * (W / 2 - 0.3), y1 - 1.0, z0 + tail + 0.4), (0.15, 1.6, 0.8), None, 0.04)
    if "stripe" in ex:
        b.box((0, 0, z0 + max(nose, tail) + ch + 0.24), (W * cw * 0.2, (ce - cs) * 0.5, 0.06), RIM, 0.02)
        b.box((0, y0 + fr + 1.2, z0 + nose + 0.02), (W * 0.2, 2.4, 0.06), RIM, 0.02)
    return b


# 20 original cars. y: front = negative. cab = (start, end, height, front slope, rear slope, width factor)
CARS = {
    # Common - Starter
    "pebble":   dict(L=7.2, W=4.4, H=2, cl=0.5, nose=1.6, tail=1.9, fr=1.0, rr=0.3, cab=(-1.6, 2.9, 1.7, 0.9, 0.3, 0.86), r=0.85),
    "breeze":   dict(L=8.4, W=4.8, H=2, cl=0.55, nose=1.6, tail=1.9, fr=1.4, rr=0.4, cab=(-1.6, 3.4, 1.6, 1.2, 0.6, 0.86), r=0.9),
    "dash":     dict(L=9.2, W=4.8, H=2, cl=0.5, nose=1.5, tail=1.6, fr=1.6, rr=0.8, cab=(-1.8, 2.4, 1.45, 1.3, 1.1, 0.84), r=0.9),
    # Uncommon - City
    "metro":    dict(L=10.2, W=5.0, H=2, cl=0.55, nose=1.6, tail=1.7, fr=1.8, rr=0.9, cab=(-2.0, 2.7, 1.5, 1.4, 1.2, 0.85), r=0.95, ex=("ducktail",)),
    "tribe":    dict(L=10.0, W=5.4, H=2, cl=0.95, nose=2.0, tail=2.2, fr=1.2, rr=0.4, cab=(-1.8, 4.3, 1.9, 1.0, 0.4, 0.88), r=1.2, ex=("rack",)),
    "hauler":   dict(L=11.5, W=5.4, H=2, cl=1.0, nose=2.1, tail=1.7, fr=1.0, rr=0.3, cab=(-2.4, 0.9, 2.0, 0.8, 0.2, 0.9), r=1.25, ex=("bed", "bar")),
    "wagon":    dict(L=10.6, W=5.0, H=2, cl=0.55, nose=1.5, tail=1.8, fr=1.7, rr=0.3, cab=(-2.0, 4.6, 1.55, 1.4, 0.4, 0.86), r=0.95, ex=("rack",)),
    # Rare - Sport
    "swift":    dict(L=10.0, W=5.0, H=2, cl=0.4, nose=1.2, tail=1.5, fr=2.0, rr=0.9, cab=(-1.6, 2.6, 1.25, 1.6, 1.8, 0.8), r=0.95, ex=("ducktail",)),
    "rally":    dict(L=8.8, W=5.0, H=2, cl=0.6, nose=1.6, tail=1.9, fr=1.4, rr=0.4, cab=(-1.5, 3.2, 1.5, 1.2, 0.5, 0.85), r=1.0, ex=("wing", "scoop")),
    "thunder":  dict(L=11.0, W=5.4, H=2, cl=0.5, nose=1.7, tail=1.6, fr=1.2, rr=0.5, cab=(-0.6, 3.0, 1.35, 1.3, 1.2, 0.8), r=1.1, ex=("scoop", "stripe")),
    "ridge":    dict(L=11.0, W=5.8, H=2, cl=1.2, nose=2.2, tail=2.4, fr=1.0, rr=0.3, cab=(-2.0, 4.8, 2.0, 0.8, 0.3, 0.9), r=1.4, ex=("bar", "rack")),
    # Epic - Supercar
    "viper":    dict(L=11.0, W=5.4, H=2, cl=0.35, nose=1.0, tail=1.5, fr=2.6, rr=0.6, cab=(-1.2, 2.8, 1.1, 1.8, 1.9, 0.75), r=1.0, ex=("wing",)),
    "blade":    dict(L=11.4, W=5.8, H=2, cl=0.3, nose=0.9, tail=1.3, fr=3.0, rr=0.7, cab=(-1.6, 2.2, 1.05, 2.0, 1.6, 0.72), r=1.0, ex=("ducktail",)),
    "fang":     dict(L=10.2, W=5.4, H=2, cl=0.35, nose=1.0, tail=1.3, fr=2.4, rr=0.6, cab=(-0.2, 1.8, 0.8, 0.9, 0.9, 0.7), r=1.0, roof=False, ex=("fins",)),
    # Legendary - Luxury
    "monarch":  dict(L=13.5, W=5.6, H=2, cl=0.55, nose=1.8, tail=1.8, fr=1.6, rr=1.0, cab=(-2.4, 3.8, 1.6, 1.3, 1.3, 0.86), r=1.05, ex=("bar",)),
    "aurora":   dict(L=12.2, W=5.6, H=2, cl=0.4, nose=1.3, tail=1.5, fr=3.2, rr=1.0, cab=(-1.0, 3.6, 1.2, 1.8, 2.0, 0.78), r=1.05, ex=("stripe",)),
    "tempest":  dict(L=11.8, W=6.0, H=2, cl=0.3, nose=0.85, tail=1.35, fr=3.4, rr=0.4, cab=(-1.4, 2.4, 1.0, 2.0, 1.6, 0.7), r=1.05, ex=("wing", "fins")),
    # Mythic
    "phantom":  dict(L=12.4, W=6.0, H=2, cl=0.28, nose=0.8, tail=1.2, fr=3.8, rr=0.5, cab=(-1.8, 2.0, 0.95, 2.2, 1.8, 0.68), r=1.05, ex=("fins", "scoop")),
    "nova":     dict(L=11.6, W=5.8, H=2, cl=0.6, nose=1.0, tail=1.4, fr=3.0, rr=1.2, cab=(-2.4, 3.6, 1.2, 2.6, 2.2, 0.76), r=0.9, tw=0.5, ex=("fins",)),
    # Secret
    "quantum":  dict(L=11.0, W=5.6, H=2, cl=1.3, nose=1.0, tail=1.2, fr=3.2, rr=1.6, cab=(-2.0, 2.8, 1.1, 2.4, 2.0, 0.74), r=0, hover=True, ex=("fins",)),
}


def build():
    c = bpy.data.collections.get(COLL) or bpy.data.collections.new(COLL)
    if c.name not in bpy.context.scene.collection.children:
        bpy.context.scene.collection.children.link(c)
    for o in list(c.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    trim_mat, paint_mat = palette()
    obs, meta = [], {}
    for idx, (cid, spec) in enumerate(CARS.items()):
        b = car(spec)
        bm = b.bm
        layer = bm.faces.layers.int.get("trim")
        for part, keep in (("Body", lambda v: v == -1), ("Trim", lambda v: v != -1)):
            bm2 = bm.copy()
            l2 = bm2.faces.layers.int.get("trim")
            bmesh.ops.delete(bm2, geom=[f for f in bm2.faces if not keep(f[l2])], context="FACES")
            me = bpy.data.meshes.new(f"{cid}_{part}")
            bm2.to_mesh(me); bm2.free()
            me.materials.append(paint_mat if part == "Body" else trim_mat)
            for p in me.polygons:
                p.use_smooth = True
            try:
                me.set_sharp_from_angle(angle=math.radians(40))
            except Exception:
                pass
            ob = bpy.data.objects.new(f"{cid}_{part}", me)
            c.objects.link(ob)
            vs = [v.co for v in me.vertices]
            mn = [min(v[i] for v in vs) for i in range(3)]; mx = [max(v[i] for v in vs) for i in range(3)]
            cen = [(mn[i] + mx[i]) / 2 for i in range(3)]
            meta[ob.name] = {"center": [-cen[0], cen[2], cen[1]], "tris": sum(len(p.vertices) - 2 for p in me.polygons),
                             "length": spec["L"], "width": spec["W"]}
            obs.append((idx, ob))
        bm.free()
    bpy.ops.object.select_all(action="DESELECT")
    for _, o in obs:
        o.location = (0, 0, 0); o.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, "cars2.fbx"), use_selection=True, object_types={'MESH'},
        global_scale=1.0, apply_unit_scale=True, apply_scale_options='FBX_SCALE_UNITS',
        axis_forward='-Z', axis_up='Y', bake_space_transform=True, use_mesh_modifiers=True,
        mesh_smooth_type='FACE', use_triangles=True, colors_type='NONE', add_leaf_bones=False,
        bake_anim=False, path_mode='COPY', embed_textures=True)
    with open(os.path.join(OUT, "car2_meta.json"), "w") as f:
        json.dump(meta, f, indent=1)
    for idx, o in obs:  # contact sheet layout
        o.location = ((idx % 5) * 16 - 32, -60 - (idx // 5) * 16, 0)
    print({k: v["tris"] for k, v in meta.items()})


build()
