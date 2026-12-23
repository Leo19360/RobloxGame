# Throw the Car - figurines du gacha : les 39 pilotes (blender/pilots.py) et les 3 œufs (blender/pilot_eggs.py).
#
#   "C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" -b --python blender/pilotkit.py -- --set=bronze --make [--only=tom,lili] [--fast]
#   puis --sheet=planche.png (rendu) ou --export (FBX, meta), à partir des figurines gardées dans assets/pilots/cache
#   sets : bronze, silver, gold (13 pilotes chacun), eggs ; hors gacha normal (pilots_extra.py) : npc, neon, galaxie, pass, eggs2
#
# Une figurine = des groupes qui bougent séparément (Body, Head, ArmL, ArmR, WingL, Cape, Orbit...). Chaque groupe
# devient UN maillage texturé « <id>__<groupe> » ; les pièces lumineuses (_n1...) et le verre (_v1...) sont à part.
# Les couleurs, motifs, ombres de contact et arêtes claires sont peints dans une texture par figurine (compose).
#
# Sorties : assets/pilots/<set>.fbx (textures incluses), assets/pilots/<set>_meta.json,
#           src/shared/Config/PilotKitMeta.luau, assets/renders/pilotes_*.png
# Repère : X = largeur, -Y = devant, Z = haut, 1 unité = 1 stud ; Blender (x, y, z) -> Roblox (-x, z, y).
import bpy, bmesh, math, os, sys, json
import numpy as np
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
OUT = os.path.join(ROOT, "assets", "pilots")
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
FAST = "--fast" in ARGS  # aperçu : textures plus petites
CACHE = os.path.join(OUT, "cache")
PI = math.pi
EXTRA = ("npc", "neon", "galaxie", "pass")  # lots de pilots_extra.py : personnages et pilotes payants
V = Vector


def arg(name, default=""):
    return next((a.split("=", 1)[1] for a in ARGS if a.startswith("--%s=" % name)), default)


# ------------------------------------------------------------------ couleurs et matières
def rgb(c):
    if isinstance(c, str):
        c = c.lstrip("#")
        return np.array([int(c[i:i + 2], 16) / 255 for i in (0, 2, 4)])
    c = np.array(c, float)
    return c / 255 if c.max() > 1.001 else c


def mix(a, b, t):
    return rgb(a) * (1 - t) + rgb(b) * t


def dark(c, t=0.4):
    return mix(c, (0.07, 0.07, 0.12), t)


def light(c, t=0.3):
    return mix(c, (1, 1, 1), t)


class Mat:
    """Matière peinte. kind : cloth, paint, metal, skin, rubber, leather, gem, glow (néon), glass (verre)."""

    def __init__(s, color, kind="cloth", layers=(), alpha=0.6, w=1.0):
        s.color, s.kind, s.layers, s.alpha, s.w = rgb(color), kind, list(layers), alpha, w

    def plus(s, *layers):
        return Mat(s.color, s.kind, s.layers + list(layers), s.alpha, s.w)


# Motifs : couche = (fonction(P) -> masque 0..1, couleur). P : positions « au repos » (N, 3) de la pièce.
def L(mask, color):
    return (mask, rgb(color))


def band(axis, lo, hi):
    return lambda P: ((P[:, axis] > lo) & (P[:, axis] < hi)).astype(float)


def absband(axis, lo, hi):
    return lambda P: ((np.abs(P[:, axis]) > lo) & (np.abs(P[:, axis]) < hi)).astype(float)


def front(P):
    return P[:, 1] < 0


def both(*f):
    def m(P):
        r = np.ones(len(P))
        for g in f:
            r = r * np.asarray(g(P), float)
        return r
    return m


def inv(f):
    return lambda P: 1 - np.asarray(f(P), float)


def disc(x, z, r, r0=0.0):
    def m(P):
        d = np.hypot(P[:, 0] - x, P[:, 2] - z)
        return ((d < r) & (d >= r0) & (P[:, 1] < 0)).astype(float)
    return m


def zigzag(axis_u, axis_v, period, amp, width, offset=0.0):
    def m(P):
        u = (P[:, axis_u] / period) % 1
        tri = np.abs(u - 0.5) * 2 * amp
        v = (P[:, axis_v] + tri + offset) % (width * 2)
        return (v < width).astype(float)
    return m


def checker(size, a=0, b=2):
    return lambda P: ((np.floor(P[:, a] / size) + np.floor(P[:, b] / size)) % 2 < 0.5).astype(float)


def stripes(axis, period, duty=0.5, slope_axis=None, slope=0.0, off=0.0):
    def m(P):
        v = P[:, axis] + off + (P[:, slope_axis] * slope if slope_axis is not None else 0)
        return ((v / period) % 1 < duty).astype(float)
    return m


def scales(size, edge=0.16):
    """Écailles : disques qui se recouvrent rangée par rangée ; rend le bord sombre de chaque écaille."""
    def m(P):
        u, v = np.arctan2(P[:, 0], -P[:, 1]) * 0.75 / size, P[:, 2] / size
        row = np.floor(v)
        fu = (u + 0.5 * (row % 2)) % 1 - 0.5
        fv = v - row
        d = np.hypot(fu, fv - 1.0)
        return ((d > 1.0 - edge * 2) & (d < 1.0)).astype(float) * 0.9
    return m


def spots(size, r, seed=0.0, jitter=0.35):
    """Points semés dans une grille 3D décalée (étoiles, éclaboussures)."""
    def m(P):
        q = P / size + seed
        c = np.floor(q)
        h = np.sin(c @ np.array([12.9898, 78.233, 37.719])) * 43758.5453
        h = h - np.floor(h)
        ox = (np.stack([h, (h * 7.31) % 1, (h * 3.77) % 1], 1) - 0.5) * jitter * 2
        d = np.linalg.norm(q - c - 0.5 - ox, axis=1)
        return ((d < r * (0.5 + h)) & (h > 0.35)).astype(float)
    return m


def cracks(scale, width, seed=0.0):
    """Veines (lave, glace, marbre) : passages à zéro d'un bruit lisse."""
    def m(P):
        return (np.abs(noise3(P * scale + seed)) < width).astype(float)
    return m


def noise3(P):
    a = np.sin(P @ np.array([1.7, 2.3, 0.9]) + 1.3 * np.sin(P @ np.array([-1.1, 0.7, 2.1])))
    b = np.sin(P @ np.array([-2.9, 1.3, 2.6]) + 1.7 * np.sin(P @ np.array([2.3, -1.9, 0.8]) + 2.0))
    c = np.sin(P @ np.array([4.1, -3.7, 3.3]) + 0.8)
    return (a + b + 0.5 * c) / 2.5


def smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def grad(axis, lo, hi):
    return lambda P: smooth(lo, hi, P[:, axis])


def carbon(size=0.09):
    def m(P):
        a, b = np.floor(P[:, 0] / size + P[:, 1] / size), np.floor(P[:, 2] / size)
        return (((a + b) % 4) < 2).astype(float) * 0.55
    return m


def glint(P):
    """Reflet de visière : dégradé clair en haut et deux traits en biais."""
    k = P[:, 0] * 0.8 + P[:, 2]
    a = smooth(0.42, 0.45, k) * (1 - smooth(0.56, 0.59, k))
    b = smooth(0.64, 0.66, k) * (1 - smooth(0.69, 0.71, k))
    return np.clip(a * 0.62 + b * 0.5, 0, 1)


KIND = {  # ombre de contact, arête claire, dégradé haut/bas, reflet
    "cloth": (0.75, 0.07, 0.16, 0.0), "leather": (0.8, 0.12, 0.18, 0.05), "paint": (0.62, 0.13, 0.12, 0.2),
    "metal": (0.65, 0.3, 0.0, 1.0), "skin": (0.5, 0.0, 0.12, 0.0), "rubber": (0.7, 0.13, 0.15, 0.0),
    "gem": (0.35, 0.3, 0.25, 0.3), "flat": (0.3, 0.0, 0.05, 0.0),
}
RAMP_X = [-1, -0.3, -0.04, 0.06, 0.4, 0.62, 0.78, 0.9, 1]
RAMP_Y = [0.62, 0.74, 0.5, 1.02, 0.86, 0.95, 1.3, 1.12, 1.05]


def compose(mat, P, N, AO, E, Z):
    """Couleur finale (sRGB) des texels d'une matière."""
    n = len(P)
    col = np.tile(mat.color, (n, 1))
    for mask, c in mat.layers:
        m = np.clip(np.asarray(mask(P), float), 0, 1)[:, None]
        col = col * (1 - m) + (c(P) if callable(c) else c) * m
    ao, edge, gr, gloss = KIND[mat.kind]
    nz = N[:, 2]
    if mat.kind == "metal":
        r = np.interp(nz, RAMP_X, RAMP_Y)[:, None]
        col = col * np.minimum(r, 1) + (1 - col) * np.maximum(r - 1, 0) * 1.6
    else:
        col = col * (1 + gr * nz * 0.75)[:, None]
        if gloss:
            h = (smooth(0.62, 0.76, nz) * (1 - smooth(0.84, 0.95, nz)) * gloss)[:, None]
            col = col + (1 - col) * h
    sh = (1 - (1 - np.clip(AO * 1.15, 0, 1)) * ao)[:, None]
    lum = col.mean(1, keepdims=True)
    tint = np.clip(lum + (col - lum) * 1.35, 0, 1) * np.array([0.93, 0.93, 1.06])  # ombre plus saturée, un peu bleue
    col = col * sh + tint * (1 - sh) * 0.32
    col = col + (1 - col) * (np.clip(E, 0, 1) * edge * 1.7)[:, None]
    if mat.kind in ("cloth", "leather", "rubber"):
        col = col * (1 + 0.035 * noise3(P * 9.0))[:, None]
    foot = np.clip(Z / 2.2, 0, 1)  # le bas un peu plus sombre
    col = col * (0.9 + 0.1 * foot)[:, None]
    return np.clip(col, 0, 1)


# ------------------------------------------------------------------ géométrie
def rx(a):
    return Matrix.Rotation(a, 4, "X")


def ry(a):
    return Matrix.Rotation(a, 4, "Y")


def rz(a):
    return Matrix.Rotation(a, 4, "Z")


def tr(x, y=None, z=None):
    return Matrix.Translation(V(x) if y is None else V((x, y, z)))


def sc(x, y=None, z=None):
    return Matrix.Diagonal((x, x if y is None else y, x if z is None else z, 1))


def basis(o, x, y, z):
    m = Matrix((x, y, z)).transposed().to_4x4()
    m.translation = V(o)
    return m


def aim(o, d, up=(0, 0, 1)):
    """Repère en o dont Z suit d ; X au plus près de `up`."""
    z = V(d).normalized()
    u = V(up)
    if abs(z.dot(u.normalized())) > 0.97:
        u = V((0, -1, 0))
    x = (u - z * u.dot(z)).normalized()
    return basis(o, x, z.cross(x), z)


def spline(pts, sub):
    """Catmull-Rom sur des tuples de nombres."""
    if sub <= 1 or len(pts) < 3:
        return [tuple(p) for p in pts]
    P = [np.array(p, float) for p in pts]
    P = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]
    out = []
    for i in range(1, len(P) - 2):
        a, b, c, d = P[i - 1], P[i], P[i + 1], P[i + 2]
        for k in range(sub):
            t = k / sub
            out.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)))
    out.append(tuple(P[-2]))
    return out


def fewer(seg):
    """Nombre de côtés allégé (les figurines sont vues à 10-20 studs)."""
    return seg if seg <= 8 else max(8, round(seg * 0.8))


def spow(x, p):
    return math.copysign(abs(x) ** p, x)


def direction(az, el):
    """Direction depuis le centre de la tête : az 0 = devant (-Y), + vers +X ; el vers le haut."""
    return V((math.sin(az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el)))


class G:
    def __init__(s):
        s.V, s.R, s.F, s.FM, s.FS, s.FK = [], [], [], [], [], []


class Fig:
    def __init__(s, id, res=512):
        s.id, s.res = id, res
        s.geo, s.mats, s.joints = {}, [], {}
        s.g, s.M = "Body", Matrix()
        s.keep = False  # surface ouverte : garder l'orientation donnée (sinon recalculée vers l'extérieur)

    # -- contexte
    def on(s, group, joint=None, M=None):
        s.g = group
        if joint is not None:
            s.joints[group] = V(joint)
        s.M = M or Matrix()
        return s

    def at(s, M):
        """Contexte temporaire : with f.at(matrice): ..."""
        fig = s

        class C:
            def __enter__(c):
                c.old = fig.M
                fig.M = fig.M @ M

            def __exit__(c, *a):
                fig.M = c.old
        return C()

    def emit(s, vs, fs, mat, smooth=True, rest=None):
        g = s.geo.setdefault(s.g, G())
        s.joints.setdefault(s.g, V((0, 0, 0)))
        if mat not in s.mats:
            s.mats.append(mat)
        mi, base, flip = s.mats.index(mat), len(g.V), s.M.to_3x3().determinant() < 0
        for i, v in enumerate(vs):
            g.V.append(s.M @ V(v))
            g.R.append(tuple(rest[i]) if rest is not None else tuple(v))
        for f in fs:
            f = [base + i for i in f]
            g.F.append(f[::-1] if flip else f)
            g.FM.append(mi)
            g.FS.append(smooth)
            g.FK.append(s.keep)

    # -- formes fermées
    def grid(s, rows, mat, closed=True, cap0=True, cap1=True, smooth=True, rest=None):
        n, vs, fs = len(rows[0]), [v for r in rows for v in r], []
        for i in range(len(rows) - 1):
            for k in range(n if closed else n - 1):
                j = (k + 1) % n
                fs.append((i * n + k, i * n + j, (i + 1) * n + j, (i + 1) * n + k))
        if cap0:
            fs.append(tuple(reversed(range(n))))
        if cap1:
            fs.append(tuple((len(rows) - 1) * n + k for k in range(n)))
        s.emit(vs, fs, mat, smooth, rest)

    def ell(s, c, r, mat, seg=18, rings=10, p=2.0, smooth=True, M=None, fn=None):
        """Superellipsoïde (p = 2 : boule, 4 : presque cube). fn déforme le point local."""
        r = (r, r, r) if isinstance(r, (int, float)) else r
        m = (M or Matrix())
        seg, rings = fewer(seg), max(5, round(rings * 0.85))
        vs, fs = [], []
        for i in range(rings + 1):
            a = -PI / 2 + PI * i / rings
            for k in range(1 if i in (0, rings) else seg):
                b = 2 * PI * k / seg
                d = V((math.cos(a) * math.sin(b), -math.cos(a) * math.cos(b), math.sin(a)))
                q = (abs(d.x) ** p + abs(d.y) ** p + abs(d.z) ** p) ** (-1 / p)
                v = V((d.x * q * r[0], d.y * q * r[1], d.z * q * r[2]))
                vs.append(fn(v) if fn else v)
        idx = lambda i, k: 0 if i == 0 else (1 + (rings - 1) * seg if i == rings else 1 + (i - 1) * seg + k % seg)
        for i in range(rings):
            for k in range(seg):
                q = [idx(i, k), idx(i, k + 1), idx(i + 1, k + 1), idx(i + 1, k)]
                fs.append(tuple(dict.fromkeys(q)))
        with s.at(tr(c) @ m):
            s.emit(vs, fs, mat, smooth)

    def loft(s, secs, mat, seg=20, sub=3, caps=(True, True), smooth=True, M=None, turn=0.0):
        """Sections (z, rx, ry, cx, cy, p) reliées en douceur."""
        secs = [tuple(q) + (0, 0, 2.0)[len(q) - 3:] for q in secs]
        rows, seg = [], fewer(seg)
        for z, a, b, cx, cy, p in spline(secs, sub):
            row = []
            for k in range(seg):
                t = 2 * PI * k / seg + turn
                row.append(V((cx + a * spow(math.sin(t), 2 / p), cy - b * spow(math.cos(t), 2 / p), z)))
            rows.append(row)
        with s.at(M or Matrix()):
            s.grid(rows, mat, True, caps[0], caps[1], smooth)

    def limb(s, pts, radii, mat, seg=12, sub=4, ref=(1, 0, 0), squash=1.0, cap=True, smooth=True, round_end=False):
        """Boudin le long d'une courbe. Repos : (cos, sin, distance) ; cos = côté `ref`."""
        if not isinstance(radii, (list, tuple)):
            radii = [radii] * len(pts)
        seg, sub = fewer(seg), min(sub, 3)
        q = spline([tuple(p) + (r,) for p, r in zip(pts, radii)], sub)
        P, Rr = [V(a[:3]) for a in q], [max(a[3], 0.002) for a in q]
        if round_end:
            for end in (0, -1):
                d = (P[end] - P[1 if end == 0 else -2]).normalized()
                e, r = P[end], Rr[end]
                add = [(e + d * r * 0.55, r * 0.8), (e + d * r * 0.88, r * 0.42)]
                if end == 0:
                    P, Rr = [a[0] for a in add[::-1]] + P, [a[1] for a in add[::-1]] + Rr
                else:
                    P, Rr = P + [a[0] for a in add], Rr + [a[1] for a in add]
        rows, rest, dist, nrm = [], [], 0.0, None
        for i, p in enumerate(P):
            d = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized()
            u = nrm or V(ref)
            u = u - d * u.dot(d)
            if u.length < 1e-3:
                u = V((0, -1, 0)) - d * V((0, -1, 0)).dot(d)
            nrm = u.normalized()
            bi = d.cross(nrm)
            if i:
                dist += (p - P[i - 1]).length
            rows.append([p + (nrm * math.cos(2 * PI * k / seg) + bi * math.sin(2 * PI * k / seg) * squash) * Rr[i] for k in range(seg)])
            rest += [(math.cos(2 * PI * k / seg), math.sin(2 * PI * k / seg), dist) for k in range(seg)]
        s.grid(rows, mat, True, cap, cap, smooth, rest)

    def loop(s, pts, r, mat, seg=8):
        """Boudin fermé (joints, bords de casque)."""
        n, rows = len(pts), []
        pts = [V(p) for p in pts]
        c = sum(pts, V((0, 0, 0))) / n
        for i, p in enumerate(pts):
            d = (pts[(i + 1) % n] - pts[i - 1]).normalized()
            u = p - c
            u = (u - d * u.dot(d)).normalized()
            b = d.cross(u)
            rows.append([p + (u * math.cos(2 * PI * k / seg) + b * math.sin(2 * PI * k / seg)) * r for k in range(seg)])
        vs, fs = [v for q in rows for v in q], []
        for i in range(n):
            for k in range(seg):
                j, h = (i + 1) % n, (k + 1) % seg
                fs.append((i * seg + k, i * seg + h, j * seg + h, j * seg + k))
        s.emit(vs, fs, mat)

    def ring(s, c, R, r, mat, axis=(0, 0, 1), seg=24, tseg=8, squash=(1, 1), M=None):
        with s.at((M or Matrix()) @ aim(c, axis, (1, 0, 0))):
            s.loop([(R * squash[0] * math.cos(2 * PI * i / seg), R * squash[1] * math.sin(2 * PI * i / seg), 0) for i in range(seg)], r, mat, tseg)

    def lathe(s, prof, mat, seg=20, M=None, smooth=True):
        """Profil (rayon, z) tourné autour de Z."""
        seg = fewer(seg)
        rows = [[V((max(r, 0.001) * math.sin(2 * PI * k / seg), -max(r, 0.001) * math.cos(2 * PI * k / seg), z)) for k in range(seg)] for r, z in prof]
        with s.at(M or Matrix()):
            s.grid(rows, mat, True, True, True, smooth)

    def box(s, size, mat, M=None, bevel=0.05, seg=2, smooth=True):
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts:
            v.co = V((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
        if bevel:
            bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(bevel, min(size) * 0.45), segments=seg, profile=0.5, affect="EDGES")
        s._bm(bm, mat, M, smooth)

    @staticmethod
    def _slice(bm, step):
        """Coupe le maillage en bandes de `step` (x et z) : il peut alors épouser une surface courbe."""
        for ax in (0, 2):
            lo, hi = min(v.co[ax] for v in bm.verts), max(v.co[ax] for v in bm.verts)
            n = int((hi - lo) / step)
            for k in range(1, n + 1):
                co, no = V((0, 0, 0)), V((0, 0, 0))
                co[ax], no[ax] = lo + (hi - lo) * k / (n + 1), 1
                bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], dist=1e-5, plane_co=co, plane_no=no)

    def plate(s, outline, t, mat, M=None, bevel=0.03, fn=None, smooth=True, cuts=0, step=0):
        """Forme plate : contour (x, z) dans le plan de face, épaisseur t vers -Y ; fn courbe les points."""
        bm = bmesh.new()
        n = len(outline)
        a = [bm.verts.new((x, 0, z)) for x, z in outline]
        b = [bm.verts.new((x, -t, z)) for x, z in outline]
        bm.faces.new(a)
        bm.faces.new(b[::-1])
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[j], a[i], b[i], b[j]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        if bevel:
            ed = [e for e in bm.edges if e.verts[0].co.y < -t * 0.5 and e.verts[1].co.y < -t * 0.5]
            bmesh.ops.bevel(bm, geom=ed, offset=bevel, segments=1, profile=0.5, affect="EDGES", clamp_overlap=True)
        if step:
            s._slice(bm, step)
        if fn or cuts:
            bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
            if cuts:
                bmesh.ops.subdivide_edges(bm, edges=[e for e in bm.edges if e.calc_length() > 0.25], cuts=cuts, use_grid_fill=True)
            if fn:
                for v in bm.verts:
                    v.co = V(fn(v.co))
        s._bm(bm, mat, M, smooth)

    def _bm(s, bm, mat, M, smooth):
        bm.verts.index_update()
        vs, fs = [v.co.copy() for v in bm.verts], [tuple(v.index for v in f.verts) for f in bm.faces]
        bm.free()
        with s.at(M or Matrix()):
            s.emit(vs, fs, mat, smooth)

    def text(s, txt, size, t, mat, M=None, fn=None):
        """Texte posé (décalque), centré, lisible de face ; fn(x, z) -> y de la surface à épouser."""
        cu = bpy.data.curves.new("t", "FONT")
        cu.body, cu.size, cu.resolution_u, cu.align_x, cu.align_y = txt, size, 2, "CENTER", "CENTER"
        cu.offset = size * 0.022
        ob = bpy.data.objects.new("t", cu)
        bpy.context.scene.collection.objects.link(ob)
        bpy.context.view_layer.update()
        me = bpy.data.meshes.new_from_object(ob)
        bm = bmesh.new()
        bm.from_mesh(me)
        bpy.data.objects.remove(ob)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.001)
        bmesh.ops.dissolve_limit(bm, angle_limit=0.09, verts=bm.verts, edges=bm.edges)
        for v in bm.verts:
            v.co = V((v.co.x, 0, v.co.y))
        for v in bm.verts:  # décalque : pas de tranche (trop fine pour la texture)
            v.co.y = -t
        if fn:
            s._slice(bm, 0.09)
        bmesh.ops.triangulate(bm, faces=[q for q in bm.faces if len(q.verts) > 4])
        if fn:
            for v in bm.verts:
                v.co.y += fn(v.co.x, v.co.z)
        for q in bm.faces:
            q.normal_update()
            if q.normal.y > 0:
                q.normal_flip()
        s.keep = True
        s._bm(bm, mat, M, False)
        s.keep = False

    # -- surfaces de tête : pt(direction, décalage) -> point
    def shell(s, pt, outline, mat, m=9, back=(0, 1, 0.25), thick=0.0):
        """Coque ouverte devant : part du contour (directions) et rejoint l'arrière."""
        n, b, rows = len(outline), V(back).normalized(), []
        for i in range(m):
            t = i / m
            rows.append([pt(V(d).normalized().slerp(b, t, V((0, 0, 1))), 0) for d in outline])
        vs, fs = [v for r in rows for v in r] + [pt(b, 0)], []
        for i in range(m - 1):
            for k in range(n):
                j = (k + 1) % n
                fs.append((i * n + k, (i + 1) * n + k, (i + 1) * n + j, i * n + j))
        for k in range(n):
            fs.append(((m - 1) * n + k, len(vs) - 1, (m - 1) * n + (k + 1) % n))
        if thick:
            base = len(vs)
            vs += [pt(V(d).normalized(), -thick) for d in outline]
            fs += [(k, (k + 1) % n, base + (k + 1) % n, base + k) for k in range(n)]
        s.emit(vs, fs, mat)

    def patch(s, pt, outline, mat, off=0.04, bulge=0.0, m=4, skirt=0.08, smooth=True):
        """Plaque collée sur la tête, dans le contour (directions) ; bord rentré de `skirt`."""
        n = len(outline)
        D = [V(d).normalized() for d in outline]
        c = sum(D, V((0, 0, 0))).normalized()
        vs, fs = [pt(c, off + bulge)], []
        for i in range(1, m + 1):
            t = i / m
            vs += [pt(c.slerp(d, t), off + bulge * (1 - t * t)) for d in D]
        vs += [pt(d, off - skirt) for d in D]
        for k in range(n):
            j = (k + 1) % n
            fs.append((0, 1 + k, 1 + j))
            for i in range(m):
                a, b = 1 + i * n, 1 + (i + 1) * n
                fs.append((a + k, b + k, b + j, a + j))
        s.emit(vs, fs, mat, smooth)

    # -------------------------------------------------------------- construction des maillages
    def tris(s):
        return sum(len(f) - 2 for g in s.geo.values() for f in g.F)

    def build(s, x0=0.0):
        """Crée les objets finaux (texture peinte) et rend la liste [(objet, groupe, genre, couleur, alpha)]."""
        out = []
        tex = [(n, [i for i, m in enumerate(g.FM) if s.mats[m].kind not in ("glow", "glass")]) for n, g in s.geo.items()]
        me, ob = s._mesh("bake_" + s.id, [(n, f) for n, f in tex if f])
        extra = []
        for n, g in s.geo.items():
            for kind, tag in (("glow", "n"), ("glass", "v")):
                keys = {}
                for i, m in enumerate(g.FM):
                    mt = s.mats[m]
                    if mt.kind == kind:
                        keys.setdefault((tuple(np.round(mt.color, 3)), mt.alpha), []).append(i)
                for k, (key, faces) in enumerate(keys.items()):
                    _, o = s._mesh("%s__%s_%s%d" % (s.id, n, tag, k + 1), [(n, faces)])
                    extra.append((o, n, kind, key[0], key[1]))
        img = s._paint(ob, [e[0] for e in extra if e[2] == "glass" or e[1].startswith("Crack")])
        mat = bpy.data.materials.new("tex_" + s.id)
        nt = mat.node_tree
        bsdf = nt.nodes["Principled BSDF"]
        bsdf.inputs["Roughness"].default_value = 0.5
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = img
        nt.links.new(t.outputs["Color"], bsdf.inputs["Base Color"])
        me.materials.clear()
        me.materials.append(mat)
        for p in me.polygons:
            p.material_index = 0
        gattr = me.attributes["grp"].data
        for gi, (n, f) in enumerate(tex):
            if not f:
                continue
            c = me.copy()
            bm = bmesh.new()
            bm.from_mesh(c)
            lay = bm.faces.layers.int["grp"]
            bmesh.ops.delete(bm, geom=[q for q in bm.faces if q[lay] != gi], context="FACES")
            sharp = [e for e in bm.edges if len(e.link_faces) == 2 and (e.calc_face_angle(0) > math.radians(42) or not e.link_faces[0].smooth or not e.link_faces[1].smooth)]
            bmesh.ops.split_edges(bm, edges=sharp)  # Roblox garde alors les arêtes vives
            bm.to_mesh(c)
            bm.free()
            for a in ("grp", "mid", "rest", "keep"):
                c.attributes.remove(c.attributes[a])
            o = bpy.data.objects.new("%s__%s" % (s.id, n), c)
            bpy.context.scene.collection.objects.link(o)
            out.append((o, n, "tex", (1, 1, 1), 1))
        bpy.data.objects.remove(ob)
        out += extra
        return out

    def _mesh(s, name, parts):
        vs, fs, mid, grp, sm, rest, keep = [], [], [], [], [], [], []
        order = list(s.geo)
        for n, faces in parts:
            g = s.geo[n]
            used = sorted({i for f in faces for i in g.F[f]})
            idx = {v: len(vs) + k for k, v in enumerate(used)}
            vs += [g.V[i] for i in used]
            rest += [g.R[i] for i in used]
            for f in faces:
                fs.append([idx[i] for i in g.F[f]])
                mid.append(g.FM[f])
                grp.append(order.index(n))
                sm.append(g.FS[f])
                keep.append(int(g.FK[f]))
        me = bpy.data.meshes.new(name)
        me.from_pydata(vs, [], fs)
        for a, dom, typ, key, data in (("mid", "FACE", "INT", "value", mid), ("grp", "FACE", "INT", "value", grp), ("keep", "FACE", "INT", "value", keep)):
            me.attributes.new(a, typ, dom).data.foreach_set(key, data)
        me.attributes.new("rest", "FLOAT_VECTOR", "POINT").data.foreach_set("vector", np.array(rest, np.float32).ravel())
        me.polygons.foreach_set("use_smooth", sm)
        bm = bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.dissolve_degenerate(bm, dist=0.0004, edges=bm.edges)
        lay = bm.faces.layers.int["keep"]
        bmesh.ops.recalc_face_normals(bm, faces=[q for q in bm.faces if not q[lay]])
        bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
        bm.to_mesh(me)
        bm.free()
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        return me, ob

    def _paint(s, ob, hide):
        """Déplie, cuit positions / normales / occlusion / arêtes, puis peint la texture."""
        import time
        T = [time.time()]
        tick = lambda: T.append(time.time())
        me = ob.data
        res = s.res // 2 if FAST else s.res
        ss = 2 if res <= 512 else 1  # suréchantillonnage ; 1 en grande taille pour tenir en mémoire
        big = res * ss
        bpy.context.view_layer.update()
        for o in bpy.context.scene.objects:
            o.select_set(False)
        ob.select_set(True)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(angle_limit=math.radians(62), island_margin=0.0)
        bpy.ops.uv.average_islands_scale()
        bpy.ops.object.mode_set(mode="OBJECT")
        tick()
        s._weights(me)
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.select_all(action="SELECT")
        bpy.ops.uv.pack_islands(rotate=True, scale=True, margin_method="FRACTION", margin=4.0 / big * 1.2, shape_method="AABB")
        bpy.ops.object.mode_set(mode="OBJECT")

        tick()
        mat = bpy.data.materials.new("bake")
        nt = mat.node_tree
        nt.nodes.clear()
        N = nt.nodes.new
        outn, em = N("ShaderNodeOutputMaterial"), N("ShaderNodeEmission")
        nt.links.new(em.outputs[0], outn.inputs[0])
        tgt = N("ShaderNodeTexImage")
        at = {}
        for a in ("rest", "mid"):
            at[a] = N("ShaderNodeAttribute")
            at[a].attribute_name = a
        geo = N("ShaderNodeNewGeometry")
        ao = N("ShaderNodeAmbientOcclusion")
        ao.samples, ao.inputs["Distance"].default_value = 16, 0.9
        bev = N("ShaderNodeBevel")
        bev.samples, bev.inputs["Radius"].default_value = 6, 0.035
        dot = N("ShaderNodeVectorMath")
        dot.operation = "DOT_PRODUCT"
        nt.links.new(bev.outputs[0], dot.inputs[0])
        nt.links.new(geo.outputs["Normal"], dot.inputs[1])
        comb = N("ShaderNodeCombineXYZ")
        nt.links.new(ao.outputs["AO"], comb.inputs[0])
        nt.links.new(dot.outputs["Value"], comb.inputs[1])
        nt.links.new(at["mid"].outputs["Fac"], comb.inputs[2])
        me.materials.clear()
        me.materials.append(mat)
        nt.nodes.active = tgt
        tgt.select = True
        for o in hide:
            o.hide_render = True
        others = [o for o in bpy.context.scene.objects if o.type == "MESH" and not o.name.startswith(("bake_" + s.id, s.id + "__")) and not o.hide_render]
        for o in others:
            o.hide_render = True
        scn = bpy.context.scene
        scn.render.engine = "CYCLES"
        scn.render.bake.margin = 6
        scn.render.bake.margin_type = "EXTEND"

        def bake(src, spp):
            im = bpy.data.images.new("b", big, big, alpha=False, float_buffer=True)
            im.colorspace_settings.name = "Non-Color"
            tgt.image = im
            nt.links.new(src, em.inputs[0])
            scn.cycles.samples = spp
            bpy.ops.object.bake(type="EMIT", use_clear=True)
            a = np.empty(big * big * 4, np.float32)
            im.pixels.foreach_get(a)
            bpy.data.images.remove(im)
            return a.reshape(-1, 4)[:, :3]
        P = bake(at["rest"].outputs["Vector"], 1).astype(np.float64)
        Nn = bake(geo.outputs["Normal"], 1)
        W = bake(geo.outputs["Position"], 1)
        X = bake(comb.outputs[0], 4 if FAST else 10)
        M = np.rint(bake(comb.outputs[0], 1)[:, 2]).astype(int)
        tick()
        col = np.full((big * big, 3), 0.5)
        for i, m in enumerate(s.mats):
            if m.kind in ("glow", "glass"):
                continue
            k = np.nonzero(M == i)[0]
            if len(k):
                col[k] = compose(m, P[k], Nn[k], X[k, 0], np.clip((1 - X[k, 1]) * 7 - 0.06, 0, 1), W[k, 2])
        col = col.reshape(res, ss, res, ss, 3).mean((1, 3))
        os.makedirs(os.path.join(OUT, "tex"), exist_ok=True)
        img = bpy.data.images.new("pilot_" + s.id, res, res, alpha=False)
        px = np.ones((res * res, 4), np.float32)
        px[:, :3] = col.reshape(-1, 3)
        img.pixels.foreach_set(px.ravel())
        img.filepath_raw = os.path.join(OUT, "tex", "pilot_%s.png" % s.id)
        img.file_format = "PNG"
        img.save()
        for o in others + list(hide):
            o.hide_render = False
        bpy.data.materials.remove(mat)
        tick()
        if "--time" in ARGS:
            print("FIG temps", s.id, "dépliage %.1f, rangement %.1f, cuisson %.1f, peinture %.1f" % tuple(b - a for a, b in zip(T, T[1:])))
        return img

    def _weights(s, me):
        """Donne plus de texels aux matières de poids w > 1 (visages, yeux)."""
        if all(m.w == 1 for m in s.mats):
            return
        uv = me.uv_layers.active.data
        mid = me.attributes["mid"].data
        par = list(range(len(me.polygons)))

        def find(a):
            while par[a] != a:
                par[a] = par[par[a]]
                a = par[a]
            return a
        seen = {}
        for p in me.polygons:
            for li in p.loop_indices:
                key = (me.loops[li].vertex_index, round(uv[li].uv.x, 5), round(uv[li].uv.y, 5))
                if key in seen:
                    par[find(p.index)] = find(seen[key])
                else:
                    seen[key] = p.index
        isl = {}
        for p in me.polygons:
            isl.setdefault(find(p.index), []).append(p.index)
        for polys in isl.values():
            w = max(s.mats[mid[i].value].w for i in polys)
            if w != 1:
                ls = [li for i in polys for li in me.polygons[i].loop_indices]
                c = sum((uv[l].uv for l in ls), V((0, 0))) / len(ls)
                for l in ls:
                    uv[l].uv = c + (uv[l].uv - c) * w


# ------------------------------------------------------------------ export
def box_of(ob):
    a = np.array([v.co[:] for v in ob.data.vertices])
    lo, hi = a.min(0), a.max(0)
    s, c = hi - lo, (hi + lo) / 2
    return [round(float(v), 4) for v in (s[0], s[2], s[1])], [round(float(v), 4) for v in (-c[0], c[2], c[1])]


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    os.makedirs(OUT, exist_ok=True)
    scn = bpy.context.scene
    scn.world = bpy.data.worlds.new("w")
    try:
        pr = bpy.context.preferences.addons["cycles"].preferences
        pr.compute_device_type = "CUDA"
        pr.get_devices()
        for d in pr.devices:
            d.use = d.type == "CUDA"
        scn.cycles.device = "GPU"
    except Exception as e:
        print("Cycles sur le processeur :", e)


def meta_of(f, objs):
    parts = []
    for ob, group, kind, col, alpha in objs:
        size, center = box_of(ob)
        parts.append({"name": ob.name, "group": group, "kind": kind, "size": size, "center": center,
                      "color": [int(round(float(c) * 255)) for c in col], "alpha": round(float(alpha), 2),
                      "tris": sum(len(p.vertices) - 2 for p in ob.data.polygons)})
    assert all(p["tris"] <= 20000 for p in parts), f.id
    return {"parts": parts, "joints": {g: [round(-j.x, 4), round(j.z, 4), round(j.y, 4)] for g, j in f.joints.items()}}


def store(f, objs):
    """Garde la figurine finie (maillages + texture) : une planche ou un export n'a plus à la refaire."""
    os.makedirs(CACHE, exist_ok=True)
    m = meta_of(f, objs)
    bpy.data.libraries.write(os.path.join(CACHE, f.id + ".blend"), {o[0] for o in objs}, fake_user=False)
    json.dump(m, open(os.path.join(CACHE, f.id + ".json"), "w", encoding="utf-8"))
    for ob, *_ in objs:
        bpy.data.objects.remove(ob)
    bpy.data.orphans_purge(do_recursive=True)


def load(id):
    m = json.load(open(os.path.join(CACHE, id + ".json"), encoding="utf-8"))
    with bpy.data.libraries.load(os.path.join(CACHE, id + ".blend")) as (src, dst):
        dst.objects = src.objects
    obs = {o.name.split(".")[0]: o for o in dst.objects if o}
    for o in obs.values():
        bpy.context.scene.collection.objects.link(o)
    return m, obs


def export(name, ids):
    meta, obs = {}, []
    for id in ids:
        m, o = load(id)
        meta[id] = m
        obs += [o[p["name"]] for p in m["parts"]]
    with open(os.path.join(OUT, name + "_meta.json"), "w", encoding="utf-8") as h:
        json.dump(meta, h, indent=1)
    for ob in bpy.context.scene.objects:
        ob.select_set(ob in obs)
    path = os.path.join(OUT, name + ".fbx")
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, object_types={"MESH"},
                             global_scale=1.0, apply_unit_scale=True, apply_scale_options="FBX_SCALE_UNITS",
                             axis_forward="-Z", axis_up="Y", bake_space_transform=True, use_mesh_modifiers=True,
                             mesh_smooth_type="FACE", use_triangles=True, colors_type="NONE", add_leaf_bones=False,
                             bake_anim=False, path_mode="COPY", embed_textures=True)
    write_luau()
    print("FIG export %s : %d figurines, %.1f Mo" % (path, len(ids), os.path.getsize(path) / 1e6))


def write_luau():
    lines = ["--!strict", "-- GÉNÉRÉ par blender/pilotkit.py : ne pas modifier à la main.",
             "-- Figurines des pilotes et des œufs : pièces (nom, groupe animé, genre, boîte et centre en studs, repère",
             "-- Roblox, pieds à l'origine) et articulations des groupes.",
             "local V = Vector3.new", "local C = Color3.fromRGB",
             "export type Part = { name: string, group: string, kind: string, size: Vector3, center: Vector3, color: Color3, alpha: number }",
             "local M: { [string]: { parts: { Part }, joints: { [string]: Vector3 } } } = {}"]
    for name in ("bronze", "silver", "gold", "eggs", "eggs2") + EXTRA:
        fn = os.path.join(OUT, name + "_meta.json")
        if not os.path.exists(fn):
            continue
        for id, m in json.load(open(fn, encoding="utf-8")).items():
            lines.append("M.%s = {" % id)
            lines.append("\tjoints = { " + ", ".join("%s = V(%g, %g, %g)" % (g, *j) for g, j in m["joints"].items()) + " },")
            lines.append("\tparts = {")
            for p in m["parts"]:
                lines.append('\t\t{ name = "%s", group = "%s", kind = "%s", size = V(%g, %g, %g), center = V(%g, %g, %g), color = C(%d, %d, %d), alpha = %g },'
                             % (p["name"], p["group"], p["kind"], *p["size"], *p["center"], *p["color"], p["alpha"]))
            lines += ["\t},", "}"]
    lines.append("return M")
    with open(os.path.join(ROOT, "src", "shared", "Config", "PilotKitMeta.luau"), "w", encoding="utf-8", newline="\n") as h:
        h.write("\n".join(lines) + "\n")


def render(path, ids, cols=7, cell=(5.6, 7.6), px=300, yaw=0.0):
    """Planche : chaque figurine de trois quarts, sur fond gris."""
    scn = bpy.context.scene
    objs = {}
    for id in ids:
        m, o = load(id)
        objs[id] = list(o.values())
        for p in m["parts"]:
            if p["kind"] == "tex":
                continue
            mt = bpy.data.materials.new("x")
            b = mt.node_tree.nodes["Principled BSDF"]
            lin = [(c / 255) ** 2.2 for c in p["color"]] + [1]
            b.inputs["Base Color"].default_value = lin
            if p["kind"] == "glow":
                b.inputs["Emission Color"].default_value = lin
                b.inputs["Emission Strength"].default_value = 1.1
            else:
                b.inputs["Alpha"].default_value = 1 - p["alpha"]
                b.inputs["Roughness"].default_value = 0.08
                mt.surface_render_method = "BLENDED"
            me = o[p["name"]].data
            me.materials.clear()
            me.materials.append(mt)
    cols = min(cols, len(ids))
    rows = math.ceil(len(ids) / cols)
    for i, id in enumerate(ids):
        R = tr((i % cols - (cols - 1) / 2) * cell[0], 0, -(i // cols) * cell[1]) @ rz(yaw)
        for ob in objs[id]:
            ob.matrix_world = R
    scn.world.color = (0.3, 0.33, 0.4)
    for rot, e in (((0.75, 0.0, 0.5), 3.4), ((1.0, 0.0, -0.9), 1.2), ((-0.9, 0, 0.3), 1.6)):
        l = bpy.data.lights.new("s", "SUN")
        l.energy = e
        o = bpy.data.objects.new("s", l)
        o.rotation_euler = rot
        scn.collection.objects.link(o)
    cam = bpy.data.cameras.new("c")
    cam.type = "ORTHO"
    cam.sensor_fit = "HORIZONTAL"
    cam.ortho_scale = cols * cell[0]
    co = bpy.data.objects.new("c", cam)
    d = V((0, -1, 0.16)).normalized()
    co.location = V((0, 0, 3.0 - (rows - 1) * cell[1] / 2)) + d * 60
    co.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    scn.collection.objects.link(co)
    scn.camera = co
    scn.render.engine = "BLENDER_EEVEE"
    scn.view_settings.view_transform = "Standard"
    scn.render.resolution_x, scn.render.resolution_y = cols * px, int(rows * px * cell[1] / cell[0])
    scn.render.filepath = path
    scn.render.image_settings.file_format = "PNG"
    bpy.ops.render.render(write_still=True)
    print("RENDU", path)


def main():
    """--set=NOM [--only=a,b] : fabrique ; --sheet=fichier.png : planche ; --export : FBX. (--set=all : les 39 pilotes)"""
    import importlib, time
    name = arg("set", "bronze")
    lib = importlib.import_module("pilot_eggs" if name.startswith("eggs") else "pilots_extra" if name in EXTRA else "pilots")
    only = [x for x in arg("only").split(",") if x]
    items = [(k, i, id, fn) for k, l in lib.SETS.items() if name in (k, "all") for i, (id, fn) in enumerate(l) if not only or id in only]
    if "--make" in ARGS or "--dry" in ARGS:
        for k, i, id, fn in items:
            reset()
            t = time.time()
            f = fn()
            f.res = 1024 if k in EXTRA or k.startswith("eggs") or i >= 8 else 512  # épique et plus : texture plus fine
            if "--make" in ARGS:
                store(f, f.build())
            print("FIG %-12s %6d triangles, %.1f s" % (f.id, f.tris(), time.time() - t), flush=True)
    if arg("sheet"):
        reset()
        render(os.path.abspath(arg("sheet")), [it[2] for it in items], int(arg("cols", "7")), px=int(arg("px", "300")), yaw=float(arg("yaw", "-0.35")))
    if "--export" in ARGS:
        reset()
        export(name, [it[2] for it in items])


if __name__ == "__main__":
    sys.modules["pilotkit"] = sys.modules["__main__"]
    main()
