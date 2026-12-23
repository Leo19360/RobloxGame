"""Throw the Car : voitures en maillages lisses (style cartoon Roblox), modélisées dans Blender.

Remplace le rendu « pièces studs » des 36 voitures de la collection par de vrais maillages :
carrosserie lissée (sections + subdivision), passages de roue creusés, ailes bombées, vitres,
phares et bandes posés sur la carrosserie (plaques qui épousent la surface), roues détaillées
(pneu, jante à rayons, disque, étrier), pièces arrondies (biseaux) partout.

Chaque voiture est découpée en « rôles » (une couleur + un matériau Roblox) : un MeshPart par rôle.
La couleur n'est pas dans le maillage : le jeu la pose (Config/CarMeshKit.luau, généré ici), ce
qui permet de garder une seule texture-free pipeline et de reteinter sans réimporter.

Repère Blender : x à droite, y = longueur (avant de la voiture vers -Y), z en haut, 1 unité = 1 stud.
Origine au sol, au centre de la voiture.

Usage :
  ~/bvenv/bin/python blender/carmesh.py                      # toutes les voitures : FBX + Luau
  ~/bvenv/bin/python blender/carmesh.py --only=a,b            # quelques voitures
  ~/bvenv/bin/python blender/carmesh.py --render              # + rendus (assets/renders/carmesh)
  ~/bvenv/bin/python blender/carmesh.py --sheets              # + planches par zone
  ... --set=ext (carmesh_models2 : 80 voitures) ou --set=special (carmesh_models3 : hypercar, pass de combat)
"""
import json
import math
from contextlib import contextmanager
import os
import sys

import bpy  # noqa: I001 (bpy avant bmesh)
import bmesh
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "assets", "carmesh")
RENDER_DIR = os.environ.get("CAR_RENDERS") or os.path.join(ROOT, "assets", "renders", "carmesh")
LUAU_OUT = os.path.join(ROOT, "src", "shared", "Config", "CarMeshKit.luau")
LUAU_OUT_EXT = os.path.join(ROOT, "src", "shared", "Config", "CarMeshKitExt.luau")
LUAU_OUT_SPECIAL = os.path.join(ROOT, "src", "shared", "Config", "CarMeshKitSpecial.luau")
ROSTER_OUT_EXT = os.path.join(ROOT, "src", "shared", "Config", "CarRosterExt.luau")

# Matériaux Roblox : P SmoothPlastic, N Neon, G Glass, M Metal, F Foil, S Slate, W Wood, C Concrete,
# I Ice, R métal brossé (DiamondPlate rendu lisse), K plastique mat (Plastic)
MAT_NAMES = {"P": "SmoothPlastic", "N": "Neon", "G": "Glass", "M": "Metal", "F": "Foil", "S": "Slate",
             "W": "Wood", "C": "Concrete", "I": "Ice", "K": "Plastic", "B": "Basalt", "Y": "Sand"}

# ------------------------------------------------------------------ couleurs communes
TYRE = (34, 34, 38)
BLACK = (24, 24, 28)
DARK = (48, 50, 58)
GREY = (124, 128, 138)
CHROME = (214, 220, 230)
GLASS = (30, 42, 60)
HEAD = (255, 250, 226)
TAIL = (255, 36, 44)
AMBER = (255, 158, 36)
DETAIL = os.environ.get("CAR_DETAIL", "1") != "0"  # finitions réalistes (18/12) : écrous, flancs de pneu, détails de carrosserie
SUBD = int(os.environ.get("CAR_SUBD", "1" if DETAIL else "0"))  # caisses lissées (subdivision, arêtes vives gardées)
# plaques : EXACT pour les deux premiers lots, MANIFOLD (même rendu, bien plus rapide) pour les voitures à part
SOLVER = os.environ.get("CAR_SOLVER", "MANIFOLD" if "--set=special" in sys.argv else "EXACT")
CAB_SUBD = int(os.environ.get("CAR_CAB_SUBD", "0"))  # cabines : vitrage net (la subdivision déborde les vitres sur le toit)
GOLD = (240, 190, 70)
WHITE = (246, 246, 250)


def tone(c, k):
    """k > 0 éclaircit, k < 0 assombrit."""
    if k >= 0:
        return tuple(v + (255 - v) * k for v in c)
    return tuple(v * (1 + k) for v in c)


def mix(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def lin(c):
    return tuple((max(0, min(255, v)) / 255) ** 2.2 for v in c)


# ------------------------------------------------------------------ courbes 1D
def smooth01(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def keys_at(keys, t):
    """keys : [(t, valeur), ...] triées ; interpolation douce (Catmull-Rom monotone simplifiée)."""
    if t <= keys[0][0]:
        return keys[0][1]
    if t >= keys[-1][0]:
        return keys[-1][1]
    for i in range(len(keys) - 1):
        (t0, v0), (t1, v1) = keys[i], keys[i + 1]
        if t0 <= t <= t1:
            u = (t - t0) / max(1e-9, t1 - t0)
            # tangentes de Catmull-Rom, limitées pour éviter les dépassements
            vm = keys[i - 1][1] if i > 0 else v0
            vp = keys[i + 2][1] if i + 2 < len(keys) else v1
            m0 = (v1 - vm) / 2
            m1 = (vp - v0) / 2
            lo, hi = min(v0, v1), max(v0, v1)
            if (v1 - v0) * m0 <= 0:
                m0 = 0
            if (v1 - v0) * m1 <= 0:
                m1 = 0
            u2, u3 = u * u, u * u * u
            v = (2 * u3 - 3 * u2 + 1) * v0 + (u3 - 2 * u2 + u) * m0 + (-2 * u3 + 3 * u2) * v1 + (u3 - u2) * m1
            return max(lo, min(hi, v)) if abs(v1 - v0) > 1e-9 else v0
    return keys[-1][1]


def gauss(x, c, w):
    return math.exp(-((x - c) / w) ** 2)


# ------------------------------------------------------------------ formes 2D
def rrect(cx, cy, w, h, r, n=4):
    """Rectangle arrondi (sens trigo)."""
    r = min(r, w / 2 - 1e-3, h / 2 - 1e-3)
    pts = []
    for (ox, oy, a0) in ((w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180), (w / 2 - r, -h / 2 + r, 270)):
        for k in range(n + 1):
            a = math.radians(a0 + 90 * k / n)
            pts.append((cx + ox + r * math.cos(a), cy + oy + r * math.sin(a)))
    return pts


def ellipse(cx, cy, rx, ry, n=24, a0=0.0):
    return [(cx + rx * math.cos(a0 + 2 * math.pi * k / n), cy + ry * math.sin(a0 + 2 * math.pi * k / n)) for k in range(n)]


def chaikin(pts, it=2, closed=True):
    for _ in range(it):
        out = []
        n = len(pts)
        rng = range(n) if closed else range(n - 1)
        if not closed:
            out.append(pts[0])
        for i in rng:
            a, b = pts[i], pts[(i + 1) % n]
            out.append((a[0] * 0.75 + b[0] * 0.25, a[1] * 0.75 + b[1] * 0.25))
            out.append((a[0] * 0.25 + b[0] * 0.75, a[1] * 0.25 + b[1] * 0.75))
        if not closed:
            out.append(pts[-1])
        pts = out
    return pts


def ccw(pts):
    a = sum(pts[i][0] * pts[(i + 1) % len(pts)][1] - pts[(i + 1) % len(pts)][0] * pts[i][1] for i in range(len(pts)))
    return pts if a > 0 else list(reversed(pts))


# ------------------------------------------------------------------ voiture en cours
class Car:
    """Une voiture : des objets Blender, chacun avec un rôle (couleur + matériau)."""

    def __init__(self, cid, name, rarity, zone, weight=50, mult=1.0):
        self.id, self.name, self.rarity, self.zone = cid, name, rarity, zone
        self.weight, self.mult = weight, mult
        self.roles = {}      # rôle -> (rgb, code matériau, transparence, reflet)
        self.objs = []
        self.coll = bpy.data.collections.new("car_" + cid)
        bpy.context.scene.collection.children.link(self.coll)
        self.paint = (200, 40, 40)
        self.fx = {}         # effets du jeu (lumière, particules) : copiés dans le Luau
        # Animations (jouées par le client, CarAnimator) : groupes de pièces qui bougent autour d'un pivot.
        # Chaque groupe devient ses propres MeshParts <id>_<rôle>__<groupe>.
        self.anims = {}      # groupe -> {kind, pivot, axis, paramètres}
        self.cur_anim = None
        self._acount = {}
        self.wheels = []     # (x, y, z, r, w) : les pièces dans le volume d'une roue tournent avec elle
        self.emits = []      # émetteurs de particules (fumée, feu, étincelles) posés par le jeu
        self.no_wheel = False  # pièces créées dans c.fixed() : jamais emportées par une roue

    # -- animations
    @contextmanager
    def anim(self, base, kind, pivot, axis=(0, 0, 1), **p):
        """Tout ce qui est créé dans ce bloc forme un groupe animé (pivot et axe en repère Blender)."""
        n = self._acount.get(base, 0) + 1
        self._acount[base] = n
        name = base + str(n)
        ax = Vector(axis).normalized()
        self.anims[name] = dict(kind=kind, pivot=tuple(pivot), axis=(ax.x, ax.y, ax.z), **p)
        prev = self.cur_anim
        self.cur_anim = name
        try:
            yield name
        finally:
            self.cur_anim = prev

    @contextmanager
    def fixed(self):
        """Pièces proches d'une roue mais fixes (suspensions, ressorts) : elles ne tournent pas avec elle."""
        prev = self.no_wheel
        self.no_wheel = True
        try:
            yield
        finally:
            self.no_wheel = prev

    def emit(self, kind, pos, d=(0, 0, 1), **p):
        dv = Vector(d).normalized()
        self.emits.append(dict(kind=kind, pos=tuple(pos), dir=(dv.x, dv.y, dv.z), **p))

    def wheel_spot(self, x, y, z, r, w):
        self.wheels.append((x, y, z, r, w))

    # -- rôles
    def role(self, name, rgb, mat="P", transp=0.0, refl=0.0):
        rgb = tuple(int(max(0, min(255, round(v)))) for v in rgb)
        self.roles[name] = (rgb, mat, transp, refl)
        return name

    def _mat(self, role):
        key = self.id + "/" + role
        m = bpy.data.materials.get(key)
        if not m:
            m = bpy.data.materials.new(key)
        return m

    def _link(self, ob, role):
        assert role in self.roles, (self.id, role)
        ob.data.materials.clear()
        ob.data.materials.append(self._mat(role))
        if self.cur_anim:
            ob["anim"] = self.cur_anim
        if self.no_wheel:
            ob["nowheel"] = 1
        self.coll.objects.link(ob)
        self.objs.append(ob)
        return ob

    def mesh_obj(self, bm, role, name="p", smooth=True):
        me = bpy.data.meshes.new(name)
        if smooth:
            for f in bm.faces:
                f.smooth = True
        bm.to_mesh(me)
        bm.free()
        ob = bpy.data.objects.new(name, me)
        return self._link(ob, role)

    # -- primitives arrondies
    def box(self, c, s, role, R=None, bevel=0.12, seg=3, mirror=False):
        """Boîte arrondie : centre c, tailles s, rotation R (Matrix 3x3 ou 4x4)."""
        out = []
        for sx in ((1, -1) if mirror and abs(c[0]) > 1e-4 else (1,)):
            bm = bmesh.new()
            r = bmesh.ops.create_cube(bm, size=1.0)
            bmesh.ops.scale(bm, vec=Vector(s), verts=r["verts"])
            b = min(bevel, min(s) * 0.48)
            if b > 0.005:
                bmesh.ops.bevel(bm, geom=list(bm.edges), offset=b, segments=seg, profile=0.5, affect="EDGES", clamp_overlap=True)
            M = Matrix.Translation(Vector((c[0] * sx, c[1], c[2])))
            if R is not None:
                RR = R.to_4x4() if len(R) == 3 else R
                if sx < 0:
                    S = Matrix.Diagonal((-1, 1, 1, 1))
                    RR = S @ RR @ S
                M = M @ RR
            bmesh.ops.transform(bm, matrix=M, verts=bm.verts)
            ob = self.mesh_obj(bm, role)
            ob.data.set_sharp_from_angle(angle=math.radians(35)) if hasattr(ob.data, "set_sharp_from_angle") else None
            out.append(ob)
        return out[0] if len(out) == 1 else out

    def cyl(self, c, r, depth, role, axis="X", segs=20, bevel=0.05, r2=None, R=None, mirror=False, cap=True):
        out = []
        for sx in ((1, -1) if mirror and abs(c[0]) > 1e-4 else (1,)):
            bm = bmesh.new()
            res = bmesh.ops.create_cone(bm, cap_ends=cap, cap_tris=False, segments=segs, radius1=r, radius2=r if r2 is None else r2, depth=depth)
            if bevel > 0.004 and cap:
                caps = [e for e in bm.edges if len(e.link_faces) == 2 and any(len(f.verts) > 4 for f in e.link_faces)]
                bmesh.ops.bevel(bm, geom=caps, offset=min(bevel, depth * 0.45, r * 0.45), segments=2, profile=0.5, affect="EDGES", clamp_overlap=True)
            base = {"X": Matrix.Rotation(math.radians(90), 4, "Y"), "Y": Matrix.Rotation(math.radians(90), 4, "X"), "Z": Matrix.Identity(4)}[axis]
            M = Matrix.Translation(Vector((c[0] * sx, c[1], c[2])))
            if R is not None:
                RR = R.to_4x4() if len(R) == 3 else R
                if sx < 0:
                    S = Matrix.Diagonal((-1, 1, 1, 1))
                    RR = S @ RR @ S
                M = M @ RR
            bmesh.ops.transform(bm, matrix=M @ base, verts=bm.verts)
            out.append(self.mesh_obj(bm, role))
        return out[0] if len(out) == 1 else out

    def ball(self, c, rad, role, segs=16, mirror=False):
        out = []
        rad = rad if isinstance(rad, (tuple, list)) else (rad, rad, rad)
        for sx in ((1, -1) if mirror and abs(c[0]) > 1e-4 else (1,)):
            bm = bmesh.new()
            bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=max(6, segs // 2), radius=1.0)
            bmesh.ops.scale(bm, vec=Vector(rad), verts=bm.verts)
            bmesh.ops.translate(bm, vec=Vector((c[0] * sx, c[1], c[2])), verts=bm.verts)
            out.append(self.mesh_obj(bm, role))
        return out[0] if len(out) == 1 else out

    def tube(self, pts, radius, role, fillet=0.35, segs=10, mirror=False, closed=False, caps=True):
        """Tube lisse le long d'une polyligne, coins arrondis (arceaux, barres, pare-buffle)."""
        out = []
        for sx in ((1, -1) if mirror else (1,)):
            P = [Vector((p[0] * sx, p[1], p[2])) for p in pts]
            path = fillet_path(P, fillet, closed)
            cu = bpy.data.curves.new("tube", "CURVE")
            cu.dimensions = "3D"
            cu.bevel_depth = radius
            cu.bevel_resolution = max(1, segs // 4 - 1)
            cu.use_fill_caps = caps
            sp = cu.splines.new("POLY")
            sp.points.add(len(path) - 1)
            for i, p in enumerate(path):
                sp.points[i].co = (p.x, p.y, p.z, 1)
            sp.use_cyclic_u = closed
            ob = bpy.data.objects.new("tube", cu)
            self.coll.objects.link(ob)
            me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
            bpy.data.objects.remove(ob, do_unlink=True)
            bpy.data.curves.remove(cu)
            ob2 = bpy.data.objects.new("tube", me)
            for p in me.polygons:
                p.use_smooth = True
            out.append(self._link(ob2, role))
        return out[0] if len(out) == 1 else out

    def lathe(self, prof, c, role, axis="X", segs=24, R=None, mirror=False, smooth=True):
        """Solide de révolution : prof = [(rayon, position le long de l'axe), ...] du centre vers le bord."""
        out = []
        for sx in ((1, -1) if mirror and abs(c[0]) > 1e-4 else (1,)):
            bm = bmesh.new()
            rings = []
            for k in range(segs):
                a = 2 * math.pi * k / segs
                ring = []
                for (rr, ax) in prof:
                    ring.append(bm.verts.new((ax, rr * math.cos(a), rr * math.sin(a))))
                rings.append(ring)
            n = len(prof)
            for k in range(segs):
                A, B = rings[k], rings[(k + 1) % segs]
                for j in range(n - 1):
                    if prof[j][0] < 1e-5 and prof[j + 1][0] < 1e-5:
                        continue
                    vs = [A[j], A[j + 1], B[j + 1], B[j]]
                    if prof[j][0] < 1e-5:
                        vs = [A[j], A[j + 1], B[j + 1]]
                    elif prof[j + 1][0] < 1e-5:
                        vs = [A[j], A[j + 1], B[j]]
                    try:
                        bm.faces.new(vs)
                    except ValueError:
                        pass
            bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            base = {"X": Matrix.Identity(4), "Y": Matrix.Rotation(math.radians(90), 4, "Z"), "Z": Matrix.Rotation(math.radians(-90), 4, "Y")}[axis]
            M = Matrix.Translation(Vector((c[0] * sx, c[1], c[2])))
            if R is not None:
                RR = R.to_4x4() if len(R) == 3 else R
                if sx < 0:
                    S = Matrix.Diagonal((-1, 1, 1, 1))
                    RR = S @ RR @ S
                M = M @ RR
            if sx < 0 and axis == "X":
                M = M @ Matrix.Diagonal((-1, 1, 1, 1))
            bmesh.ops.transform(bm, matrix=M @ base, verts=bm.verts)
            if sx < 0 and axis == "X":
                bmesh.ops.reverse_faces(bm, faces=bm.faces)
            ob = self.mesh_obj(bm, role, smooth=smooth)
            if hasattr(ob.data, "set_sharp_from_angle"):
                ob.data.set_sharp_from_angle(angle=math.radians(40))
            out.append(ob)
        return out[0] if len(out) == 1 else out

    def prism(self, poly, plane, a0, a1, role, bevel=0.06, seg=2, mirror=False):
        """Pièce plate épaisse : polygone 2D dans un plan ('yz' profil de côté, 'xz' vue de face,
        'xy' vue de dessus), extrudé de a0 à a1 le long du 3e axe. Bords arrondis."""
        out = []
        poly = ccw(poly)
        for sx in ((1, -1) if mirror else (1,)):
            bm = bmesh.new()
            vs0, vs1 = [], []
            for (u, v) in poly:
                for (lst, a) in ((vs0, a0), (vs1, a1)):
                    if plane == "yz":
                        p = (a, u, v)
                    elif plane == "xz":
                        p = (u, a, v)
                    else:
                        p = (u, v, a)
                    lst.append(bm.verts.new((p[0] * sx, p[1], p[2])))
            n = len(poly)
            bm.faces.new(list(reversed(vs0)))
            bm.faces.new(vs1)
            for i in range(n):
                j = (i + 1) % n
                bm.faces.new([vs0[i], vs0[j], vs1[j], vs1[i]])
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            if bevel > 0.004:
                cap_edges = [e for e in bm.edges if any(len(f.verts) > 4 for f in e.link_faces)]
                bmesh.ops.bevel(bm, geom=cap_edges, offset=min(bevel, abs(a1 - a0) * 0.45), segments=seg, profile=0.5, affect="EDGES", clamp_overlap=True)
            ob = self.mesh_obj(bm, role)
            if hasattr(ob.data, "set_sharp_from_angle"):
                ob.data.set_sharp_from_angle(angle=math.radians(40))
            out.append(ob)
        return out[0] if len(out) == 1 else out

    def wing(self, y, z, span, chord, role, th=0.22, tilt=10, plate_role=None, plate_h=0.7, posts_role=None,
             post_x=None, post_h=0.8, post_y=None, swan=False):
        """Aileron arrière : profil d'aile arrondi, dérives, montants."""
        prof = []
        for k in range(13):
            u = k / 12
            yy = -chord / 2 + chord * u
            tt = th * (0.35 + 0.65 * math.sin(math.pi * min(1, u * 1.15)) ** 0.7) / 2
            prof.append((yy, tt))
        poly = [(p[0], p[1]) for p in prof] + [(p[0], -p[1]) for p in reversed(prof)]
        a = math.radians(tilt)
        poly = [(yy * math.cos(a) + zz * math.sin(a) + y, -yy * math.sin(a) + zz * math.cos(a) + z) for (yy, zz) in poly]
        # le plan et ses dérives forment un groupe animé : ils basculent autour du bord d'attaque
        # (aérofrein au freinage, salut au démarrage ; Controllers/CarAnimator, kind « spoiler »)
        with self.anim("spoiler", "spoiler", (0, y - chord * 0.42, z), (1, 0, 0), amp=18):
            self.prism(poly, "yz", -span / 2, span / 2, role, bevel=0.05)
            pr = plate_role or role
            plate = rrect(y + 0.05, z - plate_h * 0.25, chord + 0.35, plate_h, 0.2)
            self.prism(plate, "yz", span / 2 - 0.02, span / 2 + 0.12, pr, bevel=0.04, mirror=True)
        if posts_role:
            px = post_x if post_x is not None else span * 0.3
            py = post_y if post_y is not None else y + 0.1
            if swan:
                self.tube([(px, py + 0.2, z + 0.05), (px, py - 0.2, z + 0.25), (px, py - 0.7, z - post_h)], 0.09, posts_role, mirror=True)
            else:
                poly2 = [(py - 0.28, z - post_h), (py + 0.32, z - post_h), (py + 0.2, z), (py - 0.2, z)]
                self.prism(poly2, "yz", px - 0.07, px + 0.07, posts_role, bevel=0.03, mirror=True)

    # -- regroupement final
    def finalize(self, tri_report=True):
        """Applique les modificateurs, fusionne par rôle : un objet par rôle nommé <id>_<rôle>."""
        dg = bpy.context.evaluated_depsgraph_get()
        by_role = {}
        for ob in self.objs:
            if ob.name not in bpy.data.objects:
                continue
            me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
            role = ob.data.materials[0].name.split("/", 1)[1] if ob.data.materials else "paint"
            me.transform(ob.matrix_world)
            grp = ob.get("anim")
            if grp is None and not ob.get("nowheel") and role not in ("caliper", "well") and len(me.vertices):
                grp = self._wheel_of(me)
            by_role.setdefault((role, grp), []).append(me)
        for ob in list(self.coll.objects):
            bpy.data.objects.remove(ob, do_unlink=True)
        for i, (x, y, z, r, w) in enumerate(self.wheels):
            self.anims["w%d" % (i + 1)] = dict(kind="wheel", pivot=(x, y, z), axis=(1.0, 0.0, 0.0), r=r)
        used = {g for (_, g) in by_role if g}
        self.anims = {k: v for k, v in self.anims.items() if k in used}
        result = {}
        for (role, grp), meshes in by_role.items():
            bm = bmesh.new()
            for me in meshes:
                bm.from_mesh(me)
                bpy.data.meshes.remove(me)
            bmesh.ops.triangulate(bm, faces=bm.faces)
            # Ombrage : lisse sur les pentes douces (plus de damier de triangles sur les capots),
            # arêtes vives au-delà de SMOOTH_ANGLE (les facettes du style low-poly restent nettes).
            # Les arêtes vives sont dédoublées pour que Roblox garde les mêmes normales.
            sharp = [e for e in bm.edges if not e.is_manifold or e.calc_face_angle(math.pi) > SMOOTH_ANGLE]
            bmesh.ops.split_edges(bm, edges=sharp)
            for f in bm.faces:
                f.smooth = True
            key = role if not grp else role + "__" + grp
            me = bpy.data.meshes.new(self.id + "_" + key)
            bm.to_mesh(me)
            bm.free()
            me.materials.clear()
            me.materials.append(self._mat(role))
            ob = bpy.data.objects.new(self.id + "_" + key, me)
            self.coll.objects.link(ob)
            result[key] = ob
        self.final = result
        return result

    def _wheel_of(self, me):
        """Groupe de la roue qui contient entièrement ce maillage (pneu, jante, crampons...), sinon None."""
        xs = [v.co.x for v in me.vertices]
        for i, (x, y, z, r, w) in enumerate(self.wheels):
            if min(xs) < x - w / 2 - 0.6 or max(xs) > x + w / 2 + 0.6:
                continue
            lim = (r * 1.12) ** 2
            if all((v.co.y - y) ** 2 + (v.co.z - z) ** 2 <= lim for v in me.vertices):
                return "w%d" % (i + 1)
        return None

    def tris(self):
        return sum(len(o.data.polygons) for o in self.final.values())


def fillet_path(P, rad, closed=False):
    """Arrondit les coins d'une polyligne 3D (arc approché, 4 points par coin)."""
    if len(P) < 3 or rad <= 0:
        return P
    out = [] if closed else [P[0]]
    n = len(P)
    idx = range(n) if closed else range(1, n - 1)
    for i in idx:
        a, b, c = P[i - 1], P[i], P[(i + 1) % n]
        da, dc = (a - b), (c - b)
        la, lc = da.length, dc.length
        if la < 1e-6 or lc < 1e-6:
            out.append(b)
            continue
        r = min(rad, la * 0.45, lc * 0.45)
        p0 = b + da.normalized() * r
        p2 = b + dc.normalized() * r
        for k in range(5):
            t = k / 4
            out.append(p0 * (1 - t) ** 2 + b * 2 * t * (1 - t) + p2 * t * t)
    if not closed:
        out.append(P[-1])
    return out


SMOOTH_ANGLE = math.radians(float(os.environ.get("CAR_SMOOTH", "28")))


# ------------------------------------------------------------------ carrosserie
class Body:
    """Caisse lissée : sections le long de la longueur, ailes bombées, passages de roue creusés.

    L, W : longueur et largeur hors tout (sans les ailes) ; ride : garde au sol ;
    top / bot : clés (t, z) du dessus (capot, pavillon arrière) et du dessous ; t = 0 avant, 1 arrière ;
    width : clés (t, facteur de largeur) ; axles : (t avant, t arrière) ; r : rayon des roues ;
    flare : bombé des ailes ; shoulder : hauteur de l'épaule (0..1 du flanc) ; round : arrondi
    du dessus (0 caisse carrée, 1 très ronde) ; tumble : rentrée du haut des flancs.
    """

    def __init__(self, car, L, W, r, axles=(0.18, 0.8), ride=0.5, top=None, bot=None, width=None,
                 flare=0.22, shoulder=0.62, round_=0.5, tumble=0.06, crown=0.05, arch_gap=0.28,
                 role="paint", well="well", rings=None, crease=0.6, cuts=(), extra_arches=(), arch_r=None,
                 front_round=1.0, sections=None, subd=0, fender_h=0.0, fender_w=0.085, well_x=None, fender_max=1.0, rs=None, mat_role=None):
        self.car, self.L, self.W, self.r = car, L, W, r
        subd = max(subd, SUBD)
        self.rs = rs or (r, r)
        self.axles = axles
        self.ride = ride
        self.top_keys = top
        self.bot_keys = bot or [(0.0, ride + 0.55), (0.06, ride + 0.22), (0.14, ride), (0.88, ride), (0.95, ride + 0.22), (1.0, ride + 0.5)]
        self.width_keys = width or [(0.0, 0.82), (0.04, 0.94), (0.12, 0.985), (0.5, 1.0), (0.9, 0.98), (0.97, 0.92), (1.0, 0.84)]
        self.flare, self.shoulder, self.round, self.tumble, self.crown = flare, shoulder, round_, tumble, crown
        self.fender_h, self.fender_w = fender_h, fender_w
        self.arch_gap = arch_gap
        self.fender_max = fender_max
        self.role = role = mat_role or role
        hw0 = W / 2
        self.hw0 = hw0
        ts = set(sections or [0.0, 0.015, 0.04, 0.08, 0.13, 0.2, 0.28, 0.36, 0.44, 0.52, 0.6, 0.68, 0.75, 0.82, 0.88, 0.93, 0.965, 0.985, 1.0])
        ar_ = r + arch_gap
        for a in axles:
            for d in (0, ar_ * 0.3, ar_ * 0.55, ar_ * 0.8, ar_ * 1.0, ar_ * 1.25, ar_ * 1.6):
                for sg in (-1, 1):
                    if 0 < a + sg * d / L < 1:
                        ts.add(round(a + sg * d / L, 4))
        self.ts = sorted(ts)
        rings_v = []
        for t in self.ts:
            half = self.half(t)
            full = half + [(-x, z) for x, z in reversed(half[1:-1])]
            rings_v.append([Vector((x, self.y(t), z)) for x, z in full])
        n = len(rings_v[0])
        self.n = n
        bm = bmesh.new()
        vs = [[bm.verts.new(p) for p in ring] for ring in rings_v]
        for i in range(len(vs) - 1):
            for j in range(n):
                a, b = vs[i][j], vs[i][(j + 1) % n]
                c, d = vs[i + 1][(j + 1) % n], vs[i + 1][j]
                bm.faces.new([a, d, c, b])
        bm.faces.new(list(reversed(vs[0])))
        bm.faces.new(vs[-1])
        bm.edges.ensure_lookup_table()
        # arêtes vives : épaule (caractère cartoon net) et bas de caisse
        try:
            cl = bm.edges.layers.float.new("crease_edge")
        except Exception:
            cl = None
        hn = len(self.half(0.5))
        sh_idx = (4, n - 4)
        if cl is not None:
            for i in range(len(vs) - 1):
                for j in sh_idx:
                    e = bm.edges.get([vs[i][j], vs[i + 1][j]])
                    if e:
                        e[cl] = crease
                for j in (1, n - 1):
                    e = bm.edges.get([vs[i][j], vs[i + 1][j]])
                    if e:
                        e[cl] = 0.85
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        ob = car.mesh_obj(bm, role, "body", smooth=subd > 0)
        if subd > 0:
            sub = ob.modifiers.new("sub", "SUBSURF")
            sub.levels = subd
            sub.render_levels = subd
        self.obj = ob
        self.cutters = []
        # passages de roue
        x_in = well_x if well_x is not None else W / 2 - 1.65
        for k, a in enumerate(list(axles) + list(extra_arches)):
            rad = self.rs[k] if k < 2 else r
            ar = (arch_r or rad) + arch_gap
            for sx in (-1, 1):
                self.cut_cyl((sx * (x_in + W / 2 + 3) / 2, self.y(a), rad - 0.02), ar, W / 2 + 3 - x_in, well)
        for c in cuts:
            self.cut_box(*c)
        _ = hn

    # coordonnées
    def y(self, t):
        return -self.L / 2 + t * self.L

    def t_of(self, y):
        return (y + self.L / 2) / self.L

    def top(self, t):
        return keys_at(self.top_keys, t)

    def bot(self, t):
        return keys_at(self.bot_keys, t)

    def hw(self, t):
        f = self.flare * max(gauss(t, self.axles[0], 0.075), gauss(t, self.axles[1], 0.075))
        return self.hw0 * keys_at(self.width_keys, t) - self.flare + f

    def fender(self, t):
        """Hauteur des ailes (bossages au-dessus des roues), 0 loin des roues."""
        if self.fender_h <= 0:
            return 0.0
        best = 0.0
        for a, rad in zip(self.axles, self.rs):
            ar = rad + self.arch_gap
            d = abs(t - a) * self.L
            g = 1 - smooth01((d - ar * 0.55) / (ar * 0.45 + self.fender_w * 12))
            best = max(best, (2 * rad - 0.02 + self.arch_gap + self.fender_h) * g)
        return best

    def half(self, t):
        zt, zb = self.top(t), self.bot(t)
        hw = self.hw(t)
        h = max(0.2, zt - zb)
        rd = self.round
        fz = max(zt, min(self.fender(t), zt + self.fender_max))
        zs = min(zb + self.shoulder * max(h, fz - zb), fz - 0.12)
        top_hw = hw * (1 - self.tumble - 0.1 * rd)
        # capot plat entre les ailes : le bossage ne monte qu'à partir de « inner » (arête nette)
        inner = hw * (0.6 - 0.05 * rd)
        mid = inner + (top_hw - inner) * 0.35
        return [(0.0, zb), (hw * 0.84, zb), (hw, zb + 0.16 * h), (hw, zb + 0.5 * (zs - zb)), (hw * 0.985, zs),
                (top_hw, fz - 0.02 - 0.06 * rd * h), (mid, zt + (fz - zt) * 0.72), (inner, zt), (0.0, zt + self.crown * hw * 0.4)]

    # découpes (booléens)
    def _cut(self, bm, role, op="DIFFERENCE"):
        c = self.car.mesh_obj(bm, role, "cut", smooth=False)
        self.car.objs.remove(c)
        c.hide_render = True
        c.display_type = "WIRE"
        mod = self.obj.modifiers.new("cut", "BOOLEAN")
        mod.object = c
        mod.operation = op
        mod.solver = "EXACT"
        mod.material_mode = "TRANSFER"
        self.cutters.append(c)
        return c

    def cut_cyl(self, c, rad, depth, role, segs=40):
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=segs, radius1=rad, radius2=rad, depth=depth)
        bmesh.ops.transform(bm, matrix=Matrix.Translation(Vector(c)) @ Matrix.Rotation(math.radians(90), 4, "Y"), verts=bm.verts)
        return self._cut(bm, role)

    def cut_box(self, c, s, role, bevel=0.15):
        bm = bmesh.new()
        r = bmesh.ops.create_cube(bm, size=1.0)
        bmesh.ops.scale(bm, vec=Vector(s), verts=r["verts"])
        if bevel > 0:
            bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=2, affect="EDGES", clamp_overlap=True)
        bmesh.ops.translate(bm, vec=Vector(c), verts=bm.verts)
        return self._cut(bm, role)

    def bake(self):
        """Fige la caisse (modificateurs appliqués) et prépare le lancer de rayons."""
        dg = bpy.context.evaluated_depsgraph_get()
        me = bpy.data.meshes.new_from_object(self.obj.evaluated_get(dg))
        self.obj.modifiers.clear()
        old = self.obj.data
        self.obj.data = me
        bpy.data.meshes.remove(old)
        for c in self.cutters:
            bpy.data.objects.remove(c, do_unlink=True)
        self.cutters = []
        self.bvh = BVHTree.FromObject(self.obj, bpy.context.evaluated_depsgraph_get())
        self._shells = {}
        return self

    def hit(self, o, d, dist=60):
        loc, nor, idx, dd = self.bvh.ray_cast(Vector(o), Vector(d).normalized(), dist)
        return loc, nor

    def z_at(self, x, t):
        loc, nor = self.hit((x, self.y(t), 30), (0, 0, -1))
        return loc.z if loc else self.top(t)

    def x_at(self, t, z):
        loc, nor = self.hit((30, self.y(t), z), (-1, 0, 0))
        return loc.x if loc else self.hw(t)

    # plaques qui épousent la surface (phares, vitres, bandes, grilles)
    def shell(self, lift, th):
        key = (round(lift, 4), round(th, 4))
        if key in self._shells:
            return self._shells[key]
        bm = bmesh.new()
        bm.from_mesh(self.obj.data)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        for v in bm.verts:
            v.co += v.normal * lift
        res = bmesh.ops.solidify(bm, geom=bm.faces, thickness=th)
        _ = res
        me = bpy.data.meshes.new("shell")
        bm.to_mesh(me)
        bm.free()
        ob = bpy.data.objects.new("shell", me)
        self.car.coll.objects.link(ob)
        ob.hide_render = True
        self._shells[key] = ob
        return ob

    def patch(self, poly, plane, a0, a1, role, lift=0.012, th=0.05, mirror=False, target=None):
        """Plaque fine posée sur la caisse : intersection de la peau (décalée de lift, épaisseur th)
        avec le prisme du polygone 2D (même convention que Car.prism). poly peut être une liste de polygones
        séparés (même rôle, même relief) : une seule opération pour tous."""
        polys = poly if isinstance(poly[0][0], (tuple, list)) else [poly]
        sh = (target or self).shell(lift, th) if target is None or isinstance(target, Body) else target
        out = []
        for sx in ((1, -1) if mirror else (1,)):
            if plane == "yz" and sx < 0:
                aa0, aa1 = -a1, -a0
            else:
                aa0, aa1 = a0, a1
            bm = bmesh.new()
            for one in polys:
                P = ccw([(u * (sx if plane == "xy" or plane == "xz" else 1), v) for (u, v) in one])
                vs0, vs1 = [], []
                for (u, v) in P:
                    for (lst, a) in ((vs0, aa0), (vs1, aa1)):
                        p = (a, u, v) if plane == "yz" else ((u, a, v) if plane == "xz" else (u, v, a))
                        lst.append(bm.verts.new(p))
                n = len(P)
                bm.faces.new(list(reversed(vs0)))
                bm.faces.new(vs1)
                for i in range(n):
                    j = (i + 1) % n
                    bm.faces.new([vs0[i], vs0[j], vs1[j], vs1[i]])
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            me = bpy.data.meshes.new("patch")
            bm.to_mesh(me)
            bm.free()
            cut = bpy.data.objects.new("pcut", me)
            self.car.coll.objects.link(cut)
            # copie de la peau, intersectée par le prisme
            me2 = sh.data.copy()
            ob = bpy.data.objects.new("patch", me2)
            self.car.coll.objects.link(ob)
            mod = ob.modifiers.new("i", "BOOLEAN")
            mod.object = cut
            mod.operation = "INTERSECT"
            mod.solver = SOLVER
            mod.use_self = True
            mod.use_hole_tolerant = True
            dg = bpy.context.evaluated_depsgraph_get()
            me3 = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
            bpy.data.objects.remove(ob, do_unlink=True)
            bpy.data.meshes.remove(me2)
            bpy.data.objects.remove(cut, do_unlink=True)
            bpy.data.meshes.remove(me)
            sv = [v.co for v in sh.data.vertices]
            ok = len(me3.polygons) > 0
            if ok:
                for i in range(3):
                    lo_s, hi_s = min(v[i] for v in sv), max(v[i] for v in sv)
                    lo_p = min(v.co[i] for v in me3.vertices)
                    hi_p = max(v.co[i] for v in me3.vertices)
                    if lo_p < lo_s - 0.05 or hi_p > hi_s + 0.05:
                        ok = False
            if not ok:
                if len(me3.polygons):
                    print("  plaque rejetée (booléen raté) :", self.car.id, role, flush=True)
                bpy.data.meshes.remove(me3)
                continue
            for p in me3.polygons:
                p.use_smooth = False
            ob2 = bpy.data.objects.new("patch", me3)
            ob2["nowheel"] = 1  # décor peint sur la caisse : ne tourne jamais avec une roue
            out.append(self.car._link(ob2, role))
        return out

    def cleanup(self):
        for ob in self._shells.values():
            bpy.data.objects.remove(ob, do_unlink=True)
        self._shells = {}


class Cabin(Body):
    """Habitacle (pavillon + montants) : même principe que la caisse, posé dessus.

    secs : [(t, z bas, z haut, demi-largeur bas, demi-largeur haut), ...] de l'avant à l'arrière.
    """

    def __init__(self, car, body, secs, role="paint", round_=0.7, crease=0.4, subd=0):
        subd = max(subd, CAB_SUBD)
        self.car, self.parent = car, body
        self.L, self.W = body.L, body.W
        self.secs = secs
        self.role = role
        ts = [s[0] for s in secs]
        self.ts = ts
        rings = []
        for (t, zb, zt, hwb, hwt) in secs:
            y = body.y(t)
            h = zt - zb
            pts = [(0, zb), (hwb, zb), (hwb * 0.99, zb + 0.3 * h), (hwt + (hwb - hwt) * 0.18, zb + 0.78 * h),
                   (hwt, zt - 0.12 * h * round_), (hwt * 0.7, zt - 0.01), (0, zt + 0.02)]
            full = pts + [(-x, z) for x, z in reversed(pts[1:-1])]
            rings.append([Vector((x, y, z)) for x, z in full])
        n = len(rings[0])
        bm = bmesh.new()
        vs = [[bm.verts.new(p) for p in ring] for ring in rings]
        for i in range(len(vs) - 1):
            for j in range(n):
                a, b = vs[i][j], vs[i][(j + 1) % n]
                c, d = vs[i + 1][(j + 1) % n], vs[i + 1][j]
                bm.faces.new([a, d, c, b])
        bm.faces.new(list(reversed(vs[0])))
        bm.faces.new(vs[-1])
        try:
            cl = bm.edges.layers.float.new("crease_edge")
            bm.edges.ensure_lookup_table()
            for i in range(len(vs) - 1):
                for j in (4, n - 4):
                    e = bm.edges.get([vs[i][j], vs[i + 1][j]])
                    if e:
                        e[cl] = crease
        except Exception:
            pass
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        ob = car.mesh_obj(bm, role, "cabin", smooth=subd > 0)
        if subd > 0:
            sub = ob.modifiers.new("sub", "SUBSURF")
            sub.levels = subd
        self.obj = ob
        self.cutters = []

    def y(self, t):
        return self.parent.y(t)


# ------------------------------------------------------------------ roues
def wheel(car, x, y, r, w, rim="rim", tyre="tyre", style="sport", spokes=5, hub=None, disc="metal",
          caliper=None, z=None, rim_ratio=None, lugs=False, glow=None, wsegs=28):
    """Roue détaillée. x > 0 : roue droite (face extérieure vers +x)."""
    z = r if z is None else z
    car.wheel_spot(x, y, z, r, w)
    sd = 1 if x > 0 else -1
    rr = rim_ratio or (0.6 if style in ("offroad", "truck") else 0.7)
    rim_r = r * rr
    # Pneu : profil arrondi (épaulements) ; flanc intérieur plat
    sh = min(0.28 * r, w * 0.32)
    prof = [(rim_r * 0.96, -w / 2), (r - sh, -w / 2), (r - sh * 0.3, -w / 2 + sh * 0.3), (r, -w / 2 + sh), (r, w / 2 - sh),
            (r - sh * 0.3, w / 2 - sh * 0.3), (r - sh, w / 2), (rim_r * 0.96, w / 2), (rim_r * 0.96, w / 2 - 0.05)]
    car.lathe([(a, b * sd) for (a, b) in prof] if sd > 0 else [(a, -b) for (a, b) in reversed(prof)], (x, y, z), tyre, segs=wsegs)
    if style in ("offroad", "truck"):
        n = 14 if style == "offroad" else 18
        for k in range(n):
            a = 2 * math.pi * (k + 0.5 * (k % 2)) / n
            R = Matrix.Rotation(a, 3, "X")
            off = (w * 0.16) * (1 if k % 2 else -1)
            p = Vector((x + off * sd, y, z)) + R @ Vector((0, 0, r - 0.02))
            car.box(tuple(p), (w * 0.55, r * 0.3, 0.26 * r), tyre, R=R, bevel=0.06, seg=2)
    face = x + sd * (w / 2 - 0.02)
    # Jante : cuvette, rebord, rayons, moyeu
    dish = [(0.0, 0.0), (rim_r * 0.25, 0.0), (rim_r * 0.82, -0.12), (rim_r * 0.92, -0.04), (rim_r, 0.02), (rim_r * 1.02, -0.06), (rim_r * 1.0, -0.22)]
    car.lathe([(a, b * sd) for (a, b) in dish], (face, y, z), "rimdark" if "rimdark" in car.roles else rim, segs=wsegs)
    lip = [(rim_r * 0.9, 0.03), (rim_r * 1.02, 0.03), (rim_r * 1.04, -0.05), (rim_r * 0.88, -0.05)]
    car.lathe([(a, b * sd) for (a, b) in lip], (face, y, z), glow or rim, segs=wsegs)
    if style == "dish" or style == "truck":
        cap = [(0, 0.1), (rim_r * 0.55, 0.06), (rim_r * 0.75, -0.02), (rim_r * 0.75, -0.08)]
        car.lathe([(a, b * sd) for (a, b) in cap], (face, y, z), rim, segs=wsegs)
        if lugs or style == "truck":
            for k in range(6):
                a = 2 * math.pi * k / 6
                car.cyl((face + sd * 0.1, y + rim_r * 0.4 * math.cos(a), z + rim_r * 0.4 * math.sin(a)), 0.07, 0.08, "metal" if "metal" in car.roles else rim, "X", 8, 0.02)
    else:
        for k in range(spokes):
            a = 2 * math.pi * k / spokes
            R = Matrix.Rotation(a, 3, "X")
            if style == "mesh":
                for s in (-1, 1):
                    R2 = R @ Matrix.Rotation(s * 0.28, 3, "X")
                    p = Vector((face + sd * 0.0, y, z)) + R2 @ Vector((0, 0, rim_r * 0.55))
                    car.box(tuple(p), (0.12, 0.1, rim_r * 0.85), rim, R=R2, bevel=0.03, seg=1)
            else:
                ww = 0.2 if style == "sport" else 0.32
                p = Vector((face + sd * 0.02, y, z)) + R @ Vector((0, 0, rim_r * 0.52))
                car.box(tuple(p), (0.16, ww * rim_r, rim_r * 0.95), rim, R=R @ Matrix.Rotation(0.0, 3, "Y"), bevel=0.05, seg=2)
        car.lathe([(a, b * sd) for (a, b) in [(0, 0.12), (rim_r * 0.2, 0.1), (rim_r * 0.26, 0.0), (rim_r * 0.26, -0.1)]], (face, y, z), hub or rim, segs=16)
        if DETAIL:  # écrous de roue autour du moyeu
            nut = "metal" if "metal" in car.roles else rim
            for k in range(5):
                a = 2 * math.pi * (k + 0.5) / 5
                car.cyl((face + sd * 0.13, y + rim_r * 0.17 * math.cos(a), z + rim_r * 0.17 * math.sin(a)), max(0.045, rim_r * 0.035), 0.07, nut, "X", 6, 0.0)
    if DETAIL and style not in ("offroad", "truck"):
        # flanc du pneu : bourrelet en relief (accroche la lumière)
        rb = (rim_r + r) / 2
        bead = [(rb - 0.07, w / 2 - 0.03), (rb, w / 2 + 0.03), (rb + 0.07, w / 2 - 0.03), (rb - 0.07, w / 2 - 0.03)]
        car.lathe([(a, b * sd) for (a, b) in bead], (x, y, z), tyre, segs=wsegs)
    # Disque et étrier (visibles entre les rayons)
    if disc and style not in ("dish", "truck"):
        car.cyl((face - sd * 0.25, y, z), rim_r * 0.8, 0.08, disc if disc in car.roles else rim, "X", wsegs, 0.0)
        if caliper:
            car.box((face - sd * 0.14, y + 0.0, z + rim_r * 0.62), (0.22, rim_r * 0.55, rim_r * 0.3), caliper, bevel=0.07)


# ------------------------------------------------------------------ rendu (aperçus et planches)
RARITY_COLORS = {
    "Common": (170, 178, 192), "Uncommon": (90, 225, 110), "Rare": (60, 150, 255), "Epic": (175, 85, 255),
    "Legendary": (255, 175, 30), "Mythic": (255, 70, 140), "Secret": (225, 45, 60), "Divine": (240, 200, 90),
}
RARITY_NAMES = {"Common": "Commun", "Uncommon": "Peu commun", "Rare": "Rare", "Epic": "Épique",
                "Legendary": "Légendaire", "Mythic": "Mythique", "Secret": "Secret", "Divine": "Divin"}


def principled(m):
    """Nœud Principled du matériau (Blender 5.3 crée des matériaux sans nœuds par défaut)."""
    m.use_nodes = True
    nt = m.node_tree
    b = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
    if b is None:
        b = nt.nodes.new("ShaderNodeBsdfPrincipled")
        out = next((n for n in nt.nodes if n.type == "OUTPUT_MATERIAL"), None) or nt.nodes.new("ShaderNodeOutputMaterial")
        nt.links.new(b.outputs["BSDF"], out.inputs["Surface"])
    return b


def setup_materials(car):
    for role, (rgb, mat, t, refl) in car.roles.items():
        m = car._mat(role)
        m.use_nodes = True
        b = principled(m)
        col = lin(rgb) + (1.0,)
        b.inputs["Base Color"].default_value = col
        b.inputs["Roughness"].default_value = 0.35
        if mat == "N":
            b.inputs["Emission Color"].default_value = col
            b.inputs["Emission Strength"].default_value = 4.0
        elif mat == "G":
            b.inputs["Roughness"].default_value = 0.12
            b.inputs["Coat Weight"].default_value = 0.25
            b.inputs["Specular IOR Level"].default_value = 0.4
        elif mat in ("M", "F"):
            b.inputs["Metallic"].default_value = 1.0
            b.inputs["Roughness"].default_value = 0.25 if mat == "M" else 0.12
        elif mat in ("S", "C", "B", "Y"):
            b.inputs["Roughness"].default_value = 0.85
        elif mat == "K":
            b.inputs["Roughness"].default_value = 0.6
        else:
            b.inputs["Coat Weight"].default_value = 0.6
            b.inputs["Coat Roughness"].default_value = 0.08
        if t > 0:
            b.inputs["Alpha"].default_value = max(0.1, 1 - t)


def render(car, path, samples=48, res=(900, 700), angle=-38):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = True
    scene.render.resolution_x, scene.render.resolution_y = res
    scene.render.film_transparent = False
    try:
        scene.view_settings.view_transform = "Standard"
    except Exception:
        pass
    setup_materials(car)
    tmp = []

    def add(ob):
        scene.collection.objects.link(ob)
        tmp.append(ob)
        return ob

    lo = [1e9] * 3
    hi = [-1e9] * 3
    for ob in car.final.values():
        for v in ob.data.vertices:
            for i in range(3):
                lo[i] = min(lo[i], v.co[i])
                hi[i] = max(hi[i], v.co[i])
    L = hi[1] - lo[1]
    H = hi[2] - lo[2]
    rc = RARITY_COLORS.get(car.rarity, (200, 200, 200))

    def mat(name, rgb, emit=0.0, rough=0.4):
        m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
        m.use_nodes = True
        b = principled(m)
        b.inputs["Base Color"].default_value = lin(rgb) + (1,)
        b.inputs["Roughness"].default_value = rough
        if emit:
            b.inputs["Emission Color"].default_value = lin(rgb) + (1,)
            b.inputs["Emission Strength"].default_value = emit
        return m

    rad = max(L, hi[0] - lo[0]) * 0.58 + 1.0
    for (rr, d, zc, m) in ((rad, 0.5, -0.25, mat("pod", (78, 82, 94), rough=0.5)), (rad + 0.2, 0.3, -0.5, mat("podring", rc, 3.0)), (rad + 0.45, 0.5, -0.65, mat("pod2", (60, 62, 72), rough=0.5))):
        me = bpy.data.meshes.new("pod")
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=72, radius1=rr, radius2=rr, depth=d)
        bmesh.ops.translate(bm, vec=Vector((0, 0, zc)), verts=bm.verts)
        bm.to_mesh(me)
        bm.free()
        ob = add(bpy.data.objects.new("pod", me))
        ob.data.materials.append(m)
    me = bpy.data.meshes.new("floor")
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=300)
    bmesh.ops.translate(bm, vec=Vector((0, 0, -0.9)), verts=bm.verts)
    bm.to_mesh(me)
    bm.free()
    fl = add(bpy.data.objects.new("floor", me))
    fl.data.materials.append(mat("floor", (228, 232, 240), rough=0.6))
    world = bpy.data.worlds.get("w") or bpy.data.worlds.new("w")
    scene.world = world
    world.use_nodes = True
    wnt = world.node_tree
    bg = next((n for n in wnt.nodes if n.type == "BACKGROUND"), None)
    if bg is None:
        bg = wnt.nodes.new("ShaderNodeBackground")
        wout = next((n for n in wnt.nodes if n.type == "OUTPUT_WORLD"), None) or wnt.nodes.new("ShaderNodeOutputWorld")
        wnt.links.new(bg.outputs[0], wout.inputs["Surface"])
    bg.inputs[0].default_value = lin((236, 240, 248)) + (1,)
    bg.inputs[1].default_value = 0.85
    for (loc, rot, e, s) in (((-14, -16, 20), (38, 0, -40), 9000, 16), ((18, -6, 12), (58, 0, 62), 3000, 14), ((4, 18, 14), (-50, 0, 170), 3500, 12)):
        ld = bpy.data.lights.new("l", "AREA")
        ld.energy = e
        ld.size = s
        lo_ = add(bpy.data.objects.new("l", ld))
        lo_.location = loc
        lo_.rotation_euler = tuple(math.radians(a) for a in rot)
    cd = bpy.data.cameras.new("cam")
    cam = add(bpy.data.objects.new("cam", cd))
    scene.camera = cam
    size = max(L * 1.02, H * 2.4, 9)
    dist = size * 1.45 + 3
    a = math.radians(angle)
    target = Vector((0, 0, H * 0.34))
    a += math.radians(float(os.environ.get("CAR_ANGLE", "0")))  # 0 : trois quarts avant ; 180 : trois quarts arrière
    cam.location = Vector((dist * math.sin(-a), -dist * math.cos(a), dist * 0.36 + H * 0.3))
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    cd.lens = 50 * float(os.environ.get("CAR_ZOOM", "1"))
    for ob in car.final.values():
        if ob.name not in scene.collection.objects and ob.users_collection == ():
            pass
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    for ob in tmp:
        bpy.data.objects.remove(ob, do_unlink=True)


def contact_sheets(cars, out_dir, src_dir):
    from PIL import Image, ImageDraw, ImageFont
    font_b = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
    zones = {}
    for c in cars:
        zones.setdefault(c["zone"], []).append(c)
    titles = {1: "Désert / Canyon", 2: "Hiver / Neige", 3: "Volcan / Magma", 4: "Cristal / Jungle néon",
              5: "Bonbons / Pastel", 6: "Ruines anciennes", 7: "Astrale / Divine"}
    out = []
    for z, lst in sorted(zones.items()):
        cols = min(4, len(lst))
        rows = (len(lst) + cols - 1) // cols
        cw, ch = 420, 380
        W, H = cols * cw + 40, rows * ch + 130
        img = Image.new("RGB", (W, H), (240, 242, 247))
        d = ImageDraw.Draw(img)
        d.text((W // 2, 40), "ZONE %d - %s" % (z, titles.get(z, "").upper()), fill=(20, 20, 26), anchor="mm", font=ImageFont.truetype(font_b, 34))
        d.text((W // 2, 82), "Throw the Car : voitures low-poly (maillages Blender)", fill=(90, 94, 110), anchor="mm", font=ImageFont.truetype(font_b, 18))
        for i, c in enumerate(lst):
            x0 = 20 + (i % cols) * cw
            y0 = 110 + (i // cols) * ch
            rc = RARITY_COLORS.get(c["rarity"], (200, 200, 200))
            d.rounded_rectangle((x0 + 6, y0 + 6, x0 + cw - 6, y0 + ch - 6), 18, fill=(255, 255, 255), outline=rc, width=4)
            p = os.path.join(src_dir, c["id"] + ".png")
            if os.path.exists(p):
                im = Image.open(p).convert("RGB")
                im.thumbnail((cw - 28, ch - 100))
                img.paste(im, (x0 + (cw - im.width) // 2, y0 + 16))
            d.text((x0 + cw // 2, y0 + ch - 66), c["name"].upper(), fill=(20, 20, 26), anchor="mm", font=ImageFont.truetype(font_b, 22))
            label = RARITY_NAMES.get(c["rarity"], c["rarity"])
            tw = 22 + 11 * len(label)
            d.rounded_rectangle((x0 + cw // 2 - tw // 2, y0 + ch - 46, x0 + cw // 2 + tw // 2, y0 + ch - 18), 10, fill=rc)
            d.text((x0 + cw // 2, y0 + ch - 32), label, fill=(255, 255, 255), anchor="mm", font=ImageFont.truetype(font_b, 16))
        path = os.path.join(out_dir, "planche_zone_%d.jpg" % z)
        img.save(path, quality=90)
        out.append(path)
    return out


# ------------------------------------------------------------------ export
def export_fbx(cars_final, path):
    """Un FBX : pour chaque voiture un vide <id> et ses MeshParts <id>_<rôle>."""
    bpy.ops.object.select_all(action="DESELECT")
    sel = []
    for cid, objs in cars_final:
        emp = bpy.data.objects.new(cid, None)
        bpy.context.scene.collection.objects.link(emp)
        sel.append(emp)
        for ob in objs.values():
            if ob.name not in bpy.context.scene.collection.objects:
                bpy.context.scene.collection.objects.link(ob)
            ob.parent = emp
            sel.append(ob)
    # Blender : avant vers -Y. L'export FBX standard (x, z, -y) mettrait l'avant vers +Z ;
    # on tourne les maillages de 180° autour de Z pour que l'avant arrive vers -Z dans Roblox.
    flip = Matrix.Rotation(math.pi, 4, "Z")
    meshes = {ob.data for ob in sel if ob.type == "MESH"}
    for me in meshes:
        me.transform(flip)
    for ob in sel:
        ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, object_types={"MESH", "EMPTY"},
                             global_scale=1.0, apply_unit_scale=True, apply_scale_options="FBX_SCALE_UNITS",
                             axis_forward="-Z", axis_up="Y", bake_space_transform=True, use_mesh_modifiers=True,
                             mesh_smooth_type="FACE", use_triangles=True, colors_type="NONE", add_leaf_bones=False,
                             bake_anim=False, path_mode="AUTO", embed_textures=False)
    for me in meshes:
        me.transform(flip)


def fmt(v):
    s = ("%.3f" % v).rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def rbx(v):
    """Repère Blender -> repère Roblox de la voiture (comme bounds) : (x, y, z) -> (-x, z, y)."""
    return (-v[0], v[2], v[1])


def luau_fields(d):
    out = []
    for k, v in d.items():
        if k in ("pivot", "pos", "axis", "dir") and isinstance(v, (tuple, list)):
            q = rbx(v)
            out.append("%s = Vector3.new(%s, %s, %s)" % (k, fmt(q[0]), fmt(q[1]), fmt(q[2])))
        elif isinstance(v, str):
            out.append('%s = "%s"' % (k, v))
        elif isinstance(v, (tuple, list)):
            out.append("%s = Color3.fromRGB(%d, %d, %d)" % (k, v[0], v[1], v[2]))
        else:
            out.append("%s = %s" % (k, fmt(float(v))))
    return ", ".join(out)


def export_luau(rows, path):
    """Config/CarMeshKit.luau : rôles (couleur, matériau) et dimensions de chaque voiture maillée."""
    L = ["--!strict",
         "-- GÉNÉRÉ par blender/carmesh.py : ne pas modifier à la main (relancer le script).",
         "-- Voitures en maillages lisses : un MeshPart par rôle (<id>_<rôle>) dans le kit importé",
         "-- (ReplicatedStorage.ArtKit.CarMesh.<id>, voir Art.CAR_MESH_KIT). Chaque rôle : couleur,",
         "-- matériau Roblox, transparence, reflet. size : boîte de la voiture (sans décor) en studs.",
         "-- bounds : boîte complète (décor compris) attendue dans ce repère ; CarService s'en sert pour",
         "-- recaler et remettre à l'échelle les maillages importés, quelle que soit l'unité choisie à l'import.",
         "-- Repère : avant vers -Z, origine au sol au centre (comme CarFactory).",
         "local C = Color3.fromRGB",
         "local M = Enum.Material",
         "return {"]
    for r in rows:
        L.append("\t%s = {" % r["id"])
        L.append("\t\tsize = Vector3.new(%s, %s, %s)," % (fmt(r["size"][0]), fmt(r["size"][1]), fmt(r["size"][2])))
        bl, bh = r["bounds"]
        L.append("\t\tbounds = { Vector3.new(%s, %s, %s), Vector3.new(%s, %s, %s) }," % tuple(fmt(v) for v in (*bl, *bh)))
        L.append("\t\ttris = %d," % r["tris"])
        L.append("\t\troles = {")
        for role, (rgb, mat, t, refl) in sorted(r["roles"].items()):
            if role not in r["present"]:
                continue
            extra = ""
            if t:
                extra += ", transparency = %s" % fmt(t)
            if refl:
                extra += ", reflectance = %s" % fmt(refl)
            L.append("\t\t\t%s = { color = C(%d, %d, %d), material = M.%s%s }," % (role, rgb[0], rgb[1], rgb[2], MAT_NAMES[mat], extra))
        L.append("\t\t},")
        if r.get("fx"):
            L.append("\t\tfx = { %s }," % ", ".join("%s = %s" % (k, v) for k, v in r["fx"].items()))
        if r.get("anims"):
            L.append("\t\tanim = {")
            for name, a in sorted(r["anims"].items()):
                L.append("\t\t\t%s = { %s }," % (name, luau_fields(a)))
            L.append("\t\t},")
        if r.get("emits"):
            L.append("\t\temit = {")
            for e in r["emits"]:
                L.append("\t\t\t{ %s }," % luau_fields(e))
            L.append("\t\t},")
        L.append("\t},")
    L.append("}")
    with open(path, "w", encoding="utf-8") as f:
        f.write("\n".join(L) + "\n")


def export_roster(rows, path):
    """Config/CarRosterExt.luau : fiches des voitures ajoutées (même format que CarRoster.luau)."""
    L = ["--!strict",
         "-- GÉNÉRÉ par blender/carmesh.py --set=ext : les 80 voitures ajoutées (10 par zone, zones 1 à 8).",
         "-- Même format que CarRoster.luau : { id, nom, rareté, zone, poids, multiplicateur de valeur,",
         "-- longueur, largeur, hauteur, pièces, teinte }. Modèles : Config/CarMeshKitExt.luau.",
         "local C = Color3.fromRGB",
         "return {"]
    for r in rows:
        sx, sy, sz = r["size"]
        p = r["paint"]
        L.append('\t{ "%s", "%s", "%s", %d, %d, %s, %s, %s, %s, %d, C(%d, %d, %d) },' % (
            r["id"], r["name"], r["rarity"], r["zone"], r["weight"], fmt(r["mult"]), fmt(sz), fmt(sx), fmt(sy),
            len(r["present"]), p[0], p[1], p[2]))
    L.append("}")
    with open(path, "w", encoding="utf-8") as f:
        f.write("\n".join(L) + "\n")


def reset_scene():
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    for c in list(bpy.data.collections):
        bpy.data.collections.remove(c)
    for me in list(bpy.data.meshes):
        bpy.data.meshes.remove(me)
    for m in list(bpy.data.materials):
        bpy.data.materials.remove(m)
    for cu in list(bpy.data.curves):
        bpy.data.curves.remove(cu)


def main():
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    ext = "--set=ext" in sys.argv   # les 80 voitures ajoutées (carmesh_models2) : FBX et Luau à part
    special = "--set=special" in sys.argv   # voitures à part (carmesh_models3) : hypercar et pass de combat
    if ext:
        import carmesh_models2 as models
    elif special:
        import carmesh_models3 as models
    else:
        import carmesh_models as models
    only = None
    do_render = "--render" in sys.argv
    for a in sys.argv:
        if a.startswith("--only="):
            only = a.split("=", 1)[1].split(",")
    os.makedirs(OUT_DIR, exist_ok=True)
    os.makedirs(RENDER_DIR, exist_ok=True)
    reset_scene()
    rows = []
    finals = []
    builders = models.ALL
    for fn in builders:
        cid = fn.__name__
        if only and cid not in only:
            continue
        car = fn()
        car.finalize()
        lo = [1e9] * 3
        hi = [-1e9] * 3
        for role, ob in car.final.items():
            if role.split("__")[0] in getattr(car, "decor_roles", ()):
                continue
            for v in ob.data.vertices:
                for i in range(3):
                    lo[i] = min(lo[i], v.co[i])
                    hi[i] = max(hi[i], v.co[i])
        size = (hi[0] - lo[0], hi[2] - lo[2], hi[1] - lo[1])
        # boîte complète (décor compris) dans le repère Roblox après export : (x, y, z) = (-x, z, y) Blender
        flo = [1e9] * 3
        fhi = [-1e9] * 3
        role_tris = {}
        for role, ob in car.final.items():
            role_tris[role] = sum(len(pg.vertices) - 2 for pg in ob.data.polygons)
            for v in ob.data.vertices:
                q = (-v.co[0], v.co[2], v.co[1])
                for i in range(3):
                    flo[i] = min(flo[i], q[i])
                    fhi[i] = max(fhi[i], q[i])
        big = max(role_tris.items(), key=lambda kv: kv[1])
        if big[1] > 20000:
            print("  ATTENTION %s_%s : %d triangles (> 20000, limite Roblox par MeshPart)" % (car.id, big[0], big[1]), flush=True)
        rows.append({"id": car.id, "name": car.name, "rarity": car.rarity, "zone": car.zone, "roles": car.roles,
                     "weight": car.weight, "mult": car.mult, "paint": car.roles["paint"][0],
                     "present": {k.split("__")[0] for k in car.final}, "size": size, "tris": car.tris(), "fx": car.fx,
                     "bounds": (flo, fhi), "anims": car.anims, "emits": car.emits})
        if not car.wheels:
            print("  SANS ROUES ENREGISTRÉES : %s" % car.id, flush=True)
        wroles = sorted({k for k in car.final if "__w" in k and k.split("__")[0] not in ("tyre", "rim", "rimdark", "metal", "dark", "glow")})
        if wroles:
            print("  pièces de roue à vérifier :", ", ".join(wroles[:12]), flush=True)
        print("%-20s %6d triangles  %d pièces  L %.1f l %.1f h %.1f  anim %s" % (car.id, car.tris(), len(car.final), size[2], size[0], size[1], ",".join(sorted(car.anims))), flush=True)
        if do_render:
            render(car, os.path.join(RENDER_DIR, car.id + ".png"), samples=int(os.environ.get("CAR_SAMPLES", "40")),
                   res=(720, 540) if os.environ.get("CAR_PREVIEW") else (900, 700))
        finals.append((car.id, car.final, car.zone))
        # on libère la scène (le FBX est écrit par lots)
        for ob in car.final.values():
            ob.hide_render = True
    if not only:
        export_luau(rows, LUAU_OUT_EXT if ext else LUAU_OUT_SPECIAL if special else LUAU_OUT)
        if ext:
            export_roster(rows, ROSTER_OUT_EXT)
    name = os.environ.get("CAR_FBX") or (("carmesh_ext" if ext else "carmesh_special" if special else "carmesh") if not only else "carmesh_test")
    if "--split" in sys.argv:
        # un FBX par zone (Open Cloud : 20 Mo au plus par envoi)
        for z in sorted({f[2] for f in finals}):
            path = os.path.join(OUT_DIR, "%s_zone_%d.fbx" % (name, z))
            export_fbx([(a, b) for (a, b, zz) in finals if zz == z], path)
            print("FBX", path, os.path.getsize(path) // 1024, "Ko", flush=True)
    else:
        export_fbx([(a, b) for (a, b, _) in finals], os.path.join(OUT_DIR, name + ".fbx"))
    if "--sheets" in sys.argv:
        for p in contact_sheets(rows, RENDER_DIR, RENDER_DIR):
            print("planche", p)


if __name__ == "__main__":
    main()


# ------------------------------------------------------------------ outils de pose
def xform(objs, M):
    """Applique une matrice 4x4 aux maillages (objets déjà créés)."""
    if not isinstance(objs, (list, tuple)):
        objs = [objs]
    for ob in objs:
        if ob is None:
            continue
        ob.data.transform(M)
        ob.data.update()
    return objs


def rot_about(pivot, R):
    """Matrice 4x4 : rotation R (3x3) autour du point pivot."""
    p = Vector(pivot)
    return Matrix.Translation(p) @ R.to_4x4() @ Matrix.Translation(-p)


def torus(car, c, R, r, role, axis="Z", segs=32, rsegs=8, M=None):
    prof = [(R + r * math.cos(2 * math.pi * k / rsegs), r * math.sin(2 * math.pi * k / rsegs)) for k in range(rsegs + 1)]
    ob = car.lathe(prof, (0, 0, 0), role, axis="X", segs=segs)
    base = {"X": Matrix.Identity(4), "Y": Matrix.Rotation(math.radians(90), 4, "Z"), "Z": Matrix.Rotation(math.radians(-90), 4, "Y")}[axis]
    T = Matrix.Translation(Vector(c)) @ (M.to_4x4() if M is not None else Matrix.Identity(4)) @ base
    xform(ob, T)
    return ob


def stroke(pts, w):
    """Polygone d'un trait de largeur w le long d'une polyligne 2D (bandes, fissures, lignes néon)."""
    n = len(pts)
    left, right = [], []
    for i in range(n):
        a = pts[max(0, i - 1)]
        b = pts[min(n - 1, i + 1)]
        dx, dy = b[0] - a[0], b[1] - a[1]
        ln = math.hypot(dx, dy) or 1
        nx, ny = -dy / ln, dx / ln
        ww = w * (0.35 if i in (0, n - 1) else 1.0)
        left.append((pts[i][0] + nx * ww / 2, pts[i][1] + ny * ww / 2))
        right.append((pts[i][0] - nx * ww / 2, pts[i][1] - ny * ww / 2))
    return left + list(reversed(right))
