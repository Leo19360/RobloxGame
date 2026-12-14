# Throw the Car - kit de décor de la map (style "blocs low-poly" de l'image de référence).
# Lance dans Blender (onglet Scripting > Ouvrir > Exécuter). Génère la collection ThrowCar_kit et
# exporte assets/throwcar_kit.fbx + assets/throwcar_kit_palette.png + assets/throwcar_kit_meta.json.
#
# Conventions :
#   * 1 unité Blender = 1 stud. X = largeur, Y = profondeur (face avant = -Y), Z = haut.
#   * Chaque objet est recentré : centre de sa boîte en X/Y = 0, bas à Z = 0.
#   * Une seule texture-palette (couleurs plates, filtrage "Closest") pour tout le kit.
#   * <Nom>_Glow = partie lumineuse du même objet (lave, cristaux...) : passée en Neon dans Roblox.
import bpy, bmesh, json, math, os, random
from mathutils import Vector, Matrix

OUT = r"D:\Claude_rblx\assets"
COLL = "ThrowCar_kit"
random.seed(7)

PAL = [
    "6CC24A", "4E9A3A", "8A5A3A", "9B6B43", "6B4428", "C9C2B6", "9A938A", "5E5A58",  # 0-7
    "F4F4F2", "EAF4FF", "A8DDF5", "6FB8E8", "E8B878", "C8643C", "9C4426", "E08A4C",  # 8-15
    "FF7A1C", "FFD23C", "2E2A30", "4A444C", "9B5BDB", "6A3AA8", "2BB5A5", "FF8FC8",  # 16-23
    "FFC6E2", "FFF0D2", "6B3A22", "C27A3A", "8FF0C8", "D83A3A", "FFC21E", "D89A10",  # 24-31
    "1E1E22", "7A7E88", "9FD8F0", "3A7BD8", "1C2450", "2E3A78", "E8B84A", "FFE08A",  # 32-39
    "5CF0FF", "6E8A4A", "5A4A3E", "FF8A2A", "2A2A2E", "D0D4DC", "FFFFFF", "2F7A4A",  # 40-47
]
(GRASS, GRASS_D, DIRT, WOOD, WOOD_D, STONE_L, STONE, STONE_D,
 WHITE, SNOW, ICE, ICE_D, SAND, RED_ROCK, RED_ROCK_D, ORANGE_ROCK,
 LAVA, LAVA_Y, BASALT, BASALT_M, PURPLE, PURPLE_D, TEAL, PINK,
 PINK_L, CREAM, CHOCO, GINGER, MINT, RED, YELLOW, YELLOW_D,
 BLACK, GREY, GLASS, BLUE, NAVY, NAVY_L, GOLD, GOLD_L,
 CYAN, MOSS, DEAD, ORANGE, RUBBER, CHROME, PURE, PINE) = range(48)
N = len(PAL)


# ------------------------------------------------------------------ palette et matériau
def palette_material():
    name = "ThrowCar_palette"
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
    img.filepath_raw = os.path.join(OUT, "throwcar_kit_palette.png")
    img.file_format = "PNG"
    img.save()
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tex = next((n for n in nt.nodes if n.type == "TEX_IMAGE"), None) or nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    tex.interpolation = "Closest"
    nt.links.new(tex.outputs[0], bsdf.inputs[0])
    return mat


# ------------------------------------------------------------------ primitives (bmesh)
def _paint(verts, col):
    for f in {f for v in verts for f in v.link_faces}:
        f.material_index = col


def _place(bm, verts, center, rot=None, scale=None):
    m = Matrix.Translation(Vector(center))
    if rot:
        m = m @ rot
    if scale:
        m = m @ Matrix.Diagonal((scale[0], scale[1], scale[2], 1))
    bmesh.ops.transform(bm, matrix=m, verts=verts)


def R(x=0, y=0, z=0):
    return (Matrix.Rotation(math.radians(z), 4, "Z") @ Matrix.Rotation(math.radians(y), 4, "Y")
            @ Matrix.Rotation(math.radians(x), 4, "X"))


def box(bm, c, s, col, rot=None):
    v = bmesh.ops.create_cube(bm, size=1.0)["verts"]
    _place(bm, v, c, rot, s)
    _paint(v, col)
    return v


def cyl(bm, c, r, h, col, segs=10, r2=None, rot=None):
    """Cylindre (ou cône si r2) debout sur Z, base au centre c (z = base)."""
    v = bmesh.ops.create_cone(bm, cap_ends=True, segments=segs, radius1=r, radius2=r if r2 is None else r2, depth=h)["verts"]
    bmesh.ops.translate(bm, vec=Vector((0, 0, h / 2)), verts=v)
    _place(bm, v, c, rot)
    _paint(v, col)
    return v


def ball(bm, c, r, col, sub=1, scale=(1, 1, 1), rot=None):
    v = bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1.0)["verts"]
    _place(bm, v, c, rot, (r * scale[0], r * scale[1], r * scale[2]))
    _paint(v, col)
    return v


def oriented_box(bm, c, s, col, xa, za):
    """Boîte orientée : longueur s[2] le long de za, largeur s[0] le long de xa."""
    za = Vector(za).normalized()
    xa = (Vector(xa) - za * Vector(xa).dot(za)).normalized()
    ya = za.cross(xa)
    rot = Matrix((xa, ya, za)).transposed().to_4x4()
    return box(bm, c, s, col, rot)


def prism(bm, tri, x0, x1, col):
    """Prisme triangulaire : triangle tri = [(y, z) x3] extrudé de x0 à x1."""
    a = [bm.verts.new((x0, y, z)) for y, z in tri]
    b = [bm.verts.new((x1, y, z)) for y, z in tri]
    fs = [bm.faces.new(list(reversed(a))), bm.faces.new(b)]
    for i in range(3):
        j = (i + 1) % 3
        fs.append(bm.faces.new([a[i], a[j], b[j], b[i]]))
    for f in fs:
        f.material_index = col
    bmesh.ops.recalc_face_normals(bm, faces=fs)
    return a + b


def jitter(bm, verts, amount):
    for v in verts:
        v.co += Vector((random.uniform(-amount, amount), random.uniform(-amount, amount), random.uniform(-amount, amount)))


def arch(bm, c, radius, thick, depth, col, segs=12, legs=0.0, rot=None):
    """Arche en demi-cercle (dans le plan XZ) posée sur deux pieds de hauteur legs."""
    out = []
    for i in range(segs):
        a0 = math.pi * i / segs
        a1 = math.pi * (i + 1) / segs
        am = (a0 + a1) / 2
        seg_len = 2 * radius * math.sin((a1 - a0) / 2) + 0.15
        p = (math.cos(am) * radius, 0, legs + math.sin(am) * radius)
        out += box(bm, p, (thick, depth, seg_len), col, R(y=-math.degrees(am)))
    if legs > 0:
        out += box(bm, (radius, 0, legs / 2), (thick, depth, legs), col)
        out += box(bm, (-radius, 0, legs / 2), (thick, depth, legs), col)
    _place(bm, out, c, rot)
    return out


# ------------------------------------------------------------------ modèles
MODELS = {}


def model(name, glow=False):
    def deco(fn):
        MODELS[name] = (fn, glow)
        return fn
    return deco


# --- hub
@model("TowTruck")
def tow_truck(bm, g):
    # Dépanneuse jaune : cabine avant (-Y), plateau, grue avec treuil, crochet.
    L, W = 22.0, 7.4
    box(bm, (0, 0, 2.2), (W, L, 1.4), YELLOW_D)                                  # châssis
    box(bm, (0, -7.4, 5.0), (W, 6.8, 4.4), YELLOW)                               # cabine
    box(bm, (0, -8.6, 7.6), (W - 0.4, 4.2, 1.0), YELLOW)                         # toit
    box(bm, (0, -11.0, 5.4), (W - 0.6, 0.3, 2.4), GLASS, R(x=18))                # pare-brise
    for s in (-1, 1):
        box(bm, (s * W / 2, -8.2, 5.6), (0.25, 3.0, 2.0), GLASS)                 # vitres
        box(bm, (s * (W / 2 + 0.5), -10.6, 6.2), (0.3, 0.6, 1.0), BLACK)         # rétros
    box(bm, (0, -11.1, 3.0), (W - 1.2, 0.5, 1.6), CHROME)                        # calandre
    box(bm, (0, -11.6, 1.8), (W + 0.4, 0.8, 0.8), GREY)                          # pare-chocs
    for s in (-1, 1):
        box(bm, (s * 2.6, -11.3, 3.4), (1.0, 0.3, 0.7), PURE)                    # phares
    box(bm, (0, -9.0, 8.4), (3.4, 0.8, 0.6), ORANGE)                             # gyrophare
    box(bm, (0, 2.8, 3.3), (W, 13, 0.8), GREY)                                   # plateau
    for s in (-1, 1):
        box(bm, (s * (W / 2 - 0.3), 2.8, 4.4), (0.5, 13, 1.6), YELLOW)           # ridelles
    # roues
    for y in (-7.8, 3.0, 7.0):
        for s in (-1, 1):
            cyl(bm, (s * (W / 2 + 0.2), y, 1.6), 1.6, 1.2, RUBBER, 14, rot=R(y=90))
            cyl(bm, (s * (W / 2 + 0.85), y, 1.6), 0.8, 0.2, CHROME, 10, rot=R(y=90))
    # tourelle, treuil et flèche de grue
    cyl(bm, (0, 6.4, 3.7), 1.8, 1.2, BLACK, 12)
    cyl(bm, (0, 6.4, 5.4), 1.2, 3.2, YELLOW_D, 12, rot=R(y=90))                  # tambour du treuil
    cyl(bm, (0, 6.4, 5.4), 1.3, 0.5, GREY, 12, rot=R(y=90))
    a = math.radians(38)
    head = Vector((0, 6.4 + math.sin(a) * 10.4, 5.4 + math.cos(a) * 10.4))
    box(bm, (0, 6.4 + math.sin(a) * 5.2, 5.4 + math.cos(a) * 5.2), (1.4, 1.2, 10.4), YELLOW, R(x=-38))   # flèche vers l'arrière
    box(bm, (0, 7.2, 7.4), (0.8, 0.8, 4.4), YELLOW_D, R(x=20))                                          # vérin
    box(bm, head, (1.8, 1.8, 1.8), YELLOW_D)                                                             # tête de flèche
    cyl(bm, head + Vector((0, 0.95, 0)), 0.7, 0.6, BLACK, 10, rot=R(x=90))                               # poulie
    box(bm, head + Vector((0, 1.3, -4.2)), (0.18, 0.18, 8.0), BLACK)                                     # câble
    # crochet qui pend derrière la dépanneuse
    hk = head + Vector((0, 1.3, -8.6))
    box(bm, hk + Vector((0, 0, 0.5)), (0.7, 0.7, 1.0), GREY)
    cyl(bm, hk + Vector((0, 0.3, -0.6)), 1.0, 0.5, CHROME, 12, r2=0.5, rot=R(y=90))
    box(bm, hk + Vector((0, -0.4, -0.9)), (0.4, 1.0, 0.4), CHROME)
    # bandes réfléchissantes
    box(bm, (0, 9.35, 2.4), (W - 0.4, 0.2, 1.0), RED)


@model("GasStation")
def gas_station(bm, g):
    # Auvent rouge et blanc sur 4 piliers, 2 îlots de pompes, boutique au fond
    box(bm, (0, 0, 0.3), (30, 22, 0.6), STONE_L)
    for x in (-10, 10):
        for y in (-5, 5):
            box(bm, (x, y, 5), (1.2, 1.2, 9.6), WHITE)
    box(bm, (0, 0, 10.2), (30, 16, 1.2), WHITE)
    box(bm, (0, 0, 11.3), (30.4, 16.4, 1.0), RED)
    for x in (-6, 6):
        box(bm, (x, 0, 0.9), (4, 2.4, 0.6), STONE)
        for dx in (-1, 1):
            box(bm, (x + dx * 1.1, 0, 2.6), (1.2, 1.0, 3.0), RED if dx < 0 else BLUE)
            box(bm, (x + dx * 1.1, -0.52, 3.2), (0.8, 0.1, 0.8), BLACK)
    # boutique
    box(bm, (0, 8.5, 4), (22, 7, 7.4), WHITE)
    box(bm, (0, 8.5, 8.2), (23, 8, 1.0), RED)
    box(bm, (-3, 4.95, 3.4), (10, 0.2, 4.4), GLASS)
    box(bm, (6, 4.95, 2.8), (3.2, 0.2, 5.0), GLASS)
    # totem du prix
    box(bm, (13.5, -9, 6), (0.8, 0.8, 12), GREY)
    box(bm, (13.5, -9, 12.5), (3.6, 1.0, 4.4), RED)
    box(bm, (13.5, -9.55, 12.5), (2.8, 0.1, 3.4), YELLOW)


@model("Garage")
def garage(bm, g):
    # Atelier de dépannage : grand volume gris foncé, 2 portes, enseigne jaune
    box(bm, (0, 0, 6), (24, 16, 12), GREY)
    box(bm, (0, 0, 12.4), (25, 17, 0.8), STONE_D)
    for x in (-5.6, 5.6):
        box(bm, (x, -8.05, 4), (8.4, 0.3, 8), STONE_D)
        for i in range(7):
            box(bm, (x, -8.2, 0.9 + i * 1.1), (8.2, 0.12, 0.2), STONE)
    box(bm, (0, -8.4, 10.2), (14, 0.5, 2.6), YELLOW)
    box(bm, (0, -8.7, 10.2), (12.4, 0.2, 1.8), BLACK)
    box(bm, (11.9, -4, 2.6), (0.4, 3, 5.2), GLASS)
    for x in (-10, 10):
        box(bm, (x, -8.3, 6), (1.0, 0.6, 12), YELLOW_D)


@model("Shop")
def shop(bm, g):
    # Boutique bleue au toit jaune avec vitrine et auvent
    box(bm, (0, 0, 4), (16, 12, 8), BLUE)
    box(bm, (0, 0, 8.6), (17.4, 13.4, 1.2), YELLOW)
    box(bm, (0, 0, 9.6), (12, 9, 1.0), YELLOW_D)
    box(bm, (-2.5, -6.05, 3.6), (8, 0.2, 4.6), GLASS)
    box(bm, (4.6, -6.05, 2.8), (3, 0.2, 5.4), WHITE)
    for i in range(6):
        box(bm, (-7 + i * 2.8 + 1.4, -7.4, 6.4), (2.8, 2.8, 0.25), RED if i % 2 == 0 else WHITE, R(x=-20))
    box(bm, (0, -6.3, 7.4), (8, 0.3, 1.4), WHITE)


@model("Grandstand")
def grandstand(bm, g):
    # Tribune de 30 de long : gradins, sièges rouges et bleus, toit incliné
    L = 30
    for row in range(4):
        box(bm, (0, row * 2.2, 0.8 + row * 1.4), (L, 2.2, 1.6 + row * 2.8 if row == 0 else 1.4), STONE_L)
        box(bm, (0, row * 2.2, 0.8 + row * 1.4 - 0.7 * (row > 0)), (L, 2.2, 1.6 + row * 1.4), STONE_L)
        for k in range(12):
            box(bm, (-L / 2 + 1.25 + k * 2.5, row * 2.2 - 0.3, 2.0 + row * 1.4), (1.6, 1.0, 0.9), RED if (k + row) % 2 == 0 else BLUE)
    for x in (-L / 2 + 0.5, L / 2 - 0.5):
        box(bm, (x, 8.2, 6), (0.6, 0.6, 12), GREY)
        box(bm, (x, -1.2, 5), (0.5, 0.5, 10), GREY)
    box(bm, (0, 3.5, 11), (L + 1, 11, 0.6), RED, R(x=-8))
    box(bm, (0, 9.0, 3.5), (L, 0.6, 7), STONE)


@model("Pine")
def pine(bm, g):
    cyl(bm, (0, 0, 0), 0.7, 3, WOOD_D, 6)
    for i, (r, z) in enumerate(((4.2, 2.4), (3.3, 5.4), (2.3, 8.2))):
        v = cyl(bm, (0, 0, z), r, 3.8, PINE if i != 1 else GRASS_D, 7, r2=0.2)
        jitter(bm, v, 0.18)


@model("TreeRound")
def tree_round(bm, g):
    cyl(bm, (0, 0, 0), 0.8, 5, WOOD, 6)
    ball(bm, (0, 0, 7.6), 4.2, GRASS, 1, (1, 1, 0.9))
    ball(bm, (2.4, 1.2, 6.6), 2.6, GRASS_D, 1)
    ball(bm, (-2.2, -1.0, 7.0), 2.8, GRASS, 1)


@model("Fence")
def fence(bm, g):
    for x in (-3, 3):
        box(bm, (x, 0, 1.6), (0.5, 0.5, 3.2), WHITE)
    for z in (1.2, 2.6):
        box(bm, (0, 0, z), (6.6, 0.25, 0.5), WHITE)


@model("Billboard")
def billboard(bm, g):
    for x in (-4, 4):
        box(bm, (x, 0.4, 5), (0.6, 0.6, 10), GREY)
    box(bm, (0, 0, 13), (14, 0.8, 7), PURE)
    box(bm, (0, -0.45, 13), (12.8, 0.1, 5.8), YELLOW)
    box(bm, (0, 0.6, 9.3), (14, 1.6, 0.3), STONE_D)


@model("Checker")
def checker(bm, g):
    # Grand disque à damier du hub
    n = 8
    for i in range(n):
        for j in range(n):
            x = -n / 2 * 3 + 1.5 + i * 3
            y = -n / 2 * 3 + 1.5 + j * 3
            if x * x + y * y <= (n * 1.5) ** 2:
                box(bm, (x, y, 0.2), (3, 3, 0.4), WHITE if (i + j) % 2 == 0 else BLACK)
    cyl(bm, (0, 0, 0), n * 1.5 + 0.8, 0.3, STONE_D, 24)


# --- désert
@model("Mesa")
def mesa(bm, g):
    # Butte rocheuse en strates
    layers = [(16, 13, 6, RED_ROCK_D), (14, 11.5, 6, RED_ROCK), (12.5, 10, 5, ORANGE_ROCK), (11, 9.5, 5, RED_ROCK), (11.6, 10.2, 1.2, SAND)]
    z = 0
    for w, d, h, c in layers:
        v = box(bm, (random.uniform(-0.6, 0.6), random.uniform(-0.6, 0.6), z + h / 2), (w, d, h), c)
        jitter(bm, v, 0.5)
        z += h
    for _ in range(4):
        a = random.uniform(0, 6.28)
        v = box(bm, (math.cos(a) * 8, math.sin(a) * 7, 1.5), (4, 4, 3), RED_ROCK_D, R(z=random.uniform(0, 90)))
        jitter(bm, v, 0.4)


@model("Hoodoo")
def hoodoo(bm, g):
    # Grande aiguille rocheuse (cheminée de fée)
    z = 0
    for i, (w, h) in enumerate(((9, 6), (7, 7), (5.4, 8), (6.6, 5), (4.6, 4))):
        v = box(bm, (random.uniform(-0.5, 0.5), random.uniform(-0.5, 0.5), z + h / 2), (w, w * 0.9, h), (RED_ROCK, ORANGE_ROCK, RED_ROCK_D)[i % 3], R(z=i * 9))
        jitter(bm, v, 0.4)
        z += h


@model("Cactus")
def cactus(bm, g):
    cyl(bm, (0, 0, 0), 0.9, 8, GRASS_D, 8)
    ball(bm, (0, 0, 8), 0.9, GRASS_D, 1)
    for s, h in ((-1, 3.2), (1, 4.6)):
        box(bm, (s * 1.6, 0, h), (2.2, 1.3, 1.3), GRASS_D)
        cyl(bm, (s * 2.4, 0, h), 0.65, 3.2, GRASS_D, 8)
        ball(bm, (s * 2.4, 0, h + 3.2), 0.65, GRASS_D, 1)
    cyl(bm, (0, 0, 8.6), 0.4, 0.6, PINK, 6)


@model("DesertRock")
def desert_rock(bm, g):
    for i in range(3):
        v = box(bm, (i * 2.2 - 2, random.uniform(-1, 1), 1.2 + (i == 1) * 0.6), (3.4, 3, 2.4 + (i == 1) * 1.4), (RED_ROCK, ORANGE_ROCK, RED_ROCK_D)[i], R(z=random.uniform(0, 40)))
        jitter(bm, v, 0.35)


# --- glace
@model("SnowPine")
def snow_pine(bm, g):
    cyl(bm, (0, 0, 0), 0.7, 3, WOOD_D, 6)
    for r, z in ((4.0, 2.4), (3.1, 5.4), (2.2, 8.2)):
        cyl(bm, (0, 0, z), r, 3.8, PINE, 7, r2=0.2)
        cyl(bm, (0, 0, z + 1.6), r * 0.62, 1.6, SNOW, 7, r2=0.2)


@model("IceBlocks")
def ice_blocks(bm, g):
    for i in range(6):
        s = random.uniform(2.4, 4.6)
        v = box(bm, (random.uniform(-4, 4), random.uniform(-3, 3), s / 2 + (i > 3) * 2.5), (s, s, s), ICE if i % 2 else ICE_D, R(z=random.uniform(0, 90), x=random.uniform(-8, 8)))
        jitter(bm, v, 0.12)
    box(bm, (0, 0, 0.3), (11, 9, 0.6), SNOW)


@model("IceCliff")
def ice_cliff(bm, g):
    for i in range(5):
        h = random.uniform(8, 15)
        v = box(bm, (-8 + i * 4, random.uniform(-1, 1), h / 2), (4.4, 6, h), ICE if i % 2 else ICE_D)
        jitter(bm, v, 0.3)
        box(bm, (-8 + i * 4, 0, h + 0.4), (4.8, 6.4, 1.0), SNOW)


@model("Snowman")
def snowman(bm, g):
    ball(bm, (0, 0, 1.8), 1.9, SNOW, 2)
    ball(bm, (0, 0, 4.6), 1.4, SNOW, 2)
    ball(bm, (0, 0, 6.8), 1.0, SNOW, 2)
    cyl(bm, (0, -1.0, 6.9), 0.2, 1.0, ORANGE, 6, r2=0.02, rot=R(x=90))
    cyl(bm, (0, 0, 7.6), 1.0, 0.25, BLACK, 10)
    cyl(bm, (0, 0, 7.8), 0.7, 1.2, BLACK, 10)
    box(bm, (0, 0, 5.6), (2.8, 2.8, 0.5), RED)


# --- volcan
@model("Volcano", glow=True)
def volcano(bm, g):
    R0, R1, H = 20.0, 5.5, 24.0
    v = cyl(bm, (0, 0, 0), R0, H, BASALT, 14, r2=R1)
    jitter(bm, v, 0.7)
    v = cyl(bm, (0, 0, 0), R0 + 3, 4, BASALT_M, 14, r2=R0 - 1)
    jitter(bm, v, 0.6)
    # lèvre du cratère
    for k in range(10):
        ar = math.radians(k * 36)
        b = box(bm, (math.cos(ar) * (R1 - 0.6), math.sin(ar) * (R1 - 0.6), H + 0.4), (3.2, 1.6, 2.0), BASALT_M, R(z=k * 36 + 90))
        jitter(bm, b, 0.25)
    cyl(g, (0, 0, H - 0.6), R1 - 1.2, 0.9, LAVA, 12)                           # lave du cratère
    cyl(g, (0, 0, H - 0.2), R1 - 2.6, 0.9, LAVA_Y, 10)
    # coulées : rubans posés sur la pente
    slope = math.atan2(H, R0 - R1)
    for a0, w in ((25, 2.4), (150, 1.8), (255, 2.2)):
        ar = math.radians(a0)
        out = Vector((math.cos(ar), math.sin(ar), 0))
        tangent = Vector((-math.sin(ar), math.cos(ar), 0))
        down = (out * math.cos(slope) - Vector((0, 0, 1)) * math.sin(slope)).normalized()
        normal = (out * math.sin(slope) + Vector((0, 0, 1)) * math.cos(slope)).normalized()
        n = 6
        L = math.hypot(H, R0 - R1)
        for k in range(n):
            t = (k + 0.5) / n
            wiggle = math.sin(k * 1.7 + a0) * 1.2
            p = Vector((math.cos(ar) * R1, math.sin(ar) * R1, H)) + down * (t * L) + tangent * wiggle + normal * 0.25
            oriented_box(g, p, (w * (0.8 + t * 0.6), 0.5, L / n + 0.6), LAVA if k % 2 else LAVA_Y, tangent, down)
        # flaque de lave au pied
        cyl(g, (math.cos(ar) * (R0 + 2), math.sin(ar) * (R0 + 2), 0), 3.4, 0.5, LAVA, 10)


@model("LavaRock", glow=True)
def lava_rock(bm, g):
    for i in range(3):
        v = box(bm, (i * 2.4 - 2.4, random.uniform(-1, 1), 1.4), (3.4, 3.2, 2.8), BASALT if i % 2 else BASALT_M, R(z=random.uniform(0, 60)))
        jitter(bm, v, 0.4)
    box(g, (0, 0, 0.15), (9, 1.2, 0.3), LAVA)


# --- forêt de champignons
@model("Mushroom")
def mushroom(bm, g):
    cyl(bm, (0, 0, 0), 1.8, 9, CREAM, 10, r2=1.3)
    v = ball(bm, (0, 0, 10.5), 7, PURPLE, 2, (1, 1, 0.55))
    for p in v:
        if p.co.z < 9.6:
            p.co.z = 9.6
    cyl(bm, (0, 0, 9.0), 6.6, 0.9, PURPLE_D, 14)
    for a in range(0, 360, 60):
        ar = math.radians(a + 15)
        ball(bm, (math.cos(ar) * 4.2, math.sin(ar) * 4.2, 12.4), 0.9, PURE, 1)
    ball(bm, (0, 0, 14.0), 1.1, PURE, 1)


@model("MushroomSmall")
def mushroom_small(bm, g):
    for i, (x, y, h, r, c) in enumerate(((0, 0, 4, 3, TEAL), (3.4, 1.2, 2.4, 1.8, PINK), (-2.6, 2, 1.8, 1.4, PURPLE))):
        cyl(bm, (x, y, 0), r * 0.3, h, CREAM, 8)
        v = ball(bm, (x, y, h + 0.2), r, c, 1, (1, 1, 0.5))
        for p in v:
            p.co.z = max(p.co.z, h - 0.1)


@model("Crystal", glow=True)
def crystal(bm, g):
    box(bm, (0, 0, 0.6), (5, 4, 1.2), BASALT_M)
    for i in range(5):
        h = 7 if i == 0 else random.uniform(3, 5)
        a = math.radians(i * 72)
        r = 0 if i == 0 else 1.5
        cyl(g, (math.cos(a) * r, math.sin(a) * r, 0.8), 0.9 if i == 0 else 0.6, h, PURPLE if i % 2 else CYAN, 6, r2=0.05,
            rot=R(x=random.uniform(-20, 20), y=random.uniform(-20, 20)))


@model("Palm")
def palm(bm, g):
    for i in range(6):
        cyl(bm, (i * 0.25, 0, i * 2), 0.75 - i * 0.04, 2.1, WOOD if i % 2 else WOOD_D, 7)
    for k in range(7):
        a = k * 360 / 7
        box(bm, (1.5, 0, 12.2), (7, 1.6, 0.3), GRASS if k % 2 else GRASS_D, R(z=a) @ Matrix.Translation((3, 0, 0)) @ R(y=22))


# --- pays des bonbons
@model("Cupcake")
def cupcake(bm, g):
    cyl(bm, (0, 0, 0), 4, 5, PINK, 12, r2=5)
    for a in range(0, 360, 30):
        ar = math.radians(a)
        box(bm, (math.cos(ar) * 4.4, math.sin(ar) * 4.4, 2.5), (0.5, 0.8, 5), PINK_L, R(z=a))
    for i, (r, z) in enumerate(((5.2, 5.4), (4.2, 7.0), (3.0, 8.4), (1.8, 9.6))):
        ball(bm, (0, 0, z), r, CREAM if i % 2 else PINK_L, 1, (1, 1, 0.45))
    ball(bm, (0, 0, 11), 1.1, RED, 2)
    for _ in range(10):
        a = random.uniform(0, 6.28)
        box(bm, (math.cos(a) * 3.6, math.sin(a) * 3.6, 7.2), (0.3, 0.9, 0.3), (YELLOW, MINT, BLUE)[_ % 3], R(z=random.uniform(0, 180), x=60))


@model("GingerHouse")
def ginger_house(bm, g):
    box(bm, (0, 0, 4), (12, 10, 8), GINGER)
    for s in (-1, 1):
        box(bm, (0, s * 2.8, 10.4), (13, 6.6, 1.2), CHOCO, R(x=s * 38))
        box(bm, (0, s * 2.85, 11.0), (13.2, 6.4, 0.4), PURE, R(x=s * 38))
    box(bm, (0, 0, 12.4), (13.4, 1.0, 0.8), PINK)
    box(bm, (0, -5.05, 2.6), (3, 0.3, 5.2), CHOCO)
    for x in (-4, 4):
        box(bm, (x, -5.05, 5), (2.4, 0.3, 2.4), YELLOW)
        box(bm, (x, -5.2, 5), (2.8, 0.1, 0.3), PURE)
        box(bm, (x, -5.2, 5), (0.3, 0.1, 2.8), PURE)
    for i in range(6):
        ball(bm, (-5 + i * 2, -5.2, 0.6), 0.6, (RED, MINT, YELLOW)[i % 3], 1)
    box(bm, (4, 2, 13), (1.6, 1.6, 4), PINK)


@model("Lollipop")
def lollipop(bm, g):
    cyl(bm, (0, 0, 0), 0.35, 9, PURE, 6)
    cyl(bm, (0, 0, 11.5), 3.0, 0.9, PINK, 16, rot=R(x=90))
    cyl(bm, (0, -0.1, 11.5), 2.1, 0.95, PURE, 16, rot=R(x=90))
    cyl(bm, (0, -0.15, 11.5), 1.2, 1.0, YELLOW, 16, rot=R(x=90))


@model("CandyCane")
def candy_cane(bm, g):
    for i in range(7):
        cyl(bm, (0, 0, i * 1.4), 0.6, 1.4, RED if i % 2 else PURE, 8)
    for i in range(5):
        a = math.radians(i * 45)
        cyl(bm, (-1.6 + math.cos(a) * 1.6, 0, 9.8 + math.sin(a) * 1.6), 0.6, 1.4, RED if i % 2 else PURE, 8, rot=R(y=-math.degrees(a)))


# --- ruines
@model("Column")
def column(bm, g):
    box(bm, (0, 0, 0.6), (4.4, 4.4, 1.2), STONE_L)
    v = cyl(bm, (0, 0, 1.2), 1.6, 12, STONE_L, 10)
    for p in v:
        if p.co.z > 12:
            p.co.z += random.uniform(-2.5, 0)
    for k in range(6):
        a = math.radians(k * 60)
        box(bm, (math.cos(a) * 1.6, math.sin(a) * 1.6, 7), (0.3, 0.3, 11.5), STONE, R(z=k * 60))
    box(bm, (0, 0, 2.0), (3.6, 3.6, 0.6), MOSS)


@model("RuinArch")
def ruin_arch(bm, g):
    for x in (-6, 6):
        box(bm, (x, 0, 6), (3, 3, 12), STONE)
        box(bm, (x, 0, 0.5), (3.8, 3.8, 1), STONE_D)
    arch(bm, (0, 0, 0), 6, 3, 3, STONE_L, 9, legs=12)
    box(bm, (-2, 0, 19.2), (6, 3.2, 1.2), STONE)
    box(bm, (-6, 0, 12.4), (3.4, 3.4, 0.8), MOSS)
    for _ in range(4):
        v = box(bm, (random.uniform(-9, 9), random.uniform(-4, 4), 0.6), (2, 1.6, 1.2), STONE, R(z=random.uniform(0, 90)))
        jitter(bm, v, 0.2)


@model("DeadTree")
def dead_tree(bm, g):
    v = cyl(bm, (0, 0, 0), 1.0, 9, DEAD, 6, r2=0.5)
    jitter(bm, v, 0.15)
    for a, h, l in ((30, 6, 5), (160, 7.5, 4), (260, 5, 4.5), (90, 8.4, 3.5)):
        box(bm, (0, 0, h), (l, 0.5, 0.5), DEAD, R(z=a) @ Matrix.Translation((l / 2, 0, 0)) @ R(y=-35))


@model("RuinWall")
def ruin_wall(bm, g):
    for i in range(6):
        h = random.uniform(3, 9)
        box(bm, (-7.5 + i * 3, 0, h / 2), (3, 2.4, h), STONE if i % 2 else STONE_L)
        if random.random() < 0.6:
            box(bm, (-7.5 + i * 3, 0, h + 0.2), (3.1, 2.5, 0.4), MOSS)


# --- nuit étoilée
@model("NightPeak", glow=True)
def night_peak(bm, g):
    v = cyl(bm, (0, 0, 0), 14, 30, NAVY, 6, r2=1.5)
    jitter(bm, v, 0.8)
    v = cyl(bm, (5, 3, 0), 8, 16, NAVY_L, 6, r2=1)
    jitter(bm, v, 0.5)
    cyl(bm, (0, 0, 24), 4, 6, GOLD, 6, r2=0.3)
    # constellation : petites étoiles reliées sur la face avant
    stars = [(-6, 8), (-2, 14), (3, 11), (6, 6), (1, 19)]
    for x, z in stars:
        k = 1 - z / 30
        ball(g, (x * k, -14 * k + 0.8, z), 0.5, GOLD_L, 1)


@model("GoldCrystal", glow=True)
def gold_crystal(bm, g):
    box(bm, (0, 0, 0.5), (4, 3.4, 1.0), NAVY_L)
    for i in range(4):
        a = math.radians(i * 90 + 20)
        r = 0 if i == 0 else 1.3
        cyl(g, (math.cos(a) * r, math.sin(a) * r, 0.6), 0.8 if i == 0 else 0.5, 6 if i == 0 else 3.6, GOLD_L, 6, r2=0.05,
            rot=R(x=random.uniform(-18, 18), y=random.uniform(-18, 18)))


# --- temple céleste
@model("Temple")
def temple(bm, g):
    for i, (w, d) in enumerate(((30, 22), (27, 19), (24, 16))):
        box(bm, (0, 0, 0.6 + i * 1.2), (w, d, 1.2), WHITE if i % 2 else STONE_L)
    for x in range(6):
        for y in (-6, 6):
            cyl(bm, (-10 + x * 4, y, 3.6), 1.1, 11, WHITE, 10)
    for y in (-2, 2):
        cyl(bm, (-10, y, 3.6), 1.1, 11, WHITE, 10)
        cyl(bm, (10, y, 3.6), 1.1, 11, WHITE, 10)
    box(bm, (0, 0, 15.4), (26, 16, 1.6), STONE_L)
    box(bm, (0, 0, 16.6), (26, 16, 0.8), GOLD)
    prism(bm, [(-8.6, 17.0), (8.6, 17.0), (0, 21.6)], -13.6, 13.6, WHITE)       # toit à deux pans
    prism(bm, [(-6.6, 17.4), (6.6, 17.4), (0, 20.4)], -13.8, -13.7, GOLD_L)      # tympan doré
    prism(bm, [(-6.6, 17.4), (6.6, 17.4), (0, 20.4)], 13.7, 13.8, GOLD_L)
    box(bm, (0, 0, 4.4), (14, 8, 6), WHITE)
    box(bm, (0, -4.05, 3.8), (4, 0.2, 5), GOLD)


@model("GoldRing")
def gold_ring(bm, g):
    # Grand anneau doré sur socle (îles flottantes)
    arch(bm, (0, 0, 0), 6.5, 1.2, 1.2, GOLD, 14, legs=4)
    box(bm, (0, 0, 0.5), (16, 3.6, 1.0), STONE_L)
    for x in (-6.5, 6.5):
        box(bm, (x, 0, 1.4), (2.2, 2.2, 1.0), GOLD_L)


@model("Cloud")
def cloud(bm, g):
    for x, y, z, r in ((0, 0, 3, 5), (5, 1, 2.4, 4), (-5, -1, 2.2, 3.8), (2, -2, 5.2, 3.4), (-2, 2, 4.6, 3.2), (8, 0, 1.6, 2.6), (-8, 1, 1.6, 2.4)):
        ball(bm, (x, y, z), r, PURE, 2)


@model("GoldArch")
def gold_arch(bm, g):
    # Arche de zone dorée au-dessus de la route (passage de 56)
    arch(bm, (0, 0, 0), 30, 3, 3, GOLD, 18, legs=8)
    arch(bm, (0, 0, 0), 31.6, 0.6, 3.4, GOLD_L, 18, legs=8)
    for x in (-30, 30):
        box(bm, (x, 0, 1), (5.4, 5.4, 2), STONE_L)
        box(bm, (x, 0, 2.4), (4.2, 4.2, 0.8), GOLD_L)


# ------------------------------------------------------------------ construction
def finalize(name, bm, mat, coll):
    if len(bm.verts) == 0:
        bm.free()
        return None
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0001)
    uv = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        u = (f.material_index + 0.5) / N
        for loop in f.loops:
            loop[uv].uv = (u, 0.5)
        f.material_index = 0
        f.smooth = False
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    coll.objects.link(ob)
    return ob


def recenter(objs):
    """Centre X/Y de la boîte = 0 et bas = 0, en gardant le corps et son _Glow alignés."""
    pts = [o.matrix_world @ v.co for o in objs for v in o.data.vertices]
    mn = Vector([min(p[i] for p in pts) for i in range(3)])
    mx = Vector([max(p[i] for p in pts) for i in range(3)])
    shift = Vector((-(mn.x + mx.x) / 2, -(mn.y + mx.y) / 2, -mn.z))
    for o in objs:
        o.data.transform(Matrix.Translation(shift))
    return mx - mn


def build(export=True):
    os.makedirs(OUT, exist_ok=True)
    c = bpy.data.collections.get(COLL) or bpy.data.collections.new(COLL)
    if c.name not in bpy.context.scene.collection.children:
        bpy.context.scene.collection.children.link(c)
    for o in list(c.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    mat = palette_material()
    meta = {}
    objs = []
    for k, (name, (fn, glow)) in enumerate(MODELS.items()):
        bm, gm = bmesh.new(), bmesh.new()
        fn(bm, gm)
        body = finalize("Env_" + name, bm, mat, c)
        g = finalize("Env_" + name + "_Glow", gm, mat, c)
        parts = [o for o in (body, g) if o]
        size = recenter(parts)
        for o in parts:
            meta[o.name] = {"size": [size.x, size.z, size.y], "tris": sum(len(p.vertices) - 2 for p in o.data.polygons)}
            # Les centres des boîtes de chaque morceau, convertis en axes Roblox (X, Y haut, Z)
            vs = [v.co for v in o.data.vertices]
            mn = [min(v[i] for v in vs) for i in range(3)]
            mx = [max(v[i] for v in vs) for i in range(3)]
            meta[o.name]["center"] = [(mn[0] + mx[0]) / 2, (mn[2] + mx[2]) / 2, -(mn[1] + mx[1]) / 2]
            meta[o.name]["partSize"] = [mx[0] - mn[0], mx[2] - mn[2], mx[1] - mn[1]]
        objs += parts
    if export:
        bpy.ops.object.select_all(action="DESELECT")
        for o in objs:
            o.location = (0, 0, 0)
            o.select_set(True)
        bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, "throwcar_kit.fbx"), use_selection=True, object_types={'MESH'},
            global_scale=1.0, apply_unit_scale=True, apply_scale_options='FBX_SCALE_UNITS',
            axis_forward='-Z', axis_up='Y', bake_space_transform=True, use_mesh_modifiers=True,
            mesh_smooth_type='FACE', use_triangles=True, colors_type='NONE', add_leaf_bones=False,
            bake_anim=False, path_mode='COPY', embed_textures=True)
        with open(os.path.join(OUT, "throwcar_kit_meta.json"), "w") as f:
            json.dump(meta, f, indent=1)
    # Présentation dans la scène : une grille pour vérifier chaque modèle
    names = [o for o in objs if not o.name.endswith("_Glow")]
    for k, o in enumerate(names):
        pos = ((k % 8) * 45, (k // 8) * 45, 0)
        o.location = pos
        gl = bpy.data.objects.get(o.name + "_Glow")
        if gl:
            gl.location = pos
    return meta


meta = build()
print("ThrowCar kit :", len(meta), "objets exportés vers", OUT)
