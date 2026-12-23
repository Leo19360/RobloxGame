# Throw the Car - la ville du spawn (sur l'ancienne place grise), en blocs à studs.
#
# Un seul script pour deux usages :
#   * génération : rues, trottoirs, pâtés de maisons, bâtiments à étages (auvents, enseignes,
#     balcons, escaliers de secours, toits équipés), parc central avec fontaine et spawn ;
#   * Blender : construit la scène (un bloc = un cube, studs en relief dans le shader), fait les
#     rendus 3D et exporte les blocs vers le jeu (src/server/Services/TownData.luau), que
#     WorldBuilder pose en Parts à studs.
#
# Lancer dans Blender (Scripting > Ouvrir > Exécuter) ou en ligne de commande :
#   python blender/town.py [--render]      (avec le module bpy installé)
#
# Repère : coordonnées Roblox (X, Y vers le haut, Z), 1 unité = 1 stud. Dans Blender : (x, -z, y).
# Les emplacements du garage, de l'atelier, du portail et du marché sont laissés libres : ces
# bâtiments-là sont construits par WorldBuilder (logique de jeu, voiture exposée...).
import json, math, os, random, sys

HERE = os.path.dirname(os.path.abspath(__file__)) if "__file__" in globals() else os.getcwd()
ROOT = os.path.dirname(HERE)
LUAU_OUT = os.path.join(ROOT, "src", "server", "Services", "TownData.luau")
RENDER_DIR = os.path.join(ROOT, "assets", "renders")

rnd = random.Random(1214)

# ------------------------------------------------------------------ palette
PALETTE = []
_pal_index = {}


def col(r, g, b):
    key = (r, g, b)
    if key not in _pal_index:
        _pal_index[key] = len(PALETTE)
        PALETTE.append(key)
    return _pal_index[key]


ASPHALT = col(58, 62, 74)
ASPHALT_L = col(70, 74, 88)
SIDEWALK = col(206, 208, 216)
SIDEWALK_D = col(186, 188, 198)
CURB = col(236, 236, 240)
LINE = col(250, 250, 250)
YELLOW_LINE = col(255, 214, 90)
GRASS = col(96, 196, 70)
GRASS_L = col(126, 224, 92)
GRASS_D = col(80, 170, 60)
STONE = col(196, 190, 176)
STONE_D = col(150, 146, 136)
WATER = col(90, 170, 230)
JET = col(190, 235, 255)
DIRT = col(110, 78, 50)
GLASS = col(150, 205, 240)
GLASS_LIT = col(255, 226, 150)
DARK = col(52, 56, 68)
METAL = col(150, 156, 168)
BLACK = col(36, 36, 42)
WHITE = col(244, 244, 240)
ROOF = col(92, 96, 110)
WOOD = col(150, 100, 60)
RED = col(220, 60, 60)
PIZZA_CRUST = col(232, 168, 80)
PIZZA_CHEESE = col(255, 214, 110)
PEPPERONI = col(200, 50, 40)

BODIES = [
    (col(240, 112, 132), col(255, 236, 240)),  # rose
    (col(250, 214, 90), col(255, 248, 220)),   # jaune
    (col(150, 200, 240), col(250, 252, 255)),  # bleu clair
    (col(140, 220, 180), col(240, 255, 248)),  # menthe
    (col(240, 240, 236), col(90, 140, 220)),   # blanc, moulures bleues
    (col(200, 76, 64), col(244, 236, 226)),    # brique rouge
    (col(250, 160, 80), col(255, 240, 220)),   # orange
    (col(190, 160, 232), col(250, 246, 255)),  # lilas
    (col(90, 140, 230), col(240, 246, 255)),   # bleu
    (col(110, 200, 200), col(240, 255, 255)),  # turquoise
]
AWNINGS = [col(230, 60, 60), col(60, 130, 230), col(60, 180, 110), col(250, 150, 40), col(200, 90, 200)]
DOORS = [col(110, 70, 40), col(40, 110, 120), col(60, 64, 80), col(160, 60, 60)]
SHUTTERS = [col(60, 130, 90), col(70, 110, 190), col(180, 70, 60)]
SHOPS = ["PIZZA", "TURBO CAFÉ", "PIÈCES AUTO", "PNEUS +", "BURGER", "CARROSSERIE", "GLACES",
         "HÔTEL", "BOULANGERIE", "LAVAGE AUTO", "BANQUE", "FLEURS", "MOTOS", "JOUETS",
         "BOUTIQUE", "SUSHI", "CINÉMA", "PHARMACIE", "LIBRAIRIE", "ARCADE"]

# Drapeaux d'un bloc
NEON, GLASSY, NOCOLLIDE, NOSHADOW = 1, 2, 4, 8

# ------------------------------------------------------------------ sortie
blocks = []   # (cx, cy, cz, sx, sy, sz, couleur, drapeaux)
props = []    # (type, x, y, z, rot, échelle, teinte)
signs = []    # (texte, x, y, z, largeur, hauteur, nx, nz, couleur)
paved = []    # (x0, z0, x1, z1) : zones couvertes par la ville (pas de damier dessous)
kits = []     # (pièce, cx, cy, cz, rotation, sx, sy, sz, couleur, drapeaux) : pièces du kit (blender/townkit.py)

# Refonte « moins cubique » : les pièces du kit Blender (ServerStorage.TownKit) remplacent une partie
# des blocs. Un bloc marqué KITREPL n'est posé que si le kit manque ; un bloc KITONLY seulement s'il
# est là. Les choix propres au kit tirent dans krnd, pas dans rnd : le plan de la ville (largeurs,
# étages, couleurs) reste exactement le même qu'avant.
KITREPL, KITONLY = 16, 32
REPL = [0]    # drapeau ajouté à tous les blocs pendant un « with replaced() »
krnd = random.Random(2412)
KIT_META = json.load(open(os.path.join(ROOT, "assets", "kits", "townkit_meta.json"), encoding="utf-8"))


class replaced:
    def __enter__(self):
        REPL.append(REPL[-1] | KITREPL)

    def __exit__(self, *a):
        REPL.pop()


def kit(piece, x, y, z, rot=0.0, s=(1, 1, 1), c=None, flags=0):
    """Pose une pièce du kit : (x, y, z) = origine de la pièce dans Blender (base, centre),
    rot = rotation autour de Y (le devant de la pièce, -Z, tourné comme un Frame), s = échelle par
    axe (axes Roblox de la pièce)."""
    if REPL[-1] & KITREPL:
        return  # pièce d'un ensemble remplacé par une autre pièce du kit
    m = KIT_META[piece]
    cx, cy, cz = m["center"][0] * s[0], m["center"][1] * s[1], m["center"][2] * s[2]
    ca, sa = math.cos(rot), math.sin(rot)
    wx = x + cx * ca + cz * sa
    wz = z - cx * sa + cz * ca
    size = (m["size"][0] * s[0], m["size"][1] * s[1], m["size"][2] * s[2])
    kits.append((piece, wx, y + cy, wz, rot, size[0], size[1], size[2], WHITE if c is None else c, flags))


def kit_meta(piece):
    return KIT_META[piece]


def box(x0, y0, z0, x1, y1, z1, c, flags=0):
    flags |= REPL[-1]
    if x1 < x0:
        x0, x1 = x1, x0
    if y1 < y0:
        y0, y1 = y1, y0
    if z1 < z0:
        z0, z1 = z1, z0
    if x1 - x0 < 0.05 or y1 - y0 < 0.05 or z1 - z0 < 0.05:
        return
    blocks.append(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2, x1 - x0, y1 - y0, z1 - z0, c, flags))


def prop(kind, x, y, z, rot=0.0, s=1.0, tint=None):
    props.append((kind, x, y, z, rot, s, tint))


# ------------------------------------------------------------------ repère d'un bâtiment
class Frame:
    """Repère local : x le long de la façade, y vers le haut (0 = dessus du trottoir), z vers
    l'intérieur (0 = façade, négatif = devant, côté rue). facing = direction de la rue."""

    def __init__(self, ox, oz, facing, y0=1.0):
        self.ox, self.oz, self.f, self.y0 = ox, oz, facing, y0

    def world(self, lx, lz):
        f = self.f
        if f == "-z":
            return self.ox + lx, self.oz + lz
        if f == "+z":
            return self.ox - lx, self.oz - lz
        if f == "-x":
            return self.ox + lz, self.oz - lx
        return self.ox - lz, self.oz + lx  # "+x"

    def normal(self):
        return {"-z": (0, -1), "+z": (0, 1), "-x": (-1, 0), "+x": (1, 0)}[self.f]

    def rot(self):
        # angle (radians, autour de Y) qui tourne -Z local vers la rue
        return {"-z": 0.0, "+z": math.pi, "-x": math.pi / 2, "+x": -math.pi / 2}[self.f]

    def box(self, lx0, ly0, lz0, lx1, ly1, lz1, c, flags=0):
        ax, az = self.world(lx0, lz0)
        bx, bz = self.world(lx1, lz1)
        box(ax, self.y0 + ly0, az, bx, self.y0 + ly1, bz, c, flags)

    def point(self, lx, ly, lz):
        x, z = self.world(lx, lz)
        return x, self.y0 + ly, z

    def kit(self, piece, lx, ly, lz, c=None, s=(1, 1, 1), drot=0.0, flags=0):
        x, y, z = self.point(lx, ly, lz)
        kit(piece, x, y, z, self.rot() + drot, s, c, flags)

    def sign(self, text, lx, ly, w, h, c):
        x, y, z = self.point(lx, ly, -0.62)
        nx, nz = self.normal()
        signs.append((text, x, y, z, w, h, nx, nz, c))


# ------------------------------------------------------------------ bâtiments
GH, FH = 12.0, 10.0  # rez-de-chaussée, étages


def windows_row(F, W, y, trim, lit_chance, shutters=None, lz=0.0, side=None, D=0.0):
    n = max(1, int((W - 4) // 6))
    step = (W - 4) / n
    for i in range(n):
        cx = -W / 2 + 2 + step * (i + 0.5)
        g = GLASS_LIT if rnd.random() < lit_chance else GLASS
        if side is None:
            F.box(cx - 1.5, y, -0.2, cx + 1.5, y + 4.6, 0.2, g, GLASSY)
            with replaced():
                F.box(cx - 2.0, y - 0.5, -0.8, cx + 2.0, y, 0.1, trim)
                F.box(cx - 1.9, y + 4.6, -0.4, cx + 1.9, y + 5.2, 0.1, trim)
            F.box(cx - 0.2, y, -0.3, cx + 0.2, y + 4.6, 0.0, trim)
            # Encadrement mouluré (appui sur consoles, linteau, fronton ou arc) ; avec les volets,
            # l'encadrement simple, plus étroit, laisse la place aux volets.
            style = F.win_style if shutters is None else "WinFrame"
            F.kit(style, cx, y, 0.0, trim)
            if style == "WinFrameArch":
                F.kit("ArchGlass", cx, y + 4.6, 0.0, g, flags=GLASSY)
            if shutters is not None:
                F.box(cx - 2.7, y, -0.4, cx - 1.6, y + 4.6, 0.0, shutters)
                F.box(cx + 1.6, y, -0.4, cx + 2.7, y + 4.6, 0.0, shutters)
        else:
            # fenêtres sur un flanc : n le long de la profondeur
            pass


def side_windows(F, W, D, floors, trim, sd, lit):
    """Fenêtres sur le flanc gauche (sd=-1) ou droit (sd=1)."""
    n = max(1, int((D - 4) // 7))
    step = (D - 4) / n
    x = sd * W / 2
    for f in range(floors):
        y = 2.2 if f == 0 else GH + (f - 1) * FH + 2.2
        if f == 0:
            continue
        for i in range(n):
            cz = 2 + step * (i + 0.5)
            g = GLASS_LIT if rnd.random() < lit else GLASS
            F.box(x - 0.2, y, cz - 1.5, x + 0.2, y + 4.6, cz + 1.5, g, GLASSY)
            with replaced():
                F.box(x - 0.1 if sd < 0 else x - 0.1, y - 0.5, cz - 2, x + sd * 0.8, y, cz + 2, trim)
                F.box(x, y + 4.6, cz - 1.9, x + sd * 0.4, y + 5.2, cz + 1.9, trim)
            F.kit("WinFrame", x, y, cz, trim, drot=-sd * math.pi / 2)


def awning(F, x0, x1, c, y=8.0):
    n = max(1, int(round((x1 - x0) / 2)))
    w = (x1 - x0) / n
    m = kit_meta("Awning")
    for i in range(n):
        a = x0 + i * w
        cc = c if i % 2 == 0 else WHITE
        with replaced():
            F.box(a, y + 0.6, -1.3, a + w, y + 1.2, 0.0, cc)
            F.box(a, y, -2.5, a + w, y + 0.6, -1.3, cc)
            F.box(a, y - 0.8, -2.6, a + w, y, -2.2, cc)
        # Auvent bombé à lambrequin festonné, une bande par couleur ; 2.4 de profondeur (sur un
        # trottoir de 5) : la bande le long de la bordure reste libre pour les lampadaires et les bacs
        F.kit("Awning", a + w / 2, y - 1.4, 0.0, cc, (w / m["size"][0], 1, 0.6), flags=NOCOLLIDE)


def roof_stuff(F, W, D, H, trim, kind):
    top = H + 1.0
    # Clim, réservoir d'eau, édicule, antenne : selon la place disponible
    for i in range(rnd.randint(1, 3)):
        ax = rnd.uniform(-W / 2 + 3, W / 2 - 6)
        az = rnd.uniform(3, D - 6)
        with replaced():
            F.box(ax, top, az, ax + 3, top + 2, az + 2.4, col(200, 204, 210))
            F.box(ax + 0.4, top + 2, az + 0.4, ax + 2.6, top + 2.2, az + 2.0, DARK)
        F.kit("ACUnit", ax + 1.5, top, az + 1.2, col(214, 218, 224), (1, 1.05, 1.5), drot=math.pi / 2 * krnd.randint(0, 3))
    if W >= 20 and rnd.random() < 0.6:
        tx, tz = W / 2 - 7, D - 7
        with replaced():
            for lx in (tx, tx + 3.4):
                for lz in (tz, tz + 3.4):
                    F.box(lx, top, lz, lx + 0.6, top + 3, lz + 0.6, DARK)
            F.box(tx - 0.3, top + 3, tz - 0.3, tx + 4.3, top + 7, tz + 4.3, WOOD)
            F.box(tx - 0.5, top + 7, tz - 0.5, tx + 4.5, top + 7.6, tz + 4.5, col(120, 80, 50))
        F.kit("WaterTower", tx + 2, top, tz + 2, WOOD, (0.95, 0.95, 0.95), krnd.uniform(0, 6))
    if rnd.random() < 0.5:
        F.box(-W / 2 + 2, top, D - 6, -W / 2 + 6, top + 4, D - 2, trim)
        F.box(-W / 2 + 3, top, D - 6.2, -W / 2 + 5, top + 3, D - 5.9, DARK)
    if rnd.random() < 0.4:
        ax = rnd.uniform(-W / 2 + 2, W / 2 - 2)
        F.box(ax, top, D / 2, ax + 0.3, top + 7, D / 2 + 0.3, METAL)
        F.box(ax - 0.8, top + 5, D / 2, ax + 1.1, top + 5.3, D / 2 + 0.3, METAL)


def pizza_sign(F, H):
    # Grande part de pizza sur le toit, pointe en bas, tournée vers la rue
    base = H + 2
    rows = 7
    for i in range(rows):
        w = 1.6 + i * 1.4
        y = base + i * 1.2
        F.box(-w / 2, y, -0.4, w / 2, y + 1.2, 0.6, PIZZA_CHEESE)
    F.box(-(1.6 + rows * 1.4) / 2, base + rows * 1.2, -0.6, (1.6 + rows * 1.4) / 2, base + rows * 1.2 + 1.6, 0.8, PIZZA_CRUST)
    for (px, py) in ((-2.5, 5.2), (2.2, 6.4), (0, 2.6), (-0.8, 7.6), (3.4, 8.2)):
        F.box(px - 0.7, base + py, -0.7, px + 0.7, base + py + 1.2, -0.3, PEPPERONI)
    F.box(-0.3, H + 1, 0, 0.3, base, 0.4, DARK)


def fire_escape(F, W, D, floors, sd):
    x = sd * W / 2
    for f in range(1, floors):
        y = GH + (f - 1) * FH
        z0, z1 = D * 0.25, D * 0.75
        F.box(x, y - 0.4, z0, x + sd * 2.6, y, z1, BLACK, NOCOLLIDE)
        F.box(x + sd * 2.4, y, z0, x + sd * 2.6, y + 2.2, z1, BLACK, NOCOLLIDE)
        F.box(x + sd * 2.4, y + 2, z0, x + sd * 2.6, y + 2.2, z1, BLACK, NOCOLLIDE)
        # volée de marches vers l'étage du dessous (en escalier de blocs)
        steps = 6
        for k in range(steps):
            zz = z0 + 0.4 + k * (z1 - z0 - 0.8) / steps
            yy = y - 0.4 - (k + 1) * (FH - 0.4) / (steps + 1)
            if f == 1 and yy < 2.5:
                break
            F.box(x + sd * 0.3, yy, zz, x + sd * 2.2, yy + 0.4, zz + 1.2, BLACK, NOCOLLIDE)


def gable_roof(F, W, D, H, c):
    # Toit à deux pentes en gradins (faîte le long de x)
    k = 0
    while True:
        inset = k * 1.6
        if D - 2 * inset < 2:
            break
        F.box(-W / 2 - 0.6, H + k * 1.2, inset - 0.6, W / 2 + 0.6, H + (k + 1) * 1.2, D - inset + 0.6, c if k % 2 == 0 else c)
        k += 1
        if k > 6:
            break


def tile_edge(F, piece, length, lx, ly, lz, drot, c, along="x", flags=NOCOLLIDE):
    """Pièces de 4 studs (corniche, bandeau) en file sur une longueur, centrée en (lx, lz) :
    le long de x local (façade) ou de z local (flanc)."""
    unit = kit_meta(piece)["size"][0]
    n = max(1, int(round(length / unit)))
    step = length / n
    for i in range(n):
        o = -length / 2 + step * (i + 0.5)
        if along == "x":
            F.kit(piece, lx + o, ly, lz, c, (step / unit, 1, 1), drot, flags)
        else:
            F.kit(piece, lx, ly, lz + o, c, (step / unit, 1, 1), drot, flags)


def band_ring(F, W, D, y, trim):
    """Bandeau d'étage arrondi sur la façade et les deux flancs."""
    F.kit("Band", 0, y, 0.0, trim, ((W + 0.8) / 4, 1, 1), 0.0, NOCOLLIDE | NOSHADOW)
    for sd in (-1, 1):
        F.kit("Band", sd * W / 2, y, D / 2, trim, ((D + 0.8) / 4, 1, 1), -sd * math.pi / 2, NOCOLLIDE | NOSHADOW)


def cornice_ring(F, W, D, y, trim):
    """Corniche moulurée à denticules en haut de la façade et des flancs."""
    tile_edge(F, "Cornice", W + 1.0, 0, y, 0.0, 0.0, trim)
    for sd in (-1, 1):
        tile_edge(F, "Cornice", D + 1.0, sd * W / 2, y, D / 2, -sd * math.pi / 2, trim, "z")


def pitched_roof(F, W, D, y, roof, c, trim, body):
    """Toit en pente sur un immeuble de boutiques : mansardé à lucarnes ou à quatre pans."""
    if roof == "mansard":
        sx, sz = (W + 1.0) / 10, (D + 1.0) / 10
        F.kit("RoofMansard", 0, y, D / 2, c, (sx, 1.15, sz))
        n = max(1, int(W // 9))
        for i in range(n):
            x = -W / 2 + W * (i + 0.5) / n
            F.kit("Dormer", x, y + 0.9, 0.9, trim)
            F.box(x - 1.15, y + 1.35, -0.25, x + 1.15, y + 3.1, 0.1, GLASS_LIT if krnd.random() < 0.3 else GLASS, GLASSY | KITONLY)
        F.kit("Chimney", W / 2 - 3, y + 4.0, D * 0.65, col(170, 90, 70), (0.9, 0.6, 0.9))
    else:
        h = min(W, D) * 0.3
        F.kit("RoofHip", 0, y, D / 2, c, ((W + 1.4) / 10, h / 4, (D + 1.4) / 10))
        F.kit("Chimney", -W / 4, y + h * 0.35, D * 0.4, col(170, 90, 70), (0.9, 0.7, 0.9))


def building(ox, oz, facing, W, D, floors, palette_i, kind="shop", name=None, corner=(False, False)):
    F = Frame(ox, oz, facing)
    body, trim = BODIES[palette_i % len(BODIES)]
    H = GH + FH * (floors - 1)
    F.box(-W / 2, 0, 0, W / 2, H, D, body)
    # Socle, pilastres d'angle, bandeaux d'étage, corniche, acrotère
    F.box(-W / 2 - 0.2, 0, -0.2, W / 2 + 0.2, 0.9, D + 0.2, col(130, 132, 144))
    for sx in (-1, 1):
        for lz in (-0.3, D - 1.3):
            F.box(sx * W / 2 - (1.3 if sx > 0 else -0.3) - (0 if sx > 0 else 1.6), 0.9, lz, sx * W / 2 + (0.3 if sx > 0 else -1.3) - (0 if sx > 0 else 0), H, lz + 1.6, trim)
    # Style de façade propre à l'immeuble (tiré dans krnd : le plan ne bouge pas)
    F.win_style = krnd.choice(["WinFrame", "WinFrame", "WinFramePed", "WinFrameArch"])
    for f in range(1, floors):
        y = GH + (f - 1) * FH
        with replaced():
            F.box(-W / 2 - 0.35, y - 0.4, -0.35, W / 2 + 0.35, y + 0.4, D + 0.35, trim)
        band_ring(F, W, D, y - 0.375, trim)
    roof_c = col(190, 80, 60) if palette_i % 2 == 0 else col(90, 100, 130)
    if kind == "house":
        F.box(-W / 2 - 0.5, H, -0.5, W / 2 + 0.5, H + 0.8, D + 0.5, trim)
        with replaced():
            gable_roof(F, W, D, H + 0.8, roof_c)
            F.box(W / 4, H + 2, D * 0.6, W / 4 + 2.4, H + 9, D * 0.6 + 2.4, col(170, 90, 70))
        # Toit à deux pans lisses, pignons, cheminée
        rh = D * 0.42
        F.kit("RoofGable", 0, H + 0.8, D / 2, roof_c, ((W + 1.6) / 10, rh / 4.3, (D + 1.6) / 10.0))
        for sx in (-1, 1):
            F.kit("GableWall", sx * (W / 2 - 0.2), H + 0.8, D / 2, body, (1, rh / 4, D / 10.0))
        F.kit("Chimney", W / 4 + 1.2, H + 0.8 + rh * 0.35, D * 0.6 + 1.2, col(170, 90, 70))
    else:
        roof = krnd.choice(["flat", "flat", "mansard", "hip"]) if W >= 16 else "flat"
        F.box(-W / 2 - 0.5, H, -0.5, W / 2 + 0.5, H + 0.8, D + 0.5, trim)
        cornice_ring(F, W, D, H - 0.65, trim)
        if roof == "flat":
            F.box(-W / 2 + 0.8, H + 0.8, 0.8, W / 2 - 0.8, H + 1.0, D - 0.8, ROOF)
            for (a, b, c_, d) in ((-W / 2, -0.5, W / 2, 0.3), (-W / 2, D - 0.3, W / 2, D + 0.5)):
                F.box(a - 0.5, H + 0.8, b, c_ + 0.5, H + 2.0, d, trim)
            for sx in (-1, 1):
                F.box(sx * W / 2 - 0.3, H + 0.8, 0, sx * W / 2 + 0.5 * sx, H + 2.0, D, trim)
            roof_stuff(F, W, D, H, trim, kind)
        else:
            with replaced():
                F.box(-W / 2 + 0.8, H + 0.8, 0.8, W / 2 - 0.8, H + 1.0, D - 0.8, ROOF)
                for (a, b, c_, d) in ((-W / 2, -0.5, W / 2, 0.3), (-W / 2, D - 0.3, W / 2, D + 0.5)):
                    F.box(a - 0.5, H + 0.8, b, c_ + 0.5, H + 2.0, d, trim)
                for sx in (-1, 1):
                    F.box(sx * W / 2 - 0.3, H + 0.8, 0, sx * W / 2 + 0.5 * sx, H + 2.0, D, trim)
                roof_stuff(F, W, D, H, trim, kind)
            pitched_roof(F, W, D, H + 0.8, roof, roof_c, trim, body)
    # Rez-de-chaussée : vitrine, porte, auvent rayé, enseigne
    door_x = W / 2 - 4.5 if rnd.random() < 0.5 else -W / 2 + 4.5
    win_x0 = -W / 2 + 2.2 if door_x > 0 else -W / 2 + 7.5
    win_x1 = W / 2 - 7.5 if door_x > 0 else W / 2 - 2.2
    F.box(win_x0, 1.4, -0.25, win_x1, 7.4, 0.2, GLASS_LIT if rnd.random() < 0.5 else GLASS, GLASSY)
    F.box(win_x0 - 0.4, 0.9, -0.7, win_x1 + 0.4, 1.4, 0.1, trim)
    F.box(win_x0 - 0.4, 7.4, -0.5, win_x1 + 0.4, 7.9, 0.1, trim)
    for k in range(1, int((win_x1 - win_x0) // 5) + 1):
        mx = win_x0 + k * (win_x1 - win_x0) / (int((win_x1 - win_x0) // 5) + 1)
        F.box(mx - 0.2, 1.4, -0.35, mx + 0.2, 7.4, 0.0, trim)
    dc = DOORS[rnd.randrange(len(DOORS))]
    F.box(door_x - 1.7, 0.9, -0.3, door_x + 1.7, 7.6, 0.2, dc)
    F.box(door_x - 1.2, 3.8, -0.4, door_x + 1.2, 6.8, 0.0, GLASS, GLASSY)
    F.box(door_x + 0.9, 3.4, -0.5, door_x + 1.3, 3.8, -0.3, col(255, 210, 80))
    with replaced():
        F.box(door_x - 2.2, 7.6, -0.6, door_x + 2.2, 8.2, 0.1, trim)
        F.box(door_x - 2.4, 0.0, -1.6, door_x + 2.4, 0.9, 0.0, col(180, 180, 188))
    # Porte encadrée de colonnettes sous un entablement, perron de trois marches
    F.kit("DoorFrame", door_x, 0.9, 0.0, trim, flags=NOCOLLIDE)
    F.kit("Stoop", door_x, 0.0, 0.0, col(196, 190, 176), (0.85, 1, 0.65))
    aw = AWNINGS[rnd.randrange(len(AWNINGS))]
    awning(F, -W / 2 + 1, W / 2 - 1, aw)
    sign_c = col(40, 44, 58)
    sw = min(W - 4, max(10, len(name or "") * 1.4 + 3))
    F.box(-sw / 2, 9.7, -0.6, sw / 2, 11.5, 0.0, sign_c)
    if name:
        F.sign(name, 0, 10.6, sw - 0.4, 1.7, aw)
    # Étages : fenêtres, volets, balcon
    shutters = SHUTTERS[rnd.randrange(len(SHUTTERS))] if rnd.random() < 0.35 else None
    for f in range(1, floors):
        y = GH + (f - 1) * FH + 2.2
        windows_row(F, W, y, trim, 0.25, shutters)
        if f == 1 and rnd.random() < 0.4:
            bw = W * 0.28
            with replaced():
                F.box(-bw, y - 0.7, -2.6, bw, y - 0.1, 0.0, trim)
                F.box(-bw, y + 1.5, -2.6, bw, y + 1.9, -2.2, trim)
                nb = int(bw * 2 // 1.5)
                for i in range(nb + 1):
                    bx_ = -bw + i * (2 * bw / nb)
                    F.box(bx_ - 0.15, y - 0.1, -2.6, bx_ + 0.15, y + 1.5, -2.3, trim)
            # Balcon : dalle moulurée sur consoles, garde-corps à balustres (3 côtés)
            tile_edge(F, "BalconySlab", 2 * bw, 0, y - 0.7, 0.0, 0.0, trim, flags=0)
            tile_edge(F, "Balustrade", 2 * bw, 0, y - 0.15, -2.3, 0.0, trim)
            for sd in (-1, 1):
                tile_edge(F, "Balustrade", 2.2, sd * (bw - 0.2), y - 0.15, -1.2, -sd * math.pi / 2, trim, "z")
    # Flancs exposés (angle de rue)
    if corner[0]:
        side_windows(F, W, D, floors, trim, -1, 0.25)
    if corner[1]:
        side_windows(F, W, D, floors, trim, 1, 0.25)
    if floors >= 3 and rnd.random() < 0.35:
        sd = 1 if corner[1] or not corner[0] else -1
        fire_escape(F, W, D, floors, sd)
    if kind == "pizza":
        pizza_sign(F, H)
    # Clims sur la façade (comme sur la référence)
    if floors >= 3 and rnd.random() < 0.5:
        for f in range(1, floors):
            if rnd.random() < 0.6:
                y = GH + (f - 1) * FH + 1.0
                ax = rnd.choice([-W / 2 + 2.5, W / 2 - 5.5])
                with replaced():
                    F.box(ax, y, -1.6, ax + 3, y + 2, 0, col(214, 218, 224))
                    F.box(ax + 0.4, y + 0.4, -1.7, ax + 2.6, y + 1.6, -1.5, DARK)
                F.kit("ACUnit", ax + 1.5, y, -0.8, col(214, 218, 224), flags=NOCOLLIDE)
    return H


# ------------------------------------------------------------------ plan de la ville
PX = 340
Z_FRONT = -60       # devant de la ville (vers la zone de lancer)
CORNICHE = (-74, -60)  # rue du front de ville (circuit), entre la ville et la zone de lancer
Z_BACK = 106        # derrière : entrée des circuits
BLVD = (74, 90)     # boulevard le long des circuits
MID = (6, 20)       # rue du milieu
CROSS_X = [-232, -116, 0, 116, 232]
CROSS_HALF = 7
LAUNCH_MAX_Z = -74  # haut de la zone de lancer
ROW_A = (20, 74)
ROW_B = (Z_FRONT, 6)
COLS = []
edges = [-PX] + [x for c in CROSS_X for x in (c - CROSS_HALF, c + CROSS_HALF)] + [PX]
for i in range(0, len(edges), 2):
    COLS.append((edges[i], edges[i + 1]))
# COLS : 6 colonnes de pâtés de maisons

RESERVED_A = {0: "garage", 1: "immeubles", 2: "portail", 4: "marche"}


def road(x0, z0, x1, z1, along):
    box(x0, 0, z0, x1, 0.4, z1, ASPHALT)
    paved.append((min(x0, x1), min(z0, z1), max(x0, x1), max(z0, z1)))
    # pointillés au centre (en dehors des carrefours)
    if along == "x":
        zc = (z0 + z1) / 2
        x = x0 + 4
        while x < x1 - 4:
            if all(abs(x - c) > CROSS_HALF + 6 for c in CROSS_X):
                box(x - 2, 0.4, zc - 0.25, x + 2, 0.46, zc + 0.25, LINE, NOCOLLIDE | NOSHADOW)
                if krnd.random() < 0.09:
                    kit("Manhole", x + 4.5, 0.4, zc + krnd.choice([-3.5, 3.5]), krnd.uniform(0, 3), (1, 1, 1), col(92, 94, 104), NOCOLLIDE | NOSHADOW)
            x += 9
    else:
        xc = (x0 + x1) / 2
        z = z0 + 4
        while z < z1 - 4:
            box(xc - 0.25, 0.4, z - 2, xc + 0.25, 0.46, z + 2, LINE, NOCOLLIDE | NOSHADOW)
            if krnd.random() < 0.12:
                kit("Manhole", xc + krnd.choice([-3.2, 3.2]), 0.4, z + 4.5, krnd.uniform(0, 3), (1, 1, 1), col(92, 94, 104), NOCOLLIDE | NOSHADOW)
            z += 9


def crosswalk_x(xc, z, half):
    # passage piéton sur une rue verticale (le long de z), bandes parallèles à z
    for k in range(-2, 3):
        x = xc + k * 2.6
        box(x - 0.7, 0.4, z - 2, x + 0.7, 0.46, z + 2, LINE, NOCOLLIDE | NOSHADOW)


def crosswalk_z(x, zc):
    for k in range(-2, 3):
        z = zc + k * 2.6
        box(x - 2, 0.4, z - 0.7, x + 2, 0.46, z + 0.7, LINE, NOCOLLIDE | NOSHADOW)


def lot(x0, z0, x1, z1, top=SIDEWALK):
    box(x0, 0, z0, x1, 1.0, z1, top)
    paved.append((x0, z0, x1, z1))
    # bordure claire sur le pourtour (avec le kit : bordure arrondie qui dépasse du trottoir)
    with replaced():
        box(x0, 1.0, z0, x1, 1.08, z0 + 0.8, CURB, NOCOLLIDE | NOSHADOW)
        box(x0, 1.0, z1 - 0.8, x1, 1.08, z1, CURB, NOCOLLIDE | NOSHADOW)
        box(x0, 1.0, z0 + 0.8, x0 + 0.8, 1.08, z1 - 0.8, CURB, NOCOLLIDE | NOSHADOW)
        box(x1 - 0.8, 1.0, z0 + 0.8, x1, 1.08, z1 - 0.8, CURB, NOCOLLIDE | NOSHADOW)
    L = kit_meta("Curb")["size"][0]
    cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
    for (x, z, rot, length) in ((cx, z0 - 0.05, 0.0, x1 - x0), (cx, z1 + 0.05, math.pi, x1 - x0),
                                (x0 - 0.05, cz, math.pi / 2, z1 - z0), (x1 + 0.05, cz, -math.pi / 2, z1 - z0)):
        ca, sa = math.cos(rot), math.sin(rot)
        # l'origine de la pièce est 0.1 en retrait de sa face avant
        kit("Curb", x + 0.1 * sa, 0.0, z + 0.1 * ca, rot, (length / L, 1, 1), CURB)


def planter(x, z, k):
    """Jardinière longue le long de la bordure : rebord en pierre, terre, deux buissons taillés et
    des fleurs (sans rnd ni krnd en plus : le tirage du reste de la ville ne change pas)."""
    box(x - 2.0, 1.0, z - 0.85, x + 2.0, 1.7, z + 0.85, col(232, 226, 212))
    box(x - 1.75, 1.7, z - 0.6, x + 1.75, 1.78, z + 0.6, DIRT, NOCOLLIDE | NOSHADOW)
    for i, dx in enumerate((-0.95, 0.95)):
        kit("BushB", x + dx, 1.7, z, (k * 1.7 + i * 2.1) % 6.28, (0.5, 0.75, 0.38), BUSH_GREENS[(k + i) % len(BUSH_GREENS)], NOCOLLIDE)
    for i, dx in enumerate((-1.5, 0.0, 1.5)):
        fc = FLOWER_COLORS[(k + i * 2) % len(FLOWER_COLORS)]
        kit("FlowerHeads", x + dx, 1.6, z + (0.35 if i % 2 else -0.35), 0.0, (0.3, 0.7, 0.28), fc, NOCOLLIDE | NOSHADOW)


def street_furniture(x0, z0, x1, z1, sides, shops=False, skip=None):
    """Lampadaires, arbres en fosse (ou bacs à fleurs), bancs, poubelles, bouches d'incendie.
    sides : côtés bordés par une rue ('-z', '+z', '-x', '+x'). shops : le trottoir longe des
    boutiques à auvent ; pas d'arbre dessous, lampadaires et bacs contre la bordure.
    skip : (xa, xb) sans mobilier (les tirages aléatoires sont faits quand même)."""
    for sd in sides:
        if sd in ("-z", "+z"):
            edge = 1.0 if shops else 2.2
            z = z0 + edge if sd == "-z" else z1 - edge
            zp = z0 + 1.3 if sd == "-z" else z1 - 1.3
            rot = -math.pi / 2 if sd == "-z" else math.pi / 2
            x = x0 + 8
            k = 0
            while x < x1 - 6:
                if skip and skip[0] < x < skip[1]:
                    if k % 2 == 1:
                        for _ in range(3):
                            krnd.uniform(0, 6)
                        rnd.uniform(0, 6), rnd.choice([None, None, "orange", "pink"])
                elif k % 2 == 0:
                    prop("lamp", x, 1.0, z, rot)
                    # grille d'évacuation dans le caniveau, au pied du lampadaire
                    kit("Drain", x + 3, 0.4, (z0 - 0.75) if sd == "-z" else (z1 + 0.75), 0.0, (1, 1, 1), col(80, 82, 92), NOCOLLIDE | NOSHADOW)
                elif shops:
                    for a in (0.6, 2.4, 4.3):  # mêmes tirages krnd qu'avant (touffes au pied du bac)
                        kit("GrassTuft", x + 2.2 * math.cos(a), 1.0, zp + 0.5 * math.sin(a), krnd.uniform(0, 6), (0.6, 0.7, 0.6), GRASS, NOCOLLIDE | NOSHADOW)
                    rnd.uniform(0, 6), rnd.choice([None, None, "orange", "pink"])  # tirages de l'ancien arbre
                    planter(x, zp, int(abs(x) + abs(z)))
                else:
                    box(x - 1.6, 1.0, z - 1.6, x + 1.6, 1.25, z + 1.6, DIRT, NOCOLLIDE)
                    # fosse d'arbre : touffes d'herbe autour du tronc
                    for a in (0.6, 2.4, 4.3):
                        kit("GrassTuft", x + 1.1 * math.cos(a), 1.25, z + 1.1 * math.sin(a), krnd.uniform(0, 6), (1.2, 1.0, 1.2), GRASS, NOCOLLIDE | NOSHADOW)
                    prop("tree", x, 1.25, z, rnd.uniform(0, 6), 0.75, rnd.choice([None, None, "orange", "pink"]))
                x += 17
                k += 1
            if rnd.random() < 0.6:
                hx = x0 + 3.5 if rnd.random() < 0.5 else x1 - 3.5
                with replaced():
                    box(hx - 0.5, 1.0, z - 0.5, hx + 0.5, 2.4, z + 0.5, RED)
                    box(hx - 0.8, 1.9, z - 0.2, hx + 0.8, 2.2, z + 0.2, RED)
                kit("Hydrant", hx, 1.0, z, rot, (1, 1, 1), RED)
        else:
            edge = 1.0 if shops else 2.2
            x = x0 + edge if sd == "-x" else x1 - edge
            rot = 0.0 if sd == "-x" else math.pi
            z = z0 + 8
            k = 0
            while z < z1 - 6:
                if k % 2 == 0:
                    prop("lamp", x, 1.0, z, rot)
                else:
                    prop("bin", x, 1.0, z, rot)
                z += 17
                k += 1


def fill_row(x0, x1, front_z, facing, depth, start_palette, names, corners=True, kinds=None):
    """Bâtiments mitoyens le long d'un trottoir, de x0 à x1, façade sur front_z."""
    widths = []
    rest = x1 - x0
    while rest > 0:
        w = rnd.choice([18, 20, 22, 24, 26])
        if rest - w < 14:
            w = rest
        widths.append(w)
        rest -= w
    x = x0
    out = []
    for i, w in enumerate(widths):
        cx = x + w / 2
        floors = rnd.choice([2, 3, 3, 4, 4])
        kind = "shop"
        if kinds and i < len(kinds) and kinds[i]:
            kind = kinds[i]
        elif rnd.random() < 0.18 and floors <= 3:
            kind = "house"
        name = names.pop(0) if names else None
        if name == "PIZZA":
            kind = "pizza"
        corner = (corners and i == 0, corners and i == len(widths) - 1)
        if facing == "-z":
            building(cx, front_z, "-z", w - 0.4, depth, floors, start_palette + i, kind, name, corner)
        else:
            # façade vers +z : le côté gauche local est vers +x
            building(cx, front_z, "+z", w - 0.4, depth, floors, start_palette + i, kind, name, (corner[1], corner[0]))
        out.append((cx, w))
        x += w
    return out


FLOWER_COLORS = [col(255, 120, 160), col(255, 214, 90), col(250, 250, 250), col(190, 140, 255), col(255, 140, 70), col(240, 70, 80)]
BUSH_GREENS = [col(70, 150, 60), col(86, 170, 70), col(60, 135, 75), col(100, 175, 60)]


def flower_bed(x, y, z, s=1.0):
    kit("FlowerLeaves", x, y, z, krnd.uniform(0, 6), (s, s, s), col(80, 160, 70), NOCOLLIDE | NOSHADOW)
    kit("FlowerHeads", x, y, z, 0.0 if False else krnd.uniform(0, 6), (s, s, s), krnd.choice(FLOWER_COLORS), NOCOLLIDE | NOSHADOW)


def bush(x, y, z, s=1.0):
    kit(krnd.choice(["BushA", "BushB"]), x, y - 0.15, z, krnd.uniform(0, 6), (s, s * krnd.uniform(0.85, 1.1), s), krnd.choice(BUSH_GREENS), NOCOLLIDE)


def mound(x, y, z, sx, sz, h, rot=0.0):
    piece = "MoundA" if sx > 12 else "MoundB"
    m = kit_meta(piece)["size"]
    kit(piece, x, y, z, rot, (sx / m[0], h / (m[1] - 0.3), sz / m[2]), krnd.choice([GRASS, GRASS_L]))


def courtyard(x0, z0, x1, z1):
    box(x0, 1.0, z0, x1, 1.4, z1, GRASS)
    with replaced():
        for _ in range(int((x1 - x0) * (z1 - z0) / 140)):
            x = rnd.uniform(x0 + 2, x1 - 2)
            z = rnd.uniform(z0 + 2, z1 - 2)
            box(x - 1, 1.4, z - 1, x + 1, 1.45, z + 1, GRASS_L, NOCOLLIDE | NOSHADOW)
    n = max(1, int((x1 - x0) // 22))
    # Relief doux entre les arbres, massifs de buissons et de fleurs le long des bords
    sp = (x1 - x0) / n
    zc = (z0 + z1) / 2
    for i in range(1, n):
        mound(x0 + i * sp + krnd.uniform(-2, 2), 1.4, zc, min(sp - 6, 16), z1 - z0 - 3, krnd.uniform(1.0, 1.8))
    x = x0 + 3
    while x < x1 - 3:
        for zz in (z0 + 1.6, z1 - 1.6):
            if krnd.random() < 0.55:
                bush(x, 1.4, zz, krnd.uniform(0.7, 1.05))
            elif krnd.random() < 0.5:
                flower_bed(x, 1.4, zz, krnd.uniform(0.8, 1.1))
        x += krnd.uniform(4, 7)
    for _ in range(int((x1 - x0) / 8)):
        kit("GrassTuft", krnd.uniform(x0 + 2, x1 - 2), 1.4, krnd.uniform(z0 + 2, z1 - 2), krnd.uniform(0, 6), (1.3, 1.0, 1.3), GRASS_D, NOCOLLIDE | NOSHADOW)
    for i in range(n):
        x = x0 + (i + 0.5) * (x1 - x0) / n
        prop("tree", x + rnd.uniform(-3, 3), 1.4, (z0 + z1) / 2 + rnd.uniform(-2, 2), rnd.uniform(0, 6), rnd.uniform(0.8, 1.1), rnd.choice([None, None, "orange", "pink"]))


def forecourt(x0, z0, x1, z1):
    """Parvis d'un bâtiment de jeu : dalles en damier, bordure, deux bacs fleuris à l'entrée."""
    t = 6.0
    nx, nz = int((x1 - x0) // t), int((z1 - z0) // t)
    ox, oz = x0 + ((x1 - x0) - nx * t) / 2, z0 + ((z1 - z0) - nz * t) / 2
    for i in range(nx):
        for k in range(nz):
            if (i + k) % 2 == 0:
                box(ox + i * t, 1.0, oz + k * t, ox + (i + 1) * t, 1.05, oz + (k + 1) * t, SIDEWALK_D, NOCOLLIDE | NOSHADOW)
    for sx in (x0 + 1.5, x1 - 4.5):
        box(sx, 1.0, z0 + 1, sx + 3, 2.2, z0 + 7, STONE)
        box(sx + 0.4, 2.2, z0 + 1.4, sx + 2.6, 2.5, z0 + 6.6, GRASS)
        for k in range(3):
            prop("flowers", sx + 1.5, 2.5, z0 + 2.5 + k * 1.6, 0)


def fountain(cx, cz, y):
    # Fontaine à trois vasques, comme au centre de la référence
    box(cx - 9, y, cz - 9, cx + 9, y + 1.8, cz + 9, STONE)
    box(cx - 8, y + 1.8, cz - 8, cx + 8, y + 1.9, cz + 8, STONE_D)
    box(cx - 7.6, y + 1.0, cz - 7.6, cx + 7.6, y + 1.95, cz + 7.6, WATER, GLASSY | NOCOLLIDE)
    for sx in (-1, 1):
        box(cx + sx * 8.4 - 0.6, y + 1.8, cz - 8.4, cx + sx * 8.4 + 0.6, y + 2.6, cz + 8.4, STONE)
        box(cx - 8.4, y + 1.8, cz + sx * 8.4 - 0.6, cx + 8.4, y + 2.6, cz + sx * 8.4 + 0.6, STONE)
    box(cx - 1.6, y + 1.9, cz - 1.6, cx + 1.6, y + 6, cz + 1.6, STONE)
    box(cx - 4.5, y + 6, cz - 4.5, cx + 4.5, y + 6.8, cz + 4.5, STONE)
    box(cx - 4, y + 6.8, cz - 4, cx + 4, y + 7.0, cz + 4, WATER, GLASSY | NOCOLLIDE)
    box(cx - 0.9, y + 7, cz - 0.9, cx + 0.9, y + 9.4, cz + 0.9, STONE)
    box(cx - 2.2, y + 9.4, cz - 2.2, cx + 2.2, y + 10, cz + 2.2, STONE)
    box(cx - 0.5, y + 10, cz - 0.5, cx + 0.5, y + 11.4, cz + 0.5, col(255, 214, 90))
    # Jets et rideaux d'eau
    for (dx, dz) in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        box(cx + dx * 4.4 - 0.3, y + 2.2, cz + dz * 4.4 - 0.3, cx + dx * 4.4 + 0.3, y + 6.8, cz + dz * 4.4 + 0.3, JET, NEON | NOCOLLIDE | NOSHADOW)
        box(cx + dx * 2.1 - 0.3, y + 7.4, cz + dz * 2.1 - 0.3, cx + dx * 2.1 + 0.3, y + 9.4, cz + dz * 2.1 + 0.3, JET, NEON | NOCOLLIDE | NOSHADOW)
    box(cx - 0.4, y + 11.4, cz - 0.4, cx + 0.4, y + 13.2, cz + 0.4, JET, NEON | NOCOLLIDE | NOSHADOW)


def park(x0, z0, x1, z1):
    """Parc central : bordure, pelouse à carrés clairs, allées en croix, fontaine, bancs, arbres."""
    lot(x0, z0, x1, z1)
    m = 5
    px0, pz0, px1, pz1 = x0 + m, z0 + m, x1 - m, z1 - m
    cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
    # muret de pierre en anneau autour de la pelouse
    box(px0, 1.0, pz0, px1, 2.0, pz0 + 0.8, STONE_D)
    box(px0, 1.0, pz1 - 0.8, px1, 2.0, pz1, STONE_D)
    box(px0, 1.0, pz0 + 0.8, px0 + 0.8, 2.0, pz1 - 0.8, STONE_D)
    box(px1 - 0.8, 1.0, pz0 + 0.8, px1, 2.0, pz1 - 0.8, STONE_D)
    box(px0 + 0.8, 1.0, pz0 + 0.8, px1 - 0.8, 1.6, pz1 - 0.8, GRASS)
    with replaced():
        for _ in range(46):
            x = rnd.uniform(px0 + 2, px1 - 2)
            z = rnd.uniform(pz0 + 2, pz1 - 2)
            if abs(x - cx) > 5 and abs(z - cz) > 5 and math.hypot(x - cx, z - cz) > 18:
                s = rnd.choice([1.0, 1.0, 1.5])
                box(x - s, 1.6, z - s, x + s, 1.65, z + s, GRASS_L, NOCOLLIDE | NOSHADOW)
    # Pelouses vallonnées : une butte au fond de chaque carré, haie taillée contre le muret
    for (qx, qz) in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        mx = cx + qx * ((px1 - px0) / 2 - 13)
        mz = cz + qz * ((pz1 - pz0) / 2 - 8)
        mound(mx, 1.6, mz, 18, 11, 2.0, krnd.uniform(-0.3, 0.3))
        for k in range(6):
            bush(cx + qx * krnd.uniform(18, (px1 - px0) / 2 - 4), 1.6, cz + qz * krnd.uniform(6, 9), krnd.uniform(0.8, 1.2))
    hl = kit_meta("Hedge")["size"][0]
    for (a, b, zz, rot) in ((px0 + 2, cx - 6, pz0 + 2.2, 0.0), (cx + 6, px1 - 2, pz0 + 2.2, 0.0),
                            (px0 + 2, cx - 6, pz1 - 2.2, math.pi), (cx + 6, px1 - 2, pz1 - 2.2, math.pi)):
        n = int((b - a) // hl)
        for i in range(n):
            kit("Hedge", a + (i + 0.5) * (b - a) / n, 1.6, zz, rot, ((b - a) / n / hl, krnd.uniform(0.9, 1.05), 1), col(64, 140, 58))
    for _ in range(40):
        x = krnd.uniform(px0 + 4, px1 - 4)
        z = krnd.uniform(pz0 + 4, pz1 - 4)
        if abs(x - cx) > 5 and abs(z - cz) > 5 and math.hypot(x - cx, z - cz) > 18:
            kit("GrassTuft", x, 1.6, z, krnd.uniform(0, 6), (1.3, 1.0, 1.3), GRASS_D, NOCOLLIDE | NOSHADOW)
    # allées
    box(px0, 1.0, cz - 3, px1, 1.7, cz + 3, SIDEWALK_D)
    box(cx - 3, 1.0, pz0, cx + 3, 1.7, pz1, SIDEWALK_D)
    box(cx - 15, 1.0, cz - 15, cx + 15, 1.75, cz + 15, SIDEWALK)
    for (a, b) in ((cx - 15, cz - 15), (cx + 13.6, cz - 15), (cx - 15, cz + 13.6), (cx + 13.6, cz + 13.6)):
        box(a, 1.75, b, a + 1.4, 1.8, b + 1.4, STONE_D, NOCOLLIDE | NOSHADOW)
    fountain(cx, cz, 1.75)
    # bancs autour de la fontaine, tournés vers elle
    for (dx, dz) in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        for off in (-7, 7):
            bx_ = cx + dx * 12.5 + (off if dx == 0 else 0)
            bz_ = cz + dz * 12.5 + (off if dz == 0 else 0)
            rot = math.atan2(-(cx - bx_), -(cz - bz_))  # -Z local vers la fontaine
            prop("bench", bx_, 1.75, bz_, rot)
    # arbres et massifs dans les quatre carrés de pelouse
    tints = [None, "orange", None, "pink"]
    for qi, (qx, qz) in enumerate(((-1, -1), (1, -1), (-1, 1), (1, 1))):
        for k in range(3):
            x = cx + qx * rnd.uniform(20, (px1 - px0) / 2 - 5)
            z = cz + qz * rnd.uniform(8, (pz1 - pz0) / 2 - 5)
            prop("tree", x, 1.6, z, rnd.uniform(0, 6), rnd.uniform(0.9, 1.2), tints[(qi + k) % 4])
        fx = cx + qx * 24
        fz = cz + qz * 10
        box(fx - 3, 1.6, fz - 1.5, fx + 3, 2.2, fz + 1.5, STONE)
        for i in range(5):
            prop("flowers", fx - 2 + i, 2.2, fz, 0)
    for (lx, lz) in ((px0 + 3, cz - 5), (px1 - 3, cz + 5), (cx - 5, pz0 + 3), (cx + 5, pz1 - 3)):
        prop("lamp", lx, 1.7, lz, 0)


def infill(ci):
    """Pâté qui portait un bâtiment de jeu, rendu à la ville : immeubles entre les deux déjà posés et rangée
    côté boulevard. Tirages à part : le reste de la ville ne bouge pas."""
    states = rnd.getstate(), krnd.getstate()
    rnd.seed(77)
    krnd.seed(78)
    a0, a1 = ROW_A
    x0, x1 = COLS[ci]
    names = ["GAUFRES", "DISQUES", "VÉLOS", "CASQUES", "PRESSING", "TACOS", "BRICOLAGE"]
    fill_row(x0 + 24, x1 - 24, a0 + 5, "-z", 22, 2, names, corners=False)
    fill_row(x0 + 5, x1 - 5, a1 - 8.5, "+z", 18, 6, names)
    street_furniture(x0 + 24, a0, x1 - 24, a1, ["-z", "+z"], shops=True)
    rnd.setstate(states[0])
    krnd.setstate(states[1])


def build_town():
    a0, a1 = ROW_A
    b0, b1 = ROW_B
    # Rues : boulevard et rue du milieu sur toute la longueur, rues transversales entre elles
    road(-PX, BLVD[0], PX, BLVD[1], "x")
    road(-PX, MID[0], PX, MID[1], "x")
    for c in CROSS_X:
        road(c - CROSS_HALF, MID[1], c + CROSS_HALF, BLVD[0], "z")
        road(c - CROSS_HALF, LAUNCH_MAX_Z if c == 0 else b0, c + CROSS_HALF, MID[0], "z")
        for z in (MID[1] + 2.5, BLVD[0] - 2.5, MID[0] - 2.5):
            crosswalk_z(c, z) if False else None
            for k in range(-2, 3):
                xx = c + k * 2.6
                box(xx - 0.7, 0.4, z - 2, xx + 0.7, 0.46, z + 2, LINE, NOCOLLIDE | NOSHADOW)
        for (zz, side) in ((MID[0] + 7, 1), (BLVD[0] + 8, 1)):
            for sx in (-1, 1):
                x = c + sx * (CROSS_HALF + 2.5)
                for k in range(-2, 3):
                    z = zz + k * 2.6
                    box(x - 2, 0.4, z - 0.7, x + 2, 0.46, z + 0.7, LINE, NOCOLLIDE | NOSHADOW)
    # Trottoir le long des circuits
    lot(-PX, BLVD[1], PX, Z_BACK)
    street_furniture(-PX, BLVD[1], PX, Z_BACK, ["-z"])
    # Pâtés de maisons
    names = SHOPS[:]
    rnd.shuffle(names)
    names.remove("PIZZA")
    names.insert(3, "PIZZA")
    pal = 0
    for ci, (x0, x1) in enumerate(COLS):
        # Rangée A (entre la rue du milieu et le boulevard)
        lot(x0, a0, x1, a1)
        kind = RESERVED_A.get(ci)
        if kind:
            # Emplacement d'un bâtiment de jeu (posé par WorldBuilder au centre du pâté) :
            # un immeuble de chaque côté, parvis dallé au milieu, mobilier hors du parvis.
            side_w = 20
            fill_row(x0 + 4, x0 + 4 + side_w, a0 + 5, "-z", 22, pal, names, corners=True)
            fill_row(x1 - 4 - side_w, x1 - 4, a0 + 5, "-z", 22, pal + 3, names, corners=True)
            if kind != "immeubles":
                forecourt(x0 + 4 + side_w, a0 + 1, x1 - 4 - side_w, a1 - 1)
            street_furniture(x0, a0, x0 + 4 + side_w, a1, ["-z"], shops=True)
            street_furniture(x1 - 4 - side_w, a0, x1, a1, ["-z"], shops=True)
            # côté boulevard : pas de mobilier devant le bâtiment de jeu (il déborde sur le trottoir)
            street_furniture(x0, a0, x1, a1, ["+z"], skip=(x0 + 4 + side_w, x1 - 4 - side_w))
            pal += 2
        else:
            street_furniture(x0, a0, x1, a1, ["-z", "+z"], shops=True)
            fill_row(x0 + 5, x1 - 5, a0 + 5, "-z", 20, pal, names)
            fill_row(x0 + 5, x1 - 5, a1 - 5, "+z", 20, pal + 5, names)
            pal += 3
        # Rangée B (entre l'avant de la ville et la rue du milieu)
        if ci == 0:
            # Jardin vers la colline d'entraînement
            gz0 = -38
            lot(x0, gz0, x1, b1)
            courtyard(x0 + 5, gz0 + 5, x1 - 5, b1 - 5)
            street_furniture(x0, gz0, x1, b1, ["+z", "+x"])
            continue
        if ci == 3:
            park(x0, b0, x1, b1)
            continue
        lot(x0, b0, x1, b1)
        street_furniture(x0, b0, x1, b1, ["+z", "-z"], shops=True)
        fill_row(x0 + 5, x1 - 5, b1 - 5, "+z", 20, pal, names)
        fill_row(x0 + 5, x1 - 5, b0 + 5, "-z", 18, pal + 4, names)
        courtyard(x0 + 6, b0 + 5 + 18 + 1, x1 - 6, b1 - 5 - 20 - 1)
        pal += 3
    # Rue du front de ville (la « corniche » du circuit), de la rue x = 0 à la rue x = 116
    road(-CROSS_HALF, CORNICHE[0], 116 + CROSS_HALF, CORNICHE[1], "x")
    # Voitures garées dans les rues transversales qui ne font pas partie du circuit
    for (x, z0_, z1_) in ((-116, 24, 70), (116, 24, 70), (0, 24, 70), (232, -56, 2), (-232, -56, 2), (-116, -56, 2)):
        for k in range(rnd.choice([1, 2])):
            z = rnd.uniform(z0_ + 6, z1_ - 6)
            sd = rnd.choice([-1, 1])
            prop("car", x + sd * 4.4, 0.4, z, 0.0 if sd > 0 else math.pi)
    infill(1)


# ------------------------------------------------------------------ circuit urbain (événement)
# Un tour dans les rues de la ville, inspiré des circuits en ville : longue ligne droite sur le
# boulevard, escalier de virages à angle droit, boucle en U par la corniche (avec un tunnel), une
# chicane sur la rue du milieu. Les rues hors circuit sont fermées par des barrières basses.
CIRCUIT_W = 14
CORN_Z = (CORNICHE[0] + CORNICHE[1]) / 2   # -67
BLVD_Z = (BLVD[0] + BLVD[1]) / 2            # 82
MID_Z = (MID[0] + MID[1]) / 2               # 13
START_X = -55                               # ligne de départ / arrivée (sens +X sur le boulevard)
# Sommets du tracé (axe des rues), dans le sens de la course
CIRCUIT_CORNERS = [
    (232, BLVD_Z), (232, MID_Z), (116, MID_Z), (116, CORN_Z),
    (0, CORN_Z), (0, MID_Z), (-232, MID_Z), (-232, BLVD_Z),
]
CORNER_NAMES = ["Virage du Boulevard", "Virage des Arcades", "Virage du Marché", "Virage du Port",
                "Épingle de la Fontaine", "Virage du Portail", "Virage de la Colline", "Virage des Circuits"]
CHICANE = (-30, -86)  # x de début et de fin de la chicane (rue du milieu, sens -X) : îlots bien écartés
TUNNEL = (36, 86)      # x du tunnel sur la corniche
circuit = {}

KERB_R = col(220, 40, 40)
KERB_W = col(250, 250, 250)
BARRIER_GREY = col(150, 156, 168)
TIRE = col(36, 36, 42)
SEAT_COLORS = [col(220, 60, 60), col(250, 250, 250), col(60, 120, 230)]


def sgn(v):
    return (v > 0) - (v < 0)


def half_w(z_or_x, along):
    # demi-largeur de la rue sur laquelle on roule
    if along == "x" and abs(z_or_x - BLVD_Z) < 1:
        return 8
    return 7


def kerb_strip(x0, z0, x1, z1, y=0.4, h=0.25):
    """Bordure rouge et blanche (vibreur) de x0,z0 à x1,z1 (alignée sur un axe), 1.2 de large."""
    if abs(z1 - z0) < 0.01:
        n = max(1, int(abs(x1 - x0) // 1.6))
        d = (x1 - x0) / n
        for i in range(n):
            a = x0 + i * d
            box(a, y, z0 - 0.6, a + d, y + h, z0 + 0.6, KERB_R if i % 2 == 0 else KERB_W, NOSHADOW)
    else:
        n = max(1, int(abs(z1 - z0) // 1.6))
        d = (z1 - z0) / n
        for i in range(n):
            a = z0 + i * d
            box(x0 - 0.6, y, a, x0 + 0.6, y + h, a + d, KERB_R if i % 2 == 0 else KERB_W, NOSHADOW)


def barrier(x0, z0, x1, z1, h=1.8):
    """Barrière basse en blocs (rouge et blanc, lisse grise) qui ferme une rue hors circuit."""
    if abs(z1 - z0) < 0.01:
        n = max(1, int(abs(x1 - x0) // 2))
        d = (x1 - x0) / n
        for i in range(n):
            a = x0 + i * d
            box(a, 0.4, z0 - 0.5, a + d, 0.4 + h, z0 + 0.5, KERB_R if i % 2 == 0 else KERB_W)
        box(x0, 0.4 + h, z0 - 0.6, x1, 0.4 + h + 0.4, z0 + 0.6, BARRIER_GREY)
    else:
        n = max(1, int(abs(z1 - z0) // 2))
        d = (z1 - z0) / n
        for i in range(n):
            a = z0 + i * d
            box(x0 - 0.5, 0.4, a, x0 + 0.5, 0.4 + h, a + d, KERB_R if i % 2 == 0 else KERB_W)
        box(x0 - 0.6, 0.4 + h, z0, x0 + 0.6, 0.4 + h + 0.4, z1, BARRIER_GREY)


def tire_stack(x, z, n=3):
    for i in range(n):
        y = 0.4 + i * 1.0
        box(x - 1.1, y, z - 1.1, x + 1.1, y + 0.95, z + 1.1, TIRE)
    box(x - 0.6, 0.4 + n * 1.0 - 0.06, z - 0.6, x + 0.6, 0.4 + n * 1.0, z + 0.6, col(70, 72, 80), NOCOLLIDE | NOSHADOW)


def corner(i):
    """Vibreurs à la corde, pile de pneus à l'extérieur, panneau avec le nom du virage."""
    n = len(CIRCUIT_CORNERS)
    px, pz = CIRCUIT_CORNERS[i - 1]
    cx, cz = CIRCUIT_CORNERS[i]
    nx_, nz_ = CIRCUIT_CORNERS[(i + 1) % n]
    a = (sgn(cx - px), sgn(cz - pz))
    b = (sgn(nx_ - cx), sgn(nz_ - cz))
    ins = (sgn(b[0] - a[0]), sgn(b[1] - a[1]))
    # demi-largeurs : rue le long de x (largeur en z) et rue le long de z (largeur en x)
    hz = 8 if abs(cz - BLVD_Z) < 1 else 7
    hx = 7
    ix, iz = cx + ins[0] * hx, cz + ins[1] * hz   # coin intérieur (bord du trottoir)
    L = 9
    kerb_strip(ix, iz - ins[1] * 0.7, ix + ins[0] * L, iz - ins[1] * 0.7)
    kerb_strip(ix - ins[0] * 0.7, iz, ix - ins[0] * 0.7, iz + ins[1] * L)
    ox, oz = cx - ins[0] * (hx - 1.6), cz - ins[1] * (hz - 1.6)  # coin extérieur
    tire_stack(ox, oz)
    tire_stack(ox + ins[0] * 2.3, oz)
    tire_stack(ox, oz + ins[1] * 2.3)
    return ins


def corner_path(i, R=7.0, steps=6):
    """Points de l'axe dans le virage i (arc de rayon R tangent aux deux rues)."""
    n = len(CIRCUIT_CORNERS)
    px, pz = CIRCUIT_CORNERS[i - 1]
    cx, cz = CIRCUIT_CORNERS[i]
    nx_, nz_ = CIRCUIT_CORNERS[(i + 1) % n]
    a = (sgn(cx - px), sgn(cz - pz))
    b = (sgn(nx_ - cx), sgn(nz_ - cz))
    # centre de l'arc : décalé de R vers l'intérieur sur les deux axes
    ccx, ccz = cx - a[0] * R + b[0] * R, cz - a[1] * R + b[1] * R
    p0 = (cx - a[0] * R, cz - a[1] * R)
    p1 = (cx + b[0] * R, cz + b[1] * R)
    a0 = math.atan2(p0[1] - ccz, p0[0] - ccx)
    a1 = math.atan2(p1[1] - ccz, p1[0] - ccx)
    da = (a1 - a0 + math.pi) % (2 * math.pi) - math.pi
    return [(ccx + R * math.cos(a0 + da * k / steps), ccz + R * math.sin(a0 + da * k / steps)) for k in range(steps + 1)]


def centerline():
    """Axe du tracé (liste de points x, z), à partir de la ligne de départ, un point tous les ~4 studs."""
    pts = []
    n = len(CIRCUIT_CORNERS)
    start = (START_X, BLVD_Z)
    order = list(range(n))  # le virage 0 (232, BLVD) est le premier après le départ
    last = start
    for i in order:
        arc = corner_path(i)
        # ligne droite jusqu'à l'entrée de l'arc
        (sx, sz), (ex, ez) = last, arc[0]
        d = math.hypot(ex - sx, ez - sz)
        m = max(1, int(d // 4))
        for k in range(m):
            pts.append((sx + (ex - sx) * k / m, sz + (ez - sz) * k / m))
        pts += arc[:-1]
        last = arc[-1]
    (sx, sz), (ex, ez) = last, start
    d = math.hypot(ex - sx, ez - sz)
    m = max(1, int(d // 4))
    for k in range(m):
        pts.append((sx + (ex - sx) * k / m, sz + (ez - sz) * k / m))
    # chicane : écart de 3.5 studs vers le nord puis vers le sud sur la rue du milieu
    out = []
    c0, c1 = CHICANE
    for (x, z) in pts:
        if abs(z - MID_Z) < 0.01 and c1 - 6 < x < c0 + 6:
            t = (c0 + 6 - x) / ((c0 + 6) - (c1 - 6))
            off = 4.0 * math.sin(t * 2 * math.pi)
            z = MID_Z + off
        out.append((x, z))
    return out


def gantry(x):
    """Portique de départ au-dessus du boulevard : poteaux, poutre, boîtiers des feux, bandeau."""
    zA, zB = BLVD[0] - 1.5, BLVD[1] + 1.5
    for z in (zA, zB):
        box(x - 1, 1.0, z - 1, x + 1, 17, z + 1, col(60, 64, 76))
        box(x - 1.6, 1.0, z - 1.6, x + 1.6, 2.0, z + 1.6, col(45, 48, 58))
    box(x - 1.2, 14.5, zA - 1, x + 1.2, 17.5, zB + 1, col(40, 44, 58))
    for k in range(5):
        z = BLVD_Z - 6 + k * 3
        box(x - 1.5, 12.8, z - 0.9, x - 1.2, 14.4, z + 0.9, col(30, 30, 36))
        # les feux eux-mêmes sont animés par le client pendant le Grand Prix (StartLights.luau)
    signs.append(("GRAND PRIX DE LA VILLE", x - 1.25, 16, BLVD_Z, 30, 2.6, -1, 0, col(255, 214, 90)))
    signs.append(("GRAND PRIX DE LA VILLE", x + 1.25, 16, BLVD_Z, 30, 2.6, 1, 0, col(255, 214, 90)))
    # ligne à damier au sol
    for k in range(int((BLVD[1] - BLVD[0]) // 2)):
        for j in range(2):
            c = LINE if (k + j) % 2 == 0 else col(30, 30, 36)
            box(x - 2 + j * 2, 0.4, BLVD[0] + k * 2, x + j * 2, 0.47, BLVD[0] + (k + 1) * 2, c, NOCOLLIDE | NOSHADOW)


def grid_slots(x, n=6):
    """Cases de la grille de départ (en quinconce), derrière la ligne, sens +X."""
    out = []
    for k in range(n):
        gx = x - 10 - k * 9
        gz = BLVD_Z + (-3.5 if k % 2 == 0 else 3.5)
        box(gx, 0.4, gz - 3, gx + 0.6, 0.46, gz + 3, LINE, NOCOLLIDE | NOSHADOW)
        box(gx - 5, 0.4, gz - 3, gx, 0.46, gz - 2.4, LINE, NOCOLLIDE | NOSHADOW)
        box(gx - 5, 0.4, gz + 2.4, gx, 0.46, gz + 3, LINE, NOCOLLIDE | NOSHADOW)
        out.append((gx - 3, gz))
    return out


def tunnel(x0, x1):
    """Tunnel de la corniche : portails en pierre à bossages, intérieur carrelé (plinthe, bandeau
    orange, rampes de lumière), ventilateurs au plafond, signalisation de secours, toit-jardin.
    N'utilise rnd que pour les arbres du toit (même tirage qu'avant : le reste de la ville ne bouge pas)."""
    z0, z1 = CORNICHE
    zm = (z0 + z1) / 2
    stone = col(214, 206, 190)
    stone_d = col(186, 176, 160)
    stone_l = col(232, 226, 212)
    tile = col(236, 236, 240)
    plinth = col(92, 96, 110)
    orange = col(255, 140, 40)
    warm = col(255, 236, 190)
    fan = col(70, 74, 88)
    fan_d = col(36, 36, 42)
    green = col(40, 200, 110)
    sos = col(255, 120, 40)
    # --- murs extérieurs (pierre en assises alternées) et intérieur carrelé
    box(x0, 0, z0 - 2, x1, 11, z0, stone)              # mur côté zone de lancer
    box(x0, 1.0, z1, x1, 11, z1 + 1.5, stone)          # mur côté parc (sur le trottoir)
    for k, y in enumerate(range(0, 11, 2)):            # assises décalées sur la face côté lancer
        off = 0 if k % 2 == 0 else 3
        x = x0 + off
        j = 0
        while x < x1:
            xe = min(x + 6, x1)
            if j % 2 == 1:
                box(x, y, z0 - 2.15, xe, min(y + 2, 11), z0 - 2.0, stone_l, NOSHADOW)
            x = xe
            j += 1
    for x in range(int(x0) + 4, int(x1) - 2, 8):       # piliers et arcades vitrées côté lancer
        box(x - 1, 0, z0 - 2.6, x + 1, 11, z0 - 2, stone_d)
        box(x + 1.5, 3, z0 - 2.2, x + 5.5, 7, z0 - 1.9, col(120, 170, 220), GLASSY)
        box(x + 1.3, 7, z0 - 2.3, x + 5.7, 7.5, z0 - 1.9, stone_d, NOSHADOW)
    for zw, d in ((z0, 1), (z1, -1)):                  # parois intérieures
        box(x0, 0.4, zw, x1, 1.6, zw + d * 0.25, plinth, NOSHADOW)
        box(x0, 1.6, zw, x1, 10.6, zw + d * 0.12, tile, NOSHADOW)
        box(x0, 3.4, zw, x1, 4.0, zw + d * 0.2, orange, NOSHADOW)
        box(x0, 8.6, zw, x1, 8.9, zw + d * 0.25, warm, NEON | NOCOLLIDE | NOSHADOW)   # rampe de lumière
        kerb_strip(x0 + 0.6, zw + d * 0.85, x1 - 0.6, zw + d * 0.85, y=0.4, h=0.2)
        for x in range(int(x0) + 8, int(x1) - 4, 16):  # niches SOS et panneaux de sortie
            box(x - 0.9, 1.6, zw, x + 0.9, 4.4, zw + d * 0.3, sos, NOSHADOW)
            box(x - 0.6, 3.6, zw, x + 0.6, 4.1, zw + d * 0.34, LINE, NOSHADOW)
            box(x + 4 - 1.0, 6.2, zw, x + 4 + 1.0, 7.2, zw + d * 0.3, green, NEON | NOCOLLIDE | NOSHADOW)
            box(x + 4 - 0.3, 6.4, zw, x + 4 + 0.3, 7.0, zw + d * 0.34, LINE, NOCOLLIDE | NOSHADOW)
    # --- plafond : dalle, lampes, ventilateurs suspendus
    box(x0 - 1, 11, z0 - 3, x1 + 1, 12.4, z1 + 2, stone_d)   # dalle du toit
    box(x0, 10.8, z0, x1, 11, z1, col(70, 74, 88), NOSHADOW)  # sous-face sombre
    for x in range(int(x0) + 3, int(x1), 6):
        box(x - 1.5, 10.5, zm - 0.4, x + 1.5, 10.8, zm + 0.4, warm, NEON | NOCOLLIDE | NOSHADOW)
    for x in (x0 + 13, x1 - 13):
        for zf in (zm - 3.4, zm + 3.4):
            box(x - 0.2, 9.9, zf - 0.2, x + 0.2, 10.8, zf + 0.2, fan_d, NOCOLLIDE)
            box(x - 2.2, 8.5, zf - 0.9, x + 2.2, 9.9, zf + 0.9, fan, NOCOLLIDE)
            for sx in (-1, 1):
                box(x + sx * 2.2, 8.3, zf - 1.1, x + sx * 2.5, 10.1, zf + 1.1, fan_d, NOCOLLIDE | NOSHADOW)
    # --- toit-jardin : herbe, jardinières, arbres, bancs, garde-corps
    box(x0, 12.4, z0 - 2, x1, 12.8, z1 + 1, GRASS)
    for x in range(int(x0) + 6, int(x1) - 2, 12):
        prop("tree", x, 12.8, zm, rnd.uniform(0, 6), 0.8, rnd.choice([None, "pink", "orange"]))
    for x in range(int(x0) + 12, int(x1) - 2, 12):
        prop("bench", x, 12.8, z1 - 1.5, math.pi)
    for x in range(int(x0) + 3, int(x1) - 2, 6):
        box(x - 1.2, 12.8, z0 - 1.6, x + 1.2, 13.6, z0 - 0.4, stone_l)
        box(x - 1.0, 13.6, z0 - 1.4, x + 1.0, 14.0, z0 - 0.6, col(96, 196, 70) if x % 12 else col(240, 112, 132), NOSHADOW)
    box(x0 - 1, 12.4, z0 - 3, x1 + 1, 14, z0 - 2.6, stone)    # garde-corps
    box(x0 - 1, 12.4, z1 + 1.6, x1 + 1, 14, z1 + 2, stone)
    for x in range(int(x0), int(x1) + 1, 5):
        for zz in (z0 - 2.8, z1 + 1.8):
            box(x - 0.35, 14, zz - 0.35, x + 0.35, 14.5, zz + 0.35, stone_l, NOSHADOW)
    # --- portails : piédroits à bossages, linteau, voussoirs, chevrons, nom du tunnel
    for x in (x0, x1):
        sx = -1 if x == x0 else 1
        # piédroits (de part et d'autre de la chaussée)
        for (za, zb) in ((z0 - 3.4, z0 + 0.2), (z1 - 0.2, z1 + 2.4)):
            box(x - 0.2 * sx, 0, za, x + sx * 1.6, 12.4, zb, stone_d)
            for k in range(6):
                y = k * 2.0
                inset = 0.0 if k % 2 == 0 else 0.35
                box(x + sx * 1.6, y + 0.1, za + inset, x + sx * 1.9, y + 1.9, zb - inset, stone_l, NOSHADOW)
            box(x + sx * 1.6, 12.4, za - 0.3, x + sx * 2.1, 13.2, zb + 0.3, stone_d)
        # linteau au-dessus de l'ouverture et voussoirs alternés
        box(x - 0.2 * sx, 8.2, z0, x + sx * 1.6, 12.4, z1, stone_d)
        n = 7
        for k in range(n):
            za = z0 + k * (z1 - z0) / n
            zb = z0 + (k + 1) * (z1 - z0) / n
            yb = 8.2 if k in (0, n - 1) else (7.6 if k in (1, n - 2) else 7.3)
            c = stone_l if k % 2 == 0 else stone
            box(x + sx * 1.6, yb, za + 0.05, x + sx * 1.9, 12.2, zb - 0.05, c, NOSHADOW)
        box(x + sx * 1.9, 11.0, zm - 1.2, x + sx * 2.15, 12.4, zm + 1.2, col(255, 214, 90), NOSHADOW)  # clé de voûte
        # bande à chevrons jaune et noir au bord de l'ouverture (gabarit)
        for k in range(int((z1 - z0) // 1.4)):
            zc = z0 + k * 1.4
            box(x + sx * 1.6, 7.0, zc, x + sx * 1.75, 7.3, zc + 1.4, col(255, 214, 90) if k % 2 == 0 else fan_d, NOSHADOW)
        for zc in (z0 + 0.25, z1 - 0.25):              # bordures rouges et blanches verticales
            for k in range(4):
                box(x + sx * 1.6, k * 1.75 + 0.4, zc - 0.25, x + sx * 1.75, (k + 1) * 1.75 + 0.4, zc + 0.25, KERB_R if k % 2 == 0 else KERB_W, NOSHADOW)
        # lanternes de part et d'autre de l'entrée
        for zl in (z0 - 1.6, z1 + 1.1):
            box(x + sx * 1.9, 4.6, zl - 0.6, x + sx * 2.4, 6.8, zl + 0.6, col(255, 214, 90), NOSHADOW)
            box(x + sx * 2.4, 4.9, zl - 0.45, x + sx * 2.9, 6.5, zl + 0.45, warm, NEON | NOCOLLIDE | NOSHADOW)
            box(x + sx * 2.4, 6.5, zl - 0.6, x + sx * 3.0, 6.9, zl + 0.6, col(255, 214, 90), NOSHADOW)
        signs.append(("TUNNEL DE LA CORNICHE", x + sx * 1.95, 9.8, zm, 11, 1.3, sx, 0, LINE))


def grandstand(x0, x1, z_front, depth_dir=-1, tiers=7):
    """Tribune en gradins face au circuit (face vers +Z si depth_dir = -1)."""
    for t in range(tiers):
        za = z_front + depth_dir * t * 2.4
        zb = za + depth_dir * 2.4
        y = 0.0 + t * 1.4
        box(x0, 0, za, x1, y + 1.4, zb, col(150, 154, 166))
        k = 0
        x = x0 + 1
        while x < x1 - 2:
            c = SEAT_COLORS[(t + k) % 3]
            box(x, y + 1.4, za + depth_dir * 0.4, x + 1.6, y + 2.0, za + depth_dir * 1.6, c, NOSHADOW)
            x += 2.2
            k += 1
    zb = z_front + depth_dir * tiers * 2.4
    top = tiers * 1.4
    box(x0, 0, zb, x1, top + 9, zb + depth_dir * 1.2, col(120, 124, 136))  # mur du fond
    for x in (x0, x1):
        box(x - 0.6, 0, z_front, x + 0.6, top + 2.4, zb, col(120, 124, 136))
    for x in range(int(x0) + 2, int(x1), 10):
        box(x - 0.4, top + 1, z_front + depth_dir * 1, x + 0.4, top + 9, z_front + depth_dir * 1.8, col(60, 64, 76))
    # toit rayé
    k = 0
    z = z_front + depth_dir * 1.0
    while (z - zb) * -depth_dir > 0:
        z2 = z + depth_dir * 2.0
        box(x0 - 1, top + 9, z, x1 + 1, top + 9.6, z2, KERB_R if k % 2 == 0 else KERB_W)
        z = z2
        k += 1
    xm = (x0 + x1) / 2
    box(xm - 10, top + 6, z_front + depth_dir * 0.6, xm + 10, top + 8.8, z_front + depth_dir * 1.0, col(40, 44, 58))
    signs.append(("TRIBUNE DU PORT", xm, top + 7.4, z_front + depth_dir * 0.5, 18, 2.2, 0, -depth_dir, LINE))


def build_circuit():
    for i in range(len(CIRCUIT_CORNERS)):
        corner(i)
    # Fermer les rues hors circuit (barrières basses : on peut les enjamber en sautant)
    for x in (-116, 0, 116):
        barrier(x - 7, BLVD[0] - 0.6, x + 7, BLVD[0] - 0.6)
    for x in (-240, 240):
        barrier(x, BLVD[0], x, BLVD[1])
        barrier(x, MID[0], x, MID[1])
    barrier(8, MID[0], 8, MID[1])
    barrier(108, MID[0], 108, MID[1])
    for x in (116, 0, -116):
        barrier(x - 7, MID[1] + 0.6, x + 7, MID[1] + 0.6)
    for x in (232, -232, -116):
        barrier(x - 7, MID[0] - 0.6, x + 7, MID[0] - 0.6)
    # Chicane : deux îlots à vibreurs sur la rue du milieu
    c0, c1 = CHICANE
    box(c0 - 10, 0.4, MID[0], c0, 0.9, MID_Z + 1, KERB_W)
    kerb_strip(c0 - 10, MID_Z + 1, c0, MID_Z + 1, y=0.4, h=0.6)
    box(c1, 0.4, MID_Z - 1, c1 + 10, 0.9, MID[1], KERB_W)
    kerb_strip(c1, MID_Z - 1, c1 + 10, MID_Z - 1, y=0.4, h=0.6)
    for (bx_, bz_) in ((c0 - 5, MID[0] + 2), (c1 + 5, MID[1] - 2)):
        box(bx_ - 0.5, 0.9, bz_ - 0.5, bx_ + 0.5, 3.4, bz_ + 0.5, col(250, 250, 250))
        box(bx_ - 0.9, 3.4, bz_ - 0.2, bx_ + 0.9, 4.6, bz_ + 0.2, col(60, 120, 230))
    gantry(START_X)
    grid = grid_slots(START_X)
    tunnel(*TUNNEL)
    grandstand(94, 138, CORNICHE[0] - 3.5)
    path = centerline()
    length = sum(math.hypot(path[(k + 1) % len(path)][0] - path[k][0], path[(k + 1) % len(path)][1] - path[k][1]) for k in range(len(path)))
    circuit.update({
        "width": CIRCUIT_W,
        "length": length,
        "points": path,
        "start": (START_X, BLVD_Z),
        "grid": grid,
        "corners": [(x, z, CORNER_NAMES[i]) for i, (x, z) in enumerate(CIRCUIT_CORNERS)],
    })


# ------------------------------------------------------------------ export Luau
def fmt(v):
    s = ("%.2f" % v).rstrip("0").rstrip(".")
    return s if s not in ("-0", "") else "0"


def export_luau(path):
    lines = []
    lines.append("--!strict")
    lines.append("-- GÉNÉRÉ par blender/town.py : ne pas modifier à la main (relancer le script).")
    lines.append("-- La ville du spawn en blocs : WorldBuilder pose chaque bloc en Part à studs.")
    lines.append("-- blocks : { cx, cy, cz, sx, sy, sz, couleur, drapeaux }  (1 néon, 2 verre, 4 sans collision, 8 sans ombre,")
    lines.append("--          16 seulement sans le kit, 32 seulement avec le kit ServerStorage.TownKit)")
    lines.append("-- kits   : { pièce, cx, cy, cz, rotation, sx, sy, sz, couleur, drapeaux } (pièces de blender/townkit.py)")
    lines.append("-- props  : { type, x, y, z, rotation, échelle, teinte }")
    lines.append("-- signs  : { texte, x, y, z, largeur, hauteur, nx, nz, couleur }")
    lines.append("-- paved  : { x0, z0, x1, z1 } (zones couvertes : pas de damier du sol dessous)")
    lines.append("local C = Color3.fromRGB")
    lines.append("return ({")
    lines.append("\tpalette = {")
    for (r, g, b) in PALETTE:
        lines.append("\t\tC(%d, %d, %d)," % (r, g, b))
    lines.append("\t},")
    # Les blocs sont répartis dans des modules TownBlocksN (< 150 000 caractères chacun : limite
    # de taille du Source d'un script Roblox) que TownData rassemble.
    chunks, cur, size = [], [], 0
    for b in blocks:
        ln = "\t{" + ",".join(fmt(v) for v in b[:6]) + ",%d,%d}," % (b[6] + 1, b[7])
        if size + len(ln) > 150000:
            chunks.append(cur)
            cur, size = [], 0
        cur.append(ln)
        size += len(ln) + 1
    if cur:
        chunks.append(cur)
    base = os.path.dirname(path)
    for f_ in os.listdir(base):
        if f_.startswith("TownBlocks") and f_.endswith(".luau"):
            os.remove(os.path.join(base, f_))
    for n, ch in enumerate(chunks, 1):
        with open(os.path.join(base, "TownBlocks%d.luau" % n), "w", encoding="utf-8") as fh:
            fh.write("--!strict\n-- GÉNÉRÉ par blender/town.py (partie %d des blocs de la ville). Ne pas modifier.\n" % n)
            fh.write("return ({\n" + "\n".join(ch) + "\n} :: any)\n")
    lines.append("\tblocks = (function()")
    lines.append("\t\tlocal all = {}")
    lines.append("\t\tfor n = 1, %d do" % len(chunks))
    lines.append("\t\t\tfor _, b in require(script.Parent:WaitForChild(\"TownBlocks\" .. n)) :: any do")
    lines.append("\t\t\t\ttable.insert(all, b)")
    lines.append("\t\t\tend")
    lines.append("\t\tend")
    lines.append("\t\treturn all")
    lines.append("\tend)(),")
    # Pièces du kit Blender (TownKitsN) : { pièce, cx, cy, cz, rotation, sx, sy, sz, couleur, drapeaux }
    # (centre de la boîte et taille finale de la MeshPart, en studs)
    kchunks, cur, size = [], [], 0
    for k in kits:
        ln = '\t{"%s",' % k[0] + ",".join(fmt(v) for v in k[1:8]) + ",%d,%d}," % (k[8] + 1, k[9])
        if size + len(ln) > 150000:
            kchunks.append(cur)
            cur, size = [], 0
        cur.append(ln)
        size += len(ln) + 1
    if cur:
        kchunks.append(cur)
    for f_ in os.listdir(base):
        if f_.startswith("TownKits") and f_.endswith(".luau"):
            os.remove(os.path.join(base, f_))
    for n, ch in enumerate(kchunks, 1):
        with open(os.path.join(base, "TownKits%d.luau" % n), "w", encoding="utf-8") as fh:
            fh.write("--!strict\n-- GÉNÉRÉ par blender/town.py (partie %d des pièces du kit de la ville). Ne pas modifier.\n" % n)
            fh.write("return ({\n" + "\n".join(ch) + "\n} :: any)\n")
    lines.append("\tkits = (function()")
    lines.append("\t\tlocal all = {}")
    lines.append("\t\tfor n = 1, %d do" % len(kchunks))
    lines.append("\t\t\tfor _, k in require(script.Parent:WaitForChild(\"TownKits\" .. n)) :: any do")
    lines.append("\t\t\t\ttable.insert(all, k)")
    lines.append("\t\t\tend")
    lines.append("\t\tend")
    lines.append("\t\treturn all")
    lines.append("\tend)(),")
    lines.append("\tprops = {")
    for (k, x, y, z, r, s, t) in props:
        lines.append('\t\t{"%s", %s, %s, %s, %s, %s, "%s"},' % (k, fmt(x), fmt(y), fmt(z), fmt(r), fmt(s), t or ""))
    lines.append("\t},")
    lines.append("\tsigns = {")
    for (t, x, y, z, w, h, nx, nz, c) in signs:
        lines.append('\t\t{"%s", %s, %s, %s, %s, %s, %d, %d, %d},' % (t, fmt(x), fmt(y), fmt(z), fmt(w), fmt(h), nx, nz, c + 1))
    lines.append("\t},")
    if circuit:
        lines.append("\t-- Circuit urbain (événement) : axe du tracé dans le sens de la course, depuis la ligne")
        lines.append("\t-- de départ (boulevard, sens +X). y = 0.4 (dessus des rues).")
        lines.append("\tcircuit = {")
        lines.append("\t\twidth = %s," % fmt(circuit["width"]))
        lines.append("\t\tlength = %s," % fmt(circuit["length"]))
        lines.append("\t\tstart = Vector3.new(%s, 0.4, %s)," % (fmt(circuit["start"][0]), fmt(circuit["start"][1])))
        lines.append("\t\tgrid = {")
        for (x, z) in circuit["grid"]:
            lines.append("\t\t\tVector3.new(%s, 0.4, %s)," % (fmt(x), fmt(z)))
        lines.append("\t\t},")
        lines.append("\t\tcorners = {")
        for (x, z, nm) in circuit["corners"]:
            lines.append('\t\t\t{ name = "%s", position = Vector3.new(%s, 0.4, %s) },' % (nm, fmt(x), fmt(z)))
        lines.append("\t\t},")
        lines.append("\t\tpoints = {")
        for (x, z) in circuit["points"]:
            lines.append("\t\t\tVector3.new(%s, 0.4, %s)," % (fmt(x), fmt(z)))
        lines.append("\t\t},")
        lines.append("\t},")
    lines.append("\tpaved = {")
    for (x0, z0, x1, z1) in paved:
        lines.append("\t\t{%s, %s, %s, %s}," % (fmt(x0), fmt(z0), fmt(x1), fmt(z1)))
    lines.append("\t},")
    lines.append("} :: any)")
    with open(path, "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")


# ------------------------------------------------------------------ Blender : scène et rendus
def blender_scene():
    import bpy
    import bmesh

    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    scene = bpy.context.scene

    def to_bl(x, y, z):
        return (x, -z, y)

    def studs_material(name, emission=False, glass=False):
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        nt = m.node_tree
        nodes, links = nt.nodes, nt.links
        bsdf = nodes.get("Principled BSDF")
        attr = nodes.new("ShaderNodeVertexColor")
        attr.layer_name = "Col"
        links.new(attr.outputs["Color"], bsdf.inputs["Base Color"])
        bsdf.inputs["Roughness"].default_value = 0.45
        if emission:
            links.new(attr.outputs["Color"], bsdf.inputs["Emission Color"])
            bsdf.inputs["Emission Strength"].default_value = 3.0
        if glass:
            bsdf.inputs["Transmission Weight"].default_value = 0.6
            bsdf.inputs["Roughness"].default_value = 0.05
        # Studs : un plot rond par stud sur les faces du dessus (relief par bump)
        geo = nodes.new("ShaderNodeNewGeometry")
        sep = nodes.new("ShaderNodeSeparateXYZ")
        links.new(geo.outputs["Position"], sep.inputs[0])
        fx = nodes.new("ShaderNodeMath"); fx.operation = "FRACT"
        fy = nodes.new("ShaderNodeMath"); fy.operation = "FRACT"
        links.new(sep.outputs[0], fx.inputs[0]); links.new(sep.outputs[1], fy.inputs[0])
        cmb = nodes.new("ShaderNodeCombineXYZ")
        links.new(fx.outputs[0], cmb.inputs[0]); links.new(fy.outputs[0], cmb.inputs[1])
        sub = nodes.new("ShaderNodeVectorMath"); sub.operation = "SUBTRACT"
        sub.inputs[1].default_value = (0.5, 0.5, 0.0)
        links.new(cmb.outputs[0], sub.inputs[0])
        ln = nodes.new("ShaderNodeVectorMath"); ln.operation = "LENGTH"
        links.new(sub.outputs[0], ln.inputs[0])
        lt = nodes.new("ShaderNodeMath"); lt.operation = "LESS_THAN"; lt.inputs[1].default_value = 0.3
        links.new(ln.outputs["Value"], lt.inputs[0])
        nsep = nodes.new("ShaderNodeSeparateXYZ")
        links.new(geo.outputs["Normal"], nsep.inputs[0])
        up = nodes.new("ShaderNodeMath"); up.operation = "GREATER_THAN"; up.inputs[1].default_value = 0.5
        links.new(nsep.outputs[2], up.inputs[0])
        mul = nodes.new("ShaderNodeMath"); mul.operation = "MULTIPLY"
        links.new(lt.outputs[0], mul.inputs[0]); links.new(up.outputs[0], mul.inputs[1])
        bump = nodes.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.6
        links.new(mul.outputs[0], bump.inputs["Height"])
        links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
        return m

    groups = {"solid": [], "glass": [], "neon": []}
    for b in blocks:
        g = "neon" if b[7] & NEON else ("glass" if b[7] & GLASSY else "solid")
        groups[g].append(b)

    # Accessoires (arbres, lampadaires, bancs, voitures) en blocs simples pour le rendu
    TINT = {"": (76, 170, 56), "orange": (240, 150, 80), "pink": (255, 160, 190)}
    extra = []

    def eb(cx, cy, cz, sx, sy, sz, rgb):
        idx = col(*rgb)
        extra.append((cx, cy, cz, sx, sy, sz, idx, 0))

    for (k, x, y, z, r, s, t) in props:
        if k == "tree":
            eb(x, y + 3 * s, z, 1.4 * s, 6 * s, 1.4 * s, (118, 78, 44))
            g = TINT.get(t or "", TINT[""])
            eb(x, y + 8 * s, z, 7 * s, 5 * s, 7 * s, g)
            eb(x, y + 11 * s, z, 4 * s, 2.4 * s, 4 * s, tuple(min(255, int(c * 1.1)) for c in g))
        elif k == "lamp":
            eb(x, y + 7, z, 0.9, 14, 0.9, (45, 48, 58))
            dx, dz = -math.cos(r) * 2.2, math.sin(r) * 2.2
            eb(x + dx, y + 13.4, z + dz, 2.2, 1.2, 2.2, (60, 64, 76))
        elif k == "bench":
            eb(x, y + 1.2, z, 4.6, 0.4, 1.6, (168, 108, 60))
        elif k == "bin":
            eb(x, y + 1.2, z, 1.6, 2.4, 1.6, (60, 120, 80))
        elif k == "car":
            ca, sa = abs(math.cos(r)), abs(math.sin(r))
            lx, lz = 11 * sa + 5 * ca, 11 * ca + 5 * sa
            c_ = rnd.choice([(230, 60, 60), (60, 120, 230), (250, 200, 60), (240, 240, 240)])
            eb(x, y + 1.6, z, lx, 2.2, lz, c_)
            eb(x, y + 3.2, z, lx * 0.6, 1.4, lz * 0.6, (40, 50, 70))
        elif k == "flowers":
            eb(x, y + 0.5, z, 0.8, 1, 0.8, rnd.choice([(255, 90, 120), (255, 220, 70), (180, 110, 255)]))
    groups["solid"] += extra

    def make_object(name, items, mat):
        if not items:
            return
        me = bpy.data.meshes.new(name)
        bm = bmesh.new()
        layer = bm.loops.layers.color.new("Col")
        for (cx, cy, cz, sx, sy, sz, ci, fl) in items:
            r, g, b = PALETTE[ci]
            lin = tuple(((v / 255) ** 2.2) for v in (r, g, b))
            x0, x1 = cx - sx / 2, cx + sx / 2
            y0, y1 = cy - sy / 2, cy + sy / 2
            z0, z1 = cz - sz / 2, cz + sz / 2
            vs = [bm.verts.new(to_bl(x, y, z)) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]
            faces = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
            for f in faces:
                try:
                    face = bm.faces.new([vs[i] for i in f])
                except ValueError:
                    continue
                for loop in face.loops:
                    loop[layer] = (lin[0], lin[1], lin[2], 1.0)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(me)
        bm.free()
        ob = bpy.data.objects.new(name, me)
        ob.data.materials.append(mat)
        scene.collection.objects.link(ob)

    if circuit and os.environ.get("TOWN_TRACE") == "1":
        # Rendu seulement : ruban orange lumineux sur l'axe du tracé (pas exporté dans le jeu)
        pts = circuit["points"]
        trace = []
        for k in range(len(pts)):
            (x0_, z0_), (x1_, z1_) = pts[k], pts[(k + 1) % len(pts)]
            trace.append(((x0_ + x1_) / 2, 0.75, (z0_ + z1_) / 2, abs(x1_ - x0_) + 2.4, 0.3, abs(z1_ - z0_) + 2.4, col(255, 150, 30), NEON))
        groups["neon"] += trace
    make_object("Town", groups["solid"], studs_material("TownStuds"))
    make_object("TownGlass", groups["glass"], studs_material("TownGlass", glass=True))
    make_object("TownNeon", groups["neon"], studs_material("TownNeon", emission=True))

    # Sol : herbe autour, bases en arrière-plan (simplifiées)
    bpy.ops.mesh.primitive_plane_add(size=1, location=(0, -20, -0.01))
    ground = bpy.context.active_object
    ground.scale = (760, 420, 1)
    gm = bpy.data.materials.new("Ground")
    gm.use_nodes = True
    gm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.13, 0.5, 0.07, 1)
    ground.data.materials.append(gm)

    # Ciel et soleil
    world = bpy.data.worlds.new("Sky")
    scene.world = world
    world.use_nodes = True
    wn = world.node_tree.nodes
    sky = wn.new("ShaderNodeTexSky")
    try:
        sky.sky_type = "HOSEK_WILKIE"
    except Exception:
        pass
    sky.sun_elevation = math.radians(48)
    world.node_tree.links.new(sky.outputs[0], wn["Background"].inputs[0])
    wn["Background"].inputs[1].default_value = 1.0
    bpy.ops.object.light_add(type="SUN", rotation=(math.radians(42), math.radians(-18), math.radians(35)))
    bpy.context.active_object.data.energy = 4.0
    bpy.context.active_object.data.angle = math.radians(3)

    scene.render.engine = "CYCLES"
    scene.cycles.samples = 48
    scene.cycles.use_denoising = True
    scene.render.resolution_x = 1600
    scene.render.resolution_y = 900
    if os.environ.get("TOWN_PREVIEW"):
        scene.cycles.samples = 12
        scene.render.resolution_x = 800
        scene.render.resolution_y = 450
    scene.view_settings.view_transform = "AgX" if "AgX" in [v.identifier for v in scene.view_settings.bl_rna.properties["view_transform"].enum_items] else "Filmic"
    scene.view_settings.look = "None"
    return scene


def render_views(scene, out_dir, views=None):
    import bpy
    from mathutils import Vector
    os.makedirs(out_dir, exist_ok=True)
    cam_data = bpy.data.cameras.new("Cam")
    cam = bpy.data.objects.new("Cam", cam_data)
    scene.collection.objects.link(cam)
    scene.camera = cam
    all_views = {
        "ville_vue_ensemble": ((260, 230, -330), (0, 0, 15), 42),
        "ville_parc_fontaine": ((95, 48, -95), (58, 4, -29), 50),
        "ville_rue": ((-60, 14, 13), (-200, 10, 13), 60),
        "circuit_vue_ensemble": ((0, 430, 300), (0, 0, -6), 52),
        "circuit_depart": ((-120, 22, 60), (-40, 6, 84), 58),
        "circuit_tunnel_tribune": ((118, 40, -18), (78, 2, -78), 60),
        "circuit_chicane": ((-18, 16, 13), (-72, 1, 13), 60),
    }
    for name, (pos, target, fov) in all_views.items():
        if views and name not in views:
            continue
        p = Vector((pos[0], -pos[2], pos[1]))
        t = Vector((target[0], -target[2], target[1]))
        cam.location = p
        cam.rotation_euler = (t - p).to_track_quat("-Z", "Y").to_euler()
        cam_data.angle = math.radians(fov)
        scene.render.filepath = os.path.join(out_dir, name + ".png")
        bpy.ops.render.render(write_still=True)
        print("rendu", scene.render.filepath)


def main():
    build_town()
    build_circuit()
    print("circuit : %.0f studs, %d points" % (circuit["length"], len(circuit["points"])))
    export_luau(LUAU_OUT)
    print("blocs", len(blocks), "accessoires", len(props), "enseignes", len(signs), "pièces du kit", len(kits))
    print("  dont blocs remplacés par le kit", sum(1 for b in blocks if b[7] & KITREPL), "blocs seulement avec le kit", sum(1 for b in blocks if b[7] & KITONLY))
    try:
        import bpy  # noqa: F401
    except ImportError:
        return
    if "--render" in sys.argv or "--views" in " ".join(sys.argv):
        views = None
        for a in sys.argv:
            if a.startswith("--views="):
                views = a.split("=", 1)[1].split(",")
        scene = blender_scene()
        render_views(scene, RENDER_DIR, views)
    elif "bpy" in sys.modules and getattr(sys.modules["bpy"].app, "background", True) is False:
        blender_scene()


if __name__ == "__main__":
    main()
