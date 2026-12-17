# Throw the Car - kit des scènes signature (une mise en scène par voiture, à l'apparition).
#
# Chaque zone a son fichier de pièces (blender/scenekit_z1.py … z8.py) ; celui-ci porte les outils
# communs et l'export. Une pièce = un objet d'une seule couleur ; un accessoire de plusieurs couleurs
# est fait de pièces « Nom__partie » qui partagent la même origine (le jeu les pose ensemble).
#
#   "C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" -b --python blender/scenekit.py -- --zone=1 [--render]
#
# Sorties :
#   assets/kits/scenekit_z<N>.fbx / .blend / _meta.json   les pièces de la zone
#   src/shared/Config/SceneKitMeta.luau                   boîtes, couleurs et matières de toutes les zones
#   assets/renders/scenekit_z<N>.png                      planche de contrôle (--render)
#
# Repère : X = largeur, -Y = devant, Z = haut, 1 unité = 1 stud ; Blender (x, y, z) -> Roblox (-x, z, y).
import bpy, bmesh, math, os, sys, json, random, importlib
from mathutils import Vector, Matrix, noise

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import townkit as T
from townkit import new_bm, add_box, extrude_profile, lathe, tube, blob

ARGS = T.ARGS
ZONE = next((int(a.split("=")[1]) for a in ARGS if a.startswith("--zone=")), 0)
TAG = "z%d" % ZONE
INFO = {}  # nom -> (couleur 0..1, matière)
rnd = random.Random(1000 + ZONE)


def fin(name, bm, color, mat="plastic", smooth=False, budget=4000):
    """Termine une pièce. mat : plastic, neon, glass, metal, rock, sand, ice, wood, fabric, foil."""
    INFO[name] = (color, mat)
    return T.finish(name, bm, color, smooth, budget)


# ------------------------------------------------------------------ outils de forme
def xform(verts, m):
    for v in verts:
        v.co = m @ v.co


def rz(a):
    return Matrix.Rotation(a, 4, "Z")


def rx(a):
    return Matrix.Rotation(a, 4, "X")


def ry(a):
    return Matrix.Rotation(a, 4, "Y")


def tr(x, y, z):
    return Matrix.Translation((x, y, z))


def sc(x, y=None, z=None):
    y = x if y is None else y
    z = x if z is None else z
    return Matrix.Diagonal((x, y, z, 1))


def geo(bm, fn, m=None):
    """Appelle fn(bm) et rend (puis transforme) les sommets qu'il a créés."""
    before = set(bm.verts)
    fn(bm)
    new = [v for v in bm.verts if v not in before]
    if m is not None:
        xform(new, m)
    return new


def pipe(bm, pts, radii, seg=8, cap=True, twist=0.0):
    """Tuyau le long d'une ligne brisée, rayon par point (branches, queues, cornes, lianes)."""
    pts = [Vector(p) for p in pts]
    n = len(pts)
    if not isinstance(radii, (list, tuple)):
        radii = [radii] * n
    rings = []
    up = Vector((0, 0, 1))
    prev_n = None
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        ref = prev_n if prev_n is not None else (up if abs(d.dot(up)) < 0.95 else Vector((1, 0, 0)))
        nrm = (ref - d * ref.dot(d)).normalized()
        prev_n = nrm
        bi = d.cross(nrm)
        ring = []
        for k in range(seg):
            a = 2 * math.pi * k / seg + twist * i
            ring.append(bm.verts.new(p + (nrm * math.cos(a) + bi * math.sin(a)) * radii[i]))
        rings.append(ring)
    for i in range(n - 1):
        for k in range(seg):
            j = (k + 1) % seg
            bm.faces.new((rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k]))
    if cap:
        if radii[0] > 1e-4:
            bm.faces.new(list(reversed(rings[0])))
        if radii[-1] > 1e-4:
            bm.faces.new(rings[-1])
    return [v for r in rings for v in r]


def arc(c, r, a0, a1, n, plane="xz"):
    """Points d'un arc de cercle (centre c, rayon r) dans le plan donné."""
    out = []
    for i in range(n + 1):
        a = a0 + (a1 - a0) * i / n
        u, w = r * math.cos(a), r * math.sin(a)
        if plane == "xz":
            out.append((c[0] + u, c[1], c[2] + w))
        elif plane == "yz":
            out.append((c[0], c[1] + u, c[2] + w))
        else:
            out.append((c[0] + u, c[1] + w, c[2]))
    return out


def ball(bm, c, r, subdiv=2, squash=(1, 1, 1)):
    g = bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=1.0)
    for v in g["verts"]:
        v.co = Vector((c[0] + v.co.x * r * squash[0], c[1] + v.co.y * r * squash[1], c[2] + v.co.z * r * squash[2]))
    return g["verts"]


def stone(bm, c, r, seed, subdiv=1, squash=(1, 1, 1), rough=0.32, flat_base=None):
    """Rocher : icosphère bosselée, facettes franches."""
    g = bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=1.0)
    off = Vector((seed * 5.3, seed * 2.1, seed * 9.7))
    for v in g["verts"]:
        d = v.co.normalized()
        k = 1 + rough * noise.noise(d * 1.9 + off)
        v.co = Vector((c[0] + d.x * r * k * squash[0], c[1] + d.y * r * k * squash[1], c[2] + d.z * r * k * squash[2]))
        if flat_base is not None and v.co.z < flat_base:
            v.co.z = flat_base
    return g["verts"]


def cone(bm, base, tip, r, seg=8, r_tip=0.0):
    tube(bm, base, tip, r, max(r_tip, 0.001), seg)


def disc(bm, r, z0, z1, seg=24, cx=0.0, cy=0.0, wobble=0.0, seed=0.0):
    """Galette (plaque ronde) ; wobble rend le bord irrégulier."""
    top, bot = [], []
    for k in range(seg):
        a = 2 * math.pi * k / seg
        rr = r * (1 + wobble * noise.noise(Vector((math.cos(a) * 1.3 + seed, math.sin(a) * 1.3, seed))))
        top.append(bm.verts.new((cx + rr * math.cos(a), cy + rr * math.sin(a), z1)))
        bot.append(bm.verts.new((cx + rr * math.cos(a), cy + rr * math.sin(a), z0)))
    for k in range(seg):
        j = (k + 1) % seg
        bm.faces.new((bot[k], bot[j], top[j], top[k]))
    bm.faces.new(top)
    bm.faces.new(list(reversed(bot)))
    return top + bot


def torus(bm, R, r, seg=24, tseg=8, z=0.0, a0=0.0, a1=2 * math.pi, squash=1.0):
    """Tore (ou portion de tore) à plat dans le plan XY."""
    full = abs((a1 - a0) - 2 * math.pi) < 1e-6
    n = seg if full else seg + 1
    rings = []
    for i in range(n):
        a = a0 + (a1 - a0) * i / seg
        ring = []
        for k in range(tseg):
            b = 2 * math.pi * k / tseg
            rr = R + r * math.cos(b)
            ring.append(bm.verts.new((rr * math.cos(a), rr * math.sin(a), z + r * math.sin(b) * squash)))
        rings.append(ring)
    for i in range(n if full else n - 1):
        r0, r1 = rings[i], rings[(i + 1) % n]
        for k in range(tseg):
            j = (k + 1) % tseg
            bm.faces.new((r0[k], r1[k], r1[j], r0[j]))
    if not full:
        bm.faces.new(list(reversed(rings[0])))
        bm.faces.new(rings[-1])
    return [v for r_ in rings for v in r_]


def slab(bm, outline, z0, z1):
    """Plaque : contour (x, y) extrudé de z0 à z1 (pétales, feuilles, éclats plats)."""
    a = [bm.verts.new((x, y, z0)) for (x, y) in outline]
    b = [bm.verts.new((x, y, z1)) for (x, y) in outline]
    n = len(outline)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(list(reversed(a)))
    bm.faces.new(b)
    return a + b


def star(n, r0, r1, a0=0.0):
    """Contour d'étoile à n branches (rayon des pointes r0, des creux r1)."""
    out = []
    for i in range(n * 2):
        a = a0 + math.pi * i / n
        r = r0 if i % 2 == 0 else r1
        out.append((r * math.cos(a), r * math.sin(a)))
    return out


def crystal(bm, base, h, r, seg=6, tip=0.35, lean=(0, 0)):
    """Cristal : fût à pans et pointe."""
    lathe_at = geo(bm, lambda b: lathe(b, [(r * 0.8, 0), (r, h * (1 - tip)), (0.001, h)], seg))
    m = tr(*base) @ Matrix.Shear("XY", 4, lean) if False else tr(*base)
    for v in lathe_at:
        v.co.x += lean[0] * v.co.z
        v.co.y += lean[1] * v.co.z
    xform(lathe_at, m)
    return lathe_at


def shard(bm, c, size, seed):
    """Éclat anguleux (débris, glace, obsidienne)."""
    r_ = random.Random(seed)
    g = bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1.0)
    ax = Vector((r_.uniform(-1, 1), r_.uniform(-1, 1), r_.uniform(0.2, 1))).normalized()
    for v in g["verts"]:
        d = v.co.normalized()
        k = 0.45 + 1.1 * abs(d.dot(ax)) ** 1.5 + r_.uniform(-0.12, 0.12)
        v.co = Vector(c) + d * size * k
    return g["verts"]


def flat_base(bm, z=0.0):
    for v in bm.verts:
        if v.co.z < z:
            v.co.z = z


# ------------------------------------------------------------------ pièces communes à toutes les zones
def common():
    # sol de la scène : grande galette au bord irrégulier, légèrement bombée (teintée par la zone)
    bm = new_bm()
    seg, rings_n, R = 40, 5, 30.0
    rows = []
    for j in range(1, rings_n + 1):
        rr = R * j / rings_n
        row = []
        for k in range(seg):
            a = 2 * math.pi * k / seg
            edge = 1 + (0.07 * noise.noise(Vector((math.cos(a) * 2.2, math.sin(a) * 2.2, 3.1))) if j == rings_n else 0)
            x, y = rr * edge * math.cos(a), rr * edge * math.sin(a)
            # plat sous la voiture (rayon 9), ondulations douces autour
            k_out = max(0.0, (rr - 9.0) / (R - 9.0))
            z = 0.0 if j == rings_n else 0.55 * k_out * (1 - k_out) * 4 * (0.5 + 0.5 * noise.noise(Vector((x * 0.11, y * 0.11, 7.7))))
            row.append(bm.verts.new((x, y, z)))
        rows.append(row)
    c = bm.verts.new((0, 0, 0))
    for k in range(seg):
        bm.faces.new((c, rows[0][k], rows[0][(k + 1) % seg]))
    for j in range(len(rows) - 1):
        for k in range(seg):
            k2 = (k + 1) % seg
            bm.faces.new((rows[j][k], rows[j + 1][k], rows[j + 1][k2], rows[j][k2]))
    rings_n = len(rows) - 1
    # jupe vers le bas pour fermer la pièce
    low = [bm.verts.new((v.co.x * 1.04, v.co.y * 1.04, -2.0)) for v in rows[rings_n]]
    for k in range(seg):
        k2 = (k + 1) % seg
        bm.faces.new((rows[rings_n][k], low[k], low[k2], rows[rings_n][k2]))
    bm.faces.new(list(reversed(low)))
    fin("Ground", bm, (0.8, 0.7, 0.5), "sand", True, 900)

    # anneau plat (ondes de choc, cercles au sol)
    bm = new_bm()
    torus(bm, 1.0, 0.045, 48, 6, 0.0, squash=0.5)
    fin("Ring", bm, (1, 1, 1), "neon", True, 700)
    # anneau épais (halos, portails)
    bm = new_bm()
    torus(bm, 1.0, 0.12, 40, 8)
    fin("Hoop", bm, (1, 1, 1), "neon", True, 800)
    # cône de lumière (faisceaux, rayons) : pointe à l'origine, s'ouvre vers +Z
    bm = new_bm()
    lathe(bm, [(0.02, 0), (1.0, 1.0)], 20)
    fin("LightCone", bm, (1, 1, 0.9), "neon", True, 200)
    # rayon plat effilé (rayons de soleil, gloires)
    bm = new_bm()
    slab(bm, [(-0.5, 0), (0.5, 0), (0.08, 1.0), (-0.08, 1.0)], -0.02, 0.02)
    xform(bm.verts, rx(math.pi / 2))
    fin("Ray", bm, (1, 1, 0.8), "neon", False, 60)
    # éclats et cailloux génériques
    for i in range(3):
        bm = new_bm()
        shard(bm, (0, 0, 0), 1.0, 40 + i)
        fin("Shard_%d" % (i + 1), bm, (0.6, 0.6, 0.6), "rock", False, 100)
    for i in range(2):
        bm = new_bm()
        stone(bm, (0, 0, 0), 1.0, 3.0 + i, 1, (1, 0.9, 0.75))
        fin("Pebble_%d" % (i + 1), bm, (0.55, 0.5, 0.45), "rock", False, 100)
    # étoile épaisse à 5 branches et étincelle à 4 branches
    bm = new_bm()
    slab(bm, star(5, 1.0, 0.45, math.pi / 2), -0.12, 0.12)
    xform(bm.verts, rx(math.pi / 2))
    fin("Star", bm, (1, 0.9, 0.4), "neon", False, 80)
    bm = new_bm()
    slab(bm, star(4, 1.0, 0.18, math.pi / 2), -0.05, 0.05)
    xform(bm.verts, rx(math.pi / 2))
    fin("Glint", bm, (1, 1, 1), "neon", False, 60)
    # bulle / sphère lisse, demi-dôme
    bm = new_bm()
    ball(bm, (0, 0, 0), 1.0, 3)
    fin("Orb", bm, (1, 1, 1), "glass", True, 1400)
    bm = new_bm()
    lathe(bm, [(1.0, 0), (0.92, 0.38), (0.7, 0.71), (0.38, 0.92), (0.001, 1.0)], 24)
    fin("Dome", bm, (1, 1, 1), "glass", True, 400)
    # colonne de lumière (cylindre ouvert doux)
    bm = new_bm()
    lathe(bm, [(1.0, 0), (1.0, 1.0)], 20)
    fin("Pillar", bm, (1, 1, 1), "neon", True, 200)
    # nuage / volute (boules fusionnées)
    bm = new_bm()
    for (c, r) in (((0, 0, 0.1), 1.0), ((1.1, 0.1, -0.05), 0.75), ((-1.05, -0.1, -0.1), 0.8), ((0.35, 0.2, 0.75), 0.7), ((-0.5, -0.15, 0.6), 0.6)):
        blob(bm, c, r, 2, 0.85, 0.12, c[0] * 3.1)
    fin("Puff", bm, (1, 1, 1), "plastic", True, 1700)


# ------------------------------------------------------------------ export
def export():
    os.makedirs(T.OUT_DIR, exist_ok=True)
    meta = {}
    for name, ob, _, smooth, tris in T.PIECES:
        xs = [v.co.x for v in ob.data.vertices]
        ys = [v.co.y for v in ob.data.vertices]
        zs = [v.co.z for v in ob.data.vertices]
        size = (max(xs) - min(xs), max(zs) - min(zs), max(ys) - min(ys))
        center = (-(max(xs) + min(xs)) / 2, (max(zs) + min(zs)) / 2, (max(ys) + min(ys)) / 2)
        col, mat = INFO[name]
        meta[name] = {"size": [round(v, 4) for v in size], "center": [round(v, 4) for v in center], "tris": tris,
                      "color": [int(round(max(0, min(1, c)) * 255)) for c in col], "mat": mat, "zone": ZONE}
    with open(os.path.join(T.OUT_DIR, "scenekit_%s_meta.json" % TAG), "w", encoding="utf-8") as f:
        json.dump(meta, f, indent=1)
    write_luau()
    for ob in bpy.context.scene.objects:
        ob.select_set(ob.type == "MESH" and ob.name in INFO)
    bpy.ops.export_scene.fbx(filepath=os.path.join(T.OUT_DIR, "scenekit_%s.fbx" % TAG), use_selection=True, object_types={"MESH"},
                             global_scale=1.0, apply_unit_scale=True, apply_scale_options="FBX_SCALE_UNITS",
                             axis_forward="-Z", axis_up="Y", bake_space_transform=True, use_mesh_modifiers=True,
                             mesh_smooth_type="FACE", use_triangles=True, colors_type="NONE", add_leaf_bones=False,
                             bake_anim=False, path_mode="COPY", embed_textures=False)
    total = sum(p[4] for p in T.PIECES)
    print("SCENEKIT %s : %d pièces, %d triangles" % (TAG, len(T.PIECES), total))
    for name, _, _, _, tris in T.PIECES:
        print("  %-24s %5d" % (name, tris))


def write_luau():
    """Fusionne les méta de toutes les zones déjà exportées dans SceneKitMeta.luau."""
    allm = {}
    for f_ in sorted(os.listdir(T.OUT_DIR)):
        if f_.startswith("scenekit_z") and f_.endswith("_meta.json"):
            with open(os.path.join(T.OUT_DIR, f_), encoding="utf-8") as f:
                for k, v in json.load(f).items():
                    assert k not in allm, "pièce en double : " + k
                    allm[k] = v
    lines = ["--!strict",
             "-- GÉNÉRÉ par blender/scenekit.py : ne pas modifier à la main.",
             "-- Pièces des scènes signature (ServerStorage.SceneKit) : boîte en studs (axes Roblox), centre",
             "-- relatif à l'origine Blender de la pièce, couleur et matière par défaut, zone d'origine.",
             "local V = Vector3.new",
             "local C = Color3.fromRGB",
             "return {"]
    for name in sorted(allm):
        m = allm[name]
        lines.append("\t%s = { size = V(%.4f, %.4f, %.4f), center = V(%.4f, %.4f, %.4f), color = C(%d, %d, %d), mat = \"%s\", zone = %d }," % (
            name, *m["size"], *m["center"], *m["color"], m["mat"], m["zone"]))
    lines.append("}")
    with open(os.path.join(T.ROOT, "src", "shared", "Config", "SceneKitMeta.luau"), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines) + "\n")


if __name__ == "__main__":
    assert ZONE >= 0
    sys.modules["scenekit"] = sys.modules["__main__"]
    T.SHEET = os.path.join(T.ROOT, "assets", "renders", "scenekit_%s.png" % TAG)
    if ZONE == 0:
        common()
    else:
        importlib.import_module("scenekit_z%d" % ZONE).build()
    export()
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(T.OUT_DIR, "scenekit_%s.blend" % TAG))
    if "--render" in ARGS:
        T.render_sheet()
