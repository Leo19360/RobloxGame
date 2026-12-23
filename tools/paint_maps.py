# Throw the Car - motifs des peintures de l'atelier (images répétables 512 x 512, écrites dans assets/paint).
# Posés par les MaterialVariant de tools/CarFinishSetup.luau.   python tools/paint_maps.py
import os, struct, zlib
import numpy as np

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "paint")
N = 512
rng = np.random.default_rng(2612)


def save(name, rgb):
    raw = (np.clip(rgb, 0, 1) * 255 + .5).astype(np.uint8)
    data = b"".join(b"\0" + raw[y].tobytes() for y in range(N))
    chunk = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    with open(os.path.join(OUT, name + ".png"), "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", N, N, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(data, 9)) + chunk(b"IEND", b""))


def noise(power, lo=1, hi=256):
    """Bruit répétable (spectre en puissance), étalé de 0 à 1 à parts égales."""
    fx, fy = np.meshgrid(np.fft.fftfreq(N, 1 / N), np.fft.fftfreq(N, 1 / N))
    f = np.hypot(fx, fy)
    amp = np.where((f >= lo) & (f <= hi), 1 / np.maximum(f, 1) ** power, 0)
    z = np.fft.ifft2(amp * np.exp(2j * np.pi * rng.random((N, N)))).real
    r = np.empty(N * N)
    r[np.argsort(z.ravel())] = np.linspace(0, 1, N * N)
    return r.reshape(N, N)


def ramp(t, stops):
    xs = [s[0] for s in stops]
    return np.dstack([np.interp(t, xs, [s[1][k] / 255 for s in stops]) for k in range(3)])


def cells(n):
    """Cellules répétables : distances aux deux plus proches points et numéro de cellule."""
    pts = rng.random((n, 2)) * N
    y, x = np.mgrid[0:N, 0:N].astype(float)
    d = np.stack([np.hypot((x - px + N / 2) % N - N / 2, (y - py + N / 2) % N - N / 2) for px, py in pts])
    i = np.argsort(d, axis=0)[:2]
    a = np.take_along_axis(d, i, 0)
    return a[0], a[1], i[0]


Y, X = np.mgrid[0:N, 0:N]

# Carbone : sergé 2/2, chaque mèche bombée
c = 32
ix, iy = X // c, Y // c
over = ((ix + iy) % 4) < 2
u = np.where(over, (Y % c + .5) / c, (X % c + .5) / c)
along = np.where(over, ((X + c * iy) % (2 * c)) / (2 * c), ((Y + c * (ix + 2)) % (2 * c)) / (2 * c))
v = .16 + .20 * np.sin(np.pi * u) ** .8 * (.55 + .45 * np.sin(np.pi * along)) + np.where(over, .05, 0)
save("carbone", np.dstack([v * .95, v * .98, v * 1.08]))

# Galaxie : nébuleuses violettes et bleues, étoiles
a, b, d = noise(1.9, 1), noise(1.7, 1), noise(1.4, 3)
img = ramp(a, [(0, (12, 8, 40)), (.45, (38, 16, 92)), (.72, (120, 30, 170)), (.9, (225, 70, 190)), (1, (255, 170, 220))])
img = img * (.55 + .45 * d[..., None]) + ramp(b, [(0, (0, 0, 0)), (.6, (0, 0, 0)), (.85, (10, 80, 170)), (1, (40, 190, 255))])
for k in range(260):
    px, py, r = rng.random() * N, rng.random() * N, .7 + 2.1 * rng.random() ** 5
    dx, dy = (X - px + N / 2) % N - N / 2, (Y - py + N / 2) % N - N / 2
    g = np.exp(-(dx ** 2 + dy ** 2) / (2 * r * r))
    if r > 1.7:  # grandes étoiles : branches
        g = g + .8 * np.exp(-np.abs(dx) / 7 - dy ** 2 / 1.2) + .8 * np.exp(-np.abs(dy) / 7 - dx ** 2 / 1.2)
    img = img + g[..., None] * np.array([1, .97, .9]) * (.6 + .4 * rng.random())
save("galaxie", img)

# Camouflage : quatre tons nets (gris clair, la teinte vient de la pièce)
a, b = noise(2.2, 2, 40), noise(2.2, 2, 40)
t = np.where(a > .72, .46, np.where(b > .68, .66, np.where(a < .24, .86, 1.0)))
save("camouflage", np.dstack([t, t, t]))

# Damier : cases noires et blanches
t = np.where((X // 128 + Y // 128) % 2 == 0, .95, .07)
save("damier", np.dstack([t, t, t * 1.03]))

# Lave : plaques sombres, fissures incandescentes
d1, d2, who = cells(34)
w = (noise(1.6, 3) - .5) * 16
e = np.clip((d2 - d1 + w) / 26, 0, 1)
crust = .10 + .10 * noise(1.2, 6) + .05 * (who % 5) / 5
img = ramp(e, [(0, (255, 236, 120)), (.14, (255, 150, 24)), (.36, (226, 48, 6)), (.62, (70, 12, 6)), (1, (0, 0, 0))])
save("lave", img + np.dstack([crust, crust * .82, crust * .8]) * np.clip(e * 1.6, 0, 1)[..., None])

# Givre : éclats de glace, arêtes blanches
d1, d2, who = cells(46)
tone = (who * 7919 % 97) / 97
e = np.clip((d2 - d1) / 9, 0, 1)
img = ramp(np.clip(.55 * tone + .45 * noise(1.3, 4), 0, 1), [(0, (70, 160, 235)), (.5, (130, 205, 250)), (1, (215, 242, 255))])
save("givre", img * e[..., None] + (1 - e[..., None]))
print("ok")
