# Throw the Car - kit des 8 crochets de la dépanneuse (boutique de crochets, étape 2).
# Sans interface :
#   blender -b --python blender/hookkit.py -- [ids...]      (sans id : tous les crochets)
# Écrit assets/hookkit/hookkit.fbx, hookkit_palette.png, hookkit_meta.json et des rendus
# assets/hookkit/renders/<id>_<vue>.png pour la revue.
#
# Conventions (comme blender/throwcar_kit.py) :
#   * 1 unité Blender = 1 stud. Z = haut. Le crochet pend sous son origine : l'origine (0, 0, 0)
#     est le point d'attache du câble, en haut de l'oeil. Le crochet s'ouvre vers +X.
#   * Une seule texture-palette (couleurs plates, filtrage "Closest") pour tout le kit.
#   * <Nom>_Glow = partie lumineuse du même crochet : passée en Neon dans Roblox.
#   * Export FBX vérifié pour Roblox : Blender (x, y, z) arrive en (-x, z, y).
import bpy, bmesh, json, math, os, sys
from mathutils import Vector, Matrix

ROOT = r"D:\Claude_rblx\assets\hookkit"
RENDERS = os.path.join(ROOT, "renders")
COLL = "HookKit"
MAX_TRIS = 4000

PAL = [
    "A0522D", "6B3A22", "C86A3A", "5E5A58", "3A3838", "8A8F98",  # 0-5 rouille, fer
    "D0D4DC", "9AA4B4", "3C4658", "FFC21E", "D89A10", "2E2A30",  # 6-11 acier, jaune
    "D83A3A", "3A7BD8", "2A2A2E", "FF7A1C", "FFD23C", "3C2C28",  # 12-17 aimant, magma
    "5CF0FF", "C85AFF", "EAF4FF", "1C2450", "FFE08A", "FFFFFF",  # 18-23 cristal, astral
    "F4EAD2", "E8B84A", "8A5A3A", "7AF0B0",                      # 24-27 céleste, bois
]
(RUST, RUST_D, RUST_L, IRON, IRON_D, LATCH,
 STEEL_L, STEEL, STEEL_D, YELLOW, YELLOW_D, DARK,
 RED, BLUE, RUBBER, LAVA, LAVA_Y, BASALT,
 CYAN, VIOLET, ICE, NAVY, GOLD_L, WHITE,
 IVORY, GOLD, WOOD, MINT) = range(len(PAL))
N = len(PAL)


# ------------------------------------------------------------------ palette
def palette_material():
    name = "HookKit_palette"
    img = bpy.data.images.get(name)
    if img:
        bpy.data.images.remove(img)
    S = 8
    img = bpy.data.images.new(name, S * N, S, alpha=False)
    px = []
    for _y in range(S):
        for x in range(S * N):
            h = PAL[x // S]
            px += [int(h[0:2], 16) / 255, int(h[2:4], 16) / 255, int(h[4:6], 16) / 255, 1.0]
    img.pixels = px
    img.filepath_raw = os.path.join(ROOT, "hookkit_palette.png")
    img.file_format = "PNG"
    img.save()
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Roughness"].default_value = 0.55
    tex = next((n for n in nt.nodes if n.type == "TEX_IMAGE"), None) or nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    tex.interpolation = "Closest"
    nt.links.new(tex.outputs[0], bsdf.inputs[0])
    return mat


def swatch_uv(col):
    return ((col + 0.5) / N, 0.5)


# ------------------------------------------------------------------ constructeur de pièces
class Part:
    """Accumule des faces colorées (index de palette) dans un bmesh."""

    def __init__(self):
        self.bm = bmesh.new()
        self.cols = {}

    def face(self, verts, col):
        f = self.bm.faces.new([self.bm.verts.new(v) for v in verts])
        self.cols[f] = col
        return f

    def tube(self, points, radii, cols, sides=10, closed=False, caps=True):
        """Tube le long d'une ligne de points dans le plan XZ (le repère tourne autour de Y)."""
        if isinstance(radii, (int, float)):
            radii = [radii] * len(points)
        if isinstance(cols, int):
            cols = [cols] * len(points)
        Y = Vector((0, 1, 0))
        rings = []
        n = len(points)
        for i, p in enumerate(points):
            p = Vector(p)
            if closed:
                t = Vector(points[(i + 1) % n]) - Vector(points[(i - 1) % n])
            else:
                t = Vector(points[min(i + 1, n - 1)]) - Vector(points[max(i - 1, 0)])
            t.normalize()
            nrm = t.cross(Y).normalized()
            ring = []
            for k in range(sides):
                a = 2 * math.pi * k / sides
                ring.append(self.bm.verts.new(p + radii[i] * (math.cos(a) * nrm + math.sin(a) * Y)))
            rings.append(ring)
        segs = n if closed else n - 1
        for i in range(segs):
            r0, r1 = rings[i], rings[(i + 1) % n]
            for k in range(sides):
                f = self.bm.faces.new([r0[k], r0[(k + 1) % sides], r1[(k + 1) % sides], r1[k]])
                self.cols[f] = cols[i]
        if caps and not closed:
            f = self.bm.faces.new(list(reversed(rings[0])))
            self.cols[f] = cols[0]
            f = self.bm.faces.new(rings[-1])
            self.cols[f] = cols[-1]
        return rings

    def cone_tip(self, base, tip, radius, col, sides=10):
        """Pointe : cône de base (centre, rayon) vers tip."""
        base, tip = Vector(base), Vector(tip)
        axis = (tip - base).normalized()
        ref = Vector((0, 1, 0)) if abs(axis.y) < 0.9 else Vector((1, 0, 0))
        u = axis.cross(ref).normalized()
        v = axis.cross(u).normalized()
        ring = [self.bm.verts.new(base + radius * (math.cos(2 * math.pi * k / sides) * u + math.sin(2 * math.pi * k / sides) * v)) for k in range(sides)]
        t = self.bm.verts.new(tip)
        for k in range(sides):
            f = self.bm.faces.new([ring[k], ring[(k + 1) % sides], t])
            self.cols[f] = col
        f = self.bm.faces.new(list(reversed(ring)))
        self.cols[f] = col

    def cylinder(self, center, radius, height, col, sides=12, axis="Z", col_cap=None):
        c = Vector(center)
        if axis == "Z":
            pts = [c + Vector((0, 0, -height / 2)), c + Vector((0, 0, height / 2))]
        elif axis == "Y":
            pts = [c + Vector((0, -height / 2, 0)), c + Vector((0, height / 2, 0))]
        else:
            pts = [c + Vector((-height / 2, 0, 0)), c + Vector((height / 2, 0, 0))]
        d = (pts[1] - pts[0]).normalized()
        ref = Vector((1, 0, 0)) if abs(d.x) < 0.9 else Vector((0, 1, 0))
        u = d.cross(ref).normalized()
        v = d.cross(u).normalized()
        rings = []
        for p in pts:
            rings.append([self.bm.verts.new(p + radius * (math.cos(2 * math.pi * k / sides) * u + math.sin(2 * math.pi * k / sides) * v)) for k in range(sides)])
        for k in range(sides):
            f = self.bm.faces.new([rings[0][k], rings[0][(k + 1) % sides], rings[1][(k + 1) % sides], rings[1][k]])
            self.cols[f] = col
        f = self.bm.faces.new(list(reversed(rings[0])))
        self.cols[f] = col_cap if col_cap is not None else col
        f = self.bm.faces.new(rings[1])
        self.cols[f] = col_cap if col_cap is not None else col

    def box(self, center, size, col, rot=None):
        cx, cy, cz = center
        sx, sy, sz = (s / 2 for s in size)
        m = rot or Matrix.Identity(3)
        c = Vector(center)
        corners = [c + m @ Vector((x * sx, y * sy, z * sz)) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
        vs = [self.bm.verts.new(p) for p in corners]
        quads = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
        for q in quads:
            f = self.bm.faces.new([vs[i] for i in q])
            self.cols[f] = col

    def mark(self):
        """Repère pour rotate_since : nombre de sommets déjà créés."""
        return len(self.bm.verts)

    def rotate_since(self, mark, angle_deg, axis="Z", pivot=(0, 0, 0)):
        """Tourne les sommets créés depuis mark (pour poser une pièce hors du plan XZ)."""
        self.bm.verts.ensure_lookup_table()
        verts = [self.bm.verts[i] for i in range(mark, len(self.bm.verts))]
        bmesh.ops.rotate(self.bm, verts=verts, cent=Vector(pivot), matrix=Matrix.Rotation(math.radians(angle_deg), 3, axis))

    def to_object(self, name, mat):
        bm = self.bm
        bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
        uv = bm.loops.layers.uv.new("UVMap")
        for f in bm.faces:
            u = swatch_uv(self.cols.get(f, 0))
            for loop in f.loops:
                loop[uv].uv = u
        me = bpy.data.meshes.new(name)
        bm.to_mesh(me)
        bm.free()
        obj = bpy.data.objects.new(name, me)
        obj.data.materials.append(mat)
        for p in obj.data.polygons:
            p.use_smooth = False
        return obj


def arc(center, radius, a0, a1, steps):
    """Points d'un arc dans le plan XZ (angles en degrés, 0 = +X, 90 = +Z)."""
    cx, cz = center
    out = []
    for i in range(steps + 1):
        a = math.radians(a0 + (a1 - a0) * i / steps)
        out.append((cx + radius * math.cos(a), 0, cz + radius * math.sin(a)))
    return out


def lerp(a, b, t):
    return a + (b - a) * t


# ------------------------------------------------------------------ modèles
def hook_rusty(p, glow):
    """Crochet rouillé : oeil épais, collier boulonné, tige, crochet en J avec loquet de sécurité,
    plaques de rouille par anneaux."""
    # Oeil (anneau fermé) : origine en haut
    eye = arc((0, -0.62), 0.5, 90, 450, 20)[:-1]
    p.tube(eye, 0.15, [RUST if i % 5 else RUST_D for i in range(len(eye))], sides=10, closed=True)
    # Collier et boulons
    p.cylinder((0, 0, -1.22), 0.34, 0.36, IRON_D, sides=12)
    p.cylinder((0, 0, -1.02), 0.24, 0.1, IRON, sides=12)
    for k in range(4):
        a = k * math.pi / 2
        p.cylinder((0.34 * math.cos(a), 0.34 * math.sin(a), -1.22), 0.06, 0.12, LATCH, sides=6, axis="X" if k % 2 == 0 else "Y")
    # Tige
    shank = [(0, 0, -1.4), (0, 0, -1.9), (0, 0, -2.45)]
    p.tube(shank, [0.25, 0.24, 0.24], [RUST, RUST_L, RUST], sides=12, caps=False)
    # Crochet en J : du bas de la tige, tour par le bas, remonte côté +X
    curve = arc((0.72, -2.45), 0.72, 180, 395, 18)
    radii = [lerp(0.24, 0.15, i / (len(curve) - 1)) for i in range(len(curve))]
    cols = [RUST if (i // 3) % 2 == 0 else RUST_D for i in range(len(curve))]
    cols[7] = RUST_L
    p.tube([(0, 0, -2.45)] + curve[1:], radii[:1] + radii[1:], cols, sides=12, caps=False)
    last = Vector(curve[-1])
    prev = Vector(curve[-2])
    p.cone_tip(last, last + (last - prev).normalized() * 0.32, radii[-1], RUST_D, sides=12)
    # Loquet de sécurité : lame qui ferme l'ouverture, de la tige vers la pointe
    a = Vector((0.18, 0, -1.75))
    b = last + Vector((-0.06, 0, 0.08))
    mid = (a + b) / 2
    d = b - a
    ang = math.atan2(d.z, d.x)
    p.box(mid, (d.length, 0.2, 0.13), LATCH, rot=Matrix.Rotation(-ang, 3, "Y"))
    p.cylinder((0.18, 0, -1.75), 0.09, 0.26, IRON, sides=8, axis="Y")


def j_hook(p, top_z, center_x, radius, r0, r1, cols, a_end=395, steps=18, sides=12, tip=0.32, tip_col=None):
    """Crochet en J commun : de (0, top_z) autour d'un cercle de centre (center_x, top_z), pointe au bout.
    Renvoie (position de la pointe, rayon au bout)."""
    curve = arc((center_x, top_z), radius, 180, a_end, steps)
    radii = [lerp(r0, r1, i / (len(curve) - 1)) for i in range(len(curve))]
    if isinstance(cols, int):
        cols = [cols] * len(curve)
    p.tube(curve, radii, cols, sides=sides, caps=False)
    last, prev = Vector(curve[-1]), Vector(curve[-2])
    p.cone_tip(last, last + (last - prev).normalized() * tip, radii[-1], tip_col if tip_col is not None else cols[-1], sides=sides)
    return last, radii[-1]


def hook_steel(p, glow):
    """Crochet d'acier : manille en U avec axe vissé (pas d'anneau), émerillon à deux étages,
    grand J poli avec loquet jaune."""
    # Manille : U renversé + axe traversant
    u = arc((0, -0.55), 0.42, 0, 180, 12)
    p.tube([(0.42, 0, -1.05)] + u + [(-0.42, 0, -1.05)], 0.12, STEEL_L, sides=10)
    p.cylinder((0, 0, -1.05), 0.1, 1.2, STEEL_D, sides=8, axis="X")
    p.cylinder((0.62, 0, -1.05), 0.17, 0.12, STEEL, sides=6, axis="X")
    p.cylinder((-0.62, 0, -1.05), 0.17, 0.12, STEEL, sides=6, axis="X")
    # Émerillon : deux tambours
    p.cylinder((0, 0, -1.3), 0.3, 0.3, STEEL, sides=14, col_cap=STEEL_L)
    p.cylinder((0, 0, -1.58), 0.22, 0.26, STEEL_D, sides=14)
    p.cylinder((0, 0, -1.84), 0.33, 0.26, STEEL, sides=14, col_cap=STEEL_L)
    # Tige et J
    p.tube([(0, 0, -1.97), (0, 0, -2.6)], 0.26, STEEL_L, sides=14, caps=False)
    cols = [STEEL_L if i % 4 else STEEL for i in range(21)]
    last, _ = j_hook(p, -2.6, 0.85, 0.85, 0.27, 0.16, cols, a_end=400, steps=20, sides=14, tip=0.36, tip_col=STEEL)
    # Loquet jaune à ressort
    a = Vector((0.2, 0, -2.0))
    b = last + Vector((-0.05, 0, 0.1))
    d = b - a
    p.box((a + b) / 2, (d.length, 0.22, 0.12), YELLOW, rot=Matrix.Rotation(-math.atan2(d.z, d.x), 3, "Y"))
    p.cylinder((0.2, 0, -2.0), 0.1, 0.3, STEEL_D, sides=8, axis="Y")


def hook_tow(p, glow):
    """Grappin de remorqueur : trois griffes à 120° autour d'une tige jaune à bandes noires,
    anneau de câble au sommet."""
    eye = arc((0, -0.45), 0.36, 90, 450, 16)[:-1]
    p.tube(eye, 0.13, DARK, sides=10, closed=True)
    # Tige à bandes de danger
    p.cylinder((0, 0, -0.95), 0.2, 0.22, DARK, sides=12)
    for i in range(5):
        p.cylinder((0, 0, -1.15 - i * 0.26), 0.24, 0.26, YELLOW if i % 2 == 0 else DARK, sides=12)
    p.cylinder((0, 0, -2.5), 0.4, 0.3, YELLOW_D, sides=12, col_cap=YELLOW)
    # Trois griffes : chacune un arc dans le plan XZ, tourné autour de Z
    for k in range(3):
        m = p.mark()
        claw = arc((0.85, -2.5), 0.7, 180, 385, 14)
        radii = [lerp(0.2, 0.09, i / (len(claw) - 1)) for i in range(len(claw))]
        cols = [YELLOW if i < len(claw) - 3 else DARK for i in range(len(claw))]
        p.tube(claw, radii, cols, sides=10, caps=True)
        last, prev = Vector(claw[-1]), Vector(claw[-2])
        p.cone_tip(last, last + (last - prev).normalized() * 0.28, radii[-1], DARK, sides=10)
        p.rotate_since(m, k * 120)


def hook_magnet(p, glow):
    """Crochet aimanté : gros aimant en fer à cheval rouge aux pôles argentés, suspendu par une
    chaîne courte ; arcs de champ magnétique lumineux entre les pôles."""
    eye = arc((0, -0.4), 0.3, 90, 450, 14)[:-1]
    p.tube(eye, 0.11, STEEL, sides=8, closed=True)
    # Deux maillons de chaîne
    m = p.mark()
    link = arc((0, -0.95), 0.22, 90, 450, 12)[:-1]
    p.tube([(c[0] * 0.7, 0, c[2]) for c in link], 0.08, STEEL_D, sides=8, closed=True)
    p.rotate_since(m, 90, "Z", (0, 0, -0.95))
    p.cylinder((0, 0, -1.3), 0.36, 0.18, STEEL_D, sides=12)
    # Fer à cheval : U ouvert vers le bas
    u = arc((0, -2.1), 0.72, 0, 180, 16)
    legs = [(0.72, 0, -2.75)] + u + [(-0.72, 0, -2.75)]
    cols = [RED] * len(legs)
    p.tube(legs, 0.3, cols, sides=4)
    p.box((0.72, 0, -2.95), (0.62, 0.62, 0.42), STEEL_L)
    p.box((-0.72, 0, -2.95), (0.62, 0.62, 0.42), STEEL_L)
    p.box((0, 0, -1.42), (0.5, 0.5, 0.22), BLUE)
    # Champ magnétique (Neon)
    for i, r in enumerate((0.45, 0.62)):
        f = arc((0, -3.05), r, 180, 360, 12)
        glow.tube(f, 0.045, CYAN, sides=6)


def hook_magma(p, glow):
    """Griffe de magma : une seule serre de basalte, massive et facettée, avec épines sur le dos ;
    fissures de lave lumineuses."""
    eye = arc((0, -0.5), 0.38, 90, 450, 10)[:-1]
    p.tube(eye, 0.16, BASALT, sides=6, closed=True)
    p.cylinder((0, 0, -1.08), 0.36, 0.34, DARK, sides=6)
    spine = [(0, 0, -1.25), (-0.05, 0, -1.8), (0, 0, -2.4)]
    p.tube(spine, [0.34, 0.36, 0.34], BASALT, sides=6, caps=False)
    last, _ = j_hook(p, -2.4, 0.9, 0.9, 0.34, 0.12, BASALT, a_end=405, steps=12, sides=6, tip=0.55, tip_col=DARK)
    # Épines sur le dos de la serre (côté -X puis dessous)
    for a in (150, 185, 215, 245, 275):
        r = math.radians(a)
        base = Vector((0.9 + 0.9 * math.cos(r) * 1.0, 0, -2.4 + 0.9 * math.sin(r)))
        out = Vector((math.cos(r), 0, math.sin(r)))
        p.cone_tip(base + out * 0.2, base + out * 0.68, 0.14, DARK, sides=5)
    # Fissures de lave : fines bandes sur la face avant et arrière
    for y in (-0.33, 0.33):
        crack = [(c[0], y, c[2]) for c in arc((0.9, -2.4), 0.9, 190, 330, 10)]
        glow.tube(crack, 0.05, LAVA, sides=5)
    glow.cylinder((0, 0, -1.08), 0.38, 0.06, LAVA_Y, sides=6)


def hook_crystal(p, glow):
    """Crochet de cristal : segments de cristal taillés (5 pans) cyan et violet, grappe d'éclats
    au collier, coeur lumineux."""
    eye = arc((0, -0.45), 0.34, 90, 450, 10)[:-1]
    p.tube(eye, 0.12, [CYAN if i % 2 else VIOLET for i in range(len(eye))], sides=5, closed=True)
    p.cylinder((0, 0, -0.95), 0.26, 0.2, NAVY, sides=5)
    # Éclats autour du collier
    for k in range(5):
        a = math.radians(k * 72 + 20)
        d = Vector((math.cos(a), math.sin(a), 0.6)).normalized()
        base = Vector((0, 0, -1.1))
        p.cone_tip(base + d * 0.15, base + d * (0.7 + 0.15 * (k % 2)), 0.13, CYAN if k % 2 else VIOLET, sides=4)
    p.tube([(0, 0, -1.1), (0, 0, -2.5)], [0.22, 0.22], ICE, sides=5, caps=False)
    cols = [CYAN if (i // 2) % 2 == 0 else VIOLET for i in range(15)]
    j_hook(p, -2.5, 0.78, 0.78, 0.23, 0.1, cols, a_end=400, steps=14, sides=5, tip=0.5, tip_col=ICE)
    # Coeur lumineux dans la tige
    glow.cylinder((0, 0, -1.8), 0.12, 1.2, MINT, sides=5)


def hook_astral(p, glow):
    """Ancre astrale : vraie ancre (jas, verge, deux pattes aux pointes de flèche), bleu nuit et or,
    étoile lumineuse à l'organeau."""
    eye = arc((0, -0.42), 0.32, 90, 450, 14)[:-1]
    p.tube(eye, 0.1, GOLD, sides=8, closed=True)
    # Jas (barre transversale)
    p.cylinder((0, 0, -0.95), 0.1, 1.5, GOLD, sides=8, axis="Y")
    p.cylinder((0, 0.78, -0.95), 0.16, 0.12, GOLD_L, sides=8, axis="Y")
    p.cylinder((0, -0.78, -0.95), 0.16, 0.12, GOLD_L, sides=8, axis="Y")
    # Verge
    p.tube([(0, 0, -0.8), (0, 0, -3.0)], [0.2, 0.24], NAVY, sides=8)
    p.cylinder((0, 0, -1.6), 0.26, 0.12, GOLD, sides=8)
    p.cylinder((0, 0, -2.3), 0.28, 0.12, GOLD, sides=8)
    # Deux pattes en arc depuis le diamant (bas de la verge)
    for side in (1, -1):
        pts = [(side * c[0], 0, c[2]) for c in arc((0, -2.2), 1.0, 270, 340, 8)]
        p.tube([(0, 0, -3.15)] + pts[1:], [lerp(0.24, 0.14, i / len(pts)) for i in range(len(pts))], NAVY, sides=8, caps=True)
        last, prev = Vector(pts[-1]), Vector(pts[-2])
        dirv = (last - prev).normalized()
        # Pointe en flèche dorée
        p.cone_tip(last, last + dirv * 0.55, 0.32, GOLD, sides=4)
    p.cone_tip((0, 0, -3.0), (0, 0, -3.45), 0.26, GOLD, sides=4)
    # Étoile lumineuse
    for k in range(5):
        a = math.radians(90 + k * 72)
        glow.cone_tip((0, 0, -0.42), (0.36 * math.cos(a), 0, -0.42 + 0.36 * math.sin(a)), 0.09, GOLD_L, sides=4)


def hook_celestial(p, glow):
    """Crochet céleste : crochet ivoire et or à double volute, ailes de plumes au collier,
    auréole lumineuse au-dessus."""
    eye = arc((0, -0.5), 0.3, 90, 450, 16)[:-1]
    p.tube(eye, 0.1, GOLD, sides=10, closed=True)
    p.cylinder((0, 0, -0.95), 0.32, 0.3, GOLD, sides=16, col_cap=GOLD_L)
    # Ailes : plumes en éventail de chaque côté (plan XZ)
    for side in (1, -1):
        for i in range(5):
            ang = math.radians(10 + i * 16)
            length = 1.25 - i * 0.16
            c = Vector((side * (0.3 + math.cos(ang) * length / 2), 0, -0.9 + math.sin(ang) * length / 2))
            p.box(c, (length, 0.1, 0.2), IVORY if i % 2 == 0 else WHITE, rot=Matrix.Rotation(-side * ang, 3, "Y"))
    # Tige ivoire ornée
    p.tube([(0, 0, -1.1), (0, 0, -2.5)], [0.24, 0.24], IVORY, sides=14, caps=False)
    for z in (-1.4, -1.9, -2.4):
        p.cylinder((0, 0, z), 0.28, 0.1, GOLD, sides=14)
    cols = [IVORY if i % 5 else GOLD for i in range(19)]
    last, r = j_hook(p, -2.5, 0.8, 0.8, 0.25, 0.14, cols, a_end=380, steps=18, sides=14, tip=0.01, tip_col=GOLD)
    # Volute en spirale au bout
    curl = []
    for i in range(14):
        a = math.radians(20 + i * 22)
        rad = 0.3 * (1 - i / 18)
        curl.append((last.x - 0.3 + rad * math.cos(a) + 0.3, 0, last.z + rad * math.sin(a)))
    p.tube([tuple(last)] + curl, [lerp(r, 0.06, i / 14) for i in range(15)], GOLD, sides=10)
    # Auréole
    halo = arc((0, 0.25), 0.55, 0, 360, 24)[:-1]
    m = glow.mark()
    glow.tube(halo, 0.06, GOLD_L, sides=6, closed=True)
    glow.rotate_since(m, 75, "X", (0, 0, 0.25))


MODELS = {
    "rusty": ("Hook_Rusty", hook_rusty),
    "steel": ("Hook_Steel", hook_steel),
    "tow": ("Hook_Tow", hook_tow),
    "magnet": ("Hook_Magnet", hook_magnet),
    "magma": ("Hook_Magma", hook_magma),
    "crystal": ("Hook_Crystal", hook_crystal),
    "astral": ("Hook_Astral", hook_astral),
    "celestial": ("Hook_Celestial", hook_celestial),
}


# ------------------------------------------------------------------ rendus
def look_at(obj, target):
    d = Vector(target) - obj.location
    obj.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()


def render_views(obj, hook_id):
    scene = bpy.context.scene
    for o in bpy.data.collections[COLL].objects:
        o.hide_render = o.name not in (obj.name, obj.name + "_Glow")
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 640
    scene.render.resolution_y = 640
    scene.render.film_transparent = False
    world = scene.world or bpy.data.worlds.new("World")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    bg.inputs[0].default_value = (0.32, 0.36, 0.42, 1)
    bg.inputs[1].default_value = 0.9
    if "KeyLight" not in bpy.data.objects:
        sun = bpy.data.lights.new("KeyLight", "SUN")
        sun.energy = 3.5
        so = bpy.data.objects.new("KeyLight", sun)
        so.rotation_euler = (math.radians(50), math.radians(10), math.radians(-35))
        scene.collection.objects.link(so)
        rim = bpy.data.lights.new("RimLight", "SUN")
        rim.energy = 1.5
        ro = bpy.data.objects.new("RimLight", rim)
        ro.rotation_euler = (math.radians(60), 0, math.radians(150))
        scene.collection.objects.link(ro)
    cam_data = bpy.data.cameras.get("HookCam") or bpy.data.cameras.new("HookCam")
    cam_data.type = "ORTHO"
    cam = bpy.data.objects.get("HookCam") or bpy.data.objects.new("HookCam", cam_data)
    if cam.name not in scene.collection.objects:
        scene.collection.objects.link(cam)
    scene.camera = cam
    mn = Vector([min(v.co[i] for v in obj.data.vertices) for i in range(3)])
    mx = Vector([max(v.co[i] for v in obj.data.vertices) for i in range(3)])
    center = obj.location + (mn + mx) / 2
    cam_data.ortho_scale = max(mx - mn) * 1.35
    views = {
        "face": Vector((0, -12, 0.5)),
        "cote": Vector((12, 0, 0.5)),
        "trois_quarts": Vector((8, -8, 5)),
    }
    for name, off in views.items():
        cam.location = center + off
        look_at(cam, center)
        scene.render.filepath = os.path.join(RENDERS, f"{hook_id}_{name}.png")
        bpy.ops.render.render(write_still=True)


# ------------------------------------------------------------------ construction et export
def tri_count(obj):
    return sum(len(p.vertices) - 2 for p in obj.data.polygons)


def main(ids):
    os.makedirs(RENDERS, exist_ok=True)
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    coll = bpy.data.collections.get(COLL) or bpy.data.collections.new(COLL)
    if coll.name not in bpy.context.scene.collection.children:
        bpy.context.scene.collection.children.link(coll)
    mat = palette_material()
    meta = {}
    built = []
    for hook_id in ids:
        name, fn = MODELS[hook_id]
        part, glow = Part(), Part()
        fn(part, glow)
        objs = [part.to_object(name, mat)]
        if glow.bm.faces:
            objs.append(glow.to_object(name + "_Glow", mat))
        else:
            glow.bm.free()
        for o in objs:
            coll.objects.link(o)
        main_obj = objs[0]
        tris = tri_count(main_obj) + (tri_count(objs[1]) if len(objs) > 1 else 0)
        assert tris <= MAX_TRIS, f"{hook_id} : {tris} triangles > {MAX_TRIS}"
        mn = [min(v.co[i] for o in objs for v in o.data.vertices) for i in range(3)]
        mx = [max(v.co[i] for o in objs for v in o.data.vertices) for i in range(3)]
        meta[hook_id] = {
            "model": name,
            "tris": tris,
            "size": [round(mx[i] - mn[i], 3) for i in range(3)],
            "min": [round(c, 3) for c in mn],
            "max": [round(c, 3) for c in mx],
            "glow": len(objs) > 1,
        }
        render_views(main_obj, hook_id)
        built += objs
        print(f"[hookkit] {hook_id}: {tris} triangles, taille {meta[hook_id]['size']}")
    bpy.ops.object.select_all(action="DESELECT")
    for o in built:
        o.select_set(True)
    bpy.context.view_layer.objects.active = built[0]
    bpy.ops.export_scene.fbx(filepath=os.path.join(ROOT, "hookkit.fbx"), use_selection=True, object_types={'MESH'},
                             global_scale=1.0, apply_unit_scale=True, apply_scale_options='FBX_SCALE_UNITS',
                             axis_forward='-Z', axis_up='Y', bake_space_transform=True, use_mesh_modifiers=True,
                             mesh_smooth_type='FACE', use_triangles=True, colors_type='NONE', add_leaf_bones=False,
                             bake_anim=False, path_mode='COPY', embed_textures=True)
    meta_path = os.path.join(ROOT, "hookkit_meta.json")
    old = {}
    if os.path.exists(meta_path) and len(ids) < len(MODELS):
        with open(meta_path, encoding="utf-8") as fh:
            old = json.load(fh)
    old.update(meta)
    with open(meta_path, "w", encoding="utf-8") as fh:
        json.dump(old, fh, indent=1)
    contact_sheet([i for i in MODELS if os.path.exists(os.path.join(RENDERS, f"{i}_trois_quarts.png"))])


def contact_sheet(ids, view="trois_quarts", cols=4):
    """Planche de revue : les rendus d'une vue côte à côte, dans l'ordre des crochets."""
    if not ids:
        return
    imgs = [bpy.data.images.load(os.path.join(RENDERS, f"{i}_{view}.png"), check_existing=False) for i in ids]
    w, h = imgs[0].size
    rows = (len(imgs) + cols - 1) // cols
    sheet = bpy.data.images.new("HookSheet", w * cols, h * rows, alpha=False)
    px = [0.3] * (w * cols * h * rows * 4)
    for n, img in enumerate(imgs):
        src = list(img.pixels)
        cx, cy = n % cols, rows - 1 - n // cols
        for y in range(h):
            dst = ((cy * h + y) * w * cols + cx * w) * 4
            px[dst:dst + w * 4] = src[y * w * 4:(y + 1) * w * 4]
    sheet.pixels = px
    sheet.filepath_raw = os.path.join(RENDERS, f"planche_{view}.png")
    sheet.file_format = "PNG"
    sheet.save()


argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
main(argv or list(MODELS.keys()))
