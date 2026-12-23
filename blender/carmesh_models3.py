"""Throw the Car : voitures à part, hors collection (zone 0, jamais dans un lancer).

- olympe_v16 : l'hypercar de la boutique Robux, exposée dans la vitrine du garage en ville ;
- traineau_turbo : récompense du pass de combat, saison 1 « Grand Froid ».

Même pipeline et même style que carmesh_models.py. Designs originaux : aucune marque, aucun logo, aucune
calandre ni ligne reprise d'un constructeur (l'hypercar a sa « lance » dorée sur les flancs, ses trois griffes
de lumière et ses seize trompettes d'admission).

Usage : blender -b --python blender/carmesh.py -- --set=special [--render] [--only=a,b]
"""
import math

from mathutils import Vector

from carmesh import (Body, Car, chaikin, ellipse, rrect, stroke, torus, wheel)
from carmesh_models import (RX, RY, RZ, base_roles, grow, sports, steering)


def olympe_v16():
    c = Car("olympe_v16", "Olympe V16", "Divine", 0, 100, 1.0)
    base_roles(c, (18, 86, 236), rim=(36, 40, 56), rim_mat="M", caliper=(255, 186, 50), light=(222, 246, 255),
               dark=(13, 14, 21), metal=(204, 211, 226), glass=(20, 26, 44))
    c.role("accent", (12, 18, 50), "P")
    c.role("gold", (244, 188, 62), "M")
    c.role("glow", (70, 205, 255), "N")
    W, ride = 6.8, 0.36
    b, cab, P = sports(
        c, L=13.2, W=W, r=1.3, rr=1.44, tw=1.35, axles=(0.178, 0.79), ride=ride, nose=1.86, hood=2.3, cowl=0.3, belt=2.62,
        deck=0.8, tail=2.66, round_=0.8, crown=0.13, flare=0.4, fender_h=0.26, cab_t=(0.26, 0.4, 0.55, 0.92), roof=3.56,
        cab_w=(0.8, 0.56), cab_round=1.0, fastback=0.8, head=None, tail_light=None, grille=False, splitter=False, intake=False,
        diffuser=False, exhaust=None, wing=None, rim_style="mesh", spokes=9, roof_role="accent", plates=(False, False))
    y, zn, zt = b.y, P["nose"], P["tail"]
    front, back = (y(0) - 1, y(0.15)), (y(0.85), y(1) + 1)

    # --- avant : calandre en bouclier cerclée d'or, prises d'air à lame, trois griffes de lumière
    shield = [(-0.62, ride + 0.2), (0.62, ride + 0.2), (1.3, ride + 0.72), (0.86, ride + 1.1), (-0.86, ride + 1.1), (-1.3, ride + 0.72)]
    shield = chaikin(shield, 1)
    b.patch(grow(shield, 0.1), "xz", *front, "gold", lift=0.02, th=0.06)
    b.patch(shield, "xz", *front, "dark", lift=0.045, th=0.05)
    b.patch([rrect(k * 0.27, ride + 0.67, 0.05, 0.78 - abs(k) * 0.12, 0.02) for k in range(-3, 4)], "xz", *front, "metal", lift=0.075, th=0.03)
    lip = chaikin([(-2.95, y(0) + 0.75), (-2.62, y(0) - 0.02), (-1.2, y(0) - 0.2), (1.2, y(0) - 0.2), (2.62, y(0) - 0.02), (2.95, y(0) + 0.75)], 1)
    c.prism(lip, "xy", ride - 0.02, ride + 0.09, "dark", bevel=0.03)
    # écusson en forme de crochet, au-dessus de la calandre
    hook = [(0.0, zn + 0.1), (0.0, zn - 0.1), (0.05, zn - 0.2), (0.16, zn - 0.23), (0.25, zn - 0.16), (0.24, zn - 0.05)]
    b.patch(ellipse(0.08, zn - 0.05, 0.36, 0.25, 20), "xz", *front, "accent", lift=0.02, th=0.04)
    b.patch(stroke(hook, 0.08), "xz", *front, "gold", lift=0.05, th=0.04)
    duct = chaikin([(1.72, ride + 0.24), (W / 2 - 0.3, ride + 0.3), (W / 2 - 0.34, ride + 0.98), (2.05, ride + 0.72)], 1)
    b.patch(duct, "xz", *front, "dark", lift=0.02, th=0.05, mirror=True)
    b.patch(stroke([(1.8, ride + 0.36), (W / 2 - 0.36, ride + 0.62)], 0.09), "xz", *front, "gold", lift=0.06, th=0.05, mirror=True)
    house = chaikin([(1.0, zn - 0.02), (1.35, zn + 0.44), (W / 2 - 0.2, zn + 0.78), (W / 2 - 0.22, zn + 0.1), (1.7, zn - 0.2)], 1)
    b.patch(house, "xz", *front, "dark", lift=0.018, th=0.05, mirror=True)
    claws = []
    for k in range(3):
        x0, z0 = 1.28 + 0.56 * k, zn - 0.02 + 0.09 * k
        claws.append([(x0, z0 - 0.05), (x0 + 0.17, z0 - 0.05), (x0 + 0.44, z0 + 0.4), (x0 + 0.31, z0 + 0.42)])
    b.patch(claws, "xz", *front, "light", lift=0.05, th=0.05, mirror=True)
    b.patch(stroke([(1.15, zn - 0.1), (1.75, zn - 0.17), (W / 2 - 0.28, zn + 0.05)], 0.07), "xz", *front, "glow", lift=0.05, th=0.04, mirror=True)

    # --- capot : bande bleu nuit qui s'élargit vers le pare-brise, filets dorés, deux ouïes
    band = [(-0.62, y(0.0) - 0.3), (0.62, y(0.0) - 0.3), (1.2, y(0.285)), (-1.2, y(0.285))]
    b.patch(band, "xy", zn - 0.15, 10, "accent", lift=0.012, th=0.04)
    b.patch(stroke([(0.66, y(0.0) - 0.3), (1.25, y(0.285))], 0.07), "xy", zn - 0.15, 10, "gold", lift=0.024, th=0.04, mirror=True)
    b.patch(chaikin([(1.45, y(0.15)), (1.95, y(0.17)), (1.85, y(0.235)), (1.5, y(0.24))], 1), "xy", 0, 10, "dark", lift=0.02, th=0.05, mirror=True)

    # --- deux tons : l'arrière passe au bleu nuit, la lance dorée fait la frontière
    cut = [(y(0.575), 4.2), (y(0.61), 3.1), (y(0.645), 2.62), (y(0.667), 2.28)]
    b.patch(cut + [(y(0.667), 0.1), (y(1) + 1, 0.1), (y(1) + 1, 4.2)], "yz", 0, W, "accent", lift=0.01, th=0.05, mirror=True)
    b.patch(stroke(cut, 0.11), "yz", 0, W, "gold", lift=0.035, th=0.05, mirror=True)

    # --- flancs : la lance dorée, fine à l'avant, qui s'ouvre en grande prise d'air devant la roue arrière
    up = [(y(0.318), 1.8), (y(0.42), 1.9), (y(0.53), 2.06), (y(0.62), 2.24), (y(0.667), 2.28)]
    low = [(y(0.667), 0.98), (y(0.6), 1.05), (y(0.5), 1.32), (y(0.4), 1.6)]
    lance = up + low
    b.patch(lance, "yz", 0, W, "accent", lift=0.014, th=0.05, mirror=True)
    b.patch(stroke(up, 0.1), "yz", 0, W, "gold", lift=0.035, th=0.05, mirror=True)
    b.patch(stroke([(y(0.318), 1.79)] + list(reversed(low)), 0.08), "yz", 0, W, "gold", lift=0.035, th=0.05, mirror=True)
    gill = [(y(0.575), 2.08), (y(0.66), 2.2), (y(0.66), 1.04), (y(0.6), 1.12)]
    b.patch(gill, "yz", 0, W, "dark", lift=0.03, th=0.05, mirror=True)
    b.patch([stroke([(y(0.592), 1.32 + 0.28 * k), (y(0.655), 1.44 + 0.28 * k)], 0.09) for k in range(3)], "yz", 0, W, "gold", lift=0.065, th=0.06, mirror=True)
    # bas de caisse : jupe et filet lumineux
    y0, y1, xs = y(0.178) + 1.75, y(0.79) - 1.9, b.hw(0.5)
    c.box((xs - 0.05, (y0 + y1) / 2, ride + 0.02), (0.34, y1 - y0, 0.16), "accent", bevel=0.05, mirror=True)
    c.box((xs + 0.135, (y0 + y1) / 2, ride + 0.05), (0.06, y1 - y0 - 0.2, 0.07), "glow", bevel=0.02, seg=1, mirror=True)

    # --- toit et moteur : verrière double, arête dorée, seize trompettes d'admission
    cab.patch([rrect(sd * 0.68, y(0.475), 0.86, 1.5, 0.3) for sd in (1, -1)], "xy", 2.6, 10, "glass", lift=0.014, th=0.04)
    spine = []
    for k in range(9):
        t = 0.5 + 0.05 * k
        loc, _ = cab.hit((0, y(t), 30), (0, 0, -1))
        spine.append((y(t), (loc.z if loc else zt)))
    fin = [(yy, z + 0.03 + 0.2 * math.sin(math.pi * min(1, (i + 0.3) / 7))) for i, (yy, z) in enumerate(spine)]
    c.prism(fin + [(yy, z - 0.12) for yy, z in reversed(spine)], "yz", -0.07, 0.07, "accent", bevel=0.02)
    c.tube([(0, yy, z + 0.02) for yy, z in fin], 0.05, "gold", fillet=0.2, segs=8)
    for k in range(8):
        t = 0.625 + 0.031 * k
        for sd in (1, -1):
            loc, nor = cab.hit((sd * 0.5, y(t), 30), (0, 0, -1))
            if loc:
                R = nor.to_track_quat("Z", "Y").to_matrix()
                c.cyl(tuple(loc + nor * 0.09), 0.1, 0.24, "gold", "Z", 12, 0.0, r2=0.16, R=R)
                c.cyl(tuple(loc + nor * 0.212), 0.115, 0.02, "dark", "Z", 12, 0.0, R=R)
    for k in range(4):  # ailettes de refroidissement de part et d'autre
        t = 0.66 + 0.055 * k
        for sd in (1, -1):
            loc, nor = cab.hit((sd * 1.12, y(t), 30), (0, 0, -1))
            if loc:
                R = nor.to_track_quat("Z", "Y").to_matrix()
                c.box(tuple(loc + nor * 0.05), (0.62, 0.1, 0.12), "dark", R=R, bevel=0.03, seg=1)

    # --- arrière : vague de feu d'un bord à l'autre, grille, quatre sorties au centre, diffuseur
    wave = [(-W / 2 + 0.34, zt + 0.12), (-2.1, zt - 0.12), (-1.0, zt - 0.3), (0, zt - 0.36), (1.0, zt - 0.3), (2.1, zt - 0.12), (W / 2 - 0.34, zt + 0.12)]
    b.patch(stroke(wave, 0.4), "xz", *back, "dark", lift=0.018, th=0.05)
    b.patch(stroke(wave, 0.17), "xz", *back, "tail", lift=0.05, th=0.05)
    mesh_ = chaikin([(-2.5, zt - 0.62), (2.5, zt - 0.62), (2.1, ride + 0.62), (-2.1, ride + 0.62)], 1)
    b.patch(mesh_, "xz", *back, "dark", lift=0.018, th=0.05)
    b.patch([rrect(sd * 1.72, zt - 0.8 - 0.24 * k, 0.95, 0.07, 0.03) for sd in (1, -1) for k in range(3)], "xz", *back, "metal", lift=0.05, th=0.04)
    yr = y(1.0)
    c.prism(rrect(0, ride + 0.98, 1.34, 0.86, 0.3), "xz", yr - 0.3, yr + 0.16, "gold", bevel=0.05)
    c.prism(rrect(0, ride + 0.98, 1.16, 0.68, 0.24), "xz", yr - 0.2, yr + 0.18, "dark", bevel=0.02)
    for sx in (-0.29, 0.29):
        for dz in (-0.16, 0.16):
            c.cyl((sx, yr + 0.18, ride + 0.98 + dz), 0.15, 0.4, "metal", "Y", 16, 0.03)
            c.cyl((sx, yr + 0.385, ride + 0.98 + dz), 0.105, 0.02, "dark", "Y", 16, 0.0)
        c.emit("exhaust", (sx, yr + 0.5, ride + 0.98), (0, 1, 0.1), size=0.55)
    c.box((0, y(0.97), ride + 0.2), (W * 0.74, 0.8, 0.34), "dark", bevel=0.1)
    for k in range(-3, 4):
        c.box((k * 0.68, yr - 0.04, ride + 0.2), (0.07, 0.62, 0.42), "accent", bevel=0.02, seg=1)
    c.box((0, yr + 0.02, ride + 0.05), (W * 0.5, 0.05, 0.05), "glow", bevel=0.0)

    # --- aileron actif, large et bas, deux montants chromés
    c.wing(y(0.95), zt + 0.66, W * 0.86, 1.35, "paint", th=0.3, plate_role="gold", plate_h=0.45, posts_role="metal", post_h=0.8)

    # --- roues : jonc et écrou central dorés
    for (x, yy, z, r, w) in list(c.wheels):
        sd = 1 if x > 0 else -1
        rim_r, face = r * 0.7, x + sd * (w / 2 - 0.02)
        ring = [(rim_r * 0.93, 0.05), (rim_r * 1.0, 0.05), (rim_r * 1.0, 0.0), (rim_r * 0.93, 0.0), (rim_r * 0.93, 0.05)]
        c.lathe([(a, q * sd) for (a, q) in ring], (face, yy, z), "gold", segs=28)
        c.cyl((face + sd * 0.12, yy, z), rim_r * 0.2, 0.1, "gold", "X", 8, 0.03)
    b.cleanup()
    cab.cleanup()
    return c


def traineau_turbo():
    c = Car("traineau_turbo", "Traîneau Turbo", "Divine", 0, 100, 1.0)
    base_roles(c, (206, 26, 44), rim=(246, 248, 255), rim_mat="P", caliper=(244, 188, 62), light=(255, 246, 206), dark=(34, 24, 30))
    for name, rgb, mat in (("gold", (244, 188, 62), "M"), ("fur", (250, 251, 255), "K"), ("velvet", (150, 14, 36), "K"), ("nose", (255, 40, 40), "N"),
                           ("antler", (156, 104, 60), "K"), ("sack", (34, 116, 66), "K"), ("giftA", (60, 140, 255), "P"), ("giftB", (255, 214, 60), "P"),
                           ("bulbA", (90, 255, 130), "N"), ("bulbB", (255, 220, 80), "N"), ("glow", (110, 225, 255), "N")):
        c.role(name, rgb, mat)

    # --- caisse : flancs de traîneau en volute, nez fermé, plancher
    side = [(-4.6, 0.95), (4.6, 0.95), (5.7, 1.5), (6.3, 3.0), (6.75, 4.5), (6.1, 4.7), (5.2, 3.95), (3.4, 3.55), (1.4, 2.6), (-0.9, 2.4), (-2.3, 2.95),
            (-3.6, 3.6), (-4.9, 3.65), (-5.75, 3.0), (-5.75, 1.9), (-5.3, 1.2)]
    side = chaikin(side, 2)
    c.prism(side, "yz", 1.72, 2.12, "paint", bevel=0.13, seg=3, mirror=True)
    c.box((0, 0.3, 1.2), (3.6, 9.4, 0.5), "dark", bevel=0.1)
    nose = chaikin([(-5.62, 1.25), (-5.7, 2.7), (-4.95, 3.42), (-3.6, 3.4), (-2.5, 2.9), (-2.3, 1.25)], 2)
    c.prism(nose, "yz", -1.75, 1.75, "paint", bevel=0.1)
    tailp = chaikin([(4.3, 1.1), (5.6, 1.5), (6.15, 3.0), (6.4, 4.1), (5.7, 4.1), (4.4, 2.6)], 1)
    c.prism(tailp, "yz", -1.75, 1.75, "paint", bevel=0.08)
    # filet doré sur l'arête, enroulé en volute aux deux bouts
    edge = [(-5.1, 2.5), (-4.75, 2.85), (-5.0, 3.2), (-5.5, 3.05), (-5.72, 2.75)]
    top = [(-5.66, 3.15), (-4.95, 3.68), (-3.7, 3.62), (-2.35, 3.0), (-0.9, 2.46), (1.4, 2.64), (3.3, 3.56), (5.1, 3.98), (6.0, 4.66), (6.7, 4.86), (7.1, 4.5), (6.95, 4.1), (6.6, 4.15)]
    c.tube([(1.92, u, v) for u, v in top], 0.12, "gold", fillet=0.6, segs=10, mirror=True)
    c.tube([(2.18, u, v) for u, v in edge], 0.07, "gold", fillet=0.2, segs=8, mirror=True)
    # arabesque dorée et médaillon étoilé sur les flancs
    c.tube([(2.14, -2.2, 1.95), (2.14, -1.0, 1.45), (2.14, 0.9, 1.45), (2.14, 2.2, 2.0), (2.14, 3.4, 2.75), (2.14, 4.6, 2.9)], 0.065, "gold", fillet=0.6, segs=8, mirror=True)
    star = []
    for k in range(10):
        a, rr = math.pi / 2 + k * math.pi / 5, 0.42 if k % 2 == 0 else 0.18
        star.append((0.0 + rr * math.cos(a), 1.95 + rr * math.sin(a)))
    c.prism(star, "yz", 2.08, 2.22, "gold", bevel=0.02, mirror=True)
    # guirlande : ampoules de couleur sous le filet
    bulbs = [(-3.2, 3.16), (-2.0, 2.62), (-0.7, 2.24), (0.7, 2.3), (2.0, 2.72), (3.2, 3.3), (4.4, 3.58), (5.4, 4.0)]
    for i, (u, v) in enumerate(bulbs):
        c.ball((2.2, u, v), 0.13, ("bulbA", "bulbB", "nose")[i % 3], segs=10, mirror=True)

    # --- tête de renne : gros phares, nez rouge, calandre dorée, bois
    for sd in (1, -1):
        c.cyl((sd * 1.05, -5.66, 2.3), 0.5, 0.3, "gold", "Y", 24, 0.08)
        c.cyl((sd * 1.05, -5.83, 2.3), 0.38, 0.1, "light", "Y", 24, 0.03)
        c.ball((sd * 0.98, -5.9, 2.36), (0.13, 0.05, 0.16), "dark", segs=12)
    c.ball((0, -5.95, 1.92), (0.36, 0.34, 0.34), "nose", segs=18)
    c.prism(rrect(0, 1.42, 1.5, 0.3, 0.14), "xz", -5.84, -5.4, "dark", bevel=0.04)
    for k in range(-2, 3):
        c.cyl((k * 0.29, -5.84, 1.42), 0.05, 0.3, "gold", "Z", 8, 0.0)
    for sd in (1, -1):
        c.tube([(sd * 0.75, -4.5, 3.4), (sd * 1.15, -4.55, 4.3), (sd * 1.75, -4.6, 5.0), (sd * 1.7, -4.55, 5.75)], 0.13, "antler", fillet=0.35, segs=10)
        c.tube([(sd * 1.0, -4.52, 4.0), (sd * 0.6, -4.8, 4.75)], 0.1, "antler", segs=8)
        c.tube([(sd * 1.5, -4.58, 4.72), (sd * 2.35, -4.7, 5.15), (sd * 2.5, -4.7, 5.6)], 0.1, "antler", fillet=0.25, segs=8)
    c.box((0, -5.2, 1.0), (3.9, 0.9, 0.22), "gold", bevel=0.08)

    # --- poste de pilotage : pare-brise, banquette de velours bordée de fourrure
    c.box((0, -2.2, 3.35), (3.1, 0.1, 1.15), "glass", R=RX(-24), bevel=0.04, seg=1)
    c.tube([(1.62, -2.42, 2.8), (1.62, -1.94, 3.92), (-1.62, -1.94, 3.92), (-1.62, -2.42, 2.8)], 0.08, "gold", fillet=0.25, segs=8)
    c.tube([(-1.6, -2.55, 3.0), (1.6, -2.55, 3.0)], 0.2, "fur", segs=12)
    steering(c, 0.75, -1.35, 2.7)
    c.box((0, 0.55, 1.95), (3.3, 1.8, 0.7), "velvet", bevel=0.22)
    c.box((0, 1.6, 2.9), (3.3, 0.5, 2.0), "velvet", R=RX(-10), bevel=0.2)
    c.tube([(-1.62, 1.8, 3.95), (1.62, 1.8, 3.95)], 0.27, "fur", segs=14)
    for k in (-1, 0, 1):
        c.ball((k * 0.95, 1.36, 3.0), 0.09, "gold", segs=8)

    # --- hotte de cadeaux qui ballotte
    with c.anim("sack", "wobble", (0, 3.6, 2.4), (1, 0.25, 0), amp=4, speed=2.6):
        c.ball((0, 3.7, 3.6), (1.5, 1.35, 1.5), "sack", segs=24)
        torus(c, (0, 3.75, 4.85), 0.62, 0.17, "gold", axis="Z", segs=20, rsegs=8)
        c.ball((0.35, 3.7, 5.05), (0.62, 0.5, 0.42), "sack", segs=16)
        c.box((-0.72, 3.45, 5.05), (0.95, 0.95, 0.85), "giftA", R=RZ(18) @ RX(12), bevel=0.06, seg=1)
        c.box((-0.72, 3.45, 5.05), (0.2, 0.99, 0.89), "giftB", R=RZ(18) @ RX(12), bevel=0.02, seg=1)
        c.box((0.95, 4.1, 5.0), (0.75, 0.75, 0.9), "giftB", R=RZ(-24) @ RY(14), bevel=0.06, seg=1)
        c.box((0.95, 4.1, 5.0), (0.79, 0.18, 0.94), "nose", R=RZ(-24) @ RY(14), bevel=0.02, seg=1)
        for sd in (1, -1):
            torus(c, (-0.72 + sd * 0.2, 3.38, 5.6), 0.17, 0.06, "giftB", axis="Y", segs=14, rsegs=6)

    # --- deux turbines à l'arrière
    for sd in (1, -1):
        prof = [(0.34, 0.75), (0.5, 0.7), (0.62, 0.3), (0.62, -0.5), (0.5, -0.8), (0.0, -0.95)]
        c.lathe(prof, (sd * 1.0, 6.45, 1.95), "metal", axis="Y", segs=24)
        torus(c, (sd * 1.0, 7.18, 1.95), 0.44, 0.08, "gold", axis="Y", segs=24, rsegs=8)
        c.cyl((sd * 1.0, 7.02, 1.95), 0.36, 0.12, "glow", "Y", 20, 0.0)
        c.emit("exhaust", (sd * 1.0, 7.35, 1.95), (0, 1, 0.05), size=0.9)
    c.emit("embers", (0, 7.3, 1.9), (0, 1, 0.2), size=0.22, color=(150, 230, 255))

    # --- patins dorés entre les roues, garde-boue, essieux
    c.tube([(2.75, -1.75, 1.25), (2.75, -2.05, 0.75), (2.75, -1.5, 0.42), (2.75, 1.5, 0.42), (2.75, 2.05, 0.75), (2.75, 1.75, 1.25)], 0.13, "gold", fillet=0.4, segs=10, mirror=True)
    for yy in (-1.0, 1.0):
        c.tube([(2.75, yy, 0.45), (2.05, yy, 1.15)], 0.08, "metal", segs=8, mirror=True)
    for yy, r in ((-3.75, 1.12), (3.75, 1.3)):
        with c.fixed():
            c.cyl((0, yy, r), 0.14, 4.6, "metal", "X", 12, 0.0)
            arc = []
            for k in range(13):
                a = math.radians(18 + 144 * k / 12)
                arc.append((yy - (r + 0.42) * math.cos(a), r + (r + 0.42) * math.sin(a)))
            inner = []
            for k in range(13):
                a = math.radians(162 - 144 * k / 12)
                inner.append((yy - (r + 0.2) * math.cos(a), r + (r + 0.2) * math.sin(a)))
            c.prism(arc + inner, "yz", 2.05, 3.42, "paint", bevel=0.06, mirror=True)
            c.tube([(3.42, u, v) for u, v in arc], 0.07, "gold", fillet=0.0, segs=8, mirror=True)
        for sx in (-1, 1):
            wheel(c, sx * 2.72, yy, r, 1.1, style="sport", spokes=6, hub="gold", caliper="caliper", glow="glow")
    return c


import carmesh_models4  # la première série (21 voitures, zone 0)
ALL = [olympe_v16, traineau_turbo] + carmesh_models4.ALL
