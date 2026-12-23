"""Throw the Car : 80 nouvelles voitures, 10 par zone (même pipeline et même style que carmesh_models.py).

Chaque zone garde son thème (désert, glace, volcan, champignons, bonbons, ruines, nuit, ciel) et chaque
voiture part d'un gabarit existant (coupé, pick-up, SUV, buggy, monoplace, dragster) ou du kart ci-dessous,
avec des proportions et un décor qui lui sont propres. Designs originaux : aucune marque, aucun logo.

Usage : ~/bvenv/bin/python blender/carmesh.py --set=ext [--render] [--sheets] [--only=a,b]
"""
import math
import random

from mathutils import Vector

from carmesh import (BLACK, CHROME, GLASS, GOLD, WHITE, Car, chaikin, ellipse, rrect, stroke, torus, wheel)
from carmesh_models import (RX, RY, RZ, angel_wings, base_roles, blobs, buggy, candy_roles, crown, donut_wheel,
                            dragster, flames, formula, halo, lava_roles, look_R, orbit, pickup, seat, side_cracks,
                            sparkles, sports, sprinkles_on, steering, stone_wheel, suv)


# ------------------------------------------------------------------ petits outils de décor
def cone_to(c, p0, p1, r0, role, r1=0.02, segs=10):
    """Cône (ou cylindre si r1 = r0) de p0 à p1."""
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    c.cyl(tuple((p0 + p1) / 2), r0, d.length, role, "Z", segs, 0.0, r2=r1, R=look_R(d))


def dome(c, x, y, z, R, h, role, segs=20):
    """Demi-ellipsoïde posé à plat (chapeau de champignon, coupole, boule de glace)."""
    prof = [(0.0, h)]
    for k in range(1, 7):
        rho = R * k / 6
        prof.append((rho, h * math.sqrt(max(0.0, 1 - (rho / R) ** 2))))
    prof += [(R * 0.97, -0.06 * h), (0.0, -0.06 * h)]
    c.lathe(prof, (x, y, z), role, axis="Z", segs=segs)


def mushroom(c, x, y, z, s, cap, stem="cream", dots="white", n_dots=5, seed=1):
  # champignon qui se balance sur son pied
  with c.anim("shroom", "wobble", (x, y, z), (1, 0.3, 0), amp=7, speed=2.2, phase=(seed % 7) / 7):
    c.cyl((x, y, z + 0.45 * s), 0.22 * s, 0.9 * s, stem, "Z", 12, 0.05, r2=0.17 * s)
    dome(c, x, y, z + 0.85 * s, 0.75 * s, 0.55 * s, cap, segs=18)
    rng = random.Random(seed)
    for k in range(n_dots if dots else 0):
        a = 2 * math.pi * k / n_dots + rng.uniform(-0.3, 0.3)
        rho = 0.48 * s
        hz = 0.55 * s * math.sqrt(1 - (rho / (0.75 * s)) ** 2)
        c.ball((x + rho * math.cos(a), y + rho * math.sin(a), z + 0.85 * s + hz), (0.13 * s, 0.13 * s, 0.07 * s), dots, segs=8)
    if dots:
        c.ball((x, y, z + 0.85 * s + 0.55 * s), (0.14 * s, 0.14 * s, 0.07 * s), dots, segs=8)


def cactus(c, x, y, z, s, role, flower=None):
  with c.anim("cactus", "wobble", (x, y, z), (1, 0.2, 0), amp=5, speed=1.6, phase=(x % 1)):
    c.cyl((x, y, z + 1.0 * s), 0.3 * s, 2.0 * s, role, "Z", 12, 0.25 * s)
    c.ball((x, y, z + 2.0 * s), 0.3 * s, role, segs=12)
    for sd, h, ln in ((1, 0.9, 0.7), (-1, 1.25, 0.55)):
        c.tube([(x, y, z + h * s), (x + sd * 0.55 * s, y, z + h * s), (x + sd * 0.55 * s, y, z + (h + ln) * s)], 0.17 * s, role, fillet=0.2 * s)
        c.ball((x + sd * 0.55 * s, y, z + (h + ln) * s), 0.17 * s, role, segs=10)
    if flower:
        c.ball((x, y, z + 2.3 * s), (0.16 * s, 0.16 * s, 0.1 * s), flower, segs=10)


def palm(c, x, y, z, s, trunk, leaf):
  with c.anim("palm", "wobble", (x, y, z), (1, 0.4, 0), amp=5, speed=1.3):
    c.tube([(x, y, z), (x + 0.15 * s, y, z + 1.0 * s), (x + 0.05 * s, y, z + 2.0 * s)], 0.14 * s, trunk, fillet=0.5 * s)
    top = Vector((x + 0.05 * s, y, z + 2.0 * s))
    for k in range(6):
        a = 2 * math.pi * k / 6
        d = Vector((math.cos(a), math.sin(a), -0.35)).normalized()
        cen = top + d * 0.6 * s
        c.box(tuple(cen), (0.32 * s, 0.05 * s, 1.3 * s), leaf, R=look_R(d, up=(0, 0, 1)) @ RX(90), bevel=0.05, seg=1)
    c.ball(tuple(top), 0.2 * s, trunk, segs=10)


def crystal(c, x, y, z, s, role, tilt=(0, 0)):
    """Éclat de cristal : prisme hexagonal pointu."""
    R = RX(tilt[0]) @ RY(tilt[1])
    c.cyl((x, y, z + 0.5 * s), 0.25 * s, 1.0 * s, role, "Z", 6, 0.0, R=R)
    tip = Vector((x, y, z)) + (R @ Vector((0, 0, 1.0 * s)))
    c.cyl(tuple(tip + (R @ Vector((0, 0, 0.25 * s)))), 0.25 * s, 0.5 * s, role, "Z", 6, 0.0, r2=0.01, R=R)


def bolt(c, b, t0, z0, s, role, side=True):
    """Éclair stylisé (zigzag) sur le flanc."""
    pts = [(b.y(t0), z0 + 0.6 * s), (b.y(t0) + 0.9 * s, z0 + 0.15 * s), (b.y(t0) + 0.55 * s, z0 + 0.1 * s),
           (b.y(t0) + 1.5 * s, z0 - 0.55 * s), (b.y(t0) + 0.5 * s, z0 - 0.05 * s), (b.y(t0) + 0.85 * s, z0)]
    b.patch(pts, "yz", 0, 8, role, lift=0.014, th=0.03, mirror=side)


def star_patch(b, cx, cz, R, role, plane="yz", a0=0, a1=8, lift=0.014, mirror=True):
    pts = []
    for k in range(10):
        a = math.pi / 2 + k * math.pi / 5
        rr = R if k % 2 == 0 else R * 0.45
        pts.append((cx + rr * math.cos(a), cz + rr * math.sin(a)))
    b.patch(pts, plane, a0, a1, role, lift=lift, th=0.03, mirror=mirror)


def spiral(b, cy, cz, R, role, turns=1.6, w=0.12, lift=0.014, mirror=True):
    pts = []
    for k in range(40):
        u = k / 39
        a = u * turns * 2 * math.pi
        rr = R * (0.15 + 0.85 * u)
        pts.append((cy + rr * math.cos(a), cz + rr * math.sin(a) * 0.8))
    b.patch(stroke(pts, w), "yz", 0, 8, role, lift=lift, th=0.03, mirror=mirror)


def eyes(c, y0, z, x, r, white="white", pupil="dark", look=(0, -1)):
    """Gros yeux ronds sur la face avant."""
    for sd in (1, -1):
        c.ball((sd * x, y0, z), (r, r * 0.5, r), white, segs=14)
        c.ball((sd * x + look[0] * 0.1, y0 - r * 0.45, z), (r * 0.5, r * 0.15, r * 0.5), pupil, segs=12)


def kart(c, L=9.4, W=5.6, body="paint", trim="accent", seat_role="dark", rf=0.95, rr=1.1, tw=0.85,
         wheel_style="sport", wheels=True, engine="dark"):
    """Kart : plancher bas, nez arrondi, siège baquet, moteur à l'air (gabarit de Sugar Kart, sans bonbons)."""
    y = lambda t: -L / 2 + t * L
    wi = W / 2 - tw - 0.1
    floor = chaikin([(-wi, y(0.06)), (wi, y(0.06)), (wi + 0.3, y(0.3)), (wi + 0.3, y(0.85)), (wi, y(0.98)),
                     (-wi, y(0.98)), (-wi - 0.3, y(0.85)), (-wi - 0.3, y(0.3))], 2)
    c.prism(floor, "xy", 0.45, 0.9, body, bevel=0.16)
    nose = chaikin([(y(0.0) - 0.2, 0.5), (y(0.0) - 0.2, 1.05), (y(0.12), 1.4), (y(0.34), 1.45), (y(0.38), 0.6)], 2)
    c.prism(nose, "yz", -wi * 0.8, wi * 0.8, body, bevel=0.22)
    c.prism(chaikin([(y(0.0) - 0.15, 0.95), (y(0.12), 1.48), (y(0.3), 1.56), (y(0.3), 1.35), (y(0.1), 1.25)], 2),
            "yz", -wi * 0.75, wi * 0.75, trim, bevel=0.1)
    for sd in (1, -1):
        c.box((sd * (wi + 0.25), y(0.58), 0.85), (0.45, L * 0.38, 0.5), trim, bevel=0.15)
    c.box((0, y(0.56), 1.25), (1.5, 1.3, 0.4), seat_role, bevel=0.12)
    c.box((0, y(0.66), 1.95), (1.5, 0.38, 1.35), seat_role, R=RX(-14), bevel=0.12)
    steering(c, 0, y(0.38), 1.9)
    c.box((0, y(0.86), 1.2), (1.7, 1.1, 0.65), engine, bevel=0.18)
    c.tube([(0.45, y(0.9), 1.35), (0.55, y(0.99), 1.9)], 0.13, "metal", fillet=0.2)
    c.box((0, y(0.99), 0.9), (wi * 1.8, 0.3, 0.3), "tail", bevel=0.08)
    c.box((0, y(0.0) - 0.25, 0.55), (wi * 2.0, 0.35, 0.3), "dark", bevel=0.1)
    for sd in (1, -1):
        c.cyl((sd * wi * 0.55, y(0.02) - 0.1, 1.0), 0.18, 0.06, "light", "Y", 14, 0.0)
    if wheels:
        for t, rad in ((0.16, rf), (0.84, rr)):
            for sd in (1, -1):
                wheel(c, sd * (W / 2 - tw / 2), y(t), rad, tw, style=wheel_style, spokes=5, rim="rim", disc=None)
    return y, wi


def hatch(c, **kw):
    """Petite citadine bombée (gabarit coupé, porte-à-faux courts, toit haut)."""
    P = dict(L=10.4, W=5.9, r=1.15, axles=(0.17, 0.83), nose=1.7, hood=2.35, cowl=0.28, belt=2.55, deck=0.9, tail=2.9,
             round_=0.55, crown=0.06, cab_t=(0.27, 0.38, 0.78, 0.94), roof=4.3, cab_w=(0.84, 0.76), fastback=0.0,
             head="round", tail_light="round", wing=None, exhaust="twin", intake=False, diffuser=False, splitter=False)
    P.update(kw)
    return sports(c, **P)


def muscle(c, **kw):
    P = dict(L=13.6, W=6.2, r=1.25, rr=1.35, tw=1.25, axles=(0.2, 0.8), nose=1.8, hood=2.25, cowl=0.42, belt=2.4,
             deck=0.82, tail=2.35, round_=0.22, flare=0.32, cab_t=(0.42, 0.52, 0.68, 0.84), roof=3.55, cab_w=(0.8, 0.68),
             fastback=0.5, head="round", tail_light="bar", grille=True, splitter=False, intake=False, wing="duck",
             exhaust="twin", diffuser=False, rim_style="dish", spokes=5)
    P.update(kw)
    return sports(c, **P)


def supercar(c, **kw):
    P = dict(L=12.8, W=6.2, nose=1.35, hood=1.95, cowl=0.28, belt=2.3, tail=2.45, cab_t=(0.27, 0.4, 0.58, 0.86),
             roof=3.45, cab_w=(0.8, 0.58), fastback=0.6, head="angry", wing="gt", wing_h=1.0, wing_role="paint",
             exhaust="center", vents=True, spokes=6)
    P.update(kw)
    return sports(c, **P)


TRUCK = dict(L=14.2, W=6.6, r=1.55, tw=1.4, axles=(0.17, 0.79), ride=1.0, belt=3.35, roof=5.4, cab_t=(0.3, 0.38, 0.52, 0.6))
SUV = dict(L=13.4, W=6.6, r=1.5, tw=1.4, axles=(0.18, 0.8), ride=1.0, belt=3.2, roof=5.3, cab_t=(0.27, 0.36, 0.8, 0.92))


def truck_p(**kw):
    P = dict(TRUCK)
    P.update(kw)
    return P


def suv_p(**kw):
    P = dict(SUV)
    P.update(kw)
    return P


def roof_rack(c, y, t0, t1, z, half, role="dark"):
    for sd in (1, -1):
        c.tube([(sd * half, y(t0), z), (sd * half, y(t1), z)], 0.07, role)
    for k in range(4):
        tt = t0 + (t1 - t0) * (k + 0.5) / 4
        c.tube([(-half, y(tt), z), (half, y(tt), z)], 0.06, role)


def light_bar(c, y, t, z, n=4, span=3.2, role="light"):
    c.box((0, y(t), z), (span + 0.4, 0.4, 0.3), "dark", bevel=0.1)
    for k in range(n):
        x = -span / 2 + span * (k + 0.5) / n
        c.box((x, y(t), z + 0.32), (span / n * 0.8, 0.4, 0.42), "dark", bevel=0.12)
        c.cyl((x, y(t) - 0.22, z + 0.32), 0.16, 0.06, role, "Y", 14, 0.0)


# ================================================================== ZONE 1 : désert / canyon
def sand_scooter():
    c = Car("sand_scooter", "Sand Scooter", "Common", 1, 50, 1.0)
    base_roles(c, (236, 200, 120), rim=(90, 80, 70), rim_mat="P")
    c.role("spring", (60, 160, 220), "P")
    y, zf, wi, roof = buggy(c, L=9.8, W=6.0, r=1.4, tw=1.25, ride=0.95, cage="dark", wing=False, lights=2, spare=False)
    c.role("flag", (230, 70, 50), "P")
    c.tube([(wi * 0.8, y(0.92), zf + 1.2), (wi * 0.8, y(0.95), zf + 5.2)], 0.05, "dark")
    c.prism([(y(0.95), zf + 5.1), (y(0.95) + 1.3, zf + 4.8), (y(0.95), zf + 4.4)], "yz", wi * 0.8 - 0.03, wi * 0.8 + 0.03, "flag", bevel=0.01)
    return c


def cactus_cruiser():
    c = Car("cactus_cruiser", "Cactus Cruiser", "Common", 1, 50, 1.1)
    base_roles(c, (96, 168, 84), rim=(236, 220, 170), rim_mat="P")
    c.role("cactus", (60, 140, 70), "P")
    c.role("pot", (200, 110, 60), "P")
    c.role("flower", (255, 120, 170), "P")
    P = truck_p(L=13.6, belt=3.2, roof=5.2)
    b, cab = pickup(c, P)
    y = b.y
    c.box((0, y(0.8), P["belt"] - 0.1), (2.2, 2.2, 0.9), "pot", bevel=0.2)
    cactus(c, 0, y(0.8), P["belt"] + 0.3, 1.0, "cactus", flower="flower")
    cactus(c, 1.6, y(0.9), P["belt"] - 0.2, 0.55, "cactus")
    blobs(c, b, "pot", [(y(0.25), 1.8, 0.6, 0.25)], seed=201)
    return c


def mesa_wagon():
    c = Car("mesa_wagon", "Mesa Wagon", "Common", 1, 50, 1.0)
    base_roles(c, (196, 98, 60), rim=(220, 210, 190), rim_mat="P")
    c.role("cream", (240, 220, 180), "P")
    c.role("can", (60, 110, 70), "P")
    P = suv_p(L=13.0, belt=3.0, roof=5.0)
    b, cab = suv(c, P)
    y = b.y
    b.patch(rrect(0, 1.6, 40, 0.5, 0.1), "yz", 0, 8, "cream", lift=0.012, th=0.03, mirror=True)
    roof_rack(c, y, 0.4, 0.82, P["roof"] + 0.35, 2.3)
    for k, xx in enumerate((-1.2, 0.0, 1.2)):
        c.box((xx, y(0.62), P["roof"] + 0.85), (0.9, 0.6, 0.9), "can", bevel=0.12)
    return c


def tumbleweed_kart():
    c = Car("tumbleweed_kart", "Tumbleweed Kart", "Uncommon", 1, 50, 1.0)
    base_roles(c, (210, 160, 90), rim=(120, 90, 60), rim_mat="P")
    c.role("accent", (150, 96, 50), "P")
    c.role("weed", (170, 130, 70), "K")
    y, wi = kart(c, L=9.2, W=5.6, wheel_style="offroad")
    for k in range(7):
        M = RX(k * 26) @ RY(k * 41)
        torus(c, (0, y(0.88), 2.75), 0.85, 0.05, "weed", axis="Z", segs=24, rsegs=4, M=M)
    return c


def scorpion_rider():
    c = Car("scorpion_rider", "Scorpion Rider", "Uncommon", 1, 50, 1.1)
    base_roles(c, (34, 30, 30), rim=(240, 140, 40), rim_mat="P", caliper=(240, 140, 40))
    c.role("accent", (240, 140, 40), "P")
    b, cab, P = sports(c, L=12.2, W=6.0, head="angry", wing=None, exhaust="twin", stripes=[(0.0, 0.5)], stripe_role="accent")
    y = b.y
    pts = []
    for k in range(7):
        u = k / 6
        pts.append((0, y(0.97) + 0.2 + 0.6 * math.sin(u * 2.4), P["tail"] + 0.2 + 2.4 * math.sin(u * 1.5)))
    for k, p in enumerate(pts[:-1]):
        c.ball(p, 0.42 - 0.04 * k, "accent" if k % 2 else "paint", segs=12)
    tip = pts[-1]
    cone_to(c, tip, (0, tip[1] - 1.1, tip[2] - 0.5), 0.3, "accent")
    for sd in (1, -1):
        c.tube([(sd * 1.5, y(0.02), 1.0), (sd * 2.2, y(0.0) - 1.0, 1.1), (sd * 1.6, y(0.0) - 1.6, 1.15)], 0.16, "paint", fillet=0.4)
        c.ball((sd * 1.6, y(0.0) - 1.65, 1.15), (0.35, 0.45, 0.2), "accent", segs=10)
    return c


def oasis_rover():
    c = Car("oasis_rover", "Oasis Rover", "Uncommon", 1, 50, 1.0)
    base_roles(c, (40, 170, 170), rim=(240, 230, 200), rim_mat="P")
    c.role("sand", (236, 214, 160), "P")
    c.role("trunk", (140, 96, 56), "P")
    c.role("leaf", (70, 170, 70), "P")
    P = suv_p(L=12.6, roof=5.0, belt=3.0)
    b, cab = suv(c, P)
    y = b.y
    b.patch(rrect(0, 1.3, 40, 0.6, 0.1), "yz", 0, 8, "sand", lift=0.012, th=0.03, mirror=True)
    roof_rack(c, y, 0.4, 0.8, P["roof"] + 0.3, 2.2, role="trunk")
    palm(c, 0.6, y(0.65), P["roof"] + 0.35, 1.0, "trunk", "leaf")
    return c


def sunbaked_coupe():
    c = Car("sunbaked_coupe", "Sunbaked Coupe", "Rare", 1, 50, 1.0)
    base_roles(c, (250, 170, 60), rim=(250, 240, 220), rim_mat="P")
    c.role("s1", (240, 110, 40), "P")
    c.role("s2", (200, 60, 50), "P")
    b, cab, P = muscle(c, roof_role="s2")
    y = b.y
    for k, (role, z) in enumerate((("s1", 1.55), ("s2", 1.25))):
        b.patch(rrect(y(0.55), z, 40, 0.18, 0.06), "yz", 0, 8, role, lift=0.012 + 0.004 * k, th=0.03, mirror=True)
    b.patch(ellipse(y(0.62), 1.95, 0.55, 0.5, 20), "yz", 0, 8, "s1", lift=0.02, th=0.03, mirror=True)
    return c


def dust_devil():
    c = Car("dust_devil", "Dust Devil", "Rare", 1, 100, 1.05)
    base_roles(c, (222, 196, 150), rim=(60, 50, 44), rim_mat="P")
    c.role("swirl", (150, 104, 60), "P")
    c.role("flap", (160, 60, 40), "K")
    b, cab, P = sports(c, L=11.4, W=6.0, r=1.25, nose=1.75, hood=2.35, cowl=0.33, belt=2.55, tail=2.65, deck=0.86,
                       cab_t=(0.32, 0.43, 0.8, 0.93), roof=4.25, cab_w=(0.84, 0.72), fastback=0.1, round_=0.35,
                       head="angry", tail_light="twin", wing="gt", wing_h=0.6, wing_role="dark", exhaust="center",
                       intake=False, rim_style="offroad", spokes=6, ride=0.62)
    y = b.y
    spiral(b, y(0.5), 1.4, 1.0, "swirl")
    spiral(b, y(0.2), 1.25, 0.5, "swirl", turns=1.2)
    light_bar(c, y, 0.38, P["roof"] + 0.1, n=4, span=3.0)
    for t in (0.17, 0.81):
        c.box((2.6, y(t) + 1.5, 0.55), (0.9, 0.08, 0.8), "flap", bevel=0.04, mirror=True)
    return c


def sandstorm_raider():
    c = Car("sandstorm_raider", "Sandstorm Raider", "Epic", 1, 100, 1.1)
    base_roles(c, (180, 140, 90), rim=(40, 40, 44), rim_mat="P")
    c.role("accent", (60, 60, 66), "P")
    c.role("stripe", (220, 80, 40), "P")
    P = truck_p(L=15.0, W=7.2, r=1.8, tw=1.6, ride=1.4, belt=3.8, roof=5.9, cab_t=(0.3, 0.38, 0.55, 0.62), flare=0.45)
    b, cab = pickup(c, P)
    y = b.y
    b.patch(stroke([(y(0.05), 2.6), (y(0.6), 2.9), (y(0.95), 2.4)], 0.22), "yz", 0, 8, "stripe", lift=0.012, th=0.03, mirror=True)
    light_bar(c, y, 0.39, P["roof"] + 0.1, n=5, span=4.0)
    for sd in (1, -1):
        c.tube([(sd * 2.4, y(0.6), P["belt"] + 0.2), (sd * 2.2, y(0.7), P["belt"] + 2.0), (sd * 2.2, y(0.95), P["belt"] + 2.0)], 0.12, "accent", fillet=0.4)
    c.tube([(-2.2, y(0.7), P["belt"] + 2.0), (2.2, y(0.7), P["belt"] + 2.0)], 0.12, "accent")
    return c


def golden_mirage():
    c = Car("golden_mirage", "Golden Mirage", "Legendary", 1, 100, 1.1)
    base_roles(c, (236, 190, 80), rim=(255, 236, 170), rim_mat="M", caliper=(255, 120, 40))
    c.roles["paint"] = ((236, 190, 80), "M", 0, 0)
    c.role("haze", (255, 220, 150), "G", 0.55)
    c.role("glint", (255, 250, 220), "N")
    b, cab, P = supercar(c, wing="swan", wing_role="dark")
    y = b.y
    for k in range(3):
        c.prism(chaikin([(y(0.3 + 0.2 * k), 0.2), (y(0.42 + 0.2 * k), 0.2), (y(0.38 + 0.2 * k), 0.75), (y(0.34 + 0.2 * k), 0.75)], 1),
                "yz", 3.0, 3.08, "haze", bevel=0.01, mirror=True)
    sparkles(c, b, "glint", n=24, seed=211, size=(0.05, 0.1), targets=[b, cab])
    return c


# ================================================================== ZONE 2 : glace / neige
def snowball_buggy():
    c = Car("snowball_buggy", "Snowball Buggy", "Common", 2, 50, 1.0)
    base_roles(c, (240, 244, 250), rim=(60, 130, 210), rim_mat="P")
    c.role("cage", (60, 130, 210), "P")
    c.role("snow", (250, 252, 255), "K")
    y, zf, wi, roof = buggy(c, L=10.2, W=6.2, r=1.45, tw=1.3, ride=1.0, cage="cage", wing=False, lights=2, spare=False)
    c.ball((0, y(0.86), zf + 2.0), 0.95, "snow", segs=18)
    c.ball((0.7, y(0.8), zf + 1.5), 0.55, "snow", segs=14)
    return c


def penguin_puff():
    c = Car("penguin_puff", "Penguin Puff", "Common", 2, 50, 1.05)
    base_roles(c, (30, 32, 40), rim=(250, 250, 252), rim_mat="P")
    c.role("white", (250, 250, 252), "P")
    c.role("beak", (255, 160, 40), "P")
    b, cab, P = hatch(c, L=9.6, W=5.8, roof=4.4, roof_role="paint")
    y = b.y
    b.patch(ellipse(0, y(0.2), 1.6, 1.4, 20), "xy", 0, 12, "white", lift=0.012, th=0.03)
    b.patch(rrect(y(0.5), 1.3, 7.0, 0.9, 0.4), "yz", 0, 8, "white", lift=0.012, th=0.03, mirror=True)
    cone_to(c, (0, y(0.0) + 0.2, 1.3), (0, y(0.0) - 0.9, 1.25), 0.38, "beak")
    eyes(c, y(0.3), P["roof"] - 0.4, 0.9, 0.32, white="white", pupil="dark") if False else None
    for sd in (1, -1):
        c.box((sd * 3.05, y(0.55), 1.6), (0.18, 1.6, 0.7), "paint", R=RX(-20), bevel=0.08)
    return c


def sled_runner():
    c = Car("sled_runner", "Sled Runner", "Uncommon", 2, 50, 1.0)
    base_roles(c, (200, 40, 50), rim=(240, 240, 246), rim_mat="P")
    c.role("ski", (230, 232, 240), "M")
    c.role("wood", (170, 120, 70), "P")
    y, wi = kart(c, L=10.0, W=5.8, trim="wood")
    for sd in (1, -1):
        c.tube([(sd * 2.0, y(0.0) - 1.0, 0.9), (sd * 2.0, y(0.0) - 0.4, 0.25), (sd * 2.0, y(0.9), 0.25)], 0.1, "ski", fillet=0.6)
        for t in (0.2, 0.55, 0.85):
            c.tube([(sd * 2.0, y(t), 0.25), (sd * 1.6, y(t), 0.55)], 0.06, "ski")
    return c


def icicle_coupe():
    c = Car("icicle_coupe", "Icicle Coupe", "Uncommon", 2, 50, 1.0)
    base_roles(c, (170, 220, 245), rim=(240, 246, 252), rim_mat="P", caliper=(60, 160, 230))
    c.role("ice", (210, 240, 255), "I", 0.2)
    b, cab, P = sports(c, L=12.0, W=6.0, head="slit", wing="duck", exhaust="twin", spokes=6)
    y = b.y
    rng = random.Random(221)
    for k in range(9):
        x = -2.4 + 4.8 * k / 8
        ln = rng.uniform(0.35, 0.7)
        cone_to(c, (x, y(0.0) + 0.1, 0.75), (x, y(0.0) + 0.1, 0.75 - ln), 0.12, "ice", segs=6)
        cone_to(c, (x, y(1.0) - 0.1, 0.8), (x, y(1.0) - 0.1, 0.8 - ln * 0.8), 0.11, "ice", segs=6)
    return c


def yeti_hauler():
    c = Car("yeti_hauler", "Yeti Hauler", "Uncommon", 2, 50, 1.1)
    base_roles(c, (236, 240, 246), rim=(70, 110, 170), rim_mat="P")
    c.role("fur", (226, 232, 240), "K")
    c.role("face", (90, 140, 200), "P")
    c.role("horn", (240, 230, 200), "P")
    P = truck_p(flare=0.4)
    b, cab = pickup(c, P)
    y = b.y
    rng = random.Random(222)
    for t in (0.17, 0.79):
        for k in range(6):
            a = math.radians(20 + 140 * k / 5)
            for sd in (1, -1):
                c.ball((sd * 3.4, y(t) + 2.2 * math.cos(a), 1.55 + 2.0 * math.sin(a)), rng.uniform(0.3, 0.42), "fur", segs=10)
    for sd in (1, -1):
        c.tube([(sd * 1.6, y(0.36), P["roof"]), (sd * 2.3, y(0.36), P["roof"] + 0.5), (sd * 2.4, y(0.4), P["roof"] + 1.2)], 0.2, "horn", fillet=0.4)
    b.patch(rrect(0, P["belt"] - 0.6, 3.8, 1.1, 0.4), "xz", y(0) - 1, y(0.05), "face", lift=0.07, th=0.03)
    return c


def aurora_glide():
    c = Car("aurora_glide", "Aurora Glide", "Rare", 2, 50, 1.0)
    base_roles(c, (20, 30, 70), rim=(20, 30, 70), rim_mat="P", light=(200, 255, 230), caliper=(80, 255, 170))
    c.role("a1", (80, 255, 170), "N")
    c.role("a2", (190, 110, 255), "N")
    b, cab, P = sports(c, L=12.6, W=6.0, head="slit", wing="swan", wing_role="dark", fastback=0.7, spokes=10, rim_style="mesh")
    y = b.y
    for (role, z0, amp) in (("a1", 1.15, 0.25), ("a2", 1.6, 0.2)):
        pts = [(y(0.03 + 0.94 * k / 20), z0 + amp * math.sin(k * 0.9)) for k in range(21)]
        b.patch(stroke(pts, 0.1), "yz", 0, 8, role, lift=0.014, th=0.03, mirror=True)
    return c


def frostbite_gt():
    c = Car("frostbite_gt", "Frostbite GT", "Rare", 2, 50, 1.0)
    base_roles(c, (246, 250, 255), rim=(40, 150, 190), rim_mat="P", caliper=(40, 150, 190))
    c.role("teal", (40, 150, 190), "P")
    c.role("ice", (170, 230, 255), "I", 0.15)
    b, cab, P = supercar(c, roof_role="teal", stripes=[(0.0, 0.6)], stripe_role="teal")
    y = b.y
    for (x, t, s, tl) in ((-1.4, 0.12, 0.55, (10, -20)), (1.3, 0.16, 0.45, (5, 25)), (0.0, 0.22, 0.4, (-10, 0)), (-0.8, 0.9, 0.5, (-15, -15))):
        crystal(c, x, y(t), b.z_at(x, t) - 0.1, s, "ice", tilt=tl)
    return c


def polar_crawler():
    c = Car("polar_crawler", "Polar Crawler", "Epic", 2, 100, 1.1)
    base_roles(c, (240, 242, 246), rim=(40, 44, 54), rim_mat="P")
    c.role("ear", (240, 242, 246), "P")
    c.role("nose", (30, 30, 36), "P")
    c.role("chain", (150, 154, 162), "M")
    P = suv_p(L=15.6, W=7.2, r=1.6, tw=1.5, axles=(0.16, 0.62), ride=1.2, belt=3.5, roof=5.8, extra_arches=(0.84,),
              cab_t=(0.25, 0.33, 0.9, 0.95), flare=0.35)
    b, cab = suv(c, P)
    y = b.y
    for sd in (1, -1):
        c.ball((sd * 2.2, y(0.42), P["roof"] + 0.2), (0.7, 0.35, 0.7), "ear", segs=14)
        c.ball((sd * 2.2, y(0.42) - 0.15, P["roof"] + 0.25), (0.4, 0.2, 0.42), "nose", segs=12)
        wheel(c, sd * (P["W"] / 2 - P["tw"] / 2 + 0.12), y(0.84), P["r"], P["tw"], style="offroad", rim="rim", disc=None)
    c.ball((0, y(0) - 0.45, P["belt"] - 0.8), (0.55, 0.35, 0.4), "nose", segs=12)
    for t in (0.16, 0.62, 0.84):
        for sd in (1, -1):
            for k in range(8):
                a = 2 * math.pi * k / 8
                c.box((sd * (P["W"] / 2 - P["tw"] / 2 + 0.12), y(t) + (P["r"] + 0.03) * math.cos(a), P["r"] + (P["r"] + 0.03) * math.sin(a)),
                      (P["tw"] + 0.1, 0.1, 0.1), "chain", R=RX(math.degrees(a)), bevel=0.03, seg=1)
    return c


def blizzard_phantom():
    c = Car("blizzard_phantom", "Blizzard Phantom", "Legendary", 2, 50, 1.0)
    base_roles(c, (190, 225, 245), rim=(230, 240, 250), rim_mat="M", caliper=(120, 220, 255), light=(200, 240, 255))
    c.roles["paint"] = ((190, 225, 245), "I", 0, 0)
    c.role("flake", (240, 250, 255), "N")
    c.role("deep", (70, 120, 190), "P")
    b, cab, P = supercar(c, roof_role="deep", wing="swan", wing_role="deep")
    y = b.y
    for (t, z, R) in ((0.3, 1.4, 0.45), (0.62, 1.6, 0.35), (0.8, 1.2, 0.3)):
        for k in range(3):
            a = math.radians(60 * k)
            pts = [(y(t) + R * math.cos(a), z + R * math.sin(a)), (y(t) - R * math.cos(a), z - R * math.sin(a))]
            b.patch(stroke(pts, 0.07), "yz", 0, 8, "flake", lift=0.014, th=0.03, mirror=True)
    sparkles(c, b, "flake", n=20, seed=231, size=(0.04, 0.09), targets=[b, cab])
    return c


def glacial_sovereign():
    c = Car("glacial_sovereign", "Glacial Sovereign", "Mythic", 2, 100, 1.15)
    base_roles(c, (120, 200, 240), rim=(230, 240, 250), rim_mat="M", caliper=(60, 230, 255), light=(200, 250, 255))
    c.roles["paint"] = ((120, 200, 240), "F", 0, 0)
    c.role("ice", (190, 240, 255), "I", 0.15)
    c.role("glow", (60, 230, 255), "N")
    c.role("silver", (230, 236, 246), "M")
    b, cab, P = supercar(c, roof_role="silver", wing=None)
    y = b.y
    for k in range(5):
        a = -40 + 20 * k
        crystal(c, 0.4 * (k - 2), y(0.5) + 0.2, P["roof"] - 0.1, 0.5 + 0.25 * (2 - abs(k - 2)), "ice", tilt=(0, a * 0.6))
    for sd in (1, -1):
        for k in range(4):
            crystal(c, sd * 2.6, y(0.72) + k * 0.4, 2.0, 0.9 - 0.15 * k, "ice", tilt=(-30 - 8 * k, sd * 45))
    b.patch(stroke([(y(0.03), 0.8), (y(0.97), 0.8)], 0.07), "yz", 0, 8, "glow", lift=0.014, th=0.03, mirror=True)
    halo(c, (0, y(0.5) + 0.2, P["roof"] + 1.6), 0.9, "glow", r=0.08)
    return c


# ================================================================== ZONE 3 : volcan / magma
def ash_crawler():
    c = Car("ash_crawler", "Ash Crawler", "Common", 3, 50, 1.0)
    base_roles(c, (110, 106, 104), rim=(50, 48, 50), rim_mat="P")
    lava_roles(c)
    c.role("soot", (60, 58, 58), "K")
    y, zf, wi, roof = buggy(c, L=10.4, W=6.4, r=1.5, tw=1.3, ride=1.0, cage="dark", wing=False, lights=2, spare=False)
    rng = random.Random(301)
    for k in range(10):
        c.box((rng.choice((-1, 1)) * (wi + 0.17), y(rng.uniform(0.1, 0.9)), zf + rng.uniform(0.3, 1.0)), (0.06, rng.uniform(0.5, 1.0), rng.uniform(0.25, 0.5)), "soot", bevel=0.03, seg=1)
    c.box((0, y(0.02) - 0.05, zf + 0.9), (wi * 1.4, 0.06, 0.08), "lava", bevel=0.02, seg=1)
    return c


def ember_hatch():
    c = Car("ember_hatch", "Ember Hatch", "Common", 3, 50, 1.0)
    base_roles(c, (150, 36, 30), rim=(36, 34, 38), rim_mat="P")
    lava_roles(c)
    b, cab, P = hatch(c, roof_role="dark")
    sparkles(c, b, "lava", n=18, seed=302, size=(0.05, 0.1))
    return c


def lava_lurker():
    c = Car("lava_lurker", "Lava Lurker", "Uncommon", 3, 50, 1.0)
    base_roles(c, (30, 30, 34), rim=(30, 30, 34), rim_mat="P", caliper=(255, 110, 20))
    lava_roles(c)
    b, cab, P = sports(c, L=12.8, W=6.2, nose=1.3, hood=1.9, belt=2.2, tail=2.3, roof=3.3, head="slit", wing=None, exhaust="quad")
    side_cracks(c, b, "lava", n=5, seed=303, top=3)
    return c


def scoria_ram():
    c = Car("scoria_ram", "Scoria Ram", "Uncommon", 3, 50, 1.1)
    base_roles(c, (80, 60, 56), rim=(40, 38, 40), rim_mat="P")
    lava_roles(c)
    c.role("rock", (64, 58, 56), "B")
    P = truck_p(grille_bar="dark")
    b, cab = pickup(c, P)
    y = b.y
    for k in range(5):
        x = -2.4 + 1.2 * k
        c.box((x, y(0) - 0.8, 1.3 + 0.25 * (k % 2)), (1.1, 0.9, 1.4), "rock", R=RZ(10 * (k - 2)) @ RX(8 * (k % 2)), bevel=0.25, seg=1)
    for k in range(3):
        c.box((-1.0 + k, y(0.8), P["belt"] + 0.2), (0.9, 0.9, 0.8), "rock", R=RZ(25 * k), bevel=0.2, seg=1)
    c.ball((0, y(0.8), P["belt"] + 0.6), 0.3, "lava", segs=10)
    return c


def smokestack_hauler():
    c = Car("smokestack_hauler", "Smokestack Hauler", "Rare", 3, 100, 1.1)
    base_roles(c, (180, 50, 30), rim=(220, 220, 226), rim_mat="M")
    lava_roles(c)
    c.role("chrome", (226, 230, 238), "M")
    P = truck_p(L=15.2, W=7.0, belt=3.6, roof=5.8, cab_t=(0.3, 0.37, 0.48, 0.52), bumper="chrome", grille_bar="chrome")
    b, cab = pickup(c, P)
    y = b.y
    for sd in (1, -1):
        c.cyl((sd * 2.9, y(0.54), P["roof"] - 0.5), 0.3, 4.2, "chrome", "Z", 16, 0.04)
        c.cyl((sd * 2.9, y(0.54), P["roof"] + 1.65), 0.33, 0.12, "dark", "Z", 16, 0.02)
        flames(c, [(sd * 2.9, y(0.54), P["roof"] + 1.7)], "lava", "lava2", 1.1, d=(0, 0.2, 1))
    side_cracks(c, b, "lava", n=4, seed=304, z0=1.6, z1=3.2)
    return c


def fire_salamander():
    c = Car("fire_salamander", "Fire Salamander", "Rare", 3, 50, 1.0)
    base_roles(c, (240, 90, 30), rim=(30, 30, 34), rim_mat="P", caliper=(255, 210, 60))
    lava_roles(c)
    c.role("accent", (30, 30, 34), "P")
    c.role("spot", (255, 210, 60), "P")
    b = formula(c, paint="paint", accent="accent", wing_role="accent", glow="lava")
    y = b.y
    rng = random.Random(305)
    for k in range(8):
        b.patch(ellipse(y(rng.uniform(0.1, 0.9)), rng.uniform(0.6, 1.4), 0.25, 0.2, 12), "yz", 0, 3, "spot", lift=0.012, th=0.03, mirror=True)
    return c


def vulcan_fang():
    c = Car("vulcan_fang", "Vulcan Fang", "Epic", 3, 50, 1.1)
    base_roles(c, (120, 20, 24), rim=(30, 30, 34), rim_mat="P", caliper=(255, 140, 30), light=(255, 200, 120))
    lava_roles(c)
    c.role("tooth", (250, 246, 236), "P")
    c.role("horn", (40, 36, 36), "P")
    b, cab, P = supercar(c, roof_role="dark", wing="gt", wing_role="dark")
    y = b.y
    for k in range(6):
        x = -1.5 + 0.6 * k
        cone_to(c, (x, y(0) - 0.05, 0.95), (x, y(0) - 0.2, 0.45), 0.16, "tooth", segs=8)
    for sd in (1, -1):
        c.tube([(sd * 1.6, y(0.12), b.z_at(1.6, 0.12) - 0.1), (sd * 2.2, y(0.08), 2.6), (sd * 2.4, y(0.15), 3.2)], 0.22, "horn", fillet=0.5)
        cone_to(c, (sd * 2.4, y(0.15), 3.2), (sd * 2.4, y(0.2), 3.8), 0.2, "horn")
    side_cracks(c, b, "lava", n=4, seed=306)
    return c


def eruption_rover():
    c = Car("eruption_rover", "Eruption Rover", "Epic", 3, 100, 1.0)
    base_roles(c, (60, 56, 56), rim=(40, 38, 40), rim_mat="P")
    lava_roles(c)
    c.role("rock", (90, 70, 62), "B")
    P = suv_p()
    b, cab = suv(c, P)
    y = b.y
    c.lathe([(0.0, 0.0), (1.9, 0.0), (1.6, 0.6), (0.9, 1.6), (0.7, 1.7), (0.0, 1.7)], (0, y(0.6), P["roof"] - 0.1), "rock", axis="Z", segs=14, smooth=False)
    c.cyl((0, y(0.6), P["roof"] + 1.6), 0.62, 0.12, "lava", "Z", 14, 0.0)
    for k in range(5):
        a = 2 * math.pi * k / 5
        c.tube([(0.55 * math.cos(a), y(0.6) + 0.55 * math.sin(a), P["roof"] + 1.6), (1.2 * math.cos(a), y(0.6) + 1.2 * math.sin(a), P["roof"] + 0.9),
                (1.75 * math.cos(a), y(0.6) + 1.75 * math.sin(a), P["roof"] + 0.1)], 0.13, "lava", fillet=0.3)
    flames(c, [(0, y(0.6), P["roof"] + 1.6)], "lava", "lava2", 1.3, d=(0, 0, 1))
    side_cracks(c, b, "lava", n=4, seed=307, z0=1.5, z1=3.0)
    return c


def phoenix_blaze():
    c = Car("phoenix_blaze", "Phoenix Blaze", "Legendary", 3, 50, 1.1)
    base_roles(c, (240, 100, 20), rim=(255, 210, 80), rim_mat="M", caliper=(255, 220, 60), light=(255, 240, 200))
    lava_roles(c)
    c.role("gold", (255, 200, 70), "M")
    c.role("red", (200, 30, 20), "P")
    b, cab, P = supercar(c, roof_role="red", wing=None, exhaust="quad")
    y = b.y
    angel_wings(c, (2.4, y(0.6), 2.3), 3.8, 1.6, "lava", tip_role="lava2", n=6, out=18)
    b.patch(stroke([(y(0.05), 1.3), (y(0.35), 1.7), (y(0.7), 1.4), (y(0.95), 1.8)], 0.12), "yz", 0, 8, "gold", lift=0.014, th=0.03, mirror=True)
    flames(c, [(1.0, y(1.0) + 0.35, 0.74), (-1.0, y(1.0) + 0.35, 0.74)], "lava", "lava2", 1.4)
    return c


def molten_monarch():
    c = Car("molten_monarch", "Molten Monarch", "Secret", 3, 100, 1.2)
    base_roles(c, (255, 110, 20), rim=(30, 28, 30), rim_mat="P", caliper=(255, 220, 60), light=(255, 250, 220))
    c.roles["paint"] = ((255, 110, 20), "N", 0, 0)
    lava_roles(c)
    c.role("basalt", (34, 32, 36), "B")
    c.role("gold", (255, 200, 70), "M")
    c.role("gem", (255, 60, 40), "N")
    b, cab, P = supercar(c, roof_role="basalt", wing="gt", wing_role="basalt", exhaust="quad")
    y = b.y
    rng = random.Random(308)
    for k in range(14):
        t = 0.06 + 0.88 * k / 13
        x = rng.uniform(-1.6, 1.6)
        c.box((x, y(t), b.z_at(x, t) + 0.02), (rng.uniform(0.8, 1.3), rng.uniform(0.7, 1.1), 0.22), "basalt", R=RZ(rng.uniform(-30, 30)), bevel=0.08, seg=1)
    for sd in (1, -1):
        for k in range(5):
            c.box((sd * 3.05, y(0.15 + 0.17 * k), 1.6 + 0.2 * (k % 2)), (0.16, 1.2, 0.9), "basalt", R=RX(rng.uniform(-15, 15)), bevel=0.06, seg=1)
    crown(c, 0, y(0.5), P["roof"] + 0.05, s=0.9, gold="gold", gem="gem")
    flames(c, [(0.25, y(1.0) + 0.35, 0.74), (-0.25, y(1.0) + 0.35, 0.74)], "lava", "lava2", 1.6)
    return c


# ================================================================== ZONE 4 : forêt des champignons
def toadstool_kart():
    c = Car("toadstool_kart", "Toadstool Kart", "Common", 4, 50, 1.0)
    base_roles(c, (250, 240, 220), rim=(200, 40, 40), rim_mat="P")
    c.role("accent", (200, 40, 40), "P")
    c.role("cap", (220, 40, 40), "P")
    c.role("cream", (250, 240, 220), "P")
    c.role("white", (255, 255, 255), "P")
    y, wi = kart(c, L=9.4, W=5.6)
    c.tube([(0, y(0.72), 1.5), (0, y(0.62), 3.2)], 0.14, "cream", fillet=0)
    mushroom(c, 0, y(0.6), 2.4, 1.9, "cap", stem="cream", dots="white", n_dots=6, seed=401)
    return c


def moss_mover():
    c = Car("moss_mover", "Moss Mover", "Uncommon", 4, 50, 1.0)
    base_roles(c, (110, 80, 56), rim=(60, 50, 40), rim_mat="P")
    c.role("moss", (90, 170, 70), "K")
    c.role("cap", (240, 150, 40), "P")
    c.role("cream", (250, 240, 220), "P")
    P = suv_p(L=12.8, roof=5.1, belt=3.0)
    b, cab = suv(c, P)
    y = b.y
    blobs(c, b, "moss", [(y(0.2), 2.0, 1.2, 0.5), (y(0.6), 1.5, 1.6, 0.5), (y(0.9), 2.2, 0.8, 0.4)], seed=402, lift=0.03)
    dome(c, 0, y(0.6), P["roof"] - 0.05, 2.4, 0.5, "moss", segs=18)
    for (x, t, s) in ((-1.2, 0.5, 0.6), (0.9, 0.7, 0.75), (0.2, 0.45, 0.45)):
        mushroom(c, x, y(t), P["roof"] + 0.25, s, "cap", stem="cream", dots=None)
    return c


def firefly_buggy():
    c = Car("firefly_buggy", "Firefly Buggy", "Uncommon", 4, 50, 1.0)
    base_roles(c, (40, 60, 50), rim=(40, 40, 44), rim_mat="P")
    c.role("fly", (255, 240, 90), "N")
    c.role("cage", (70, 110, 80), "P")
    y, zf, wi, roof = buggy(c, L=10.6, W=6.4, r=1.5, tw=1.3, ride=1.05, cage="cage", wing=False, lights=3, spare=False)
    rng = random.Random(403)
    for k in range(9):
        p = (rng.uniform(-2.5, 2.5), y(rng.uniform(0.2, 0.9)), roof + rng.uniform(0.6, 2.0))
        c.ball(p, rng.uniform(0.14, 0.24), "fly", segs=10)
    for sd in (1, -1):
        c.tube([(sd * wi * 0.8, y(0.36), roof), (sd * wi * 0.9, y(0.3), roof + 1.4)], 0.05, "cage")
        c.ball((sd * wi * 0.9, y(0.3), roof + 1.45), 0.25, "fly", segs=12)
    return c


def fungal_racer():
    c = Car("fungal_racer", "Fungal Racer", "Rare", 4, 50, 1.0)
    base_roles(c, (130, 70, 200), rim=(30, 30, 34), rim_mat="P", caliper=(180, 255, 120))
    c.role("accent", (60, 30, 100), "P")
    c.role("cap", (190, 255, 120), "P")
    c.role("cream", (250, 240, 220), "P")
    c.role("dot", (255, 255, 255), "P")
    b = formula(c, paint="paint", accent="accent", wing_role="accent")
    y = b.y
    mushroom(c, 0, y(0.58), 2.7, 1.0, "cap", stem="cream", dots="dot", n_dots=5, seed=404)
    return c


def glowcap_coupe():
    c = Car("glowcap_coupe", "Glowcap Coupe", "Rare", 4, 100, 1.0)
    base_roles(c, (40, 70, 140), rim=(40, 70, 140), rim_mat="P", caliper=(90, 230, 255))
    c.role("glow", (90, 230, 255), "N")
    c.role("glow2", (200, 120, 255), "N")
    b, cab, P = sports(c, L=12.2, W=6.0, round_=0.45, head="round", wing="duck", spokes=6)
    y = b.y
    rng = random.Random(405)
    for k in range(12):
        role = "glow" if k % 3 else "glow2"
        b.patch(ellipse(y(rng.uniform(0.08, 0.92)), rng.uniform(0.8, 1.9), rng.uniform(0.12, 0.25), rng.uniform(0.12, 0.25), 12), "yz", 0, 8, role, lift=0.014, th=0.03, mirror=True)
    for (x, t) in ((-1.0, 0.15), (0.8, 0.2), (0.0, 0.88)):
        b.patch(ellipse(x, y(t), 0.3, 0.3, 12), "xy", 0, 12, "glow", lift=0.014, th=0.03)
    return c


def truffle_tank():
    c = Car("truffle_tank", "Truffle Tank", "Epic", 4, 50, 1.15)
    base_roles(c, (96, 64, 44), rim=(60, 44, 32), rim_mat="P")
    c.role("cap", (150, 100, 60), "P")
    c.role("cap2", (230, 80, 60), "P")
    c.role("cream", (250, 240, 220), "P")
    c.role("dot", (255, 250, 240), "P")
    P = truck_p(L=15.0, W=7.0, r=1.6, tw=1.5, axles=(0.16, 0.66), extra_arches=(0.84,), belt=3.5, roof=5.6,
                cab_t=(0.24, 0.31, 0.44, 0.5), flare=0.35)
    b, cab = pickup(c, P)
    y = b.y
    for sd in (1, -1):
        wheel(c, sd * (P["W"] / 2 - P["tw"] / 2 + 0.12), y(0.84), P["r"], P["tw"], style="offroad", rim="rim", disc=None)
    for (x, t, s, cap) in ((-1.4, 0.62, 1.0, "cap"), (1.2, 0.7, 1.3, "cap2"), (0.0, 0.85, 0.9, "cap"), (-1.0, 0.9, 0.6, "cap2")):
        mushroom(c, x, y(t), P["belt"] - 0.1, s, cap, stem="cream", dots="dot" if cap == "cap2" else None, seed=int(t * 100))
    return c


def spore_stinger():
    c = Car("spore_stinger", "Spore Stinger", "Epic", 4, 50, 1.0)
    base_roles(c, (150, 40, 170), rim=(30, 30, 34), rim_mat="P", caliper=(200, 255, 80))
    c.role("spike", (220, 255, 120), "P")
    c.role("glow", (200, 255, 80), "N")
    b, cab, P = supercar(c, roof_role="dark", wing="gt", wing_role="dark")
    y = b.y
    for k in range(7):
        t = 0.08 + 0.13 * k
        for sd in (1, -1):
            x = sd * (b.hw(t) - 0.6)
            z = b.z_at(x, t)
            cone_to(c, (x, y(t), z - 0.1), (x + sd * 0.25, y(t) + 0.3, z + 0.55), 0.17, "spike", segs=8)
    c.box((2.5, y(0.5), 0.36), (0.1, 5.2, 0.1), "glow", bevel=0.03, mirror=True)
    return c


def mycelium_wraith():
    c = Car("mycelium_wraith", "Mycelium Wraith", "Legendary", 4, 100, 1.0)
    base_roles(c, (24, 22, 30), rim=(24, 22, 30), rim_mat="P", light=(160, 255, 240), caliper=(80, 255, 220))
    c.role("vein", (80, 255, 220), "N")
    b, cab, P = supercar(c, wing="swan", wing_role="dark")
    y = b.y
    rng = random.Random(406)
    for k in range(5):
        pts = [(y(0.03), 0.8 + 0.25 * k)]
        for j in range(8):
            pts.append((pts[-1][0] + rng.uniform(0.9, 1.6), max(0.7, min(2.1, pts[-1][1] + rng.uniform(-0.35, 0.35)))))
        b.patch(stroke(pts, 0.06), "yz", 0, 8, "vein", lift=0.014, th=0.03, mirror=True)
    for t in (0.18, 0.81):
        for sd in (1, -1):
            torus(c, (sd * 2.95, y(t), 1.2), 0.8, 0.045, "vein", axis="X", segs=28, rsegs=4)
    return c


def shroom_sovereign():
    c = Car("shroom_sovereign", "Shroom Sovereign", "Mythic", 4, 50, 1.1)
    base_roles(c, (250, 240, 225), rim=(200, 160, 60), rim_mat="M")
    c.role("cap", (200, 50, 160), "P")
    c.role("dot", (255, 240, 120), "N")
    c.role("gold", (240, 196, 70), "M")
    c.role("gem", (120, 255, 200), "N")
    b, cab, P = hatch(c, L=11.0, W=6.0, roof=4.0, roof_role="paint")
    y = b.y
    dome(c, 0, y(0.55), P["roof"] - 0.2, 3.6, 1.6, "cap", segs=28)
    for k in range(8):
        a = 2 * math.pi * k / 8
        rho = 2.3
        c.ball((rho * math.cos(a), y(0.55) + rho * math.sin(a), P["roof"] - 0.2 + 1.6 * math.sqrt(1 - (rho / 3.6) ** 2)), (0.3, 0.3, 0.12), "dot", segs=10)
    crown(c, 0, y(0.55), P["roof"] + 1.35, s=0.8, gold="gold", gem="gem")
    return c


def lumina_morel():
    c = Car("lumina_morel", "Lumina Morel", "Secret", 4, 100, 1.2)
    base_roles(c, (230, 200, 150), rim=(40, 30, 50), rim_mat="P", caliper=(120, 255, 200), light=(200, 255, 230))
    c.roles["paint"] = ((230, 200, 150), "F", 0, 0)
    c.role("pit", (110, 70, 140), "N")
    c.role("glow", (120, 255, 200), "N")
    b, cab, P = supercar(c, roof_role="paint", wing="gt", wing_role="dark")
    y = b.y
    rng = random.Random(407)
    for k in range(22):
        x = rng.uniform(-2.0, 2.0)
        t = rng.uniform(0.05, 0.95)
        b.patch(ellipse(x, y(t), rng.uniform(0.15, 0.3), rng.uniform(0.2, 0.4), 10), "xy", 0, 12, "pit", lift=0.014, th=0.03)
    for k in range(10):
        b.patch(ellipse(y(rng.uniform(0.05, 0.95)), rng.uniform(0.8, 1.8), rng.uniform(0.2, 0.35), rng.uniform(0.15, 0.25), 10), "yz", 0, 8, "pit", lift=0.014, th=0.03, mirror=True)
    orbit(c, (0, y(0.5), 2.0), 5.0, "glow", tilt=(14, 0, 20), r=0.06, beads=5, bead_role="glow")
    return c


# ================================================================== ZONE 5 : pays des bonbons
def gumdrop_buggy():
    c = Car("gumdrop_buggy", "Gumdrop Buggy", "Common", 5, 50, 1.0)
    base_roles(c, (255, 200, 120), rim=(255, 246, 232), rim_mat="P")
    candy_roles(c)
    c.role("g1", (255, 90, 120), "P")
    c.role("g2", (120, 220, 120), "P")
    c.role("g3", (130, 160, 255), "P")
    c.role("spring", (255, 90, 120), "P")
    y, zf, wi, roof = buggy(c, L=10.2, W=6.2, r=1.45, tw=1.3, ride=1.0, cage="icing", wing=False, lights=0, spare=False)
    for k, g in enumerate(("g1", "g2", "g3", "g1", "g2")):
        x = -2.0 + k
        c.lathe([(0.0, 0.0), (0.42, 0.0), (0.36, 0.35), (0.2, 0.55), (0.0, 0.6)], (x, y(0.33), roof + 0.1), g, axis="Z", segs=14)
    return c


def lollipop_racer():
    c = Car("lollipop_racer", "Lollipop Racer", "Uncommon", 5, 50, 1.0)
    base_roles(c, (255, 120, 180), rim=(255, 246, 232), rim_mat="P")
    candy_roles(c)
    c.role("swirl", (255, 255, 255), "P")
    c.role("stick", (250, 246, 236), "P")
    b, cab, P = sports(c, L=11.8, W=6.0, round_=0.6, head="round", wing="duck", exhaust="twin", spokes=5)
    y = b.y
    spiral(b, y(0.55), 1.45, 0.75, "swirl", turns=2.0, w=0.14)
    c.tube([(1.6, y(0.9), P["tail"]), (1.6, y(0.92), P["tail"] + 2.6)], 0.08, "stick", fillet=0)
    c.cyl((1.6, y(0.92), P["tail"] + 3.2), 0.75, 0.25, "paint", "X", 24, 0.08)
    for k in range(3):
        torus(c, (1.75, y(0.92), P["tail"] + 3.2), 0.2 + 0.2 * k, 0.05, "swirl", axis="X", segs=20, rsegs=4)
    return c


def jellybean_jeep():
    c = Car("jellybean_jeep", "Jellybean Jeep", "Rare", 5, 50, 1.0)
    base_roles(c, (120, 200, 255), rim=(255, 246, 232), rim_mat="P")
    candy_roles(c)
    for k, col in enumerate(((255, 80, 100), (255, 200, 60), (120, 220, 100), (200, 110, 255), (255, 150, 60))):
        c.role("jb%d" % k, col, "G", 0.1, 0.15)
    P = suv_p(L=12.4, roof=5.0, belt=3.0)
    b, cab = suv(c, P)
    y = b.y
    rng = random.Random(501)
    roof_rack(c, y, 0.4, 0.82, P["roof"] + 0.3, 2.2, role="cream")
    for k in range(10):
        x = rng.uniform(-1.8, 1.8)
        c.ball((x, y(rng.uniform(0.45, 0.8)), P["roof"] + 0.65), (0.42, 0.25, 0.25), "jb%d" % (k % 5), segs=12)
    return c


def marshmallow_mobile():
    c = Car("marshmallow_mobile", "Marshmallow Mobile", "Rare", 5, 50, 1.05)
    base_roles(c, (255, 246, 246), rim=(255, 180, 200), rim_mat="P")
    candy_roles(c)
    c.role("pink", (255, 190, 210), "P")
    b, cab, P = hatch(c, L=10.0, W=6.0, round_=0.85, crown=0.1, roof=4.4, roof_role="pink")
    y = b.y
    for (x, t) in ((-1.2, 0.85), (0.0, 0.88), (1.2, 0.85)):
        c.cyl((x, y(t), P["tail"] + 0.35), 0.5, 0.7, "paint", "Z", 18, 0.2)
    for sd in (1, -1):
        c.cyl((sd * 2.2, y(0.0) - 0.4, 1.0), 0.45, 0.8, "pink", "Y", 18, 0.2)
    return c


def licorice_lightning():
    c = Car("licorice_lightning", "Licorice Lightning", "Epic", 5, 50, 1.0)
    base_roles(c, (26, 24, 26), rim=(220, 30, 50), rim_mat="P", caliper=(220, 30, 50))
    candy_roles(c)
    c.role("red", (220, 30, 50), "P")
    b, cab, P = supercar(c, wing="gt", wing_role="red", roof_role="paint")
    y = b.y
    for sd in (1, -1):
        pts = [(sd * 3.15, y(0.05) + k * 0.33, 1.25 + 0.12 * math.sin(k * 1.6)) for k in range(int((y(0.95) - y(0.05)) / 0.33))]
        c.tube(pts, 0.14, "red", fillet=0.1)
        bolt(c, b, 0.35, 1.6, 0.9, "red", side=False) if sd > 0 else None
    c.tube([(0.7, y(0.04), b.z_at(0.7, 0.04) + 0.1), (0.7, y(0.3), b.z_at(0.7, 0.3) + 0.12)], 0.12, "red", fillet=0)
    c.tube([(-0.7, y(0.04), b.z_at(-0.7, 0.04) + 0.1), (-0.7, y(0.3), b.z_at(-0.7, 0.3) + 0.12)], 0.12, "red", fillet=0)
    return c


def cupcake_cruiser():
    c = Car("cupcake_cruiser", "Cupcake Cruiser", "Epic", 5, 50, 1.1)
    base_roles(c, (180, 220, 255), rim=(255, 246, 232), rim_mat="P")
    candy_roles(c)
    P = truck_p(bumper="cream", grille_bar="cream")
    b, cab = pickup(c, P)
    y = b.y
    z0 = P["belt"] - 0.3
    c.lathe([(0.0, 0.0), (1.2, 0.0), (1.55, 1.2), (0.0, 1.2)], (0, y(0.8), z0), "wafer", axis="Z", segs=20)
    for k in range(10):
        a = 2 * math.pi * k / 10
        c.box((1.4 * math.cos(a), y(0.8) + 1.4 * math.sin(a), z0 + 0.6), (0.12, 0.12, 1.15), "dough", R=RZ(math.degrees(a)), bevel=0.04, seg=1)
    c.ball((0, y(0.8), z0 + 1.5), (1.7, 1.7, 0.7), "icing", segs=20)
    c.ball((0, y(0.8), z0 + 2.1), (1.1, 1.1, 0.55), "icing", segs=18)
    c.ball((0, y(0.8), z0 + 2.75), 0.32, "tail", segs=12)
    rng = random.Random(502)
    for k in range(16):
        a = rng.uniform(0, 6.28)
        rr = rng.uniform(0.3, 1.4)
        c.box((rr * math.cos(a), y(0.8) + rr * math.sin(a), z0 + 2.0 - rr * 0.35), (0.08, 0.26, 0.08), rng.choice(("spr1", "spr2", "spr3")), R=RZ(rng.uniform(0, 180)), bevel=0.03, seg=1)
    return c


def bubblegum_bolt():
    c = Car("bubblegum_bolt", "Bubblegum Bolt", "Legendary", 5, 50, 1.0)
    base_roles(c, (255, 130, 200), rim=(255, 246, 250), rim_mat="P", caliper=(130, 220, 255))
    candy_roles(c)
    c.role("bubble", (255, 170, 220), "G", 0.35, 0.2)
    c.role("bolt", (130, 220, 255), "P")
    b, cab, P = supercar(c, wing="duck", wing_role="paint", roof_role="paint")
    y = b.y
    c.ball((0, y(0.85), P["tail"] + 1.6), 1.5, "bubble", segs=24)
    bolt(c, b, 0.3, 1.5, 1.0, "bolt")
    sprinkles_on(c, b, n=16, seed=503)
    return c


def choco_lava_gt():
    c = Car("choco_lava_gt", "Choco Lava GT", "Legendary", 5, 50, 1.1)
    base_roles(c, (92, 52, 30), rim=(240, 200, 130), rim_mat="M", caliper=(240, 160, 60))
    candy_roles(c)
    c.role("caramel", (240, 160, 60), "P")
    b, cab, P = supercar(c, wing="gt", wing_role="choco", roof_role="paint")
    y = b.y
    rng = random.Random(504)
    pts = [(y(0.02), 2.0)]
    for k in range(16):
        t = 0.02 + 0.96 * (k + 1) / 16
        pts.append((y(t), 1.85 - (rng.uniform(0.3, 0.7) if k % 2 else 0.0)))
    pts += [(y(0.98), 2.3), (y(0.02), 2.3)]
    b.patch(chaikin(pts, 1), "yz", 0, 8, "caramel", lift=0.014, th=0.03, mirror=True)
    blobs(c, b, "caramel", [(0.0, y(0.12), 1.8, 1.2)], plane="xy", seed=505, lift=0.014)
    return c


def sundae_supreme():
    c = Car("sundae_supreme", "Sundae Supreme", "Mythic", 5, 100, 1.1)
    base_roles(c, (255, 236, 220), rim=(240, 200, 130), rim_mat="M")
    candy_roles(c)
    c.role("straw", (255, 150, 180), "P")
    c.role("mint", (170, 240, 210), "P")
    c.role("cherry", (220, 20, 40), "P")
    c.role("seat", (240, 220, 200), "P")
    b, cab, P = muscle(c, roof_role="cream", wing=None, head="round", rim_style="dish")
    y = b.y
    for (x, role) in ((-1.1, "straw"), (0.0, "cream"), (1.1, "mint")):
        c.ball((x, y(0.75), P["tail"] + 0.6), (0.75, 0.75, 0.6), role, segs=18)
    c.ball((0, y(0.75), P["tail"] + 1.25), (0.7, 0.7, 0.55), "choco", segs=18)
    c.ball((0, y(0.75), P["tail"] + 1.85), 0.3, "cherry", segs=12)
    c.tube([(0, y(0.75), P["tail"] + 2.1), (0.15, y(0.78), P["tail"] + 2.6)], 0.04, "spr3", fillet=0)
    c.cyl((1.4, y(0.6), P["tail"] + 1.0), 0.12, 1.6, "wafer", "Z", 10, 0.04, R=RY(20))
    sprinkles_on(c, b, n=14, seed=506)
    return c


def rainbow_gobstopper():
    c = Car("rainbow_gobstopper", "Rainbow Gobstopper", "Secret", 5, 100, 1.2)
    base_roles(c, (255, 255, 255), rim=(255, 255, 255), rim_mat="P", caliper=(255, 80, 120))
    candy_roles(c)
    cols = ((255, 80, 100), (255, 170, 60), (255, 230, 80), (110, 220, 120), (90, 170, 255), (170, 110, 255))
    for k, col in enumerate(cols):
        c.role("rb%d" % k, col, "N")
    b, cab, P = sports(c, L=11.4, W=6.0, round_=0.85, crown=0.1, nose=1.6, hood=2.2, belt=2.5, tail=2.6, roof=3.9,
                       head="round", wing=None, exhaust="twin", spokes=6, roof_role="paint")
    y = b.y
    for k in range(6):
        b.patch(rrect(0, 0.85 + 0.25 * k, 40, 0.2, 0.06), "yz", 0, 8, "rb%d" % k, lift=0.014, th=0.03, mirror=True)
    for k in range(6):
        c.ball((0, y(0.5), P["roof"] + 1.35), 1.3 - 0.12 * k, "rb%d" % k, segs=22) if k == 0 else None
    for k in range(6):
        torus(c, (0, y(0.5), P["roof"] + 1.35), 1.36, 0.06, "rb%d" % k, axis="Z", segs=32, rsegs=4, M=RX(30 * k) @ RY(15 * k))
    return c


# ================================================================== ZONE 6 : ruines oubliées
def ruin_roles(c):
    c.role("stone", (150, 144, 128), "S")
    c.role("stone2", (112, 106, 96), "S")
    c.role("moss", (96, 150, 70), "K")
    c.role("gold", (220, 180, 80), "M")


def rubble_runner():
    c = Car("rubble_runner", "Rubble Runner", "Common", 6, 50, 1.0)
    base_roles(c, (160, 150, 130), rim=(110, 104, 94), rim_mat="S")
    ruin_roles(c)
    c.role("spring", (96, 150, 70), "P")
    y, zf, wi, roof = buggy(c, L=10.4, W=6.4, r=1.5, tw=1.3, ride=1.0, cage="stone2", wing=False, lights=2, spare=False)
    for k in range(3):
        c.box((-0.8 + 0.8 * k, y(0.86), zf + 1.5 + 0.15 * k), (0.8, 0.8, 0.6), "stone", R=RZ(20 * k), bevel=0.12, seg=1)
    return c


def vine_wagon():
    c = Car("vine_wagon", "Vine Wagon", "Uncommon", 6, 50, 1.0)
    base_roles(c, (176, 150, 110), rim=(90, 80, 60), rim_mat="P")
    ruin_roles(c)
    c.role("vine", (70, 140, 60), "P")
    c.role("leaf", (110, 190, 80), "P")
    P = suv_p(L=13.0, roof=5.1)
    b, cab = suv(c, P)
    y = b.y
    rng = random.Random(601)
    for sd in (1, -1):
        # la liane suit le flanc quelle que soit la taille de la caisse
        zv, dv = (P["ride"] + P["belt"]) / 2 + 0.2, (y(0.98) - y(0.02)) / 14
        pts = [(sd * (P["W"] / 2 + 0.1), y(0.02) + k * dv, zv + 0.5 * math.sin(k * 1.1) + 0.3 * k / 14) for k in range(15)]
        c.tube(pts, 0.08, "vine", fillet=0.3)
        for p in pts[1::2]:
            c.box((p[0] + sd * 0.05, p[1], p[2] + 0.2), (0.08, 0.45, 0.28), "leaf", R=RX(rng.uniform(-40, 40)), bevel=0.04, seg=1)
    blobs(c, b, "moss", [(y(0.5), P["roof"] - 2.4, 1.2, 0.3)], seed=602, lift=0.03)
    return c


def totem_trekker():
    c = Car("totem_trekker", "Totem Trekker", "Rare", 6, 50, 1.1)
    base_roles(c, (60, 120, 110), rim=(200, 170, 110), rim_mat="P")
    ruin_roles(c)
    c.role("wood", (170, 110, 60), "P")
    c.role("red", (200, 60, 40), "P")
    c.role("white", (250, 246, 236), "P")
    P = truck_p()
    b, cab = pickup(c, P)
    y = b.y
    z = P["belt"] - 0.2
    for k, role in enumerate(("wood", "red", "wood")):
        c.box((0, y(0.8), z + 0.6 + 1.1 * k), (1.3, 1.3, 1.05), role, bevel=0.15)
        eyes(c, y(0.8) - 0.6, z + 0.75 + 1.1 * k, 0.32, 0.17, white="white", pupil="dark")
    for sd in (1, -1):
        c.prism([(y(0.8) - 0.4, z + 3.1), (y(0.8) + 0.4, z + 3.1), (y(0.8), z + 3.6)], "yz", sd * 0.65, sd * 1.9, "red", bevel=0.05)
    return c


def scarab_scout():
    c = Car("scarab_scout", "Scarab Scout", "Rare", 6, 50, 1.0)
    base_roles(c, (20, 110, 110), rim=(220, 180, 80), rim_mat="M")
    ruin_roles(c)
    c.role("sheen", (60, 200, 170), "F")
    b, cab, P = hatch(c, L=10.6, W=6.2, round_=0.8, crown=0.1, roof=4.1, roof_role="paint")
    y = b.y
    b.patch(rrect(0, y(0.6), 0.12, 6.5, 0.04), "xy", 0, 12, "gold", lift=0.014, th=0.03)
    b.patch(rrect(0, y(0.6), 0.12, 6.5, 0.04), "xy", 0, 12, "gold", lift=0.014, th=0.03, target=cab) if False else None
    blobs(c, b, "sheen", [(y(0.4), 1.6, 1.5, 0.35)], seed=603, lift=0.014)
    for sd in (1, -1):
        for k in range(3):
            c.tube([(sd * 2.8, y(0.3 + 0.2 * k), 1.0), (sd * 3.5, y(0.3 + 0.2 * k) - 0.2, 0.7), (sd * 3.6, y(0.3 + 0.2 * k) + 0.1, 0.15)], 0.09, "dark", fillet=0.2)
        c.tube([(sd * 0.6, y(0.0) + 0.3, 1.6), (sd * 1.0, y(0.0) - 0.6, 2.2), (sd * 1.3, y(0.0) - 0.9, 2.0)], 0.07, "dark", fillet=0.3)
    return c


def jade_idol():
    c = Car("jade_idol", "Jade Idol", "Epic", 6, 50, 1.1)
    base_roles(c, (60, 170, 110), rim=(220, 180, 80), rim_mat="M", caliper=(220, 180, 80), light=(220, 255, 220))
    c.roles["paint"] = ((60, 170, 110), "F", 0, 0)
    ruin_roles(c)
    b, cab, P = supercar(c, wing="duck", wing_role="paint", roof_role="paint")
    y = b.y
    for k in range(6):
        b.patch(rrect(y(0.1 + 0.16 * k), 1.0, 0.45, 0.45, 0.06), "yz", 0, 8, "gold", lift=0.014, th=0.03, mirror=True)
        b.patch(rrect(y(0.1 + 0.16 * k), 1.0, 0.25, 0.25, 0.04), "yz", 0, 8, "paint", lift=0.028, th=0.03, mirror=True)
    b.patch(stroke([(y(0.03), 1.6), (y(0.97), 1.6)], 0.08), "yz", 0, 8, "gold", lift=0.014, th=0.03, mirror=True)
    return c


def sunstone_cruiser():
    c = Car("sunstone_cruiser", "Sunstone Cruiser", "Epic", 6, 50, 1.0)
    base_roles(c, (214, 176, 120), rim=(180, 120, 60), rim_mat="P", light=(255, 230, 160))
    c.roles["paint"] = ((214, 176, 120), "S", 0, 0)
    ruin_roles(c)
    c.role("sun", (255, 190, 60), "N")
    b, cab, P = muscle(c, roof_role="stone2", wing=None)
    y = b.y
    b.patch(ellipse(y(0.6), 1.5, 0.55, 0.55, 24), "yz", 0, 8, "sun", lift=0.014, th=0.03, mirror=True)
    for k in range(10):
        a = 2 * math.pi * k / 10
        pts = [(y(0.6) + 0.7 * math.cos(a), 1.5 + 0.7 * math.sin(a)), (y(0.6) + 1.0 * math.cos(a), 1.5 + 1.0 * math.sin(a))]
        b.patch(stroke(pts, 0.08), "yz", 0, 8, "gold", lift=0.014, th=0.03, mirror=True)
    for t in (0.2, 0.8):
        for sd in (1, -1):
            stone_wheel(c, sd * 2.62, y(t), 1.3, 1.2) if False else None
    return c


def gargoyle_gt():
    c = Car("gargoyle_gt", "Gargoyle GT", "Legendary", 6, 50, 1.1)
    base_roles(c, (120, 118, 116), rim=(60, 58, 60), rim_mat="S", caliper=(255, 60, 40), light=(255, 120, 80))
    c.roles["paint"] = ((120, 118, 116), "S", 0, 0)
    ruin_roles(c)
    c.role("wing", (90, 88, 90), "S")
    c.role("eye", (255, 60, 40), "N")
    b, cab, P = supercar(c, wing=None, roof_role="wing")
    y = b.y
    for sd in (1, -1):
        root = (sd * 2.4, y(0.62), 2.6)
        for k in range(4):
            a = math.radians(15 + 25 * k)
            tip = (sd * (2.4 + 3.0 * math.cos(a) * 0.7), y(0.62) + 0.4 + 1.2 * k * 0.3, 2.6 + 2.6 * math.sin(a))
            c.tube([root, tip], 0.09, "wing", fillet=0)
        c.prism(chaikin([(y(0.62) - 0.2, 2.6), (y(0.62) + 1.6, 3.6), (y(0.62) + 1.2, 5.0), (y(0.62) + 0.5, 4.6), (y(0.62) + 0.1, 3.4)], 1),
                "yz", sd * 2.5, sd * 2.62, "wing", bevel=0.03)
        cone_to(c, (sd * 1.6, y(0.3), P["roof"] - 0.3), (sd * 1.9, y(0.34), P["roof"] + 0.6), 0.18, "wing")
    for sd in (1, -1):
        c.ball((sd * 1.6, y(0.0) + 0.1, 1.45), (0.25, 0.1, 0.12), "eye", segs=10)
    return c


def jackal_sentinel():
    c = Car("jackal_sentinel", "Jackal Sentinel", "Legendary", 6, 50, 1.1)
    base_roles(c, (24, 22, 26), rim=(220, 180, 80), rim_mat="M", caliper=(220, 180, 80))
    ruin_roles(c)
    c.role("lapis", (40, 80, 180), "P")
    b, cab, P = supercar(c, wing="gt", wing_role="paint", roof_role="paint", stripes=[(0.6, 0.25), (-0.6, 0.25)], stripe_role="gold")
    y = b.y
    for sd in (1, -1):
        c.prism([(y(0.38), P["roof"] - 0.05), (y(0.5), P["roof"] - 0.05), (y(0.42), P["roof"] + 1.6)], "yz", sd * 0.9, sd * 1.15, "paint", bevel=0.06)
        c.prism([(y(0.4), P["roof"]), (y(0.48), P["roof"]), (y(0.425), P["roof"] + 1.2)], "yz", sd * 0.86, sd * 0.9, "gold", bevel=0.01)
    for k in range(4):
        b.patch(rrect(y(0.55), 0.95 + 0.28 * k, 4.0, 0.12, 0.04), "yz", 0, 8, "lapis" if k % 2 else "gold", lift=0.014, th=0.03, mirror=True)
    return c


def pharaoh_phantom():
    c = Car("pharaoh_phantom", "Pharaoh Phantom", "Mythic", 6, 100, 1.1)
    base_roles(c, (230, 190, 80), rim=(40, 80, 180), rim_mat="P", caliper=(40, 80, 180), light=(255, 240, 200))
    c.roles["paint"] = ((230, 190, 80), "M", 0, 0)
    ruin_roles(c)
    c.role("lapis", (40, 80, 180), "P")
    c.role("eye", (60, 230, 220), "N")
    b, cab, P = supercar(c, wing="swan", wing_role="lapis", roof_role="lapis")
    y = b.y
    for k in range(7):
        b.patch(rrect(0, y(0.1 + 0.12 * k), 3.6, 0.22, 0.06), "xy", 0, 12, "lapis", lift=0.014, th=0.03)
    for sd in (1, -1):
        b.patch(chaikin([(y(0.5) - 0.5, 1.5), (y(0.5), 1.75), (y(0.5) + 0.5, 1.5), (y(0.5), 1.3)], 2), "yz", 0, 8, "eye", lift=0.014, th=0.03, mirror=False) if sd > 0 else None
    b.patch(chaikin([(y(0.5) - 0.5, 1.5), (y(0.5), 1.75), (y(0.5) + 0.5, 1.5), (y(0.5), 1.3)], 2), "yz", 0, 8, "eye", lift=0.014, th=0.03, mirror=True)
    c.ball((0, y(0.0) - 0.2, 1.1), (0.3, 0.2, 0.3), "eye", segs=12)
    return c


def ancient_guardian():
    c = Car("ancient_guardian", "Ancient Guardian", "Secret", 6, 100, 1.2)
    base_roles(c, (150, 146, 134), rim=(120, 116, 106), rim_mat="S", light=(120, 255, 240))
    c.roles["paint"] = ((150, 146, 134), "S", 0, 0)
    ruin_roles(c)
    c.role("rune", (80, 255, 230), "N")
    P = suv_p(L=15.0, W=7.4, r=1.7, tw=1.5, axles=(0.16, 0.82), ride=1.2, belt=3.6, roof=5.8, cab_t=(0.24, 0.32, 0.86, 0.94),
              flare=0.4, grille_bar="stone2", bumper="stone2", flares_role="stone2")
    b, cab = suv(c, P)
    y = b.y
    for k in range(5):
        b.patch(rrect(y(0.2 + 0.15 * k), 2.3, 1.1, 1.3, 0.1), "yz", 0, 9, "stone2", lift=0.03, th=0.06, mirror=True)
        b.patch(stroke([(y(0.2 + 0.15 * k) - 0.3, 2.0), (y(0.2 + 0.15 * k), 2.6), (y(0.2 + 0.15 * k) + 0.3, 2.0)], 0.07), "yz", 0, 9, "rune", lift=0.07, th=0.03, mirror=True)
    for k in range(3):
        c.box((0, y(0.45 + 0.15 * k), P["roof"] + 0.3), (3.6 - 0.5 * k, 1.2, 0.5), "stone", bevel=0.1)
    c.ball((0, y(0.0) - 0.4, P["belt"] - 0.7), (0.5, 0.25, 0.5), "rune", segs=14)
    for t in (0.16, 0.82):
        for sd in (1, -1):
            stone_wheel(c, sd * (P["W"] / 2 - 0.62), y(t), 1.7, 1.5, glow="rune")
    blobs(c, b, "moss", [(y(0.85), 1.6, 0.6, 0.3)], seed=604, lift=0.08)
    return c


# ================================================================== ZONE 7 : nuit étoilée
def night_roles(c):
    c.role("star", (255, 250, 220), "N")
    c.role("silver", (220, 226, 240), "M")


def moonbeam_buggy():
    c = Car("moonbeam_buggy", "Moonbeam Buggy", "Uncommon", 7, 50, 1.0)
    base_roles(c, (200, 206, 220), rim=(40, 44, 70), rim_mat="P")
    night_roles(c)
    c.role("moon", (255, 240, 180), "N")
    y, zf, wi, roof = buggy(c, L=10.4, W=6.4, r=1.5, tw=1.3, ride=1.0, cage="dark", wing=True, lights=3, spare=False)
    pts = [(math.cos(a) * 1.0, math.sin(a) * 1.0) for a in [math.radians(60 + 240 * k / 16) for k in range(17)]]
    pts += [(math.cos(a) * 0.75 + 0.35, math.sin(a) * 0.75) for a in [math.radians(300 - 240 * k / 16) for k in range(17)]]
    c.prism([(y(0.95) + p[0], zf + 3.4 + p[1]) for p in pts], "yz", -0.08, 0.08, "moon", bevel=0.03)
    return c


def night_owl():
    c = Car("night_owl", "Night Owl", "Uncommon", 7, 50, 1.0)
    base_roles(c, (110, 80, 60), rim=(40, 40, 60), rim_mat="P", light=(255, 220, 90))
    night_roles(c)
    c.role("belly", (220, 196, 160), "P")
    c.role("eye", (255, 220, 90), "N")
    c.role("ring", (250, 246, 236), "P")
    b, cab, P = hatch(c, L=10.4, W=6.0, roof=4.4, roof_role="paint", head="round")
    y = b.y
    for sd in (1, -1):
        b.patch(ellipse(sd * 1.3, 1.65, 0.75, 0.75, 20), "xz", y(0) - 1, y(0.1), "ring", lift=0.04, th=0.03)
        b.patch(ellipse(sd * 1.3, 1.65, 0.5, 0.5, 20), "xz", y(0) - 1, y(0.1), "eye", lift=0.06, th=0.03)
        b.patch(ellipse(sd * 1.3, 1.65, 0.2, 0.2, 12), "xz", y(0) - 1, y(0.1), "dark", lift=0.08, th=0.03)
        c.prism([(y(0.3), P["roof"] - 0.1), (y(0.42), P["roof"] - 0.1), (y(0.33), P["roof"] + 0.9)], "yz", sd * 1.2, sd * 1.5, "paint", bevel=0.05)
    cone_to(c, (0, y(0.0) + 0.1, 1.2), (0, y(0.0) - 0.5, 0.95), 0.25, "eye")
    blobs(c, b, "belly", [(y(0.5), 1.1, 2.0, 0.5)], seed=701)
    return c


def comet_dash():
    c = Car("comet_dash", "Comet Dash", "Rare", 7, 50, 1.0)
    base_roles(c, (40, 90, 220), rim=(220, 226, 240), rim_mat="M", caliper=(120, 220, 255), light=(220, 240, 255))
    night_roles(c)
    c.role("tail_fx", (140, 220, 255), "N")
    b, cab, P = sports(c, L=12.4, W=6.0, head="slit", wing=None, exhaust="center", fastback=0.8, spokes=10, rim_style="mesh")
    y = b.y
    c.ball((0, y(0.0) - 0.1, 1.05), 0.45, "star", segs=14)
    for k in range(3):
        cone_to(c, (0.6 * (k - 1), y(1.0) + 0.2, 1.0 + 0.3 * (k % 2)), (0.9 * (k - 1), y(1.0) + 3.0 - 0.6 * abs(k - 1), 1.4), 0.3 - 0.06 * abs(k - 1), "tail_fx")
    b.patch(stroke([(y(0.05), 1.2), (y(0.95), 1.7)], 0.1), "yz", 0, 8, "tail_fx", lift=0.014, th=0.03, mirror=True)
    return c


def lunar_rover():
    c = Car("lunar_rover", "Lunar Rover", "Rare", 7, 50, 1.05)
    base_roles(c, (226, 228, 232), rim=(200, 180, 90), rim_mat="M")
    night_roles(c)
    c.role("gold", (230, 190, 90), "F")
    c.role("cage", (150, 156, 170), "M")
    y, zf, wi, roof = buggy(c, L=11.0, W=6.6, r=1.5, tw=1.4, ride=1.05, cage="cage", wing=False, lights=0, spare=False, rim_style="mesh")
    c.box((0, y(0.85), zf + 1.6), (3.0, 1.6, 0.8), "gold", bevel=0.12)
    c.tube([(-1.8, y(0.8), zf + 1.6), (-1.8, y(0.75), zf + 3.8)], 0.06, "cage")
    c.lathe([(0.0, 0.0), (0.9, 0.25), (1.0, 0.3), (0.0, 0.05)], (-1.8, y(0.75), zf + 3.8), "silver", axis="Z", segs=20, R=RX(-40))
    c.ball((-1.8, y(0.75) - 0.2, zf + 4.2), 0.12, "star", segs=8)
    return c


def eclipse_gt():
    c = Car("eclipse_gt", "Eclipse GT", "Epic", 7, 50, 1.0)
    base_roles(c, (14, 14, 20), rim=(240, 200, 90), rim_mat="M", caliper=(255, 210, 90), light=(255, 230, 160))
    night_roles(c)
    c.role("corona", (255, 200, 80), "N")
    b, cab, P = supercar(c, wing="gt", wing_role="paint", roof_role="paint")
    y = b.y
    torus(c, (0, y(0.85), P["tail"] + 2.2), 1.2, 0.12, "corona", axis="Y", segs=40, rsegs=6)
    c.cyl((0, y(0.85), P["tail"] + 2.2), 1.08, 0.1, "paint", "Y", 32, 0.0)
    c.tube([(0, y(0.85), P["tail"] + 1.0), (0, y(0.85), P["tail"] - 0.1)], 0.1, "dark", fillet=0)
    for sd in (1, -1):
        b.patch(ellipse(y(0.6), 1.4, 0.6, 0.6, 24), "yz", 0, 8, "corona", lift=0.014, th=0.03, mirror=False) if sd > 0 else None
    b.patch(ellipse(y(0.6), 1.4, 0.6, 0.6, 24), "yz", 0, 8, "corona", lift=0.014, th=0.03, mirror=True)
    b.patch(ellipse(y(0.6), 1.4, 0.48, 0.48, 24), "yz", 0, 8, "paint", lift=0.028, th=0.03, mirror=True)
    return c


def meteor_crusher():
    c = Car("meteor_crusher", "Meteor Crusher", "Epic", 7, 50, 1.1)
    base_roles(c, (60, 50, 90), rim=(40, 40, 50), rim_mat="P")
    night_roles(c)
    c.role("rock", (80, 70, 76), "B")
    c.role("glow", (180, 110, 255), "N")
    P = truck_p(W=7.0, r=1.7, tw=1.5, ride=1.3, belt=3.6, roof=5.7, flare=0.4)
    b, cab = pickup(c, P)
    y = b.y
    c.ball((0, y(0.8), P["belt"] + 0.9), (1.7, 1.6, 1.4), "rock", segs=12)
    rng = random.Random(702)
    for k in range(10):
        a = rng.uniform(0, 6.28)
        e = rng.uniform(-0.6, 0.8)
        p = Vector((1.72 * math.cos(a) * math.cos(e), 1.62 * math.sin(a) * math.cos(e), 1.42 * math.sin(e)))
        c.box(tuple(Vector((0, y(0.8), P["belt"] + 0.9)) + p), (0.6, 0.08, 0.08), "glow", R=look_R(p) @ RZ(rng.uniform(0, 180)), bevel=0.02, seg=1)
    side_cracks(c, b, "glow", n=4, seed=703, z0=1.6, z1=3.3)
    return c


def constellation_coupe():
    c = Car("constellation_coupe", "Constellation Coupe", "Legendary", 7, 50, 1.0)
    base_roles(c, (18, 24, 70), rim=(220, 226, 240), rim_mat="M", caliper=(255, 240, 200), light=(240, 245, 255))
    night_roles(c)
    c.role("line", (170, 200, 255), "N")
    b, cab, P = sports(c, L=12.4, W=6.0, round_=0.5, head="slit", wing="duck", fastback=0.75, spokes=10, rim_style="mesh")
    y = b.y
    for (pts) in ([(0.08, 1.0), (0.2, 1.6), (0.34, 1.3), (0.46, 1.8), (0.6, 1.45)], [(0.62, 0.9), (0.74, 1.4), (0.86, 1.05), (0.94, 1.7)]):
        P2 = [(y(t), z) for t, z in pts]
        b.patch(stroke(P2, 0.05), "yz", 0, 8, "line", lift=0.014, th=0.03, mirror=True)
        for (yy, zz) in P2:
            star_patch(b, yy, zz, 0.2, "star", lift=0.02)
    sparkles(c, b, "star", n=16, seed=704, size=(0.04, 0.08), targets=[b, cab])
    return c


def galaxy_glider():
    c = Car("galaxy_glider", "Galaxy Glider", "Mythic", 7, 50, 1.1)
    base_roles(c, (70, 30, 120), rim=(230, 190, 90), rim_mat="M", caliper=(230, 190, 90))
    night_roles(c)
    c.role("g1", (230, 80, 200), "P")
    c.role("g2", (80, 200, 255), "P")
    c.role("ring", (255, 210, 120), "N")
    b, cab, P = supercar(c, wing="swan", wing_role="paint")
    y = b.y
    spiral(b, y(0.5), 1.4, 1.0, "g1", turns=1.8, w=0.18)
    spiral(b, y(0.5), 1.4, 0.7, "g2", turns=1.4, w=0.1, lift=0.02)
    orbit(c, (0, y(0.5), 2.0), 5.0, "ring", tilt=(12, 0, 0), r=0.08, beads=4, bead_role="star")
    sparkles(c, b, "star", n=22, seed=705, size=(0.04, 0.09), targets=[b, cab])
    return c


def dark_matter():
    c = Car("dark_matter", "Dark Matter", "Secret", 7, 100, 1.2)
    base_roles(c, (6, 6, 10), rim=(6, 6, 10), rim_mat="P", light=(200, 140, 255), caliper=(170, 80, 255))
    night_roles(c)
    c.role("void", (170, 80, 255), "N")
    c.role("void2", (60, 20, 120), "N")
    b, cab, P = supercar(c, wing="gt", wing_role="paint", roof_role="paint")
    y = b.y
    side_cracks(c, b, "void", n=7, seed=706, top=6)
    for k in range(3):
        torus(c, (0, y(0.5), 2.0 + 0.1 * k), 4.6 + 0.4 * k, 0.05, "void2" if k % 2 else "void", axis="Z", segs=56, rsegs=4, M=RX(8 * (k - 1)) @ RY(6 * k))
    c.ball((0, y(0.5), P["roof"] + 1.7), 0.6, "paint", segs=18)
    torus(c, (0, y(0.5), P["roof"] + 1.7), 0.85, 0.06, "void", axis="Z", segs=32, rsegs=4, M=RX(70))
    return c


def moonlit_empress():
    c = Car("moonlit_empress", "Moonlit Empress", "Divine", 7, 100, 1.2)
    base_roles(c, (236, 238, 250), rim=(210, 216, 236), rim_mat="M", caliper=(160, 190, 255), light=(220, 235, 255))
    c.roles["paint"] = ((236, 238, 250), "F", 0, 0)
    night_roles(c)
    c.role("moon", (210, 225, 255), "N")
    c.role("navy", (30, 40, 100), "P")
    c.role("gem", (140, 170, 255), "N")
    b, cab, P = supercar(c, wing=None, roof_role="navy")
    y = b.y
    angel_wings(c, (2.3, y(0.72), 2.5), 4.4, 1.8, "silver", tip_role="moon", n=7, out=16)
    pts = [(math.cos(a) * 1.4, math.sin(a) * 1.4) for a in [math.radians(60 + 240 * k / 18) for k in range(19)]]
    pts += [(math.cos(a) * 1.05 + 0.5, math.sin(a) * 1.05) for a in [math.radians(300 - 240 * k / 18) for k in range(19)]]
    c.prism([(y(0.5) + p[0], P["roof"] + 2.2 + p[1]) for p in pts], "yz", -0.1, 0.1, "moon", bevel=0.04)
    crown(c, 0, y(0.5), P["roof"] + 0.05, s=0.75, gold="silver", gem="gem")
    sparkles(c, b, "star", n=26, seed=707, size=(0.04, 0.1), targets=[b, cab])
    return c


# ================================================================== ZONE 8 : temple céleste
def sky_roles(c):
    c.role("cloud", (252, 252, 255), "K")
    c.role("gold", (240, 196, 80), "M")
    c.role("sky", (130, 200, 255), "P")
    c.role("glow", (255, 240, 170), "N")


def cloud_puffs(c, pts, s=1.0, role="cloud"):
    for i, (x, y_, z) in enumerate(pts):
        with c.anim("cloud", "bob", (x, y_, z), (0, 0, 1), amp=0.18 * s, speed=1.6, phase=i * 0.37):
            for (dx, dy, dz, r) in ((0, 0, 0, 0.6), (0.45, 0.2, -0.1, 0.45), (-0.45, -0.15, -0.1, 0.48), (0.1, -0.4, 0.15, 0.4)):
                c.ball((x + dx * s, y_ + dy * s, z + dz * s), r * s, role, segs=12)


def cloud_hopper():
    c = Car("cloud_hopper", "Cloud Hopper", "Uncommon", 8, 50, 1.0)
    base_roles(c, (150, 210, 255), rim=(252, 252, 255), rim_mat="P")
    sky_roles(c)
    y, zf, wi, roof = buggy(c, L=10.2, W=6.2, r=1.45, tw=1.3, ride=1.0, cage="gold", wing=False, lights=0, spare=False)
    cloud_puffs(c, [(0, y(0.5), roof + 0.6), (-1.6, y(0.86), zf + 1.8), (1.6, y(0.86), zf + 1.8)], s=1.0)
    return c


def feather_flyer():
    c = Car("feather_flyer", "Feather Flyer", "Rare", 8, 50, 1.0)
    base_roles(c, (246, 248, 255), rim=(240, 196, 80), rim_mat="M", caliper=(130, 200, 255))
    sky_roles(c)
    b, cab, P = sports(c, L=12.0, W=6.0, head="slit", wing=None, roof_role="sky", spokes=6)
    y = b.y
    for sd in (1, -1):
        for k in range(4):
            c.box((sd * 3.1, y(0.55) + 0.35 * k, 1.9 + 0.12 * k), (0.12, 0.45, 1.6 - 0.25 * k), "paint", R=RX(-55 - 6 * k) @ RY(sd * -15), bevel=0.15, seg=2)
    b.patch(stroke([(y(0.03), 1.0), (y(0.97), 1.0)], 0.08), "yz", 0, 8, "gold", lift=0.014, th=0.03, mirror=True)
    return c


def sky_chariot():
    c = Car("sky_chariot", "Sky Chariot", "Rare", 8, 50, 1.1)
    base_roles(c, (240, 196, 80), rim=(250, 250, 255), rim_mat="P")
    c.roles["paint"] = ((240, 196, 80), "M", 0, 0)
    sky_roles(c)
    c.role("white", (250, 250, 255), "P")
    y, wi = kart(c, L=10.4, W=6.2, trim="white", seat_role="sky", wheels=False, engine="white")
    for t, rad in ((0.16, 1.2), (0.84, 1.45)):
        for sd in (1, -1):
            wheel(c, sd * 2.7, y(t), rad, 0.6, style="mesh", rim="paint", disc=None)
    for sd in (1, -1):
        c.prism(chaikin([(y(0.3), 0.6), (y(0.3), 2.2), (y(0.45), 2.6), (y(0.75), 2.0), (y(0.75), 0.6)], 2), "yz", sd * 2.0, sd * 2.15, "paint", bevel=0.05)
    cloud_puffs(c, [(0, y(0.98) + 0.5, 0.9), (1.5, y(0.95), 0.6), (-1.5, y(0.95), 0.6)], s=0.8)
    return c


def zephyr_gt():
    c = Car("zephyr_gt", "Zephyr GT", "Epic", 8, 50, 1.0)
    base_roles(c, (150, 215, 250), rim=(250, 250, 255), rim_mat="P", caliper=(255, 255, 255))
    sky_roles(c)
    c.role("wind", (250, 252, 255), "P")
    b, cab, P = supercar(c, wing="swan", wing_role="wind", roof_role="wind")
    y = b.y
    for (cy, cz, R) in ((y(0.25), 1.3, 0.6), (y(0.6), 1.55, 0.75)):
        spiral(b, cy, cz, R, "wind", turns=1.3, w=0.12)
    for k in range(3):
        b.patch(stroke([(y(0.05 + 0.08 * k), 0.95 + 0.25 * k), (y(0.5 + 0.08 * k), 0.95 + 0.25 * k)], 0.07), "yz", 0, 8, "wind", lift=0.014, th=0.03, mirror=True)
    return c


def halo_runner():
    c = Car("halo_runner", "Halo Runner", "Epic", 8, 50, 1.05)
    base_roles(c, (250, 250, 255), rim=(240, 196, 80), rim_mat="M", caliper=(240, 196, 80), light=(255, 250, 220))
    sky_roles(c)
    b, cab, P = sports(c, L=12.2, W=6.0, round_=0.5, head="slit", wing="duck", fastback=0.6, spokes=6, roof_role="gold")
    y = b.y
    halo(c, (0, y(0.5), P["roof"] + 1.0), 1.1, "glow", r=0.13)
    b.patch(stroke([(y(0.05), 0.9), (y(0.95), 1.3)], 0.08), "yz", 0, 8, "gold", lift=0.014, th=0.03, mirror=True)
    return c


def thunder_titan():
    c = Car("thunder_titan", "Thunder Titan", "Legendary", 8, 50, 1.15)
    base_roles(c, (30, 50, 110), rim=(250, 220, 60), rim_mat="P", light=(255, 250, 200))
    sky_roles(c)
    c.role("bolt", (255, 230, 60), "N")
    c.role("storm", (110, 116, 130), "K")
    P = truck_p(W=7.0, r=1.7, tw=1.5, ride=1.3, belt=3.6, roof=5.8, flare=0.4, bed=False, cab_t=(0.27, 0.35, 0.8, 0.92))
    b, cab = suv(c, P)
    y = b.y
    for (t, z) in ((0.25, 2.3), (0.6, 2.4)):
        bolt(c, b, t, z, 1.2, "bolt")
    cloud_puffs(c, [(0, y(0.5), P["roof"] + 0.7), (-1.5, y(0.62), P["roof"] + 0.6), (1.4, y(0.4), P["roof"] + 0.6)], s=1.1, role="storm")
    for k in range(3):
        x = -1.2 + 1.2 * k
        pts = [(x, y(0.5) + 0.3 * k, P["roof"] + 1.6), (x + 0.4, y(0.5), P["roof"] + 2.4), (x - 0.1, y(0.5), P["roof"] + 2.5), (x + 0.3, y(0.5), P["roof"] + 3.3)]
        c.tube(pts, 0.09, "bolt", fillet=0)
    return c


def seraph_streak():
    c = Car("seraph_streak", "Seraph Streak", "Legendary", 8, 50, 1.1)
    base_roles(c, (250, 250, 255), rim=(240, 196, 80), rim_mat="M", caliper=(240, 196, 80), light=(255, 252, 230))
    sky_roles(c)
    b, cab, P = supercar(c, wing=None, roof_role="gold")
    y = b.y
    angel_wings(c, (2.3, y(0.68), 2.4), 4.0, 1.6, "paint", tip_role="gold", n=6, out=14)
    angel_wings(c, (2.0, y(0.4), 1.9), 2.4, 1.0, "paint", tip_role="sky", n=5, out=8)
    return c


def pegasus_prime():
    c = Car("pegasus_prime", "Pegasus Prime", "Mythic", 8, 100, 1.1)
    base_roles(c, (252, 252, 255), rim=(200, 170, 255), rim_mat="M", caliper=(200, 170, 255), light=(255, 252, 230))
    c.roles["paint"] = ((252, 252, 255), "F", 0, 0)
    sky_roles(c)
    c.role("mane", (190, 150, 255), "P")
    c.role("mane2", (130, 200, 255), "P")
    b, cab, P = supercar(c, wing=None, roof_role="paint")
    y = b.y
    for k in range(7):
        t = 0.32 + 0.07 * k
        role = "mane" if k % 2 else "mane2"
        c.box((0, y(t), b.z_at(0, t) + 0.3 if t > 0.86 else P["roof"] + 0.3), (0.3, 0.6, 0.9 - 0.06 * k), role, R=RX(-30), bevel=0.12)
    angel_wings(c, (2.3, y(0.6), 2.3), 4.6, 1.8, "paint", tip_role="mane", n=7, out=14)
    cone_to(c, (0, y(0.03), 1.6), (0, y(0.0) - 1.2, 2.1), 0.2, "gold")
    return c


def celestial_oracle():
    c = Car("celestial_oracle", "Celestial Oracle", "Secret", 8, 100, 1.2)
    base_roles(c, (240, 230, 210), rim=(240, 196, 80), rim_mat="M", caliper=(120, 220, 255), light=(255, 252, 230))
    c.roles["paint"] = ((240, 230, 210), "F", 0, 0)
    sky_roles(c)
    c.role("gem", (120, 220, 255), "N")
    c.role("gem2", (255, 140, 220), "N")
    b, cab, P = supercar(c, wing="swan", wing_role="gold", roof_role="gold")
    y = b.y
    orbit(c, (0, y(0.5), 2.2), 4.8, "gold", tilt=(18, 0, 25), r=0.08, beads=6, bead_role="gem")
    orbit(c, (0, y(0.5), 2.4), 4.2, "gold", tilt=(-16, 8, -30), r=0.06, beads=4, bead_role="gem2")
    c.ball((0, y(0.5), P["roof"] + 1.9), 0.7, "gem", segs=20)
    torus(c, (0, y(0.5), P["roof"] + 1.9), 0.95, 0.07, "gold", axis="Z", segs=32, rsegs=4, M=RX(90))
    sparkles(c, b, "glow", n=20, seed=801, size=(0.04, 0.09), targets=[b, cab])
    return c


def heavenly_throne():
    c = Car("heavenly_throne", "Heavenly Throne", "Divine", 8, 100, 1.2)
    base_roles(c, (240, 196, 80), rim=(255, 236, 170), rim_mat="M", caliper=(255, 255, 255), light=(255, 252, 230))
    c.roles["paint"] = ((240, 196, 80), "M", 0, 0)
    sky_roles(c)
    c.role("white", (255, 252, 240), "P")
    c.role("velvet", (120, 40, 160), "P")
    c.role("gem", (255, 80, 120), "N")
    b, cab, P = supercar(c, wing=None, roof_role="white", stripes=[(0.0, 0.4)], stripe_role="white")
    y = b.y
    # trône sur la plage arrière
    zt = P["tail"] + 0.05
    c.box((0, y(0.84), zt + 0.25), (2.0, 1.4, 0.5), "velvet", bevel=0.15)
    c.box((0, y(0.92), zt + 1.3), (2.0, 0.35, 2.4), "paint", bevel=0.12)
    c.box((0, y(0.9), zt + 1.2), (1.5, 0.3, 1.8), "velvet", bevel=0.12)
    crown(c, 0, y(0.92), zt + 2.5, s=0.7, gold="paint", gem="gem")
    angel_wings(c, (2.3, y(0.66), 2.5), 5.0, 2.0, "white", tip_role="glow", n=7, out=16)
    halo(c, (0, y(0.45), P["roof"] + 1.1), 1.2, "glow", r=0.14)
    cloud_puffs(c, [(2.6, y(0.3), 0.5), (-2.6, y(0.3), 0.5), (2.6, y(0.75), 0.5), (-2.6, y(0.75), 0.5)], s=0.7, role="cloud")
    sparkles(c, b, "glow", n=18, seed=802)
    return c


ALL = [
    # zone 1
    sand_scooter, cactus_cruiser, mesa_wagon, tumbleweed_kart, scorpion_rider, oasis_rover, sunbaked_coupe, dust_devil,
    sandstorm_raider, golden_mirage,
    # zone 2
    snowball_buggy, penguin_puff, sled_runner, icicle_coupe, yeti_hauler, aurora_glide, frostbite_gt, polar_crawler,
    blizzard_phantom, glacial_sovereign,
    # zone 3
    ash_crawler, ember_hatch, lava_lurker, scoria_ram, smokestack_hauler, fire_salamander, vulcan_fang, eruption_rover,
    phoenix_blaze, molten_monarch,
    # zone 4
    toadstool_kart, moss_mover, firefly_buggy, fungal_racer, glowcap_coupe, truffle_tank, spore_stinger, mycelium_wraith,
    shroom_sovereign, lumina_morel,
    # zone 5
    gumdrop_buggy, lollipop_racer, jellybean_jeep, marshmallow_mobile, licorice_lightning, cupcake_cruiser, bubblegum_bolt,
    choco_lava_gt, sundae_supreme, rainbow_gobstopper,
    # zone 6
    rubble_runner, vine_wagon, totem_trekker, scarab_scout, jade_idol, sunstone_cruiser, gargoyle_gt, jackal_sentinel,
    pharaoh_phantom, ancient_guardian,
    # zone 7
    moonbeam_buggy, night_owl, comet_dash, lunar_rover, eclipse_gt, meteor_crusher, constellation_coupe, galaxy_glider,
    dark_matter, moonlit_empress,
    # zone 8
    cloud_hopper, feather_flyer, sky_chariot, zephyr_gt, halo_runner, thunder_titan, seraph_streak, pegasus_prime,
    celestial_oracle, heavenly_throne,
]
assert len(ALL) == 80
