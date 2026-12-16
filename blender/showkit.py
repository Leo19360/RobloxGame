# Throw the Car - le plateau de présentation des voitures (roulette de capture et scène d'apparition),
# modélisé dans Blender. Remplace les blocs simples de CaptureReel : podium tournant, portique scanner,
# panneaux du fond et leurs tubes de lumière, pont de projecteurs, colonne de levage, griffes qui
# enserrent la voiture, lames de lumière, anneau de choc ; et pour l'impact du crochet : fissure et gravats.
#
#   "C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" -b --python blender/showkit.py -- [--render]
#
# Sorties : assets/kits/showkit.fbx / .blend (pièces + scène modèle assemblée) / _meta.json,
# src/shared/Config/ShowKitMeta.luau, assets/renders/showkit_*.png (avec --render).
#
# Repère : Blender X = largeur, +Y = vers la caméra du plateau, Z = haut ; en Roblox (x, y, z) Blender
# -> (-x, z, y). Chaque pièce a son origine à son pivot (sol au centre pour le décor, charnière pour une
# griffe, pied pour une lame) ; une pièce = une couleur (donnée par Roblox). Le jeu pose une pièce avec
# cf * CFrame.new(meta.center) : le pivot Blender tombe sur cf.
import os, sys, math, random
import bpy, bmesh
from mathutils import Vector, Matrix

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import townkit as T
from townkit import new_bm, finish, add_box, extrude_profile, lathe, tube

T.KIT_NAME, T.SOURCE = "ShowKit", "showkit"
T.FBX = os.path.join(T.OUT_DIR, "showkit.fbx")
T.BLEND = os.path.join(T.OUT_DIR, "showkit.blend")
T.META = os.path.join(T.OUT_DIR, "showkit_meta.json")
T.LUAU = os.path.join(T.ROOT, "src", "shared", "Config", "ShowKitMeta.luau")
T.PREVIEW_DIR = os.path.join(T.ROOT, "tools", "ShowKitPreview")
RENDER_DIR = os.path.join(T.ROOT, "assets", "renders")

DARK = (0.09, 0.10, 0.14)
STEEL = (0.32, 0.34, 0.40)
CHROME = (0.80, 0.82, 0.88)
GLOW = (0.55, 0.75, 1.0)
ROCK = (0.36, 0.33, 0.30)


# ------------------------------------------------------------------ outils
def xform(verts, m):
    for v in verts:
        v.co = m @ v.co


def rot_z(a):
    return Matrix.Rotation(a, 4, "Z")


def ring(bm, prof, seg=32, z0=0.0):
    """Profil fermé (rayon, z) tourné autour de Z, sans bouchons : anneaux, gorges lumineuses."""
    rings = []
    for k in range(seg):
        a = 2 * math.pi * k / seg
        ca, sa = math.cos(a), math.sin(a)
        rings.append([bm.verts.new((r * ca, r * sa, z0 + z)) for (r, z) in prof])
    n = len(prof)
    for k in range(seg):
        r0, r1 = rings[k], rings[(k + 1) % seg]
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((r0[i], r1[i], r1[j], r0[j]))


def prism_y(bm, pts, y0, y1):
    """Profil fermé (x, z) extrudé le long de Y."""
    a = [bm.verts.new((x, y0, z)) for (x, z) in pts]
    b = [bm.verts.new((x, y1, z)) for (x, z) in pts]
    n = len(pts)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(list(reversed(a)))
    bm.faces.new(b)


def around(bm, count, fn, a0=0.0):
    """Répète fn(bm) -> verts autour de Z."""
    for k in range(count):
        verts = fn(bm)
        xform(verts, rot_z(a0 + 2 * math.pi * k / count))


def box_verts(bm, *a, **kw):
    before = set(bm.verts)
    add_box(bm, *a, **kw)
    return [v for v in bm.verts if v not in before]


def tube_verts(bm, *a, **kw):
    before = set(bm.verts)
    tube(bm, *a, **kw)
    return [v for v in bm.verts if v not in before]


# ------------------------------------------------------------------ podium tournant
POD_R = 6.9  # rayon du plateau qui tourne
POD_TOP = 0.8  # hauteur du dessus du plateau (la voiture se pose là)


def pod_base():
    bm = new_bm()
    lathe(bm, [(7.95, 0.0), (7.95, 0.16), (7.7, 0.34), (7.7, 0.5), (7.38, 0.62), (7.0, 0.62), (7.0, 0.3)], seg=40)
    # contreforts : douze cales qui donnent du relief à la jupe
    around(bm, 12, lambda b: box_verts(b, -0.45, 7.55, 0.0, 0.45, 8.25, 0.42, bevel=0.1), a0=math.pi / 12)
    finish("Pod_Base", bm, DARK, budget=1400)


def pod_glow():
    bm = new_bm()
    ring(bm, [(7.38, 0.62), (7.7, 0.5), (7.74, 0.56), (7.4, 0.69)], seg=40)
    around(bm, 12, lambda b: box_verts(b, -0.3, 7.93, 0.05, 0.3, 7.99, 0.13))
    finish("Pod_Glow", bm, GLOW, budget=900)


def pod_top():
    bm = new_bm()
    lathe(bm, [(0.0, 0.78), (1.2, 0.78), (1.3, 0.72), (2.9, 0.72), (3.0, 0.78), (6.2, 0.78), (6.3, 0.72), (6.55, 0.72),
               (6.65, POD_TOP), (6.85, POD_TOP), (POD_R, 0.72), (POD_R, 0.34)], seg=40)
    # huit nervures rayonnantes : on voit le plateau tourner
    around(bm, 8, lambda b: box_verts(b, -0.14, 3.2, 0.76, 0.14, 6.0, 0.83, bevel=0.03))
    finish("Pod_Top", bm, STEEL, budget=1500)


def pod_mark():
    bm = new_bm()
    around(bm, 24, lambda b: box_verts(b, -0.2, 6.32, 0.72, 0.2, 6.53, 0.775))
    around(bm, 12, lambda b: box_verts(b, -0.32, 1.7, 0.72, 0.32, 2.5, 0.765), a0=math.pi / 12)
    finish("Pod_Mark", bm, GLOW, budget=500)


# ------------------------------------------------------------------ colonne de levage (sous le plateau)
LIFT_H = 3.4


def lift_col():
    bm = new_bm()
    lathe(bm, [(2.9, 0.0), (2.9, 0.9), (2.75, 1.0), (2.4, 1.0), (2.4, 1.9), (2.25, 2.0), (1.9, 2.0), (1.9, 2.9),
               (1.75, 3.0), (2.6, 3.15), (2.6, LIFT_H)], seg=24, z0=-LIFT_H)
    finish("Lift_Col", bm, STEEL, budget=700)


def lift_glow():
    bm = new_bm()
    for z in (0.9, 1.9, 2.9):
        r = {0.9: 2.9, 1.9: 2.4, 2.9: 1.9}[z]
        ring(bm, [(r + 0.02, z - 0.22), (r + 0.06, z - 0.22), (r + 0.06, z - 0.08), (r + 0.02, z - 0.08)], seg=24, z0=-LIFT_H)
    finish("Lift_Glow", bm, GLOW, budget=700)


# ------------------------------------------------------------------ portique scanner
GATE_W = 8.9  # demi-largeur intérieure
GATE_H = 14.6  # hauteur sous la poutre


def gate_frame():
    bm = new_bm()
    for s in (-1, 1):
        x0, x1 = (GATE_W, GATE_W + 1.4) if s > 0 else (-GATE_W - 1.4, -GATE_W)
        add_box(bm, x0, -0.7, 0.0, x1, 0.7, GATE_H + 1.0, bevel=0.2)
        add_box(bm, x0 - 0.6, -1.7, 0.0, x1 + 0.6, 1.7, 0.45, bevel=0.14)  # pied
        add_box(bm, x0 - 0.25, -1.05, 0.45, x1 + 0.25, 1.05, 1.2, bevel=0.12)  # socle
        # ailettes de refroidissement sur le flanc extérieur
        for z in (3.2, 5.0, 6.8, 8.6, 10.4):
            xa, xb = (x1, x1 + 0.5) if s > 0 else (x0 - 0.5, x0)
            add_box(bm, xa, -0.5, z, xb, 0.5, z + 0.9, bevel=0.08)
        # gousset d'angle
        if s > 0:
            prism_y(bm, [(GATE_W, GATE_H - 2.4), (GATE_W, GATE_H), (GATE_W - 2.4, GATE_H)], -0.45, 0.45)
        else:
            prism_y(bm, [(-GATE_W, GATE_H), (-GATE_W, GATE_H - 2.4), (-GATE_W + 2.4, GATE_H)], -0.45, 0.45)
    add_box(bm, -GATE_W - 1.4, -0.7, GATE_H, GATE_W + 1.4, 0.7, GATE_H + 1.4, bevel=0.2)  # poutre
    add_box(bm, -2.4, -0.95, GATE_H + 1.4, 2.4, 0.95, GATE_H + 2.5, bevel=0.25)  # boîtier du scanner
    add_box(bm, -3.4, -0.5, GATE_H + 1.4, -2.4, 0.5, GATE_H + 1.9, bevel=0.12)
    add_box(bm, 2.4, -0.5, GATE_H + 1.4, 3.4, 0.5, GATE_H + 1.9, bevel=0.12)
    finish("Gate_Frame", bm, DARK, budget=1600)


def gate_glow():
    bm = new_bm()
    for s in (-1, 1):
        # tube intérieur du montant, puis filets de façade (côté caméra et côté fond)
        xa, xb = (GATE_W - 0.2, GATE_W) if s > 0 else (-GATE_W, -GATE_W + 0.2)
        add_box(bm, xa, -0.36, 1.3, xb, 0.36, GATE_H - 2.5)
        xc = s * (GATE_W + 0.7)
        for y0, y1 in ((0.7, 0.77), (-0.77, -0.7)):
            add_box(bm, xc - 0.16, y0, 1.5, xc + 0.16, y1, GATE_H + 0.4)
    add_box(bm, -GATE_W + 2.5, -0.36, GATE_H - 0.2, GATE_W - 2.5, 0.36, GATE_H)  # sous la poutre
    prism_y(bm, [(-1.2, GATE_H - 0.2), (1.2, GATE_H - 0.2), (0.0, GATE_H - 1.45)], -0.22, 0.22)  # flèche
    add_box(bm, -1.9, 0.95, GATE_H + 1.7, 1.9, 1.02, GATE_H + 2.2)  # écran du boîtier
    finish("Gate_Glow", bm, GLOW, budget=400)


def gate_chrome():
    bm = new_bm()
    for s in (-1, 1):
        xc = s * (GATE_W + 0.7)
        for dx in (-1.0, 1.0):
            for dy in (-1.3, 1.3):
                tube(bm, (xc + dx, dy, 0.45), (xc + dx, dy, 0.6), 0.17, 0.17, seg=8)
        # plaques d'angle boulonnées, devant et derrière
        for y0, y1 in ((0.7, 0.8), (-0.8, -0.7)):
            add_box(bm, xc - 0.95, y0, GATE_H - 0.3, xc + 0.95, y1, GATE_H + 1.6, bevel=0.03)
    for x in (-2.0, 2.0):
        tube(bm, (x, 0.0, GATE_H + 2.5), (x, 0.0, GATE_H + 3.3), 0.08, 0.05, seg=6)  # antennes
    finish("Gate_Chrome", bm, CHROME, budget=500)


# ------------------------------------------------------------------ anneau (scanner, ondes de choc) : rayon 1
def scan_ring():
    bm = new_bm()
    ring(bm, [(0.965, 0.0), (1.0, -0.03), (1.035, 0.0), (1.0, 0.03)], seg=48)
    finish("Scan_Ring", bm, GLOW, budget=500)


# ------------------------------------------------------------------ fond : panneau nervuré et tube de lumière
WALL_W, WALL_H = 6.5, 30.0


def wall_panel():
    bm = new_bm()
    h = WALL_W / 2
    add_box(bm, -h, -0.5, 0.0, h, -0.2, WALL_H)  # voile du fond
    for s in (-1, 1):
        x0, x1 = (2.15, h) if s > 0 else (-h, -2.15)
        add_box(bm, x0, -0.2, 1.2, x1, 0.38, WALL_H - 1.2, bevel=0.14)  # pilastre
        xa, xb = (0.55, 0.85) if s > 0 else (-0.85, -0.55)
        add_box(bm, xa, -0.2, 1.6, xb, 0.2, WALL_H - 1.6, bevel=0.05)  # rail du tube
    add_box(bm, -h, -0.2, 0.0, h, 0.6, 1.2, bevel=0.12)  # plinthe
    add_box(bm, -h, -0.2, WALL_H - 1.2, h, 0.6, WALL_H, bevel=0.12)  # corniche
    for z in (9.6, 19.6):
        add_box(bm, -2.15, -0.2, z, -0.85, 0.16, z + 0.5, bevel=0.05)
        add_box(bm, 0.85, -0.2, z, 2.15, 0.16, z + 0.5, bevel=0.05)
    finish("Wall_Panel", bm, DARK, budget=600)


def wall_tube():
    bm = new_bm()
    lathe(bm, [(0.0, 1.9), (0.2, 2.0), (0.27, 2.3), (0.27, WALL_H - 2.3), (0.2, WALL_H - 2.0), (0.0, WALL_H - 1.9)], seg=8, cy=-0.02)
    finish("Wall_Tube", bm, GLOW, budget=200)


# ------------------------------------------------------------------ pont de projecteurs
TRUSS_L = 48.0


def truss():
    bm = new_bm()
    L, s, c = TRUSS_L / 2, 1.0, 0.16
    for y in (-s, s):
        for z in (-s, s):
            add_box(bm, -L, y - c, z - c, L, y + c, z + c)
    n = 20
    step = TRUSS_L / n
    for k in range(n + 1):
        x = -L + k * step
        for y in (-s, s):
            add_box(bm, x - 0.09, y - 0.09, -s, x + 0.09, y + 0.09, s)
        for z in (-s, s):
            add_box(bm, x - 0.09, -s, z - 0.09, x + 0.09, s, z + 0.09)
    for k in range(n):
        x0, x1 = -L + k * step, -L + (k + 1) * step
        za, zb = (-s, s) if k % 2 == 0 else (s, -s)
        for y in (-s, s):
            tube(bm, (x0, y, za), (x1, y, zb), 0.08, 0.08, seg=4)
    finish("Truss", bm, STEEL, budget=2600)


def lamp_body():
    bm = new_bm()
    tube(bm, (0, 0, 0.8), (0, 0, 1.25), 0.22, 0.22, seg=8)  # pince sur le pont
    add_box(bm, -1.08, -0.16, 0.62, 1.08, 0.16, 0.82, bevel=0.05)  # étrier
    for s in (-1, 1):
        x0, x1 = (0.93, 1.08) if s > 0 else (-1.08, -0.93)
        add_box(bm, x0, -0.16, -0.5, x1, 0.16, 0.7, bevel=0.04)
        tube(bm, (s * 0.8, 0, -0.25), (s * 1.16, 0, -0.25), 0.2, 0.2, seg=8)
    lathe(bm, [(0.0, 0.45), (0.5, 0.45), (0.68, 0.3), (0.8, 0.1), (0.8, -0.15), (0.87, -0.2), (0.87, -0.34), (0.8, -0.39),
               (0.8, -0.62), (0.87, -0.67), (0.87, -0.81), (0.8, -0.86), (0.8, -1.5), (0.95, -1.62), (0.95, -1.9),
               (0.82, -1.9), (0.82, -1.74)], seg=16)
    # volets
    for k in range(4):
        v = box_verts(bm, -0.7, 0.93, -2.45, 0.7, 0.99, -1.86)
        xform(v, Matrix.Translation((0, 0.96, -1.88)) @ Matrix.Rotation(math.radians(-24), 4, "X") @ Matrix.Translation((0, -0.96, 1.88)))
        xform(v, rot_z(k * math.pi / 2))
    finish("Lamp_Body", bm, DARK, budget=900)


def lamp_lens():
    bm = new_bm()
    lathe(bm, [(0.0, -1.7), (0.6, -1.72), (0.8, -1.76), (0.8, -1.8)], seg=16)
    finish("Lamp_Lens", bm, GLOW, budget=200)


# ------------------------------------------------------------------ griffes (cage de la voiture mystère)
CLAW = [(0.5, 0.0), (0.62, 2.3), (0.2, 4.7), (-1.25, 6.45), (-3.0, 7.05), (-2.82, 6.62), (-1.45, 5.85), (-0.42, 4.4), (-0.12, 2.3), (-0.3, 0.0)]
SPINE = [(0.16, 0.5), (0.24, 2.3), (-0.12, 4.5), (-1.35, 6.1), (-2.7, 6.75)]


def claw_arm():
    bm = new_bm()
    extrude_profile(bm, CLAW, -0.36, 0.36)
    tube(bm, (-0.62, 0.1, 0.0), (0.62, 0.1, 0.0), 0.5, 0.5, seg=10)  # charnière
    tube(bm, (0.0, 1.5, 0.05), (0.0, 0.5, 2.6), 0.2, 0.13, seg=8)  # vérin
    add_box(bm, -0.5, 1.15, -0.1, 0.5, 1.85, 0.3, bevel=0.08)  # embase du vérin
    finish("Claw_Arm", bm, STEEL, budget=500)


def claw_glow():
    bm = new_bm()
    for x in (-0.37, 0.37):
        for a, b in zip(SPINE, SPINE[1:]):
            tube(bm, (x, a[0], a[1]), (x, b[0], b[1]), 0.07, 0.07, seg=4)
    add_box(bm, -0.2, -3.02, 6.86, 0.2, -2.86, 7.0)  # bout de la griffe
    finish("Claw_Glow", bm, GLOW, budget=300)


# ------------------------------------------------------------------ lame de lumière (couronne de l'apparition)
def blade():
    bm = new_bm()
    secs = [(0.0, 0.34, 0.1), (1.6, 0.62, 0.13), (3.2, 0.5, 0.11), (10.0, 0.03, 0.02)]
    rings = []
    for z, w, d in secs:
        rings.append([bm.verts.new(p) for p in ((-w, 0, z), (0, -d, z), (w, 0, z), (0, d, z))])
    for a, b in zip(rings, rings[1:]):
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    finish("Blade", bm, GLOW, budget=100)


# ------------------------------------------------------------------ impact du crochet : fissure (rayon 1) et gravats
def crack():
    rnd = random.Random(7)
    bm = new_bm()
    for k in range(9):
        a = 2 * math.pi * k / 9 + rnd.uniform(-0.18, 0.18)
        length = rnd.uniform(0.6, 1.0)
        n = 5
        left, right = [], []
        ang = a
        p = Vector((0, 0))
        for i in range(n + 1):
            t = i / n
            w = 0.07 * (1 - t) + 0.004
            d = Vector((math.cos(ang), math.sin(ang)))
            nrm = Vector((-d.y, d.x))
            left.append(p + nrm * w)
            right.append(p - nrm * w)
            p = p + d * (length / n)
            ang = a + rnd.uniform(-0.55, 0.55)
        pts = left + list(reversed(right))
        lo = [bm.verts.new((q.x, q.y, 0.0)) for q in pts]
        hi = [bm.verts.new((q.x, q.y, 0.02)) for q in pts]
        m = len(pts)
        for i in range(m):
            j = (i + 1) % m
            bm.faces.new((lo[i], lo[j], hi[j], hi[i]))
        # dessus en bandes (polygone non convexe : on le découpe en quadrilatères)
        for i in range(n):
            bm.faces.new((hi[i], hi[i + 1], hi[m - 2 - i], hi[m - 1 - i]))
    finish("Crack", bm, (0.03, 0.03, 0.04), budget=700)


def debris(name, seed, squash):
    bm = new_bm()
    T.blob(bm, (0, 0, 0), 1.0, subdiv=1, squash=squash, wobble=0.45, seed=seed)
    finish(name, bm, ROCK, budget=100)


def build():
    pod_base(), pod_glow(), pod_top(), pod_mark()
    lift_col(), lift_glow()
    gate_frame(), gate_glow(), gate_chrome()
    scan_ring()
    wall_panel(), wall_tube()
    truss(), lamp_body(), lamp_lens()
    claw_arm(), claw_glow()
    blade()
    crack()
    debris("Debris_1", 1.0, 0.75), debris("Debris_2", 2.3, 1.0), debris("Debris_3", 4.1, 0.6)


# ------------------------------------------------------------------ scène modèle (dans le .blend et pour les rendus)
def material(name, rgb, emit=0.0, metal=0.0, rough=0.45):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*rgb, 1)
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rough
    if emit > 0:
        b.inputs["Emission Color"].default_value = (*rgb, 1)
        b.inputs["Emission Strength"].default_value = emit
    return m


def assemble():
    sc = bpy.context.scene
    kit = bpy.data.collections.new("Kit")
    sc.collection.children.link(kit)
    stage = bpy.data.collections.new("Scene_Plateau")
    sc.collection.children.link(stage)
    mats = {DARK: material("Sombre", DARK, metal=0.6, rough=0.45), STEEL: material("Acier", STEEL, metal=0.9, rough=0.3),
            CHROME: material("Chrome", CHROME, metal=1.0, rough=0.12), GLOW: material("Lumiere", GLOW, emit=5.0),
            ROCK: material("Roche", ROCK, rough=0.9), (0.03, 0.03, 0.04): material("Fissure", (0.03, 0.03, 0.04), rough=1.0)}
    by = {}
    for name, ob, preview, _, _ in T.PIECES:
        ob.data.materials.clear()
        ob.data.materials.append(mats[preview])
        for c in list(ob.users_collection):
            c.objects.unlink(ob)
        kit.objects.link(ob)
        by[name] = ob
    kit.hide_render = True
    kit.hide_viewport = True

    def put(name, loc=(0, 0, 0), rz=0.0, rx=0.0, scale=1.0, extra=None):
        o = bpy.data.objects.new(name + "_i", by[name].data)
        o.matrix_world = Matrix.Translation(loc) @ rot_z(rz) @ Matrix.Rotation(rx, 4, "X") @ Matrix.Scale(scale, 4)
        if extra is not None:
            o.matrix_world = extra
        stage.objects.link(o)
        return o

    # sol brillant
    fl = bpy.data.meshes.new("Sol")
    fb = bmesh.new()
    add_box(fb, -95, -40, -1, 95, 50, 0)
    fb.to_mesh(fl)
    fb.free()
    fo = bpy.data.objects.new("Sol", fl)
    fl.materials.append(material("SolBrillant", (0.035, 0.04, 0.055), metal=0.4, rough=0.18))
    stage.objects.link(fo)
    for i in range(-12, 13):
        put("Wall_Panel", (i * WALL_W, -32, 0))
        put("Wall_Tube", (i * WALL_W, -32, 0))
    for y in (2, -14):
        put("Truss", (0, y, 31))
        for x in (-20, -10, 0, 10, 20):
            put("Lamp_Body", (x, y, 29.2), rx=math.radians(-14 if y > 0 else 10))
            put("Lamp_Lens", (x, y, 29.2), rx=math.radians(-14 if y > 0 else 10))
    for k in (-2, -1, 0, 1, 2):
        x = k * 17
        lift = 3.0 if k == 0 else 0.0
        put("Pod_Base", (x, 0, 0)), put("Pod_Glow", (x, 0, 0))
        put("Pod_Top", (x, 0, lift)), put("Pod_Mark", (x, 0, lift))
        if k == 0:
            put("Lift_Col", (x, 0, lift + 0.34)), put("Lift_Glow", (x, 0, lift + 0.34))
    put("Gate_Frame", (0, -8.6, 0)), put("Gate_Glow", (0, -8.6, 0)), put("Gate_Chrome", (0, -8.6, 0))
    for k in range(6):
        a = 2 * math.pi * k / 6 + math.pi / 6
        m = rot_z(a) @ Matrix.Translation((0, 7.45, 0.55)) @ Matrix.Rotation(math.radians(38), 4, "X")
        put("Claw_Arm", extra=m), put("Claw_Glow", extra=m)
    for k in range(10):
        a = 2 * math.pi * k / 10
        m = rot_z(a) @ Matrix.Translation((0, 9.4, 0.0)) @ Matrix.Rotation(math.radians(16), 4, "X")
        put("Blade", extra=m)
    put("Scan_Ring", (0, 0, 5.2), scale=7.6)
    put("Scan_Ring", (0, 0, 0.1), scale=12.0)
    return stage


def render():
    os.makedirs(RENDER_DIR, exist_ok=True)
    sc = bpy.context.scene
    for name, pos, energy, col in (("Cle", (6, 16, 28), 9000, (1, 1, 1)), ("Bleu", (-22, -6, 9), 2500, (0.4, 0.55, 1)),
                                   ("Rose", (22, -6, 9), 2500, (1, 0.4, 0.8)), ("Face", (0, 30, 8), 1500, (1, 1, 1))):
        ld = bpy.data.lights.new(name, "AREA")
        ld.energy, ld.color, ld.size = energy, col, 10
        lo = bpy.data.objects.new(name, ld)
        lo.location = pos
        lo.rotation_euler = (Vector((0, 0, 2)) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
        sc.collection.objects.link(lo)
    w = bpy.data.worlds.new("W")
    w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (0.01, 0.012, 0.02, 1)
    bg.inputs[1].default_value = 1.0
    sc.world = w
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x, sc.render.resolution_y = 1600, 900
    sc.view_settings.view_transform = "Standard"
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.lens = 32
    for tag, pos, target in (("plateau", (-10, 40, 9), (0, -4, 6)), ("apparition", (13, 19, 4.5), (0, 0, 5)),
                             ("portique", (-20, 14, 16), (0, -8, 8))):
        cam.location = pos
        cam.rotation_euler = (Vector(target) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = os.path.join(RENDER_DIR, "showkit_%s.png" % tag)
        bpy.ops.render.render(write_still=True)


build()
T.meta_and_export()
assemble()
bpy.ops.wm.save_as_mainfile(filepath=T.BLEND)
if "--render" in T.ARGS:
    render()
