# Throw the Car - la dépanneuse de la plateforme de lancer, refaite en Blender (remplace la version
# en blocs de VoxelKit.towTruck). Une grosse dépanneuse de chantier façon jouet : capot arrondi,
# calandre chromée, cabine au pare-brise incliné, rampe de gyrophares, cheminées chromées, coffres
# latéraux, flèche télescopique à chevrons et poulie au bout.
#
#   "C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" -b --python blender/towtruck.py -- [--render]
#
# Sorties : assets/kits/towtruck.fbx / .blend / _meta.json, src/shared/Config/TowTruckMeta.luau,
# assets/renders/towtruck_*.png (avec --render).
#
# Repère (comme townkit.py) : Blender X = largeur, -Y = avant du camion, Z = haut ; en Roblox
# (x, y, z) Blender -> (-x, z, y) : l'avant regarde vers -Z. Toutes les pièces ont leur origine au
# sol sous le centre du camion ; une pièce = une couleur (la couleur est donnée par Roblox).
# Les roues (Wheel_*) et leurs jantes (Hub_*) sont centrées sur leur essieu : le jeu les fait tourner.
import os, sys, math, json
import bpy, bmesh
from mathutils import Vector, Matrix

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import townkit as T
from townkit import new_bm, finish, add_box, extrude_profile, lathe, tube

T.KIT_NAME, T.SOURCE = "TowTruckKit", "towtruck"
T.FBX = os.path.join(T.OUT_DIR, "towtruck.fbx")
T.BLEND = os.path.join(T.OUT_DIR, "towtruck.blend")
T.META = os.path.join(T.OUT_DIR, "towtruck_meta.json")
T.LUAU = os.path.join(T.ROOT, "src", "shared", "Config", "TowTruckMeta.luau")
T.PREVIEW_DIR = os.path.join(T.ROOT, "tools", "TowTruckPreview")
RENDER_DIR = os.path.join(T.ROOT, "assets", "renders")

# Couleurs d'aperçu (Roblox applique les vraies, voir TowTruck.COLORS côté serveur)
PAINT = (1.0, 0.77, 0.14)
DARK = (0.15, 0.16, 0.19)
CHROME = (0.82, 0.84, 0.88)
GLASS = (0.45, 0.68, 0.88)
STRIPE = (0.12, 0.12, 0.14)
GLOW = (1.0, 0.97, 0.86)
BEACON = (1.0, 0.55, 0.12)
TAIL = (1.0, 0.2, 0.16)
TIRE = (0.11, 0.11, 0.13)

W = 5.9  # demi-largeur de la caisse
AXLE_Z = 2.55
TIRE_R = 2.55
AXLES = (-12.4, 7.6, 12.6)  # Y des essieux (avant, arrière 1, arrière 2)
BOOM_BASE = Vector((0.0, 2.6, 7.6))
BOOM_ANGLE = math.radians(28)
BOOM_LEN = 21.0
BOOM_DIR = Vector((0.0, math.cos(BOOM_ANGLE), math.sin(BOOM_ANGLE)))
TIP = BOOM_BASE + BOOM_DIR * BOOM_LEN


# ------------------------------------------------------------------ outils
def xform(verts, m):
    for v in verts:
        v.co = m @ v.co


def cyl_x(bm, cx, cy, cz, r, x0, x1, seg=16, bevel=0.0):
    """Cylindre d'axe X (roues, tambours, poulies)."""
    ring0, ring1 = [], []
    for k in range(seg):
        a = 2 * math.pi * k / seg
        y, z = cy + r * math.cos(a), cz + r * math.sin(a)
        ring0.append(bm.verts.new((x0, y, z)))
        ring1.append(bm.verts.new((x1, y, z)))
    for k in range(seg):
        j = (k + 1) % seg
        bm.faces.new((ring0[k], ring0[j], ring1[j], ring1[k]))
    bm.faces.new(list(reversed(ring0)))
    bm.faces.new(ring1)
    if bevel > 0:
        edges = [e for e in bm.edges if all(v in ring0 or v in ring1 for v in e.verts) and (all(v in ring0 for v in e.verts) or all(v in ring1 for v in e.verts))]
        bmesh.ops.bevel(bm, geom=edges, offset=bevel, segments=1, affect="EDGES", profile=0.5)


def cyl_y(bm, cx, cz, r, y0, y1, seg=14):
    """Cylindre d'axe Y (phares, feux)."""
    ring0, ring1 = [], []
    for k in range(seg):
        a = 2 * math.pi * k / seg
        x, z = cx + r * math.cos(a), cz + r * math.sin(a)
        ring0.append(bm.verts.new((x, y0, z)))
        ring1.append(bm.verts.new((x, y1, z)))
    for k in range(seg):
        j = (k + 1) % seg
        bm.faces.new((ring0[j], ring0[k], ring1[k], ring1[j]))
    bm.faces.new(ring0)
    bm.faces.new(list(reversed(ring1)))


def arch_x(bm, cy, cz, r_in, r_out, x0, x1, a0=0.0, a1=math.pi, seg=12):
    """Arc (portion d'anneau) dans le plan YZ, épaisseur le long de X : passages de roue."""
    for k in range(seg):
        b0 = a0 + (a1 - a0) * k / seg
        b1 = a0 + (a1 - a0) * (k + 1) / seg
        q = [(cy + r_in * math.cos(b0), cz + r_in * math.sin(b0)), (cy + r_out * math.cos(b0), cz + r_out * math.sin(b0)),
             (cy + r_out * math.cos(b1), cz + r_out * math.sin(b1)), (cy + r_in * math.cos(b1), cz + r_in * math.sin(b1))]
        f = [bm.verts.new((x0, y, z)) for (y, z) in q]
        b = [bm.verts.new((x1, y, z)) for (y, z) in q]
        bm.faces.new(f)
        bm.faces.new(list(reversed(b)))
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((f[j], f[i], b[i], b[j]))


def box_along(bm, p0, p1, w, h, bevel=0.0):
    """Poutre de section w (X) x h, de p0 à p1 dans le plan YZ (flèche, vérin)."""
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    L = d.length
    ang = math.atan2(d.z, d.y)
    verts = add_box(bm, -w / 2, 0, -h / 2, w / 2, L, h / 2, 0.0)
    m = Matrix.Translation(p0) @ Matrix.Rotation(ang, 4, "X")
    xform(verts, m)
    if bevel > 0:
        edges = list({e for v in verts for e in v.link_edges})
        bmesh.ops.bevel(bm, geom=edges, offset=bevel, segments=1, affect="EDGES", profile=0.5)


def rbox(bm, x0, y0, z0, x1, y1, z1, bevel=0.18):
    return add_box(bm, x0, y0, z0, x1, y1, z1, bevel)


def profile_x(bm, pts, x0, x1, bevel=0.0):
    """Profil (y, z) extrudé en X, arêtes adoucies si bevel."""
    before = set(bm.edges)
    extrude_profile(bm, pts, x0, x1)
    if bevel > 0:
        new = [e for e in bm.edges if e not in before]
        bmesh.ops.bevel(bm, geom=new, offset=bevel, segments=2, affect="EDGES", profile=0.5)


# ------------------------------------------------------------------ pièces
def paint():
    bm = new_bm()
    # Capot arrondi : profil de côté, de la calandre au pare-brise
    hood = [(-16.6, 3.2), (-16.6, 6.4), (-16.2, 7.15), (-15.2, 7.55), (-10.6, 7.75), (-10.6, 3.2)]
    profile_x(bm, hood, -W + 0.6, W - 0.6, bevel=0.32)
    # Cabine au pare-brise incliné
    cab = [(-10.7, 3.2), (-10.7, 7.7), (-8.7, 12.0), (-8.1, 12.5), (-3.0, 12.5), (-2.4, 11.9), (-2.4, 3.2)]
    profile_x(bm, cab, -W, W, bevel=0.35)
    # Ailes avant (passages de roue) et bas de caisse
    for sx in (-1, 1):
        x0, x1 = (W - 0.1, W + 0.7) if sx > 0 else (-W - 0.7, -W + 0.1)
        arch_x(bm, AXLES[0], AXLE_Z, TIRE_R + 0.35, TIRE_R + 1.05, x0, x1, 0, math.pi, 14)
        rbox(bm, min(x0, x1), -10.6, 2.9, max(x0, x1), -2.4, 3.9, 0.12)
    # Coffres latéraux de la partie arrière
    for sx in (-1, 1):
        xa, xb = (W - 1.55, W + 0.35) if sx > 0 else (-W - 0.35, -W + 1.55)
        rbox(bm, xa, -1.8, 3.1, xb, 4.4, 6.9, 0.2)
        rbox(bm, xa, 15.0, 3.1, xb, 17.2, 6.9, 0.2)
        # garde-boue plat au-dessus des deux essieux arrière
        profile_x(bm, [(4.7, 5.35), (5.4, 6.05), (14.3, 6.05), (14.95, 5.35)], xa, xb, bevel=0.1)
    # Flèche, partie extérieure (la plus grosse), de la tourelle aux deux tiers
    box_along(bm, BOOM_BASE, BOOM_BASE + BOOM_DIR * 13.5, 1.9, 1.7, 0.16)
    # Joues de la tourelle
    for sx in (-1, 1):
        rbox(bm, sx * 1.15 - 0.3, 0.6, 5.3, sx * 1.15 + 0.3, 4.6, 8.9, 0.12)
    # Visière au-dessus du pare-brise
    profile_x(bm, [(-9.4, 12.35), (-8.4, 12.7), (-8.1, 12.5), (-8.7, 12.05)], -W + 0.2, W - 0.2)
    # Chevrons jaunes sur le pare-chocs arrière noir
    for i in range(5):
        x = -4.8 + i * 2.4
        q = [(x, 18.12, 1.85), (x + 1.1, 18.12, 1.85), (x + 1.9, 18.12, 3.25), (x + 0.8, 18.12, 3.25)]
        f = [bm.verts.new(p) for p in q]
        b = [bm.verts.new((p[0], p[1] + 0.06, p[2])) for p in q]
        bm.faces.new(list(reversed(f)))
        bm.faces.new(b)
        for k in range(4):
            j = (k + 1) % 4
            bm.faces.new((f[k], f[j], b[j], b[k]))
    return finish("Truck_Paint", bm, PAINT, budget=7000)


def dark():
    bm = new_bm()
    # Châssis et plateau
    rbox(bm, -4.2, -15.8, 1.5, 4.2, 17.6, 3.2, 0.1)
    rbox(bm, -W + 0.2, -2.2, 3.2, W - 0.2, 17.4, 4.9, 0.12)
    # Pare-chocs avant massif et crochets de remorquage
    rbox(bm, -W - 0.5, -18.2, 1.7, W + 0.5, -16.6, 3.4, 0.25)
    # Grille de la calandre (fond)
    rbox(bm, -3.6, -16.75, 3.7, 3.6, -16.55, 6.5, 0.05)
    # Tourelle de la grue et tambour du treuil
    lathe(bm, [(0, 0), (2.4, 0), (2.4, 1.3), (2.0, 1.6), (0, 1.6)], seg=16, cx=0, cy=2.6, z0=4.9)
    cyl_x(bm, 0, 7.4, 5.9, 1.0, -1.6, 1.6, seg=14)
    # Rampe de gyrophares (socle) et rétroviseurs
    rbox(bm, -4.6, -8.0, 12.5, 4.6, -6.6, 13.1, 0.12)
    for sx in (-1, 1):
        rbox(bm, sx * (W + 0.1) - 0.15, -10.2, 8.4, sx * (W + 1.3) + 0.15, -9.9, 8.7, 0.05)
        rbox(bm, sx * (W + 1.0) - 0.3, -10.3, 7.5, sx * (W + 1.0) + 0.3, -10.0, 10.0, 0.08)
    # Chevrons sur la flèche (bandes noires) et partie intérieure de la flèche
    for i in range(3):
        a = 10.3 + i * 1.1
        box_along(bm, BOOM_BASE + BOOM_DIR * a, BOOM_BASE + BOOM_DIR * (a + 0.55), 1.98, 1.78)
    # Barre anti-encastrement et chevrons du pare-chocs arrière
    rbox(bm, -W - 0.2, 17.2, 1.8, W + 0.2, 18.1, 3.3, 0.12)
    # Marchepieds
    for sx in (-1, 1):
        xa, xb = (W - 0.2, W + 0.9) if sx > 0 else (-W - 0.9, -W + 0.2)
        rbox(bm, xa, -9.8, 2.2, xb, -6.6, 2.55, 0.06)
        rbox(bm, xa, -6.0, 2.2, xb, -3.0, 2.55, 0.06)
    return finish("Truck_Dark", bm, DARK, budget=6000)


def chrome():
    bm = new_bm()
    # Cadre de calandre et barreaux verticaux
    rbox(bm, -3.9, -16.9, 3.5, 3.9, -16.6, 3.8, 0.04)
    rbox(bm, -3.9, -16.9, 6.4, 3.9, -16.6, 6.7, 0.04)
    for i in range(9):
        x = -3.4 + i * 0.85
        rbox(bm, x - 0.13, -16.92, 3.8, x + 0.13, -16.62, 6.4, 0.03)
    # Liseré du pare-chocs
    rbox(bm, -W - 0.4, -18.35, 3.0, W + 0.4, -18.05, 3.3, 0.05)
    # Cheminées d'échappement derrière la cabine
    for sx in (-1, 1):
        tube(bm, (sx * (W - 0.7), -1.7, 4.8), (sx * (W - 0.7), -1.7, 14.6), 0.42, 0.42, seg=10)
        tube(bm, (sx * (W - 0.7), -1.7, 7.0), (sx * (W - 0.7), -2.3, 7.0), 0.3, 0.3, seg=8)
    # Miroirs
    for sx in (-1, 1):
        rbox(bm, sx * (W + 1.0) - 0.36, -10.5, 7.6, sx * (W + 1.0) + 0.36, -10.3, 9.9, 0.06)
    # Partie intérieure télescopique de la flèche, vérin et poulie de bout
    box_along(bm, BOOM_BASE + BOOM_DIR * 12.8, TIP, 1.15, 1.0, 0.08)
    tube(bm, (0, 7.2, 5.0), tuple(BOOM_BASE + BOOM_DIR * 8.0 + Vector((0, 0.3, -0.9))), 0.42, 0.42, seg=10)
    cyl_x(bm, TIP.y, TIP.y, TIP.z, 0.75, -0.75, 0.75, seg=16)
    rbox(bm, -0.9, TIP.y - 0.4, TIP.z - 0.4, 0.9, TIP.y + 0.4, TIP.z + 0.4, 0.05)
    # Poignées des coffres
    for sx in (-1, 1):
        x = sx * (W + 0.4)
        rbox(bm, x - 0.08, 0.2, 5.6, x + 0.08, 2.4, 5.8, 0.02)
        rbox(bm, x - 0.08, 15.4, 5.6, x + 0.08, 16.8, 5.8, 0.02)
    return finish("Truck_Chrome", bm, CHROME, budget=6000)


def stripe():
    bm = new_bm()
    # Double bande sur le capot et le toit
    for sx in (-1, 1):
        profile_x(bm, [(-16.1, 7.25), (-15.2, 7.62), (-10.7, 7.82), (-10.7, 7.7), (-15.2, 7.5), (-16.1, 7.13)], sx * 0.55, sx * 1.55)
        rbox(bm, min(sx * 0.55, sx * 1.55), -8.0 + 1.5, 12.48, max(sx * 0.55, sx * 1.55), -3.1, 12.62, 0.0)
    # Bande latérale sur la cabine et les coffres, et chevrons du pare-chocs arrière
    for sx in (-1, 1):
        x0, x1 = sx * W, sx * (W + 0.08)
        rbox(bm, min(x0, x1), -10.4, 6.0, max(x0, x1), -2.7, 6.7, 0.0)
        x0, x1 = sx * (W + 0.35), sx * (W + 0.43)
        rbox(bm, min(x0, x1), -1.6, 4.0, max(x0, x1), 4.2, 4.5, 0.0)
        rbox(bm, min(x0, x1), 15.2, 4.0, max(x0, x1), 17.0, 4.5, 0.0)
    return finish("Truck_Stripe", bm, STRIPE, budget=2000)


def glass():
    bm = new_bm()
    # Pare-brise sur la pente de la cabine et vitres latérales
    a, b = Vector((0, -10.55, 7.95)), Vector((0, -8.7, 11.85))
    d = (b - a)
    n = Vector((0, -d.z, d.y)).normalized() * 0.06
    pts = [(-W + 0.5, a), (W - 0.5, a), (W - 0.5, b), (-W + 0.5, b)]
    f = [bm.verts.new((x, p.y + n.y, p.z + n.z)) for (x, p) in pts]
    g = [bm.verts.new((x, p.y - n.y * 2, p.z - n.z * 2)) for (x, p) in pts]
    bm.faces.new(f)
    bm.faces.new(list(reversed(g)))
    for k in range(4):
        j = (k + 1) % 4
        bm.faces.new((g[k], g[j], f[j], f[k]))
    for sx in (-1, 1):
        x0, x1 = sx * (W - 0.05), sx * (W + 0.07)
        profile_x(bm, [(-9.9, 8.0), (-8.5, 11.4), (-3.2, 11.4), (-3.2, 8.0)], min(x0, x1), max(x0, x1))
    rbox(bm, -W + 0.6, -2.47, 8.2, W - 0.6, -2.33, 11.3, 0.0)
    return finish("Truck_Glass", bm, GLASS, budget=600)


def glow():
    bm = new_bm()
    for sx in (-1, 1):
        cyl_y(bm, sx * 4.75, 5.15, 0.78, -16.95, -16.5, seg=16)
        rbox(bm, sx * 4.75 - 0.7, -18.4, 2.0, sx * 4.75 + 0.7, -18.2, 2.5, 0.03)
    return finish("Truck_Glow", bm, GLOW, budget=600)


def beacon():
    bm = new_bm()
    for x in (-3.6, -1.2, 1.2, 3.6):
        lathe(bm, [(0, 0), (0.62, 0), (0.62, 0.55), (0.45, 0.85), (0, 0.9)], seg=12, cx=x, cy=-7.3, z0=13.1)
    return finish("Truck_Beacon", bm, BEACON, budget=600)


def tail():
    bm = new_bm()
    for sx in (-1, 1):
        rbox(bm, sx * 4.6 - 0.65, 18.1, 4.0, sx * 4.6 + 0.65, 18.35, 5.0, 0.05)
        rbox(bm, sx * 4.6 - 0.65, 17.15, 5.3, sx * 4.6 + 0.65, 17.35, 6.3, 0.05)
    return finish("Truck_Tail", bm, TAIL, budget=300)


def wheels():
    for i, y in enumerate(AXLES):
        for sx, side in ((-1, "R"), (1, "L")):
            x_out = sx * (W + 0.15)
            x_in = sx * (W - 1.85)
            bm = new_bm()
            # Pneu épais aux flancs arrondis, crampons
            prof = [(1.4, -0.95), (2.1, -1.0), (2.45, -0.85), (TIRE_R, -0.5), (TIRE_R, 0.5), (2.45, 0.85), (2.1, 1.0), (1.4, 0.95)]
            seg = 20
            rings = []
            for k in range(seg):
                a = 2 * math.pi * k / seg
                bump = 0.09 if k % 2 == 0 else 0.0
                ring = []
                for (r, t) in prof:
                    rr = r + (bump if r >= TIRE_R - 0.01 else 0)
                    ring.append(bm.verts.new(((x_out + x_in) / 2 + t, y + rr * math.cos(a), AXLE_Z + rr * math.sin(a))))
                rings.append(ring)
            for k in range(seg):
                r0, r1 = rings[k], rings[(k + 1) % seg]
                for j in range(len(prof) - 1):
                    bm.faces.new((r0[j], r1[j], r1[j + 1], r0[j + 1]))
                bm.faces.new((r0[-1], r1[-1], r1[0], r0[0]))
            finish("Wheel_%d%s" % (i + 1, side), bm, TIRE, budget=800)
            # Jante chromée côté extérieur, moyeu et écrous
            bm = new_bm()
            xo = (x_out + x_in) / 2 + sx * 0.97
            xi = (x_out + x_in) / 2 + sx * 0.55
            cyl_x(bm, 0, y, AXLE_Z, 1.45, min(xo, xi), max(xo, xi), seg=16)
            xh = xo + sx * 0.25
            cyl_x(bm, 0, y, AXLE_Z, 0.55, min(xo, xh), max(xo, xh), seg=10)
            for k in range(6):
                a = 2 * math.pi * k / 6
                rbox(bm, min(xo, xo + sx * 0.12) - 0.0, y + 0.95 * math.cos(a) - 0.13, AXLE_Z + 0.95 * math.sin(a) - 0.13,
                     max(xo, xo + sx * 0.12), y + 0.95 * math.cos(a) + 0.13, AXLE_Z + 0.95 * math.sin(a) + 0.13, 0.0)
            finish("Hub_%d%s" % (i + 1, side), bm, CHROME, budget=600)


def build():
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    paint(); dark(); chrome(); stripe(); glass(); glow(); beacon(); tail(); wheels()


def write_tip():
    """Ajoute le bout de la grue (axes Roblox) au module généré."""
    tip_rbx = (-TIP.x, TIP.z, TIP.y)
    with open(T.LUAU, "r", encoding="utf-8") as f:
        src = f.read()
    src = src.replace("return {", "local CRANE_TIP = V(%.3f, %.3f, %.3f) -- bout de la flèche (poulie), relatif à l'origine\nreturn {\n\t_tip = CRANE_TIP," % tip_rbx, 1)
    with open(T.LUAU, "w", encoding="utf-8", newline="\n") as f:
        f.write(src)
    print("CRANE_TIP", tip_rbx)


def render():
    """Trois vues (avant 3/4, côté, arrière 3/4) avec les couleurs du jeu, pour valider le dessin."""
    sc = bpy.context.scene
    for name, ob, colr, smooth, _ in T.PIECES:
        m = bpy.data.materials.new(name + "_m")
        m.use_nodes = True
        bsdf = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        bsdf.inputs["Base Color"].default_value = (colr[0] ** 2.2, colr[1] ** 2.2, colr[2] ** 2.2, 1)
        metal = name.startswith(("Truck_Chrome", "Hub_"))
        bsdf.inputs["Metallic"].default_value = 0.9 if metal else 0.0
        bsdf.inputs["Roughness"].default_value = 0.25 if metal else 0.55
        if name in ("Truck_Glow", "Truck_Beacon", "Truck_Tail"):
            bsdf.inputs["Emission Color"].default_value = (colr[0] ** 2.2, colr[1] ** 2.2, colr[2] ** 2.2, 1)
            bsdf.inputs["Emission Strength"].default_value = 1.3
        ob.data.materials.append(m)
    ground = bpy.data.objects.new("Ground", bpy.data.meshes.new("Ground"))
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=60)
    bm.to_mesh(ground.data)
    sc.collection.objects.link(ground)
    gm = bpy.data.materials.new("G")
    gm.use_nodes = True
    next(n for n in gm.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (0.35, 0.36, 0.4, 1)
    ground.data.materials.append(gm)
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
    sun.data.energy = 3.2
    sun.rotation_euler = (math.radians(45), math.radians(15), math.radians(-30))
    sc.collection.objects.link(sun)
    w = bpy.data.worlds.new("W")
    w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (0.6, 0.72, 0.85, 1)
    bg.inputs[1].default_value = 1.0
    sc.world = w
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x, sc.render.resolution_y = 1400, 900
    sc.view_settings.view_transform = "Standard"
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.lens = 40
    target = Vector((0, 2, 7))
    for tag, pos in (("avant", (-30, -42, 16)), ("cote", (-58, 2, 12)), ("arriere", (30, 50, 22))):
        cam.location = pos
        cam.rotation_euler = (target - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = os.path.join(RENDER_DIR, "towtruck_%s.png" % tag)
        bpy.ops.render.render(write_still=True)


build()
T.meta_and_export()
write_tip()
bpy.ops.wm.save_as_mainfile(filepath=T.BLEND)
if "--render" in T.ARGS:
    render()
