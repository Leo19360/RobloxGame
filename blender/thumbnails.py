# Miniatures et icône du jeu, composées avec les vraies voitures (carmesh).
# Usage : blender -b --python blender/thumbnails.py -- <scene> <sortie.png> [largeur hauteur échantillons]
#   scènes : hero (crochet qui attrape une voiture), collection (sept voitures vedettes),
#            race (Grand Prix), icon (icône carrée)
# Rien n'est envoyé sur Roblox par ce script : il écrit seulement des PNG dans assets/store/.
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import carmesh as cm  # noqa: E402
import carmesh_models as m1  # noqa: E402
import carmesh_models2 as m2  # noqa: E402

# Seulement les 116 voitures qui sortent d'un lancer : une miniature ne montre rien qu'on ne puisse pas gagner.
BUILDERS = {fn.__name__: fn for fn in m1.ALL + m2.ALL}
FONT = "C:/Windows/Fonts/impact.ttf"
D2R = math.radians


def lin(c):
    return cm.lin(c)


def mat(name, rgb, emit=0.0, rough=0.5, metal=0.0):
    m = bpy.data.materials.new(name)
    b = cm.principled(m)
    b.inputs["Base Color"].default_value = lin(rgb) + (1,)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if emit:
        b.inputs["Emission Color"].default_value = lin(rgb) + (1,)
        b.inputs["Emission Strength"].default_value = emit
    return m


def link(ob):
    bpy.context.scene.collection.objects.link(ob)
    return ob


def mesh_obj(name, bm, material, smooth=False):
    me = bpy.data.meshes.new(name)
    if smooth:
        for f in bm.faces:
            f.smooth = True
    bm.to_mesh(me)
    bm.free()
    ob = link(bpy.data.objects.new(name, me))
    ob.data.materials.append(material)
    return ob


def box(c, s, material, R=None, bevel=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.scale(bm, vec=Vector(s), verts=bm.verts)
    if bevel:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=2, affect="EDGES")
    ob = mesh_obj("box", bm, material)
    ob.matrix_world = Matrix.Translation(Vector(c)) @ (R or Matrix.Identity(4))
    return ob


def place_car(cid, M):
    """Construit la voiture et la pose avec la matrice M. Renvoie (voiture, longueur, hauteur)."""
    car = BUILDERS[cid]()
    car.finalize(tri_report=False) if "tri_report" in car.finalize.__code__.co_varnames else car.finalize()
    cm.setup_materials(car)
    lo = [1e9] * 3
    hi = [-1e9] * 3
    for key, ob in car.final.items():
        if key.split("__")[0] in getattr(car, "decor_roles", ()):
            continue
        for v in ob.data.vertices:
            for i in range(3):
                lo[i] = min(lo[i], v.co[i])
                hi[i] = max(hi[i], v.co[i])
    for ob in car.final.values():
        if ob.name not in bpy.context.scene.collection.objects:
            try:
                bpy.context.scene.collection.objects.link(ob)
            except RuntimeError:
                pass
        ob.matrix_world = M
    return car, lo, hi


def ground_M(x, y, yaw, z=0.0):
    return Matrix.Translation((x, y, z)) @ Matrix.Rotation(D2R(yaw), 4, "Z")


def camera(loc, target, lens=35):
    cd = bpy.data.cameras.new("cam")
    cam = link(bpy.data.objects.new("cam", cd))
    cam.location = Vector(loc)
    cam.rotation_euler = (Vector(target) - cam.location).to_track_quat("-Z", "Y").to_euler()
    cd.lens = lens
    cd.clip_end = 3000
    bpy.context.scene.camera = cam
    bpy.context.view_layer.update()
    return cam


def cam_child(cam, ob, x, y, d, roll=0.0, scale=1.0):
    """Pose ob devant la caméra : x, y en fraction de la demi-largeur / demi-hauteur visible, à la distance d."""
    scene = bpy.context.scene
    hw = d * 18.0 / cam.data.lens
    hh = hw * scene.render.resolution_y / scene.render.resolution_x
    ob.parent = cam
    ob.matrix_parent_inverse = Matrix.Identity(4)
    ob.location = (x * hw, y * hh, -d)
    ob.rotation_euler = (0, 0, D2R(roll))
    ob.scale = (scale * hw,) * 3
    return ob


def text(cam, s, x, y, size, fill, edge=(18, 18, 26), roll=0.0, d=6.0, align="CENTER", emit=1.0):
    """Titre face caméra : remplissage clair, contour épais sombre, ombre portée."""
    font = bpy.data.fonts.load(FONT) if os.path.exists(FONT) else None
    ring = [(0.045 * math.cos(k * math.pi / 8), 0.045 * math.sin(k * math.pi / 8)) for k in range(16)]
    shadow = [(x_ + 0.05, y_ - 0.07) for x_, y_ in ring]
    unit = size * d * 18.0 / cam.data.lens
    for col, strength, back, shifts in ((fill, emit, 0.0, [(0, 0)]), (edge, 1.0, 0.16, ring), ((0, 0, 0), 0.0, 0.32, shadow)):
        cu = bpy.data.curves.new("txt", "FONT")
        cu.body = s
        cu.align_x = align
        cu.align_y = "CENTER"
        if font:
            cu.font = font
        cu.shear = 0.18
        cu.fill_mode = "BOTH"
        cu.materials.append(emission("txtm", col, strength))
        for sx, sy in shifts:
            ob = link(bpy.data.objects.new("txt", cu))
            cam_child(cam, ob, x, y, d + back, roll, size)
            ob.location.x += sx * unit
            ob.location.y += sy * unit
            no_light(ob)


def emission(name, col, strength):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs[0].default_value = lin(col) + (1,)
    em.inputs[1].default_value = strength
    nt.links.new(em.outputs[0], nt.nodes.new("ShaderNodeOutputMaterial").inputs["Surface"])
    return m


def no_light(ob):
    for attr in ("visible_diffuse", "visible_glossy", "visible_transmission", "visible_shadow"):
        setattr(ob, attr, False)


def sunburst(cam, x, y, c1, c2, d=900.0, rays=14, strength=1.0, glow=None):
    """Rayons alternés derrière tout le reste (plan d'émission face caméra)."""
    for k, col in enumerate((c1, c2)):
        bm = bmesh.new()
        for i in range(rays):
            a0 = (i * 2 + k) * math.pi / rays
            a1 = a0 + math.pi / rays
            v = [bm.verts.new((0, 0, 0)), bm.verts.new((6 * math.cos(a0), 6 * math.sin(a0), 0)), bm.verts.new((6 * math.cos(a1), 6 * math.sin(a1), 0))]
            bm.faces.new(v)
        ob = mesh_obj("burst", bm, emission("burst", col, strength))
        cam_child(cam, ob, x, y, d + k, 8.0, 1.0)
        no_light(ob)
    if glow:
        bm = bmesh.new()
        bmesh.ops.create_circle(bm, cap_ends=True, segments=96, radius=0.32)
        ob = mesh_obj("glow", bm, emission("glow", glow, strength * 1.15))
        cam_child(cam, ob, x, y, d - 2, 0.0, 1.0)
        no_light(ob)


def world(color, strength=1.0):
    w = bpy.data.worlds.new("w")
    bpy.context.scene.world = w
    w.use_nodes = True
    nt = w.node_tree
    bg = next((n for n in nt.nodes if n.type == "BACKGROUND"), None)
    if bg is None:
        bg = nt.nodes.new("ShaderNodeBackground")
        o = next((n for n in nt.nodes if n.type == "OUTPUT_WORLD"), None) or nt.nodes.new("ShaderNodeOutputWorld")
        nt.links.new(bg.outputs[0], o.inputs["Surface"])
    bg.inputs[0].default_value = lin(color) + (1,)
    bg.inputs[1].default_value = strength


def sun(rot, energy=4.0, color=(255, 244, 225), angle=6.0):
    ld = bpy.data.lights.new("sun", "SUN")
    ld.energy = energy
    ld.color = [c / 255 for c in color]
    ld.angle = D2R(angle)
    ob = link(bpy.data.objects.new("sun", ld))
    ob.rotation_euler = tuple(D2R(a) for a in rot)
    return ob


def area(loc, target, energy, size, color=(255, 255, 255)):
    ld = bpy.data.lights.new("a", "AREA")
    ld.energy = energy
    ld.size = size
    ld.color = [c / 255 for c in color]
    ob = link(bpy.data.objects.new("a", ld))
    ob.location = Vector(loc)
    ob.rotation_euler = (Vector(target) - ob.location).to_track_quat("-Z", "Y").to_euler()
    return ob


def hook(M, gold, R=1.9, th=0.42, shank=4.2):
    """Crochet de dépanneuse : tige, grand J, pointe. Origine = fond de la courbe ; plan local XZ."""
    pts = [(-R, 0, R + shank), (-R, 0, R)]
    n = 22
    for i in range(1, n + 1):
        a = math.pi + (math.pi * 1.22) * i / n
        pts.append((R * math.cos(a), 0, R + R * math.sin(a)))
    cu = bpy.data.curves.new("hook", "CURVE")
    cu.dimensions = "3D"
    sp = cu.splines.new("POLY")
    sp.points.add(len(pts) - 1)
    for p, co in zip(sp.points, pts):
        p.co = (co[0], co[1], co[2], 1)
    for i, p in enumerate(sp.points):
        t = i / (len(pts) - 1)
        p.radius = 1.0 if t < 0.8 else max(0.25, 1.0 - (t - 0.8) / 0.2 * 0.75)
    cu.bevel_depth = th
    cu.bevel_resolution = 6
    cu.use_fill_caps = True
    ob = link(bpy.data.objects.new("hook", cu))
    cu.materials.append(gold)
    ob.matrix_world = M
    # anneau du haut
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=28, radius1=th * 1.5, radius2=th * 1.5, depth=0.9)
    col = mesh_obj("collar", bm, gold, smooth=False)
    col.matrix_world = M @ Matrix.Translation((-R, 0, R + shank * 0.82))
    return M @ Vector((-R, 0, R + shank))


def torus_bm(R, r, seg=28, rseg=10):
    bm = bmesh.new()
    rings = []
    for i in range(seg):
        a = 2 * math.pi * i / seg
        ring = []
        for j in range(rseg):
            b = 2 * math.pi * j / rseg
            ring.append(bm.verts.new(((R + r * math.cos(b)) * math.cos(a), (R + r * math.cos(b)) * math.sin(a), r * math.sin(b))))
        rings.append(ring)
    for i in range(seg):
        for j in range(rseg):
            bm.faces.new((rings[i][j], rings[(i + 1) % seg][j], rings[(i + 1) % seg][(j + 1) % rseg], rings[i][(j + 1) % rseg]))
    return bm


def chain(p0, p1, material, R=0.62, r=0.17):
    """Maillons alternés de p0 vers p1."""
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    step = R * 1.55
    n = int(d.length / step)
    q = d.normalized().to_track_quat("X", "Z").to_matrix().to_4x4()
    for i in range(n + 1):
        bm = torus_bm(R, r)
        bmesh.ops.scale(bm, vec=Vector((1.25, 0.8, 1)), verts=bm.verts)
        ob = mesh_obj("link", bm, material, smooth=True)
        ob.matrix_world = Matrix.Translation(p0 + d.normalized() * (i * step)) @ q @ Matrix.Rotation(D2R(90 * (i % 2)), 4, "X")


def road(y0, y1, width, asphalt, paint, lanes=2, x=0.0):
    box((x, (y0 + y1) / 2, -0.25), (width, y1 - y0, 0.5), asphalt)
    for k in (-1, 1):
        box((x + k * (width / 2 - 0.6), (y0 + y1) / 2, 0.02), (0.45, y1 - y0, 0.05), paint)
    for lane in range(1, lanes):
        lx = x - width / 2 + lane * width / lanes
        yy = y0
        while yy < y1:
            box((lx, yy + 2.5, 0.02), (0.4, 5, 0.05), paint)
            yy += 11


def city(xs, y, side_mats, seed=3, depth=18):
    import random
    rnd = random.Random(seed)
    for x in xs:
        w = rnd.uniform(11, 17)
        h = rnd.uniform(14, 34)
        m = rnd.choice(side_mats)
        yb = y + rnd.uniform(-3, 3)
        box((x, yb, h / 2), (w, depth, h), m, bevel=0.4)
        # fenêtres
        win = WIN
        cols = int(w // 3.4)
        rows = int(h // 4.6)
        for i in range(cols):
            for j in range(rows):
                box((x - w / 2 + (i + 0.5) * w / cols, yb - depth / 2 - 0.2, 3.2 + j * 4.4), (1.7, 0.3, 2.3), win)


WIN = None


def setup(res, samples):
    cm.reset_scene()
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = samples
    sc.cycles.use_denoising = True
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.resolution_percentage = 100
    sc.render.film_transparent = False
    sc.render.image_settings.file_format = "PNG"
    try:
        sc.view_settings.view_transform = "Standard"
        sc.view_settings.look = "None"
    except Exception:
        pass
    global WIN
    WIN = mat("win", (150, 215, 255), emit=0.6, rough=0.2)


def hang_matrix(pos, pitch=62, yaw=28, roll=0):
    """Voiture pendue par l'avant : nez en l'air, toit vers la caméra (qui regarde vers +Y)."""
    return Matrix.Translation(pos) @ Matrix.Rotation(D2R(yaw), 4, "Z") @ Matrix.Rotation(D2R(roll), 4, "Y") @ Matrix.Rotation(D2R(pitch), 4, "X") @ Matrix.Rotation(math.pi, 4, "Z")


# ------------------------------------------------------------------ scènes
def scene_hero():
    gold = mat("gold", (255, 196, 40), rough=0.22, metal=1.0)
    steel = mat("steel", (190, 196, 210), rough=0.3, metal=1.0)
    asphalt = mat("asphalt", (58, 62, 74), rough=0.8)
    paint = mat("paint", (245, 245, 245), rough=0.6)
    grass = mat("grass", (96, 200, 92), rough=0.9)
    cam = camera((-6.5, -33, 4.2), (1.5, 0, 9.2), lens=30)
    world((150, 205, 255), 1.1)
    sun((52, 0, -32), 4.2)
    area((-18, -22, 16), (2, 0, 9), 9000, 14, (255, 238, 215))
    area((20, -10, 6), (2, 0, 9), 5000, 12, (170, 210, 255))
    sunburst(cam, 0.16, 0.12, (72, 166, 255), (104, 190, 255), glow=(215, 240, 255))
    box((0, 60, -0.6), (600, 400, 0.2), grass)
    road(-60, 220, 26, asphalt, paint, lanes=2)
    mats = [mat("b%d" % i, c, rough=0.7) for i, c in enumerate(((255, 150, 110), (255, 214, 102), (120, 200, 255), (190, 150, 255), (255, 140, 190), (130, 225, 170)))]
    city([-64, -46, -29], 34, mats, seed=5)
    city([38, 56, 74], 58, mats, seed=9)
    city([-52, -30, 32, 54], 78, mats, seed=2)
    # la vedette : hypercar pendue au crochet
    M = hang_matrix((6.5, 0, 7.0), pitch=58, yaw=30, roll=-6)
    car, lo, hi = place_car("red_rock_v8", M)
    nose = M @ Vector((0.0, lo[1] + 0.9, (lo[2] + hi[2]) * 0.42))
    Mh = Matrix.Translation(nose + Vector((0.6, -4.2, -2.7))) @ Matrix.Rotation(D2R(18), 4, "Z") @ Matrix.Rotation(D2R(-12), 4, "Y")
    top = hook(Mh, gold, R=2.3, th=0.5, shank=4.0)
    chain(top + Vector((0, 0, 0.3)), top + Vector((-13, 6, 22)), steel)
    text(cam, "LANCE LE CROCHET", -0.93, -0.50, 0.215, (255, 255, 255), roll=4, align="LEFT")
    text(cam, "ATTRAPE LA VOITURE !", -0.93, -0.80, 0.150, (255, 214, 50), roll=4, align="LEFT")


def scene_collection():
    floor = mat("floor", (34, 30, 58), rough=0.35)
    cam = camera((0, -52, 20), (0, -4, 7), lens=30)
    world((120, 110, 200), 0.75)
    sun((48, 0, 18), 3.0)
    area((0, -30, 34), (0, 4, 0), 30000, 30, (255, 245, 235))
    area((-40, 0, 10), (0, 4, 2), 9000, 20, (255, 120, 220))
    area((40, 0, 10), (0, 4, 2), 9000, 20, (90, 200, 255))
    sunburst(cam, 0.0, 0.55, (104, 64, 214), (128, 84, 236), glow=(196, 150, 255))
    box((0, 40, -0.3), (700, 500, 0.2), floor)
    rows = [
        (["royal_confection", "emerald_striker", "aether_valkyrie", "snowplow_titan"], 6, 16),
        (["omnipotence_prime", "nebula_drift", "inferno_gt"], -15, 17),
    ]
    for ids, y, gap in rows:
        n = len(ids)
        for i, cid in enumerate(ids):
            x = (i - (n - 1) / 2) * gap
            yaw = -x * 0.55 + 12
            car, lo, hi = place_car(cid, ground_M(x, y + abs(x) * 0.10, yaw))
            rc = cm.RARITY_COLORS.get(car.rarity, (200, 200, 200))
            bm = bmesh.new()
            bmesh.ops.create_cone(bm, cap_ends=True, segments=48, radius1=6.2, radius2=6.2, depth=0.16)
            ob = mesh_obj("ring", bm, mat("ring_" + cid, rc, emit=2.6))
            ob.location = (x, y + abs(x) * 0.10, -0.12)
            bm = bmesh.new()
            bmesh.ops.create_cone(bm, cap_ends=True, segments=48, radius1=5.8, radius2=5.8, depth=0.2)
            ob = mesh_obj("pad", bm, mat("pad_" + cid, (52, 48, 84), rough=0.4))
            ob.location = (x, y + abs(x) * 0.10, -0.10)
    text(cam, "116 VOITURES", 0.0, 0.80, 0.170, (255, 255, 255), roll=0)
    text(cam, "À COLLECTIONNER", 0.0, 0.58, 0.105, (255, 214, 50), roll=0)


def scene_race():
    asphalt = mat("asphalt", (52, 54, 66), rough=0.75)
    paint = mat("paint", (245, 245, 245), rough=0.6)
    red = mat("red", (232, 54, 60), rough=0.5)
    grass = mat("grass", (88, 196, 96), rough=0.9)
    black = mat("black", (22, 22, 26), rough=0.5)
    cam = camera((8.5, -21, 2.3), (-1.0, 4, 2.6), lens=24)
    world((255, 190, 130), 1.0)
    sun((62, 0, 35), 4.0, (255, 226, 190))
    area((14, -24, 12), (0, 0, 2), 8000, 14, (255, 240, 220))
    area((-22, -6, 6), (0, 0, 2), 5000, 12, (255, 150, 90))
    sunburst(cam, -0.2, 0.2, (255, 150, 60), (255, 176, 84), glow=(255, 232, 170))
    box((0, 150, -0.6), (900, 700, 0.2), grass)
    road(-80, 400, 36, asphalt, paint, lanes=3)
    # vibreurs rouges et blancs
    for k in (-1, 1):
        yy = -80
        i = 0
        while yy < 300:
            box((k * 19.2, yy + 3, 0.05), (2.2, 6, 0.3), red if i % 2 else paint)
            yy += 6
            i += 1
    # portique d'arrivée à damier
    for k in (-1, 1):
        box((k * 21, 46, 8), (1.6, 1.6, 16), black, bevel=0.2)
    for i in range(14):
        for j in range(2):
            box((-19.5 + i * 3, 46, 13.6 + j * 2.2), (3, 0.9, 2.2), paint if (i + j) % 2 else black)
    # tribunes simples
    mats = [mat("s%d" % i, c, rough=0.7) for i, c in enumerate(((255, 120, 110), (120, 190, 255), (255, 214, 102), (200, 160, 255)))]
    city([-58, -42, -78], 70, mats, seed=11, depth=22)
    city([44, 62, 82], 84, mats, seed=4, depth=22)
    place_car("emerald_striker", ground_M(1.5, -6, 6))
    place_car("omnipotence_prime", ground_M(-10.5, 6, 3))
    place_car("glacier_drift", ground_M(11.5, 12, -4))
    place_car("red_rock_v8", ground_M(-2, 26, 2))
    # traits de vitesse
    streak = mat("streak", (255, 255, 255), emit=3.0)
    import random
    rnd = random.Random(7)
    for _ in range(26):
        x = rnd.choice((-1, 1)) * rnd.uniform(21, 27)
        y = rnd.uniform(5, 60)
        box((x, y, rnd.uniform(0.3, 4.5)), (0.07, rnd.uniform(5, 13), 0.07), streak)
    text(cam, "GRAND PRIX", -0.93, 0.74, 0.230, (255, 255, 255), roll=-4, align="LEFT")
    text(cam, "FAIS LA COURSE AVEC TES VOITURES", -0.93, 0.46, 0.098, (255, 214, 50), roll=-4, align="LEFT")


def scene_icon():
    gold = mat("gold", (255, 196, 40), rough=0.22, metal=1.0)
    steel = mat("steel", (190, 196, 210), rough=0.3, metal=1.0)
    cam = camera((-3, -30, 6), (1.6, 0, 5.4), lens=44)
    world((150, 205, 255), 1.15)
    sun((50, 0, -30), 4.0)
    area((-16, -20, 16), (0, 0, 7), 9000, 14, (255, 238, 215))
    area((18, -10, 4), (0, 0, 7), 5000, 12, (170, 210, 255))
    sunburst(cam, 0.0, 0.0, (255, 170, 40), (255, 196, 70), glow=(255, 240, 190), rays=12)
    M = hang_matrix((1.2, 0, 1.6), pitch=60, yaw=30, roll=-6)
    car, lo, hi = place_car("nebula_drift", M)
    nose = M @ Vector((0.0, lo[1] + 0.9, (lo[2] + hi[2]) * 0.42))
    Mh = Matrix.Translation(nose + Vector((0.6, -4.2, -2.7))) @ Matrix.Rotation(D2R(18), 4, "Z") @ Matrix.Rotation(D2R(-12), 4, "Y")
    top = hook(Mh, gold, R=2.3, th=0.5, shank=3.6)
    chain(top + Vector((0, 0, 0.3)), top + Vector((-5, 3, 16)), steel)


SCENES = {"hero": scene_hero, "collection": scene_collection, "race": scene_race, "icon": scene_icon}


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    name, out = args[0], args[1]
    w = int(args[2]) if len(args) > 2 else 1920
    h = int(args[3]) if len(args) > 3 else 1080
    samples = int(args[4]) if len(args) > 4 else 96
    setup((w, h), samples)
    SCENES[name]()
    bpy.context.scene.render.filepath = out
    bpy.ops.render.render(write_still=True)
    print("ECRIT", out, flush=True)


if __name__ == "__main__":
    main()
