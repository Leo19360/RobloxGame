# Throw the Car - les lieux où l'on parle à un personnage, modélisés dans Blender :
#   HG_*  petit garage à crochets devant chaque base (le mécano)
#   CH_*  coin du chef de chantier (table à plans, cônes, barrière)
#   AT_*  l'atelier de la colline : on y personnalise les voitures (peinture, moteur, ailerons, roues)
#
#   "C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" -b --python blender/shopkit.py -- [--render]
#
# Sorties : assets/kits/shopkit.fbx / .blend / _meta.json, src/shared/Config/ShopKitMeta.luau,
# assets/renders/shopkit_*.png (avec --render). Le jeu les pose dans src/server/Services/ShopStation.luau.
#
# Repère : Blender (x, y, z) -> Roblox (-x, z, y) ; la façade regarde -Y ici, donc -Z dans Roblox.
# Une pièce = une couleur (donnée par Roblox) ; origine au sol, au centre de la façade ou du lieu.
import os, sys, math
import bpy, bmesh
from mathutils import Vector, Matrix

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tugkit  # outils (xform, made, around, loft, ring) ; règle aussi le kit : on le remplace juste après
from tugkit import xform, made, rz, around, loft, ring
import townkit as T
from townkit import new_bm, finish, add_box, lathe, tube, extrude_profile

T.PIECES.clear()
T.KIT_NAME, T.SOURCE = "ShopKit", "shopkit"
T.FBX = os.path.join(T.OUT_DIR, "shopkit.fbx")
T.BLEND = os.path.join(T.OUT_DIR, "shopkit.blend")
T.META = os.path.join(T.OUT_DIR, "shopkit_meta.json")
T.LUAU = os.path.join(T.ROOT, "src", "shared", "Config", "ShopKitMeta.luau")
T.write_preview = lambda: None

PI = math.pi
CONC, STEEL, DARK, CHROME = (0.62, 0.63, 0.68), (0.42, 0.45, 0.54), (0.13, 0.14, 0.19), (0.75, 0.78, 0.85)
CREAM, BASE, RED, YELLOW = (0.93, 0.90, 0.84), (0.90, 0.22, 0.30), (0.85, 0.16, 0.14), (1.0, 0.72, 0.10)
WOOD, RUBBER, GOLD, ICE = (0.62, 0.42, 0.25), (0.05, 0.05, 0.06), (1.0, 0.70, 0.18), (0.45, 0.82, 1.0)
WARM, WHITE, BLUE, ORANGE = (1.0, 0.85, 0.5), (0.95, 0.95, 0.97), (0.16, 0.42, 0.90), (1.0, 0.45, 0.08)
TEAL, PINK, PURPLE, GLASS = (0.10, 0.62, 0.70), (1.0, 0.25, 0.6), (0.5, 0.3, 1.0), (0.6, 0.85, 1.0)


# ------------------------------------------------------------------ outils
def T_(x=0, y=0, z=0):
    return Matrix.Translation((x, y, z))


def R(a, axis):
    return Matrix.Rotation(a, 4, axis)


def put(bm, m, fn, *a, **kw):
    """fn(bm, ...) déplacé par la matrice m."""
    xform(made(bm, fn, *a, **kw), m)


def sweep(bm, pts, radii, seg=8, close=False):
    """Tube le long d'une ligne de points (rayon par point)."""
    P = [Vector(p) for p in pts]
    n = len(P)
    if not isinstance(radii, (list, tuple)):
        radii = [radii] * n
    rings, up = [], None
    for i in range(n):
        t = (P[(i + 1) % n] - P[i - 1]) if close else (P[min(i + 1, n - 1)] - P[max(i - 1, 0)])
        t.normalize()
        if up is None:
            up = Vector((0, 0, 1)) if abs(t.z) < .9 else Vector((1, 0, 0))
        a = t.cross(up).normalized()
        b = a.cross(t).normalized()
        up = b
        rings.append([bm.verts.new(P[i] + (a * math.cos(2 * PI * k / seg) + b * math.sin(2 * PI * k / seg)) * radii[i]) for k in range(seg)])
    for i in range(n if close else n - 1):
        r0, r1 = rings[i], rings[(i + 1) % n]
        for k in range(seg):
            j = (k + 1) % seg
            bm.faces.new((r0[k], r0[j], r1[j], r1[k]))
    if not close:
        bm.faces.new(list(reversed(rings[0])))
        bm.faces.new(rings[-1])


def sheet(bm, p0, p1, z0, top, depth=.16, pitch=.8, t=.22):
    """Tôle ondulée verticale de p0 à p1 (x, y) ; ondes à gauche du sens de marche ; top : hauteur ou f(x, y)."""
    a, b = Vector(p0), Vector(p1)
    d = b - a
    L_ = d.length
    d.normalize()
    out = Vector((-d.y, d.x))
    n = max(2, int(round(L_ / pitch)))
    line = [a - out * t, b - out * t]
    for i in range(n, 0, -1):
        s0, w = L_ * (i - 1) / n, L_ / n
        for u, o in ((1.0, 0), (.8, 1), (.4, 1), (.2, 0)):
            line.append(a + d * (s0 + w * u) + out * depth * o)
    line.append(a.copy())
    f = top if callable(top) else (lambda x, y: top)
    lo = [bm.verts.new((p.x, p.y, z0)) for p in line]
    hi = [bm.verts.new((p.x, p.y, f(p.x, p.y))) for p in line]
    m = len(line)
    for i in range(m):
        j = (i + 1) % m
        bm.faces.new((lo[i], lo[j], hi[j], hi[i]))
    bm.faces.new(list(reversed(lo)))
    bm.faces.new(hi)


def roof_sheet(bm, x0, x1, y0, z0, y1, z1, t=.18, pitch=1.1, h=.2):
    """Toit en bac acier : nervures dans le sens de la pente, de (y0, z0) à (y1, z1)."""
    n = max(2, int(round((x1 - x0) / pitch)))
    w = (x1 - x0) / n
    prof = [(x0, -t), (x1, -t), (x1, 0)]
    for i in range(n, 0, -1):
        s = x0 + (i - 1) * w
        prof += [(s + w * .78, 0), (s + w * .66, h), (s + w * .34, h), (s + w * .22, 0)]
    prof.append((x0, 0))
    loft(bm, [[(x, y0, z0 + z) for x, z in prof], [(x, y1, z1 + z) for x, z in prof]])


def grapple(bm, m, k=1.0, n=3, turn=.4, ring_=True):
    """Grappin à n crocs, tige vers le haut (z), pointe en haut ; m : place."""
    def g(b):
        tube(b, (0, 0, -.9 * k), (0, 0, 1.0 * k), .1 * k, .13 * k, 8)
        if ring_:
            v = made(b, ring, [(.2 * k, -.06 * k), (.32 * k, -.06 * k), (.32 * k, .06 * k), (.2 * k, .06 * k)], 12)
            xform(v, T_(0, 0, -1.12 * k) @ R(PI / 2, "X"))
        lathe(b, [(.13 * k, .72 * k), (.26 * k, .82 * k), (.26 * k, 1.08 * k), (.12 * k, 1.2 * k)], 10)
        for i in range(n):
            v = made(b, sweep, [(0, 0, .95 * k), (0, -.34 * k, 1.28 * k), (0, -.78 * k, 1.22 * k), (0, -1.02 * k, .84 * k), (0, -.98 * k, .46 * k), (0, -.8 * k, .16 * k)],
                     [.13 * k, .14 * k, .13 * k, .11 * k, .085 * k, .015 * k], 8)
            xform(v, rz(2 * PI * i / n + turn))
            v = made(b, sweep, [(0, -.98 * k, .5 * k), (0, -1.16 * k, .36 * k), (0, -1.2 * k, .2 * k)], [.07 * k, .06 * k, .01 * k], 6)
            xform(v, rz(2 * PI * i / n + turn))
    put(bm, m, g)


def wheel(bm, m, r=1.0, w=.7, seg=18):
    """Pneu couché sur Z (axe Z), puis placé par m."""
    put(bm, m, ring, [(r * .62, -w / 2), (r * .9, -w / 2), (r, -w * .32), (r, w * .32), (r * .9, w / 2), (r * .62, w / 2), (r * .56, 0)], seg)


def rim(bm, m, r=.62, w=.5, spokes=5):
    def g(b):
        ring(b, [(r * .86, -w / 2), (r * 1.02, -w / 2), (r * 1.02, w / 2), (r * .86, w / 2)], 18)
        lathe(b, [(.2 * r, -w * .3), (.28 * r, w * .2), (.2 * r, w * .42), (.05 * r, w * .46)], 8)
        around(b, spokes, lambda q: made(q, add_box, -.12 * r, .15 * r, -w * .05, .12 * r, .95 * r, w * .3, .03))
    put(bm, m, g)


# ====================================================================== GARAGE À CROCHETS (14,8 x 9,6 ; façade y = -4,6)
def hg_top(x, y):
    return 9.55 - (y + 4.4) * .16  # toit en pente vers l'arrière


def hook_garage():
    bm = new_bm()
    add_box(bm, -7.5, -5.2, 0, 7.5, 4.8, .3, .1)
    loft(bm, [[(-5.6, -6.6, 0), (5.6, -6.6, 0), (5.6, -5.1, 0), (-5.6, -5.1, 0)], [(-5.6, -6.6, .06), (5.6, -6.6, .06), (5.6, -5.1, .3), (-5.6, -5.1, .3)]])  # rampe
    finish("HG_Slab", bm, CONC)

    bm = new_bm()
    sheet(bm, (-6.9, 4.4), (-6.9, -4.4), .3, hg_top)
    sheet(bm, (6.9, -4.4), (6.9, 4.4), .3, hg_top)
    sheet(bm, (6.9, 4.4), (-6.9, 4.4), .3, hg_top)
    finish("HG_Walls", bm, CREAM, False, 3000)

    bm = new_bm()
    roof_sheet(bm, -7.7, 7.7, -5.5, 9.85, 5.0, 8.22)
    add_box(bm, -7.8, -5.72, 9.45, 7.8, -5.45, 10.22, .08)  # bandeau de rive
    finish("HG_Roof", bm, DARK, False, 2500)

    # Portique d'entrée : deux poteaux, linteau, équerres
    bm = new_bm()
    for s in (-1, 1):
        add_box(bm, s * 6.75 - .5, -4.95, .3, s * 6.75 + .5, -3.95, 8.1, .12)
        add_box(bm, s * 6.75 - .68, -5.1, .3, s * 6.75 + .68, -3.8, 1.1, .12)
        loft(bm, [[(s * 6.3, -4.85, 6.5), (s * 6.3, -4.1, 6.5), (s * 6.3, -4.1, 6.8), (s * 6.3, -4.85, 6.8)],
                  [(s * 5.0, -4.85, 7.95), (s * 5.0, -4.1, 7.95), (s * 5.0, -4.1, 8.12), (s * 5.0, -4.85, 8.12)]])
    add_box(bm, -7.25, -4.95, 8.05, 7.25, -3.95, 9.6, .14)
    finish("HG_Trim", bm, BASE)

    # Rideau roulant à moitié relevé
    bm = new_bm()
    put(bm, T_(0, -3.3, 8.5) @ R(PI / 2, "Y"), lathe, [(.72, -5.9), (.72, 5.9)], 14)
    pts = []
    for i in range(4):
        z = 8.3 - i * .26
        pts += [(-3.72, z), (-3.86, z - .06), (-3.86, z - .18)]
    pts += [(-3.72, 7.22), (-3.6, 7.22), (-3.6, 8.3)]
    extrude_profile(bm, list(reversed(pts)), -5.85, 5.85)
    add_box(bm, -5.9, -3.95, 7.0, 5.9, -3.5, 7.26, .06)
    finish("HG_Shutter", bm, STEEL, False, 1500)

    # Enseigne : cadre et plaque
    bm = new_bm()
    add_box(bm, -5.6, -5.95, 9.0, 5.6, -5.55, 11.5, .3)
    finish("HG_Sign", bm, DARK)
    bm = new_bm()
    for (x0, z0, x1, z1) in ((-5.85, 8.75, 5.85, 9.05), (-5.85, 11.45, 5.85, 11.75), (-5.85, 8.75, -5.55, 11.75), (5.55, 8.75, 5.85, 11.75)):
        add_box(bm, x0, -6.1, z0, x1, -5.5, z1, .08)
    finish("HG_SignFrame", bm, YELLOW)

    # Fond : panneau perforé et établi
    bm = new_bm()
    add_box(bm, -5.8, 3.75, 4.2, 5.8, 4.05, 7.75, .05)
    add_box(bm, -5.6, 2.0, 2.75, 5.6, 4.1, 3.1, .06)
    add_box(bm, -2.3, 2.3, .95, 5.4, 4.0, 1.12, .03)
    finish("HG_Wood", bm, WOOD)

    bm = new_bm()
    for x in (-5.3, 5.3):
        for y in (2.25, 3.85):
            add_box(bm, x - .14, y - .14, .3, x + .14, y + .14, 2.78, .03)
    add_box(bm, -5.3, 2.2, 2.5, 5.3, 2.34, 2.78, .02)
    # étau
    add_box(bm, 3.5, 1.9, 3.1, 4.5, 2.7, 3.35, .05)
    add_box(bm, 3.7, 2.1, 3.35, 4.3, 2.5, 3.95, .06)
    add_box(bm, 3.7, 1.5, 3.55, 4.3, 1.9, 3.95, .06)
    tube(bm, (4.0, 2.2, 3.62), (4.0, 1.1, 3.62), .08, .08, 8)
    tube(bm, (3.7, 1.15, 3.62), (4.3, 1.15, 3.62), .045, .045, 6)
    # cols de cygne des deux lampes de l'enseigne
    for x in (-3.6, 3.6):
        sweep(bm, [(x, -5.7, 11.6), (x, -5.9, 12.3), (x, -6.6, 12.65), (x, -7.2, 12.35)], .07, 6)
        put(bm, T_(x, -7.2, 12.1) @ R(.35, "X"), lathe, [(.12, .32), (.2, .24), (.5, -.1), (.46, -.1), (.1, .1)], 10)
    # potence et mât du grand crochet
    tube(bm, (0, .4, 8.5), (0, .4, 12.6), .4, .3, 10)
    lathe(bm, [(1.0, 8.8), (1.0, 9.3), (.45, 9.6)], 10, 0, .4)
    # crochets de suspension du panneau
    for x in (-4.4, -1.5, 1.5, 4.4):
        tube(bm, (x, 3.76, 7.25), (x, 3.25, 7.35), .05, .05, 6)
    finish("HG_Metal", bm, STEEL, False, 2500)

    # Crochets accrochés au panneau, trois couleurs
    for name, xs, c in (("HG_HookSteel", (-4.4, 4.4), CHROME), ("HG_HookGold", (-1.5,), GOLD), ("HG_HookIce", (1.5,), ICE)):
        bm = new_bm()
        for x in xs:
            grapple(bm, T_(x, 3.1, 6.0) @ R(PI, "X") @ rz(.3), 1.0, 3, .52)
        finish(name, bm, c, False, 2600)

    # Rouge : servante à tiroirs, caisse à outils, bidon
    bm = new_bm()
    add_box(bm, -5.0, 2.35, .5, -2.4, 3.95, 2.5, .08)
    add_box(bm, -.9, 2.5, 3.1, .9, 3.4, 3.85, .1)
    put(bm, T_(0, 2.95, 0), sweep, [(-.5, 0, 3.85), (-.45, 0, 4.15), (.45, 0, 4.15), (.5, 0, 3.85)], .06, 6)
    lathe(bm, [(.92, 0), (.96, .1), (.92, .2), (.92, 1.0), (.98, 1.06), (.92, 1.14), (.92, 1.95), (.98, 2.02), (.92, 2.1), (.92, 2.75), (.96, 2.85), (.88, 2.9), (.86, 2.8), (.02, 2.8)], 14, 8.6, -3.2)
    finish("HG_Red", bm, RED, False, 1500)

    bm = new_bm()  # façades de tiroirs et filets clairs
    for i in range(3):
        add_box(bm, -4.85, 2.28, .66 + i * .6, -2.55, 2.36, 1.14 + i * .6, .02)
        add_box(bm, -4.2, 2.18, .92 + i * .6, -3.2, 2.3, 1.02 + i * .6, .02)
    finish("HG_Chrome", bm, CHROME)

    # Caoutchouc : pile de pneus dehors, tapis devant l'établi, chaîne du crochet
    bm = new_bm()
    for i, (dx, dy) in enumerate(((0, 0), (.14, -.1), (-.08, .08))):
        wheel(bm, T_(-8.75 + dx, -3.1 + dy, .42 + i * .82), 1.35, .8, 16)
    wheel(bm, T_(-8.6, -5.0, 1.28) @ rz(.35) @ R(PI / 2 - .2, "X"), 1.3, .78, 16)
    add_box(bm, -3.2, -1.2, .3, 3.2, 1.6, .37, .03)
    finish("HG_Rubber", bm, RUBBER, False, 1500)

    # Bandes jaunes : seuil hachuré, cerclages du bidon
    bm = new_bm()
    for i in range(10):
        x = -5.5 + i * 1.1
        loft(bm, [[(x, -5.0, .3), (x + .55, -5.0, .3), (x + .95, -4.3, .3), (x + .4, -4.3, .3)], [(x, -5.0, .335), (x + .55, -5.0, .335), (x + .95, -4.3, .335), (x + .4, -4.3, .335)]])
    for s in (-1, 1):
        for z in (1.6, 2.6, 3.6):
            add_box(bm, s * 6.75 - .54, -4.99, z, s * 6.75 + .54, -3.91, z + .42, .02)
    finish("HG_Hazard", bm, YELLOW, False, 900)

    # Le grand crochet sur le toit
    bm = new_bm()
    grapple(bm, T_(0, .4, 14.2), 3.0, 4, PI / 4, False)
    finish("HG_BigHook", bm, CHROME, False, 1500)
    bm = new_bm()
    for z in (12.4, 14.4):
        put(bm, T_(0, .4, z), ring, [(.3, -.35), (.62, -.35), (.62, .35), (.3, .35)], 14)
    finish("HG_BigBand", bm, ORANGE)

    # Lumière : tube au plafond, lampes, liseré d'enseigne
    bm = new_bm()
    add_box(bm, -4.2, -.3, 8.3, 4.2, .1, 8.5, .06)
    for x in (-3.6, 3.6):
        put(bm, T_(x, -7.2, 12.1) @ R(.35, "X"), lathe, [(.02, -.12), (.4, -.1), (.02, -.02)], 10)
    finish("HG_Glow", bm, WARM)


# ====================================================================== COIN DU CHEF DE CHANTIER
def chief_corner():
    # table à tréteaux, plan de circuit déroulé
    bm = new_bm()
    for i in range(4):
        add_box(bm, -2.4, -1.2 + i * .62, 2.6, 2.4, -.62 + i * .62, 2.8, .04)
    for i, (dx, r_) in enumerate(((0, 0), (.15, .05), (-.1, -.04))):
        put(bm, T_(-4.9 + dx, .3, .12 + i * .3) @ rz(PI / 2 + .1 + r_), add_box, -2.0, -.7, -.12, 2.0, .7, .13, .03)
    finish("CH_Wood", bm, WOOD)
    bm = new_bm()
    for x in (-1.7, 1.7):
        for s in (-1, 1):
            tube(bm, (x, s * .95, 0), (x, s * .25, 2.6), .09, .09, 6)
        tube(bm, (x, -.72, .8), (x, .72, .8), .06, .06, 6)
    # barrière : pieds et montants
    for x in (3.9, 7.1):
        tube(bm, (x, .6, .1), (x, .6, 3.0), .1, .1, 8)
        add_box(bm, x - .14, -.35, 0, x + .14, 1.55, .16, .04)
    finish("CH_Metal", bm, STEEL)
    bm = new_bm()
    loft(bm, [[(-1.75, -.95, 2.8), (1.5, -.95, 2.8), (1.5, .95, 2.8), (-1.75, .95, 2.8)], [(-1.75, -.95, 2.84), (1.5, -.95, 2.84), (1.5, .95, 2.84), (-1.75, .95, 2.84)]])
    put(bm, T_(-1.8, 0, 2.95) @ R(PI / 2, "X"), lathe, [(.16, -.98), (.16, .98)], 10)
    put(bm, T_(1.55, 0, 2.95) @ R(PI / 2, "X"), lathe, [(.12, -.98), (.12, .98)], 10)
    finish("CH_Blue", bm, BLUE)
    bm = new_bm()  # tracé du circuit sur le plan, bandes des cônes, planches de la barrière
    track = [(1.0 * math.cos(a) * (1 + .22 * math.cos(3 * a)), .62 * math.sin(a) * (1 + .12 * math.sin(2 * a)), 2.86) for a in [2 * PI * k / 28 for k in range(28)]]
    sweep(bm, track, .045, 4, True)
    for x, y in ((-3.0, -1.5), (3.0, -1.35)):
        lathe(bm, [(.46, .78), (.335, 1.2)], 12, x, y)
        lathe(bm, [(.27, 1.42), (.2, 1.66)], 12, x, y)
    for z in (1.45, 2.35):
        add_box(bm, 3.5, .4, z, 7.5, .58, z + .55, .03)
    finish("CH_White", bm, WHITE, False, 900)
    bm = new_bm()
    for x, y in ((-3.0, -1.5), (3.0, -1.35)):
        add_box(bm, x - .72, y - .72, 0, x + .72, y + .72, .16, .05)
        lathe(bm, [(.55, .14), (.1, 1.95), (.02, 2.0)], 12, x, y)
    finish("CH_Cone", bm, ORANGE)
    bm = new_bm()
    for z in (1.45, 2.35):
        for i in range(4):
            x = 3.62 + i * 1.0
            loft(bm, [[(x, .37, z), (x + .42, .37, z), (x + .72, .37, z + .55), (x + .3, .37, z + .55)], [(x, .42, z), (x + .42, .42, z), (x + .72, .42, z + .55), (x + .3, .42, z + .55)]])
    finish("CH_Red", bm, RED)
    bm = new_bm()  # briques empilées
    for j in range(3):
        for i in range(3 - (j == 2)):
            put(bm, T_(-6.9 + i * .92 + (j % 2) * .3, -.5 + (i % 2) * .05, .2 + j * .42) @ rz(.03 * i), add_box, -.42, -.5, -.2, .42, .5, .2, .05)
    finish("CH_Brick", bm, (0.72, 0.30, 0.2))


# ====================================================================== ATELIER DE LA COLLINE (40 x 27 ; façade y = -13,5)
AW, AF, AB, AH = 20.0, -13.5, 13.5, 12.5  # demi-largeur, avant, arrière, hauteur des murs
TOOTH = [(-20.0, 12.5, 18.6), (-6.667, 12.5, 18.6), (6.667, 12.5, 18.6)]  # sheds : x de départ, bas, haut (largeur 13,33)
TW = 40.0 / 3


def can(b, h=1.0, r=.42):
    lathe(b, [(r, 0), (r, h), (r * .8, h + .16), (.12, h + .2), (.12, h + .42), (.02, h + .44)], 12)


def atelier():
    bm = new_bm()  # dalle et rampe
    add_box(bm, -AW - .6, AF - 1.2, 0, AW + .6, AB + .6, .5, .15)
    loft(bm, [[(-13, AF - 4.4, 0), (13, AF - 4.4, 0), (13, AF - 1.1, 0), (-13, AF - 1.1, 0)], [(-13, AF - 4.4, .05), (13, AF - 4.4, .05), (13, AF - 1.1, .5), (-13, AF - 1.1, .5)]])
    finish("AT_Slab", bm, CONC)

    bm = new_bm()  # damier de l'atelier
    s = 2.5
    for i in range(14):
        for j in range(9):
            if (i + j) % 2 == 0:
                x, y = -17.5 + i * s, -11.2 + j * s
                add_box(bm, x + .04, y + .04, .48, x + s - .04, y + s - .04, .53)
    finish("AT_Tiles", bm, DARK, False, 1600)

    # Murs de tôle ondulée : fond et côtés (les côtés suivent les sheds seulement à l'arrière-plan)
    bm = new_bm()
    sheet(bm, (-AW, AB), (-AW, AF + 1), .5, AH, .22, 1.2, .35)
    sheet(bm, (AW, AF + 1), (AW, AB), .5, AH, .22, 1.2, .35)
    sheet(bm, (AW, AB), (-AW, AB), .5, AH, .22, 1.2, .35)
    finish("AT_Walls", bm, CREAM, False, 3000)

    # Façade : quatre piliers de brique, linteau
    bm = new_bm()
    for x in (-AW + .4, AW - .4):
        add_box(bm, x - 1.3, AF - .5, .5, x + 1.3, AF + 1.6, AH - .4, .16)
        for k in range(7):  # rangs de briques en relief
            for q in range(2):
                off = .55 if (k + q) % 2 else -.55
                add_box(bm, x + off - .5, AF - .62, 1.1 + k * 1.55 + q * .75, x + off + .5, AF - .45, 1.7 + k * 1.55 + q * .75, .04)
    finish("AT_Brick", bm, (0.75, 0.32, 0.22), False, 2200)

    bm = new_bm()  # poutre métallique de façade et poteaux
    add_box(bm, -AW - .7, AF - .8, AH - .7, AW + .7, AF + 1.2, AH + .5, .15)
    for i in range(21):
        x = -AW + i * 2.0
        put(bm, T_(x, AF - .82, AH - .1) @ R(PI / 2, "X"), lathe, [(.17, -.02), (.17, .06), (.09, .12)], 6)
    finish("AT_Beam", bm, TEAL, False, 1500)

    # Toit en sheds : pans pleins, verrières, pignons
    bm = new_bm()
    for (x0, zl, zh) in TOOTH:
        x1 = x0 + TW
        # pan incliné : nervures dans la pente
        n = 9
        y0, y1 = AF - 1.0, AB + .5
        w = (y1 - y0) / n
        prof = [(y0, -.3), (y1, -.3), (y1, 0)]
        for i in range(n, 0, -1):
            a = y0 + (i - 1) * w
            prof += [(a + w * .74, 0), (a + w * .64, .28), (a + w * .36, .28), (a + w * .26, 0)]
        prof.append((y0, 0))
        loft(bm, [[(x0 - .1, y, zl + .45 + z) for y, z in prof], [(x1 + .35, y, zh + .35 + z) for y, z in prof]])
    finish("AT_Roof", bm, DARK, False, 2500)
    bm = new_bm()  # pignons avant et arrière (triangles)
    for (x0, zl, zh) in TOOTH:
        x1 = x0 + TW
        for y0, y1 in ((AF - .2, AF + .2), (AB - .2, AB + .2)):
            loft(bm, [[(x0, y0, zl), (x1, y0, zl), (x1, y0, zh + .1), (x0, y0, zl + .25)], [(x0, y1, zl), (x1, y1, zl), (x1, y1, zh + .1), (x0, y1, zl + .25)]])
    finish("AT_Gable", bm, CREAM)
    bm = new_bm()  # cadres des verrières (face verticale, côté +x de chaque dent)
    for (x0, zl, zh) in TOOTH:
        x = x0 + TW
        for z in (zl + .5, zh - .35):
            add_box(bm, x - .05, AF - .6, z, x + .3, AB + .2, z + .4, .05)
        for i in range(7):
            y = AF - .4 + i * (AB - AF + .4) / 6
            add_box(bm, x - .02, y - .18, zl + .5, x + .32, y + .18, zh, .04)
    finish("AT_SkyFrame", bm, STEEL, False, 1500)
    bm = new_bm()
    for (x0, zl, zh) in TOOTH:
        add_box(bm, x0 + TW + .04, AF - .3, zl + .8, x0 + TW + .16, AB, zh - .3)
    finish("AT_SkyGlass", bm, WARM)

    # Enseigne : plaque, cadre lumineux
    bm = new_bm()
    add_box(bm, -11.5, AF - 1.7, AH + .9, 11.5, AF - 1.0, AH + 5.3, .45)
    for x in (-8, 8):
        add_box(bm, x - .25, AF - 1.2, AH, x + .25, AF - .4, AH + 1.6, .05)
    finish("AT_Sign", bm, DARK)
    bm = new_bm()
    for (x0, z0, x1, z1) in ((-11.8, .6, 11.8, .95), (-11.8, 5.25, 11.8, 5.6), (-11.8, .6, -11.45, 5.6), (11.45, .6, 11.8, 5.6)):
        add_box(bm, x0, AF - 1.85, AH + z0, x1, AF - .95, AH + z1, .1)
    finish("AT_SignGlow", bm, TEAL)

    # Bombe de peinture géante sur le toit et son jet
    m = T_(-14.4, -6.5, 15.2) @ R(-.22, "Y") @ R(.1, "X")
    bm = new_bm()
    put(bm, m, lathe, [(2.25, 0), (2.4, .2), (2.4, .5), (2.25, .7), (2.25, 1.2)], 20)
    put(bm, m, lathe, [(2.25, 6.6), (2.4, 6.8), (2.4, 7.1), (1.9, 7.9), (1.0, 8.4), (1.0, 8.8), (.02, 8.8)], 20)
    finish("AT_CanMetal", bm, CHROME, True, 900)
    bm = new_bm()
    put(bm, m, lathe, [(2.24, 1.2), (2.24, 3.2)], 20)
    put(bm, m, lathe, [(.72, 8.8), (.72, 9.9), (.6, 10.1), (.02, 10.1)], 14)
    finish("AT_CanColor", bm, PINK, True, 500)
    bm = new_bm()
    put(bm, m, lathe, [(2.24, 3.2), (2.24, 6.6)], 20)
    finish("AT_CanWhite", bm, WHITE, True, 300)
    bm = new_bm()  # éclaboussures : goutte sur l'étiquette et coulures sur la façade
    put(bm, m @ T_(0, -2.2, 4.9), lambda b: bmesh.ops.create_icosphere(b, subdivisions=2, radius=1.0))
    v = [q for q in bm.verts]
    xform(v, m @ Matrix.Diagonal((1, 1, 1, 1)) @ m.inverted())
    finish("AT_Drop", bm, PINK, True, 400)

    # Plateau tournant : socle, anneau lumineux, arche de peinture
    bm = new_bm()
    lathe(bm, [(9.2, .5), (9.2, .85), (8.9, 1.05), (8.4, 1.05), (8.4, .95), (.02, .95)], 28, 0, -1.5)
    finish("AT_Turntable", bm, STEEL, False, 600)
    bm = new_bm()
    v = made(bm, ring, [(8.45, .98), (8.85, .98), (8.85, 1.12), (8.45, 1.12)], 28)
    xform(v, T_(0, -1.5, 0))
    finish("AT_TurnGlow", bm, TEAL)
    bm = new_bm()  # stries du plateau
    for k in range(6):
        v = made(bm, ring, [(1.4 + k * 1.15, .94), (1.75 + k * 1.15, .94), (1.75 + k * 1.15, 1.0), (1.4 + k * 1.15, 1.0)], 24)
        xform(v, T_(0, -1.5, 0))
    finish("AT_TurnGrip", bm, DARK, False, 1500)

    bm = new_bm()  # arche de peinture : tube cintré, pieds, buses
    arc = [(9.9 * math.cos(a), 5.5, .5 + 10.4 * math.sin(a) ** .8) for a in [PI * k / 18 for k in range(19)]]
    sweep(bm, arc, .42, 10)
    for sx in (-1, 1):
        add_box(bm, sx * 9.9 - .9, 4.5, .5, sx * 9.9 + .9, 6.5, 1.3, .12)
    for k in range(3, 16, 2):
        a = PI * k / 18
        p = Vector((9.9 * math.cos(a), 5.5, .5 + 10.4 * math.sin(a) ** .8))
        d = (Vector((0, -1.5, 3)) - p).normalized()
        tube(bm, p, p + d * 1.0, .2, .12, 8)
    finish("AT_Arch", bm, STEEL, True, 1200)
    for name, k0, c in (("AT_JetCyan", 0, TEAL), ("AT_JetPink", 1, PINK), ("AT_JetYellow", 2, YELLOW)):
        bm = new_bm()
        for i, k in enumerate(range(3, 16, 2)):
            if i % 3 == k0:
                a = PI * k / 18
                p = Vector((9.9 * math.cos(a), 5.5, .5 + 10.4 * math.sin(a) ** .8))
                d = (Vector((0, -1.5, 3)) - p).normalized()
                tube(bm, p + d * .95, p + d * 1.35, .26, .16, 8)
                v = made(bm, ring, [(.43, -.35), (.56, -.35), (.56, .35), (.43, .35)], 10)
                t = Vector((-math.sin(a), 0, math.cos(a)))
                xform(v, Matrix.Translation(p) @ t.to_track_quat("Z", "Y").to_matrix().to_4x4())
        finish(name, bm, c, False, 900)

    # Mur de gauche (+x) : râtelier à roues ; mur de droite (-x) : ailerons
    bm = new_bm()
    for r_ in range(2):
        for k in range(4):
            wheel(bm, T_(18.5, -8.5 + k * 4.3, 4.0 + r_ * 4.4) @ R(PI / 2, "Y"), 1.65, 1.2, 18)
    for i in range(4):
        wheel(bm, T_(16.4, 10.6, 1.0 + i * 1.05), 1.6, 1.0, 16)
    finish("AT_Tyres", bm, RUBBER, False, 3000)
    bm = new_bm()
    for r_ in range(2):
        for k in range(4):
            rim(bm, T_(18.5, -8.5 + k * 4.3, 4.0 + r_ * 4.4) @ R(-PI / 2, "Y"), 1.02, 1.0, (5, 6, 8, 3)[k])
    finish("AT_Rims", bm, CHROME, False, 4000)
    bm = new_bm()  # rails du râtelier, chandelles des ailerons, étagère à peinture, cuve, échappement, pied du moteur
    for r_ in range(2):
        for x in (17.7, 19.2):
            tube(bm, (x, -10.8, 2.6 + r_ * 4.4), (x, 6.8, 2.6 + r_ * 4.4), .13, .13, 6)
        for y in (-10.6, -2.0, 6.6):
            add_box(bm, 17.5, y - .12, 2.35 + r_ * 4.4, 19.7, y + .12, 2.55 + r_ * 4.4, .03)
    for z in (3.0, 5.4, 7.8):
        add_box(bm, -19.5, 4.6, z, -17.4, 11.8, z + .2, .04)
    for y in (4.7, 11.7):
        for x in (-19.4, -17.5):
            add_box(bm, x - .12, y - .12, .5, x + .12, y + .12, 9.6, .02)
    for z in (4.2, 7.0, 9.6):
        for y in (-8.6, -1.4):
            tube(bm, (-19.7, y, z), (-18.2, y, z), .12, .12, 6)
    for x in (9.4, 13.4):  # chevalet du moteur
        for y in (9.3, 11.7):
            tube(bm, (x, y, .5), (x, y, 3.0), .16, .16, 6)
        add_box(bm, x - .2, 9.1, 2.9, x + .2, 11.9, 3.2, .04)
    for y in (9.3, 11.7):
        tube(bm, (9.4, y, 1.2), (13.4, y, 1.2), .1, .1, 6)
    finish("AT_Metal", bm, STEEL, False, 2500)

    def wing(b, y, z, w, kind):
        pts = [(-1.0, 0), (-.7, .16), (.1, .2), (.95, .08), (1.0, 0), (.2, .02), (-.6, -.05)]
        m_ = T_(-18.3, y, z) @ rz(PI / 2) @ R(-.5, "X")
        put(b, m_, extrude_profile, pts, -w / 2, w / 2)
        for s_ in (-1, 1):
            put(b, m_, add_box, s_ * w / 2 - .09, -1.05, -.35, s_ * w / 2 + .09, 1.05, .5 + .25 * kind, .06)
        if kind == 1:
            put(b, m_ @ T_(0, .1, .62), extrude_profile, pts, -w / 2, w / 2)
        for s_ in (-1, 1):
            put(b, m_, add_box, s_ * w * .24 - .1, -.3, -.75, s_ * w * .24 + .1, .4, .05, .04)
    for name, y, z, w, kind, c in (("AT_WingA", -5.0, 4.6, 6.6, 0, RED), ("AT_WingB", -5.0, 7.3, 6.8, 1, YELLOW), ("AT_WingC", -5.0, 9.9, 6.2, 0, PURPLE)):
        bm = new_bm()
        wing(bm, y, z, w, kind)
        finish(name, bm, c, False, 700)

    # Peinture : pots et bombes sur l'étagère, par couleur
    for ci, (name, c) in enumerate((("AT_PaintCyan", TEAL), ("AT_PaintPink", PINK), ("AT_PaintYellow", YELLOW), ("AT_PaintPurple", PURPLE))):
        bm = new_bm()
        for r_, z in enumerate((3.2, 5.6, 8.0)):
            for k in range(8):
                if (k + r_) % 4 == ci:
                    x, y = -18.45, 5.2 + k * .86
                    if r_ == 1:
                        put(bm, T_(x, y, z), lathe, [(.4, 0), (.4, .82), (.43, .86), (.43, .96), (.36, .96), (.36, .9), (.02, .9)], 12)
                    else:
                        put(bm, T_(x, y, z), can, .95, .32)
        v = made(bm, lathe, [(.62, 0), (.62, 1.1), (.66, 1.15), (.66, 1.28), (.56, 1.28), (.56, 1.18), (.02, 1.18)], 14, (-15.6, -14.1, -15.2, -13.9)[ci], (11.6, 11.9, 10.1, 10.5)[ci], .5)
        finish(name, bm, c, False, 1500)

    # Fond : servantes rouges, moteur V8 sur chevalet, compresseur
    bm = new_bm()
    for i in range(3):
        add_box(bm, -9.6 + i * 4.3, 10.4, .8, -5.6 + i * 4.3, 13.0, 4.4, .12)
    add_box(bm, 10.0, 9.6, 3.2, 12.8, 11.4, 4.4, .15)  # bloc moteur
    for s_ in (-1, 1):  # caches-culbuteurs
        put(bm, T_(11.4, 10.5 + s_ * .75, 4.75) @ R(-s_ * .65, "X"), add_box, -1.45, -.42, -.35, 1.45, .42, .4, .14)
    finish("AT_Red", bm, RED, False, 900)
    bm = new_bm()
    for i in range(3):
        for k in range(4):
            add_box(bm, -9.35 + i * 4.3, 10.28, 1.05 + k * .8, -5.85 + i * 4.3, 10.42, 1.72 + k * .8, .03)
            add_box(bm, -8.6 + i * 4.3, 10.14, 1.36 + k * .8, -6.6 + i * 4.3, 10.3, 1.5 + k * .8, .03)
    for k in range(4):  # trompettes d'admission, collecteurs
        x = 10.3 + k * .74
        for s_ in (-1, 1):
            v = made(bm, lathe, [(.14, 0), (.16, .5), (.3, .8), (.24, .8), (.1, .4)], 8)
            xform(v, T_(x, 10.5 + s_ * .28, 5.0) @ R(-s_ * .2, "X"))
            sweep(bm, [(x, 10.5 + s_ * 1.15, 4.4), (x, 10.5 + s_ * 1.65, 4.2), (x + .1, 10.5 + s_ * 1.8, 3.7), (x + .4, 10.5 + s_ * 1.75, 3.35)], .13, 6)
    v = made(bm, lathe, [(.62, 0), (.62, .22), (.5, .26), (.5, .3), (.02, .3)], 14)
    xform(v, T_(9.95, 10.5, 3.75) @ R(-PI / 2, "Y"))
    finish("AT_Chrome", bm, CHROME, False, 3500)
    bm = new_bm()  # panneau à outils au fond, tabourets
    add_box(bm, -9.6, 13.0, 5.2, 3.2, 13.3, 9.4, .06)
    add_box(bm, -9.8, 10.3, 4.4, 3.4, 13.1, 4.65, .06)
    finish("AT_Wood", bm, WOOD)
    bm = new_bm()  # silhouettes d'outils sur le panneau
    for i, x in enumerate((-8.6, -7.4, -6.2, -5.0)):  # clés
        l = 2.6 - i * .35
        add_box(bm, x - .14, 12.86, 8.9 - l, x + .14, 13.02, 8.9, .04)
        for z in (8.9, 8.9 - l):
            v = made(bm, ring, [(.16, -.08), (.36, -.08), (.36, .08), (.16, .08)], 8)
            xform(v, T_(x, 12.94, z) @ R(PI / 2, "X"))
    for i, x in enumerate((-3.4, -2.2)):  # marteaux
        add_box(bm, x - .1, 12.86, 6.2, x + .1, 13.02, 8.6, .03)
        add_box(bm, x - .5, 12.7, 8.4, x + .5, 13.02, 8.95, .08)
    v = made(bm, ring, [(.9, -.08), (1.15, -.08), (1.15, .08), (.9, .08)], 16)  # courroie
    xform(v, T_(1.2, 12.92, 7.4) @ R(PI / 2, "X"))
    finish("AT_Tools", bm, CHROME, False, 1500)

    # Suspensions : trois rampes lumineuses, câbles
    bm = new_bm()
    for x in (-7, 7):
        add_box(bm, x - .35, -9.5, 11.3, x + .35, 6.5, 11.55, .06)
    finish("AT_Lamps", bm, WARM)
    bm = new_bm()
    for x in (-7, 7):
        add_box(bm, x - .55, -9.7, 11.5, x + .55, 6.7, 11.85, .08)
        for y in (-8, 5):
            tube(bm, (x, y, 11.8), (x, y, 14.6), .05, .05, 5)
    # cheminées d'extraction
    for x, y, h in ((13.5, 7.5, 21.5), (15.6, 7.5, 20.2)):
        lathe(bm, [(.8, 14.5), (.8, h), (1.1, h), (1.1, h + .3), (.02, h + .3)], 12, x, y)
        lathe(bm, [(1.35, h + .9), (.02, h + 1.6)], 12, x, y)
        for a in range(3):
            tube(bm, (x + .7 * math.cos(a * 2.1), y + .7 * math.sin(a * 2.1), h + .2), (x + .9 * math.cos(a * 2.1), y + .9 * math.sin(a * 2.1), h + 1.0), .05, .05, 5)
    finish("AT_Dark", bm, DARK, False, 1500)

    # Seuil hachuré jaune
    bm = new_bm()
    for i in range(18):
        x = -18 + i * 2.0
        loft(bm, [[(x, AF - 1.0, .5), (x + 1.0, AF - 1.0, .5), (x + 1.6, AF + .1, .5), (x + .6, AF + .1, .5)], [(x, AF - 1.0, .54), (x + 1.0, AF - 1.0, .54), (x + 1.6, AF + .1, .54), (x + .6, AF + .1, .54)]])
    finish("AT_Hazard", bm, YELLOW, False, 900)


def build():
    hook_garage()
    chief_corner()
    atelier()


# ====================================================================== rendus de contrôle
def render():
    sc = bpy.context.scene
    groups = {"HG": [], "CH": [], "AT": []}
    for name, ob, rgb, _, _ in T.PIECES:
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        b.inputs["Base Color"].default_value = (*[c ** 2.2 for c in rgb], 1)
        b.inputs["Roughness"].default_value = .5
        if "Glow" in name or "Lamps" in name or "SkyGlass" in name:
            b.inputs["Emission Color"].default_value = (*rgb, 1)
            b.inputs["Emission Strength"].default_value = 1.5
        ob.data.materials.clear()
        ob.data.materials.append(m)
        groups[name[:2]].append(ob)
    gm = bpy.data.meshes.new("Sol")
    gb = bmesh.new()
    add_box(gb, -90, -90, -.5, 90, 90, 0)
    gb.to_mesh(gm)
    go = bpy.data.objects.new("Sol", gm)
    m = bpy.data.materials.new("Herbe")
    m.use_nodes = True
    next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (.35, .5, .3, 1)
    gm.materials.append(m)
    sc.collection.objects.link(go)
    for e, rot in ((3.2, (40, 20, 30)), (1.2, (60, -30, -60))):
        sun = bpy.data.objects.new("Soleil", bpy.data.lights.new("Soleil", "SUN"))
        sun.data.energy = e
        sun.rotation_euler = [math.radians(a) for a in rot]
        sc.collection.objects.link(sun)
    w = bpy.data.worlds.new("W")
    w.use_nodes = True
    next(n for n in w.node_tree.nodes if n.type == "BACKGROUND").inputs[0].default_value = (.45, .6, .85, 1)
    sc.world = w
    sc.render.engine = "BLENDER_EEVEE"
    sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x, sc.render.resolution_y = 900, 560
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    cam.data.lens = 30
    sc.collection.objects.link(cam)
    sc.camera = cam
    shots = {"HG": (((-14, -25, 9), (0, 0, 7)), ((2, -17, 6), (0, 0, 6))), "CH": (((-7, -13, 8), (0, 0, 1)),), "AT": (((-26, -48, 20), (0, 0, 9)), ((0, -30, 9), (0, 0, 6)), ((12, -11, 9), (-8, 8, 4)))}
    only = next((a.split("=")[1].split(",") for a in T.ARGS if a.startswith("--views=")), None)
    for g, views in shots.items():
        if only and g not in only:
            continue
        for k, obs in groups.items():
            for o in obs:
                o.hide_render = k != g
        for i, (pos, tgt) in enumerate(views):
            cam.location = pos
            cam.rotation_euler = (Vector(tgt) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
            sc.render.filepath = os.path.join(T.ROOT, "assets", "renders", "shopkit_%s%d.png" % (g, i))
            bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob)
    build()
    T.meta_and_export()
    bpy.ops.wm.save_as_mainfile(filepath=T.BLEND)
    if "--render" in T.ARGS:
        render()
