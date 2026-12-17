# Scènes signature - zone 4, Forêt des champignons : amanite, champignon trampoline, lumicape,
# champignon géant, morille, chapeau seul, fougère, buisson, mousse, racines, guirlande, plante
# carnivore, spores, serpent végétal, mur de terre, mycélium, prismes et arc-en-ciel, plante
# électrique, arche, estrade, couronne, constellation, luciole, souche.
import math, random
import bmesh
from mathutils import Vector, Matrix, noise
from scenekit import *

CREAM = (0.90, 0.86, 0.74)
RED = (0.78, 0.13, 0.12)
WHITE = (0.97, 0.96, 0.92)
LEAF = (0.18, 0.50, 0.20)
LEAF_D = (0.10, 0.34, 0.16)
MOSS = (0.30, 0.52, 0.16)
BARK = (0.30, 0.20, 0.13)
DIRT = (0.33, 0.23, 0.15)
TEAL = (0.10, 0.85, 0.70)
LIME = (0.50, 1.0, 0.15)
VIOLET = (0.55, 0.25, 0.95)
PINK = (1.0, 0.35, 0.72)
GOLD = (1.0, 0.80, 0.32)


def cap_prof(r, h, z=0.0):
    """Profil d'un chapeau bombé : dessous creux, bourrelet, dôme."""
    return [(0.16 * r, z + 0.22 * h), (0.9 * r, z + 0.04 * h), (1.0 * r, z + 0.1 * h), (0.97 * r, z + 0.3 * h), (0.82 * r, z + 0.6 * h), (0.56 * r, z + 0.85 * h), (0.28 * r, z + 0.97 * h), (0.001, z + h)]


def cap_point(r, h, z, a, e):
    """Point sur le dôme du chapeau (a = tour, e = 0 au bord … 1 au sommet)."""
    el = e * math.pi / 2
    return Vector((0.98 * r * math.cos(el) * math.cos(a), 0.98 * r * math.cos(el) * math.sin(a), z + 0.1 * h + 0.9 * h * math.sin(el)))


def spots(bm, r, h, z, n, size, seed):
    r_ = random.Random(seed)
    for i in range(n):
        a = 2 * math.pi * (i + r_.uniform(-0.25, 0.25)) / n
        e = 0.2 + 0.6 * ((i * 0.618) % 1.0)
        p = cap_point(r, h, z, a, e)
        s = size * r_.uniform(0.7, 1.25)
        ball(bm, p, s, 1, (1, 1, 0.55))
    ball(bm, (0, 0, z + h * 0.99), size * 1.1, 1, (1, 1, 0.5))


def gills(bm, r, h, z, seg=12):
    """Dessous lumineux du chapeau : cône plein juste sous le bourrelet."""
    lathe(bm, [(0.14 * r, z + 0.2 * h), (0.14 * r, z + 0.12 * h), (0.9 * r, z - 0.02 * h), (0.93 * r, z + 0.05 * h), (0.2 * r, z + 0.24 * h)], seg)


def mushrooms():
    # amanite (4 de haut, chapeau rayon 2,2), origine au pied
    bm = new_bm()
    pipe(bm, [(0, 0, 0), (0.05, 0, 0.5), (0.1, 0, 1.6), (0.04, 0, 2.6)], [0.75, 0.55, 0.42, 0.4], 9)
    torus(bm, 0.5, 0.12, 10, 5, 1.95)  # collerette
    fin("Toadstool__stem", bm, CREAM, "plastic", True, 400)
    bm = new_bm()
    lathe(bm, cap_prof(2.2, 1.7, 2.3), 14)
    fin("Toadstool__cap", bm, RED, "plastic", True, 400)
    bm = new_bm()
    spots(bm, 2.2, 1.7, 2.3, 9, 0.3, 4)
    fin("Toadstool__spots", bm, WHITE, "plastic", True, 500)

    # champignon trampoline : pied trapu, large chapeau plat (rayon 3, dessus à 2,2), origine au pied
    bm = new_bm()
    pipe(bm, [(0, 0, 0), (0, 0, 0.6), (0, 0, 1.6)], [0.95, 0.7, 0.62], 9)
    fin("Trampoline__stem", bm, CREAM, "plastic", True, 300)
    bm = new_bm()
    lathe(bm, [(0.5, 1.6), (2.75, 1.42), (3.0, 1.55), (2.95, 1.85), (2.3, 2.12), (1.2, 2.22), (0.001, 2.2)], 16)
    fin("Trampoline__cap", bm, (0.95, 0.42, 0.62), "plastic", True, 400)
    bm = new_bm()
    lathe(bm, [(0.5, 1.56), (0.5, 1.48), (2.7, 1.34), (2.8, 1.42), (0.6, 1.6)], 16)
    fin("Trampoline__gills", bm, PINK, "neon", True, 300)
    bm = new_bm()
    r_ = random.Random(7)
    for i in range(7):
        a = 2 * math.pi * i / 7 + 0.3
        rr = 1.5 + 0.7 * (i % 2)
        ball(bm, (rr * math.cos(a), rr * math.sin(a), 2.14 - 0.1 * (i % 2)), 0.26 + 0.1 * r_.random(), 1, (1, 1, 0.35))
    fin("Trampoline__spots", bm, WHITE, "plastic", True, 400)

    # lumicape : champignon grêle bioluminescent (3,4 de haut), origine au pied
    bm = new_bm()
    pipe(bm, [(0, 0, 0), (0.12, 0, 0.9), (0.3, 0, 1.9), (0.22, 0, 2.7)], [0.2, 0.14, 0.11, 0.1], 7)
    fin("GlowCap__stem", bm, (0.72, 0.9, 0.86), "plastic", True, 200)
    bm = new_bm()
    v = geo(bm, lambda b: lathe(b, [(0.12, 0.14), (0.86, 0.0), (0.95, 0.08), (0.82, 0.42), (0.5, 0.78), (0.2, 0.94), (0.001, 1.0)], 10))
    xform(v, tr(0.22, 0, 2.45))
    fin("GlowCap__cap", bm, TEAL, "neon", True, 300)

    # champignon géant (14 de haut, chapeau rayon 6), origine au pied
    bm = new_bm()
    pipe(bm, [(0, 0, 0), (0.25, 0, 1.6), (0.7, 0, 5.0), (0.55, 0, 8.4), (0.1, 0, 10.6)], [2.0, 1.45, 1.1, 0.95, 0.9], 12)
    torus(bm, 1.25, 0.26, 12, 6, 8.2)
    fin("GiantShroom__stem", bm, CREAM, "plastic", True, 700)
    bm = new_bm()
    lathe(bm, cap_prof(6.0, 3.8, 10.2), 18)
    fin("GiantShroom__cap", bm, (0.42, 0.16, 0.6), "plastic", True, 600)
    bm = new_bm()
    gills(bm, 6.0, 3.8, 10.2, 18)
    fin("GiantShroom__gills", bm, TEAL, "neon", True, 300)
    bm = new_bm()
    spots(bm, 6.0, 3.8, 10.2, 11, 0.62, 11)
    fin("GiantShroom__spots", bm, (0.75, 1.0, 0.9), "neon", True, 600)

    # touffe de petits champignons (1,3 de haut)
    bm = new_bm()
    for (x, y, s, lean) in ((0, 0, 1.0, 0.0), (0.6, 0.3, 0.7, 0.25), (-0.55, 0.2, 0.8, -0.2), (0.2, -0.55, 0.55, 0.1), (-0.3, -0.5, 0.45, -0.3)):
        pipe(bm, [(x, y, 0), (x + lean * 0.3 * s, y, 0.9 * s)], [0.09 * s, 0.07 * s], 5)
        v = geo(bm, lambda b: lathe(b, [(0.1, 0.1), (0.42, 0.0), (0.44, 0.1), (0.3, 0.32), (0.001, 0.42)], 7))
        xform(v, tr(x + lean * 0.3 * s, y, 0.82 * s) @ sc(s))
    fin("ShroomTuft", bm, (0.95, 0.55, 0.2), "plastic", True, 700)

    # morille (6 de haut) : pied pâle, alvéoles lumineuses, résille sombre ; origine au pied
    bm = new_bm()
    pipe(bm, [(0, 0, 0), (0, 0, 0.8), (0.05, 0, 2.3)], [0.85, 0.6, 0.7], 9)
    fin("Morel__stem", bm, CREAM, "plastic", True, 300)

    def morel_r(t):
        return 1.5 * (math.sin(min(1.0, t * 1.15) * math.pi * 0.62) ** 0.8) * (1 - 0.92 * t ** 2.4) + 0.02

    bm = new_bm()
    lathe(bm, [(0.6, 2.2)] + [(morel_r(i / 10) * 0.9, 2.2 + 3.8 * i / 10) for i in range(1, 10)] + [(0.001, 6.0)], 10)
    fin("Morel__cells", bm, (1.0, 0.72, 0.25), "neon", True, 400)
    bm = new_bm()
    for k in range(7):  # méridiens ondulés
        a0 = 2 * math.pi * k / 7
        pts = []
        for i in range(11):
            t = i / 10
            a = a0 + 0.35 * math.sin(t * 9 + k)
            rr = morel_r(t) + 0.04
            pts.append((rr * math.cos(a), rr * math.sin(a), 2.2 + 3.8 * t))
        pipe(bm, pts, 0.11, 4)
    for j in range(1, 6):  # anneaux
        t = j / 6
        rr = morel_r(t) + 0.04
        v = geo(bm, lambda b: torus(b, rr, 0.1, 12, 4, 2.2 + 3.8 * t))
        for q in v:
            q.co.z += 0.14 * math.sin(math.atan2(q.co.y, q.co.x) * 3 + j)
    fin("Morel__ribs", bm, (0.36, 0.22, 0.12), "plastic", False, 1400)

    # chapeau seul (rayon unité, 0,75 de haut), origine au centre de sa base
    bm = new_bm()
    lathe(bm, cap_prof(1.0, 0.75, -0.08), 14)
    fin("CapDome__cap", bm, TEAL, "neon", True, 300)
    bm = new_bm()
    spots(bm, 1.0, 0.75, -0.08, 7, 0.13, 3)
    fin("CapDome__spots", bm, WHITE, "neon", True, 400)


def plants():
    # fougère : éventail de frondes (4 de large, 3 de haut)
    bm = new_bm()
    for k in range(7):
        a = 2 * math.pi * k / 7 + 0.2
        L = 2.3 + 0.5 * math.sin(k * 2.3)
        for side in (-1, 1):
            out = []
            for i in range(6):
                t = i / 5
                w = 0.42 * math.sin(t * math.pi) ** 0.7 * (1.1 - 0.4 * t)
                out.append((t * L, side * w))
            pts = [(0.0, 0.0)] + out[1:]
            v = geo(bm, lambda b: slab(b, [(p[0], p[1]) for p in ([(0.0, 0.0)] + out[1:-1] + [(L, 0.0)])], -0.02, 0.02))
            for q in v:
                t = q.co.x / L
                q.co.z += 2.6 * math.sin(t * math.pi * 0.62) - 0.5 * t * t
                q.co.x *= 0.72
            xform(v, rz(a))
    fin("Fern", bm, LEAF, "plastic", False, 900)

    # buisson (4,4 de large, 2,6 de haut)
    bm = new_bm()
    for (c, r) in (((0, 0, 1.2), 1.5), ((1.3, 0.2, 0.9), 1.1), ((-1.3, -0.1, 0.95), 1.15), ((0.4, -0.7, 0.7), 0.9), ((-0.5, 0.7, 0.75), 0.95)):
        blob(bm, c, r, 2, 0.85, 0.22, c[0] * 3.1 + 1)
    flat_base(bm, 0.0)
    fin("Bush", bm, LEAF_D, "plastic", True, 1800)

    # feuille seule (1,2 de long), à plat
    bm = new_bm()
    slab(bm, [(0, -0.6), (0.3, -0.3), (0.34, 0.1), (0.18, 0.45), (0, 0.62), (-0.18, 0.45), (-0.34, 0.1), (-0.3, -0.3)], -0.03, 0.03)
    fin("Leaf", bm, LEAF, "plastic", False, 60)

    # plaque de mousse (rayon unité, bosselée)
    bm = new_bm()
    disc(bm, 1.0, 0.0, 0.06, 20, wobble=0.3, seed=2.0)
    r_ = random.Random(5)
    for i in range(9):
        a = r_.uniform(0, 6.28)
        rr = r_.uniform(0.0, 0.7)
        ball(bm, (rr * math.cos(a), rr * math.sin(a), 0.03), r_.uniform(0.14, 0.26), 1, (1, 1, 0.5))
    fin("MossPatch", bm, MOSS, "fabric", True, 900)
    # motte de mousse (rayon unité) pour couvrir une roue
    bm = new_bm()
    blob(bm, (0, 0, 0), 1.0, 2, 1.0, 0.3, 3.0)
    for i in range(6):
        a = 2 * math.pi * i / 6
        blob(bm, (0.7 * math.cos(a), 0.25 * math.sin(a * 2), 0.7 * math.sin(a)), 0.42, 1, 1.0, 0.25, i * 1.0)
    fin("MossClump", bm, MOSS, "fabric", True, 900)

    # racine : sort du sol à l'origine, monte puis se recourbe vers l'avant (-Y) jusqu'à 6 en avant et 7,5 de haut
    bm = new_bm()
    pts, rad = [], []
    for i in range(12):
        t = i / 11
        y = -(0.6 * t + 5.6 * t ** 2.2) + 0.9 * math.sin(t * math.pi) * (1 - t)
        z = 7.6 * math.sin(t * math.pi * 0.5) ** 0.9
        pts.append((0.35 * math.sin(t * 7.0), y, z))
        rad.append(0.75 * (1 - t) ** 0.7 + 0.12)
    pipe(bm, pts, rad, 8, twist=0.2)
    for (i, sx) in ((3, 1), (5, -1), (7, 1), (9, -1)):  # radicelles
        p = Vector(pts[i])
        pipe(bm, [p, p + Vector((sx * 0.9, -0.3, 0.5)), p + Vector((sx * 1.5, -0.9, 0.3))], [rad[i] * 0.5, rad[i] * 0.32, 0.03], 5)
    fin("Root__wood", bm, (0.16, 0.42, 0.22), "wood", True, 900)
    bm = new_bm()
    for (i, sx) in ((4, -1), (6, 1), (8, -1), (10, 1), (11, -1)):
        p = Vector(pts[i])
        v = geo(bm, lambda b: slab(b, [(0, 0), (0.32, 0.3), (0.3, 0.75), (0, 1.15), (-0.3, 0.75), (-0.32, 0.3)], -0.03, 0.03))
        xform(v, tr(p.x + sx * 0.3, p.y, p.z + 0.1) @ rz(sx * 1.2) @ rx(0.9))
    fin("Root__leaf", bm, LIME, "neon", False, 200)
    # épine-racine qui perce le sol (3,2 de haut)
    bm = new_bm()
    pipe(bm, [(0, 0, 0), (0.25, 0, 1.0), (0.2, -0.3, 2.2), (-0.1, -0.7, 3.2)], [0.5, 0.36, 0.2, 0.02], 7)
    fin("RootSpike", bm, (0.16, 0.42, 0.22), "wood", True, 200)

    # guirlande : liane en chaînette (10 de long, flèche 2) et ses bulbes lumineux, origine au milieu des attaches
    bm = new_bm()
    gp = [(-5 + 10 * i / 16, 0, -2.0 * (1 - ((i - 8) / 8) ** 2)) for i in range(17)]
    pipe(bm, gp, 0.1, 5)
    fin("Garland__vine", bm, LEAF_D, "plastic", True, 300)
    bm = new_bm()
    for i in range(2, 16, 2):
        p = gp[i]
        ball(bm, (p[0], p[1], p[2] - 0.34), 0.26, 1, (1, 1, 1.3))
    fin("Garland__bulbs", bm, (1.0, 0.85, 0.4), "neon", True, 600)

    # souche (rayon 2,6, 2 de haut) : écorce et dessus clair
    bm = new_bm()
    lathe(bm, [(3.3, 0), (2.7, 0.5), (2.5, 1.9), (2.4, 2.0)], 12)
    for q in bm.verts:
        a = math.atan2(q.co.y, q.co.x)
        k = 1 + 0.1 * math.sin(a * 5 + q.co.z)
        q.co.x *= k
        q.co.y *= k
    fin("Stump__bark", bm, BARK, "wood", False, 300)
    bm = new_bm()
    disc(bm, 2.3, 1.96, 2.06, 12)
    fin("Stump__top", bm, (0.78, 0.62, 0.40), "wood", False, 100)

    # luciole : corps lumineux et deux ailes
    bm = new_bm()
    ball(bm, (0, 0.05, 0), 0.26, 1, (0.8, 1.25, 0.8))
    fin("Firefly__glow", bm, (0.85, 1.0, 0.3), "neon", True, 100)
    bm = new_bm()
    for sx in (-1, 1):
        v = geo(bm, lambda b: slab(b, [(0, 0), (0.42, 0.12), (0.5, 0.36), (0.3, 0.5), (0.05, 0.28)], -0.012, 0.012))
        xform(v, tr(0, -0.1, 0.12) @ Matrix.Scale(sx, 4, (1, 0, 0)) @ ry(-0.5))
    fin("Firefly__wings", bm, (0.85, 0.92, 1.0), "plastic", False, 60)


def flytrap():
    # tige de la plante carnivore : S depuis le sol jusqu'à la tête (0, -1,6, 6,2)
    bm = new_bm()
    pts = [(0, 0.6, 0), (0, 1.1, 1.4), (0, 0.9, 3.0), (0, 0.0, 4.6), (0, -0.9, 5.6), (0, -1.6, 6.2)]
    pipe(bm, pts, [0.75, 0.6, 0.5, 0.46, 0.44, 0.5], 9)
    for (i, sx) in ((1, 1), (2, -1), (3, 1)):  # épines
        p = Vector(pts[i])
        cone(bm, p, p + Vector((sx * 0.9, 0.3, 0.3)), 0.18, 5)
    fin("Flytrap__stalk", bm, (0.20, 0.50, 0.18), "plastic", True, 500)
    bm = new_bm()
    for k in range(5):
        a = 2 * math.pi * k / 5 + 0.4
        v = geo(bm, lambda b: slab(b, [(0, 0), (0.9, 0.7), (1.0, 2.2), (0, 3.6), (-1.0, 2.2), (-0.9, 0.7)], -0.05, 0.05))
        for q in v:
            q.co.z += 0.35 * q.co.y - 0.07 * q.co.y ** 2
        xform(v, tr(0, 0.6, 0.05) @ rz(a))
    fin("Flytrap__leaves", bm, LEAF_D, "plastic", False, 200)

    # mâchoire : demi-coque (charnière à l'origine, s'étend de 3,4 vers l'avant), dents sur le bord
    def shell(bm, k, zs):
        prof = []
        v = geo(bm, lambda b: ball(b, (0, 0, 0), 1.0, 2, (1.55 * k, 1.9 * k, zs)))
        for q in v:
            if q.co.z > 0:
                q.co.z = 0.0
            q.co.y -= 1.6 * k
        return v

    bm = new_bm()
    shell(bm, 1.0, 1.0)
    fin("FlytrapJaw__shell", bm, (0.42, 0.68, 0.16), "plastic", True, 400)
    bm = new_bm()
    v = shell(bm, 0.9, 0.55)
    xform(v, tr(0, -0.12, 0.06))
    fin("FlytrapJaw__inner", bm, (0.85, 0.12, 0.38), "plastic", True, 400)
    bm = new_bm()
    for i in range(13):
        a = math.pi * (0.06 + 0.88 * i / 12)
        x, y = 1.5 * math.cos(a), -1.6 - 1.84 * math.sin(a)
        cone(bm, (x, y, -0.1), (x * 0.95, y + 0.05 * math.sin(a), 0.85 + 0.2 * (i % 2)), 0.16, 5)
    fin("FlytrapJaw__teeth", bm, WHITE, "plastic", False, 300)

    # spore : boule à piquants (rayon 0,5)
    bm = new_bm()
    ball(bm, (0, 0, 0), 0.34, 1)
    g = bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1.0)
    dirs = [q.co.normalized().copy() for q in g["verts"]]
    bmesh.ops.delete(bm, geom=g["verts"], context="VERTS")
    for d in dirs[::2]:
        cone(bm, d * 0.26, d * 0.56, 0.09, 4)
    fin("Spore", bm, VIOLET, "neon", False, 400)
    # éclat de spores : couronne de bouffées (rayon unité)
    bm = new_bm()
    blob(bm, (0, 0, 0), 0.5, 1, 1.0, 0.25, 1.0)
    for i in range(8):
        a = 2 * math.pi * i / 8
        d = Vector((math.cos(a), 0.3 * math.sin(a * 3), math.sin(a)))
        blob(bm, d * 0.62, 0.3, 1, 1.0, 0.25, i * 2.0)
        ball(bm, d * 0.98, 0.1, 1)
    fin("SporeBurst", bm, PINK, "neon", True, 1100)


def viper():
    # anneau du serpent végétal : tronçon de 1 de long (axe Y), rayon 0,42, et ses feuilles-écailles
    bm = new_bm()
    v = geo(bm, lambda b: lathe(b, [(0.34, -0.56), (0.44, -0.2), (0.44, 0.2), (0.34, 0.56)], 9))
    xform(v, rx(math.pi / 2))
    fin("VineSeg__body", bm, (0.24, 0.56, 0.18), "plastic", True, 150)
    bm = new_bm()
    for sx in (-1, 1):
        v = geo(bm, lambda b: slab(b, [(0, 0), (0.2, 0.2), (0.16, 0.55), (0, 0.8), (-0.16, 0.55), (-0.2, 0.2)], -0.03, 0.03))
        xform(v, tr(sx * 0.3, 0.1, 0.3) @ ry(sx * 0.7) @ rx(0.9))
    cone(bm, (0, 0, 0.36), (0, 0.25, 0.75), 0.1, 4)
    fin("VineSeg__leaf", bm, LIME, "neon", False, 80)

    # tête de la vipère (2,4 de long, museau vers -Y), collerette de feuilles, yeux, crochets
    bm = new_bm()
    ball(bm, (0, -0.9, 0.05), 1.0, 2, (0.78, 1.35, 0.5))
    ball(bm, (0, 0.05, 0.0), 0.62, 2, (0.9, 1.0, 0.75))
    for sx in (-1, 1):
        ball(bm, (sx * 0.42, -0.75, 0.38), 0.3, 1)  # arcades
    fin("ViperHead__head", bm, (0.24, 0.56, 0.18), "plastic", True, 600)
    bm = new_bm()
    for sx in (-1, 1):
        ball(bm, (sx * 0.5, -0.9, 0.44), 0.17, 1)
    fin("ViperHead__eyes", bm, (1.0, 0.85, 0.1), "neon", True, 100)
    bm = new_bm()
    for sx in (-1, 1):
        cone(bm, (sx * 0.32, -1.9, -0.1), (sx * 0.3, -1.95, -0.85), 0.11, 5)
    pipe(bm, [(0, -2.1, -0.1), (0, -2.8, -0.2), (0.25, -3.2, -0.1)], [0.06, 0.05, 0.02], 4)
    pipe(bm, [(0, -2.8, -0.2), (-0.25, -3.2, -0.1)], [0.05, 0.02], 4)
    fin("ViperHead__fangs", bm, (0.75, 1.0, 0.2), "neon", False, 150)
    bm = new_bm()
    for k in range(7):
        a = math.pi * (-0.15 + 1.3 * k / 6)
        v = geo(bm, lambda b: slab(b, [(0, 0), (0.42, 0.4), (0.36, 1.1), (0, 1.6), (-0.36, 1.1), (-0.42, 0.4)], -0.04, 0.04))
        xform(v, tr(0, 0.25, 0) @ ry(a - math.pi / 2) @ rx(-0.5) @ tr(0, 0.0, 0.3) @ rx(math.pi / 2))
    fin("ViperHead__frill", bm, (0.55, 0.16, 0.6), "plastic", False, 200)


def earth_wall():
    # mur de terre entier (16 x 7,5 x 2,4), herbe au sommet, racines apparentes ; origine au sol, au centre
    def wall(bm, x0, x1, seed):
        n = max(2, int((x1 - x0) / 1.0))
        v = geo(bm, lambda b: add_box(b, x0, -1.2, 0.0, x1, 1.2, 7.0))
        bmesh.ops.subdivide_edges(bm, edges=list({e for q in v for e in q.link_edges}), cuts=3, use_grid_fill=True)
        for q in bm.verts:
            k = noise.noise(Vector((q.co.x * 0.35 + seed, q.co.y * 0.6, q.co.z * 0.4)))
            if q.co.z > 0.01:
                q.co.y += 0.45 * k * (1 if q.co.y > 0 else -1) + (0.25 if abs(q.co.y) > 1 else 0) * math.sin(q.co.x * 1.3 + q.co.z)
                if q.co.z > 6.9:
                    q.co.z += 0.6 * noise.noise(Vector((q.co.x * 0.5, seed, 0)))
            if q.co.x in (x0, x1):
                pass

    bm = new_bm()
    wall(bm, -8.0, 8.0, 1.0)
    fin("EarthWall__dirt", bm, DIRT, "sand", False, 700)

    def grass(bm, x0, x1):
        n = int((x1 - x0) / 0.8)
        for i in range(n + 1):
            x = x0 + (x1 - x0) * i / n
            for y in (-0.9, 0.0, 0.9):
                blob(bm, (x, y + 0.2 * math.sin(i * 2.0), 7.15 + 0.25 * math.sin(i * 1.3 + y)), 0.7, 1, 0.55, 0.25, i * 1.0 + y)

    bm = new_bm()
    grass(bm, -8.0, 8.0)
    fin("EarthWall__grass", bm, MOSS, "fabric", True, 6000)
    bm = new_bm()
    r_ = random.Random(21)
    for i in range(7):
        x = -6.5 + 13 * i / 6 + r_.uniform(-0.6, 0.6)
        z0 = r_.uniform(3.5, 6.2)
        pipe(bm, [(x, -1.25, z0), (x + r_.uniform(-0.5, 0.5), -1.75, z0 - 1.2), (x + r_.uniform(-0.8, 0.8), -1.45, z0 - 2.6), (x + r_.uniform(-0.4, 0.4), -1.3, z0 - 3.4)], [0.2, 0.16, 0.11, 0.03], 5)
    fin("EarthWall__roots", bm, (0.5, 0.36, 0.22), "wood", True, 400)

    # pan de mur qui reste après la percée (de x = -8 à -2,8) ; l'autre côté est le même, tourné de 180°
    bm = new_bm()
    wall(bm, -8.0, -2.8, 3.0)
    for q in bm.verts:  # bord déchiqueté côté trou
        if q.co.x > -3.4:
            q.co.x += 0.9 * noise.noise(Vector((q.co.z * 0.8, q.co.y, 4.0))) + 0.5 * (q.co.z / 7.0 - 0.5)
    fin("WallSide__dirt", bm, DIRT, "sand", False, 400)
    bm = new_bm()
    grass(bm, -8.0, -3.2)
    fin("WallSide__grass", bm, MOSS, "fabric", True, 2400)

    # mottes, bout de racine, truffe
    for i in range(2):
        bm = new_bm()
        stone(bm, (0, 0, 0), 0.6, 30.0 + i * 7, 1, (1.2 - 0.3 * i, 1.0, 0.8 + 0.2 * i), 0.36)
        fin("Clod_%d" % (i + 1), bm, DIRT, "sand", False, 100)
    bm = new_bm()
    pipe(bm, [(-0.7, 0, 0), (-0.2, 0.15, 0.1), (0.3, -0.1, -0.05), (0.7, 0.1, 0.12)], [0.12, 0.1, 0.08, 0.02], 5)
    pipe(bm, [(-0.2, 0.15, 0.1), (-0.1, 0.5, 0.3)], [0.06, 0.02], 4)
    fin("RootBit", bm, (0.5, 0.36, 0.22), "wood", True, 100)
    bm = new_bm()
    stone(bm, (0, 0, 0), 0.6, 50.0, 2, (1.0, 0.9, 0.85), 0.22)
    fin("Truffle", bm, (0.17, 0.12, 0.10), "rock", True, 400)


def mycelium():
    # filament de mycélium : arbre de filaments à plat, part de l'origine vers l'avant (-Y), 10 de long
    bm = new_bm()
    r_ = random.Random(14)

    def branch(p, ang, L, rad, depth):
        steps = 4
        pts = [p]
        a = ang
        for i in range(steps):
            a += r_.uniform(-0.3, 0.3)
            q = pts[-1] + Vector((math.sin(a), -math.cos(a), 0)) * (L / steps)
            pts.append(q)
        pipe(bm, pts, [rad * (1 - 0.12 * i) for i in range(steps + 1)], 4, cap=True)
        if depth > 0:
            for side in (-1, 1):
                branch(pts[-1], a + side * r_.uniform(0.3, 0.6), L * 0.72, rad * 0.62, depth - 1)
            if depth > 1:
                branch(pts[2], a + r_.choice((-1, 1)) * r_.uniform(0.7, 1.0), L * 0.5, rad * 0.5, depth - 2)

    branch(Vector((0, 0, 0.07)), 0.0, 3.6, 0.11, 3)
    fin("Mycelium", bm, (0.55, 1.0, 0.85), "neon", False, 1600)
    # nœud du réseau : petit bulbe aplati
    bm = new_bm()
    ball(bm, (0, 0, 0.1), 0.4, 1, (1, 1, 0.45))
    fin("MyceliumNode", bm, (0.8, 1.0, 0.9), "neon", True, 100)


def prisms():
    # prisme triangulaire (3 de long sur X, côté 2), origine au centre : corps et arêtes lumineuses
    tri = [(1.15 * math.cos(math.pi / 2 + 2 * math.pi * k / 3), 1.15 * math.sin(math.pi / 2 + 2 * math.pi * k / 3)) for k in range(3)]
    bm = new_bm()
    extrude_profile(bm, tri, -1.5, 1.5)
    fin("Prism__body", bm, (0.82, 0.92, 1.0), "ice", False, 20)
    bm = new_bm()
    for (y, z) in tri:
        tube(bm, (-1.5, y, z), (1.5, y, z), 0.05, 0.05, 4)
    for x in (-1.5, 1.5):
        for k in range(3):
            a, b = tri[k], tri[(k + 1) % 3]
            tube(bm, (x, a[0], a[1]), (x, b[0], b[1]), 0.05, 0.05, 4)
    fin("Prism__edges", bm, (1, 1, 1), "neon", False, 200)

    # éventail du spectre : six rayons qui partent de l'origine vers -X (droite de l'écran), 12 de long
    cols = (("r", (1.0, 0.18, 0.2)), ("o", (1.0, 0.5, 0.1)), ("y", (1.0, 0.9, 0.15)), ("g", (0.2, 0.9, 0.3)), ("b", (0.2, 0.5, 1.0)), ("v", (0.6, 0.25, 1.0)))
    for i, (nm, col) in enumerate(cols):
        a0 = math.radians(-13 + i * 4.4)
        a1 = a0 + math.radians(4.0)
        bm = new_bm()
        pts = [(0, 0), (-12 * math.cos(a0), 12 * math.sin(a0)), (-12 * math.cos(a1), 12 * math.sin(a1))]
        v = geo(bm, lambda b: slab(b, pts, -0.04, 0.04))
        xform(v, rx(math.pi / 2))
        fin("RainbowFan__" + nm, bm, col, "neon", False, 20)
    # arc-en-ciel : demi-cercle debout (rayon 8), six bandes ; origine au sol, au centre
    for i, (nm, col) in enumerate(cols):
        bm = new_bm()
        v = geo(bm, lambda b: torus(b, 8.0 - i * 0.42, 0.21, 28, 4, 0.0, 0.0, math.pi, 0.4))
        xform(v, rx(math.pi / 2))
        fin("RainbowArc__" + nm, bm, col, "neon", True, 300)
    # rai de lumière blanche : barre fine de 1 de long vers -X, origine au départ
    bm = new_bm()
    add_box(bm, -1.0, -0.06, -0.06, 0.0, 0.06, 0.06)
    fin("Beam", bm, (1, 1, 1), "neon", False, 20)


def volt():
    # plante électrique (5,4 de haut) : tige, bulbe lumineux, côtes
    bm = new_bm()
    pipe(bm, [(0, 0, 0), (0.1, 0, 1.2), (0.0, 0, 2.6), (0, 0, 3.6)], [0.6, 0.38, 0.3, 0.34], 8)
    for k in range(4):
        a = 2 * math.pi * k / 4 + 0.4
        v = geo(bm, lambda b: slab(b, [(0, 0), (0.5, 0.5), (0.4, 1.6), (0, 2.2), (-0.4, 1.6), (-0.5, 0.5)], -0.04, 0.04))
        for q in v:
            q.co.z += 0.5 * q.co.y - 0.1 * q.co.y ** 2
        xform(v, rz(a))
    fin("VoltPod__stem", bm, LEAF_D, "plastic", True, 500)
    bm = new_bm()
    ball(bm, (0, 0, 4.4), 0.9, 2, (1, 1, 1.15))
    fin("VoltPod__bulb", bm, LIME, "neon", True, 400)
    bm = new_bm()
    for k in range(6):
        a = 2 * math.pi * k / 6
        pts = [(1.0 * math.sin(t * math.pi) * math.cos(a) * 1.02, 1.0 * math.sin(t * math.pi) * math.sin(a) * 1.02, 4.4 - 1.12 * math.cos(t * math.pi)) for t in (0.0, 0.2, 0.4, 0.6, 0.8, 0.94)]
        pipe(bm, pts, [0.12, 0.1, 0.09, 0.08, 0.07, 0.03], 4)
    cone(bm, (0, 0, 5.2), (0, 0, 6.0), 0.12, 5)
    fin("VoltPod__ribs", bm, (0.12, 0.3, 0.2), "plastic", False, 400)

    # anneau électrique en zigzag (rayon unité), à plat
    bm = new_bm()
    n = 36
    pts = []
    for i in range(n + 1):
        a = 2 * math.pi * i / n
        rr = 1.0 + (0.07 if i % 2 == 0 else -0.07)
        pts.append((rr * math.cos(a), rr * math.sin(a), 0.03 * math.sin(i * 1.7)))
    pts[-1] = pts[0]
    pipe(bm, pts, 0.028, 4, cap=False)
    fin("VoltRing", bm, LIME, "neon", False, 400)


def palace():
    # arche de champignon : deux pieds penchés sous un seul chapeau (ouverture 7 x 8), origine au sol au centre
    bm = new_bm()
    for sx in (-1, 1):
        pipe(bm, [(sx * 4.4, 0, 0), (sx * 4.6, 0, 3.0), (sx * 3.9, 0, 6.5), (sx * 2.2, 0, 9.0), (0, 0, 9.8)], [1.2, 0.95, 0.85, 0.8, 0.85], 9)
    fin("ShroomArch__stem", bm, CREAM, "plastic", True, 500)
    bm = new_bm()
    v = geo(bm, lambda b: lathe(b, cap_prof(5.4, 3.0, 9.4), 16))
    for q in v:
        q.co.y *= 0.62
    fin("ShroomArch__cap", bm, (0.42, 0.16, 0.6), "plastic", True, 500)
    bm = new_bm()
    v = geo(bm, lambda b: gills(b, 5.4, 3.0, 9.4, 16))
    for q in v:
        q.co.y *= 0.62
    for sx in (-1, 1):
        for (x, z) in ((4.5, 3.0), (3.9, 6.3)):
            ball(bm, (sx * x, -0.85, z), 0.3, 1)
    fin("ShroomArch__glow", bm, TEAL, "neon", True, 500)

    # estrade : souche large (rayon 5, dessus à 2,2), consoles de champignons, dessous lumineux
    bm = new_bm()
    lathe(bm, [(5.9, 0), (5.2, 0.6), (5.0, 2.05), (4.85, 2.2)], 16)
    for q in bm.verts:
        a = math.atan2(q.co.y, q.co.x)
        k = 1 + 0.06 * math.sin(a * 7 + q.co.z)
        q.co.x *= k
        q.co.y *= k
    fin("Dais__wood", bm, BARK, "wood", False, 300)
    bm = new_bm()
    disc(bm, 4.75, 2.14, 2.26, 16)
    fin("Dais__top", bm, MOSS, "fabric", False, 100)
    bm = new_bm()
    for k in range(9):
        a = 2 * math.pi * k / 9
        zz = 0.6 + 1.0 * ((k * 0.37) % 1.0)
        v = geo(bm, lambda b: lathe(b, [(0.2, 0.0), (1.25, 0.05), (1.3, 0.2), (0.7, 0.42), (0.001, 0.45)], 8))
        for q in v:
            if q.co.x < 0:
                q.co.x *= 0.15
        xform(v, rz(a) @ tr(5.0, 0, zz))
    fin("Dais__shelf", bm, (0.95, 0.55, 0.2), "plastic", True, 900)
    bm = new_bm()
    v = geo(bm, lambda b: torus(b, 5.75, 0.12, 24, 4, 0.12))
    fin("Dais__glow", bm, TEAL, "neon", True, 300)

    # couronne des champignons (rayon 2) : bandeau, six pointes en chapeau, gemmes
    bm = new_bm()
    lathe(bm, [(1.9, 0.0), (2.05, 0.05), (2.05, 0.75), (1.9, 0.8), (1.82, 0.75), (1.82, 0.05)], 18)
    fin("ShroomCrown__band", bm, GOLD, "foil", True, 300)
    bm = new_bm()
    for k in range(6):
        a = 2 * math.pi * k / 6
        h = 1.5 if k % 2 == 0 else 1.0
        x, y = 1.95 * math.cos(a), 1.95 * math.sin(a)
        tube(bm, (x, y, 0.7), (x, y, 0.7 + h), 0.13, 0.1, 6)
        v = geo(bm, lambda b: lathe(b, cap_prof(0.5, 0.42, 0.0), 8))
        xform(v, tr(x, y, 0.6 + h))
    fin("ShroomCrown__caps", bm, PINK, "neon", True, 1200)
    bm = new_bm()
    for k in range(6):
        a = 2 * math.pi * (k + 0.5) / 6
        crystal(bm, (2.07 * math.cos(a), 2.07 * math.sin(a), 0.2), 0.45, 0.18, 6)
    fin("ShroomCrown__gems", bm, TEAL, "neon", False, 200)


def lumina():
    # champignon en constellation : silhouette debout (5 x 6,4) faite d'étoiles reliées ; origine au pied
    out = [(-0.5, 0.0), (-0.42, 1.6), (-0.6, 3.1), (-2.5, 3.2), (-2.3, 4.5), (-1.3, 5.7), (0.0, 6.3), (1.3, 5.7), (2.3, 4.5), (2.5, 3.2), (0.6, 3.1), (0.42, 1.6), (0.5, 0.0)]
    inner = [(-1.1, 4.4), (0.2, 5.2), (1.2, 4.2)]
    bm = new_bm()
    for (x, z) in out + inner:
        v = geo(bm, lambda b: slab(b, star(4, 0.26, 0.09), -0.04, 0.04))
        xform(v, tr(x, 0, z) @ rx(math.pi / 2))
    fin("StarShroom__stars", bm, (1.0, 0.95, 0.7), "neon", False, 600)
    bm = new_bm()
    for i in range(len(out) - 1):
        a, b_ = out[i], out[i + 1]
        tube(bm, (a[0], 0, a[1]), (b_[0], 0, b_[1]), 0.03, 0.03, 4)
    tube(bm, (out[2][0], 0, out[2][1]), (out[10][0], 0, out[10][1]), 0.03, 0.03, 4)
    fin("StarShroom__lines", bm, (0.55, 0.85, 1.0), "neon", False, 300)

    # tige de lumière : filament qui monte (4 de haut) et sa goutte
    bm = new_bm()
    pipe(bm, [(0, 0, 0), (0.08, 0, 1.3), (-0.05, 0, 2.7), (0, 0, 3.7)], [0.05, 0.04, 0.035, 0.03], 4)
    ball(bm, (0, 0, 3.9), 0.2, 1)
    fin("LightStalk", bm, (1.0, 0.9, 0.55), "neon", True, 200)


def build():
    mushrooms()
    plants()
    flytrap()
    viper()
    earth_wall()
    mycelium()
    prisms()
    volt()
    palace()
    lumina()
