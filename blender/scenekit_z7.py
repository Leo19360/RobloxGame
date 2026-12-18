# Scènes signature - zone 7, Nuit étoilée : lune et croissant, chouette, comète, cratère et drapeau,
# éclipse, météores, astrolabe, étoiles, galaxie et portail, nébuleuses, soleil et protubérances,
# valkyrie, trou noir, planètes, diadème, éclats d'espace et faille.
# Les figures regardent vers -Y (devant) ; dans le jeu on les tourne de 180° pour faire face à la caméra.
# Comète et météore : la traîne part vers +Y (dans le jeu : derrière le sens de marche avec CFrame.lookAt).
import math, random
import bmesh
from mathutils import Vector, Matrix, noise
from scenekit import *
from scenekit_z6 import standing, bx, roughen, revolve, loft, band, fin

MOONC = (0.80, 0.82, 0.88)
MOOND = (0.52, 0.54, 0.62)
SILVER = (0.86, 0.90, 1.0)
NIGHT = (0.10, 0.11, 0.26)
INDIGO = (0.26, 0.22, 0.62)
VIOLET = (0.62, 0.36, 0.95)
PINK = (1.0, 0.45, 0.80)
CYAN = (0.35, 0.85, 1.0)
GOLD = (1.0, 0.80, 0.30)
SUNC = (1.0, 0.62, 0.14)
FIRE = (1.0, 0.36, 0.10)
ROCK = (0.40, 0.36, 0.38)
ICE = (0.70, 0.90, 1.0)
WHITE = (1.0, 1.0, 1.0)
BLACK = (0.03, 0.03, 0.05)
OWL = (0.42, 0.36, 0.52)
OWLF = (0.78, 0.74, 0.90)
TAU = 2 * math.pi


def orient(d):
    """Matrice qui couche l'axe Z sur la direction d."""
    return Vector((0, 0, 1)).rotation_difference(Vector(d).normalized()).to_matrix().to_4x4()


def ribbon(bm, left, right, th, m=None):
    """Ruban plat entre deux lignes (x, y) de même longueur, épaisseur th de part et d'autre de z = 0."""
    def f(b):
        n = len(left)
        lt = [b.verts.new((x, y, th)) for (x, y) in left]
        lb = [b.verts.new((x, y, -th)) for (x, y) in left]
        rt = [b.verts.new((x, y, th)) for (x, y) in right]
        rb = [b.verts.new((x, y, -th)) for (x, y) in right]
        for i in range(n - 1):
            b.faces.new((lt[i], rt[i], rt[i + 1], lt[i + 1]))
            b.faces.new((lb[i], lb[i + 1], rb[i + 1], rb[i]))
            b.faces.new((lt[i], lt[i + 1], lb[i + 1], lb[i]))
            b.faces.new((rt[i], rb[i], rb[i + 1], rt[i + 1]))
        b.faces.new((lt[0], lb[0], rb[0], rt[0]))
        b.faces.new((lt[-1], rt[-1], rb[-1], lb[-1]))

    return geo(bm, f, m)


def circle(r, n, a0=0.0):
    return [(r * math.cos(a0 + TAU * k / n), r * math.sin(a0 + TAU * k / n)) for k in range(n)]


def crescent_lines(R, r, off, n=20, spread=1.25):
    """Croissant : arc extérieur (rayon R) et arc intérieur (rayon r, centre décalé de off vers +X)."""
    outer, inner = [], []
    for i in range(n + 1):
        t = -1 + 2 * i / n
        a = math.pi + t * spread * math.pi / 2
        outer.append((R * math.cos(a), R * math.sin(a)))
    x0, y0 = outer[0][0], outer[0][1]
    b0 = math.atan2(y0, x0 - off)
    b1 = math.atan2(outer[-1][1], outer[-1][0] - off)
    if b0 < 0:
        b0 += TAU
    if b1 < 0:
        b1 += TAU
    rr = math.hypot(x0 - off, y0)
    for i in range(n + 1):
        b = b0 + (b1 - b0) * i / n
        k = 1 - (1 - r / rr) * math.sin(math.pi * i / n) if False else 1.0
        inner.append((off + rr * k * math.cos(b), rr * k * math.sin(b)))
    inner[0] = (outer[0][0] + 0.02, outer[0][1])
    inner[-1] = (outer[-1][0] + 0.02, outer[-1][1])
    return outer, inner


# ------------------------------------------------------------------ lune
def moon():
    # pleine lune (rayon 3), cratères en creux sombres ; origine au centre
    bm = new_bm()
    v = ball(bm, (0, 0, 0), 3.0, 3)
    roughen(v, 0.05, 2.0, 0.8)
    fin("Moon__body", bm, MOONC, "rock", True, 1400)
    bm = new_bm()
    r_ = random.Random(71)
    for i in range(11):
        d = Vector((r_.uniform(-1, 1), r_.uniform(-1, 0.25), r_.uniform(-1, 1))).normalized()
        s = r_.uniform(0.32, 0.85)
        m = orient(d)
        geo(bm, lambda b: ball(b, (0, 0, 2.93), s, 1, (1, 1, 0.16)), m)
        geo(bm, lambda b: torus(b, s, s * 0.14, 12, 5, 3.0), m)
    fin("Moon__craters", bm, MOOND, "rock", True, 1600)

    # croissant géant (rayon 6), debout dans XZ, ouvert vers +X ; origine au centre du cercle
    bm = new_bm()
    o, i_ = crescent_lines(6.0, 5.0, 2.4, 22, 1.3)
    ribbon(bm, o, i_, 0.45, rx(math.pi / 2))
    fin("Crescent", bm, SILVER, "neon", True, 400)
    # petit croissant (rayon 1) pour les pluies et les décors
    bm = new_bm()
    o, i_ = crescent_lines(1.0, 0.8, 0.42, 12, 1.3)
    ribbon(bm, o, i_, 0.12, rx(math.pi / 2))
    fin("CrescentSmall", bm, SILVER, "neon", True, 200)

    # étoile d'argent à 5 branches (rayon 1), debout dans XZ
    bm = new_bm()
    standing(bm, star(5, 1.0, 0.42, math.pi / 2), 0.1)
    fin("SilverStar", bm, SILVER, "neon", False, 100)

    # étoile en volume à 8 pointes (rayon 1) : deux étoiles croisées et un cœur
    bm = new_bm()
    standing(bm, star(4, 1.0, 0.2, math.pi / 2), 0.06)
    standing(bm, star(4, 0.62, 0.16, math.pi / 4), 0.06)
    standing(bm, star(4, 1.0, 0.2, math.pi / 2), 0.06, rz(math.pi / 2))
    slab(bm, star(4, 1.0, 0.2), -0.06, 0.06)
    ball(bm, (0, 0, 0), 0.24, 1)
    fin("StarBurst", bm, WHITE, "neon", False, 300)

    # diadème (largeur 4) : bandeau, pointes, gemmes ; origine au centre du bandeau
    bm = new_bm()
    revolve(bm, [(1.85, -0.22), (2.0, -0.22), (2.0, 0.22), (1.85, 0.22)], 20)
    for k in range(10):
        a = TAU * k / 10
        h = 1.5 if k % 5 == 0 else (1.0 if k % 2 == 0 else 0.6)
        c = (1.92 * math.cos(a), 1.92 * math.sin(a))
        cone(bm, (c[0], c[1], 0.2), (c[0] * 1.04, c[1] * 1.04, 0.2 + h), 0.26, 4)
    fin("Tiara__band", bm, SILVER, "foil", False, 600)
    bm = new_bm()
    for k in range(10):
        a = TAU * k / 10
        h = 1.5 if k % 5 == 0 else (1.0 if k % 2 == 0 else 0.6)
        ball(bm, (2.0 * math.cos(a), 2.0 * math.sin(a), 0.3 + h), 0.17, 1)
        ball(bm, (2.02 * math.cos(a + 0.31), 2.02 * math.sin(a + 0.31), 0), 0.11, 1)
    fin("Tiara__gems", bm, CYAN, "neon", True, 900)


# ------------------------------------------------------------------ chouette
def owl():
    # chouette (≈4,6 de haut, face vers -Y), origine sous les pattes
    bm = new_bm()
    ball(bm, (0, 0, 1.7), 1.3, 2, (1.0, 0.9, 1.25))
    ball(bm, (0, -0.1, 3.45), 1.05, 2, (1.12, 0.95, 0.9))
    for sx in (-1, 1):
        cone(bm, (sx * 0.72, -0.1, 4.0), (sx * 1.0, 0.0, 4.75), 0.3, 5)
        bx(bm, (sx * 0.5, -0.45, 0.14), (0.5, 0.9, 0.28), 0.08)
        for j in range(3):
            cone(bm, (sx * 0.5 + (j - 1) * 0.17, -0.85, 0.14), (sx * 0.5 + (j - 1) * 0.2, -1.2, 0.02), 0.09, 4)
    standing(bm, [(-0.5, 0), (-0.35, -0.9), (0, -1.1), (0.35, -0.9), (0.5, 0)], 0.08, tr(0, 1.05, 1.1) @ rx(-0.5))
    fin("Owl__body", bm, OWL, "plastic", False, 900)
    bm = new_bm()
    for sx in (-1, 1):
        ball(bm, (sx * 0.47, -0.82, 3.5), 0.56, 2, (1, 0.35, 1))
    ball(bm, (0, -0.85, 1.75), 0.95, 2, (0.9, 0.5, 1.1))
    fin("Owl__face", bm, OWLF, "plastic", True, 700)
    bm = new_bm()
    for sx in (-1, 1):
        ball(bm, (sx * 0.47, -1.0, 3.52), 0.3, 2, (1, 0.5, 1))
    fin("Owl__eyes", bm, GOLD, "neon", True, 400)
    bm = new_bm()
    cone(bm, (0, -0.95, 3.25), (0, -1.35, 2.95), 0.16, 4)
    for sx in (-1, 1):
        ball(bm, (sx * 0.47, -1.13, 3.52), 0.13, 1)
    fin("Owl__beak", bm, (0.12, 0.10, 0.16), "plastic", False, 200)

    # aile (5 d'envergure), debout dans XZ, de l'origine (épaule) vers +X ; épaules : (±1,05, 0, 2,6)
    bm = new_bm()
    out = [(0, 0.5), (1.6, 1.3), (3.4, 1.5), (5.0, 1.2)]
    for k in range(6):
        x = 5.0 - k * 0.85
        out += [(x - 0.2, 0.2 - k * 0.22 - 0.55), (x - 0.62, 0.55 - k * 0.2)]
    out += [(0.1, -1.5), (0, -0.9)]
    standing(bm, out, 0.07)
    pipe(bm, [(0, 0, 0.45), (1.6, 0, 1.25), (3.4, 0, 1.45), (5.0, 0, 1.18)], [0.2, 0.16, 0.12, 0.04], 5)
    fin("OwlWing", bm, OWL, "plastic", False, 300)

    # branche (7 de long), le long de X, origine au milieu
    bm = new_bm()
    pipe(bm, [(-3.6, 0, 0), (-1.6, 0.1, 0.12), (0.4, -0.05, 0), (2.2, 0.1, 0.16), (3.6, 0, 0.5)], [0.36, 0.33, 0.3, 0.24, 0.1], 7)
    pipe(bm, [(1.4, 0.05, 0.1), (2.0, 0.5, 0.9), (2.3, 0.7, 1.7)], [0.16, 0.11, 0.03], 5)
    pipe(bm, [(-2.2, 0.05, 0.1), (-2.8, -0.5, 0.8), (-3.0, -0.6, 1.4)], [0.15, 0.1, 0.03], 5)
    fin("Branch", bm, (0.20, 0.16, 0.24), "wood", False, 300)


# ------------------------------------------------------------------ comète et météores
def comet():
    # comète : noyau de glace (rayon 1,1) et traîne de 12 vers +Y ; origine au centre du noyau
    bm = new_bm()
    stone(bm, (0, 0, 0), 1.1, 7.0, 2, (1, 1.15, 1), 0.3)
    fin("Comet__core", bm, ICE, "ice", False, 500)
    bm = new_bm()
    lathe_v = geo(bm, lambda b: lathe(b, [(0.001, -1.7), (1.25, -0.6), (1.5, 0.6), (1.1, 3.5), (0.55, 8.0), (0.001, 12.5)], 10))
    xform(lathe_v, rx(-math.pi / 2))
    fin("Comet__coma", bm, CYAN, "neon", True, 300)
    bm = new_bm()
    for (dx, dz, ln, r) in ((0.9, 0.35, 9.5, 0.4), (-0.8, 0.5, 8.5, 0.36), (0.2, -0.9, 10.5, 0.42), (-0.5, -0.6, 7.5, 0.3)):
        pipe(bm, [(dx * 0.8, 0.4, dz * 0.8), (dx * 1.5, ln * 0.4, dz * 1.5), (dx * 2.1, ln, dz * 2.1)], [r, r * 0.8, 0.02], 5)
    fin("Comet__tail", bm, WHITE, "neon", True, 300)

    # météore : roche (rayon 1,3), veines en fusion, flamme de 6 vers +Y
    bm = new_bm()
    stone(bm, (0, 0, 0), 1.3, 3.0, 2, (1, 1.1, 0.95), 0.42)
    fin("Meteor__rock", bm, ROCK, "rock", False, 500)
    bm = new_bm()
    r_ = random.Random(9)
    for i in range(7):
        d = Vector((r_.uniform(-1, 1), r_.uniform(-1, 0.4), r_.uniform(-1, 1))).normalized()
        geo(bm, lambda b: shard(b, (0, 0, 1.12), 0.34, 40 + i), orient(d))
    fin("Meteor__veins", bm, FIRE, "neon", False, 700)
    bm = new_bm()
    v = geo(bm, lambda b: lathe(b, [(0.001, -1.75), (1.45, -0.5), (1.6, 0.8), (1.0, 3.2), (0.001, 6.5)], 9))
    xform(v, rx(-math.pi / 2))
    fin("Meteor__flame", bm, SUNC, "neon", True, 300)

    # éclats de météore et cratère d'impact
    for i in range(3):
        bm = new_bm()
        shard(bm, (0, 0, 0), 0.7 + 0.15 * i, 60 + i)
        fin("MeteorShard%d" % (i + 1), bm, ROCK, "rock", False, 200)
    bm = new_bm()
    v = revolve(bm, [(2.2, 0.0), (3.1, 0.75), (3.5, 0.8), (4.8, 0.0)], 18)
    roughen(v, 0.16, 5.0, 0.7)
    flat_base(bm, 0.0)
    fin("LunarCrater__rim", bm, MOOND, "rock", False, 500)
    bm = new_bm()
    disc(bm, 2.4, 0.02, 0.1, 18, 0, 0, 0.1, 3.0)
    fin("LunarCrater__floor", bm, (0.28, 0.28, 0.36), "rock", False, 100)
    bm = new_bm()
    for k in range(7):
        a = TAU * k / 7 + 0.2
        ribbon(bm, [(1.2 * math.cos(a) - 0.1 * math.sin(a), 1.2 * math.sin(a) + 0.1 * math.cos(a)), (3.0 * math.cos(a + 0.1), 3.0 * math.sin(a + 0.1)), (5.6 * math.cos(a - 0.05), 5.6 * math.sin(a - 0.05))],
               [(1.2 * math.cos(a) + 0.1 * math.sin(a), 1.2 * math.sin(a) - 0.1 * math.cos(a)), (3.0 * math.cos(a + 0.14), 3.0 * math.sin(a + 0.14)), (5.6 * math.cos(a - 0.045), 5.6 * math.sin(a - 0.045))], 0.02, tr(0, 0, 0.14))
    fin("LunarCrater__cracks", bm, FIRE, "neon", False, 200)

    # rochers lunaires (rayon ≈1) et drapeau (3,4 de haut)
    for i in range(3):
        bm = new_bm()
        stone(bm, (0, 0, 0), 1.0, 11.0 + i * 3.1, 2 if i == 0 else 1, (1, 0.85 + 0.2 * i, 0.8 + 0.15 * i), 0.36)
        fin("MoonRock%d" % (i + 1), bm, MOOND, "rock", False, 400)
    bm = new_bm()
    pipe(bm, [(0, 0, 0), (0, 0, 3.4)], 0.07, 5)
    pipe(bm, [(0, 0, 3.3), (1.7, 0, 3.3)], 0.04, 4)
    ball(bm, (0, 0, 3.45), 0.12, 1)
    fin("LunarFlag__pole", bm, SILVER, "metal", False, 100)
    bm = new_bm()
    L_, R_ = [], []
    for i in range(9):
        x = 0.07 + 1.6 * i / 8
        w = 0.07 * math.sin(i * 1.3)
        L_.append((x, 3.28 + w * 0.3))
        R_.append((x, 2.25 + w))
    v = ribbon(bm, L_, R_, 0.02, rx(math.pi / 2))
    for q in v:
        q.co.y += 0.09 * math.sin(q.co.x * 4.0)
    fin("LunarFlag__cloth", bm, CYAN, "fabric", False, 100)


# ------------------------------------------------------------------ éclipse et soleil
def sun():
    # disque noir (rayon 3), couronne et anneau de diamant, debout dans XZ ; origine au centre
    bm = new_bm()
    standing(bm, circle(3.0, 32), 0.12)
    fin("Eclipse__disc", bm, BLACK, "plastic", False, 100)
    bm = new_bm()
    out = []
    r_ = random.Random(31)
    for k in range(48):
        a = TAU * k / 48
        rr = 3.15 if k % 2 else r_.uniform(4.2, 6.4)
        out.append((rr * math.cos(a), rr * math.sin(a)))
    v = geo(bm, lambda b: band(b, out, circle(2.9, 48), -0.05, 0.05))
    xform(v, rx(math.pi / 2))
    fin("Eclipse__corona", bm, (1.0, 0.92, 0.78), "neon", False, 500)
    bm = new_bm()
    v = geo(bm, lambda b: torus(b, 3.06, 0.11, 40, 6))
    xform(v, rx(math.pi / 2))
    ball(bm, (2.2, 0, 2.2), 0.42, 2)
    fin("Eclipse__ring", bm, WHITE, "neon", True, 700)

    # soleil (rayon 3) bosselé, taches, protubérance en arche (3,2 de large), vague d'éruption
    bm = new_bm()
    v = ball(bm, (0, 0, 0), 3.0, 3)
    roughen(v, 0.12, 9.0, 0.9)
    fin("Sun__body", bm, SUNC, "neon", True, 1400)
    bm = new_bm()
    r_ = random.Random(5)
    for i in range(9):
        d = Vector((r_.uniform(-1, 1), r_.uniform(-1, 0.2), r_.uniform(-1, 1))).normalized()
        s = r_.uniform(0.3, 0.7)
        geo(bm, lambda b: ball(b, (0, 0, 2.98), s, 1, (1, 1.4, 0.14)), orient(d))
    fin("Sun__spots", bm, FIRE, "neon", True, 800)
    bm = new_bm()
    pts = arc((0, 0, 0), 1.6, 0.0, math.pi, 12)
    pipe(bm, pts, [0.34, 0.3, 0.26, 0.22, 0.2, 0.18, 0.18, 0.2, 0.22, 0.26, 0.3, 0.34, 0.38], 6)
    pipe(bm, arc((0.1, 0.25, 0), 1.15, 0.2, math.pi - 0.3, 8), 0.1, 4)
    fin("Prominence", bm, FIRE, "neon", True, 300)
    bm = new_bm()
    L_, R_ = [], []
    for i in range(17):
        a = -1.0 + 2.0 * i / 16
        w = 0.55 * math.cos(a * math.pi / 2) + 0.03
        L_.append(((6 + w) * math.sin(a), -(6 + w) * math.cos(a) + 6))
        R_.append(((6 - w * 0.5) * math.sin(a), -(6 - w * 0.5) * math.cos(a) + 6))
    ribbon(bm, L_, R_, 0.3)
    fin("FlareWave", bm, SUNC, "neon", True, 200)
    # langue de feu solaire (4 de haut), origine à la base
    bm = new_bm()
    pipe(bm, [(0, 0, 0), (0.3, 0, 1.1), (-0.25, 0.1, 2.3), (0.2, 0, 3.3), (0, 0, 4.0)], [0.6, 0.5, 0.36, 0.2, 0.02], 6)
    fin("SunTongue", bm, GOLD, "neon", True, 200)


# ------------------------------------------------------------------ astrolabe et constellations
def astro():
    # astrolabe (5 de haut) : socle, anneaux croisés, globe d'étoiles ; origine sous le socle
    bm = new_bm()
    lathe(bm, [(1.3, 0), (1.3, 0.25), (0.5, 0.5), (0.22, 1.0), (0.22, 1.5)], 10)
    for sx in (-1, 1):
        pipe(bm, [(sx * 0.2, 0, 1.4), (sx * 1.9, 0, 2.0), (sx * 1.95, 0, 3.1)], [0.14, 0.12, 0.1], 5)
    fin("Astrolabe__base", bm, (0.58, 0.42, 0.20), "metal", False, 300)
    bm = new_bm()
    for (ax, ang, R) in (("x", 0.0, 1.9), ("x", math.pi / 2, 1.72), ("y", 0.5, 1.55)):
        v = geo(bm, lambda b: torus(b, R, 0.08, 28, 5))
        m = rx(math.pi / 2) @ rz(ang) if ax == "x" else ry(ang)
        xform(v, tr(0, 0, 3.1) @ (rz(ang) @ rx(math.pi / 2) if ax == "x" else ry(ang)))
    pipe(bm, [(0, 0, 1.0), (0, 0, 5.1)], 0.05, 4)
    fin("Astrolabe__rings", bm, GOLD, "foil", False, 800)
    bm = new_bm()
    ball(bm, (0, 0, 3.1), 0.62, 2)
    fin("Astrolabe__globe", bm, INDIGO, "neon", True, 200)

    # nœud de constellation (rayon 1) : étoile à 4 pointes fine, debout dans XZ
    bm = new_bm()
    standing(bm, star(4, 1.0, 0.16, math.pi / 2), 0.05)
    standing(bm, star(4, 0.45, 0.12, math.pi / 4), 0.05)
    fin("StarNode", bm, WHITE, "neon", False, 100)


# ------------------------------------------------------------------ galaxie, portail, nébuleuses
def galaxy():
    # galaxie spirale (rayon 5) à plat dans XY : bras, cœur, poussières ; origine au centre
    bm = new_bm()
    for arm in range(2):
        L_, R_ = [], []
        for i in range(26):
            t = i / 25
            a = arm * math.pi + t * 3.6
            r = 0.5 + 4.5 * t
            w = (0.75 * (1 - t) + 0.08) * (1 + 0.25 * math.sin(t * 19))
            L_.append(((r + w) * math.cos(a), (r + w) * math.sin(a)))
            R_.append(((r - w) * math.cos(a + 0.1), (r - w) * math.sin(a + 0.1)))
        ribbon(bm, L_, R_, 0.06)
    fin("Galaxy__arms", bm, VIOLET, "neon", False, 500)
    bm = new_bm()
    for arm in range(2):
        L_, R_ = [], []
        for i in range(20):
            t = i / 19
            a = arm * math.pi + math.pi / 2 + t * 3.1
            r = 0.7 + 3.2 * t
            w = 0.34 * (1 - t) + 0.05
            L_.append(((r + w) * math.cos(a), (r + w) * math.sin(a)))
            R_.append(((r - w) * math.cos(a), (r - w) * math.sin(a)))
        ribbon(bm, L_, R_, 0.05, tr(0, 0, 0.02))
    fin("Galaxy__arms2", bm, CYAN, "neon", False, 400)
    bm = new_bm()
    ball(bm, (0, 0, 0), 0.9, 2, (1, 1, 0.5))
    fin("Galaxy__core", bm, (1.0, 0.95, 0.8), "neon", True, 200)
    bm = new_bm()
    r_ = random.Random(77)
    for i in range(46):
        t = r_.random()
        a = r_.choice((0, math.pi)) + t * 3.6 + r_.uniform(-0.35, 0.35)
        r = 0.8 + 4.4 * t + r_.uniform(-0.3, 0.3)
        g = bmesh.ops.create_icosphere(bm, subdivisions=0 if False else 1, radius=r_.uniform(0.05, 0.13))
        xform(g["verts"], tr(r * math.cos(a), r * math.sin(a), r_.uniform(-0.12, 0.2)))
    fin("Galaxy__stars", bm, WHITE, "neon", False, 4000)

    # portail (rayon 4), debout dans XZ : anneau cranté, runes, voile ; origine au centre
    bm = new_bm()
    v = geo(bm, lambda b: revolve(b, [(3.7, -0.3), (4.2, -0.3), (4.35, 0), (4.2, 0.3), (3.7, 0.3)], 28))
    for k in range(8):
        a = TAU * k / 8
        geo(bm, lambda b: bx(b, (4.45 * math.cos(a), 4.45 * math.sin(a), 0), (0.7, 0.5, 0.7), 0.08, None))
    xform(bm.verts, rx(math.pi / 2))
    fin("StarGate__ring", bm, INDIGO, "metal", False, 900)
    bm = new_bm()
    for k in range(8):
        a = TAU * (k + 0.5) / 8
        geo(bm, lambda b: standing(b, star(4, 0.34, 0.1, math.pi / 2), 0.34), tr(3.95 * math.cos(a), 0, 3.95 * math.sin(a)))
    v = geo(bm, lambda b: torus(b, 3.66, 0.07, 36, 5))
    xform(v, rx(math.pi / 2))
    fin("StarGate__runes", bm, CYAN, "neon", False, 600)
    bm = new_bm()
    standing(bm, circle(3.68, 28), 0.04)
    fin("StarGate__veil", bm, VIOLET, "neon", False, 100)

    # nébuleuses (≈6 de large) : amas de bulles, origine au centre
    for i, colr in enumerate((PINK, VIOLET, CYAN)):
        bm = new_bm()
        r_ = random.Random(200 + i)
        for j in range(8):
            c = (r_.uniform(-2.4, 2.4), r_.uniform(-1.0, 1.0), r_.uniform(-1.1, 1.1))
            blob(bm, c, r_.uniform(0.9, 1.7), 2, r_.uniform(0.7, 1.0), 0.22, i * 7 + j)
        fin("Nebula%d" % (i + 1), bm, colr, "neon", True, 3000)


# ------------------------------------------------------------------ valkyrie
def valkyrie():
    # guerrière céleste (≈8,4 de haut, face vers -Y), origine au sol sous la robe
    bm = new_bm()
    lathe(bm, [(1.75, 0), (1.45, 1.3), (1.0, 3.2), (0.72, 4.5)], 12)
    ball(bm, (0, 0, 5.35), 0.92, 2, (1.02, 0.7, 1.2))
    pipe(bm, [(0, 0, 6.2), (0, 0, 6.75)], 0.24, 6)
    ball(bm, (0, -0.02, 7.15), 0.56, 2, (0.92, 1.0, 1.08))
    pipe(bm, [(0.95, 0, 6.15), (1.75, -0.35, 6.5), (2.25, -0.7, 7.5)], [0.3, 0.25, 0.2], 6)
    ball(bm, (2.27, -0.72, 7.6), 0.26, 1)
    pipe(bm, [(-0.95, 0, 6.15), (-1.55, -0.5, 5.2), (-1.35, -1.15, 4.4)], [0.3, 0.25, 0.2], 6)
    ball(bm, (-1.35, -1.2, 4.3), 0.26, 1)
    pipe(bm, [(0, 0.45, 7.3), (0.1, 1.2, 6.6), (-0.15, 1.7, 5.2), (0.2, 2.1, 3.9)], [0.42, 0.4, 0.3, 0.05], 6)
    fin("Valkyrie__body", bm, (0.70, 0.86, 1.0), "neon", True, 1400)
    bm = new_bm()
    ball(bm, (0, -0.2, 5.5), 0.9, 2, (1.02, 0.62, 0.95))
    for sx in (-1, 1):
        ball(bm, (sx * 1.05, 0, 6.3), 0.52, 1, (1.1, 1, 0.8))
        cone(bm, (sx * 1.2, 0, 6.4), (sx * 1.85, 0.1, 6.95), 0.3, 5)
        standing(bm, [(0, 0), (1.25, 0.85), (1.05, 0.3), (1.5, 0.35), (0.9, -0.15)], 0.04, tr(sx * 0.42, 0.05, 7.45) @ (Matrix.Identity(4) if sx > 0 else rz(math.pi)))
    v = geo(bm, lambda b: ball(b, (0, 0, 7.3), 0.66, 2, (0.95, 1.02, 0.9)))
    geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
    bx(bm, (0, -0.62, 7.25), (0.14, 0.14, 0.75), 0.03)
    cone(bm, (0, 0, 7.8), (0, 0.15, 8.45), 0.18, 5)
    v = geo(bm, lambda b: torus(b, 0.8, 0.14, 14, 5, 4.5))
    for k in range(7):
        a = -math.pi / 2 + (k - 3) * 0.36
        standing(bm, [(-0.3, 0), (-0.24, -1.25), (0, -1.5), (0.24, -1.25), (0.3, 0)], 0.04, tr(0.86 * math.cos(a), 0.86 * math.sin(a), 4.45) @ rz(a + math.pi / 2) @ rx(-0.14))
    fin("Valkyrie__armor", bm, GOLD, "foil", False, 1600)

    # aile de plumes (7,5 d'envergure), debout dans XZ, de l'origine (épaule) vers +X ; épaules : (±0,7, 0,45, 6,1)
    bm = new_bm()
    for row, (n, ln, y0) in enumerate(((9, 3.3, 0.0), (8, 2.3, 0.07), (6, 1.5, 0.14))):
        for k in range(n):
            t = (k + 0.5) / n
            x = 0.5 + 6.6 * t
            top = 1.0 + 2.3 * math.sin(t * 2.2) - row * 0.15
            ang = -0.25 - 1.0 * t
            l = ln * (0.7 + 0.5 * math.sin(t * math.pi))
            standing(bm, [(-0.32, 0), (-0.38, -l * 0.7), (0, -l), (0.38, -l * 0.7), (0.32, 0)], 0.03, tr(x, y0 - row * 0.02, top) @ ry(-ang))
    pipe(bm, [(0, 0, 0), (1.6, 0, 1.9), (3.8, 0, 3.2), (7.3, 0, 2.5)], [0.32, 0.28, 0.2, 0.05], 6)
    fin("ValkyrieWing", bm, WHITE, "neon", False, 700)

    # lance (9 de long) le long de Z, origine au milieu
    bm = new_bm()
    pipe(bm, [(0, 0, -4.5), (0, 0, 3.2)], 0.11, 6)
    bx(bm, (0, 0, 3.1), (1.2, 0.2, 0.2), 0.05)
    ball(bm, (0, 0, -4.5), 0.2, 1)
    fin("Spear__shaft", bm, GOLD, "foil", False, 200)
    bm = new_bm()
    standing(bm, [(0, 0), (-0.42, 0.45), (0, 1.5), (0.42, 0.45)], 0.07, tr(0, 0, 3.1))
    fin("Spear__tip", bm, CYAN, "neon", False, 100)


# ------------------------------------------------------------------ trou noir
def blackhole():
    # trou noir (rayon 1) : sphère, disque d'accrétion à plat (jusqu'à 3,4), halo et arc de lentille debout
    bm = new_bm()
    ball(bm, (0, 0, 0), 1.0, 3)
    fin("BlackHole__core", bm, BLACK, "plastic", True, 700)
    bm = new_bm()
    revolve(bm, [(1.45, -0.03), (3.4, -0.01), (3.4, 0.01), (1.45, 0.03)], 36)
    fin("BlackHole__disk", bm, SUNC, "neon", False, 200)
    bm = new_bm()
    revolve(bm, [(1.2, -0.05), (1.9, -0.05), (1.9, 0.05), (1.2, 0.05)], 30)
    fin("BlackHole__inner", bm, (1.0, 0.92, 0.7), "neon", False, 200)
    bm = new_bm()
    v = geo(bm, lambda b: torus(b, 1.07, 0.05, 36, 5))
    xform(v, rx(math.pi / 2))
    v = geo(bm, lambda b: revolve(b, [(1.2, -0.02), (1.75, -0.02), (1.75, 0.02), (1.2, 0.02)], 30))
    xform(v, rx(math.pi / 2))
    fin("BlackHole__halo", bm, (1.0, 0.85, 0.6), "neon", False, 500)

    # bague de distorsion (rayon 1, fine) à plat, pour les ondes
    bm = new_bm()
    torus(bm, 1.0, 0.03, 40, 4)
    fin("WarpRing", bm, VIOLET, "neon", False, 400)


# ------------------------------------------------------------------ planètes (rayon 1)
def planets():
    def bands(bm, lats, w, R=1.015):
        for la in lats:
            prof = []
            for s in (-1, 1):
                a = la + s * w
                prof.append((R * math.cos(a), R * math.sin(a)))
            a0, a1 = la - w, la + w
            lathe(bm, [(R * math.cos(a0), R * math.sin(a0)), (R * math.cos(la), R * math.sin(la)), (R * math.cos(a1), R * math.sin(a1))], 24)

    bm = new_bm()
    ball(bm, (0, 0, 0), 1.0, 3)
    fin("PlanetGas__body", bm, (0.90, 0.70, 0.46), "plastic", True, 700)
    bm = new_bm()
    bands(bm, (-0.75, -0.3, 0.12, 0.6), 0.1)
    ball(bm, (0.72, -0.62, -0.28), 0.2, 1, (1.3, 0.5, 0.8))
    fin("PlanetGas__bands", bm, (0.72, 0.38, 0.22), "plastic", True, 500)

    bm = new_bm()
    ball(bm, (0, 0, 0), 1.0, 3)
    fin("PlanetRinged__body", bm, (0.95, 0.82, 0.52), "plastic", True, 700)
    bm = new_bm()
    revolve(bm, [(1.35, -0.02), (1.72, -0.02), (1.72, 0.02), (1.35, 0.02)], 36)
    revolve(bm, [(1.8, -0.02), (2.25, -0.02), (2.25, 0.02), (1.8, 0.02)], 36)
    fin("PlanetRinged__ring", bm, (0.86, 0.74, 0.60), "foil", False, 400)

    bm = new_bm()
    ball(bm, (0, 0, 0), 1.0, 3)
    fin("PlanetOcean__sea", bm, (0.20, 0.45, 0.95), "plastic", True, 700)
    bm = new_bm()
    r_ = random.Random(12)
    for i in range(7):
        d = Vector((r_.uniform(-1, 1), r_.uniform(-1, 0.5), r_.uniform(-1, 1))).normalized()
        geo(bm, lambda b: stone(b, (0, 0, 0.97), r_.uniform(0.25, 0.5), 20 + i, 1, (1.2, 0.9, 0.2), 0.4), orient(d))
    fin("PlanetOcean__land", bm, (0.30, 0.75, 0.38), "plastic", False, 400)
    bm = new_bm()
    for s in (-1, 1):
        geo(bm, lambda b: ball(b, (0, 0, s * 0.9), 0.48, 2, (1, 1, 0.3)))
    fin("PlanetOcean__caps", bm, WHITE, "plastic", True, 400)

    bm = new_bm()
    v = ball(bm, (0, 0, 0), 1.0, 2)
    roughen(v, 0.06, 4.0, 2.0)
    fin("PlanetLava__body", bm, (0.20, 0.14, 0.14), "rock", False, 400)
    bm = new_bm()
    r_ = random.Random(44)
    for i in range(9):
        d = Vector((r_.uniform(-1, 1), r_.uniform(-1, 0.6), r_.uniform(-1, 1))).normalized()
        e = d.cross(Vector((r_.uniform(-1, 1), r_.uniform(-1, 1), r_.uniform(-1, 1)))).normalized()
        pts = []
        for j in range(5):
            p = (d * math.cos((j - 2) * 0.26) + e * math.sin((j - 2) * 0.26)).normalized()
            p = (p + d.cross(e) * r_.uniform(-0.1, 0.1)).normalized() * 1.0
            pts.append(tuple(p))
        pipe(bm, pts, [0.02, 0.06, 0.07, 0.06, 0.02], 4)
    fin("PlanetLava__cracks", bm, FIRE, "neon", False, 500)

    bm = new_bm()
    stone(bm, (0, 0, 0), 1.0, 31.0, 2, (1, 1, 1), 0.14)
    fin("PlanetRock", bm, (0.62, 0.42, 0.36), "rock", False, 400)
    bm = new_bm()
    ball(bm, (0, 0, 0), 1.0, 3)
    fin("PlanetIce__body", bm, ICE, "ice", True, 700)
    bm = new_bm()
    bands(bm, (-0.5, 0.2, 0.7), 0.07)
    fin("PlanetIce__bands", bm, (0.45, 0.62, 0.95), "plastic", True, 400)

    # orbite (rayon 1, fine) à plat
    bm = new_bm()
    torus(bm, 1.0, 0.012, 64, 4)
    fin("OrbitRing", bm, SILVER, "neon", False, 600)

    # couronne astrale (rayon 2,2) : pointes d'étoile autour d'un anneau, à plat
    bm = new_bm()
    revolve(bm, [(2.0, -0.12), (2.25, -0.12), (2.25, 0.12), (2.0, 0.12)], 24)
    for k in range(8):
        a = TAU * k / 8
        cone(bm, (2.12 * math.cos(a), 2.12 * math.sin(a), 0.1), (2.12 * math.cos(a), 2.12 * math.sin(a), 1.5 if k % 2 == 0 else 0.9), 0.3, 4)
    fin("AstralCrown", bm, GOLD, "neon", False, 500)


# ------------------------------------------------------------------ éclats d'espace
def fracture():
    # éclats de dimension (≈4 de haut), plats, debout dans XZ ; origine au centre
    shapes = (
        [(-1.6, -2.0), (1.2, -1.7), (1.9, 0.6), (0.3, 2.2), (-1.3, 1.0)],
        [(-1.0, -2.3), (1.5, -1.2), (0.9, 1.9), (-1.4, 1.5)],
        [(-1.9, -1.2), (0.4, -2.0), (1.8, -0.4), (1.2, 1.8), (-0.8, 2.1)],
        [(-0.9, -1.8), (1.1, -2.1), (1.6, 1.2), (-0.2, 2.3), (-1.5, 0.4)],
    )
    for i, s in enumerate(shapes):
        bm = new_bm()
        standing(bm, s, 0.05)
        fin("SpaceShard%d" % (i + 1), bm, INDIGO, "neon", False, 100)
        bm = new_bm()
        n = len(s)
        cx = sum(p[0] for p in s) / n
        cz = sum(p[1] for p in s) / n
        inner = [(cx + (p[0] - cx) * 0.9, cz + (p[1] - cz) * 0.9) for p in s]
        v = geo(bm, lambda b: band(b, s, inner, -0.08, 0.08))
        xform(v, rx(math.pi / 2))
        fin("SpaceShardEdge%d" % (i + 1), bm, WHITE, "neon", False, 100)

    # faille (10 de haut), debout dans XZ, en zigzag ; origine au milieu
    bm = new_bm()
    r_ = random.Random(3)
    L_, R_ = [], []
    for i in range(15):
        t = i / 14
        z = -5 + 10 * t
        x = r_.uniform(-0.55, 0.55) if 0 < i < 14 else 0
        w = 0.42 * math.sin(math.pi * t) + 0.02
        L_.append((x - w, z))
        R_.append((x + w, z))
    ribbon(bm, L_, R_, 0.05, rx(math.pi / 2))
    fin("Rift", bm, WHITE, "neon", False, 100)
    bm = new_bm()
    L2 = [(p[0] - 0.22, p[1]) for p in L_]
    R2 = [(p[0] + 0.22, p[1]) for p in R_]
    ribbon(bm, L2, R2, 0.02, tr(0, 0.04, 0) @ rx(math.pi / 2))
    fin("RiftGlow", bm, VIOLET, "neon", False, 100)

    # cœur prismatique (3 de haut) : double pointe à 6 pans ; origine au centre
    bm = new_bm()
    lathe(bm, [(0.001, -1.5), (0.8, -0.3), (0.9, 0.0), (0.8, 0.3), (0.001, 1.5)], 6)
    fin("PrismCore", bm, WHITE, "neon", False, 100)
    # cadre de dimension (6 x 4), debout dans XZ ; origine au centre
    bm = new_bm()
    o = [(-3.2, -2.2), (3.2, -2.2), (3.2, 2.2), (-3.2, 2.2)]
    i_ = [(-2.95, -1.95), (2.95, -1.95), (2.95, 1.95), (-2.95, 1.95)]
    v = geo(bm, lambda b: band(b, o, i_, -0.1, 0.1))
    xform(v, rx(math.pi / 2))
    fin("DimFrame__edge", bm, WHITE, "neon", False, 100)
    bm = new_bm()
    standing(bm, i_, 0.03)
    fin("DimFrame__pane", bm, INDIGO, "neon", False, 100)


def build():
    moon()
    owl()
    comet()
    sun()
    astro()
    galaxy()
    valkyrie()
    blackhole()
    planets()
    fracture()
