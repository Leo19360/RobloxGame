# Scènes signature - zone 8, Temple céleste : nuages, plume et ailes d'ange, char céleste et chevaux
# d'esprit, pégase, grand halo, rubans de vent et tornade, piliers célestes, œil cosmique et cercle de
# runes, trône divin, portes du ciel, trompette, île flottante et son temple.
# Les figures regardent vers -Y (devant) ; dans le jeu on les tourne de 180° pour faire face à la caméra.
import math, random
import bmesh
from mathutils import Vector, Matrix, noise
from scenekit import *
from scenekit_z6 import standing, bx, roughen, revolve, loft, band, fin
from scenekit_z7 import ribbon, circle, orient

MARBLE = (0.93, 0.91, 0.86)
MARBLE_D = (0.80, 0.78, 0.74)
GOLD = (1.0, 0.80, 0.30)
PALEGOLD = (1.0, 0.92, 0.62)
CLOUD = (0.97, 0.97, 1.0)
SKYB = (0.62, 0.84, 1.0)
SPIRIT = (0.55, 0.90, 1.0)
ROYAL = (0.20, 0.30, 0.78)
WHITE = (1.0, 1.0, 1.0)
BLACK = (0.04, 0.03, 0.08)
VIOLET = (0.58, 0.38, 1.0)
ROCK = (0.55, 0.50, 0.46)
GRASS = (0.46, 0.78, 0.40)
TAU = 2 * math.pi


def almond(w, h, n=16, k=1.0):
    """Contour d'amande (x, z) : deux arcs, largeur 2w, hauteur 2h."""
    top = [(-w + 2 * w * i / n, h * k * (1 - ((-w + 2 * w * i / n) / w) ** 2)) for i in range(n + 1)]
    bot = [(x, -z) for (x, z) in reversed(top[1:-1])]
    return top + bot


def feather_outline(l, w, notch=0):
    """Plume vue de face (x, z), de la base (0, 0) à la pointe (0, l) ; notch encoches sur le bord droit."""
    left = [(-w * 0.35, 0.0), (-w * 0.9, l * 0.25), (-w, l * 0.55), (-w * 0.7, l * 0.85), (0.0, l)]
    right = [(w * 0.55, l * 0.85), (w * 0.85, l * 0.6), (w * 0.95, l * 0.3), (w * 0.3, 0.0)]
    if notch:
        right = [(w * 0.55, l * 0.85), (w * 0.85, l * 0.62), (w * 0.55, l * 0.5), (w * 0.95, l * 0.32), (w * 0.3, 0.0)]
    return left + right


# ------------------------------------------------------------------ nuages
def clouds():
    # plateau de nuage rebondissant (≈5 de large), dessous aplati ; origine au sol sous le centre
    bm = new_bm()
    r_ = random.Random(81)
    for j in range(9):
        a = TAU * j / 9
        rr = 1.6 if j % 2 else 1.9
        blob(bm, (rr * math.cos(a), rr * math.sin(a), 0.75), r_.uniform(0.85, 1.1), 2, 0.75, 0.14, j * 1.7)
    blob(bm, (0, 0, 1.0), 1.5, 2, 0.8, 0.12, 4.2)
    for v in bm.verts:
        v.co.z = max(v.co.z, 0.25 + 0.05 * math.sin(v.co.x * 3))
    fin("CloudPad", bm, CLOUD, "plastic", True, 3000)

    # banc de nuages (≈16 de long, 3,5 de haut) : pour les sols et les fonds ; origine au sol au centre
    bm = new_bm()
    r_ = random.Random(82)
    for j in range(13):
        x = -7 + 14 * j / 12 + r_.uniform(-0.4, 0.4)
        y = r_.uniform(-1.2, 1.2)
        r = r_.uniform(1.3, 2.1) * (1.0 - 0.35 * abs(x) / 8)
        blob(bm, (x, y, r * 0.55), r, 2, 0.72, 0.15, j * 2.3)
    for v in bm.verts:
        v.co.z = max(v.co.z, 0.1)
    fin("CloudBank", bm, CLOUD, "plastic", True, 6000)


# ------------------------------------------------------------------ plume et aile
def feathers():
    # plume (≈2 de long) debout dans XZ, légèrement courbée, base à l'origine
    bm = new_bm()
    v = standing(bm, feather_outline(2.0, 0.42, 1), 0.025)
    for p in v:
        p.co.y += 0.12 * (p.co.z / 2.0) ** 2 - 0.06 * abs(p.co.x)
    pipe(bm, [(0, 0, -0.25), (0, 0.04, 1.0), (0, 0.12, 1.95)], [0.05, 0.035, 0.01], 5)
    fin("Plume", bm, WHITE, "plastic", False, 300)

    # aile d'ange (envergure 6,2), debout dans XZ, de l'origine (épaule) vers +X ; trois rangs de plumes
    bm = new_bm()
    rows = ((11, 2.9, 0.0, 0.42), (9, 1.9, 0.08, 0.36), (7, 1.1, 0.16, 0.3))
    for row, (n, ln, y0, w) in enumerate(rows):
        for k in range(n):
            t = (k + 0.5) / n
            x = 0.4 + 5.6 * t * (1 - 0.18 * row)
            top = 0.9 + 1.9 * math.sin(t * 2.3) - row * 0.18
            ang = -0.15 - 1.05 * t
            l = ln * (0.75 + 0.45 * math.sin(t * math.pi)) * (1.25 if row == 0 and k == n - 1 else 1)
            out = [(px, -pz) for (px, pz) in feather_outline(l, w)]
            standing(bm, out, 0.025, tr(x, y0 - row * 0.02, top) @ ry(-ang))
    pipe(bm, [(0, 0, 0), (1.3, 0, 1.5), (3.2, 0, 2.6), (6.0, 0, 2.1)], [0.3, 0.26, 0.18, 0.05], 6)
    fin("AngelWing", bm, WHITE, "plastic", False, 1600)


# ------------------------------------------------------------------ chevaux
def horse(bm, pose=0):
    """Cheval (≈7 de long, 5,3 de haut), face vers -Y, origine au sol sous le ventre.
    pose 0 : galop (jambes avant tendues) ; pose 1 : cabré au trot volant (jambes repliées)."""
    ball(bm, (0, 0, 2.65), 1.0, 2, (0.78, 1.85, 0.82))
    ball(bm, (0, -1.35, 2.8), 0.86, 2, (0.82, 1.0, 1.0))
    ball(bm, (0, 1.35, 2.72), 0.9, 2, (0.86, 1.0, 0.95))
    pipe(bm, [(0, -1.55, 3.1), (0, -2.0, 3.9), (0, -2.25, 4.5)], [0.58, 0.44, 0.33], 8)
    pipe(bm, [(0, -2.2, 4.62), (0, -2.75, 4.28), (0, -3.22, 3.86)], [0.37, 0.3, 0.22], 8)
    ball(bm, (0, -3.25, 3.82), 0.25, 1, (1.05, 1.1, 0.95))
    for sx in (-1, 1):
        cone(bm, (sx * 0.16, -2.12, 4.82), (sx * 0.2, -1.98, 5.32), 0.1, 4)
    if pose == 0:
        legs = [((0.42, -1.45, 2.2), (0.48, -2.3, 1.55), (0.5, -2.95, 0.85)),
                ((-0.42, -1.45, 2.2), (-0.48, -2.05, 1.3), (-0.5, -1.55, 0.85)),
                ((0.42, 1.45, 2.2), (0.48, 2.25, 1.4), (0.5, 3.05, 0.85)),
                ((-0.42, 1.45, 2.2), (-0.48, 1.65, 1.2), (-0.5, 1.15, 0.45))]
    else:
        legs = [((0.42, -1.45, 2.3), (0.48, -2.2, 2.0), (0.5, -2.1, 1.25)),
                ((-0.42, -1.45, 2.3), (-0.48, -2.35, 2.25), (-0.5, -2.35, 1.5)),
                ((0.42, 1.45, 2.2), (0.48, 1.75, 1.25), (0.5, 1.3, 0.55)),
                ((-0.42, 1.45, 2.2), (-0.48, 2.0, 1.35), (-0.5, 1.75, 0.6))]
    for a, b, c in legs:
        pipe(bm, [a, b, c], [0.3, 0.17, 0.13], 6)
    return legs


def horses():
    # cheval d'esprit (galop), lumineux : il tire le char
    bm = new_bm()
    legs = horse(bm, 0)
    for _, _, c in legs:
        ball(bm, (c[0], c[1], c[2] - 0.1), 0.18, 1)
    for k in range(7):
        t = k / 6
        standing(bm, [(-0.05, 0), (0.05, 0), (0.02, 0.6 - 0.2 * t), (-0.1, 0.45)], 0.04, tr(0, -1.6 - 0.65 * t, 3.5 + 1.1 * t) @ rx(0.9))
    pipe(bm, [(0, 1.95, 3.0), (0, 2.7, 3.25), (0, 3.4, 2.85), (0, 3.8, 2.2)], [0.22, 0.34, 0.28, 0.04], 6)
    fin("SpiritHorse", bm, SPIRIT, "neon", True, 3000)

    # pégase (pose cabrée) : corps blanc, crinière, queue et sabots d'or ; ailes : AngelWing aux épaules (±0,5, -0,9, 3,4)
    bm = new_bm()
    legs = horse(bm, 1)
    fin("Pegasus__body", bm, WHITE, "plastic", True, 3000)
    bm = new_bm()
    for _, _, c in legs:
        ball(bm, (c[0], c[1], c[2] - 0.1), 0.2, 1, (1, 1, 0.8))
    for k in range(8):
        t = k / 7
        standing(bm, [(-0.06, 0), (0.06, 0), (0.03, 0.75 - 0.25 * t), (-0.14, 0.55)], 0.05, tr(0, -1.55 - 0.68 * t, 3.45 + 1.15 * t) @ rx(0.95))
    standing(bm, [(-0.06, 0), (0.06, 0), (0.0, 0.7), (-0.25, 0.5)], 0.05, tr(0, -2.35, 4.8) @ rx(-0.5))
    pipe(bm, [(0, 1.95, 3.05), (0, 2.75, 3.4), (0, 3.55, 3.05), (0, 4.0, 2.3), (0, 4.1, 1.6)], [0.2, 0.36, 0.34, 0.2, 0.03], 7)
    fin("Pegasus__mane", bm, GOLD, "foil", True, 1400)


# ------------------------------------------------------------------ char céleste
def chariot():
    # char (≈3,4 de large, 5 de long timon compris), caisse d'or et ornements lumineux ; origine au sol au centre
    bm = new_bm()
    v = geo(bm, lambda b: lathe(b, [(0.001, 0.55), (1.0, 0.55), (1.3, 0.9), (1.42, 1.7), (1.55, 2.3), (1.42, 2.36), (1.22, 1.7), (1.1, 0.85), (0.001, 0.72)], 14))
    for p in v:
        p.co.y *= 0.82
        if p.co.y > 0.4:
            p.co.z -= 0.55 * (p.co.y - 0.4) * (p.co.z - 0.5) / 1.8
    for sx in (-1, 1):
        w = geo(bm, lambda b: torus(b, 1.0, 0.11, 20, 5))
        xform(w, tr(sx * 1.55, 0.25, 1.05) @ ry(math.pi / 2))
        for k in range(6):
            a = TAU * k / 6
            pipe(bm, [(sx * 1.55, 0.25, 1.05), (sx * 1.55, 0.25 + 0.95 * math.cos(a), 1.05 + 0.95 * math.sin(a))], 0.05, 4)
        ball(bm, (sx * 1.6, 0.25, 1.05), 0.2, 1)
    pipe(bm, [(-1.6, 0.25, 1.05), (1.6, 0.25, 1.05)], 0.07, 6)
    pipe(bm, [(0, -1.0, 0.9), (0, -2.6, 1.3), (0, -3.8, 1.8)], [0.09, 0.08, 0.07], 6)
    bx(bm, (0, -3.8, 1.8), (2.4, 0.16, 0.16), 0.03)
    fin("SkyChariot__body", bm, GOLD, "foil", False, 2600)
    bm = new_bm()
    v = geo(bm, lambda b: torus(b, 1.5, 0.07, 28, 5, 2.33))
    for p in v:
        p.co.y *= 0.82
    for sx in (-1, 1):
        w = geo(bm, lambda b: torus(b, 1.08, 0.05, 20, 4))
        xform(w, tr(sx * 1.57, 0.25, 1.05) @ ry(math.pi / 2))
        wing = [(0, 0), (0.9, 0.6), (1.6, 1.4), (1.2, 0.5), (1.7, 0.75), (1.1, 0.05), (1.4, 0.1), (0.6, -0.3)]
        standing(bm, wing, 0.04, tr(sx * 1.45, -0.3, 1.7) @ rz(math.pi / 2))
    fin("SkyChariot__trim", bm, PALEGOLD, "neon", False, 900)


# ------------------------------------------------------------------ halo
def halo():
    # grand halo (rayon 3), à plat : anneau d'or à rayons, cercle lumineux et losanges ; origine au centre
    bm = new_bm()
    revolve(bm, [(2.75, -0.16), (3.25, -0.16), (3.35, 0), (3.25, 0.16), (2.75, 0.16)], 32)
    for k in range(16):
        a = TAU * k / 16
        L = 1.0 if k % 2 == 0 else 0.55
        c, s = math.cos(a), math.sin(a)
        geo(bm, lambda b: slab(b, [(3.3, -0.16), (3.3 + L, 0), (3.3, 0.16)], -0.07, 0.07), rz(a))
    fin("GrandHalo__ring", bm, GOLD, "foil", False, 1400)
    bm = new_bm()
    torus(bm, 2.62, 0.08, 40, 5)
    torus(bm, 3.52, 0.05, 48, 4)
    for k in range(8):
        a = TAU * (k + 0.5) / 8
        geo(bm, lambda b: slab(b, [(0, -0.25), (0.18, 0), (0, 0.25), (-0.18, 0)], -0.08, 0.08), tr(3.0 * math.cos(a), 3.0 * math.sin(a), 0.12) @ rz(a))
    fin("GrandHalo__glow", bm, PALEGOLD, "neon", False, 1400)


# ------------------------------------------------------------------ vent
def wind():
    # rubans de vent (≈8 de haut) : trois spirales qui s'évasent ; origine au sol au centre
    bm = new_bm()
    for j in range(3):
        pts, rad = [], []
        for i in range(40):
            t = i / 39
            a = j * TAU / 3 + t * TAU * 2.4
            r = 1.2 + 2.2 * t
            pts.append((r * math.cos(a), r * math.sin(a), 0.2 + 7.8 * t))
            rad.append(0.03 + 0.14 * math.sin(math.pi * min(1, t * 1.2)))
        pipe(bm, pts, rad, 4)
    fin("WindRibbon", bm, SKYB, "neon", False, 1400)

    # tornade (9 de haut, 4 de rayon en haut), entonnoir à sillons ; origine au sol
    bm = new_bm()
    prof = [(0.001, 0), (0.55, 0), (1.0, 2.0), (1.7, 4.5), (2.8, 7.0), (4.0, 9.0), (3.75, 9.05), (2.55, 7.0), (1.45, 4.5), (0.8, 2.0), (0.001, 0.3)]
    v = geo(bm, lambda b: lathe(b, prof, 20))
    for p in v:
        a = math.atan2(p.co.y, p.co.x)
        r = math.hypot(p.co.x, p.co.y)
        if r > 0.01:
            k = 1 + 0.06 * math.sin(a * 5 + p.co.z * 1.3)
            off = 0.25 * math.sin(p.co.z * 0.7)
            p.co.x = p.co.x * k + off
            p.co.y = p.co.y * k
    fin("Tornado", bm, CLOUD, "plastic", True, 1200)


# ------------------------------------------------------------------ piliers célestes
def pillars():
    # pilier céleste (12 de haut) cannelé, socle et chapiteau d'or ; origine au sol
    bm = new_bm()
    bx(bm, (0, 0, 0.3), (2.6, 2.6, 0.6), 0.06)
    prof = [(0.92, 0.6), (0.92, 11.0)]
    v = geo(bm, lambda b: lathe(b, prof, 24))
    for p in v:
        a = math.atan2(p.co.y, p.co.x)
        k = 1 - 0.07 * (0.5 + 0.5 * math.cos(a * 12))
        p.co.x *= k
        p.co.y *= k
    bx(bm, (0, 0, 11.75), (2.5, 2.5, 0.5), 0.06)
    fin("SkyPillar__marble", bm, MARBLE, "rock", False, 1200)
    bm = new_bm()
    revolve(bm, [(0.95, 0.6), (1.15, 0.7), (1.15, 0.95), (0.95, 1.05)], 24)
    revolve(bm, [(0.95, 10.8), (1.2, 10.95), (1.35, 11.35), (1.2, 11.5), (0.9, 11.5)], 24)
    for sx in (-1, 1):
        v = geo(bm, lambda b: torus(b, 0.32, 0.1, 12, 5))
        xform(v, tr(sx * 1.05, 0, 11.3) @ rx(math.pi / 2))
    bx(bm, (0, 0, 12.1), (2.7, 2.7, 0.2), 0.04)
    fin("SkyPillar__gold", bm, GOLD, "foil", False, 1400)


# ------------------------------------------------------------------ œil cosmique et runes
def oracle():
    # œil cosmique (≈6 de large) debout dans XZ, regarde vers -Y ; origine au centre de l'œil
    bm = new_bm()
    ball(bm, (0, 0, 0), 2.0, 3, (1.4, 0.45, 0.78))
    fin("CosmicEye__white", bm, WHITE, "plastic", True, 1400)
    bm = new_bm()
    standing(bm, circle(1.05, 28), 0.04, tr(0, -0.95, 0))
    v = geo(bm, lambda b: torus(b, 1.05, 0.06, 28, 4))
    xform(v, tr(0, -0.98, 0) @ rx(math.pi / 2))
    fin("CosmicEye__iris", bm, VIOLET, "neon", False, 300)
    bm = new_bm()
    standing(bm, circle(0.45, 20), 0.04, tr(0, -1.02, 0))
    fin("CosmicEye__pupil", bm, BLACK, "plastic", False, 100)
    bm = new_bm()
    out = almond(3.15, 1.75, 16)
    inn = almond(2.8, 1.5, 16)
    v = geo(bm, lambda b: band(b, out, inn, -0.12, 0.12))
    xform(v, tr(0, -0.35, 0) @ rx(math.pi / 2))
    for k in range(18):
        a = TAU * k / 18
        L = 1.6 if k % 2 == 0 else 0.9
        r0 = 3.4
        c, s = math.cos(a), math.sin(a)
        p0 = (r0 * c * 1.0, r0 * s * 0.75)
        standing(bm, [(p0[0] - 0.14 * s, p0[1] + 0.14 * c), (p0[0] + L * c, p0[1] + L * s * 0.8), (p0[0] + 0.14 * s, p0[1] - 0.14 * c)], 0.04, tr(0, 0.25, 0))
    fin("CosmicEye__lids", bm, GOLD, "foil", False, 1400)

    # cercle de runes (rayon 4), à plat : anneaux et graduations d'or, runes lumineuses ; origine au centre
    bm = new_bm()
    revolve(bm, [(3.95, -0.06), (4.2, -0.06), (4.2, 0.06), (3.95, 0.06)], 40)
    revolve(bm, [(3.1, -0.05), (3.25, -0.05), (3.25, 0.05), (3.1, 0.05)], 36)
    for k in range(36):
        a = TAU * k / 36
        geo(bm, lambda b: bx(b, (0, 0, 0), (0.42, 0.06, 0.1)), tr(3.65 * math.cos(a), 3.65 * math.sin(a), 0) @ rz(a))
    fin("RuneCircle__ring", bm, GOLD, "foil", False, 1400)
    bm = new_bm()
    glyphs = (
        [(-0.25, -0.3), (0.25, -0.3), (0.0, 0.35)],
        [(0, -0.32), (0.3, 0), (0, 0.32), (-0.3, 0)],
        star(4, 0.34, 0.1),
        star(6, 0.32, 0.14),
        [(-0.3, -0.08), (0.3, -0.08), (0.3, 0.08), (-0.3, 0.08)],
        star(3, 0.34, 0.12),
    )
    for k in range(12):
        a = TAU * (k + 0.5) / 12
        geo(bm, lambda b: slab(b, glyphs[k % 6], -0.05, 0.05), tr(3.65 * math.cos(a), 3.65 * math.sin(a), 0.06) @ rz(a + math.pi / 2))
    torus(bm, 2.6, 0.04, 36, 4)
    fin("RuneCircle__runes", bm, SKYB, "neon", False, 900)


# ------------------------------------------------------------------ trône et portes
def throne():
    # trône divin (≈7 de large, 11 de haut), face vers -Y ; origine au sol au centre de la marche du bas
    bm = new_bm()
    bx(bm, (0, 0, 0.25), (7.4, 5.6, 0.5), 0.05)
    bx(bm, (0, 0.5, 0.75), (6.4, 4.4, 0.5), 0.05)
    bx(bm, (0, 0.9, 1.6), (4.6, 3.4, 1.2), 0.06)
    for sx in (-1, 1):
        bx(bm, (sx * 2.55, 0.9, 2.6), (0.7, 3.4, 2.2), 0.06)
    back = [(-2.4, 0), (2.4, 0), (2.4, 6.0), (1.6, 7.4), (0.0, 8.6), (-1.6, 7.4), (-2.4, 6.0)]
    standing(bm, back, 0.35, tr(0, 2.4, 2.2))
    fin("SkyThrone__marble", bm, MARBLE, "rock", False, 1600)
    bm = new_bm()
    o = [(-2.55, 0), (2.55, 0), (2.55, 6.1), (1.7, 7.55), (0.0, 8.8), (-1.7, 7.55), (-2.55, 6.1)]
    i_ = [(-2.25, 0.2), (2.25, 0.2), (2.25, 5.9), (1.5, 7.25), (0.0, 8.35), (-1.5, 7.25), (-2.25, 5.9)]
    v = geo(bm, lambda b: band(b, o, i_, -0.45, 0.45))
    xform(v, tr(0, 2.4, 2.2) @ rx(math.pi / 2))
    v = geo(bm, lambda b: torus(b, 1.5, 0.12, 28, 5))
    xform(v, tr(0, 1.75, 8.6) @ rx(math.pi / 2))
    for k in range(12):
        a = TAU * k / 12
        L = 1.4 if k % 2 == 0 else 0.8
        c, s = math.cos(a), math.sin(a)
        standing(bm, [(1.6 * c - 0.15 * s, 1.6 * s + 0.15 * c), ((1.6 + L) * c, (1.6 + L) * s), (1.6 * c + 0.15 * s, 1.6 * s - 0.15 * c)], 0.06, tr(0, 1.72, 8.6))
    for sx in (-1, 1):
        bx(bm, (sx * 2.55, 0.9, 3.78), (0.82, 3.5, 0.16), 0.03)
        ball(bm, (sx * 2.55, -0.75, 3.95), 0.36, 1)
        cone(bm, (sx * 2.55, 2.4, 8.2), (sx * 2.55, 2.4, 9.3), 0.28, 6)
    bx(bm, (0, -2.75, 0.52), (7.4, 0.12, 0.08), 0.0)
    fin("SkyThrone__gold", bm, GOLD, "foil", False, 2200)
    bm = new_bm()
    bx(bm, (0, 0.6, 2.35), (4.2, 3.0, 0.35), 0.12)
    standing(bm, [(-1.9, 0), (1.9, 0), (1.9, 4.8), (0, 5.6), (-1.9, 4.8)], 0.12, tr(0, 2.0, 2.6))
    fin("SkyThrone__cushion", bm, ROYAL, "fabric", False, 400)

    # portes du ciel (ouverture 8 de large, 11 de haut) : piliers et arc de marbre, liserés d'or ; origine au sol au centre
    bm = new_bm()
    for sx in (-1, 1):
        bx(bm, (sx * 5.0, 0, 6.0), (2.0, 2.0, 12.0), 0.05)
    outer = [(-6.0, 12.0)] + [(6.0 * math.cos(math.pi - math.pi * i / 16), 12.0 + 4.5 * math.sin(math.pi * i / 16)) for i in range(17)] + [(6.0, 12.0)]
    inner = [(-4.0, 12.0)] + [(4.0 * math.cos(math.pi - math.pi * i / 16), 12.0 + 3.2 * math.sin(math.pi * i / 16)) for i in range(17)] + [(4.0, 12.0)]
    o2 = outer[1:-1]
    i2 = inner[1:-1]
    ribbon(bm, [(x, z) for (x, z) in o2], [(x, z) for (x, z) in i2], 1.0, rx(math.pi / 2))
    fin("HeavenGate__arch", bm, MARBLE, "rock", False, 1400)
    bm = new_bm()
    for sx in (-1, 1):
        bx(bm, (sx * 5.0, 0, 0.3), (2.4, 2.4, 0.6), 0.05)
        bx(bm, (sx * 5.0, 0, 11.8), (2.4, 2.4, 0.4), 0.05)
        bx(bm, (sx * 4.0, -1.0, 6.0), (0.12, 0.1, 11.4), 0.0)
    mid = [(5.0 * math.cos(math.pi - math.pi * i / 16), 12.0 + 3.85 * math.sin(math.pi * i / 16)) for i in range(17)]
    pipe(bm, [(x, -1.05, z) for (x, z) in mid], 0.12, 5)
    cone(bm, (0, -0.6, 16.4), (0, -0.6, 18.2), 0.5, 6)
    fin("HeavenGate__gold", bm, GOLD, "foil", False, 1400)
    # battant (4 de large, 11 de haut, haut arrondi), relief en soleil ; origine à la charnière (bord gauche, au sol), s'étend vers +X
    bm = new_bm()
    door = [(0, 0), (4.0, 0), (4.0, 11.0), (3.4, 12.6), (2.2, 13.8), (0.0, 14.2)]
    standing(bm, door, 0.12)
    for k in range(12):
        L = 2.4 if k % 2 == 0 else 1.6
        standing(bm, [(-0.1, 0.75), (0.0, 0.75 + L), (0.1, 0.75)], 0.05, tr(2.0, -0.16, 7.0) @ ry(TAU * k / 12))
    v = geo(bm, lambda b: torus(b, 0.6, 0.1, 16, 4))
    xform(v, tr(2.0, -0.18, 7.0) @ rx(math.pi / 2))
    for z in (2.0, 4.2):
        bx(bm, (2.0, -0.16, z), (3.4, 0.08, 0.14), 0.0)
    bx(bm, (3.7, -0.22, 6.5), (0.18, 0.2, 1.0), 0.03)
    fin("GateDoor", bm, GOLD, "foil", False, 900)

    # trompette (4,2 de long) le long de -Y : embouchure à l'origine, pavillon devant
    bm = new_bm()
    pipe(bm, [(0, 0, 0), (0, -3.2, 0)], 0.07, 8)
    v = geo(bm, lambda b: lathe(b, [(0.07, 0), (0.12, 0.4), (0.3, 0.85), (0.62, 1.05), (0.55, 1.07), (0.25, 0.85), (0.001, 0.5)], 14))
    xform(v, tr(0, -3.1, 0) @ rx(math.pi / 2))
    ball(bm, (0, 0.05, 0), 0.11, 1)
    fin("Trumpet", bm, GOLD, "foil", False, 600)


# ------------------------------------------------------------------ île flottante
def isle():
    # île flottante (≈9 de large) : rocher en pointe dessous, herbe, petit temple rond à coupole d'or ; origine au centre du sol
    bm = new_bm()
    v = geo(bm, lambda b: lathe(b, [(4.4, 0), (4.0, -1.2), (2.8, -3.0), (1.2, -5.2), (0.001, -6.6)], 14))
    roughen(v, 0.35, 8.1, 0.7)
    fin("SkyIsle__rock", bm, ROCK, "rock", False, 900)
    bm = new_bm()
    v = geo(bm, lambda b: disc(b, 4.6, -0.15, 0.25, 22, 0, 0, 0.18, 2.0))
    fin("SkyIsle__grass", bm, GRASS, "plastic", False, 600)
    bm = new_bm()
    disc(bm, 2.6, 0.25, 0.7, 20)
    for k in range(8):
        a = TAU * k / 8
        geo(bm, lambda b: lathe(b, [(0.22, 0), (0.22, 3.2)], 8), tr(2.1 * math.cos(a), 2.1 * math.sin(a), 0.7))
    disc(bm, 2.6, 3.9, 4.3, 20)
    fin("SkyIsle__temple", bm, MARBLE, "rock", False, 1200)
    bm = new_bm()
    lathe(bm, [(2.3, 4.3), (2.1, 5.2), (1.5, 5.9), (0.7, 6.3), (0.001, 6.4)], 18)
    cone(bm, (0, 0, 6.3), (0, 0, 7.4), 0.16, 6)
    fin("SkyIsle__dome", bm, GOLD, "foil", True, 600)


def build():
    clouds()
    feathers()
    horses()
    chariot()
    halo()
    wind()
    pillars()
    oracle()
    throne()
    isle()
