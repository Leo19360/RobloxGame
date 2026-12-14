# Throw the Car - kit de la ville, version « moins cubique » (lot 1 de la refonte de la map).
#
# Pièces modulaires d'une seule couleur chacune : le jeu les recolore (MeshPart.Color), les
# étire à la taille voulue (MeshPart.Size) et les pose là où blender/town.py les place.
# Style : Roblox stylisé, peu de polygones, arêtes chanfreinées, ombrage plat sur le bâti,
# ombrage doux sur la végétation.
#
#   "C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" -b --python blender/townkit.py -- [--render]
#
# Sorties :
#   assets/kits/townkit.fbx            toutes les pièces, une MeshPart par objet (nom = pièce)
#   assets/kits/townkit.blend          la scène, pour retoucher à la main
#   assets/kits/townkit_meta.json      boîte de chaque pièce (studs, axes Roblox)
#   src/shared/Config/TownKitMeta.luau la même chose pour le jeu
#   assets/renders/townkit_sheet.png   planche de contrôle (--render)
#
# Repère de création (Blender) : X = largeur, -Y = devant (côté rue), Z = haut, 1 unité = 1 stud.
# Après export FBX (axis_forward -Z, axis_up Y) : Blender (x, y, z) -> Roblox (-x, z, y), donc le
# devant (-Y) arrive vers -Z dans Roblox, comme les façades de town.py.
import bpy, bmesh, math, os, sys, json, random
from mathutils import Vector, Matrix, noise

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
OUT_DIR = os.path.join(ROOT, "assets", "kits")
FBX = os.path.join(OUT_DIR, "townkit.fbx")
BLEND = os.path.join(OUT_DIR, "townkit.blend")
META = os.path.join(OUT_DIR, "townkit_meta.json")
LUAU = os.path.join(ROOT, "src", "shared", "Config", "TownKitMeta.luau")
SHEET = os.path.join(ROOT, "assets", "renders", "townkit_sheet.png")
KIT_NAME, SOURCE = "TownKit", "townkit"
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []

rnd = random.Random(2412)
PIECES = []  # (nom, objet, couleur d'aperçu, doux)


# ------------------------------------------------------------------ outils bmesh
def new_bm():
    return bmesh.new()


def finish(name, bm, preview=(0.8, 0.8, 0.8), smooth=False, budget=2500):
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0005)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    for p in me.polygons:
        p.use_smooth = smooth
    tris = sum(len(p.vertices) - 2 for p in me.polygons)
    assert tris <= budget, f"{name}: {tris} triangles > {budget}"
    PIECES.append((name, ob, preview, smooth, tris))
    return ob


def add_box(bm, x0, y0, z0, x1, y1, z1, bevel=0.0):
    """Boîte alignée, chanfreinée si bevel > 0."""
    geom = bmesh.ops.create_cube(bm, size=1.0)
    verts = geom["verts"]
    sx, sy, sz = x1 - x0, y1 - y0, z1 - z0
    for v in verts:
        v.co = Vector(((v.co.x + 0.5) * sx + x0, (v.co.y + 0.5) * sy + y0, (v.co.z + 0.5) * sz + z0))
    if bevel > 0:
        edges = list({e for v in verts for e in v.link_edges})
        bmesh.ops.bevel(bm, geom=edges, offset=min(bevel, sx / 2.2, sy / 2.2, sz / 2.2), segments=1, affect="EDGES", profile=0.5)
    return verts


def extrude_profile(bm, pts, x0, x1):
    """Profil fermé (y, z) extrudé le long de X de x0 à x1 (moulures, corniches, bordures)."""
    a = [bm.verts.new((x0, y, z)) for (y, z) in pts]
    b = [bm.verts.new((x1, y, z)) for (y, z) in pts]
    n = len(pts)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(list(reversed(a)))
    bm.faces.new(b)


def lathe(bm, prof, seg=8, cx=0.0, cy=0.0, z0=0.0, rot=0.0):
    """Profil (rayon, z) tourné autour d'un axe vertical : poteaux, balustres, vasques."""
    rings = []
    for k in range(seg):
        a = rot + 2 * math.pi * k / seg
        ca, sa = math.cos(a), math.sin(a)
        rings.append([bm.verts.new((cx + r * ca, cy + r * sa, z0 + z)) for (r, z) in prof])
    for k in range(seg):
        r0, r1 = rings[k], rings[(k + 1) % seg]
        for i in range(len(prof) - 1):
            bm.faces.new((r0[i], r1[i], r1[i + 1], r0[i + 1]))
    if prof[0][0] > 0:
        bm.faces.new([rings[k][0] for k in reversed(range(seg))])
    if prof[-1][0] > 0:
        bm.faces.new([rings[k][-1] for k in range(seg)])


def tube(bm, p0, p1, r0, r1, seg=6):
    """Cylindre conique de p0 à p1 (branches, tiges)."""
    p0, p1 = Vector(p0), Vector(p1)
    axis = (p1 - p0)
    L = axis.length
    q = axis.normalized().to_track_quat("Z", "Y")
    m = Matrix.Translation(p0) @ q.to_matrix().to_4x4()
    ring0, ring1 = [], []
    for k in range(seg):
        a = 2 * math.pi * k / seg
        ring0.append(bm.verts.new(m @ Vector((r0 * math.cos(a), r0 * math.sin(a), 0))))
        ring1.append(bm.verts.new(m @ Vector((r1 * math.cos(a), r1 * math.sin(a), L))))
    for k in range(seg):
        j = (k + 1) % seg
        bm.faces.new((ring0[k], ring0[j], ring1[j], ring1[k]))
    bm.faces.new(list(reversed(ring0)))
    bm.faces.new(ring1)


def blob(bm, c, r, subdiv=2, squash=1.0, wobble=0.18, seed=0.0):
    """Boule de feuillage bosselée (icosphère déformée par du bruit)."""
    geom = bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=1.0)
    off = Vector((seed * 13.1, seed * 7.7, seed * 3.3))
    for v in geom["verts"]:
        d = v.co.normalized()
        n = noise.noise(d * 1.7 + off)
        rr = r * (1 + wobble * n)
        v.co = Vector((c[0] + d.x * rr, c[1] + d.y * rr, c[2] + d.z * rr * squash))
    return geom["verts"]


def prism_x(bm, pts, x0, x1):
    extrude_profile(bm, pts, x0, x1)


# ------------------------------------------------------------------ couleurs d'aperçu
TRIM = (0.95, 0.93, 0.88)
BODY = (0.95, 0.55, 0.45)
ROOFC = (0.45, 0.48, 0.62)
DARKC = (0.18, 0.19, 0.24)
WOODC = (0.55, 0.36, 0.22)
LEAF = (0.36, 0.72, 0.28)
STONEC = (0.78, 0.76, 0.70)
GLASSC = (0.6, 0.8, 0.95)


# ------------------------------------------------------------------ bâtiments
def win_frame(name, top="flat"):
    """Encadrement de fenêtre pour une ouverture de 3 x 4.6 (centrée en x, bas à z = 0) :
    chambranle en relief, appui mouluré sur consoles, linteau à corniche ou fronton."""
    bm = new_bm()
    w, h = 1.5, 4.6
    t = 0.45  # largeur du chambranle
    d0, d1 = -0.45, 0.05  # profondeur : devant / derrière
    add_box(bm, -w - t, d0, 0, -w, d1, h, 0.08)       # montants
    add_box(bm, w, d0, 0, w + t, d1, h, 0.08)
    if top != "arch":
        add_box(bm, -w - t, d0, h, w + t, d1, h + t, 0.08)
    # appui : tablette moulurée + deux petites consoles
    extrude_profile(bm, [(-0.95, -0.05), (-0.95, 0.15), (-0.75, 0.32), (0.05, 0.32), (0.05, -0.05)], -w - 0.75, w + 0.75)
    for sx in (-1, 1):
        extrude_profile(bm, [(-0.7, -0.05), (-0.25, -0.75), (0.0, -0.75), (0.0, -0.05)], sx * (w - 0.2) - 0.22, sx * (w - 0.2) + 0.22)
    if top == "flat":
        # linteau : corniche moulurée
        z = h + t
        extrude_profile(bm, [(-0.5, 0), (-0.5, 0.15), (-0.85, 0.45), (-0.85, 0.62), (0.05, 0.62), (0.05, 0)], -w - 0.85, w + 0.85)
        for v in bm.verts[-12:]:
            v.co.z += z
    elif top == "pediment":
        z = h + t
        extrude_profile(bm, [(-0.55, 0), (-0.55, 0.25), (0.05, 0.25), (0.05, 0)], -w - 0.8, w + 0.8)
        for v in bm.verts[-8:]:
            v.co.z += z
        # fronton triangulaire : un prisme le long de y
        pts = [(-w - 0.9, z + 0.25), (w + 0.9, z + 0.25), (0, z + 1.6)]
        a = [bm.verts.new((x, -0.65, zz)) for (x, zz) in pts]
        b = [bm.verts.new((x, 0.05, zz)) for (x, zz) in pts]
        bm.faces.new(a)
        bm.faces.new(list(reversed(b)))
        for i in range(3):
            j = (i + 1) % 3
            bm.faces.new((a[j], a[i], b[i], b[j]))
    else:  # arc en plein cintre au-dessus de l'ouverture, clé de voûte
        seg = 8
        r_in, r_out = w, w + t
        for k in range(seg):
            a0 = math.pi * k / seg
            a1 = math.pi * (k + 1) / seg
            quad = [(r_in * math.cos(a0), h + r_in * math.sin(a0)), (r_out * math.cos(a0), h + r_out * math.sin(a0)),
                    (r_out * math.cos(a1), h + r_out * math.sin(a1)), (r_in * math.cos(a1), h + r_in * math.sin(a1))]
            f = [bm.verts.new((x, d0, z)) for (x, z) in quad]
            bk = [bm.verts.new((x, d1, z)) for (x, z) in quad]
            bm.faces.new(list(reversed(f)))
            bm.faces.new(bk)
            for i in range(4):
                j = (i + 1) % 4
                bm.faces.new((f[i], f[j], bk[j], bk[i]))
        add_box(bm, -0.35, d0 - 0.15, h + w - 0.1, 0.35, d1, h + w + t + 0.25, 0.06)
    return finish(name, bm, TRIM)


def arch_glass():
    bm = new_bm()
    seg = 8
    w = 1.5
    pts = [(w * math.cos(math.pi * k / seg), w * math.sin(math.pi * k / seg)) for k in range(seg + 1)]
    f = [bm.verts.new((x, -0.05, z)) for (x, z) in pts]
    b = [bm.verts.new((x, 0.05, z)) for (x, z) in pts]
    bm.faces.new(list(reversed(f)))
    bm.faces.new(b)
    for i in range(len(pts)):
        j = (i + 1) % len(pts)
        bm.faces.new((f[i], f[j], b[j], b[i]))
    return finish("ArchGlass", bm, GLASSC)


def cornice():
    """Corniche de toit, segment de 4 studs : bandeau, doucine, larmier, denticules."""
    bm = new_bm()
    L = 4.0
    extrude_profile(bm, [(0.1, 0), (-0.25, 0), (-0.25, 0.35), (-0.55, 0.5), (-0.85, 0.9), (-1.25, 1.05),
                         (-1.25, 1.45), (0.1, 1.45)], -L / 2, L / 2)
    for i in range(4):
        x = -L / 2 + 0.25 + i * 1.0
        add_box(bm, x, -0.5, 0.05, x + 0.5, -0.2, 0.42)
    return finish("Cornice", bm, TRIM)


def band():
    """Bandeau d'étage arrondi, segment de 4 studs."""
    bm = new_bm()
    L = 4.0
    prof = [(0.05, 0), (-0.25, 0), (-0.42, 0.12)]
    for k in range(5):
        a = -math.pi / 2 + math.pi * k / 4
        prof.append((-0.42 - 0.12 * math.cos(a), 0.36 + 0.24 * math.sin(a)))
    prof += [(-0.42, 0.62), (-0.2, 0.75), (0.05, 0.75)]
    extrude_profile(bm, prof, -L / 2, L / 2)
    return finish("Band", bm, TRIM)


def pilaster_cap(name, flip=False):
    """Chapiteau (ou base si flip) de pilastre : 1.8 de large, 0.9 de haut."""
    bm = new_bm()
    prof = [(0.05, 0), (-0.35, 0), (-0.35, 0.2), (-0.55, 0.45), (-0.7, 0.62), (-0.7, 0.9), (0.05, 0.9)]
    if flip:
        prof = [(y, 0.9 - z) for (y, z) in reversed(prof)]
    extrude_profile(bm, prof, -0.9, 0.9)
    # retours latéraux (moulure qui tourne sur les côtés)
    return finish(name, bm, TRIM)


def roof_hip():
    """Toit à quatre pans sur une emprise 10 x 10 (débord compris), 4 de haut, rive épaisse."""
    bm = new_bm()
    W = D = 5.0
    H = 4.0
    e = 0.35  # épaisseur de la rive
    ridge = 1.5
    lo = [(-W, -D, e), (W, -D, e), (W, D, e), (-W, D, e)]
    bot = [(-W, -D, 0), (W, -D, 0), (W, D, 0), (-W, D, 0)]
    vb = [bm.verts.new(p) for p in bot]
    vl = [bm.verts.new(p) for p in lo]
    r0 = bm.verts.new((-ridge, 0, H))
    r1 = bm.verts.new((ridge, 0, H))
    bm.faces.new(list(reversed(vb)))
    for i in range(4):
        j = (i + 1) % 4
        bm.faces.new((vb[i], vb[j], vl[j], vl[i]))
    bm.faces.new((vl[0], vl[1], r1, r0))       # pan avant
    bm.faces.new((vl[2], vl[3], r0, r1))       # pan arrière
    bm.faces.new((vl[1], vl[2], r1))           # croupe droite
    bm.faces.new((vl[3], vl[0], r0))           # croupe gauche
    return finish("RoofHip", bm, ROOFC)


def roof_gable():
    """Toit à deux pans lisses, faîte le long de X, emprise 10 x 10, 4 de haut, rives épaisses."""
    bm = new_bm()
    W = D = 5.0
    H = 4.0
    t = 0.4
    for sy in (-1, 1):
        pts = [(sy * D, 0), (sy * D, t), (0, H + t), (0, H)]
        pts = [(y, z) for (y, z) in pts]
        if sy > 0:
            pts = list(reversed(pts))
        extrude_profile(bm, pts, -W, W)
    # faîtage arrondi
    extrude_profile(bm, [(-0.35, H + t - 0.1), (0, H + t + 0.3), (0.35, H + t - 0.1)], -W, W)
    return finish("RoofGable", bm, ROOFC)


def gable_wall():
    """Pignon triangulaire (couleur de la façade) sous un toit à deux pans : 10 de large, 4 de haut."""
    bm = new_bm()
    D, H = 5.0, 4.0
    pts = [(-D, 0), (D, 0), (0, H)]
    a = [bm.verts.new((-0.2, y, z)) for (y, z) in pts]
    b = [bm.verts.new((0.2, y, z)) for (y, z) in pts]
    bm.faces.new(list(reversed(a)))
    bm.faces.new(b)
    for i in range(3):
        j = (i + 1) % 3
        bm.faces.new((a[i], a[j], b[j], b[i]))
    return finish("GableWall", bm, BODY)


def roof_mansard():
    """Toit mansardé sur une emprise 10 x 10 : brisis raide puis terrasson presque plat."""
    bm = new_bm()
    W = D = 5.0
    H1, H2 = 4.2, 5.4
    ins1, ins2 = 1.2, 3.2
    rings = [
        [(-W, -D, 0), (W, -D, 0), (W, D, 0), (-W, D, 0)],
        [(-W, -D, 0.3), (W, -D, 0.3), (W, D, 0.3), (-W, D, 0.3)],
        [(-W + ins1, -D + ins1, H1), (W - ins1, -D + ins1, H1), (W - ins1, D - ins1, H1), (-W + ins1, D - ins1, H1)],
        [(-W + ins1 - 0.25, -D + ins1 - 0.25, H1), (W - ins1 + 0.25, -D + ins1 - 0.25, H1), (W - ins1 + 0.25, D - ins1 + 0.25, H1), (-W + ins1 - 0.25, D - ins1 + 0.25, H1)],
        [(-W + ins1 - 0.25, -D + ins1 - 0.25, H1 + 0.3), (W - ins1 + 0.25, -D + ins1 - 0.25, H1 + 0.3), (W - ins1 + 0.25, D - ins1 + 0.25, H1 + 0.3), (-W + ins1 - 0.25, D - ins1 + 0.25, H1 + 0.3)],
        [(-W + ins2, -D + ins2 * 0.6, H2), (W - ins2, -D + ins2 * 0.6, H2), (W - ins2, D - ins2 * 0.6, H2), (-W + ins2, D - ins2 * 0.6, H2)],
    ]
    vs = [[bm.verts.new(p) for p in r] for r in rings]
    bm.faces.new(list(reversed(vs[0])))
    for a, b in zip(vs[:-1], vs[1:]):
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(vs[-1])
    return finish("RoofMansard", bm, ROOFC)


def dormer():
    """Lucarne : 3.2 de large, 3.6 de haut, 2.6 de profondeur, petit toit à deux pans, fenêtre
    en creux (le verre est une Part posée par le jeu)."""
    bm = new_bm()
    w, h, d = 1.6, 2.6, 2.6
    add_box(bm, -w, -d / 2, 0, -w + 0.45, d / 2, h, 0.06)
    add_box(bm, w - 0.45, -d / 2, 0, w, d / 2, h, 0.06)
    add_box(bm, -w, -d / 2 + 0.3, 0, w, d / 2, 0.45, 0.06)
    add_box(bm, -w, -d / 2 + 0.25, h - 0.35, w, d / 2, h, 0.04)
    for sy in (-1, 1):
        pass
    pts = [(-w - 0.3, h), (w + 0.3, h), (0, h + 1.2)]
    a = [bm.verts.new((x, -d / 2 - 0.25, z)) for (x, z) in pts]
    b = [bm.verts.new((x, d / 2, z)) for (x, z) in pts]
    bm.faces.new(a)
    bm.faces.new(list(reversed(b)))
    for i in range(3):
        j = (i + 1) % 3
        bm.faces.new((a[j], a[i], b[i], b[j]))
    return finish("Dormer", bm, TRIM)


def chimney():
    bm = new_bm()
    add_box(bm, -1.0, -1.0, 0, 1.0, 1.0, 5.2, 0.08)
    add_box(bm, -1.3, -1.3, 5.2, 1.3, 1.3, 5.7, 0.08)
    add_box(bm, -1.1, -1.1, 5.7, 1.1, 1.1, 6.0, 0.05)
    for sx in (-0.45, 0.45):
        lathe(bm, [(0.32, 0), (0.32, 0.9), (0.4, 0.9), (0.4, 1.1), (0, 1.1)], 6, sx, 0, 6.0)
    return finish("Chimney", bm, (0.72, 0.38, 0.30))


def awning():
    """Une bande d'auvent bombé de 2 studs de large (le jeu alterne deux couleurs) :
    quart de cylindre de 4 de profondeur, lambrequin festonné."""
    bm = new_bm()
    L = 2.0
    R = 4.0
    seg = 7
    t = 0.18
    outer = []
    inner = []
    for k in range(seg + 1):
        a = math.pi / 2 * k / seg  # 0 = contre le mur, en haut ; pi/2 = en avant, en bas
        outer.append((-R * math.sin(a), 1.4 + R * 0.55 * math.cos(a)))
        inner.append((-(R - t) * math.sin(a), 1.4 + (R * 0.55 - t) * math.cos(a)))
    prof = outer + list(reversed(inner))
    extrude_profile(bm, [(y, z) for (y, z) in prof], -L / 2, L / 2)
    # lambrequin : deux festons arrondis
    for i in range(2):
        cx = -L / 2 + 0.5 + i * 1.0
        pts = [(cx - 0.5, 1.4)]
        for k in range(5):
            a = math.pi * k / 4
            pts.append((cx - 0.5 * math.cos(a), 1.4 - 0.55 * math.sin(a)))
        pts.append((cx + 0.5, 1.4))
        a_ = [bm.verts.new((x, -R - 0.02, z)) for (x, z) in pts]
        b_ = [bm.verts.new((x, -R + 0.14, z)) for (x, z) in pts]
        bm.faces.new(a_)
        bm.faces.new(list(reversed(b_)))
        for k in range(len(pts)):
            j = (k + 1) % len(pts)
            bm.faces.new((a_[j], a_[k], b_[k], b_[j]))
    return finish("Awning", bm, (0.9, 0.25, 0.25))


def balustrade():
    """Garde-corps à balustres, segment de 2 studs : main courante, lisse basse, 3 balustres."""
    bm = new_bm()
    L = 2.0
    add_box(bm, -L / 2, -0.22, 1.55, L / 2, 0.22, 1.85, 0.06)
    add_box(bm, -L / 2, -0.15, 0, L / 2, 0.15, 0.22, 0.04)
    prof = [(0.12, 0), (0.12, 0.08), (0.2, 0.25), (0.17, 0.55), (0.09, 0.9), (0.13, 1.15), (0.1, 1.33), (0.14, 1.36), (0.14, 1.55), (0, 1.55)]
    for i in range(3):
        lathe(bm, prof, 6, -L / 2 + L / 6 + i * L / 3, 0, 0.2)
    return finish("Balustrade", bm, TRIM)


def balcony_slab():
    """Dalle de balcon, segment de 4 studs, 2.6 de profondeur, bord mouluré et deux consoles."""
    bm = new_bm()
    L = 4.0
    extrude_profile(bm, [(0.05, 0), (-2.4, 0), (-2.6, 0.18), (-2.6, 0.55), (0.05, 0.55)], -L / 2, L / 2)
    for sx in (-1, 1):
        x = sx * (L / 2 - 0.7)
        extrude_profile(bm, [(0.05, 0.02), (-1.6, 0.02), (-1.4, -0.35), (-0.5, -1.2), (0.05, -1.4)], x - 0.25, x + 0.25)
    return finish("BalconySlab", bm, TRIM)


def door_frame():
    """Encadrement de porte (porte de 3.4 x 6.7) avec entablement et petites colonnes."""
    bm = new_bm()
    w, h = 1.7, 6.7
    for sx in (-1, 1):
        x = sx * (w + 0.35)
        lathe(bm, [(0.42, 0), (0.42, 0.35), (0.3, 0.5), (0.27, h - 0.5), (0.36, h - 0.3), (0.42, h - 0.3), (0.42, h), (0, h)], 8, x, -0.45, 0, math.pi / 8)
    extrude_profile(bm, [(0.05, 0), (-0.75, 0), (-0.75, 0.4), (-1.0, 0.6), (-1.0, 0.85), (0.05, 0.85)], -w - 1.0, w + 1.0)
    for v in bm.verts[-12:]:
        v.co.z += h
    return finish("DoorFrame", bm, TRIM)


def stoop():
    """Perron de 3 marches devant une porte : 5 de large, marches à nez arrondi, joues latérales."""
    bm = new_bm()
    for k in range(3):
        y0 = -0.9 * (3 - k)
        add_box(bm, -2.5, y0, 0, 2.5, 0.0, 0.3 * (k + 1), 0.06)
        add_box(bm, -2.5, y0 - 0.12, 0.3 * (k + 1) - 0.12, 2.5, y0 + 0.1, 0.3 * (k + 1) + 0.02, 0.05)
    for sx in (-1, 1):
        add_box(bm, sx * 2.5 - 0.35, -2.7, 0, sx * 2.5 + 0.35, 0.0, 1.05, 0.08)
    return finish("Stoop", bm, STONEC)


def ac_unit():
    bm = new_bm()
    add_box(bm, -1.5, -0.8, 0, 1.5, 0.8, 1.9, 0.18)
    lathe(bm, [(0.7, 0), (0.7, 0.08), (0, 0.08)], 12, 0.55, 0, 1.9)
    for i in range(4):
        add_box(bm, -1.25, -0.86, 0.3 + i * 0.35, -0.2, -0.8, 0.45 + i * 0.35)
    return finish("ACUnit", bm, (0.86, 0.88, 0.9))


def water_tower():
    bm = new_bm()
    lathe(bm, [(0, 3.0), (2.2, 3.0), (2.3, 3.1), (2.3, 6.6), (2.45, 6.7), (1.4, 8.2), (0.25, 8.6), (0, 8.6)], 12, 0, 0, 0)
    for (x, y) in ((-1.5, -1.5), (1.5, -1.5), (1.5, 1.5), (-1.5, 1.5)):
        tube(bm, (x, y, 0), (x * 0.9, y * 0.9, 3.1), 0.18, 0.15, 6)
    return finish("WaterTower", bm, WOODC)


# ------------------------------------------------------------------ végétation
def tree(name_trunk, name_crown, h, crowns, lean=0.0, branches=3, seed=0.0):
    """Arbre : tronc conique avec branches, feuillage en grappes de boules bosselées."""
    bm = new_bm()
    top = (lean, 0.0, h)
    tube(bm, (0, 0, -0.3), top, 0.75, 0.42, 7)
    # racines
    for k in range(4):
        a = k * math.pi / 2 + 0.4
        tube(bm, (0, 0, 0.9), (1.4 * math.cos(a), 1.4 * math.sin(a), -0.2), 0.35, 0.12, 5)
    ends = []
    for k in range(branches):
        a = seed + k * 2 * math.pi / branches
        z0 = h * (0.55 + 0.12 * k / max(1, branches - 1))
        end = (lean * 0.6 + 2.6 * math.cos(a), 2.6 * math.sin(a), z0 + 2.2)
        tube(bm, (lean * z0 / h, 0, z0), end, 0.32, 0.14, 5)
        ends.append(end)
    finish(name_trunk, bm, WOODC, False, 600)
    bm = new_bm()
    for i, (c, r, sq) in enumerate(crowns):
        blob(bm, c, r, 2, sq, 0.22, seed + i * 1.7)
    finish(name_crown, bm, LEAF, True, 2600)


def pine():
    bm = new_bm()
    tube(bm, (0, 0, -0.3), (0, 0, 3.2), 0.55, 0.4, 7)
    finish("PineTrunk", bm, WOODC, False, 200)
    bm = new_bm()
    tiers = [(1.8, 4.6, 3.6), (3.9, 3.8, 3.2), (5.8, 2.9, 2.9), (7.6, 1.9, 2.6)]
    for (z, r, hgt) in tiers:
        seg = 9
        ring = []
        for k in range(seg):
            a = 2 * math.pi * k / seg
            rr = r * (1 + 0.12 * math.sin(3 * a + z))
            ring.append(bm.verts.new((rr * math.cos(a), rr * math.sin(a), z - 0.35 * ((k % 2) * 2 - 1) * 0.5)))
        tip = bm.verts.new((0, 0, z + hgt))
        bot = bm.verts.new((0, 0, z + 0.4))
        for k in range(seg):
            j = (k + 1) % seg
            bm.faces.new((ring[k], ring[j], tip))
            bm.faces.new((ring[j], ring[k], bot))
    finish("PineCrown", bm, (0.18, 0.5, 0.3), False, 400)


def bushes():
    for idx, spec in enumerate([
        [((0, 0, 1.0), 1.5, 0.85), ((1.2, 0.3, 0.8), 1.1, 0.8), ((-1.1, -0.2, 0.75), 1.0, 0.8)],
        [((0, 0, 0.9), 1.25, 0.8), ((0.9, -0.6, 0.7), 0.9, 0.85), ((-0.7, 0.7, 0.7), 0.95, 0.8), ((0.2, 0.9, 1.2), 0.8, 0.9)],
    ]):
        bm = new_bm()
        for i, (c, r, sq) in enumerate(spec):
            blob(bm, c, r, 2, sq, 0.25, idx * 5 + i)
        finish("Bush" + "AB"[idx], bm, LEAF, True, 1800)


def hedge():
    """Haie taillée, segment de 4 studs, bords arrondis et bosselés."""
    bm = new_bm()
    verts = add_box(bm, -2.0, -0.9, 0, 2.0, 0.9, 2.2, 0.45)
    bmesh.ops.subdivide_edges(bm, edges=list(bm.edges), cuts=1, use_grid_fill=True)
    for v in bm.verts:
        if v.co.z > 0.05:
            n = noise.noise(v.co * 1.3)
            v.co += v.normal * 0.12 * n
    finish("Hedge", bm, (0.25, 0.55, 0.22), True, 1200)


def flowers():
    """Massif de fleurs : tiges et feuilles (FlowerLeaves) + corolles (FlowerHeads, recolorées)."""
    bm_l = new_bm()
    bm_h = new_bm()
    r = random.Random(7)
    for i in range(9):
        a = r.uniform(0, 2 * math.pi)
        d = r.uniform(0, 1.3)
        x, y = d * math.cos(a), d * math.sin(a)
        hgt = r.uniform(0.7, 1.2)
        tube(bm_l, (x, y, 0), (x, y, hgt), 0.06, 0.05, 4)
        # deux feuilles
        for s in (-1, 1):
            p = [bm_l.verts.new((x, y, 0.25)), bm_l.verts.new((x + s * 0.35, y + 0.1, 0.5)), bm_l.verts.new((x + s * 0.1, y, 0.55))]
            bm_l.faces.new(p)
        # corolle : 5 pétales en étoile + cœur
        petals = []
        for k in range(10):
            ang = 2 * math.pi * k / 10
            rr = 0.38 if k % 2 == 0 else 0.16
            petals.append(bm_h.verts.new((x + rr * math.cos(ang), y + rr * math.sin(ang), hgt + (0.05 if k % 2 == 0 else 0.0))))
        c = bm_h.verts.new((x, y, hgt + 0.12))
        for k in range(10):
            bm_h.faces.new((petals[k], petals[(k + 1) % 10], c))
            pass
    blob(bm_l, (0, 0, 0.1), 1.45, 1, 0.2, 0.15, 3.0)
    finish("FlowerLeaves", bm_l, LEAF, True, 900)
    finish("FlowerHeads", bm_h, (1.0, 0.45, 0.6), False, 600)


def grass_tuft():
    bm = new_bm()
    r = random.Random(3)
    for i in range(10):
        a = r.uniform(0, 2 * math.pi)
        d = r.uniform(0, 0.5)
        x, y = d * math.cos(a), d * math.sin(a)
        h = r.uniform(0.6, 1.1)
        lx, ly = 0.35 * math.cos(a), 0.35 * math.sin(a)
        p = [bm.verts.new((x - 0.1 * math.sin(a), y + 0.1 * math.cos(a), 0)), bm.verts.new((x + 0.1 * math.sin(a), y - 0.1 * math.cos(a), 0)),
             bm.verts.new((x + lx, y + ly, h))]
        bm.faces.new(p)
        q = [bm.verts.new(v.co + Vector((0, 0, 0.001)) + Vector((-0.03 * math.cos(a), -0.03 * math.sin(a), 0))) for v in p]
        bm.faces.new(list(reversed(q)))
    finish("GrassTuft", bm, LEAF, False, 100)


# ------------------------------------------------------------------ rues et sol
def lamp_post():
    """Lampadaire de ville : socle octogonal, fût cannelé, crosse, lanterne (verre à part)."""
    bm = new_bm()
    lathe(bm, [(0.65, 0), (0.65, 0.6), (0.5, 0.8), (0.5, 1.3), (0.32, 1.6), (0.22, 1.8), (0.2, 9.0), (0.3, 9.2), (0.3, 9.45), (0, 9.45)], 8, 0, 0, 0, math.pi / 8)
    # crosse vers l'avant (-Y) : petite courbe en tubes
    pts = [(0, 0, 9.3), (0, -0.6, 9.75), (0, -1.4, 9.95), (0, -2.1, 9.85)]
    for a, b in zip(pts[:-1], pts[1:]):
        tube(bm, a, b, 0.13, 0.13, 5)
    # lanterne : chapeau + cage
    lathe(bm, [(0, 10.6), (0.75, 9.95), (0.85, 9.85), (0.6, 9.75), (0, 9.75)], 8, 0, -2.1, -0.15 + 0.0, math.pi / 8)
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        x, y = 0.48 * math.cos(a), -2.1 + 0.48 * math.sin(a)
        tube(bm, (x, y, 8.4), (x, y, 9.65), 0.05, 0.05, 4)
    lathe(bm, [(0, 8.2), (0.55, 8.35), (0.55, 8.45), (0, 8.45)], 8, 0, -2.1, 0)
    finish("LampPost", bm, DARKC, False, 900)
    bm = new_bm()
    lathe(bm, [(0, 8.45), (0.42, 8.5), (0.46, 9.0), (0.42, 9.6), (0, 9.65)], 8, 0, -2.1, 0)
    finish("LampGlass", bm, (1.0, 0.9, 0.6), True, 200)


def manhole():
    bm = new_bm()
    lathe(bm, [(1.55, 0), (1.55, 0.06), (1.45, 0.1), (0, 0.1)], 16, 0, 0, 0)
    for i in range(-2, 3):
        add_box(bm, -1.0, i * 0.45 - 0.1, 0.1, 1.0, i * 0.45 + 0.1, 0.16)
    return finish("Manhole", bm, (0.35, 0.36, 0.4))


def drain():
    bm = new_bm()
    add_box(bm, -1.2, -0.5, 0, 1.2, 0.5, 0.08, 0.03)
    for i in range(6):
        x = -1.0 + i * 0.4
        add_box(bm, x, -0.38, 0.08, x + 0.18, 0.38, 0.13)
    return finish("Drain", bm, (0.3, 0.31, 0.35))


def hydrant():
    bm = new_bm()
    lathe(bm, [(0.55, 0), (0.55, 0.2), (0.4, 0.3), (0.38, 1.6), (0.48, 1.7), (0.42, 1.85), (0.3, 2.15), (0.12, 2.35), (0, 2.4)], 8, 0, 0, 0)
    for sx in (-1, 1):
        tube(bm, (0, 0, 1.25), (sx * 0.7, 0, 1.25), 0.17, 0.17, 6)
    tube(bm, (0, 0, 1.0), (0, -0.62, 1.0), 0.22, 0.22, 6)
    return finish("Hydrant", bm, (0.85, 0.15, 0.15))


def bollard():
    bm = new_bm()
    lathe(bm, [(0.35, 0), (0.35, 0.15), (0.28, 0.25), (0.25, 1.7), (0.33, 1.8), (0.25, 2.0), (0, 2.1)], 8, 0, 0, 0)
    return finish("Bollard", bm, DARKC)


def curb():
    """Bordure de trottoir arrondie, segment de 4 studs (dessus à z = 1.08, côté rue -Y)."""
    bm = new_bm()
    L = 4.0
    prof = [(0.9, 0.0), (-0.1, 0.0), (-0.1, 0.85)]
    for k in range(1, 5):
        a = math.pi / 2 * k / 4
        prof.append((-0.1 + 0.25 * (1 - math.cos(a)) + 0.0, 0.85 + 0.25 * math.sin(a)))
    prof += [(0.9, 1.1)]
    extrude_profile(bm, prof, -L / 2, L / 2)
    return finish("Curb", bm, (0.93, 0.93, 0.95))


def planter():
    """Bac en pierre chanfreiné de 4 x 4, 1.3 de haut (la terre et les plantes viennent dessus)."""
    bm = new_bm()
    add_box(bm, -2, -2, 0, 2, 2, 0.25, 0.08)
    for (x0, y0, x1, y1) in ((-2, -2, 2, -1.6), (-2, 1.6, 2, 2), (-2, -1.6, -1.6, 1.6), (1.6, -1.6, 2, 1.6)):
        add_box(bm, x0, y0, 0.2, x1, y1, 1.15, 0.06)
    for (x0, y0, x1, y1) in ((-2.15, -2.15, 2.15, -1.5), (-2.15, 1.5, 2.15, 2.15), (-2.15, -1.5, -1.5, 1.5), (1.5, -1.5, 2.15, 1.5)):
        add_box(bm, x0, y0, 1.1, x1, y1, 1.35, 0.06)
    return finish("Planter", bm, STONEC)


def mound(name, rx, ry, h, seed):
    """Butte de terrain douce (pelouse) : disque bombé irrégulier, bord enterré."""
    bm = new_bm()
    seg, rings = 20, 5
    center = bm.verts.new((0, 0, h))
    prev = None
    rows = []
    for i in range(1, rings + 1):
        t = i / rings
        row = []
        for k in range(seg):
            a = 2 * math.pi * k / seg
            wob = 1 + 0.12 * noise.noise(Vector((math.cos(a) * 1.3 + seed, math.sin(a) * 1.3, seed)))
            x, y = rx * t * wob * math.cos(a), ry * t * wob * math.sin(a)
            z = h * (math.cos(t * math.pi / 2) ** 1.5) - (0.3 if i == rings else 0)
            row.append(bm.verts.new((x, y, z)))
        rows.append(row)
    for k in range(seg):
        bm.faces.new((center, rows[0][k], rows[0][(k + 1) % seg]))
    for a, b in zip(rows[:-1], rows[1:]):
        for k in range(seg):
            j = (k + 1) % seg
            bm.faces.new((a[k], b[k], b[j], a[j]))
    bm.faces.new(list(reversed(rows[-1])))
    return finish(name, bm, (0.45, 0.75, 0.32), True, 900)


def rock(name, s, seed):
    bm = new_bm()
    v = blob(bm, (0, 0, s * 0.35), s, 1, 0.65, 0.35, seed)
    for vv in bm.verts:
        if vv.co.z < 0:
            vv.co.z = 0
    return finish(name, bm, STONEC, False, 200)


def bench():
    """Banc de parc : lattes de bois (Bench) + pieds en fonte (BenchIron)."""
    bm = new_bm()
    for i in range(3):
        add_box(bm, -2.4, -0.9 + i * 0.42, 1.25, 2.4, -0.6 + i * 0.42, 1.42, 0.04)
    for i in range(2):
        z = 1.9 + i * 0.5
        add_box(bm, -2.4, 0.55, z, 2.4, 0.72, z + 0.32, 0.04)
    finish("Bench", bm, WOODC, False, 400)
    bm = new_bm()
    for sx in (-1.9, 1.9):
        extrude_profile(bm, [(-0.9, 0), (-0.7, 0), (-0.55, 1.2), (0.45, 1.2), (0.6, 0), (0.8, 0), (0.75, 2.9), (0.6, 2.9), (0.55, 1.35), (-0.75, 1.35)], sx - 0.12, sx + 0.12)
    finish("BenchIron", bm, DARKC, False, 300)


def bin_():
    bm = new_bm()
    lathe(bm, [(0.75, 0), (0.75, 0.1), (0.7, 0.15), (0.78, 2.1), (0.88, 2.2), (0.88, 2.35), (0.5, 2.5), (0, 2.55)], 10, 0, 0, 0)
    return finish("Bin", bm, (0.25, 0.5, 0.35))


# ------------------------------------------------------------------ construction
def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.unit_settings.system = "NONE"
    win_frame("WinFrame", "flat")
    win_frame("WinFramePed", "pediment")
    win_frame("WinFrameArch", "arch")
    arch_glass()
    cornice()
    band()
    pilaster_cap("PilasterCap")
    pilaster_cap("PilasterBase", True)
    roof_hip()
    roof_gable()
    gable_wall()
    roof_mansard()
    dormer()
    chimney()
    awning()
    balustrade()
    balcony_slab()
    door_frame()
    stoop()
    ac_unit()
    water_tower()
    tree("TreeTrunkA", "TreeCrownA", 6.5, [((0, 0, 8.4), 3.2, 0.85), ((2.2, 0.6, 7.6), 2.3, 0.85), ((-2.1, -0.4, 7.4), 2.4, 0.85), ((0.3, -1.8, 7.0), 2.0, 0.9), ((0.1, 1.9, 9.6), 2.0, 0.9)], 0.3, 3, 0.2)
    tree("TreeTrunkB", "TreeCrownB", 7.5, [((0, 0, 10.0), 2.6, 1.15), ((1.6, 0.4, 8.4), 2.0, 1.0), ((-1.5, 0.2, 8.6), 2.0, 1.0), ((0.2, 0.2, 12.0), 1.7, 1.0)], 0.0, 2, 1.1)
    tree("TreeTrunkC", "TreeCrownC", 5.5, [((0, 0, 7.2), 3.6, 0.7), ((2.8, 0.4, 6.6), 2.4, 0.75), ((-2.7, 0.6, 6.7), 2.5, 0.75), ((0.4, 2.4, 6.5), 2.2, 0.75), ((-0.2, -2.5, 6.4), 2.2, 0.75)], -0.4, 4, 2.3)
    pine()
    bushes()
    hedge()
    flowers()
    grass_tuft()
    lamp_post()
    manhole()
    drain()
    hydrant()
    bollard()
    curb()
    planter()
    mound("MoundA", 9, 7, 2.2, 0.3)
    mound("MoundB", 6, 6, 1.5, 4.1)
    rock("RockA", 1.4, 1.0)
    rock("RockB", 0.9, 2.5)
    bench()
    bin_()


def meta_and_export():
    os.makedirs(OUT_DIR, exist_ok=True)
    meta = {}
    for name, ob, _, _, tris in PIECES:
        xs = [v.co.x for v in ob.data.vertices]
        ys = [v.co.y for v in ob.data.vertices]
        zs = [v.co.z for v in ob.data.vertices]
        # axes Roblox : X = -x Blender, Y = z, Z = y
        size = (max(xs) - min(xs), max(zs) - min(zs), max(ys) - min(ys))
        center = (-(max(xs) + min(xs)) / 2, (max(zs) + min(zs)) / 2, (max(ys) + min(ys)) / 2)
        meta[name] = {"size": [round(v, 4) for v in size], "center": [round(v, 4) for v in center], "tris": tris}
    with open(META, "w", encoding="utf-8") as f:
        json.dump(meta, f, indent=1)
    lines = ["--!strict",
             "-- GÉNÉRÉ par blender/%s.py : ne pas modifier à la main." % SOURCE,
             "-- Pièces du kit (ServerStorage.%s) : boîte de chaque MeshPart en studs, axes Roblox," % KIT_NAME,
             "-- centre relatif à l'origine de la pièce dans Blender (la façade regarde vers -Z).",
             "local V = Vector3.new",
             "return {"]
    for name in sorted(meta):
        m = meta[name]
        lines.append("\t%s = { size = V(%.4f, %.4f, %.4f), center = V(%.4f, %.4f, %.4f), tris = %d }," % (name, *m["size"], *m["center"], m["tris"]))
    lines.append("}")
    with open(LUAU, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines) + "\n")
    for ob in bpy.context.scene.objects:
        ob.select_set(ob.type == "MESH")
    bpy.ops.export_scene.fbx(filepath=FBX, use_selection=True, object_types={"MESH"},
                             global_scale=1.0, apply_unit_scale=True, apply_scale_options="FBX_SCALE_UNITS",
                             axis_forward="-Z", axis_up="Y", bake_space_transform=True, use_mesh_modifiers=True,
                             mesh_smooth_type="FACE", use_triangles=True, colors_type="NONE", add_leaf_bones=False,
                             bake_anim=False, path_mode="COPY", embed_textures=False)
    write_preview()
    total = sum(p[4] for p in PIECES)
    print("TOWNKIT %d pièces, %d triangles au total" % (len(PIECES), total))
    for name, _, _, _, tris in PIECES:
        print("  %-14s %5d" % (name, tris))


PREVIEW_DIR = os.path.join(ROOT, "tools", "TownKitPreview")


def write_preview():
    """Copie des maillages en Luau (tools/TownKitPreview, ServerStorage.DevTools via Rojo) : en Studio,
    tools/TownKitPreview.luau en refait des MeshParts par EditableMesh, pour voir la ville avec le
    kit avant de l'envoyer sur Roblox. Axes Roblox : (x, y, z) Blender -> (-x, z, y)."""
    os.makedirs(PREVIEW_DIR, exist_ok=True)
    for f_ in os.listdir(PREVIEW_DIR):
        os.remove(os.path.join(PREVIEW_DIR, f_))
    for name, ob, _, smooth, _ in PIECES:
        me = ob.data
        me.calc_loop_triangles()
        r = lambda v: "%.3f" % v
        if smooth:
            verts = [(-v.co.x, v.co.z, v.co.y) for v in me.vertices]
            tris = [tuple(t.vertices) for t in me.loop_triangles]
        else:
            verts, tris = [], []
            for t in me.loop_triangles:
                base = len(verts)
                for vi in t.vertices:
                    v = me.vertices[vi].co
                    verts.append((-v.x, v.z, v.y))
                tris.append((base, base + 1, base + 2))
        with open(os.path.join(PREVIEW_DIR, name + ".luau"), "w", encoding="utf-8", newline="\n") as f:
            f.write("-- GÉNÉRÉ par blender/townkit.py (aperçu du kit en EditableMesh). Ne pas modifier.\n")
            f.write("return {\n\tv = {" + ",".join("%s,%s,%s" % (r(a), r(b), r(c)) for (a, b, c) in verts) + "},\n")
            f.write("\tt = {" + ",".join("%d,%d,%d" % (a + 1, b + 1, c + 1) for (a, b, c) in tris) + "},\n}\n")


def render_sheet():
    """Planche de contrôle : toutes les pièces en grille, couleurs d'aperçu, EEVEE."""
    sc = bpy.context.scene
    cols = 8
    cell = 14.0
    for i, (name, ob, colr, smooth, _) in enumerate(PIECES):
        m = bpy.data.materials.new(name + "_m")
        m.use_nodes = True
        bsdf = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        bsdf.inputs["Base Color"].default_value = (colr[0] ** 2.2, colr[1] ** 2.2, colr[2] ** 2.2, 1)
        bsdf.inputs["Roughness"].default_value = 0.7
        ob.data.materials.append(m)
        xs = [v.co.x for v in ob.data.vertices]
        ys = [v.co.y for v in ob.data.vertices]
        zs = [v.co.z for v in ob.data.vertices]
        big = max(max(xs) - min(xs), max(ys) - min(ys), max(zs) - min(zs))
        s = min(1.0, 11.0 / big) if big > 0 else 1
        ob.scale = (s, s, s)
        ob.location = ((i % cols) * cell - (max(xs) + min(xs)) / 2 * s, -(i // cols) * cell * 1.1, -min(zs) * s)
    rows = (len(PIECES) + cols - 1) // cols
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    sc.collection.objects.link(cam)
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = cols * cell * 1.05
    cx = (cols - 1) * cell / 2
    cy = -(rows - 1) * cell * 1.1 / 2
    cam.location = (cx, cy - 120, 95)
    cam.rotation_euler = (math.radians(52), 0, 0)
    sc.camera = cam
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
    sun.data.energy = 3.5
    sun.rotation_euler = (math.radians(50), math.radians(10), math.radians(-35))
    sc.collection.objects.link(sun)
    world = bpy.data.worlds.new("W")
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (0.55, 0.62, 0.72, 1)
    bg.inputs[1].default_value = 0.9
    sc.world = world
    try:
        sc.render.engine = "BLENDER_EEVEE"
    except TypeError:
        pass
    sc.render.resolution_x = 2000
    sc.render.resolution_y = int(2000 * rows * 1.1 / cols * 0.85) + 200
    sc.render.filepath = SHEET
    sc.view_settings.view_transform = "Standard"
    bpy.ops.render.render(write_still=True)


def main(build_fn):
    """Construit, exporte (FBX, méta, aperçu Luau), enregistre le .blend, planche si --render.
    blender/hubkit.py réutilise ce module avec ses propres chemins."""
    build_fn()
    meta_and_export()
    bpy.ops.wm.save_as_mainfile(filepath=BLEND)
    if "--render" in ARGS:
        render_sheet()


if __name__ == "__main__":
    main(build)
