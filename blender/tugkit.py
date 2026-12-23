# Throw the Car - la zone de tir à la corde des bases, modélisée dans Blender : podium du tireur et son
# cale-pied, sol de salle de sport, rails de la piste, portique d'arrivée, cadre du panneau, matériel de
# musculation (haltères, kettlebells, pneu de tracteur, bol de magnésie), rouleau de corde, projecteurs, fanions.
#
#   "C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" -b --python blender/tugkit.py -- [--render]
#
# Sorties : assets/kits/tugkit.fbx / .blend / _meta.json, src/shared/Config/TugKitMeta.luau,
# assets/renders/tugkit.png (avec --render). Le jeu les pose dans src/server/Services/TugStation.luau.
#
# Repère : Blender (x, y, z) -> Roblox (-x, z, y). Le joueur regarde vers -Z Roblox, donc vers -Y ici.
# Une pièce = une couleur (donnée par Roblox) ; origine au sol, au centre de la pièce.
import os, sys, math
import bpy, bmesh
from mathutils import Vector, Matrix

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import townkit as T
from townkit import new_bm, finish, add_box, lathe, tube, extrude_profile

T.KIT_NAME, T.SOURCE = "TugKit", "tugkit"
T.FBX = os.path.join(T.OUT_DIR, "tugkit.fbx")
T.BLEND = os.path.join(T.OUT_DIR, "tugkit.blend")
T.META = os.path.join(T.OUT_DIR, "tugkit_meta.json")
T.LUAU = os.path.join(T.ROOT, "src", "shared", "Config", "TugKitMeta.luau")
T.write_preview = lambda: None

DARK, STEEL, CHROME = (0.10, 0.11, 0.15), (0.30, 0.32, 0.40), (0.75, 0.78, 0.85)
MAIN, GLOW, RUBBER = (0.90, 0.12, 0.14), (1.0, 0.35, 0.30), (0.04, 0.04, 0.05)
YELLOW, ROPE, WHITE = (1.0, 0.72, 0.10), (0.70, 0.50, 0.24), (0.93, 0.93, 0.95)


def xform(verts, m):
    for v in verts:
        v.co = m @ v.co


def made(bm, fn, *a, **kw):
    """Appelle fn(bm, ...) et rend les sommets créés."""
    before = set(bm.verts)
    fn(bm, *a, **kw)
    return [v for v in bm.verts if v not in before]


def rz(a):
    return Matrix.Rotation(a, 4, "Z")


def around(bm, n, fn, a0=0.0):
    for k in range(n):
        xform(fn(bm), rz(a0 + 2 * math.pi * k / n))


def loft(bm, sections):
    """Contours fermés (même nombre de points 3D) reliés l'un à l'autre, bouchés aux deux bouts."""
    rings = [[bm.verts.new(p) for p in s] for s in sections]
    n = len(rings[0])
    for a, b in zip(rings, rings[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])


def ring(bm, prof, seg, rot=0.0, m=None):
    """Profil fermé (rayon, z) tourné autour de Z."""
    rings = []
    for k in range(seg):
        a = rot + 2 * math.pi * k / seg
        rings.append([bm.verts.new((r * math.cos(a), r * math.sin(a), z)) for (r, z) in prof])
    n = len(prof)
    for k in range(seg):
        r0, r1 = rings[k], rings[(k + 1) % seg]
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((r0[i], r1[i], r1[j], r0[j]))
    if m is not None:
        xform([v for r in rings for v in r], m)


def inset(pts, d):
    """Polygone convexe (sens direct) rentré de d."""
    n, out = len(pts), []
    for i in range(n):
        a, b, c = Vector(pts[i - 1]), Vector(pts[i]), Vector(pts[(i + 1) % n])
        u, v = (b - a).normalized(), (c - b).normalized()
        nu, nv = Vector((-u.y, u.x)), Vector((-v.y, v.x))
        out.append(tuple(b + (nu + nv) * (d / (1 + nu.dot(nv)))))
    return out


# ------------------------------------------------------------------ sol de la salle (origine : centre du podium)
FLOOR = [(-10, 4.6), (-14.4, 0), (-15.6, -5), (-15.6, -17), (-12.6, -20), (12.6, -20), (15.6, -17), (15.6, -5), (14.4, 0), (10, 4.6)]


def floor():
    bm = new_bm()
    loft(bm, [[(x, y, 0.0) for x, y in FLOOR], [(x, y, 0.2) for x, y in FLOOR], [(x, y, 0.3) for x, y in inset(FLOOR, 0.14)]])
    finish("Floor", bm, DARK)


def floor_trim():
    bm = new_bm()
    a, b = inset(FLOOR, 0.7), inset(FLOOR, 1.05)
    n = len(a)
    for i in range(n):
        j = (i + 1) % n
        loft(bm, [[(*a[i], 0.28), (*a[j], 0.28), (*b[j], 0.28), (*b[i], 0.28)], [(*a[i], 0.34), (*a[j], 0.34), (*b[j], 0.34), (*b[i], 0.34)]])
    finish("Floor_Trim", bm, MAIN)


def floor_tiles():
    """Dalles de caoutchouc en relief léger, de part et d'autre de la piste."""
    bm = new_bm()
    for sd in (-1, 1):
        for i in range(3):
            for j in range(5):
                x, y = sd * (8.4 + i * 2.35), -5.2 - j * 2.75
                add_box(bm, x - 1.1, y - 1.3, 0.28, x + 1.1, y + 1.3, 0.335, bevel=0.05)
    finish("Floor_Tiles", bm, STEEL, budget=1500)


# ------------------------------------------------------------------ podium du tireur (dessus à 0,7)
def pad_base():
    bm = new_bm()
    lathe(bm, [(5.7, 0.0), (5.7, 0.26), (5.45, 0.42), (5.05, 0.42), (5.05, 0.5), (4.85, 0.66), (4.5, 0.66), (4.5, 0.2)], seg=12, rot=math.pi / 12)
    around(bm, 12, lambda b: made(b, lathe, [(0.17, 0.4), (0.17, 0.5), (0.1, 0.54)], seg=6, cx=5.18), a0=0)
    finish("Pad_Base", bm, STEEL, budget=1200)


def pad_glow():
    bm = new_bm()
    ring(bm, [(4.52, 0.6), (4.86, 0.6), (4.8, 0.76), (4.52, 0.76)], 12, rot=math.pi / 12)
    finish("Pad_Glow", bm, GLOW)


def pad_grip():
    """Tapis antidérapant : stries en V qui montrent le sens de la traction."""
    bm = new_bm()
    for k in range(6):
        y = 3.0 - k * 1.05
        half = min(3.1, math.sqrt(max(0.1, 4.1 ** 2 - max(abs(y), abs(y - 1.0)) ** 2)) - 0.15)
        for sd in (-1, 1):
            pts = [(0, y), (sd * half, y - half * 0.32), (sd * half, y - half * 0.32 - 0.42), (0, y - 0.42)]
            if sd < 0:
                pts.reverse()
            loft(bm, [[(px, py, 0.68) for px, py in pts], [(px, py, 0.75) for px, py in pts]])
    finish("Pad_Grip", bm, RUBBER)


def foot_bar():
    """Cale-pied incliné devant le tireur (origine : centre du podium)."""
    bm = new_bm()
    sec = [(-2.15, 0.62), (-1.62, 0.62), (-1.92, 1.22), (-2.15, 1.22)]
    extrude_profile(bm, sec, -1.9, 1.9)
    for sd in (-1, 1):
        extrude_profile(bm, [(-2.6, 0.62), (-1.45, 0.62), (-1.8, 1.42), (-2.25, 1.42)], sd * 2.05 - 0.17, sd * 2.05 + 0.17)
    finish("Foot_Bar", bm, STEEL)


def foot_grip():
    bm = new_bm()
    for k in range(6):
        x = -1.55 + k * 0.62
        vs = made(bm, add_box, x - 0.2, -0.035, -0.25, x + 0.2, 0.035, 0.25)
        xform(vs, Matrix.Translation((0, -1.76, 0.93)) @ Matrix.Rotation(math.atan2(0.30, 0.60), 4, "X"))
    finish("Foot_Grip", bm, YELLOW)


# ------------------------------------------------------------------ piste (origine : centre, longueur 45)
LANE, LEN = 11.0, 45.0


def lane_rails():
    bm = new_bm()
    for sd in (-1, 1):
        p = [(0.0, 0.0), (1.15, 0.0), (1.15, 0.5), (0.85, 0.92), (0.3, 0.92), (0.3, 0.7), (0.0, 0.7)]
        pts = [(sd * (LANE / 2 + x), z) for x, z in p]
        loft(bm, [[(x, -LEN / 2, z) for x, z in pts], [(x, LEN / 2, z) for x, z in pts]])
        for k in range(16):  # contreforts
            y = -LEN / 2 + 1.4 + k * (LEN - 2.8) / 15
            add_box(bm, *((sd * (LANE / 2 + 1.1), y - 0.3, 0) if sd > 0 else (-(LANE / 2 + 1.42), y - 0.3, 0)),
                    *((LANE / 2 + 1.42, y + 0.3, 0.55) if sd > 0 else (-(LANE / 2 + 1.1), y + 0.3, 0.55)))
    finish("Lane_Rails", bm, STEEL, budget=900)


def lane_hazard():
    """Bandes de danger en biais sur le dessus des rails."""
    bm = new_bm()
    n = 23
    for sd in (-1, 1):
        for k in range(n):
            y = -LEN / 2 + 0.5 + k * (LEN - 1.6) / (n - 1)
            x0, x1 = sd * (LANE / 2 + 0.33), sd * (LANE / 2 + 0.83)
            pts = [(x0, y - 0.45), (x1, y - 0.05), (x1, y + 0.75), (x0, y + 0.35)]
            if sd < 0:
                pts.reverse()
            loft(bm, [[(x, min(y_, LEN / 2), 0.90) for x, y_ in pts], [(x, min(y_, LEN / 2), 0.95) for x, y_ in pts]])
    finish("Lane_Hazard", bm, YELLOW)


def lane_glow():
    bm = new_bm()
    for sd in (-1, 1):
        a, b = sorted((sd * (LANE / 2 + 0.02), sd * (LANE / 2 + 0.24)))
        add_box(bm, a, -LEN / 2 + 0.2, 0.68, b, LEN / 2 - 0.2, 0.76)
    finish("Lane_Glow", bm, GLOW)


def lane_tracks():
    """Chemins de roulement en tôle striée (le dessus de la piste est à 0,55)."""
    bm = new_bm()
    for sd in (-1, 1):
        for k in range(36):
            y = -LEN / 2 + 1.0 + k * (LEN - 2.0) / 35
            add_box(bm, sd * 2.9 - 1.25, y - 0.42, 0.53, sd * 2.9 + 1.25, y + 0.42, 0.58)
    finish("Lane_Tracks", bm, STEEL, budget=1000)


def step_lamp():
    bm = new_bm()
    add_box(bm, -0.42, -0.55, 0.0, 0.42, 0.55, 1.15, bevel=0.12)
    add_box(bm, -0.3, -0.42, 1.12, 0.3, 0.42, 1.3, bevel=0.05)
    finish("Step_Body", bm, DARK)
    bm = new_bm()
    lathe(bm, [(0.34, 1.28), (0.36, 1.45), (0.26, 1.68), (0.08, 1.76)], seg=10)
    finish("Step_Lens", bm, GLOW, smooth=True)


# ------------------------------------------------------------------ portique d'arrivée (passage 14 x 9,4)
def arch():
    bm = new_bm()
    for sd in (-1, 1):
        x = sd * 8.1
        add_box(bm, x - 1.15, -1.3, 0, x + 1.15, 1.3, 0.7, bevel=0.16)
        # montant qui s'affine, puis épaule en biais vers la poutre
        def sec(cx, z, hx, hy):
            c = 0.22
            return [(cx - hx + c, -hy, z), (cx + hx - c, -hy, z), (cx + hx, -hy + c, z), (cx + hx, hy - c, z),
                    (cx + hx - c, hy, z), (cx - hx + c, hy, z), (cx - hx, hy - c, z), (cx - hx, -hy + c, z)]
        loft(bm, [sec(x, 0.65, 0.85, 0.95), sec(x, 2.2, 0.62, 0.75), sec(x, 8.2, 0.62, 0.75), sec(x - sd * 0.15, 9.0, 0.8, 0.85), sec(x - sd * 0.5, 10.1, 1.1, 0.85)])
        extrude = [(0.55, 9.9), (0.55, 8.6)]
        a = [(x - sd * 0.5, -0.4, 7.5), (x - sd * 0.5, 0.4, 7.5), (x - sd * 0.5, 0.4, 8.3), (x - sd * 0.5, -0.4, 8.3)]
        b = [(x - sd * 2.4, -0.4, 9.7), (x - sd * 2.4, 0.4, 9.7), (x - sd * 3.3, 0.4, 9.7), (x - sd * 3.3, -0.4, 9.7)]
        loft(bm, [a, b])
    # poutre haute en treillis
    for y in (-0.6, 0.6):
        tube(bm, (-8.4, y, 9.75), (8.4, y, 9.75), 0.24, 0.24, 6)
        tube(bm, (-8.0, y, 13.1), (8.0, y, 13.1), 0.24, 0.24, 6)
        for k in range(8):
            x0, x1 = -7.6 + k * 1.9, -7.6 + (k + 1) * 1.9
            tube(bm, (x0, y, 9.75 if k % 2 == 0 else 13.1), (x1, y, 13.1 if k % 2 == 0 else 9.75), 0.11, 0.11, 5)
    for sd in (-1, 1):
        add_box(bm, sd * 8.0 - 0.45, -0.9, 9.4, sd * 8.0 + 0.45, 0.9, 13.5, bevel=0.14)
    finish("Arch", bm, STEEL, budget=1800)


def arch_plate():
    """Caisson de l'enseigne, recouvert côté tireur et côté entrée par le texte."""
    bm = new_bm()
    pts = [(-6.4, 9.9), (6.4, 9.9), (7.1, 10.7), (6.4, 13.6), (-6.4, 13.6), (-7.1, 10.7)]
    loft(bm, [[(x, -0.82, z) for x, z in pts], [(x, 0.82, z) for x, z in pts]])
    finish("Arch_Plate", bm, DARK)


def arch_color():
    """Pièces à la couleur de la base : coques des montants, casquette."""
    bm = new_bm()
    for sd in (-1, 1):
        x = sd * 8.1
        for y in (-1, 1):
            a, b = sorted((y * 0.70, y * 0.93))
            add_box(bm, x - 0.45, a, 2.6, x + 0.45, b, 7.8, bevel=0.1)
        a, b = sorted((x + sd * 0.55, x + sd * 0.8))
        add_box(bm, a, -0.5, 2.6, b, 0.5, 7.8, bevel=0.1)
    pts = [(-6.9, 13.7), (6.9, 13.7), (5.6, 14.5), (-5.6, 14.5)]
    loft(bm, [[(x, -0.95, z) for x, z in pts], [(x, 0.95, z) for x, z in pts]])
    finish("Arch_Color", bm, MAIN)


def arch_glow():
    bm = new_bm()
    for y in (-0.86, 0.86):
        path = [(-6.35, 10.02), (6.35, 10.02), (6.95, 10.72), (6.32, 13.48), (-6.32, 13.48), (-6.95, 10.72)]
        n = len(path)
        inner = inset(path, 0.16)
        a, b = sorted((y - 0.04, y + 0.04))
        for i in range(n):
            j = (i + 1) % n
            q = [path[i], path[j], inner[j], inner[i]]
            loft(bm, [[(px, a, pz) for px, pz in q], [(px, b, pz) for px, pz in q]])
    for sd in (-1, 1):  # filet du passage
        add_box(bm, *sorted_box(sd * 7.44, sd * 7.52, -0.18, 0.18, 1.0, 7.4))
    finish("Arch_Glow", bm, GLOW)


def sorted_box(xa, xb, y0, y1, z0, z1):
    a, b = sorted((xa, xb))
    return a, y0, z0, b, y1, z1


# ------------------------------------------------------------------ cadre du panneau (panneau 12 x 6,6 centré à 6,2)
def board_frame():
    bm = new_bm()
    for sd in (-1, 1):
        add_box(bm, sd * 6.5 - 0.5, -0.55, 0.0, sd * 6.5 + 0.5, 0.55, 10.0, bevel=0.14)
        add_box(bm, sd * 6.5 - 0.95, -1.5, 0.0, sd * 6.5 + 0.95, 1.5, 0.55, bevel=0.14)
        for y in (-1, 1):
            loft(bm, [[(sd * 6.5 - 0.18, y * 1.35, 0.5), (sd * 6.5 + 0.18, y * 1.35, 0.5), (sd * 6.5 + 0.18, y * 0.5, 0.5), (sd * 6.5 - 0.18, y * 0.5, 0.5)],
                      [(sd * 6.5 - 0.18, y * 0.56, 2.6), (sd * 6.5 + 0.18, y * 0.56, 2.6), (sd * 6.5 + 0.18, y * 0.5, 2.6), (sd * 6.5 - 0.18, y * 0.5, 2.6)]])
    add_box(bm, -6.2, -0.5, 2.25, 6.2, 0.5, 2.9, bevel=0.1)
    finish("Board_Frame", bm, STEEL)
    bm = new_bm()
    pts = [(-7.3, 9.5), (7.3, 9.5), (6.5, 10.7), (2.6, 10.7), (2.0, 11.3), (-2.0, 11.3), (-2.6, 10.7), (-6.5, 10.7)]
    loft(bm, [[(x, -0.7, z) for x, z in pts], [(x, 0.7, z) for x, z in pts]])
    finish("Board_Top", bm, MAIN)


# ------------------------------------------------------------------ matériel de musculation
def dumbbell(bm, m, r, half):
    vs = made(bm, tube, (-half, 0, 0), (half, 0, 0), 0.1, 0.1, 6)
    for sd in (-1, 1):
        vs += made(bm, tube, (sd * half * 0.5, 0, 0), (sd * half * 1.15, 0, 0), r, r, 6)
        vs += made(bm, tube, (sd * half * 1.12, 0, 0), (sd * half * 1.3, 0, 0), r * 0.72, r * 0.6, 6)
    xform(vs, m)


def rack():
    """Râtelier à haltères, face vers -Y, 7 de large."""
    bm = new_bm()
    for sd in (-1, 1):
        x = sd * 3.4
        loft(bm, [[(x - 0.16, -1.2, 0), (x + 0.16, -1.2, 0), (x + 0.16, 1.1, 0), (x - 0.16, 1.1, 0)],
                  [(x - 0.16, 0.45, 3.9), (x + 0.16, 0.45, 3.9), (x + 0.16, 0.85, 3.9), (x - 0.16, 0.85, 3.9)]])
    for y, z in ((-0.45, 1.0), (-0.02, 2.25), (0.42, 3.5)):
        vs = made(bm, add_box, -3.35, -0.55, -0.09, 3.35, 0.55, 0.09, bevel=0.03)
        xform(vs, Matrix.Translation((0, y, z)) @ Matrix.Rotation(math.radians(18), 4, "X"))
    finish("Rack", bm, STEEL)
    bm = new_bm()
    for row, (y, z, r) in enumerate(((-0.5, 1.0, 0.5), (-0.07, 2.25, 0.42), (0.37, 3.5, 0.34))):
        for k in range(4):
            dumbbell(bm, Matrix.Translation((-2.45 + k * 1.63, y, z + 0.1 + r)) @ rz(math.pi / 2), r, 0.62)
    finish("Dumbbells", bm, RUBBER, budget=2500)


def kettlebell():
    bm = new_bm()
    lathe(bm, [(0.42, 0.0), (0.66, 0.2), (0.76, 0.6), (0.62, 1.0), (0.34, 1.2), (0.1, 1.24)], seg=12)
    pts = [(-0.34, 1.05), (-0.5, 1.45), (-0.36, 1.82), (0.36, 1.82), (0.5, 1.45), (0.34, 1.05)]
    for a, b in zip(pts, pts[1:]):
        tube(bm, (a[0], 0, a[1]), (b[0], 0, b[1]), 0.12, 0.12, 6)
    finish("Kettlebell", bm, MAIN, smooth=False)
    bm = new_bm()
    ring(bm, [(0.74, 0.5), (0.8, 0.5), (0.8, 0.72), (0.74, 0.72)], 12)
    finish("Kettlebell_Band", bm, WHITE)


def tractor_tire():
    """Gros pneu à crampons, couché (origine au sol)."""
    bm = new_bm()
    ring(bm, [(1.35, 0.15), (2.25, 0.0), (2.6, 0.3), (2.6, 1.2), (2.25, 1.5), (1.35, 1.35)], 20)
    for k in range(20):
        a = 2 * math.pi * k / 20
        vs = made(bm, add_box, 2.5, -0.17, 0.12, 2.82, 0.17, 0.78, bevel=0.05)
        vs2 = made(bm, add_box, 2.5, -0.17, 0.72, 2.82, 0.17, 1.38, bevel=0.05)
        xform(vs, rz(a) @ Matrix.Rotation(0.35, 4, "X"))
        xform(vs2, rz(a + math.pi / 20) @ Matrix.Rotation(-0.35, 4, "X"))
    finish("Tire", bm, RUBBER, budget=2500)


def chalk():
    bm = new_bm()
    lathe(bm, [(0.8, 0.0), (0.8, 0.12), (0.24, 0.3), (0.2, 2.0), (0.42, 2.15), (0.95, 2.5), (1.05, 2.85), (0.9, 2.85), (0.8, 2.62)], seg=12)
    finish("Chalk_Stand", bm, STEEL)
    bm = new_bm()
    lathe(bm, [(0.84, 2.6), (0.84, 2.74), (0.5, 2.92), (0.12, 3.02)], seg=10)
    add_box(bm, -0.3, -0.5, 2.82, 0.2, -0.05, 3.2, bevel=0.06)
    finish("Chalk", bm, WHITE)


def coil():
    """Rouleau de corde : la corde du tireur y finit."""
    bm = new_bm()
    for z, r in ((0.17, 1.05), (0.17, 0.72), (0.46, 0.98), (0.44, 0.66), (0.72, 0.86)):
        ring(bm, [(r + 0.17 * math.cos(a), z + 0.17 * math.sin(a)) for a in [2 * math.pi * i / 6 for i in range(6)]], 16)
    finish("Coil", bm, ROPE, smooth=True, budget=1300)


def spot():
    bm = new_bm()
    lathe(bm, [(1.0, 0.0), (1.0, 0.25), (0.35, 0.5), (0.22, 0.8), (0.18, 8.6)], seg=8)
    add_box(bm, -1.5, -0.2, 8.45, 1.5, 0.2, 8.75, bevel=0.05)
    for x in (-0.95, 0.95):
        vs = made(bm, add_box, -0.72, -0.55, -0.62, 0.72, 0.45, 0.62, bevel=0.14)
        xform(vs, Matrix.Translation((x * 1.05, -0.3, 9.4)) @ Matrix.Rotation(math.radians(32), 4, "X"))
    finish("Spot_Body", bm, STEEL)
    bm = new_bm()
    for x in (-0.95, 0.95):
        vs = made(bm, add_box, -0.56, -0.63, -0.46, 0.56, -0.53, 0.46)
        xform(vs, Matrix.Translation((x * 1.05, -0.3, 9.4)) @ Matrix.Rotation(math.radians(32), 4, "X"))
    finish("Spot_Lens", bm, WHITE)


def flag():
    """Voile publicitaire : mât courbé et toile."""
    N = 9
    def mast(t):
        return (1.9 * max(0.0, t - 0.62) ** 2 * 6.0, 9.6 * t - 1.3 * max(0.0, t - 0.7) ** 2 * 5)
    bm = new_bm()
    lathe(bm, [(0.95, 0.0), (0.95, 0.22), (0.3, 0.45), (0.12, 0.6)], seg=8)
    p = [mast(k / N) for k in range(N + 1)]
    for a, b in zip(p, p[1:]):
        tube(bm, (a[0], 0, a[1] + 0.3), (b[0], 0, b[1] + 0.3), 0.09, 0.08, 6)
    finish("Flag_Pole", bm, STEEL)
    bm = new_bm()
    secs = []
    for k in range(1, N + 1):
        x, z = mast(k / N)
        w = 2.15 if k < N - 1 else (1.75 if k == N - 1 else 0.2)
        yb = 0.16 * math.sin(k * 0.9)
        secs.append([(x + 0.1, -0.04, z + 0.3), (max(x + 0.2, w), yb - 0.04, z + 0.15), (max(x + 0.2, w), yb + 0.04, z + 0.15), (x + 0.1, 0.04, z + 0.3)])
    loft(bm, secs)
    finish("Flag_Cloth", bm, MAIN)


def build():
    for fn in (floor, floor_trim, floor_tiles, pad_base, pad_glow, pad_grip, foot_bar, foot_grip, lane_rails, lane_hazard, lane_glow,
               lane_tracks, step_lamp, arch, arch_plate, arch_color, arch_glow, board_frame, rack, kettlebell, tractor_tire, chalk, coil, spot, flag):
        fn()


def assemble():
    """Scène modèle : mêmes places que TugStation.luau (Roblox x -> -x, z -> y)."""
    sc = bpy.context.scene
    mats = {}
    by = {}
    for name, ob, rgb, _, _ in T.PIECES:
        if (rgb, "Glow" in name or "Lens" in name) not in mats:
            m = bpy.data.materials.new(name)
            m.use_nodes = True
            b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
            b.inputs["Base Color"].default_value = (*rgb, 1)
            b.inputs["Roughness"].default_value = 0.5
            if "Glow" in name or "Lens" in name:
                b.inputs["Emission Color"].default_value = (*rgb, 1)
                b.inputs["Emission Strength"].default_value = 2.0
            mats[(rgb, "Glow" in name or "Lens" in name)] = m
        ob.data.materials.append(mats[(rgb, "Glow" in name or "Lens" in name)])
        ob.hide_render = True
        by[name] = ob

    def put(name, x, z, yaw=0.0, y=0.0):
        o = bpy.data.objects.new(name + "_i", by[name].data)
        o.matrix_world = Matrix.Translation((-x, z, y)) @ rz(yaw)
        sc.collection.objects.link(o)

    for n in ("Floor", "Floor_Trim", "Floor_Tiles", "Pad_Base", "Pad_Glow", "Pad_Grip", "Foot_Bar", "Foot_Grip"):
        put(n, 0, 48)
    for n in ("Lane_Rails", "Lane_Hazard", "Lane_Glow", "Lane_Tracks"):
        put(n, 0, 22.5)
    for n in ("Arch", "Arch_Plate", "Arch_Color", "Arch_Glow"):
        put(n, 0, 42)
    for k in range(9):
        for sd in (-1, 1):
            put("Step_Body", sd * 7.4, 14 + k * 3), put("Step_Lens", sd * 7.4, 14 + k * 3)
    for n in ("Board_Frame", "Board_Top"):
        put(n, 14.5, 33, math.radians(60))
    for n in ("Rack", "Dumbbells"):
        put(n, -13, 36, math.radians(-90))
    put("Tire", -11.5, 44.5)
    for x, z in ((-10, 40), (-11.6, 40.6), (9.6, 46.5)):
        put("Kettlebell", x, z), put("Kettlebell_Band", x, z)
    put("Chalk_Stand", 7.2, 48.5), put("Chalk", 7.2, 48.5), put("Coil", 2.6, 49.6, 0, 0.7)
    for sd in (-1, 1):
        put("Spot_Body", sd * 13, 41), put("Spot_Lens", sd * 13, 41)
        put("Flag_Pole", sd * 10, 2), put("Flag_Cloth", sd * 10, 2)


def render():
    sc = bpy.context.scene
    gm = bpy.data.meshes.new("Sol")
    gb = bmesh.new()
    add_box(gb, -60, -40, -0.5, 60, 90, 0)
    gb.to_mesh(gm)
    go = bpy.data.objects.new("Sol", gm)
    m = bpy.data.materials.new("Herbe")
    m.use_nodes = True
    next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (0.12, 0.35, 0.08, 1)
    gm.materials.append(m)
    sc.collection.objects.link(go)
    sun = bpy.data.objects.new("Soleil", bpy.data.lights.new("Soleil", "SUN"))
    sun.data.energy = 3.0
    sun.rotation_euler = (math.radians(40), math.radians(20), math.radians(30))
    sc.collection.objects.link(sun)
    w = bpy.data.worlds.new("W")
    w.use_nodes = True
    next(n for n in w.node_tree.nodes if n.type == "BACKGROUND").inputs[0].default_value = (0.35, 0.5, 0.75, 1)
    sc.world = w
    sc.render.engine = "BLENDER_EEVEE"
    sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x, sc.render.resolution_y = 1280, 720
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    cam.data.lens = 26
    sc.collection.objects.link(cam)
    sc.camera = cam
    for tag, pos, tgt in (("joueur", (0, 64, 10), (0, 30, 4)), ("cote", (-27, 62, 15), (0, 38, 3)), ("autre", (27, 60, 13), (2, 38, 3)), ("entree", (-12, -14, 12), (0, 30, 3))):
        cam.location = pos
        cam.rotation_euler = (Vector(tgt) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = os.path.join(T.ROOT, "assets", "renders", "tugkit_%s.png" % tag)
        bpy.ops.render.render(write_still=True)


if __name__ == "__main__":  # shopkit.py reprend les outils de ce fichier sans refaire le kit
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob)
    build()
    T.meta_and_export()
    assemble()
    bpy.ops.wm.save_as_mainfile(filepath=T.BLEND)
    if "--render" in T.ARGS:
        render()
