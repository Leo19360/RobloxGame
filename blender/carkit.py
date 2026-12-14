"""Throw the Car : moteur de modélisation des voitures (collection des zones 1 à 7).

Chaque voiture est un assemblage de pièces Roblox (bloc, biseau, cylindre, boule, coin) décrit en
Python (blender/carkit_models.py). Le même assemblage sert :
  * au jeu : export Luau, un module par voiture dans src/shared/CarModels/<id>.luau, plus la liste
    src/shared/Config/CarRoster.luau (nom, rareté, zone, dimensions) ;
  * aux rendus : scène Blender (Cycles), une image par voiture et une planche par zone.

Repère d'une voiture (celui de Roblox) : x à droite, y en haut, z vers l'arrière (l'avant vers -Z),
origine au sol au centre de la voiture. Unités : studs.

Usage :
  ~/bvenv/bin/python blender/carkit.py                 # export Luau seulement
  ~/bvenv/bin/python blender/carkit.py --render        # + rendus de toutes les voitures
  ~/bvenv/bin/python blender/carkit.py --render=a,b    # + rendus de quelques voitures
  ~/bvenv/bin/python blender/carkit.py --sheets        # + planches par zone (à partir des rendus)
"""
import math
import os
import random
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MODELS_DIR = os.path.join(ROOT, "src", "shared", "CarModels")
ROSTER_OUT = os.path.join(ROOT, "src", "shared", "Config", "CarRoster.luau")
RENDER_DIR = os.path.join(ROOT, "assets", "renders", "cars")

# ------------------------------------------------------------------ rotations (matrices 3x3)
I3 = ((1, 0, 0), (0, 1, 0), (0, 0, 1))


def mm(a, b):
    return tuple(tuple(sum(a[i][k] * b[k][j] for k in range(3)) for j in range(3)) for i in range(3))


def mv(a, v):
    return tuple(sum(a[i][k] * v[k] for k in range(3)) for i in range(3))


def rx(deg):
    c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg))
    return ((1, 0, 0), (0, c, -s), (0, s, c))


def ry(deg):
    c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg))
    return ((c, 0, s), (0, 1, 0), (-s, 0, c))


def rz(deg):
    c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg))
    return ((c, -s, 0), (s, c, 0), (0, 0, 1))


def rot(*ms):
    r = I3
    for m in ms:
        r = mm(r, m)
    return r


def look(a, b, up=(0, 1, 0)):
    """Rotation dont l'axe Z local va de a vers b (comme une poutre)."""
    d = [b[i] - a[i] for i in range(3)]
    n = math.sqrt(sum(x * x for x in d)) or 1
    zf = [x / n for x in d]
    if abs(sum(zf[i] * up[i] for i in range(3))) > 0.98:
        up = (1, 0, 0)
    xr = [up[1] * zf[2] - up[2] * zf[1], up[2] * zf[0] - up[0] * zf[2], up[0] * zf[1] - up[1] * zf[0]]
    nx = math.sqrt(sum(x * x for x in xr)) or 1
    xr = [x / nx for x in xr]
    yu = [zf[1] * xr[2] - zf[2] * xr[1], zf[2] * xr[0] - zf[0] * xr[2], zf[0] * xr[1] - zf[1] * xr[0]]
    return ((xr[0], yu[0], zf[0]), (xr[1], yu[1], zf[1]), (xr[2], yu[2], zf[2]))


def mirror_r(R):
    # symétrie par rapport au plan x = 0 : S R S avec S = diag(-1, 1, 1)
    S = ((-1, 0, 0), (0, 1, 0), (0, 0, 1))
    return mm(mm(S, R), S)


# ------------------------------------------------------------------ voiture
# Matériaux : P plastique lisse, N néon, G verre, M métal, S ardoise (pierre), I glace,
# F feuille brillante, W bois, C béton
MATS = "PNGMSIFWC"
BLOCK, WEDGE, CYL, BALL, CWEDGE = 1, 2, 3, 4, 5


class Car:
    def __init__(self, cid, name, rarity, zone, weight=50, mult=1.0):
        self.id, self.name, self.rarity, self.zone = cid, name, rarity, zone
        self.weight, self.mult = weight, mult
        self.parts = []
        self.palette = []
        self._pi = {}
        self.rng = random.Random(sum(ord(ch) * (i + 1) for i, ch in enumerate(cid)))

    def ci(self, c):
        c = tuple(int(max(0, min(255, round(v)))) for v in c)
        if c not in self._pi:
            self._pi[c] = len(self.palette)
            self.palette.append(c)
        return self._pi[c]

    def add(self, kind, p, s, col, mat="P", R=I3, t=0.0, name=""):
        if min(s) <= 0.02:
            return
        assert mat in MATS, mat
        self.parts.append((kind, tuple(p), tuple(s), self.ci(col), mat, R, t, name))

    def box(self, p, s, col, mat="P", R=I3, t=0.0, name=""):
        self.add(BLOCK, p, s, col, mat, R, t, name)

    def wedge(self, p, s, col, mat="P", R=I3, t=0.0, name=""):
        """Biseau : plat dessous, haut à l'arrière (+Z local), pente vers l'avant (-Z local)."""
        self.add(WEDGE, p, s, col, mat, R, t, name)

    def cwedge(self, p, s, col, mat="P", R=I3, t=0.0, name=""):
        self.add(CWEDGE, p, s, col, mat, R, t, name)

    def cyl(self, p, length, diam, col, mat="P", R=I3, t=0.0, name=""):
        """Cylindre d'axe X local."""
        self.add(CYL, p, (length, diam, diam), col, mat, R, t, name)

    def ball(self, p, d, col, mat="P", t=0.0, name="", s=None):
        self.add(BALL, p, s or (d, d, d), col, mat, I3, t, name)

    # -- symétrie gauche / droite (x -> -x)
    def _m(self, fn, p, *a, R=I3, **k):
        fn(p, *a, R=R, **k)
        if abs(p[0]) > 1e-3:
            fn((-p[0], p[1], p[2]), *a, R=mirror_r(R), **k)

    def mbox(self, p, s, col, mat="P", R=I3, t=0.0, name=""):
        self._m(self.box, p, s, col, mat, R=R, t=t, name=name)

    def mwedge(self, p, s, col, mat="P", R=I3, t=0.0, name=""):
        self._m(self.wedge, p, s, col, mat, R=R, t=t, name=name)

    def mcyl(self, p, length, diam, col, mat="P", R=I3, t=0.0, name=""):
        self._m(self.cyl, p, length, diam, col, mat, R=R, t=t, name=name)

    def mball(self, p, d, col, mat="P", t=0.0, name="", s=None):
        self.ball(p, d, col, mat, t, name, s)
        if abs(p[0]) > 1e-3:
            self.ball((-p[0], p[1], p[2]), d, col, mat, t, name, s)

    def beam(self, a, b, th, col, mat="P", t=0.0, name="", mirror=False, th2=None):
        L = math.dist(a, b)
        mid = tuple((a[i] + b[i]) / 2 for i in range(3))
        self.box(mid, (th, th2 or th, L), col, mat, look(a, b), t, name)
        if mirror and abs(mid[0]) > 1e-3:
            a2, b2 = (-a[0], a[1], a[2]), (-b[0], b[1], b[2])
            self.box((-mid[0], mid[1], mid[2]), (th, th2 or th, L), col, mat, look(a2, b2), t, name)

    def tube(self, a, b, d, col, mat="P", t=0.0, name="", mirror=False):
        """Cylindre de a à b."""
        L = math.dist(a, b)
        mid = tuple((a[i] + b[i]) / 2 for i in range(3))
        R = mm(look(a, b), ry(90))  # axe X local -> direction a->b
        self.cyl(mid, L, d, col, mat, R, t, name)
        if mirror and abs(mid[0]) > 1e-3:
            a2, b2 = (-a[0], a[1], a[2]), (-b[0], b[1], b[2])
            self.cyl((-mid[0], mid[1], mid[2]), L, d, col, mat, mm(look(a2, b2), ry(90)), t, name)

    def bounds(self, skip=()):
        """Boîte englobante ; skip : noms de pièces ignorées (décor qui dépasse : ailes, orbites...)."""
        lo = [1e9] * 3
        hi = [-1e9] * 3
        for (k, p, s, c, m, R, t, n) in self.parts:
            if n in skip:
                continue
            for v in part_verts(k, p, s, R, low=True):
                for i in range(3):
                    lo[i] = min(lo[i], v[i])
                    hi[i] = max(hi[i], v[i])
        return lo, hi


# ------------------------------------------------------------------ géométrie (rendu et bornes)
def part_verts(kind, p, s, R, low=False):
    sx, sy, sz = s[0] / 2, s[1] / 2, s[2] / 2
    if kind == BLOCK:
        loc = [(x, y, z) for x in (-sx, sx) for y in (-sy, sy) for z in (-sz, sz)]
    elif kind == WEDGE:
        loc = [(-sx, -sy, -sz), (sx, -sy, -sz), (-sx, -sy, sz), (sx, -sy, sz), (-sx, sy, sz), (sx, sy, sz)]
    elif kind == CWEDGE:
        # coin biseauté Roblox : sommet en haut, au coin (+x, -z)
        loc = [(-sx, -sy, -sz), (sx, -sy, -sz), (-sx, -sy, sz), (sx, -sy, sz), (sx, sy, -sz)]
    elif kind == CYL:
        n = 8 if low else 20
        loc = []
        for x in (-sx, sx):
            for i in range(n):
                a = 2 * math.pi * i / n
                loc.append((x, sy * math.cos(a), sz * math.sin(a)))
    else:  # BALL
        n = 8 if low else 16
        loc = []
        for j in range(1, n // 2):
            ph = math.pi * j / (n // 2)
            for i in range(n):
                a = 2 * math.pi * i / n
                loc.append((sx * math.sin(ph) * math.cos(a), sy * math.cos(ph), sz * math.sin(ph) * math.sin(a)))
        loc += [(0, sy, 0), (0, -sy, 0)]
    return [tuple(p[i] + mv(R, v)[i] for i in range(3)) for v in loc]


def part_faces(kind):
    if kind == BLOCK:
        return [(0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3), (0, 4, 6, 2), (1, 3, 7, 5)]
    if kind == WEDGE:
        return [(0, 2, 3, 1), (2, 4, 5, 3), (0, 1, 5, 4), (0, 4, 2), (1, 3, 5)]
    if kind == CWEDGE:
        return [(0, 2, 3, 1), (1, 3, 4), (0, 1, 4), (2, 0, 4), (3, 2, 4)]
    if kind == CYL:
        n = 20
        f = [tuple(range(n))[::-1], tuple(range(n, 2 * n))]
        for i in range(n):
            j = (i + 1) % n
            f.append((i, j, n + j, n + i))
        return f
    n = 16
    rings = n // 2 - 1
    f = []
    for j in range(rings - 1):
        for i in range(n):
            a, b = j * n + i, j * n + (i + 1) % n
            f.append((a, b, b + n, a + n))
    top, bot = rings * n, rings * n + 1
    for i in range(n):
        f.append((top, (i + 1) % n, i))
        f.append((bot, (rings - 1) * n + i, (rings - 1) * n + (i + 1) % n))
    return f


# ------------------------------------------------------------------ export Luau
def fmt(v):
    s = ("%.3f" % v).rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def export_car(car, path):
    lines = ["--!strict",
             "-- GÉNÉRÉ par blender/carkit.py (%s) : ne pas modifier à la main." % car.name,
             "-- parts : { forme, x, y, z, sx, sy, sz, couleur, matériau, transparence, nom, rotation? }",
             "-- formes : 1 bloc, 2 biseau, 3 cylindre (axe X), 4 boule, 5 coin biseauté",
             "local C = Color3.fromRGB",
             "return ({",
             "\tpalette = { " + ", ".join("C(%d, %d, %d)" % c for c in car.palette) + " },",
             "\tparts = {"]
    for (k, p, s, c, m, R, t, n) in car.parts:
        vals = [str(k)] + [fmt(v) for v in p] + [fmt(v) for v in s] + [str(c + 1), '"%s"' % m, fmt(t), '"%s"' % n]
        if R != I3:
            vals.append("{" + ",".join(fmt(R[i][j]) for i in range(3) for j in range(3)) + "}")
        lines.append("\t\t{" + ",".join(vals) + "},")
    lines += ["\t},", "} :: any)", ""]
    with open(path, "w", encoding="utf-8") as f:
        f.write("\n".join(lines))


# pièces de décor exclues des dimensions de jeu (longueur / largeur / hauteur de la caisse)
DECOR = {"Wing", "Orbit", "Sigil", "Halo", "Star", "Glyph", "Sparkle", "Smoke", "Flame", "Trail"}


def main_paint(car):
    """Teinte principale : la couleur qui couvre le plus de volume parmi les pièces de carrosserie."""
    vol = {}
    for (k, p, s, c, m, R, t, n) in car.parts:
        if n in ("Body", "Roof", "Fender", "Hood", "Door") and t < 0.5:
            vol[c] = vol.get(c, 0) + s[0] * s[1] * s[2]
    if not vol:
        return car.palette[0]
    return car.palette[max(vol, key=vol.get)]


def export_all(cars):
    os.makedirs(MODELS_DIR, exist_ok=True)
    for f in os.listdir(MODELS_DIR):
        if f.endswith(".luau"):
            os.remove(os.path.join(MODELS_DIR, f))
    rows = []
    for car in cars:
        export_car(car, os.path.join(MODELS_DIR, car.id + ".luau"))
        lo, hi = car.bounds(DECOR)
        rows.append((car, hi[0] - lo[0], hi[1] - lo[1], hi[2] - lo[2], main_paint(car)))
    lines = ["--!strict",
             "-- GÉNÉRÉ par blender/carkit.py : la collection des zones 1 à 7 (fiches de la direction",
             "-- artistique). Les modèles sont dans ReplicatedStorage.Shared.CarModels.<id>.",
             "-- { id, nom, rareté, zone, poids, multiplicateur de valeur, longueur, largeur, hauteur, pièces, teinte }",
             "-- (dimensions de la caisse, sans le décor qui dépasse : ailes, orbites, halo...)",
             "local C = Color3.fromRGB",
             "return {"]
    for (car, w, h, l, paint) in rows:
        lines.append('\t{ "%s", "%s", "%s", %d, %s, %s, %s, %s, %s, %d, C(%d, %d, %d) },' % (
            car.id, car.name, car.rarity, car.zone, fmt(car.weight), fmt(car.mult), fmt(l), fmt(w), fmt(h), len(car.parts), *paint))
    lines += ["}", ""]
    with open(ROSTER_OUT, "w", encoding="utf-8") as f:
        f.write("\n".join(lines))
    return rows


# ------------------------------------------------------------------ rendu Blender
RARITY_COLORS = {
    "Common": (170, 178, 192), "Rare": (60, 150, 255), "Epic": (175, 85, 255), "Legendary": (255, 175, 30),
    "Mythic": (255, 70, 140), "Secret": (225, 45, 60), "Divine": (240, 200, 90),
}
RARITY_NAMES = {"Common": "Commun", "Uncommon": "Peu commun", "Rare": "Rare", "Epic": "Épique",
                "Legendary": "Légendaire", "Mythic": "Mythique", "Secret": "Secret", "Divine": "Divin"}


def lin(c):
    return tuple((v / 255) ** 2.2 for v in c)


def render_cars(cars, out_dir, samples=40, res=(900, 700)):
    import bpy
    import bmesh
    from mathutils import Vector
    os.makedirs(out_dir, exist_ok=True)

    def to_bl(v):
        return (v[0], -v[2], v[1])

    def material(name, rgb, mat, t):
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        nt = m.node_tree
        bsdf = nt.nodes["Principled BSDF"]
        col = lin(rgb) + (1.0,)
        bsdf.inputs["Base Color"].default_value = col
        if mat == "N":
            bsdf.inputs["Emission Color"].default_value = col
            bsdf.inputs["Emission Strength"].default_value = 5.0
        elif mat == "G":
            bsdf.inputs["Roughness"].default_value = 0.05
            bsdf.inputs["Transmission Weight"].default_value = 0.55
        elif mat in ("M", "F"):
            bsdf.inputs["Metallic"].default_value = 1.0
            bsdf.inputs["Roughness"].default_value = 0.28 if mat == "M" else 0.12
        elif mat == "I":
            bsdf.inputs["Roughness"].default_value = 0.08
            bsdf.inputs["Transmission Weight"].default_value = 0.35
        elif mat in ("S", "C"):
            bsdf.inputs["Roughness"].default_value = 0.9
        elif mat == "W":
            bsdf.inputs["Roughness"].default_value = 0.75
        else:
            bsdf.inputs["Roughness"].default_value = 0.32
            bsdf.inputs["Coat Weight"].default_value = 0.5
        if t > 0:
            bsdf.inputs["Alpha"].default_value = max(0.05, 1 - t)
        return m

    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = True
    scene.render.resolution_x, scene.render.resolution_y = res
    try:
        scene.view_settings.view_transform = "Standard"
    except Exception:
        pass

    for car in cars:
        for o in list(bpy.data.objects):
            bpy.data.objects.remove(o, do_unlink=True)
        for m in list(bpy.data.meshes):
            bpy.data.meshes.remove(m)
        for m in list(bpy.data.materials):
            bpy.data.materials.remove(m)
        groups = {}
        for part in car.parts:
            (k, p, s, c, m, R, t, n) = part
            groups.setdefault((c, m, round(t, 2)), []).append(part)
        lo, hi = car.bounds()
        for (c, m, t), plist in groups.items():
            me = bpy.data.meshes.new("m")
            bm = bmesh.new()
            for (k, p, s, cc, mm_, R, tt, n) in plist:
                vs = [bm.verts.new(to_bl(v)) for v in part_verts(k, p, s, R)]
                for f in part_faces(k):
                    try:
                        bm.faces.new([vs[i] for i in f])
                    except ValueError:
                        pass
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            bm.to_mesh(me)
            bm.free()
            ob = bpy.data.objects.new("p", me)
            ob.data.materials.append(material("mat", car.palette[c], m, t))
            scene.collection.objects.link(ob)
        rc = RARITY_COLORS.get(car.rarity, (200, 200, 200))
        L = hi[2] - lo[2]
        rad = max(L, hi[0] - lo[0]) * 0.6 + 1.2
        bpy.ops.mesh.primitive_cylinder_add(radius=rad, depth=1.0, location=(0, 0, -0.5), vertices=64)
        bpy.context.active_object.data.materials.append(material("pod", (72, 76, 88), "P", 0))
        bpy.ops.mesh.primitive_cylinder_add(radius=rad + 0.25, depth=0.6, location=(0, 0, -0.75), vertices=64)
        bpy.context.active_object.data.materials.append(material("ring", rc, "N", 0))
        bpy.ops.mesh.primitive_plane_add(size=400, location=(0, 0, -1.05))
        bpy.context.active_object.data.materials.append(material("floor", (226, 230, 238), "P", 0))
        world = bpy.data.worlds.new("w")
        scene.world = world
        world.use_nodes = True
        bg = world.node_tree.nodes["Background"]
        bg.inputs[0].default_value = lin((236, 240, 247)) + (1,)
        bg.inputs[1].default_value = 0.75
        bpy.ops.object.light_add(type="AREA", location=(-14, 16, 20))
        key = bpy.context.active_object
        key.data.energy = 9000
        key.data.size = 16
        key.rotation_euler = (math.radians(38), 0, math.radians(-138))
        bpy.ops.object.light_add(type="AREA", location=(18, 10, 12))
        fill = bpy.context.active_object
        fill.data.energy = 2600
        fill.data.size = 14
        fill.rotation_euler = (math.radians(58), 0, math.radians(122))
        bpy.ops.object.light_add(type="SUN", rotation=(math.radians(35), math.radians(10), math.radians(-30)))
        bpy.context.active_object.data.energy = 1.5
        cam_data = bpy.data.cameras.new("cam")
        cam = bpy.data.objects.new("cam", cam_data)
        scene.collection.objects.link(cam)
        scene.camera = cam
        H = hi[1] - lo[1]
        size = max(L * 1.05, H * 2.4, 9)
        dist = size * 1.5 + 3
        target = Vector((0, (lo[2] + hi[2]) / -2 * 0, H * 0.36))
        cam.location = Vector((-dist * 0.62, dist * 0.78, dist * 0.34 + H * 0.3))
        cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
        cam_data.lens = 50
        scene.render.filepath = os.path.join(out_dir, car.id + ".png")
        bpy.ops.render.render(write_still=True)
        print("rendu", car.id, len(car.parts), "pièces", flush=True)


def contact_sheets(cars, out_dir):
    """Planches par zone (comme les fiches de référence), à partir des rendus."""
    from PIL import Image, ImageDraw, ImageFont
    font_b = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
    zones = {}
    for c in cars:
        zones.setdefault(c.zone, []).append(c)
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
        d.text((W // 2, 82), "Throw the Car : collection de voitures", fill=(90, 94, 110), anchor="mm", font=ImageFont.truetype(font_b, 18))
        for i, c in enumerate(lst):
            x0 = 20 + (i % cols) * cw
            y0 = 110 + (i // cols) * ch
            rc = RARITY_COLORS.get(c.rarity, (200, 200, 200))
            d.rounded_rectangle((x0 + 6, y0 + 6, x0 + cw - 6, y0 + ch - 6), 18, fill=(255, 255, 255), outline=rc, width=4)
            p = os.path.join(out_dir, c.id + ".png")
            if os.path.exists(p):
                im = Image.open(p).convert("RGB")
                im.thumbnail((cw - 28, ch - 100))
                img.paste(im, (x0 + (cw - im.width) // 2, y0 + 16))
            d.text((x0 + cw // 2, y0 + ch - 66), c.name.upper(), fill=(20, 20, 26), anchor="mm", font=ImageFont.truetype(font_b, 22))
            label = RARITY_NAMES.get(c.rarity, c.rarity)
            tw = 22 + 11 * len(label)
            d.rounded_rectangle((x0 + cw // 2 - tw // 2, y0 + ch - 46, x0 + cw // 2 + tw // 2, y0 + ch - 18), 10, fill=rc)
            d.text((x0 + cw // 2, y0 + ch - 32), label, fill=(255, 255, 255), anchor="mm", font=ImageFont.truetype(font_b, 16))
        path = os.path.join(out_dir, "planche_zone_%d.jpg" % z)
        img.save(path, quality=90)
        out.append(path)
    return out


def main():
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import carkit_models
    cars = carkit_models.build_all()
    only = os.environ.get("CARS")
    rows = export_all(cars)
    for (car, w, h, l, _paint) in rows:
        print("%-20s %-10s z%d  %3d pièces  L %.1f  l %.1f  h %.1f" % (car.id, car.rarity, car.zone, len(car.parts), l, w, h))
    sel = None
    for a in sys.argv:
        if a.startswith("--render"):
            sel = a.split("=", 1)[1].split(",") if "=" in a else []
    if sel is not None:
        todo = [c for c in cars if not sel or c.id in sel]
        res = (900, 700)
        if os.environ.get("CAR_PREVIEW"):
            res = (560, 420)
        render_cars(todo, RENDER_DIR, samples=int(os.environ.get("CAR_SAMPLES", "40")), res=res)
    if "--sheets" in sys.argv:
        for p in contact_sheets(cars, RENDER_DIR):
            print("planche", p)
    _ = only


if __name__ == "__main__":
    main()
