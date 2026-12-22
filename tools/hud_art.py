"""Dessine les images du HUD (plaques de course inclinées, tuile, segment, flèche) en niveaux de gris :
le jeu les teinte avec ImageColor3. Lancer : python tools/hud_art.py  ->  assets/hud/*.png
Ids Roblox après envoi : src/shared/Config/HudIcons.luau (art)."""
import os, struct, zlib
import numpy as np

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "hud")
os.makedirs(OUT, exist_ok=True)


def save(name, lum, alpha):
    h, w = lum.shape
    g = (np.clip(lum, 0, 1) * 255 + 0.5).astype(np.uint8)
    a = (np.clip(alpha, 0, 1) * 255 + 0.5).astype(np.uint8)
    raw = np.dstack([g, g, g, a])
    data = b"".join(b"\0" + raw[y].tobytes() for y in range(h))
    chunk = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    with open(os.path.join(OUT, name + ".png"), "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(data, 9)) + chunk(b"IEND", b""))


def poly(w, h, pts, r):
    """Distance signée à un polygone convexe (sens horaire à l'écran) aux coins arrondis de rayon r."""
    y, x = np.mgrid[0:h, 0:w] + 0.5
    pts = np.array(pts, float)
    c = pts.mean(0)
    n = len(pts)
    lines = []
    for i in range(n):
        a, b = pts[i], pts[(i + 1) % n]
        d = (b - a) / np.linalg.norm(b - a)
        nrm = np.array([d[1], -d[0]])
        if nrm @ (c - a) > 0:
            nrm = -nrm
        lines.append((nrm, nrm @ a - r))
    # sommets du polygone rétréci de r, puis distance exacte
    q = []
    for i in range(n):
        (n1, d1), (n2, d2) = lines[i - 1], lines[i]
        q.append(np.linalg.solve(np.array([n1, n2]), np.array([d1, d2])))
    inside = np.max([nm[0] * x + nm[1] * y - d for nm, d in lines], axis=0)
    dist = np.full(x.shape, 1e9)
    for i in range(n):
        a, b = q[i], q[(i + 1) % n]
        e = b - a
        t = np.clip(((x - a[0]) * e[0] + (y - a[1]) * e[1]) / (e @ e), 0, 1)
        dist = np.minimum(dist, np.hypot(x - a[0] - t * e[0], y - a[1] - t * e[1]))
    return np.where(inside > 0, dist, inside) - r


cov = lambda d: np.clip(0.5 - d, 0, 1)
mix = lambda a, b, k: a + (b - a) * k


def block(w, h, shape, line, lip, top=0.95, bottom=0.68, extra=None):
    """Bloc : gros contour noir, lèvre sombre en bas, face en dégradé, liseré clair en haut."""
    d = shape(0)
    y = np.mgrid[0:h, 0:w][0] + 0.5
    lum = np.zeros((h, w))
    body = d + line
    lum = mix(lum, np.full((h, w), 0.36), cov(body))
    face = np.maximum(body, shape(-lip) + line)
    g = mix(top, bottom, np.clip((y - line) / (h - 2 * line - lip), 0, 1))
    if extra is not None:
        g = extra(g)
    rim = np.clip(1 - np.abs(face + 3.5) / 2.2, 0, 1) * np.clip(1.25 - y / h * 1.5, 0.15, 1)
    lum = mix(lum, mix(g, 1.0, rim), cov(face))
    return lum, cov(d)


# Plaque inclinée (9-slice : bouts de 88 px, milieu étirable)
W, H, S = 320, 128, 30
def plate(dy):
    return poly(W, H, [(S + 1, 1 + dy), (W - 1, 1 + dy), (W - 1 - S, H - 1 + dy), (1, H - 1 + dy)], 15)
X, Y = np.meshgrid(np.arange(W) + 0.5, np.arange(H) + 0.5)
U = X + (Y / H) * S  # coordonnée qui suit l'inclinaison
def slashes(g):
    for x0, wd, k in ((262, 13, 0.16), (284, 9, 0.13), (302, 6, 0.1)):
        g = g + k * cov(np.abs(U - x0 - wd / 2) - wd / 2)
    return g
save("plate", *block(W, H, plate, 7, 11, extra=slashes))

# Tuile de menu : carré à deux coins coupés, reflet en biais, bande sombre pour le nom
N = 192
def tile(dy):
    k = 34
    return poly(N, N, [(1, 1 + dy), (N - k, 1 + dy), (N - 1, k + dy), (N - 1, N - 1 + dy), (k, N - 1 + dy), (1, N - k + dy)], 13)
TX, TY = np.meshgrid(np.arange(N) + 0.5, np.arange(N) + 0.5)
def tileface(g):
    u = TX + TY * 0.55
    for x0, wd, k in ((40, 34, 0.12), (88, 12, 0.1)):
        g = g + k * cov(np.abs(u - x0 - wd / 2) - wd / 2) * np.clip((132 - TY) / 40, 0, 1)
    return mix(g, 0.3, 0.86 * cov(128 - TY))
save("tile", *block(N, N, tile, 8, 12, 1.0, 0.72, tileface))

# Segment de barre incliné
w, h = 64, 72
save("slash", *block(w, h, lambda dy: poly(w, h, [(19, 1 + dy), (w - 1, 1 + dy), (w - 19, h - 1 + dy), (1, h - 1 + dy)], 7), 6, 0, 1.0, 0.8))

# Flèche de la jauge : pointe à gauche
w, h = 128, 96
save("pointer", *block(w, h, lambda dy: poly(w, h, [(1, h / 2 + dy), (58, 1 + dy), (w - 1, 12 + dy), (w - 1, h - 12 + dy), (58, h - 1 + dy)], 9), 7, 9, 1.0, 0.8))
# Engrenage des réglages
n = 128
gx, gy = np.meshgrid(np.arange(n) + 0.5 - n / 2, np.arange(n) + 0.5 - n / 2)
rad, ang = np.hypot(gx, gy), np.arctan2(gy, gx)
tooth = np.clip((np.cos(ang * 8) + 0.15) * 3, -1, 1) * 0.5 + 0.5
gear = np.maximum(rad - (41 + 14 * tooth), 17 - rad) * 0.8
save("gear", mix(np.zeros((n, n)), mix(1.0, 0.82, (gy + n / 2) / n), cov(gear)), cov(gear - 7))
print(os.listdir(OUT))
