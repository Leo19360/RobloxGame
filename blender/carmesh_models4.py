"""Throw the Car : la toute première série (21 voitures, zone 0), refaite le 23/12/2026.

Ces voitures ne sortent plus d'un lancer depuis le 14/12, mais les anciennes sauvegardes les gardent. Elles avaient
encore leur premier modèle en pièces : elles passent ici au même pipeline que la collection (carmesh.py), avec un
gabarit de vrai modèle par voiture (carmesh_real.MAP) et, pour les plus rares, des pièces animées.

Elles sont construites avec les voitures à part : blender -b --python blender/carmesh.py -- --set=special
Designs originaux : aucune marque, aucun logo.
"""
from carmesh import Car, chaikin, ellipse, rrect, stroke, torus
from carmesh_models import (RX, RY, angel_wings, base_roles, halo, orbit, side_cracks, sparkles, sports, suv, pickup)
from carmesh_models2 import (bolt, hatch, light_bar, muscle, roof_rack, spiral, star_patch, suv_p, supercar, truck_p)


def side_band(b, role, z, h, t0=0.06, t1=0.96):
    """Bande horizontale sur les flancs."""
    y = b.y
    b.patch(stroke([(y(t0), z), (y(t1), z)], h), "yz", 0, 8, role, lift=0.012, th=0.03, mirror=True)


# ------------------------------------------------------------------ Communes
def pebble():
    c = Car("pebble", "Galet", "Common", 0, 40, 1.0)
    base_roles(c, (110, 200, 255), rim=(240, 240, 244), rim_mat="P")
    c.role("accent", (250, 250, 252), "P")
    b, cab, P = hatch(c, L=9.6, roof_role="accent", exhaust="single")
    side_band(b, "accent", P["ride"] + 0.75, 0.22)
    return c


def breeze():
    c = Car("breeze", "Brise", "Common", 0, 35, 1.1)
    base_roles(c, (255, 140, 120), rim=(60, 62, 70), rim_mat="P")
    c.role("accent", (255, 240, 225), "P")
    b, cab, P = hatch(c, L=10.8, roof=4.1, head="oval", tail_light="twin", wing="duck", wing_role="dark")
    y = b.y
    # vague claire sur les flancs
    pts = [(y(0.08), 1.0), (y(0.3), 1.5), (y(0.55), 1.1), (y(0.8), 1.6), (y(0.96), 1.3)]
    b.patch(stroke(chaikin(pts, 2, closed=False), 0.26), "yz", 0, 8, "accent", lift=0.012, th=0.03, mirror=True)
    return c


def dash():
    c = Car("dash", "Flèche", "Common", 0, 25, 1.25)
    base_roles(c, (255, 210, 80), rim=(40, 42, 48), rim_mat="P", caliper=(230, 40, 40))
    c.role("accent", (30, 30, 36), "P")
    b, cab, P = sports(c, wing="duck", wing_role="accent", exhaust="twin")
    y = b.y
    # flèche noire sur les flancs
    z = P["ride"] + 1.05
    arrow = [(y(0.3), z - 0.1), (y(0.78), z - 0.1), (y(0.78), z - 0.3), (y(0.93), z + 0.02), (y(0.78), z + 0.34), (y(0.78), z + 0.14), (y(0.3), z + 0.14)]
    b.patch(arrow, "yz", 0, 8, "accent", lift=0.012, th=0.03, mirror=True)
    return c


# ------------------------------------------------------------------ Peu communes
def metro():
    c = Car("metro", "Métro", "Uncommon", 0, 100, 1.0)
    base_roles(c, (120, 230, 160), rim=(210, 214, 222))
    c.role("accent", (30, 60, 50), "P")
    c.role("sign", (255, 214, 60), "N")
    b, cab, P = sports(c, exhaust="twin", roof_role="accent")
    y = b.y
    side_band(b, "accent", P["ride"] + 0.8, 0.16)
    # lumineux de toit
    c.box((0, y(0.5), P["roof"] + 0.2), (1.5, 0.6, 0.36), "sign", bevel=0.1)
    c.box((0, y(0.5), P["roof"] + 0.03), (1.7, 0.8, 0.1), "dark", bevel=0.03)
    return c


def tribe():
    c = Car("tribe", "Tribu", "Uncommon", 0, 40, 1.0)
    base_roles(c, (80, 150, 110), rim=(60, 62, 70), rim_mat="P")
    c.role("cream", (240, 226, 190), "P")
    c.role("gear", (200, 110, 50), "P")
    P = suv_p()
    b, cab = suv(c, P)
    y = b.y
    side_band(b, "cream", P["ride"] + 1.3, 0.3)
    roof_rack(c, y, 0.42, 0.84, P["roof"] + 0.35, 2.2)
    c.box((-0.7, y(0.6), P["roof"] + 0.75), (1.5, 2.0, 0.7), "gear", bevel=0.15)
    c.box((1.1, y(0.7), P["roof"] + 0.65), (1.0, 1.1, 0.5), "cream", bevel=0.12)
    return c


def hauler():
    c = Car("hauler", "Benne", "Uncommon", 0, 30, 1.15)
    base_roles(c, (230, 110, 50), rim=(60, 62, 70), rim_mat="P")
    c.role("stone", (120, 122, 130), "P")
    c.role("beacon", (255, 170, 30), "N")
    P = truck_p()
    b, cab = pickup(c, P)
    y = b.y
    # chargement de gravats dans la benne, gyrophare
    for (dx, t, s) in ((-1.0, 0.72, 1.1), (0.8, 0.78, 1.3), (0.0, 0.88, 1.0), (-1.2, 0.9, 0.8), (1.3, 0.66, 0.8)):
        c.ball((dx, y(t), P["belt"] + 0.55), s * 0.7, "stone", segs=8)
    with c.anim("beacon", "blink", (0, y(0.42), P["roof"] + 0.3), (0, 0, 1), speed=3):
        c.cyl((0, y(0.42), P["roof"] + 0.3), 0.3, 0.42, "beacon", "Z", 14, 0.08)
    return c


def wagon():
    c = Car("wagon", "Break", "Uncommon", 0, 30, 1.2)
    base_roles(c, (150, 170, 255), rim=(220, 224, 232))
    c.role("wood", (150, 100, 60), "P")
    c.role("cream", (245, 238, 220), "P")
    P = suv_p(ride=0.7, r=1.35, belt=2.9, roof=4.7)
    b, cab = suv(c, P)
    y = b.y
    # flancs « bois », galerie et planche sur le toit
    b.patch(rrect((y(0.3) + y(0.9)) / 2, P["ride"] + 1.25, y(0.9) - y(0.3), 0.75, 0.15), "yz", 0, 8, "wood", lift=0.012, th=0.03, mirror=True)
    roof_rack(c, y, 0.42, 0.86, P["roof"] + 0.32, 2.1)
    c.box((0.5, y(0.63), P["roof"] + 0.52), (1.4, 5.2, 0.16), "cream", bevel=0.07)
    return c


# ------------------------------------------------------------------ Rares
def swift():
    c = Car("swift", "Swift", "Rare", 0, 100, 1.0)
    base_roles(c, (255, 70, 80), rim=(30, 32, 38), rim_mat="P", caliper=(255, 220, 60))
    c.role("accent", (250, 250, 252), "P")
    b, cab, P = sports(c, wing="duck", wing_role="paint", exhaust="quad", stripes=[(0.0, 0.5)], spokes=6)
    return c


def rally():
    c = Car("rally", "Rallye X", "Rare", 0, 40, 1.0)
    base_roles(c, (60, 120, 255), rim=(246, 248, 252), rim_mat="P", caliper=(255, 200, 40))
    c.role("accent", (255, 220, 60), "P")
    c.role("accent2", (250, 250, 252), "P")
    c.role("flap", (220, 40, 40), "K")
    b, cab, P = sports(c, wing="gt", wing_h=0.7, wing_role="dark", exhaust="center", vents=True, roof_role="accent2", spokes=6)
    y = b.y
    for (pts, w, role) in (([(y(0.1), 1.0), (y(0.4), 1.5), (y(0.7), 1.1), (y(0.96), 1.7)], 0.4, "accent"),
                           ([(y(0.2), 0.85), (y(0.5), 1.05), (y(0.94), 0.95)], 0.16, "accent2")):
        b.patch(stroke(chaikin(pts, 2, closed=False), w), "yz", 0, 8, role, lift=0.012, th=0.03, mirror=True)
    light_bar(c, y, 0.4, P["roof"] + 0.1, n=4, span=3.0)
    for t in P["axles"]:
        c.box((P["W"] / 2 - 0.45, y(t) + P["r"] + 0.3, 0.55), (0.9, 0.08, 0.8), "flap", bevel=0.04, mirror=True)
    return c


def thunder():
    c = Car("thunder", "Tonnerre", "Rare", 0, 35, 1.15)
    base_roles(c, (255, 200, 40), rim=(30, 32, 38), rim_mat="P")
    c.role("accent", (24, 24, 30), "P")
    c.role("zap", (255, 250, 200), "N")
    b, cab, P = muscle(c, stripes=[(0.55, 0.42), (-0.55, 0.42)], scoop=True, wing="duck", wing_role="accent")
    y = b.y
    bolt(c, b, 0.52, P["ride"] + 1.2, 1.0, "accent")
    return c


def ridge():
    c = Car("ridge", "Crête", "Rare", 0, 25, 1.3)
    base_roles(c, (120, 200, 80), rim=(40, 42, 48), rim_mat="P")
    c.role("accent", (36, 60, 40), "P")
    P = suv_p()
    b, cab = suv(c, P)
    y = b.y
    # crête de montagne peinte sur les flancs
    z = P["ride"] + 0.9
    peak = [(y(0.25), z), (y(0.38), z + 0.75), (y(0.48), z + 0.35), (y(0.62), z + 1.05), (y(0.8), z)]
    b.patch(peak, "yz", 0, 8, "accent", lift=0.012, th=0.03, mirror=True)
    light_bar(c, y, 0.4, P["roof"] + 0.1, n=5, span=3.8)
    return c


# ------------------------------------------------------------------ Épiques
def viper():
    c = Car("viper", "Vipère", "Epic", 0, 100, 1.0)
    base_roles(c, (40, 220, 120), rim=(30, 32, 38), rim_mat="P", caliper=(255, 230, 60), light=(240, 255, 200))
    c.role("accent", (16, 60, 40), "P")
    c.role("venom", (200, 255, 90), "N")
    b, cab, P = sports(c, wing="duck", wing_role="paint", exhaust="quad", stripes=[(0.5, 0.36), (-0.5, 0.36)], vents=True, spokes=6)
    y = b.y
    # écailles sombres le long des flancs
    for k in range(7):
        t = 0.2 + k * 0.1
        b.patch(chaikin(ellipse(y(t), P["ride"] + 1.05 + 0.12 * (k % 2), 0.34, 0.2, 6), 1), "yz", 0, 8, "accent", lift=0.012, th=0.025, mirror=True)
    side_band(b, "venom", P["ride"] + 0.5, 0.07, 0.22, 0.8)
    return c


def blade():
    c = Car("blade", "Lame", "Epic", 0, 55, 1.1)
    base_roles(c, (255, 120, 30), rim=(30, 32, 38), rim_mat="P", caliper=(255, 255, 255))
    c.role("accent", (20, 20, 26), "P")
    c.role("edge", (232, 238, 246), "M")
    b, cab, P = supercar(c, wing="gt", wing_role="accent", roof_role="accent")
    y = b.y
    # lame chromée qui file sur les flancs
    z = P["ride"] + 1.1
    b.patch([(y(0.12), z), (y(0.7), z + 0.32), (y(0.95), z + 0.12), (y(0.7), z - 0.05)], "yz", 0, 8, "edge", lift=0.014, th=0.03, mirror=True)
    return c


def fang():
    c = Car("fang", "Croc", "Epic", 0, 45, 1.25)
    base_roles(c, (230, 40, 60), rim=(30, 32, 38), rim_mat="P", caliper=(255, 255, 255))
    c.role("accent", (26, 26, 32), "P")
    c.role("tooth", (250, 248, 240), "P")
    b, cab, P = supercar(c, wing="duck", wing_role="accent", exhaust="quad")
    y = b.y
    # rangée de crocs sous le nez
    for k in range(-3, 4):
        if k:
            x = k * 0.42
            c.prism([(x - 0.14, P["ride"] + 0.62), (x + 0.14, P["ride"] + 0.62), (x, P["ride"] + 0.2)], "xz", y(0) - 0.2, y(0) - 0.06, "tooth", bevel=0.01)
    side_cracks(c, b, "accent", n=4, seed=904, top=2)
    return c


# ------------------------------------------------------------------ Légendaires
def monarch():
    c = Car("monarch", "Monarque", "Legendary", 0, 100, 1.0)
    base_roles(c, (40, 40, 60), rim=(236, 190, 80), rim_mat="M", caliper=(236, 190, 80))
    c.role("gold", (236, 190, 80), "M")
    c.role("gem", (255, 80, 120), "N")
    b, cab, P = sports(c, exhaust="quad", wing=None)
    y = b.y
    side_band(b, "gold", P["ride"] + 1.0, 0.08)
    b.patch(stroke([(0, y(0.03)), (0, y(0.3))], 0.14), "xy", 0, 12, "gold", lift=0.012, th=0.03)
    # couronne qui flotte au-dessus du toit
    from carmesh_models import crown
    crown(c, 0, y(0.5), P["roof"] + 0.9, 1.1)
    return c


def aurora():
    c = Car("aurora", "Aurore", "Legendary", 0, 55, 1.15)
    base_roles(c, (255, 245, 235), rim=(236, 190, 80), rim_mat="M", caliper=(120, 220, 255), light=(235, 250, 255))
    c.role("green", (90, 255, 190), "N")
    c.role("violet", (190, 120, 255), "N")
    c.role("gold", (236, 190, 80), "M")
    b, cab, P = sports(c, wing="duck", wing_role="paint", exhaust="quad", spokes=6)
    y = b.y
    # voiles d'aurore sur les flancs
    for (dz, w, role) in ((0.0, 0.22, "green"), (0.34, 0.14, "violet")):
        pts = [(y(0.1), 1.0 + dz), (y(0.3), 1.45 + dz), (y(0.5), 1.05 + dz), (y(0.72), 1.5 + dz), (y(0.95), 1.2 + dz)]
        b.patch(stroke(chaikin(pts, 2, closed=False), w), "yz", 0, 8, role, lift=0.012, th=0.03, mirror=True)
    sparkles(c, b, "green", n=12, seed=911)
    return c


def tempest():
    c = Car("tempest", "Tempête", "Legendary", 0, 45, 1.3)
    base_roles(c, (70, 90, 255), rim=(30, 32, 38), rim_mat="P", caliper=(255, 240, 120), light=(220, 235, 255))
    c.role("accent", (20, 24, 60), "P")
    c.role("zap", (255, 246, 170), "N")
    c.role("cloud", (70, 76, 100), "P")
    b, cab, P = supercar(c, wing="gt", wing_role="accent", roof_role="accent")
    y = b.y
    bolt(c, b, 0.5, P["ride"] + 1.25, 1.1, "zap")
    spiral(b, y(0.24), P["ride"] + 1.15, 0.5, "accent", turns=1.4)
    # nuage d'orage qui tourne au-dessus du toit
    with c.anim("storm", "spin", (0, y(0.52), P["roof"] + 1.3), (0, 0, 1), speed=0.7):
        for (dx, dy, s) in ((0, 0, 0.75), (0.8, 0.2, 0.55), (-0.8, -0.1, 0.6), (0.2, 0.75, 0.5), (-0.3, -0.7, 0.5)):
            c.ball((dx, y(0.52) + dy, P["roof"] + 1.3), s, "cloud", segs=10)
        torus(c, (0, y(0.52), P["roof"] + 1.0), 1.25, 0.05, "zap", axis="Z", segs=28, rsegs=4)
    return c


# ------------------------------------------------------------------ Mythiques et secrète
def phantom():
    c = Car("phantom", "Fantôme", "Mythic", 0, 100, 1.0)
    base_roles(c, (25, 25, 35), rim=(25, 25, 35), rim_mat="P", caliper=(150, 255, 230), light=(190, 255, 240))
    c.role("ghost", (130, 255, 225), "N")
    c.role("mist", (60, 110, 120), "N")
    b, cab, P = supercar(c, wing="gt", wing_role="paint", roof_role="paint")
    y = b.y
    side_cracks(c, b, "ghost", n=6, seed=921, top=4)
    orbit(c, (0, 0, 2.1), 5.0, "mist", tilt=(10, 0, 14), r=0.06, beads=5, bead_role="ghost")
    return c


def nova():
    c = Car("nova", "Nova", "Mythic", 0, 100, 1.3)
    base_roles(c, (255, 90, 220), rim=(250, 250, 255), rim_mat="M", caliper=(120, 240, 255), light=(255, 240, 255))
    c.role("accent", (60, 20, 90), "P")
    c.role("star", (255, 250, 200), "N")
    c.role("ring", (120, 240, 255), "N")
    b, cab, P = supercar(c, wing=None, roof_role="accent")
    y = b.y
    star_patch(b, y(0.5), P["ride"] + 1.25, 0.7, "star")
    sparkles(c, b, "star", n=22, seed=931, size=(0.05, 0.11), targets=[b, cab])
    orbit(c, (0, 0, 2.0), 5.1, "ring", tilt=(18, 0, 20), r=0.07, beads=4, bead_role="star")
    orbit(c, (0, 0, 2.4), 4.4, "ring", tilt=(-16, 8, -26), r=0.05)
    return c


def seraph():
    c = Car("seraph", "Séraphin", "Mythic", 0, 100, 1.25)
    base_roles(c, (255, 236, 190), rim=(236, 190, 80), rim_mat="M", caliper=(236, 190, 80), light=(255, 250, 225))
    c.role("gold", (236, 190, 80), "M")
    c.role("white", (255, 255, 255), "P")
    c.role("halo", (255, 240, 170), "N")
    b, cab, P = supercar(c, wing="duck", wing_role="paint", stripes=[(0.0, 0.22)], stripe_role="gold")
    y = b.y
    angel_wings(c, (P["W"] / 2 - 0.8, y(0.7), P["belt"] + 0.1), 4.4, 1.9, "white", tip_role="gold", n=7, out=18)
    halo(c, (0, y(0.5), P["roof"] + 1.1), 1.2, "halo", r=0.13)
    sparkles(c, b, "halo", n=12, seed=941)
    return c


def quantum():
    c = Car("quantum", "Quantum", "Secret", 0, 100, 1.0)
    base_roles(c, (120, 255, 240), rim=(16, 20, 30), rim_mat="P", caliper=(255, 80, 220), light=(235, 255, 255))
    c.roles["paint"] = ((120, 255, 240), "M", 0, 0)
    c.role("accent", (14, 18, 30), "P")
    c.role("qa", (255, 80, 220), "N")
    c.role("qb", (130, 255, 245), "N")
    b, cab, P = supercar(c, wing="gt", wing_role="accent", roof_role="accent")
    y = b.y
    side_cracks(c, b, "qa", n=6, seed=951, top=5)
    # trois anneaux d'atome qui tournent autour de la voiture, noyau lumineux sur le toit
    orbit(c, (0, 0, 2.2), 5.2, "qb", tilt=(24, 0, 12), r=0.07, beads=3, bead_role="qa")
    orbit(c, (0, 0, 2.2), 4.9, "qa", tilt=(-28, 10, -20), r=0.06, beads=3, bead_role="qb")
    orbit(c, (0, 0, 2.2), 4.6, "qb", tilt=(4, 30, 40), r=0.05)
    with c.anim("core", "halo", (0, y(0.5), P["roof"] + 1.2), (0, 0, 1), speed=1.4, amp=0.2):
        c.ball((0, y(0.5), P["roof"] + 1.2), 0.42, "qa", segs=14)
        torus(c, (0, y(0.5), P["roof"] + 1.2), 0.7, 0.05, "qb", axis="Z", segs=28, rsegs=4, M=RX(60))
    return c


ALL = [pebble, breeze, dash, metro, tribe, hauler, wagon, swift, rally, thunder, ridge, viper, blade, fang, monarch,
       aurora, tempest, phantom, nova, seraph, quantum]
