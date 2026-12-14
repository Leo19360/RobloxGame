# Throw the Car - lot 2 de la refonte de la map : les bâtiments de jeu de la ville (garage
# d'exposition, atelier, portail, marché, chariot de glaces), en pièces Blender d'une couleur chacune.
# Mêmes emplacements et mêmes encombrements que les versions en blocs de WorldBuilder ; ce qui sert
# au jeu ou s'allume (voiture exposée et son disque, plateaux lumineux, vortex, écrans, enseignes)
# reste en Parts posées par le code.
#
#   "C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" -b --python blender/hubkit.py -- [--render]
#
# Sorties : assets/kits/hubkit.fbx / .blend / _meta.json, src/shared/Config/HubKitMeta.luau,
# tools/HubKitPreview (aperçu Studio), assets/renders/hubkit_sheet.png.
#
# Repère : celui de townkit.py (Blender X = largeur, -Y = devant, Z = haut ; Roblox x = -X Blender).
# Chaque pièce a son origine au point d'ancrage indiqué, que WorldBuilder reprend tel quel.
import os, sys, math, random
import bpy, bmesh
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import townkit as T
from townkit import new_bm, finish, add_box, extrude_profile, lathe, tube, blob

T.KIT_NAME, T.SOURCE = "HubKit", "hubkit"
T.FBX = os.path.join(T.OUT_DIR, "hubkit.fbx")
T.BLEND = os.path.join(T.OUT_DIR, "hubkit.blend")
T.META = os.path.join(T.OUT_DIR, "hubkit_meta.json")
T.LUAU = os.path.join(T.ROOT, "src", "shared", "Config", "HubKitMeta.luau")
T.SHEET = os.path.join(T.ROOT, "assets", "renders", "hubkit_sheet.png")
T.PREVIEW_DIR = os.path.join(T.ROOT, "tools", "HubKitPreview")

WALL = (0.93, 0.91, 0.87)
ACCENT = (0.94, 0.55, 0.2)
DARKC = (0.25, 0.26, 0.32)
STONE = (0.76, 0.73, 0.66)
STONE_D = (0.6, 0.58, 0.52)
WOOD = (0.6, 0.4, 0.24)
WOOD_D = (0.47, 0.31, 0.2)
GLASS = (0.6, 0.8, 0.95)
RED = (0.9, 0.3, 0.27)
BLUE = (0.3, 0.55, 0.95)


def rrect(bm, x0, y0, z0, x1, y1, z1, r, seg=4):
    """Boîte aux angles verticaux arrondis (rayon r), dessus et dessous plats."""
    pts = []
    for (cx, cy, a0) in ((x1 - r, y0 + r, -90), (x1 - r, y1 - r, 0), (x0 + r, y1 - r, 90), (x0 + r, y0 + r, 180)):
        for k in range(seg + 1):
            a = math.radians(a0 + 90 * k / seg)
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    lo = [bm.verts.new((x, y, z0)) for (x, y) in pts]
    hi = [bm.verts.new((x, y, z1)) for (x, y) in pts]
    bm.faces.new(list(reversed(lo)))
    bm.faces.new(hi)
    n = len(pts)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((lo[i], lo[j], hi[j], hi[i]))


def arch_y(bm, cx, cz, r_in, r_out, y0, y1, a0=0.0, a1=math.pi, seg=12):
    """Arc (portion d'anneau) dans le plan XZ, épaisseur de y0 à y1."""
    for k in range(seg):
        b0 = a0 + (a1 - a0) * k / seg
        b1 = a0 + (a1 - a0) * (k + 1) / seg
        q = [(cx + r_in * math.cos(b0), cz + r_in * math.sin(b0)), (cx + r_out * math.cos(b0), cz + r_out * math.sin(b0)),
             (cx + r_out * math.cos(b1), cz + r_out * math.sin(b1)), (cx + r_in * math.cos(b1), cz + r_in * math.sin(b1))]
        f = [bm.verts.new((x, y0, z)) for (x, z) in q]
        b = [bm.verts.new((x, y1, z)) for (x, z) in q]
        bm.faces.new(list(reversed(f)))
        bm.faces.new(b)
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((f[i], f[j], b[j], b[i]))


def torus_y(bm, cx, cy, cz, R, r, seg=24, rseg=6):
    """Anneau (tore) dans le plan XZ, axe le long de Y."""
    rings = []
    for k in range(seg):
        a = 2 * math.pi * k / seg
        ring = []
        for m in range(rseg):
            b = 2 * math.pi * m / rseg
            d = R + r * math.cos(b)
            ring.append(bm.verts.new((cx + d * math.cos(a), cy + r * math.sin(b), cz + d * math.sin(a))))
        rings.append(ring)
    for k in range(seg):
        a, b = rings[k], rings[(k + 1) % seg]
        for m in range(rseg):
            n = (m + 1) % rseg
            bm.faces.new((a[m], b[m], b[n], a[n]))


def vault(bm, x0, x1, y0, y1, z, rise, t, seg=10):
    """Voûte en berceau (toit cintré) : arc dans le plan XZ de x0 à x1, épaisseur t, le long de Y."""
    half = (x1 - x0) / 2
    cx = (x0 + x1) / 2
    outer, inner = [], []
    for k in range(seg + 1):
        u = -1 + 2 * k / seg
        zz = z + rise * (1 - u * u)
        outer.append((cx + u * half, zz + t))
        inner.append((cx + u * (half - 0.01), zz))
    prof = outer + list(reversed(inner))
    a = [bm.verts.new((x, y0, zz)) for (x, zz) in prof]
    b = [bm.verts.new((x, y1, zz)) for (x, zz) in prof]
    n = len(prof)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(a)
    bm.faces.new(list(reversed(b)))


def vault_end(bm, x0, x1, y0, y1, z, rise, seg=10):
    """Tympan : remplit le dessous d'une voûte (mur pignon cintré)."""
    half = (x1 - x0) / 2
    cx = (x0 + x1) / 2
    prof = [(cx + (-1 + 2 * k / seg) * half, z + rise * (1 - (-1 + 2 * k / seg) ** 2)) for k in range(seg + 1)]
    a = [bm.verts.new((x, y0, zz)) for (x, zz) in prof]
    b = [bm.verts.new((x, y1, zz)) for (x, zz) in prof]
    n = len(prof)
    bm.faces.new(list(reversed(a)))
    bm.faces.new(b)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((a[i], a[j], b[j], b[i]))


def sphere(bm, c, r, sub=1):
    g = bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=r)
    for v in g["verts"]:
        v.co += Vector(c)


def pipe_path(bm, pts, r, seg=8):
    """Tuyau le long d'une polyligne, coudes arrondis par une sphère à chaque angle."""
    for a, b in zip(pts[:-1], pts[1:]):
        tube(bm, a, b, r, r, seg)
    for p in pts[1:-1]:
        sphere(bm, p, r * 1.02, 1)
    for p in (pts[0], pts[-1]):
        sphere(bm, p, r * 1.15, 1)


# ------------------------------------------------------------------ garage d'exposition
# Ancre : centre de la base, façade vers -Y. Encombrement 37.5 x 26 (comme VoxelKit.garage x 1.5).
def garage():
    W, D, H = 18.75, 13.0, 15.0
    bm = new_bm()
    add_box(bm, -W, -D, 0, W, D, 0.9, 0.2)                      # dalle
    add_box(bm, -W, D - 1.4, 0.9, W, D, H, 0.25)                      # mur du fond
    for sx in (-1, 1):
        add_box(bm, sx * W - (1.4 if sx > 0 else 0), -D + 0.6, 0.9, sx * W + (0 if sx > 0 else 1.4), D, H, 0.25)
    # façade : trois pilastres, linteau, allège sous la vitrine
    for x in (-W + 0.7, -2.7, W - 0.7):
        add_box(bm, x - 1.2, -D, 0.9, x + 1.2, -D + 1.6, H, 0.25)
    add_box(bm, -W, -D + 0.1, 12.6, W, -D + 1.6, H, 0.25)
    add_box(bm, -W + 1.5, -D + 0.2, 0.9, -3.9, -D + 1.5, 2.2, 0.15)
    vault_end(bm, -W, W, -D + 0.3, -D + 1.5, H, 4.2)
    vault_end(bm, -W, W, D - 1.4, D - 0.2, H, 4.2)
    finish("Garage_Body", bm, WALL, False, 3000)

    bm = new_bm()
    vault(bm, -W - 0.8, W + 0.8, -D - 1.0, D + 0.8, H - 0.2, 4.6, 0.6, 12)
    # aérateurs ronds sur le toit
    for (x, y) in ((-8, 4), (8, 4)):
        lathe(bm, [(0.9, 0), (0.9, 1.6), (1.6, 1.7), (1.4, 2.3), (0, 2.5)], 8, x, y, H + 3.6)
    finish("Garage_Roof", bm, DARKC, False, 3000)

    bm = new_bm()
    # bandeau d'enseigne arrondi et liserés d'angle (couleur de la marque)
    rrect(bm, -3.5, -D - 1.2, H + 0.4, 15.5, -D + 0.4, H + 3.6, 1.0, 4)
    for sx in (-1, 1):
        add_box(bm, sx * W - (0.6 if sx > 0 else -0.6) - 0.5, -D - 0.25, 0.9, sx * W - (0.6 if sx > 0 else -0.6) + 0.5, -D + 0.2, H, 0.12)
    add_box(bm, -W - 0.1, -D - 0.3, 11.6, W + 0.1, -D + 0.2, 12.6, 0.15)
    for sx in (-1, 1):
        add_box(bm, sx * (W + 0.05) - 0.2, -D + 1, 4.2, sx * (W + 0.05) + 0.2, D - 1, 5.2, 0.1)
    finish("Garage_Trim", bm, ACCENT, False, 2000)

    bm = new_bm()
    # porte à lattes bombées (côté Blender +X = gauche vue de la rue, comme l'ancienne)
    prof = [(-D + 0.9, 0.9)]
    n = 12
    for k in range(n):
        z0 = 0.9 + k * (11.7 / n)
        prof += [(-D + 0.55, z0 + 0.15), (-D + 0.55, z0 + 11.7 / n - 0.15)]
    prof += [(-D + 0.9, 12.6)]
    extrude_profile(bm, prof, -1.5, W - 1.9)
    add_box(bm, 6.5, -D + 0.2, 1.6, 9.5, -D + 0.6, 2.2, 0.1)   # poignée
    finish("Garage_Door", bm, (0.62, 0.64, 0.7), False, 1000)

    bm = new_bm()
    # menuiseries de la vitrine (verre à part)
    for x in (-W + 2.0, -10.4, -4.2):
        add_box(bm, x - 0.3, -D + 0.4, 2.2, x + 0.3, -D + 1.0, 12.6, 0.05)
    add_box(bm, -W + 1.7, -D + 0.4, 9.6, -3.9, -D + 1.0, 10.1, 0.05)
    finish("Garage_Frame", bm, DARKC, False, 400)

    bm = new_bm()
    add_box(bm, -W + 1.9, -D + 0.75, 2.2, -4.0, -D + 0.85, 12.6)
    finish("Garage_Glass", bm, GLASS, False, 100)

    bm = new_bm()
    lathe(bm, [(1.0, 0), (1.05, 0.2), (1.0, 0.55), (1.05, 0.65), (1.0, 1.35), (1.05, 1.45), (1.0, 1.8), (0.85, 1.95), (0, 1.95)], 10, 0, 0, 0)
    finish("Garage_Drum", bm, RED, False, 400)


# ------------------------------------------------------------------ atelier (machine)
# Ancre : centre de la dalle (36 x 30), façade vers -Y. Corps 16 x 12, 14 de haut, centré en y = +6.
def machine():
    bm = new_bm()
    add_box(bm, -18, -15, 0, 18, 15, 0.7, 0.25)
    add_box(bm, -17.2, -14.2, 0.7, 17.2, 14.2, 1.0, 0.2)
    finish("Machine_Base", bm, (0.62, 0.63, 0.68), False, 300)

    bm = new_bm()
    add_box(bm, -8, 0.2, 1.0, 8, 12.2, 14.0, 0.6)
    # socle en retrait, bandeaux rivetés
    add_box(bm, -8.6, -0.4, 1.0, 8.6, 12.8, 2.4, 0.3)
    for z in (6.0, 11.6):
        add_box(bm, -8.25, -0.05, z, 8.25, 12.45, z + 0.6, 0.15)
        for x in range(-7, 8, 2):
            sphere(bm, (x, -0.12, z + 0.3), 0.16, 0)
    # réservoirs verticaux à l'arrière
    for sx in (-1, 1):
        lathe(bm, [(0, 1.0), (2.0, 1.0), (2.2, 1.6), (2.2, 10.5), (1.6, 11.8), (0.6, 12.3), (0, 12.4)], 12, sx * 10.2, 10.5, 0)
    finish("Machine_Body", bm, (0.5, 0.52, 0.6), False, 3000)

    bm = new_bm()
    # toit en sheds (3 dents) au-dessus du corps
    for i in range(3):
        x0 = -8.4 + i * 5.6
        x1 = x0 + 5.6
        pts = [(x0, 14.0), (x1, 14.0), (x1, 17.6), (x0 + 0.5, 15.0)]
        a = [bm.verts.new((x, -0.6, z)) for (x, z) in pts]
        b = [bm.verts.new((x, 12.8, z)) for (x, z) in pts]
        bm.faces.new(list(reversed(a)))
        bm.faces.new(b)
        for k in range(4):
            j = (k + 1) % 4
            bm.faces.new((a[k], a[j], b[j], b[k]))
    finish("Machine_Roof", bm, DARKC, False, 300)

    bm = new_bm()
    # cheminées (ancien emplacement x = ±3 sur le toit), roue dentée sur la façade, cadre de l'écran
    for (x, h) in ((3, 6.5), (-3, 4.5)):
        lathe(bm, [(1.1, 0), (1.1, h - 0.6), (1.45, h - 0.5), (1.45, h), (0.9, h), (0, h - 0.4)], 10, x, 6.2, 16.0)
    teeth = 14
    ring = []
    for k in range(teeth * 2):
        a = math.pi * k / teeth
        r = 3.0 if k % 2 == 0 else 2.4
        ring.append((r * math.cos(a), r * math.sin(a)))
    for (cx, cz) in ((-5.2, 4.6),):
        f = [bm.verts.new((cx + x, -0.25, cz + z)) for (x, z) in ring]
        b = [bm.verts.new((cx + x, 0.25, cz + z)) for (x, z) in ring]
        bm.faces.new(list(reversed(f)))
        bm.faces.new(b)
        n = len(ring)
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((f[i], f[j], b[j], b[i]))
        sphere(bm, (cx, -0.3, cz), 0.8, 1)
    rrect(bm, -4.8, -0.35, 8.1, 4.8, 0.3, 12.0, 0.5, 3)
    finish("Machine_Metal", bm, DARKC, False, 1500)

    # tuyaux : du flanc du corps jusqu'au plateau lumineux (Blender +X = côté rouge, Roblox -X)
    for name, sx, colr in (("Machine_PipeRed", 1, RED), ("Machine_PipeBlue", -1, BLUE)):
        bm = new_bm()
        pipe_path(bm, [(sx * 8.0, 6.2, 11.0), (sx * 13.0, 6.2, 11.0), (sx * 13.0, 6.2, 2.2), (sx * 13.0, -4.5, 2.2)], 0.95, 10)
        finish(name, bm, colr, True, 1500)

    bm = new_bm()
    # plateau : octogone chanfreiné (10 x 10), le néon du dessus reste une Part
    lathe(bm, [(0, 0), (5.3, 0), (5.4, 0.15), (5.4, 0.85), (5.1, 1.0), (4.3, 1.05), (4.3, 1.0), (0, 1.0)], 8, 0, 0, 0, math.pi / 8)
    finish("Machine_Pad", bm, DARKC, False, 200)

    bm = new_bm()
    # pupitre : pied arrondi, plateau incliné, boutons
    rrect(bm, -1.8, -1.2, 0, 1.8, 1.4, 3.4, 0.5, 3)
    pts = [(-1.6, 3.4), (1.6, 3.4), (1.6, 4.9), (-1.6, 3.9)]
    a = [bm.verts.new((-2.2, y, z)) for (y, z) in pts]
    b = [bm.verts.new((2.2, y, z)) for (y, z) in pts]
    bm.faces.new(a)
    bm.faces.new(list(reversed(b)))
    for k in range(4):
        j = (k + 1) % 4
        bm.faces.new((a[j], a[k], b[k], b[j]))
    for x in (-1.2, 0, 1.2):
        lathe(bm, [(0.28, 0), (0.28, 0.25), (0, 0.3)], 6, x, -1.0, 3.95)
    finish("Machine_Console", bm, (0.35, 0.37, 0.45), False, 400)


# ------------------------------------------------------------------ portail
# Ancre : centre de l'estrade au sol, façade vers -Y. Le vortex (Parts) est centré en (0, 3, 13).
def portal():
    bm = new_bm()
    for i in range(3):
        w, d = 32 - i * 6, 24 - i * 4
        rrect(bm, -w / 2, -d / 2 + i, i, w / 2, d / 2 + i, i + 1, 2.0 - i * 0.4, 4)
        # nez de marche arrondi (léger débord)
        rrect(bm, -w / 2 - 0.15, -d / 2 + i - 0.15, i + 0.82, w / 2 + 0.15, d / 2 + i + 0.15, i + 1.0, 2.1 - i * 0.4, 4)
    finish("Portal_Dais", bm, STONE, False, 1500)

    bm = new_bm()
    # colonnes à base et chapiteau, arc en plein cintre au-dessus du vortex
    for sx in (-1, 1):
        lathe(bm, [(1.7, 0), (1.7, 0.6), (1.45, 0.9), (1.3, 1.2), (1.25, 9.0), (1.45, 9.4), (1.8, 9.8), (1.8, 10.3), (0, 10.3)], 10, sx * 11, 3, 3)
    arch_y(bm, 0, 13.3, 9.4, 12.6, 1.4, 4.6, 0, math.pi, 16)
    finish("Portal_Arch", bm, (0.82, 0.79, 0.72), False, 2500)

    bm = new_bm()
    for sx in (-1, 1):
        add_box(bm, sx * 11 - 2.3, 0.7, 3, sx * 11 + 2.3, 5.3, 4.2, 0.2)    # plinthes
        add_box(bm, sx * 11 - 2.0, 0.9, 12.9, sx * 11 + 2.0, 5.1, 13.6, 0.15)  # tailloirs
    # clé de voûte et voussoirs saillants
    add_box(bm, -1.6, 1.0, 21.6, 1.6, 5.0, 26.3, 0.25)
    for a in (math.radians(40), math.radians(140)):
        cx, cz = 11.0 * math.cos(a), 13.3 + 11.0 * math.sin(a)
        add_box(bm, cx - 1.0, 1.1, cz - 1.0, cx + 1.0, 4.9, cz + 1.0, 0.2)
    finish("Portal_Trim", bm, STONE_D, False, 800)

    bm = new_bm()
    torus_y(bm, 0, 3.0, 13.0, 8.6, 0.55, 28, 6)
    finish("Portal_Ring", bm, (0.7, 0.45, 1.0), True, 800)

    bm = new_bm()
    # gemme taillée (octaèdre allongé) posée devant chaque colonne
    g = [bm.verts.new(p) for p in ((0, 0, 1.1), (0.6, 0, 0), (0, 0.6, 0), (-0.6, 0, 0), (0, -0.6, 0), (0, 0, -1.1))]
    for i in range(4):
        a, b = g[1 + i], g[1 + (i + 1) % 4]
        bm.faces.new((g[0], a, b))
        bm.faces.new((g[5], b, a))
    finish("Portal_Gem", bm, (0.75, 0.5, 1.0), False, 20)


# ------------------------------------------------------------------ marché
# Market_Deck : ancre au centre du plancher (44 x 28). Stall_* : ancre au centre d'un étal (posé 3 fois).
def market():
    bm = new_bm()
    add_box(bm, -22, -14, 0, 22, 14, 0.6, 0.2)
    n = 20
    for i in range(n):
        x0 = -21.8 + i * 43.6 / n
        add_box(bm, x0 + 0.08, -13.8, 0.6, x0 + 43.6 / n - 0.08, 13.8, 1.0, 0.06)
    for sy in (-1, 1):
        add_box(bm, -22, sy * 14 - (0.5 if sy > 0 else -0.5) - 0.4, 0, 22, sy * 14 - (0.5 if sy > 0 else -0.5) + 0.4, 0.9, 0.1)
    finish("Market_Deck", bm, (0.69, 0.49, 0.33), False, 2000)

    bm = new_bm()
    # poteaux tournés, comptoir en planches, panneau du fond
    for px in (-4.5, 4.5):
        for py in (-4.5, 4.5):
            lathe(bm, [(0.6, 0), (0.6, 0.4), (0.42, 0.6), (0.4, 8.6), (0.5, 8.8), (0.5, 9.2), (0, 9.2)], 8, px, py, 0)
    for k in range(4):
        z0 = k * 0.75
        add_box(bm, -5, -5.0, z0, 5, -3.0 + (0.12 if k % 2 else 0), z0 + 0.72, 0.08)
    add_box(bm, -5.3, -5.3, 3.0, 5.3, -2.7, 3.4, 0.12)
    add_box(bm, -4, 4.2, 3.0, 4, 4.8, 7.0, 0.12)
    finish("Stall_Wood", bm, WOOD, False, 1500)

    # toile bombée à lambrequin festonné, en bandes de deux couleurs
    for name, parity, colr in (("Stall_CanvasA", 0, RED), ("Stall_CanvasB", 1, (0.97, 0.97, 0.97))):
        bm = new_bm()
        n = 5
        w = 11.2 / n
        for i in range(n):
            if i % 2 != parity:
                continue
            x0 = -5.6 + i * w
            vault(bm, -6.0, 6.0, x0, x0 + w, 9.2, 1.3, 0.25, 8)
        finish(name, bm, colr, False, 1500)
    # Les bandes ci-dessus sont tracées le long de Y : on les tourne de 90° pour qu'elles courent en X
    for name in ("Stall_CanvasA", "Stall_CanvasB"):
        ob = bpy.data.objects[name]
        me = ob.data
        for v in me.vertices:
            x, y = v.co.x, v.co.y
            v.co.x, v.co.y = y, -x
        # lambrequin : festons sous le bord avant
        bm = bmesh.new()
        bm.from_mesh(me)
        n = 5
        w = 11.2 / n
        par = 0 if name.endswith("A") else 1
        for i in range(n):
            if i % 2 != par:
                continue
            cx = -5.6 + (i + 0.5) * w
            pts = []
            for k in range(7):
                a = math.pi * k / 6
                pts.append((cx - (w / 2) * math.cos(a), 9.2 - 0.8 * math.sin(a)))
            f = [bm.verts.new((x, -6.05, z)) for (x, z) in pts]
            b = [bm.verts.new((x, -5.85, z)) for (x, z) in pts]
            bm.faces.new(f)
            bm.faces.new(list(reversed(b)))
            for k in range(len(pts)):
                j = (k + 1) % len(pts)
                bm.faces.new((f[j], f[k], b[k], b[j]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(me)
        bm.free()

    bm = new_bm()
    # cagettes sur le comptoir
    for x in (-3, 0, 3):
        add_box(bm, x - 1.2, -5.0, 3.4, x + 1.2, -3.2, 4.2, 0.08)
    finish("Stall_Crates", bm, WOOD_D, False, 600)

    bm = new_bm()
    r = random.Random(5)
    for x in (-3, 0, 3):
        for k in range(5):
            sphere(bm, (x + r.uniform(-0.8, 0.8), -4.1 + r.uniform(-0.5, 0.5), 4.25 + r.uniform(0, 0.35)), 0.42, 1)
    finish("Stall_Goods", bm, (1.0, 0.55, 0.35), False, 1500)


# ------------------------------------------------------------------ chariot de glaces
# Ancre : au sol, au centre ; poignée côté +Y.
def cart():
    bm = new_bm()
    rrect(bm, -3, -1.5, 1.2, 3, 1.5, 3.9, 0.6, 3)
    rrect(bm, -3.2, -1.7, 3.9, 3.2, 1.7, 4.3, 0.7, 3)
    finish("Cart_Body", bm, (0.98, 0.98, 0.98), False, 600)

    bm = new_bm()
    for sx in (-1, 1):
        # roue (axe le long de X) : tore aplati + moyeu
        rings = []
        seg = 12
        for k in range(seg):
            a = 2 * math.pi * k / seg
            ring = []
            for (dx, rr) in ((-0.25, 0.75), (-0.25, 0.95), (0.25, 0.95), (0.25, 0.75)):
                ring.append(bm.verts.new((sx * 3.0 + dx, rr * math.cos(a), 0.95 + rr * math.sin(a))))
            rings.append(ring)
        for k in range(seg):
            a, b = rings[k], rings[(k + 1) % seg]
            for m in range(4):
                n = (m + 1) % 4
                bm.faces.new((a[m], b[m], b[n], a[n]))
    tube(bm, (-3.3, 0, 0.95), (3.3, 0, 0.95), 0.12, 0.12, 6)
    tube(bm, (0, 1.5, 3.4), (0, 3.0, 3.6), 0.12, 0.12, 6)
    tube(bm, (-1.0, 3.0, 3.6), (1.0, 3.0, 3.6), 0.14, 0.14, 6)
    tube(bm, (0, 0, 4.3), (0, 0, 8.4), 0.15, 0.15, 6)
    finish("Cart_Metal", bm, (0.5, 0.52, 0.58), False, 800)

    for name, parity, colr in (("Cart_ParasolA", 0, (1.0, 0.55, 0.7)), ("Cart_ParasolB", 1, (0.98, 0.98, 0.98))):
        bm = new_bm()
        seg = 12
        tip = bm.verts.new((0, 0, 9.6))
        for k in range(seg):
            if k % 2 != parity:
                continue
            a0, a1 = 2 * math.pi * k / seg, 2 * math.pi * (k + 1) / seg
            p0 = bm.verts.new((3.8 * math.cos(a0), 3.8 * math.sin(a0), 8.2))
            p1 = bm.verts.new((3.8 * math.cos(a1), 3.8 * math.sin(a1), 8.2))
            q0 = bm.verts.new((3.8 * math.cos(a0), 3.8 * math.sin(a0), 8.05))
            q1 = bm.verts.new((3.8 * math.cos(a1), 3.8 * math.sin(a1), 8.05))
            t2 = bm.verts.new((0, 0, 9.45))
            bm.faces.new((tip, p0, p1))
            bm.faces.new((t2, q1, q0))
            bm.faces.new((p0, q0, q1, p1))
        finish(name, bm, colr, False, 200)

    bm = new_bm()
    for x in (-1.6, 0, 1.6):
        lathe(bm, [(0.12, 0), (0.5, 0.75), (0.5, 0.8), (0, 0.8)], 8, x, -0.6, 4.3)
    finish("Cart_Cones", bm, (0.85, 0.62, 0.35), False, 400)

    bm = new_bm()
    for i, x in enumerate((-1.6, 0, 1.6)):
        blob(bm, (x, -0.6, 5.45), 0.55, 1, 1.0, 0.15, i)
    finish("Cart_Scoops", bm, (1.0, 0.75, 0.82), True, 800)


def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.unit_settings.system = "NONE"
    garage()
    machine()
    portal()
    market()
    cart()


# Planche : les bâtiments montés (pièces à leur place), pour juger l'ensemble
LAYOUT = {
    "Garage_": [(0, 0, 0)],
    "Machine_": [(48, 0, 0)],
    "Portal_": [(90, 0, 0)],
    "Market_": [(140, 0, 0)],
    "Stall_": [(126, -2, 1.0), (140, 4, 1.0), (154, -2, 1.0)],
    "Cart_": [(175, -5, 0)],
}
EXTRA = {"Machine_Pad": [(57, -9, 1.0), (39, -9, 1.0)], "Machine_Console": [(32, -4, 1.0)],
         "Garage_Drum": [(-21, 3, 0.9), (-21, 6, 0.9)], "Portal_Gem": [(79, 1, 17), (101, 1, 17)]}


def render_built():
    sc = bpy.context.scene
    for name, ob, colr, smooth, _ in T.PIECES:
        m = bpy.data.materials.new(name + "_m")
        m.use_nodes = True
        bsdf = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        bsdf.inputs["Base Color"].default_value = (colr[0] ** 2.2, colr[1] ** 2.2, colr[2] ** 2.2, 1)
        bsdf.inputs["Roughness"].default_value = 0.7
        ob.data.materials.append(m)
        spots = EXTRA.get(name) or next(v for k, v in LAYOUT.items() if name.startswith(k))
        ob.location = spots[0]
        for loc in spots[1:]:
            c = ob.copy()
            sc.collection.objects.link(c)
            c.location = loc
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    sc.collection.objects.link(cam)
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 215
    cam.location = (60, -165, 110)
    cam.rotation_euler = (math.radians(58), 0, math.radians(-12))
    sc.camera = cam
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
    sun.data.energy = 3.5
    sun.rotation_euler = (math.radians(50), math.radians(10), math.radians(-35))
    sc.collection.objects.link(sun)
    w = bpy.data.worlds.new("W")
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.6, 0.68, 1)
    sc.world = w
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x, sc.render.resolution_y = 2000, 900
    sc.render.filepath = T.SHEET
    bpy.ops.render.render(write_still=True)


build()
T.meta_and_export()
bpy.ops.wm.save_as_mainfile(filepath=T.BLEND)
if "--render" in T.ARGS:
    render_built()
