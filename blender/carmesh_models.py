"""Throw the Car : les 36 voitures de la collection en maillages lisses (voir carmesh.py).

Designs originaux d'après les fiches « Collection de voitures » du projet : silhouettes, couleurs et
détails repris des fiches, sans marque, logo ni calandre de marque. Style : cartoon Roblox (formes
pleines et arrondies, roues un peu grosses, détails lisibles), pas de « blocs ».
"""
import math

from mathutils import Matrix, Vector

from carmesh import (DETAIL, AMBER, BLACK, CHROME, DARK, GLASS, GOLD, GREY, HEAD, TAIL, TYRE, WHITE, Body, Cabin, Car,
                     chaikin, ellipse, mix, rot_about, rrect, stroke, tone, torus, wheel, xform)
import random
import carmesh_real as real

RX = lambda deg: Matrix.Rotation(math.radians(deg), 3, "X")
RY = lambda deg: Matrix.Rotation(math.radians(deg), 3, "Y")
RZ = lambda deg: Matrix.Rotation(math.radians(deg), 3, "Z")


def base_roles(c, paint, glass=GLASS, rim=CHROME, rim_mat="M", tyre=TYRE, light=HEAD, tail=TAIL, dark=BLACK,
               well=(18, 18, 22), metal=CHROME, accent=None, caliper=(220, 40, 40)):
    c.paint = paint
    c.role("paint", paint, "P")
    c.role("glass", glass, "G", 0.15, 0.25)
    c.role("dark", dark, "P")
    c.role("well", well, "K")
    c.role("tyre", tyre, "K")
    c.role("rim", rim, rim_mat)
    c.role("metal", metal, "M")
    c.role("light", light, "N")
    c.role("tail", tail, "N")
    c.role("caliper", caliper, "P")
    if accent:
        c.role("accent", accent, "P")


# ------------------------------------------------------------------ gabarit : coupé / supercar
SPORT = dict(
    L=12.0, W=6.0, r=1.2, rr=None, tw=1.1, axles=(0.18, 0.81), ride=0.42, fender_h=0.3, arch_gap=0.16,
    nose=1.55, hood=2.25, cowl=0.35, belt=2.45, deck=0.8, tail=2.5, round_=0.3, flare=0.28, crown=0.04,
    cab_t=(0.30, 0.43, 0.63, 0.86), roof=3.75, cab_w=(0.8, 0.62), cab_round=0.7, fastback=0.35,
    head="slit", tail_light="bar", grille=True, splitter=True, intake=True, vents=False, scoop=False,
    wing=None, wing_h=0.9, wing_role="paint", mirrors=True, exhaust="twin", diffuser=True, seams=True,
    rim_style="sport", spokes=5, stripes=None, stripe_role="accent", lower=None, roof_role=None,
    hood_lines=False, side_strake=False, plates=(True, True),
    roof_scoop=False, blade=False, fin=False, doors=2,
)


# ------------------------------------------------------------------ signes distinctifs des vrais modèles (23/12)
def real_head(c, b, P, W, yb):
    """Phares des gabarits de carmesh_real : y, oval, box, twinbox, visor, quadround."""
    H = P["head"]
    zn = P["nose"]
    zf = zn - 0.3   # centre des optiques posées sur la face avant (sous l'arête du capot)
    metal = "metal" if "metal" in c.roles else "dark"
    y0 = yb(0) - 1

    def put(poly, role, lift, deep=0.14, mirror=True):
        b.patch(poly, "xz", y0, yb(deep), role, lift=lift, th=0.05 if lift < 0.02 else 0.03, mirror=mirror)

    if H == "y":   # optique étroite, signature lumineuse en Y couché
        put(chaikin([(0.8, zn - 0.06), (W / 2 - 0.2, zn + 0.26), (W / 2 - 0.3, zn - 0.14), (1.2, zn - 0.32)], 2), "dark", 0.012)
        put(stroke([(1.0, zn - 0.14), (1.85, zn - 0.02), (W / 2 - 0.42, zn + 0.16)], 0.08), "light", 0.04)
        put(stroke([(1.85, zn - 0.02), (W / 2 - 0.45, zn - 0.1)], 0.08), "light", 0.04)
    elif H == "oval":   # gros phares ovales posés sur les ailes
        put(ellipse(W / 2 - 0.95, zn + 0.1, 0.46, 0.52, 20), metal, 0.012, 0.2)
        put(ellipse(W / 2 - 0.95, zn + 0.1, 0.35, 0.41, 20), "light", 0.035, 0.2)
        put(ellipse(W / 2 - 0.95, zn + 0.1, 0.13, 0.15, 12), metal, 0.055, 0.2)
    elif H == "box":   # phares rectangulaires
        put(rrect(W / 2 - 1.0, zf, 1.3, 0.46, 0.1), "dark", 0.012)
        put(rrect(W / 2 - 1.0, zf, 1.1, 0.3, 0.08), "light", 0.035)
        put(rrect(W / 2 - 1.0, zf, 0.05, 0.3, 0.01), "dark", 0.05)
    elif H == "twinbox":   # deux blocs par côté
        for dx in (0.7, 1.48):
            put(rrect(W / 2 - dx, zf, 0.68, 0.42, 0.14), "dark", 0.012)
            put(rrect(W / 2 - dx, zf, 0.5, 0.26, 0.1), "light", 0.035)
    elif H == "visor":   # bandeau noir sur toute la largeur du nez
        put(rrect(0, zf, W * 0.9, 0.42, 0.17), "dark", 0.012, mirror=False)
        put(rrect(W / 2 - 0.95, zf, 0.85, 0.1, 0.04), "light", 0.035)
    elif H == "quadround":   # deux phares ronds par côté, le grand à l'extérieur
        for (dx, dz, ra) in ((0.8, 0.0, 0.42), (1.68, -0.08, 0.3)):
            put(ellipse(W / 2 - dx, zf - 0.12 + dz, ra, ra * 0.92, 18), metal, 0.012, 0.18)
            put(ellipse(W / 2 - dx, zf - 0.12 + dz, ra - 0.09, ra * 0.92 - 0.09, 18), "light", 0.035, 0.18)


def real_grille(c, b, P, W, ride, yb):
    """Calandres des gabarits : corners, hex, twin, pan, mouth, wide, oval, slot, tall, temple."""
    G = P["grille"]
    zn = P["nose"]
    metal = "metal" if "metal" in c.roles else "dark"
    y0, y1 = yb(0) - 1, yb(0.07)
    z0, z1 = ride + 0.26, zn - 0.22
    zc, h = (z0 + z1) / 2, max(0.4, z1 - z0)

    def put(poly, role, lift, mirror=False):
        b.patch(poly, "xz", y0, y1, role, lift=lift, th=0.06 if lift < 0.02 else 0.03, mirror=mirror)

    def sides(w=0.95, hh=0.48):
        b.patch(rrect(W / 2 - 1.05, ride + 0.55, w, hh, 0.2), "xz", y0, yb(0.035), "dark", lift=0.012, th=0.06, mirror=True)

    if G == "corners":   # moteur central : deux grandes entrées d'air en coin, fine fente au milieu
        put(chaikin([(0.95, ride + 0.28), (W / 2 - 0.35, ride + 0.36), (W / 2 - 0.3, ride + 0.98), (1.3, ride + 0.82)], 2), "dark", 0.012, True)
        put(rrect(0, ride + 0.42, 1.5, 0.2, 0.08), "dark", 0.012)
    elif G == "hex":   # grand hexagone d'un seul tenant
        w = W * 0.21
        poly = [(-w * 0.72, z0), (w * 0.72, z0), (w, zc), (w * 0.86, z1), (-w * 0.86, z1), (-w, zc)]
        put(grow(poly, 0.08), metal, 0.008)
        put(poly, "dark", 0.03)
        for k in (-1, 0, 1):
            put(rrect(0, zc + k * h * 0.25, w * 1.5, 0.04, 0.015), metal, 0.05)
        sides(0.8, 0.45)
    elif G == "twin":   # deux hautes ouvertures côte à côte
        for sx in (-1, 1):
            put(rrect(sx * 0.56, zc + 0.06, 1.0, h + 0.16, 0.28), metal, 0.008)
            put(rrect(sx * 0.56, zc + 0.06, 0.84, h, 0.22), "dark", 0.03)
        sides(0.8, 0.45)
    elif G == "pan":   # trapèze évasé vers le bas, lames verticales
        put(chaikin([(-W * 0.25, z0), (W * 0.25, z0), (W * 0.19, z1), (-W * 0.19, z1)], 1), "dark", 0.012)
        for k in range(-4, 5):
            put(rrect(k * 0.27, zc, 0.06, h * 0.78, 0.02), metal, 0.045)
        sides(0.75, 0.42)
    elif G == "mouth":   # large trapèze évasé vers le haut, lames horizontales
        put(chaikin([(-W * 0.2, z0), (W * 0.2, z0), (W * 0.31, z1), (-W * 0.31, z1)], 1), "dark", 0.012)
        for k in (-1, 0, 1):
            put(rrect(0, zc + k * h * 0.27, W * 0.4 + k * 0.5, 0.05, 0.02), metal, 0.045)
    elif G == "wide":   # bouche basse et large
        put(rrect(0, ride + 0.55, W * 0.6, 0.52, 0.22), "dark", 0.012)
        put(rrect(0, ride + 0.55, W * 0.5, 0.05, 0.02), metal, 0.045)
        sides(0.6, 0.38)
    elif G == "oval":   # bouche ovale
        put(ellipse(0, zc, W * 0.25 + 0.08, h * 0.5 + 0.08, 24), metal, 0.008)
        put(ellipse(0, zc, W * 0.25, h * 0.5, 24), "dark", 0.03)
        sides(0.7, 0.4)
    elif G == "slot":   # fine fente entre les phares, grande prise d'air dans le bouclier
        put(rrect(0, zn - 0.14, W * 0.33, 0.2, 0.06), "dark", 0.012)
        put(rrect(0, ride + 0.52, W * 0.46, 0.5, 0.12), "dark", 0.012)
        sides(0.75, 0.42)
    elif G in ("tall", "temple"):   # grande calandre droite : grillage serré ou larges lames
        wd = 2.2 if G == "tall" else 2.0
        top = zn - 0.02
        hh = top - z0
        put(rrect(0, (z0 + top) / 2, wd + 0.2, hh + 0.2, 0.12 if G == "tall" else 0.04), metal, 0.008)
        put(rrect(0, (z0 + top) / 2, wd, hh, 0.08 if G == "tall" else 0.02), "dark", 0.03)
        n = 5 if G == "tall" else 4
        step = wd / (2 * n + 1)
        for k in range(-n, n + 1):
            if G == "tall" and k == 0:
                put(rrect(0, (z0 + top) / 2, 0.12, hh, 0.02), metal, 0.05)
            else:
                put(rrect(k * step, (z0 + top) / 2, 0.05 if G == "tall" else step * 0.55, hh * 0.92, 0.015), metal, 0.045)
        sides(0.7, 0.36)


def real_face(c, b, P, W, yb, zf):
    """Faces avant des SUV et 4x4 des gabarits."""
    F = P["face"]
    metal = "metal" if "metal" in c.roles else "dark"
    y0, y1 = yb(0) - 1, yb(0.06)

    def put(poly, role, lift, mirror=False):
        b.patch(poly, "xz", y0, y1, role, lift=lift, th=0.06 if lift < 0.02 else 0.03, mirror=mirror)

    def lamp_round(x, z, ra, ring=True):
        if ring:
            put(ellipse(x, z, ra + 0.09, ra + 0.09, 18), metal, 0.014, True)
        put(ellipse(x, z, ra, ra, 18), "light", 0.04, True)

    def lamp_box(x, z, w, h):
        put(rrect(x, z, w + 0.2, h + 0.18, 0.1), "dark", 0.012, True)
        put(rrect(x, z, w, h, 0.07), "light", 0.035, True)

    def bars(wd, hh, n, zc=None):
        zc = zf if zc is None else zc
        put(rrect(0, zc, wd, hh, 0.14), "dark", 0.012)
        for k in range(n):
            put(rrect(0, zc - hh / 2 + hh * (k + 1) / (n + 1), wd - 0.2, 0.08, 0.03), P.get("grille_bar", "metal"), 0.04)

    if F == "g":   # phares ronds, petite calandre à trois barres
        bars(W * 0.42, 0.85, 3)
        lamp_round(W / 2 - 0.8, zf + 0.08, 0.4)
    elif F == "slots":   # cinq fentes verticales entre deux phares ronds
        for k in range(-2, 3):
            put(rrect(k * 0.5, zf + 0.05, 0.3, 0.9, 0.13), "dark", 0.012)
        lamp_round(W / 2 - 0.88, zf + 0.1, 0.42)
    elif F == "cross":   # énorme calandre barrée d'une croix
        put(rrect(0, zf - 0.05, W * 0.6, 1.2, 0.22), "dark", 0.012)
        put(rrect(0, zf - 0.05, W * 0.56, 0.15, 0.04), metal, 0.04)
        put(rrect(0, zf - 0.05, 0.17, 1.1, 0.04), metal, 0.04)
        lamp_box(W / 2 - 0.68, zf + 0.15, 0.78, 0.5)
    elif F == "roundbar":   # bandeau sombre sur toute la largeur, phares ronds aux bouts, barres lumineuses
        put(rrect(0, zf + 0.05, W * 0.92, 0.85, 0.22), "dark", 0.012)
        lamp_round(W / 2 - 0.85, zf + 0.05, 0.33)
        put(rrect(W / 2 - 1.65, zf + 0.05, 0.6, 0.1, 0.03), "light", 0.04, True)
        put(rrect(0, zf + 0.05, W * 0.3, 0.14, 0.04), metal, 0.04)
    elif F == "defender":   # blocs carrés avec un phare rond dedans, petite calandre
        put(rrect(W / 2 - 0.8, zf + 0.12, 0.98, 0.78, 0.16), "dark", 0.012, True)
        lamp_round(W / 2 - 0.86, zf + 0.16, 0.27, False)
        put(rrect(W / 2 - 0.42, zf - 0.1, 0.14, 0.14, 0.04), "light", 0.04, True)
        bars(W * 0.3, 0.34, 1, zf + 0.12)
        put(rrect(0, zf - 0.52, W * 0.5, 0.28, 0.08), "dark", 0.012)
    elif F == "twin":
        for sx in (-1, 1):
            put(rrect(sx * 0.62, zf - 0.02, 1.12, 1.05, 0.3), metal, 0.008)
            put(rrect(sx * 0.62, zf - 0.02, 0.96, 0.9, 0.24), "dark", 0.03)
        lamp_box(W / 2 - 0.72, zf + 0.22, 0.9, 0.28)
    elif F in ("hex", "hexlow"):
        w = W * (0.25 if F == "hex" else 0.3)
        za, zb_ = (zf - 0.62, zf + 0.42) if F == "hex" else (zf - 0.75, zf + 0.12)
        zm = (za + zb_) / 2
        poly = [(-w * 0.74, za), (w * 0.74, za), (w, zm), (w * 0.86, zb_), (-w * 0.86, zb_), (-w, zm)]
        put(grow(poly, 0.08), metal if F == "hex" else "dark", 0.008)
        put(poly, "dark", 0.03)
        for k in (-1, 0, 1):
            put(rrect(0, zm + k * (zb_ - za) * 0.25, w * 1.45, 0.05, 0.02), metal, 0.05)
        lamp_box(W / 2 - 0.78, zf + (0.24 if F == "hex" else 0.38), 0.95, 0.24 if F == "hex" else 0.16)
    elif F == "pan":
        put(chaikin([(-W * 0.26, zf - 0.6), (W * 0.26, zf - 0.6), (W * 0.2, zf + 0.42), (-W * 0.2, zf + 0.42)], 1), "dark", 0.012)
        for k in range(-4, 5):
            put(rrect(k * 0.3, zf - 0.09, 0.07, 0.8, 0.02), metal, 0.045)
        lamp_box(W / 2 - 0.74, zf + 0.22, 0.88, 0.3)
    elif F == "bars":   # large calandre à trois barres entre deux phares rectangulaires
        bars(W * 0.5, 0.9, 3)
        lamp_box(W / 2 - 0.72, zf + 0.12, 0.8, 0.46)
    elif F == "slim":   # fine calandre à deux barres, phares minces
        bars(W * 0.5, 0.36, 2, zf + 0.22)
        lamp_box(W / 2 - 0.72, zf + 0.22, 0.86, 0.24)
        put(rrect(0, zf - 0.5, W * 0.55, 0.26, 0.08), "dark", 0.012)
    elif F == "ovals":   # phares en amande hauts sur les ailes, large bouche basse
        put(ellipse(W / 2 - 0.85, zf + 0.3, 0.56, 0.4, 20), metal, 0.012, True)
        put(ellipse(W / 2 - 0.85, zf + 0.3, 0.45, 0.3, 20), "light", 0.035, True)
        bars(W * 0.6, 0.55, 2, zf - 0.38)


def sports(c, **kw):
    P = dict(SPORT)
    P.update(kw)
    P = real.apply(c, P, kw, real.SP)   # silhouette et signes distinctifs d'un vrai modèle (carmesh_real)
    L, W, r = P["L"], P["W"], P["r"]
    a0, a1 = P["axles"]
    ride = P["ride"]
    cw0, cw1, cw2, cw3 = P["cab_t"]
    top = [(0.0, P["nose"] - 0.12), (0.03, P["nose"]), (0.1, P["nose"] + (P["hood"] - P["nose"]) * 0.5),
           (a0, P["nose"] + (P["hood"] - P["nose"]) * 0.75), (P["cowl"], P["hood"]), (0.55, P["belt"] - 0.05), (P["deck"], P["belt"]),
           (0.94, P["tail"]), (0.985, P["tail"] - 0.06), (1.0, P["tail"] - 0.3)]
    bot = [(0.0, ride + 0.12), (0.03, ride), (0.88, ride), (0.96, ride + 0.1), (1.0, ride + 0.3)]
    b = Body(c, L, W, r, (a0, a1), ride, top=top, bot=bot, rs=(r, P.get("rr") or r), flare=P["flare"], round_=P["round_"], crown=P["crown"],
             shoulder=0.62, tumble=0.04, fender_h=P["fender_h"], fender_max=P.get("fender_max", 1.0), well_x=W / 2 - P["tw"] * 0.62, arch_gap=P["arch_gap"],
             width=[(0.0, 0.86), (0.04, 0.95), (0.12, 0.99), (0.5, 1.0), (0.9, 0.99), (0.97, 0.95), (1.0, 0.88)])
    b.bake()
    # habitacle
    hw = lambda t: b.hw(t) - P["flare"] * 0.6
    zt = lambda t: b.top(t)
    roof = P["roof"]
    fb = P["fastback"]
    secs = [(cw0, zt(cw0) - 0.35, zt(cw0) + 0.08, hw(cw0) * P["cab_w"][0] * 0.98, hw(cw0) * P["cab_w"][0] * 0.95),
            (cw1, zt(cw1) - 0.35, roof, hw(cw1) * P["cab_w"][0], hw(cw1) * P["cab_w"][1]),
            ((cw1 + cw2) / 2, zt((cw1 + cw2) / 2) - 0.35, roof + 0.04, hw((cw1 + cw2) / 2) * P["cab_w"][0], hw((cw1 + cw2) / 2) * P["cab_w"][1]),
            (cw2, zt(cw2) - 0.35, roof - 0.12, hw(cw2) * P["cab_w"][0], hw(cw2) * P["cab_w"][1] * 0.98),
            (cw2 + (cw3 - cw2) * (0.45 + 0.3 * fb), zt(cw3) - 0.35, roof - 0.45 - 0.5 * fb, hw(cw3) * P["cab_w"][0] * 0.97, hw(cw3) * P["cab_w"][1] * 0.94),
            (cw3, zt(cw3) - 0.35, zt(cw3) + 0.06, hw(cw3) * P["cab_w"][0] * 0.94, hw(cw3) * P["cab_w"][0] * 0.9)]
    cab = Cabin(c, b, secs, P["roof_role"] or "paint", round_=P["cab_round"])
    cab.bake()
    yb = b.y
    # vitres : pare-brise, latérales, lunette
    wz0 = zt(cw0) + 0.12
    ws = [(-hw(cw1) * P["cab_w"][1] * 0.86, roof - 0.16), (hw(cw1) * P["cab_w"][1] * 0.86, roof - 0.16),
          (hw(cw0) * P["cab_w"][0] * 0.9, wz0), (-hw(cw0) * P["cab_w"][0] * 0.9, wz0)]
    cab.patch(chaikin(ws, 1), "xz", yb(cw0 - 0.03), yb((cw0 + cw1) / 2 + 0.06), "glass", lift=0.01, th=0.04)
    ty = [(yb(cw0 + 0.045), wz0 + 0.05), (yb(cw1 + 0.02), roof - 0.18), (yb(cw2), roof - 0.28),
          (yb(cw2 + (cw3 - cw2) * 0.55), zt(cw3) + 0.35), (yb(cw2 + (cw3 - cw2) * 0.55), zt(cw3) + 0.12), (yb(cw0 + 0.1), zt(cw0) + 0.12)]
    cab.patch(chaikin(ty, 1), "yz", 0.2, W, "glass", lift=0.01, th=0.04, mirror=True)
    # montant B (sépare la vitre en deux)
    yB = yb(cw1 + (cw2 - cw1) * 0.62)
    cab.patch(rrect(yB, (roof + zt(cw2)) / 2, 0.22, roof - zt(cw2) + 0.2, 0.05), "yz", 0.2, W, cab.role, lift=0.022, th=0.03, mirror=True)
    rw = [(-hw(cw2) * P["cab_w"][1] * 0.8, roof - 0.2), (hw(cw2) * P["cab_w"][1] * 0.8, roof - 0.2),
          (hw(cw3) * P["cab_w"][0] * 0.78, zt(cw3) + 0.14), (-hw(cw3) * P["cab_w"][0] * 0.78, zt(cw3) + 0.14)]
    cab.patch(chaikin(rw, 1), "xz", yb(cw2 + 0.02), yb(cw3 + 0.02), "glass", lift=0.01, th=0.04)
    # phares
    zn = P["nose"]
    if P["head"] == "slit":
        poly = chaikin([(0.9, zn - 0.08), (W / 2 - 0.25, zn + 0.18), (W / 2 - 0.3, zn - 0.18), (1.1, zn - 0.32)], 2)
        b.patch(poly, "xz", yb(0) - 1, yb(0.07), "dark", lift=0.012, th=0.05, mirror=True)
        poly2 = chaikin([(1.05, zn - 0.1), (W / 2 - 0.4, zn + 0.1), (W / 2 - 0.42, zn - 0.08), (1.2, zn - 0.22)], 2)
        if P.get("finish", DETAIL):  # phare à LED : réflecteur chromé, signature lumineuse en sourcil
            b.patch(poly2, "xz", yb(0) - 1, yb(0.07), "metal" if "metal" in c.roles else "light", lift=0.026, th=0.03, mirror=True)
            b.patch(stroke([(1.0, zn - 0.02), (W / 2 - 0.42, zn + 0.13)], 0.09), "xz", yb(0) - 1, yb(0.07), "light", lift=0.045, th=0.03, mirror=True)
        else:
            b.patch(poly2, "xz", yb(0) - 1, yb(0.07), "light", lift=0.03, th=0.03, mirror=True)
    elif P["head"] == "round":
        b.patch(ellipse(W / 2 - 1.0, zn - 0.15, 0.48, 0.42, 20), "xz", yb(0) - 1, yb(0.12), "metal", lift=0.012, th=0.05, mirror=True)
        b.patch(ellipse(W / 2 - 1.0, zn - 0.15, 0.36, 0.31, 20), "xz", yb(0) - 1, yb(0.12), "light", lift=0.035, th=0.03, mirror=True)
    elif P["head"] == "angry":
        poly = chaikin([(0.85, zn + 0.02), (W / 2 - 0.2, zn + 0.22), (W / 2 - 0.28, zn - 0.05), (1.4, zn - 0.18), (0.9, zn - 0.2)], 2)
        b.patch(poly, "xz", yb(0) - 1, yb(0.14), "dark", lift=0.012, th=0.05, mirror=True)
        poly2 = chaikin([(1.0, zn - 0.0), (W / 2 - 0.36, zn + 0.13), (W / 2 - 0.4, zn - 0.0), (1.4, zn - 0.1)], 2)
        if P.get("finish", DETAIL):
            b.patch(poly2, "xz", yb(0) - 1, yb(0.14), "metal" if "metal" in c.roles else "light", lift=0.026, th=0.03, mirror=True)
            b.patch(stroke([(0.95, zn + 0.06), (W / 2 - 0.3, zn + 0.2)], 0.09), "xz", yb(0) - 1, yb(0.14), "light", lift=0.045, th=0.03, mirror=True)
        else:
            b.patch(poly2, "xz", yb(0) - 1, yb(0.14), "light", lift=0.03, th=0.03, mirror=True)
    else:
        real_head(c, b, P, W, yb)
    # calandre / prises d'air avant
    if isinstance(P["grille"], str):
        real_grille(c, b, P, W, ride, yb)
    elif P["grille"]:
        g = rrect(0, ride + 0.62, W * 0.42, 0.55, 0.22)
        b.patch(g, "xz", yb(0) - 1, yb(0.06), "dark", lift=0.012, th=0.06)
        b.patch(rrect(W / 2 - 1.05, ride + 0.55, 0.95, 0.48, 0.2), "xz", yb(0) - 1, yb(0.035), "dark", lift=0.012, th=0.06, mirror=True)
    if P["splitter"]:
        c.box((0, yb(0.0) + 0.15, ride + 0.05), (W * 0.9, 0.7, 0.12), "dark", bevel=0.05)
    # flancs : prise d'air, lignes de porte, bas de caisse
    if P["intake"]:
        ti = (cw2 + a1) / 2 - 0.02
        poly = chaikin([(yb(ti - 0.09), P["belt"] - 0.25), (yb(ti + 0.05), P["belt"] - 0.35), (yb(ti + 0.06), ride + 0.75), (yb(ti - 0.02), ride + 0.7)], 2)
        b.patch(poly, "yz", 0, W, "dark", lift=0.012, th=0.06, mirror=True)
    if P["seams"]:
        seams = [(cw0 + 0.01, cw0 + 0.02), ((cw1 + cw2) / 2 + 0.07, (cw1 + cw2) / 2 + 0.08)]
        if P["doors"] == 4:   # berline : porte avant, porte arrière
            tB = cw1 + (cw2 - cw1) * 0.62
            seams = [(cw0 + 0.01, cw0 + 0.02), (tB - 0.005, tB + 0.005), (cw2 + 0.035, cw2 + 0.045)]
        for (t0, t1) in seams:
            yy = (yb(t0) + yb(t1)) / 2
            b.patch(rrect(yy, (ride + P["belt"]) / 2 + 0.05, 0.05, P["belt"] - ride - 0.55, 0.02), "yz", 0, W, "dark", lift=0.005, th=0.02, mirror=True)
    if P["blade"]:   # lame latérale contrastée derrière la porte
        b.patch(chaikin(rrect(yb(cw2 + 0.045), (ride + P["belt"]) / 2 + 0.2, 0.95, P["belt"] - ride - 0.45, 0.25), 1), "yz", 0, W, "dark", lift=0.014, th=0.04, mirror=True)
    if P["side_strake"]:
        b.patch(rrect(yb((a0 + a1) / 2), ride + 0.5, yb(a1) - yb(a0) - 2.6 * r, 0.2, 0.08), "yz", 0, W, P["stripe_role"], lift=0.012, th=0.03, mirror=True)
    c.box((W / 2 - P["flare"] * 0.6 + 0.05, yb((a0 + a1) / 2), ride + 0.12), (0.2, yb(a1) - yb(a0) - 2 * r - 0.4, 0.22), "dark", bevel=0.08, mirror=True)
    if P["lower"]:
        b.patch(rrect(0, ride + 0.28, 40, 0.5, 0.1), "yz", 0, W, P["lower"], lift=0.008, th=0.03, mirror=True)
    # capot : ouïes, écope, bandes
    if P["vents"]:
        for k in (-1, 1):
            tv = (0.05 + P["cowl"]) / 2 + 0.03
            b.patch(chaikin(rrect(k * 1.0, yb(tv), 0.8, 1.2, 0.25), 1), "xy", 0, 10, "dark", lift=0.012, th=0.05)
    if P["scoop"]:
        tz = (P["cowl"] + 0.08) / 2
        zz = b.z_at(0, tz)
        c.box((0, yb(tz), zz + 0.12), (1.4, 1.9, 0.5), "paint", R=RX(-6), bevel=0.2)
        c.box((0, yb(tz) - 0.95, zz + 0.16), (1.1, 0.12, 0.3), "dark", bevel=0.05)
    if P["stripes"]:
        for (xc, ww) in P["stripes"]:
            poly = rrect(xc, 0, ww, L + 2, 0.02)
            b.patch(poly, "xy", 0, 10, P["stripe_role"], lift=0.008, th=0.03)
            cab.patch(poly, "xy", 0, 10, P["stripe_role"], lift=0.008, th=0.03)
    if P["hood_lines"]:
        for k in (-1, 1):
            b.patch(rrect(k * 0.9, yb(0.18), 0.06, yb(P["cowl"]) - yb(0.03), 0.02), "xy", 0, 10, "dark", lift=0.005, th=0.02)
    # rétros
    if P["mirrors"]:
        tm = cw0 + 0.035
        zm = zt(tm) + 0.3
        xm = hw(tm) * P["cab_w"][0] + 0.32
        c.box((xm, yb(tm), zm), (0.42, 0.32, 0.3), cab.role, bevel=0.12, mirror=True)
        c.box((xm - 0.22, yb(tm) + 0.08, zm - 0.12), (0.3, 0.12, 0.1), "dark", bevel=0.04, mirror=True)
    # arrière : feux, diffuseur, échappements
    zt_ = P["tail"]
    if P["tail_light"] == "bar":
        b.patch(rrect(0, zt_ - 0.32, W * 0.86, 0.3, 0.12), "xz", yb(0.85), yb(1) + 1, "dark", lift=0.012, th=0.05)
        b.patch(rrect(0, zt_ - 0.32, W * 0.8, 0.14, 0.06), "xz", yb(0.85), yb(1) + 1, "tail", lift=0.03, th=0.03)
    elif P["tail_light"] == "twin":
        b.patch(chaikin(rrect(W / 2 - 1.0, zt_ - 0.35, 1.3, 0.38, 0.15), 1), "xz", yb(0.85), yb(1) + 1, "tail", lift=0.02, th=0.04, mirror=True)
    elif P["tail_light"] == "round":
        for dx in (0.7, 1.6):
            b.patch(ellipse(W / 2 - dx, zt_ - 0.4, 0.3, 0.27, 16), "xz", yb(0.85), yb(1) + 1, "tail", lift=0.02, th=0.04, mirror=True)
    elif P["tail_light"] == "slim":
        b.patch(rrect(0, zt_ - 0.26, W * 0.84, 0.22, 0.09), "xz", yb(0.85), yb(1) + 1, "dark", lift=0.012, th=0.05)
        b.patch(rrect(0, zt_ - 0.26, W * 0.8, 0.08, 0.03), "xz", yb(0.85), yb(1) + 1, "tail", lift=0.03, th=0.03)
    elif P["tail_light"] == "tri":
        b.patch(rrect(W / 2 - 1.0, zt_ - 0.42, 1.4, 0.72, 0.1), "xz", yb(0.85), yb(1) + 1, "dark", lift=0.012, th=0.05, mirror=True)
        for dx in (0.58, 1.0, 1.42):
            b.patch(rrect(W / 2 - dx, zt_ - 0.42, 0.26, 0.56, 0.06), "xz", yb(0.85), yb(1) + 1, "tail", lift=0.03, th=0.03, mirror=True)
    elif P["tail_light"] == "round1":
        b.patch(ellipse(W / 2 - 1.0, zt_ - 0.4, 0.42, 0.38, 18), "xz", yb(0.85), yb(1) + 1, "dark", lift=0.012, th=0.05, mirror=True)
        b.patch(ellipse(W / 2 - 1.0, zt_ - 0.4, 0.32, 0.29, 18), "xz", yb(0.85), yb(1) + 1, "tail", lift=0.03, th=0.03, mirror=True)
    elif P["tail_light"] == "ovals":
        b.patch(ellipse(W / 2 - 0.95, zt_ - 0.42, 0.5, 0.3, 18), "xz", yb(0.85), yb(1) + 1, "tail", lift=0.02, th=0.04, mirror=True)
    if P["diffuser"]:
        c.box((0, yb(0.985), ride + 0.25), (W * 0.62, 0.7, 0.4), "dark", bevel=0.1)
        for k in range(-2, 3):
            c.box((k * 0.55, yb(1.0) + 0.05, ride + 0.25), (0.06, 0.5, 0.36), "dark", bevel=0.02)
    ex = P["exhaust"]
    exs = {"twin": [(W / 2 - 1.15,), (-(W / 2 - 1.15),)], "quad": [(W / 2 - 1.0,), (W / 2 - 1.45,), (-(W / 2 - 1.0),), (-(W / 2 - 1.45),)],
           "center": [(0.25,), (-0.25,)], "quad_center": [(0.22,), (-0.22,), (0.66,), (-0.66,)], "single": [(W / 2 - 1.2,)], None: []}[ex]
    for (xe,) in exs:
        c.emit("exhaust", (xe, yb(1.0) + 0.4, ride + 0.32), (0, 1, 0.15), size=0.5)
        c.cyl((xe, yb(1.0) + 0.05, ride + 0.32), 0.19, 0.6, "metal", "Y", 16, 0.04)
        c.cyl((xe, yb(1.0) + 0.32, ride + 0.32), 0.13, 0.1, "dark", "Y", 16, 0.0)
    # aileron
    if P["wing"] == "gt":
        c.wing(yb(0.94), zt_ + P["wing_h"], W * 0.92, 1.15, P["wing_role"], posts_role="dark", post_h=P["wing_h"] + 0.05)
    elif P["wing"] == "swan":
        c.wing(yb(0.95), zt_ + P["wing_h"], W * 0.94, 1.15, P["wing_role"], posts_role="dark", post_h=P["wing_h"] + 0.1, swan=True)
    elif P["wing"] == "duck":
        c.prism(chaikin([(yb(0.9), zt_ - 0.05), (yb(1.0) + 0.15, zt_ + 0.25), (yb(1.0) + 0.1, zt_ - 0.1)], 1), "yz", -W * 0.42, W * 0.42, P["wing_role"], bevel=0.06)
    # écope de toit, dérive
    if P["roof_scoop"]:
        tr = (cw1 + cw2) / 2
        zr = cab.z_at(0, tr) or roof
        c.box((0, yb(tr) + 0.25, zr + 0.1), (1.0, 1.8, 0.36), P["roof_role"] or "paint", bevel=0.14)
        c.box((0, yb(tr) - 0.68, zr + 0.12), (0.8, 0.1, 0.22), "dark", bevel=0.04)
    if P["fin"]:
        c.prism([(yb(cw2 - 0.02), roof - 0.3), (yb(0.95), zt_ + 0.72), (yb(0.955), zt_ - 0.1), (yb(cw2 + 0.1), zt(cw3) - 0.1)], "yz", -0.05, 0.05, "dark", bevel=0.02)
    # finitions (18/12) : joints de vitres, essuie-glaces, poignées, ligne de caisse, plaques, projecteurs...
    if P.get("finish", DETAIL):
        finish_sport(c, b, cab, P, dict(W=W, r=r, ride=ride, yb=yb, zt=zt, hw=hw, a0=a0, a1=a1, ws=ws, ty=ty, rw=rw))
    # roues
    rr = P["rr"] or r
    for (t, rad) in ((a0, r), (a1, rr)):
        for sx in (-1, 1):
            wheel(c, sx * (W / 2 - P["tw"] / 2 - 0.02), yb(t), rad, P["tw"], style=P["rim_style"], spokes=P["spokes"], caliper="caliper")
    b.cleanup()
    cab.cleanup()
    return b, cab, P


# ------------------------------------------------------------------ finitions réalistes (18/12)
PLATE = (236, 236, 226)


def ensure_role(c, name, rgb, mat="P"):
    if name not in c.roles:
        c.role(name, rgb, mat)
    return name


def grow(poly, d):
    """Agrandit un polygone 2D de d autour de son centre (joints autour des vitres)."""
    cx = sum(p[0] for p in poly) / len(poly)
    cy = sum(p[1] for p in poly) / len(poly)
    out = []
    for (u, v) in poly:
        du, dv = u - cx, v - cy
        n = math.hypot(du, dv) or 1.0
        out.append((u + du / n * d, v + dv / n * d))
    return out


def surf_y(b, x, z, front=True, normal=False):
    """Point de la caisse en (x, z), vu de l'avant ou de l'arrière (None si rien)."""
    o = (x, b.y(0) - 8, z) if front else (x, b.y(1) + 8, z)
    loc, nor = b.hit(o, (0, 1, 0) if front else (0, -1, 0), 30)
    return (loc, nor) if normal else loc


def plate(c, x, y, z, front, w=1.5, h=0.44):
    """Plaque d'immatriculation verticale : cadre sombre, fond clair, cinq caractères en relief."""
    ensure_role(c, "plate", PLATE, "P")
    s = -1 if front else 1   # vers l'extérieur
    c.box((x, y + s * 0.03, z), (w + 0.12, 0.08, h + 0.1), "dark", bevel=0.03, seg=1)
    c.box((x, y + s * 0.07, z), (w, 0.05, h), "plate", bevel=0.02, seg=1)
    for k in range(6):
        c.box((x - w * 0.35 + k * w * 0.14 + (0.04 if k > 1 else 0), y + s * 0.095, z - 0.01), (w * 0.07, 0.025, h * 0.46), "dark", bevel=0.0)


def lens(c, loc, nor, rad, ring="metal", glow="light", lift=0.05):
    """Projecteur : bague chromée et lentille lumineuse, posés à plat sur la surface (normale nor)."""
    R = nor.to_track_quat("Z", "Y").to_matrix()
    c.cyl(tuple(loc + nor * (lift + 0.03)), rad * 1.45, 0.07, ring, "Z", 12, 0.02, R=R)
    c.cyl(tuple(loc + nor * (lift + 0.07)), rad, 0.05, glow, "Z", 12, 0.0, R=R)


def wipers(c, cab, y, xs=(-0.95, 0.45), span=1.3):
    for x in xs:
        loc, _ = cab.hit((x, y, 30), (0, 0, -1))
        if loc:
            c.box((x, loc.y, loc.z + 0.05), (span, 0.07, 0.06), "dark", R=RY(7), bevel=0.02, seg=1)


def finish_sport(c, b, cab, P, g):
    W, r, ride, yb = g["W"], g["r"], g["ride"], g["yb"]
    cw0, cw1, cw2, cw3 = P["cab_t"]
    roof, zn, ztl, belt = P["roof"], P["nose"], P["tail"], P["belt"]
    metal = "metal" if "metal" in c.roles else "dark"
    light = "light" if "light" in c.roles else None
    # joints sombres autour des vitres (pare-brise, latérales, lunette)
    cab.patch(chaikin(grow(g["ws"], 0.09), 1), "xz", yb(cw0 - 0.03), yb((cw0 + cw1) / 2 + 0.06), "dark", lift=0.006, th=0.03)
    cab.patch(chaikin(grow(g["ty"], 0.08), 1), "yz", 0.2, W, "dark", lift=0.006, th=0.03, mirror=True)
    cab.patch(chaikin(grow(g["rw"], 0.08), 1), "xz", yb(cw2 + 0.02), yb(cw3 + 0.02), "dark", lift=0.006, th=0.03)
    # lignes d'ouvrant : capot et coffre (fins joints sombres)
    xo = min(g["hw"](0.12), g["hw"](cw0)) * 0.7
    if P["cowl"] > 0.2:
        b.patch(stroke([(xo, yb(0.035)), (xo, yb(cw0) - 0.25), (-xo, yb(cw0) - 0.25), (-xo, yb(0.035))], 0.05), "xy", 0, 10, "dark", lift=0.012, th=0.035)
    if 1 - cw3 > 0.08:
        xr = g["hw"](cw3 + 0.04) * 0.68
        b.patch(stroke([(xr, yb(0.985)), (xr, yb(cw3) + 0.3), (-xr, yb(cw3) + 0.3), (-xr, yb(0.985))], 0.05), "xy", 0, 10, "dark", lift=0.012, th=0.035)
    # essuie-glaces au pied du pare-brise
    wipers(c, cab, yb(cw0) + 0.22)
    # poignées de porte
    tdoor = (cw1 + cw2) / 2 + 0.03
    zh = belt - 0.32
    xh = b.x_at(tdoor, zh)
    c.box((xh + 0.02, yb(tdoor), zh), (0.1, 0.5, 0.11), metal, bevel=0.04, seg=2, mirror=True)
    # ligne de caisse en relief sur les flancs (accroche la lumière)
    y0, y1 = yb(g["a0"]) + r + 0.7, yb(g["a1"]) - r - 0.7
    if y1 - y0 > 1.5:
        zl = (ride + belt) / 2 + 0.3
        b.patch(rrect((y0 + y1) / 2, zl, y1 - y0, 0.07, 0.03), "yz", 0, W, "paint", lift=0.02, th=0.035, mirror=True)
    # phares : projecteurs
    if light:
        spots = []
        if P["head"] == "slit":
            spots = [(W / 2 - 0.75, zn - 0.03, 0.075), (1.45, zn - 0.12, 0.07)]
        elif P["head"] == "angry":
            spots = [(W / 2 - 0.75, zn + 0.06, 0.075), (1.5, zn - 0.05, 0.07)]
        for (x, z, rad) in spots:
            for sx in (1, -1):
                loc, nor = surf_y(b, sx * x, z, normal=True)
                if loc and nor.y < -0.3:
                    lens(c, loc, nor, rad, metal, light)
    if P["doors"] == 4:   # poignée de la porte arrière
        td2 = cw2 + 0.0
        c.box((b.x_at(td2, zh) + 0.02, yb(td2), zh), (0.1, 0.5, 0.11), metal, bevel=0.04, seg=2, mirror=True)
    # calandre : lames chromées et écusson
    if P["grille"] is True:
        for k in (-1, 1):
            b.patch(rrect(0, ride + 0.62 + k * 0.13, W * 0.38, 0.05, 0.02), "xz", yb(0) - 1, yb(0.06), metal, lift=0.07, th=0.03)
        b.patch(ellipse(0, ride + 1.02, 0.24, 0.15, 14), "xz", yb(0) - 1, yb(0.06), metal, lift=0.02, th=0.03)
    # plaques avant et arrière
    loc = surf_y(b, 0, ride + 0.4)
    if loc and P["plates"][0]:
        plate(c, 0, loc.y, ride + 0.4, True)
    zr = (ride + 0.45 + ztl - 0.5) / 2
    loc = surf_y(b, 0, zr, False)
    if loc and P["plates"][1]:
        plate(c, 0, loc.y, zr, False)
    # troisième feu stop en haut de la lunette, feux de recul
    if "tail" in c.roles:
        cab.patch(rrect(0, roof - 0.1, 0.9, 0.07, 0.03), "xz", yb(cw2 + 0.02), yb(cw3 + 0.02), "tail", lift=0.05, th=0.02)
    if light and P["tail_light"] == "bar":
        b.patch(rrect(W / 2 - 1.3, ztl - 0.6, 0.45, 0.1, 0.04), "xz", yb(0.85), yb(1) + 1, light, lift=0.02, th=0.03, mirror=True)
    # antenne « aileron de requin »
    tA = cw2 - 0.03
    zA = cab.z_at(0, tA)
    c.prism(chaikin([(yb(tA) - 0.3, zA - 0.03), (yb(tA) + 0.25, zA - 0.03), (yb(tA) + 0.18, zA + 0.2)], 1), "yz", -0.06, 0.06, "dark", bevel=0.02)


# ------------------------------------------------------------------ voitures
def glacier_drift():
    c = Car("glacier_drift", "Glacier Drift", "Rare", 2, 100, 1.0)
    base_roles(c, (150, 205, 235), rim=(30, 32, 38), rim_mat="P", caliper=(60, 220, 255))
    c.role("accent", (235, 248, 255), "P")
    c.role("glow", (80, 230, 255), "N")
    b, cab, P = sports(c, L=12.0, W=5.9, head="slit",
                       wing="swan", wing_h=0.85, wing_role="dark", exhaust="twin", stripes=None, spokes=6)
    # givre : taches claires sur le capot et les flancs
    for (t, z, s) in ((0.45, 1.3, 0.7), (0.62, 1.05, 0.45)):
        b.patch(chaikin(ellipse(b.y(t), z, s, s * 0.4, 7), 2), "yz", 0, 10, "accent", lift=0.008, th=0.02, mirror=True)
    # lisière lumineuse des jantes
    return c


def red_rock_v8():
    c = Car("red_rock_v8", "Red Rock V8", "Rare", 1, 100, 1.0)
    base_roles(c, (178, 30, 34), rim=(200, 206, 214), caliper=(30, 30, 34))
    c.role("accent", (246, 246, 248), "P")
    b, cab, P = sports(c, L=13.4, W=6.0, r=1.25, rr=1.35, tw=1.25, axles=(0.2, 0.8), nose=1.75, hood=2.2, cowl=0.42,
                       belt=2.35, deck=0.82, tail=2.3, round_=0.25, flare=0.32, cab_t=(0.4, 0.5, 0.66, 0.84),
                       roof=3.45, cab_w=(0.8, 0.66), fastback=0.6, head="round", tail_light="bar", grille=True,
                       splitter=False, intake=False, wing="duck", wing_role="paint", exhaust=None, diffuser=False,
                       stripes=[(0.55, 0.42), (-0.55, 0.42)], rim_style="dish", spokes=5)
    yb = b.y
    # compresseur chromé qui sort du capot
    tz = 0.26
    zz = b.z_at(0, tz)
    c.box((0, yb(tz), zz + 0.25), (1.5, 1.6, 0.55), "metal", bevel=0.15)
    c.box((0, yb(tz), zz + 0.65), (1.2, 1.2, 0.4), "metal", bevel=0.12)
    for k in range(3):
        c.box((0, yb(tz) - 0.45 + k * 0.45, zz + 0.95), (1.3, 0.16, 0.22), "dark", bevel=0.05)
    c.box((0, yb(tz) - 0.1, zz + 1.2), (0.9, 0.8, 0.4), "metal", bevel=0.15)
    # pare-chocs chromés
    c.box((0, yb(0) - 0.15, P["ride"] + 0.45), (P["W"] * 0.92, 0.35, 0.36), "metal", bevel=0.15)
    c.box((0, yb(1) + 0.15, P["ride"] + 0.45), (P["W"] * 0.92, 0.35, 0.36), "metal", bevel=0.15)
    # échappements latéraux
    for sx in (-1, 1):
        c.tube([(sx * 3.0, yb(0.34), 0.45), (sx * 3.15, yb(0.4), 0.42), (sx * 3.15, yb(0.62), 0.42)], 0.16, "metal", fillet=0.3)
    return c


def pickup(c, P):
    """Pick-up / 4x4 : caisse haute et carrée, cabine, benne creusée."""
    real.apply(c, P, dict(P), real.TR)   # SUV et 4x4 inspirés de vrais modèles : P est modifié sur place, la voiture y lit ses cotes pour son décor
    L, W, r = P["L"], P["W"], P["r"]
    a0, a1 = P["axles"]
    ride = P["ride"]
    belt = P["belt"]
    top = P.get("top") or [(0.0, belt - 0.5), (0.03, belt - 0.1), (0.1, belt), (0.3, belt + 0.12), (0.5, belt + 0.15), (0.97, belt + 0.12), (1.0, belt - 0.1)]
    bot = [(0.0, ride + 0.5), (0.04, ride + 0.15), (0.1, ride), (0.92, ride), (0.97, ride + 0.2), (1.0, ride + 0.45)]
    b = Body(c, L, W, r, (a0, a1), ride, top=top, bot=bot, rs=(r, P.get("rr") or r), width=[(0.0, 0.9), (0.04, 0.98), (0.5, 1.0), (0.96, 0.99), (1.0, 0.94)],
             flare=P.get("flare", 0.35), round_=P.get("round_", 0.12), crown=0.02, shoulder=0.72, tumble=0.02, crease=0.85, arch_gap=0.32,
             extra_arches=P.get("extra_arches", ()), well_x=W / 2 - P["tw"] * 0.7, mat_role=P.get("body_role", "paint"))
    if P.get("bed", True):
        tb0 = P["cab_t"][3] + 0.02
        y0, y1 = b.y(tb0), b.y(0.975)
        b.cut_box(((0, (y0 + y1) / 2, belt + 1.2)), (W - 0.8, y1 - y0, 2.2), "dark", bevel=0.12)
    b.bake()
    t0, t1, t2, t3 = P["cab_t"]
    roof = P["roof"]
    hw = lambda t: b.hw(t) - P.get("flare", 0.35) * 0.7
    zt = lambda t: b.top(t)
    secs = [(t0, zt(t0) - 0.3, zt(t0) + 0.1, hw(t0) * 0.92, hw(t0) * 0.9),
            (t1, zt(t1) - 0.3, roof, hw(t1) * 0.93, hw(t1) * 0.86),
            ((t1 + t2) / 2, zt(t1) - 0.3, roof + 0.03, hw(t1) * 0.93, hw(t1) * 0.86),
            (t2, zt(t2) - 0.3, roof - 0.3 * P.get("rake", 0), hw(t2) * 0.93, hw(t2) * 0.86),
            (t3, zt(t3) - 0.3, roof - 0.15 - P.get("rake", 0), hw(t3) * 0.93, hw(t3) * 0.88)]
    roof_role = P.get("roof_role") or "paint"
    if roof_role == "roofw":
        ensure_role(c, "roofw", (238, 238, 232), "P")
    elif roof_role not in c.roles:
        roof_role = "paint"
    cab = Cabin(c, b, secs, roof_role, round_=0.08 if P.get("boxy") else 0.25, crease=0.8)
    cab.bake()
    yb = b.y
    zb_ = zt(t0) + 0.14
    ws = [(-hw(t1) * 0.76, roof - 0.18), (hw(t1) * 0.76, roof - 0.18), (hw(t0) * 0.8, zb_), (-hw(t0) * 0.8, zb_)]
    cab.patch(chaikin(ws, 1), "xz", yb(t0 - 0.03), yb((t0 + t1) / 2 + 0.03), "glass", lift=0.01, th=0.04)
    for (u0, u1) in ((t1 + 0.012, (t1 + t2) / 2 - 0.012), ((t1 + t2) / 2 + 0.012, t2 + (t3 - t2) * 0.55)):
        poly = rrect((yb(u0) + yb(u1)) / 2, (zt(t1) + 0.15 + roof - 0.15) / 2, yb(u1) - yb(u0), roof - zt(t1) - 0.4, 0.12)
        cab.patch(poly, "yz", 0.2, W, "glass", lift=0.01, th=0.04, mirror=True)
    rw = rrect(0, (zt(t3) + roof) / 2, hw(t3) * 1.4, roof - zt(t3) - 0.45, 0.12)
    cab.patch(rw, "xz", yb(t3 - 0.04), yb(t3) + 1, "glass", lift=0.01, th=0.04)
    # face avant : calandre à barreaux, phares carrés, pare-chocs
    zf = belt - 0.55
    if isinstance(P.get("face", True), str):
        real_face(c, b, P, W, yb, zf)
    elif P.get("face", True):  # face=False : la voiture dessine sa propre face avant
        b.patch(rrect(0, zf, W * 0.58, 0.95, 0.15), "xz", yb(0) - 1, yb(0.05), "dark", lift=0.012, th=0.06)
        for k in range(3):
            b.patch(rrect(0, zf - 0.28 + k * 0.28, W * 0.54, 0.09, 0.04), "xz", yb(0) - 1, yb(0.05), P.get("grille_bar", "metal"), lift=0.04, th=0.03)
        b.patch(rrect(W / 2 - 0.72, zf + 0.05, 0.95, 0.55, 0.14), "xz", yb(0) - 1, yb(0.06), "dark", lift=0.012, th=0.06, mirror=True)
        b.patch(rrect(W / 2 - 0.72, zf + 0.05, 0.75, 0.38, 0.12), "xz", yb(0) - 1, yb(0.06), "light", lift=0.035, th=0.03, mirror=True)
    c.box((0, yb(0) - 0.2, ride + 0.42), (W * 0.98, 0.6, 0.55), P.get("bumper", "dark"), bevel=0.18)
    c.box((0, yb(1) + 0.2, ride + 0.42), (W * 0.98, 0.6, 0.5), P.get("bumper", "dark"), bevel=0.18)
    # feux arrière : verticaux (d'origine), bandeau fin, blocs horizontaux ou petits feux bas
    TF = P.get("tail_face", "vert")
    if TF == "slim":
        b.patch(rrect(0, belt - 0.2, W * 0.86, 0.24, 0.08), "xz", yb(0.9), yb(1) + 1, "dark", lift=0.012, th=0.05)
        b.patch(rrect(0, belt - 0.2, W * 0.82, 0.09, 0.03), "xz", yb(0.9), yb(1) + 1, "tail", lift=0.03, th=0.03)
    elif TF == "twin":
        b.patch(rrect(W / 2 - 0.8, belt - 0.3, 1.2, 0.4, 0.12), "xz", yb(0.9), yb(1) + 1, "tail", lift=0.02, th=0.04, mirror=True)
    elif TF == "low":
        b.patch(rrect(W / 2 - 0.5, ride + 1.15, 0.5, 0.5, 0.1), "xz", yb(0.9), yb(1) + 1, "tail", lift=0.02, th=0.04, mirror=True)
    else:
        b.patch(rrect(W / 2 - 0.3, belt - 0.4, 0.4, 0.8, 0.12), "xz", yb(0.9), yb(1) + 1, "tail", lift=0.02, th=0.04, mirror=True)
    if P.get("spare"):   # roue de secours sur la porte arrière
        zs = belt + 0.15
        c.cyl((0, yb(1) + 0.38, zs), r * 0.86, 0.6, "tyre", "Y", 28, 0.12)
        c.cyl((0, yb(1) + 0.62, zs), r * 0.5, 0.16, "metal" if "metal" in c.roles else "dark", "Y", 20, 0.04)
    if P.get("blinkers") and "light" in c.roles:   # clignotants posés sur les ailes avant
        c.box((W / 2 - 0.62, yb(0.055), belt + 0.16), (0.3, 0.55, 0.2), "light", bevel=0.07, mirror=True)
    # élargisseurs d'ailes (arcs sombres)
    for t in (a0, a1) + tuple(P.get("extra_arches", ())):
        arc = []
        R1, R2 = r + 0.32, r + 0.62
        for k in range(15):
            a = math.radians(-10 + 200 * k / 14)
            arc.append((yb(t) + R1 * math.cos(a), r + R1 * math.sin(a)))
        for k in range(15):
            a = math.radians(190 - 200 * k / 14)
            arc.append((yb(t) + R2 * math.cos(a), r + R2 * math.sin(a) * 0.95))
        c.prism(arc, "yz", W / 2 - P.get("flare", 0.35) - 0.05, W / 2 + 0.18, P.get("flares_role", "dark"), bevel=0.08, mirror=True)
    # marchepied, rétros
    if P.get("steps", True):
        c.box((W / 2 - 0.1, yb((a0 + a1) / 2), ride + 0.05), (0.5, yb(a1) - yb(a0) - 2.6 * r, 0.16), "dark", bevel=0.06, mirror=True)
    tm = t0 + 0.03
    c.box((hw(tm) * 0.95 + 0.45, yb(tm), zt(tm) + 0.45), (0.25, 0.4, 0.6), "dark", bevel=0.1, mirror=True)
    # finitions (18/12) : joints de vitres, essuie-glaces, poignées, plaques, projecteurs, 3e feu stop
    if P.get("finish", DETAIL):
        metal = "metal" if "metal" in c.roles else "dark"
        cab.patch(chaikin(grow(ws, 0.09), 1), "xz", yb(t0 - 0.03), yb((t0 + t1) / 2 + 0.03), "dark", lift=0.006, th=0.03)
        for (u0, u1) in ((t1 + 0.012, (t1 + t2) / 2 - 0.012), ((t1 + t2) / 2 + 0.012, t2 + (t3 - t2) * 0.55)):
            poly = rrect((yb(u0) + yb(u1)) / 2, (zt(t1) + 0.15 + roof - 0.15) / 2, yb(u1) - yb(u0) + 0.16, roof - zt(t1) - 0.24, 0.14)
            cab.patch(poly, "yz", 0.2, W, "dark", lift=0.006, th=0.03, mirror=True)
        wipers(c, cab, yb(t0) + 0.25, xs=(-1.05, 0.5), span=1.5)
        for tdoor in ((t1 + t2) / 2 - 0.02, t2 + (t3 - t2) * 0.35):
            zh = belt - 0.35
            c.box((b.x_at(tdoor, zh) + 0.02, yb(tdoor), zh), (0.1, 0.5, 0.12), metal, bevel=0.04, seg=2, mirror=True)
        if P.get("face", True) is True and "light" in c.roles:
            for sx in (1, -1):
                loc, nor = surf_y(b, sx * (W / 2 - 0.85), zf + 0.05, normal=True)
                if loc and nor.y < -0.3:
                    lens(c, loc, nor, 0.12, metal, "light", lift=0.06)
        plate(c, 0, yb(0) - 0.5, ride + 0.42, True)
        plate(c, 0, yb(1) + 0.5, ride + 0.42, False)
        if "tail" in c.roles:
            cab.patch(rrect(0, roof - 0.12, 0.9, 0.08, 0.03), "xz", yb(t3 - 0.04), yb(t3) + 1, "tail", lift=0.05, th=0.02)
    # roues tout-terrain (wheels=False : la voiture pose ses propres roues)
    for t in ((a0, a1) if P.get("wheels", True) else ()):
        for sx in (-1, 1):
            wheel(c, sx * (W / 2 - P["tw"] / 2 + 0.12), yb(t), r, P["tw"], style=P.get("wheel_style", "offroad"), spokes=6, rim="rim", disc=None)
    b.cleanup()
    cab.cleanup()
    return b, cab


def canyon_runner():
    c = Car("canyon_runner", "Canyon Runner", "Common", 1, 50, 1.15)
    base_roles(c, (232, 116, 40), rim=(60, 62, 70), rim_mat="P")
    P = dict(L=14.2, W=6.6, r=1.55, tw=1.4, axles=(0.17, 0.79), ride=1.0, belt=3.35, roof=5.4, cab_t=(0.3, 0.38, 0.52, 0.6))
    b, cab = pickup(c, P)
    yb = b.y
    # barre de phares sur le toit, roue de secours dans la benne
    roof = P["roof"]
    c.box((0, yb(0.385), roof + 0.25), (3.4, 0.4, 0.3), "dark", bevel=0.1)
    for k in range(4):
        x = -1.2 + k * 0.8
        c.box((x, yb(0.385), roof + 0.6), (0.55, 0.4, 0.45), "dark", bevel=0.12)
        c.cyl((x, yb(0.385) - 0.22, roof + 0.6), 0.18, 0.06, "light", "Y", 14, 0.0)
    wheel(c, 0, yb(0.8), 1.1, 0.8, style="offroad", rim="rim", disc=None, z=P["belt"] + 0.4) if False else None
    c.lathe([(0.0, -0.4), (1.0, -0.4), (1.15, -0.25), (1.15, 0.25), (1.0, 0.4), (0.0, 0.4)], (0, yb(0.78), P["belt"] - 0.1), "tyre", axis="Z", segs=24)
    c.cyl((0, yb(0.78), P["belt"] + 0.32), 0.65, 0.08, "rim", "Z", 20, 0.02)
    # pare-buffle avant
    c.tube([(-2.2, yb(0) - 0.45, P["ride"] + 0.65), (-2.2, yb(0) - 0.6, P["belt"] - 0.2), (2.2, yb(0) - 0.6, P["belt"] - 0.2), (2.2, yb(0) - 0.45, P["ride"] + 0.65)], 0.12, "dark", fillet=0.4)
    c.box((0, yb(0) - 0.5, P["ride"] + 0.3), (0.8, 0.3, 0.25), (c.role("hook", (220, 40, 40), "P")), bevel=0.08)
    return c




# ------------------------------------------------------------------ décors (motifs, ailes, halos...)
def look_R(d, up=(0, 0, 1)):
    """Rotation 3x3 dont l'axe Z local suit la direction d."""
    z = Vector(d).normalized()
    upv = Vector(up)
    if abs(z.dot(upv)) > 0.98:
        upv = Vector((1, 0, 0))
    x = upv.cross(z).normalized()
    y = z.cross(x)
    return Matrix((x, y, z)).transposed()


def side_cracks(c, b, role, n=8, seed=1, w=0.09, z0=None, z1=None, t0=0.08, t1=0.92, top=0):
    """Fissures (lave, énergie) sur les flancs et le capot : traits brisés posés sur la caisse."""
    rng = random.Random(seed)
    z0 = b.ride + 0.35 if z0 is None else z0
    z1 = (b.top(0.5) - 0.2) if z1 is None else z1
    for sd in (1, -1):
        for k in range(n):
            t = t0 + (t1 - t0) * (k + rng.random() * 0.7) / n
            y, z = b.y(t), z0 + (z1 - z0) * rng.random()
            pts = [(y, z)]
            ang = rng.uniform(-0.8, 0.8)
            for _ in range(rng.randint(3, 5)):
                ang += rng.uniform(-1.0, 1.0)
                y += math.cos(ang) * rng.uniform(0.35, 0.6)
                z = max(z0, min(z1, z + math.sin(ang) * rng.uniform(0.25, 0.45)))
                pts.append((y, z))
            a0, a1 = (0, b.W) if sd > 0 else (-b.W, 0)
            b.patch(stroke(pts, w), "yz", a0, a1, role, lift=0.012, th=0.03)
    for k in range(top):
        t = 0.05 + 0.25 * rng.random() if k % 2 == 0 else 0.82 + 0.12 * rng.random()
        x, y = rng.uniform(-b.W * 0.35, b.W * 0.35), b.y(t)
        pts = [(x, y)]
        ang = rng.uniform(0, 6.28)
        for _ in range(rng.randint(3, 5)):
            ang += rng.uniform(-1.0, 1.0)
            x = max(-b.W * 0.42, min(b.W * 0.42, x + math.cos(ang) * 0.5))
            y += math.sin(ang) * 0.5
            pts.append((x, y))
        b.patch(stroke(pts, w), "xy", 0, 12, role, lift=0.012, th=0.03)


def blobs(c, b, role, spots, plane="yz", lift=0.01, mirror=True, seed=3):
    """Taches organiques (givre, tourbillons, coulures) : spots = [(u, v, rayon_u, rayon_v), ...]."""
    rng = random.Random(seed)
    for (u, v, ru, rv) in spots:
        pts = []
        n = 9
        for k in range(n):
            a = 2 * math.pi * k / n
            f = 0.75 + 0.45 * rng.random()
            pts.append((u + ru * f * math.cos(a), v + rv * f * math.sin(a)))
        poly = chaikin(pts, 2)
        if plane == "yz":
            b.patch(poly, "yz", 0, b.W, role, lift=lift, th=0.03, mirror=mirror)
        else:
            b.patch(poly, "xy", 0, 14, role, lift=lift, th=0.03)


def sparkles(c, b, role, n=24, seed=5, size=(0.06, 0.12), targets=None):
    """Petits éclats (étoiles, paillettes) posés sur la carrosserie par lancer de rayons."""
    rng = random.Random(seed)
    targets = targets or [b]
    placed = 0
    tries = 0
    while placed < n and tries < n * 8:
        tries += 1
        tg = rng.choice(targets)
        t = rng.uniform(0.05, 0.95)
        if rng.random() < 0.55:
            x = rng.uniform(-b.W * 0.45, b.W * 0.45)
            loc, nor = tg.hit((x, b.y(t), 20), (0, 0, -1))
        else:
            sd = rng.choice((-1, 1))
            loc, nor = tg.hit((sd * 20, b.y(t), rng.uniform(b.ride + 0.4, b.top(t) - 0.1)), (-sd, 0, 0))
        if not loc:
            continue
        s = rng.uniform(*size)
        p = loc + nor * 0.02
        R = look_R(nor)
        with c.fixed():
            c.box(tuple(p), (s * 2.4, s * 0.55, 0.06), role, R=R @ RZ(rng.uniform(0, 90)), bevel=0.02, seg=1)
            c.box(tuple(p), (s * 0.55, s * 2.4, 0.06), role, R=R @ RZ(rng.uniform(0, 90)), bevel=0.02, seg=1)
        placed += 1


def angel_wings(c, root, span, rise, role, tip_role=None, n=7, back=1.6, th=0.16, sweep=0.0, out=12):
    """Ailes d'ange : plumes arrondies en éventail, de la racine (sur le flanc) vers le haut et l'arrière.
    span : longueur de la plus grande plume ; rise : inutilisé (compatibilité) ; out : ouverture vers l'extérieur."""
    _ = (rise, sweep, back)
    rx_, ry_, rz_ = root
    o = math.radians(out)
    for sd in (1, -1):
      with c.anim("wing", "flap", (rx_ * sd, ry_, rz_), (0, 1, 0), amp=16, speed=2.4, dir=sd):
        S = Matrix.Diagonal((sd, 1, 1))
        for row in range(2):
            m = n if row == 0 else n - 1
            for k in range(m):
                u = k / max(1, m - 1)
                fan = math.radians(14 + 72 * u) if row == 0 else math.radians(20 + 64 * u)
                d = Vector((math.sin(o), math.cos(fan), math.sin(fan))).normalized()
                ln = span * (1.0 - 0.45 * u) * (1.0 if row == 0 else 0.58)
                w = 0.5 * (1.0 - 0.25 * u) * (1.0 if row == 0 else 1.15)
                p0 = Vector((rx_, ry_, rz_))
                cen = p0 + d * (ln / 2 + 0.15)
                R = look_R(d, up=(1, 0, 0))
                rl = tip_role if (tip_role and row == 1) else role
                cc = (cen.x * sd, cen.y, cen.z)
                c.box(cc, (w, th + 0.04 * row, ln), rl, R=S @ R @ S, bevel=0.2, seg=2)
        # racine (épaule) arrondie
        c.ball((rx_ * sd, ry_, rz_), 0.38, tip_role or role, segs=12)


def halo(c, center, R, role, r=0.12):
    with c.anim("halo", "halo", center, (0, 0, 1), speed=1.2, amp=0.18):
        torus(c, center, R, r, role, axis="Z", segs=36, rsegs=8)


def orbit(c, center, R, role, tilt=(18, 0, 25), r=0.07, beads=0, bead_role=None):
    M = (RX(tilt[0]) @ RY(tilt[1]) @ RZ(tilt[2]))
    n = len([k for k in c.anims if k.startswith("orbit")])
    with c.anim("orbit", "spin", center, tuple(M @ Vector((0, 0, 1))), speed=0.9 * (1 if n % 2 == 0 else -1.3)):
      torus(c, center, R, r, role, axis="Z", segs=56, rsegs=6, M=M)
      for k in range(beads):
        a = 2 * math.pi * k / beads
        p = Vector(center) + M @ Vector((R * math.cos(a), R * math.sin(a), 0))
        c.ball(tuple(p), 0.22, bead_role or role, segs=10)


def crown(c, x, y, z, s=1.0, gold="gold", gem="gem"):
  # couronne qui flotte et tourne doucement sur elle-même
  with c.anim("crown", "halo", (x, y, z), (0, 0, 1), speed=0.7, amp=0.1 * s):
    c.lathe([(0.0, 0.0), (0.62 * s, 0.0), (0.7 * s, 0.05 * s), (0.7 * s, 0.32 * s), (0.6 * s, 0.36 * s), (0.0, 0.36 * s)], (x, y, z), gold, axis="Z", segs=20)
    for k in range(5):
        a = 2 * math.pi * k / 5
        px, py = x + 0.58 * s * math.cos(a), y + 0.58 * s * math.sin(a)
        c.cyl((px, py, z + 0.58 * s), 0.16 * s, 0.5 * s, gold, "Z", 8, 0.0, r2=0.02)
        c.ball((px, py, z + 0.86 * s), 0.09 * s, gem, segs=8)
        c.ball((x + 0.71 * s * math.cos(a + 0.6), y + 0.71 * s * math.sin(a + 0.6), z + 0.18 * s), 0.08 * s, gem, segs=8)


def flames(c, pts, role, role2=None, length=1.4, d=(0, 1, 0)):
    """Flammes (cônes néon) qui sortent des échappements."""
    for p in pts:
      with c.anim("flame", "flicker", p, d, amp=0.22, speed=14):
        R = look_R(d)
        q = Vector(p) + Vector(d).normalized() * (length / 2)
        c.cyl(tuple(q), 0.26, length, role, "Z", 10, 0.0, r2=0.03, R=R)
        if role2:
            q2 = Vector(p) + Vector(d).normalized() * (length * 0.35)
            c.cyl(tuple(q2), 0.16, length * 0.6, role2, "Z", 10, 0.0, r2=0.02, R=R)
      c.emit("fire", p, d, size=0.7)


def seat(c, x, y, z, role, w=1.0, role2=None):
    c.box((x, y, z + 0.2), (w, 1.0, 0.35), role, bevel=0.14)
    c.box((x, y + 0.5, z + 0.85), (w, 0.32, 1.3), role, R=RX(-12), bevel=0.14)
    c.box((x, y + 0.62, z + 1.62), (w * 0.6, 0.28, 0.4), role2 or role, R=RX(-12), bevel=0.12)


def steering(c, x, y, z, role="dark"):
    torus(c, (x, y, z), 0.36, 0.06, role, axis="Y", segs=18, rsegs=6, M=RX(-30))
    c.cyl((x, y + 0.3, z - 0.2), 0.06, 0.6, role, "Y", 8, 0.0, R=RX(-30))


# ------------------------------------------------------------------ gabarit : buggy / UTV à arceaux
def buggy(c, L=10.6, W=6.4, r=1.5, tw=1.3, axles=(0.2, 0.8), ride=1.05, cage="dark", panel="paint",
          wing=True, lights=4, roof=None, spare=True, utv=False, exhaust_up=True, rim_style="offroad"):
    y = lambda t: -L / 2 + t * L
    zf = ride + 0.15
    wi = W / 2 - tw - 0.15          # demi-largeur de la caisse entre les roues
    roof = roof or (ride + 3.35)
    # plancher et caisse basse
    c.box((0, y(0.5), zf), (wi * 2, L * 0.72, 0.42), "dark", bevel=0.12)
    nose = chaikin([(y(0.02), zf + 0.05), (y(0.02), zf + 0.75), (y(0.12), zf + 1.05), (y(0.34), zf + 1.45), (y(0.36), zf + 0.05)], 1)
    c.prism(nose, "yz", -wi, wi, panel, bevel=0.16)
    # pontons latéraux et panneaux de portes
    for sd in (1, -1):
        c.box((sd * (wi - 0.1), y(0.5), zf + 0.55), (0.5, y(0.62) - y(0.38), 0.9), panel, bevel=0.15)
    if utv:
        for sd in (1, -1):
            c.prism(chaikin([(y(0.36), zf + 0.3), (y(0.36), zf + 1.5), (y(0.62), zf + 1.5), (y(0.66), zf + 0.3)], 1), "yz", sd * wi - 0.12, sd * wi + 0.12, panel, bevel=0.06)
    # capot moteur arrière
    eng = chaikin([(y(0.64), zf + 0.05), (y(0.64), zf + 1.3), (y(0.9), zf + 1.0), (y(0.98), zf + 0.6), (y(0.98), zf + 0.05)], 1)
    c.prism(eng, "yz", -wi * 0.9, wi * 0.9, panel, bevel=0.16)
    c.box((0, y(0.8), zf + 1.2), (wi * 1.2, 1.4, 0.18), "dark", bevel=0.06)
    # sièges, volant
    for sd in (1, -1):
        seat(c, sd * wi * 0.48, y(0.5), zf + 0.15, "dark", w=wi * 0.75, role2="paint")
    steering(c, wi * 0.48, y(0.38), zf + 1.55)
    # arceaux
    yh0, yh1 = y(0.35), y(0.66)
    hoop0 = [(-wi, yh0, zf), (-wi * 0.95, yh0 - 0.4, roof - 0.1), (wi * 0.95, yh0 - 0.4, roof - 0.1), (wi, yh0, zf)]
    hoop1 = [(-wi, yh1, zf), (-wi * 0.95, yh1, roof), (wi * 0.95, yh1, roof), (wi, yh1, zf)]
    c.tube(hoop0, 0.13, cage, fillet=0.5)
    c.tube(hoop1, 0.13, cage, fillet=0.5)
    for sd in (1, -1):
        c.tube([(sd * wi * 0.95, yh0 - 0.4, roof - 0.1), (sd * wi * 0.95, yh1, roof)], 0.12, cage, fillet=0)
        c.tube([(sd * wi * 0.95, yh1, roof), (sd * wi * 0.8, y(0.9), zf + 1.1)], 0.11, cage, fillet=0)
        c.tube([(sd * wi, y(0.12), zf + 0.6), (sd * wi * 0.95, yh0 - 0.4, roof - 0.1)], 0.1, cage, fillet=0)
    c.tube([(-wi * 0.95, (yh0 + yh1) / 2, roof - 0.05), (wi * 0.95, (yh0 + yh1) / 2, roof - 0.05)], 0.1, cage, fillet=0)
    if utv:
        c.box((0, (yh0 + yh1) / 2 - 0.2, roof + 0.12), (wi * 2, yh1 - yh0 + 0.6, 0.16), panel, bevel=0.07)
    # barre de phares
    if lights:
        c.box((0, yh0 - 0.4, roof + 0.25), (wi * 1.7, 0.36, 0.22), "dark", bevel=0.08)
        for k in range(lights):
            x = (k - (lights - 1) / 2) * (wi * 1.6 / lights)
            c.box((x, yh0 - 0.45, roof + 0.55), (0.5, 0.4, 0.46), "dark", bevel=0.12)
            c.cyl((x, yh0 - 0.66, roof + 0.55), 0.17, 0.05, "light", "Y", 14, 0.0)
    # phares avant, pare-chocs tube
    for sd in (1, -1):
        c.cyl((sd * wi * 0.62, y(0.03) - 0.05, zf + 0.6), 0.26, 0.2, "dark", "Y", 16, 0.05)
        c.cyl((sd * wi * 0.62, y(0.03) - 0.16, zf + 0.6), 0.2, 0.04, "light", "Y", 16, 0.0)
    c.tube([(-wi * 0.9, y(0.06), zf - 0.1), (-wi * 0.8, y(0.0) - 0.5, zf + 0.2), (wi * 0.8, y(0.0) - 0.5, zf + 0.2), (wi * 0.9, y(0.06), zf - 0.1)], 0.12, cage, fillet=0.4)
    c.tube([(-wi * 0.8, y(1.0) + 0.35, zf + 0.3), (wi * 0.8, y(1.0) + 0.35, zf + 0.3)], 0.12, cage)
    # feux arrière
    for sd in (1, -1):
        c.box((sd * wi * 0.7, y(0.98) + 0.05, zf + 0.6), (0.5, 0.12, 0.3), "tail", bevel=0.05)
    # suspensions (bras + ressorts)
    for t in axles:
      for sd in (1, -1):
        with c.fixed():
            wx = sd * (W / 2 - tw / 2)
            c.tube([(sd * wi * 0.8, y(t) - 0.35, zf + 0.2), (wx - sd * 0.5, y(t), r)], 0.09, "metal")
            c.tube([(sd * wi * 0.8, y(t) + 0.35, zf + 0.2), (wx - sd * 0.5, y(t), r)], 0.09, "metal")
            c.cyl((sd * (wi + 0.1), y(t) + 0.15, r + 0.75), 0.17, 1.4, "spring" if "spring" in c.roles else "metal", "Z", 10, 0.04, R=RY(sd * 28))
    # échappements
    if exhaust_up:
        for sd in (1, -1):
            c.tube([(sd * wi * 0.5, y(0.9), zf + 0.9), (sd * wi * 0.55, y(0.97), zf + 1.6), (sd * wi * 0.6, y(0.99), zf + 2.6)], 0.17, "metal", fillet=0.3)
            c.emit("exhaust", (sd * wi * 0.6, y(0.99), zf + 2.7), (0, 0.3, 1), size=0.5)
    # aileron
    if wing:
        c.wing(y(0.95), zf + 2.35, W * 0.62, 1.1, panel, posts_role=cage, post_h=1.25)
    if spare:
        c.lathe([(0.0, -0.32), (0.85, -0.32), (1.0, -0.2), (1.0, 0.2), (0.85, 0.32), (0.0, 0.32)], (0, y(0.86), zf + 1.55), "tyre", axis="Y", segs=20, R=RX(-55))
    for t in axles:
        for sd in (1, -1):
            wheel(c, sd * (W / 2 - tw / 2), y(t), r, tw, style=rim_style, rim="rim", disc=None, spokes=6)
    return y, zf, wi, roof


# ------------------------------------------------------------------ gabarit : monoplace
def formula(c, L=13.6, W=6.4, rf=1.1, rr=1.25, twf=1.05, twr=1.35, paint="paint", accent="accent", wing_role="paint", glow=None):
    axles = (0.17, 0.8)
    top = [(0.0, 0.55), (0.06, 0.75), (0.25, 1.15), (0.36, 1.55), (0.45, 1.85), (0.6, 1.95), (0.75, 1.55), (0.95, 1.15), (1.0, 0.9)]
    bot = [(0.0, 0.35), (0.1, 0.22), (0.9, 0.22), (1.0, 0.4)]
    width = [(0.0, 0.32), (0.18, 0.42), (0.33, 0.6), (0.42, 1.0), (0.62, 1.0), (0.8, 0.62), (1.0, 0.5)]
    b = Body(c, L, 2.6, rf, axles, 0.22, top=top, bot=bot, width=width, flare=0.0, round_=0.8, crown=0.12,
             shoulder=0.55, tumble=0.08, well_x=20, fender_h=0)
    b.bake()
    y = b.y
    # cockpit, casque, arceau de sécurité
    b.patch(chaikin(rrect(0, y(0.47), 1.0, 2.0, 0.45), 1), "xy", 0, 12, "dark", lift=0.012, th=0.05)
    c.ball((0, y(0.5), 1.95), (0.42, 0.45, 0.45), accent, segs=16)
    c.box((0, y(0.47), 1.92), (0.7, 0.08, 0.22), "glass", bevel=0.04)
    c.tube([(-0.55, y(0.56), 1.85), (0, y(0.44), 2.55), (0.55, y(0.56), 1.85)], 0.08, "dark", fillet=0.35)
    c.tube([(0, y(0.44), 2.55), (0, y(0.37), 1.6)], 0.08, "dark", fillet=0)
    # prise d'air et dérive
    c.box((0, y(0.58), 2.45), (0.7, 0.9, 0.9), paint, bevel=0.25)
    c.cyl((0, y(0.54) - 0.05, 2.5), 0.25, 0.1, "dark", "Y", 12, 0.0)
    c.prism(chaikin([(y(0.6), 2.0), (y(0.6), 2.6), (y(0.95), 2.0), (y(0.95), 1.4)], 1), "yz", -0.06, 0.06, paint, bevel=0.03)
    # pontons latéraux
    c.prism(chaikin([(y(0.38), 0.3), (y(0.38), 1.3), (y(0.48), 1.4), (y(0.72), 1.1), (y(0.78), 0.4)], 1), "yz", 1.2, 2.0, paint, bevel=0.2, mirror=True)
    c.box((1.6, y(0.385), 0.85), (0.75, 0.12, 0.75), "dark", bevel=0.06, mirror=True)
    # aileron avant (plan large + dérives)
    c.prism(chaikin([(-W / 2 + 0.1, y(0.0) - 0.6), (W / 2 - 0.1, y(0.0) - 0.6), (W / 2 - 0.1, y(0.0) + 0.55), (-W / 2 + 0.1, y(0.0) + 0.55)], 1), "xy", 0.18, 0.34, wing_role, bevel=0.05)
    c.prism(chaikin([(-W / 2 + 0.5, y(0.0) + 0.1), (W / 2 - 0.5, y(0.0) + 0.1), (W / 2 - 0.5, y(0.0) + 0.6), (-W / 2 + 0.5, y(0.0) + 0.6)], 1), "xy", 0.48, 0.6, accent, bevel=0.04)
    for sd in (1, -1):
        c.prism(rrect(y(0.0), 0.55, 1.4, 0.75, 0.2), "yz", sd * (W / 2 - 0.12) - 0.06, sd * (W / 2 - 0.12) + 0.06, "dark", bevel=0.03)
    # aileron arrière
    c.wing(y(1.0) - 0.2, 2.7, W * 0.6, 1.3, wing_role, plate_role="dark", plate_h=1.4, posts_role="dark", post_x=0.25, post_h=1.2)
    # suspensions
    for t, tw, rr_ in ((axles[0], twf, rf), (axles[1], twr, rr)):
      for sd in (1, -1):
        wx = sd * (W / 2 - tw / 2)
        with c.fixed():
            for dz, dy in ((0.25, -0.25), (-0.15, 0.25)):
                c.tube([(sd * 0.9, y(t) + dy, rr_ + dz), (wx - sd * tw * 0.4, y(t), rr_ + dz * 0.6)], 0.07, "dark")
        # hors du bloc « fixed » : les roues doivent tourner
        wheel(c, wx, y(t), rr_, tw, style="sport", spokes=6, rim="rim", glow=glow, caliper="caliper")
    b.cleanup()
    return b


# ------------------------------------------------------------------ gabarit : dragster
def dragster(c, paint="paint", accent="accent"):
    L = 17.0
    axles = (0.05, 0.86)
    top = [(0.0, 0.5), (0.05, 0.7), (0.4, 0.95), (0.62, 1.25), (0.72, 1.6), (0.8, 1.5), (1.0, 1.3)]
    bot = [(0.0, 0.35), (0.08, 0.3), (0.92, 0.35), (1.0, 0.6)]
    width = [(0.0, 0.3), (0.3, 0.45), (0.62, 0.85), (0.78, 1.0), (1.0, 0.85)]
    b = Body(c, L, 2.2, 0.7, axles, 0.3, top=top, bot=bot, width=width, flare=0.0, round_=0.8, crown=0.1,
             shoulder=0.5, tumble=0.1, well_x=20, fender_h=0)
    b.bake()
    y = b.y
    b.patch(chaikin(rrect(0, y(0.68), 0.9, 1.6, 0.4), 1), "xy", 0, 12, "dark", lift=0.012, th=0.05)
    c.ball((0, y(0.69), 1.85), (0.38, 0.42, 0.42), accent, segs=16)
    c.box((0, y(0.665), 1.85), (0.62, 0.08, 0.2), "glass", bevel=0.04)
    # moteur à compresseur derrière le pilote
    c.box((0, y(0.8), 1.75), (1.6, 1.6, 0.8), "metal", bevel=0.2)
    c.box((0, y(0.8), 2.3), (1.1, 1.2, 0.5), "metal", bevel=0.15)
    c.box((0, y(0.78), 2.75), (0.9, 0.7, 0.5), "dark", bevel=0.15)
    for sd in (1, -1):
        for k in range(4):
            c.tube([(sd * 0.75, y(0.74) + k * 0.4, 1.6), (sd * 1.2, y(0.74) + k * 0.4 + 0.2, 2.2), (sd * 1.35, y(0.74) + k * 0.4 + 0.5, 2.6)], 0.09, "metal", fillet=0.25)
    # grand aileron arrière
    c.wing(y(1.0) + 0.3, 4.4, 4.6, 1.8, paint, th=0.3, tilt=14, plate_role="dark", plate_h=1.6, posts_role="dark", post_x=1.3, post_h=2.4)
    # aileron avant fin
    c.prism(chaikin([(-1.6, y(0.0) - 0.4), (1.6, y(0.0) - 0.4), (1.6, y(0.0) + 0.3), (-1.6, y(0.0) + 0.3)], 1), "xy", 0.3, 0.42, accent, bevel=0.04)
    # roues : petites devant, énormes derrière
    for sd in (1, -1):
        wheel(c, sd * 1.3, y(axles[0]), 0.7, 0.45, style="mesh", rim="rim", disc=None)
        wheel(c, sd * 2.35, y(axles[1]), 1.75, 2.0, style="dish", rim="rim", disc=None)
        c.tube([(sd * 0.5, y(axles[0]), 0.6), (sd * 1.1, y(axles[0]), 0.7)], 0.07, "dark")
        c.tube([(sd * 0.9, y(axles[1]), 1.2), (sd * 1.4, y(axles[1]), 1.75)], 0.18, "dark")
    b.cleanup()
    return b


# ------------------------------------------------------------------ gabarit : utilitaire (4x4, camion)
def suv(c, P):
    P["bed"] = False
    return pickup(c, P)


# ================================================================== ZONE 1 : désert / canyon
def dune_hopper():
    c = Car("dune_hopper", "Dune Hopper", "Common", 1, 50, 1.0)
    base_roles(c, (226, 182, 74), rim=(120, 96, 60), rim_mat="P")
    c.role("dirt", (150, 112, 62), "K")
    c.role("spring", (230, 60, 40), "P")
    y, zf, wi, roof = buggy(c, L=10.6, W=6.4, r=1.5, tw=1.3, ride=1.0, cage="dark", wing=True, lights=4)
    # salissures de sable sur les panneaux
    rng = random.Random(4)
    for k in range(10):
        t = rng.uniform(0.05, 0.95)
        with c.fixed():
            c.box((rng.choice((-1, 1)) * rng.uniform(0.3, wi), y(t), zf + rng.uniform(0.3, 1.1)), (0.08, rng.uniform(0.4, 0.9), rng.uniform(0.2, 0.4)), "dirt", bevel=0.03, seg=1)
    return c


# ================================================================== ZONE 2 : hiver / neige
def frost_rally():
    c = Car("frost_rally", "Frost Rally", "Common", 2, 50, 1.2)
    base_roles(c, (246, 248, 252), rim=(246, 248, 252), rim_mat="P", caliper=(40, 160, 230))
    c.role("accent", (40, 170, 230), "P")
    c.role("accent2", (20, 60, 130), "P")
    c.role("flap", (220, 40, 40), "K")
    b, cab, P = sports(c, L=11.2, W=5.8, r=1.2, axles=(0.17, 0.81), nose=1.75, hood=2.35, cowl=0.33, belt=2.55, tail=2.65,
                       deck=0.86, cab_t=(0.32, 0.43, 0.8, 0.93), roof=4.25, cab_w=(0.84, 0.72), fastback=0.1, round_=0.35,
                       head="angry", tail_light="twin", wing="gt", wing_h=0.6, wing_role="dark", exhaust="center",
                       intake=False, roof_role="accent", rim_style="sport", spokes=6, vents=True)
    y = b.y
    # livrée : vagues bleues sur les flancs
    for (pts, w, role) in (([(y(0.1), 1.0), (y(0.35), 1.6), (y(0.55), 1.2), (y(0.8), 2.0), (y(0.97), 1.7)], 0.45, "accent"),
                           ([(y(0.2), 0.9), (y(0.45), 1.15), (y(0.7), 0.9), (y(0.95), 1.2)], 0.2, "accent2")):
        b.patch(stroke(chaikin(pts, 2, closed=False), w), "yz", 0, 8, role, lift=0.012, th=0.03, mirror=True)
    # 4 phares de rallye sur le pare-chocs
    for k in range(4):
        x = -1.65 + k * 1.1
        c.cyl((x, y(0) - 0.35, 1.25), 0.32, 0.3, "dark", "Y", 18, 0.06)
        c.cyl((x, y(0) - 0.52, 1.25), 0.25, 0.05, "light", "Y", 18, 0.0)
    c.box((0, y(0) - 0.25, 1.25), (4.4, 0.18, 0.12), "dark", bevel=0.04)
    # bavettes rouges, écope de toit
    for t in (0.17, 0.81):
        c.box((2.55, y(t) + 1.55, 0.55), (0.9, 0.08, 0.8), "flap", bevel=0.04, mirror=True)
    c.box((0, y(0.5), 4.32), (0.9, 0.9, 0.3), "accent", R=RX(-4), bevel=0.12)
    c.box((0, y(0.5) - 0.45, 4.35), (0.7, 0.05, 0.2), "dark", bevel=0.02)
    return c


def snowplow_titan():
    c = Car("snowplow_titan", "Snowplow Titan", "Epic", 2, 100, 1.0)
    base_roles(c, (40, 74, 150), rim=(230, 232, 236), rim_mat="P")
    c.role("yellow", (246, 196, 40), "P")
    c.role("amber", (255, 150, 20), "N")
    c.role("chain", (150, 154, 162), "M")
    P = dict(L=18.4, W=7.4, r=1.6, tw=1.45, axles=(0.16, 0.66), ride=1.1, belt=3.6, roof=6.0, extra_arches=(0.84,),
             cab_t=(0.2, 0.26, 0.37, 0.41), bed=False, flare=0.25, bumper="yellow", wheel_style="truck")
    L, W = P["L"], P["W"]
    top = [(0.0, 3.1), (0.03, 3.5), (0.1, 3.6), (0.42, 3.65), (0.45, 2.3), (1.0, 2.3)]
    P["top"] = top
    b, cab = pickup(c, P)
    y = b.y
    # benne basculante
    c.box((0, y(0.71), 3.6), (W - 0.3, y(0.97) - y(0.45), 2.4), "paint", bevel=0.2)
    c.box((0, y(0.71), 3.25), (W - 0.2, y(0.97) - y(0.45) + 0.1, 0.35), "yellow", bevel=0.1)
    c.box((0, y(0.71), 4.85), (W - 0.25, y(0.97) - y(0.45) + 0.05, 0.22), "yellow", bevel=0.08)
    for k in range(5):
        c.box((W / 2 - 0.1, y(0.48) + k * 1.9, 3.8), (0.14, 0.18, 2.0), "dark", bevel=0.05, mirror=True)
    c.box((0, y(0.44) + 0.3, 5.3), (W - 0.4, 0.6, 0.5), "paint", R=RX(25), bevel=0.15)
    # gyrophares
    for sd in (-1, 1):
        with c.anim("beacon", "blink", (sd * 2.0, y(0.31), P["roof"] + 0.25), (0, 0, 1), speed=4, phase=0.5 * (sd + 1) / 2):
            c.cyl((sd * 2.0, y(0.31), P["roof"] + 0.25), 0.32, 0.5, "amber", "Z", 16, 0.1)
    c.box((0, y(0.31), P["roof"] + 0.08), (4.6, 0.6, 0.18), "dark", bevel=0.06)
    # lame de déneigement (courbe) et vérins
    blade = []
    for k in range(9):
        a = math.radians(-20 + 115 * k / 8)
        blade.append((y(0) - 1.6 - 0.9 * math.cos(a) + 0.9, 0.5 + 1.25 + 1.25 * math.sin(a)))
    for k in range(9):
        a = math.radians(95 - 115 * k / 8)
        blade.append((y(0) - 1.6 - 0.65 * math.cos(a) + 1.0, 0.5 + 1.25 + 1.0 * math.sin(a)))
    obs = c.prism(blade, "yz", -W / 2 - 0.6, W / 2 + 0.6, "yellow", bevel=0.08)
    xform(obs, rot_about((0, y(0) - 1.4, 0.5), RX(-8)))
    for sd in (1, -1):
        c.tube([(sd * 1.6, y(0) - 0.4, 1.3), (sd * 1.6, y(0) - 1.25, 1.5)], 0.16, "metal")
        c.tube([(sd * 0.6, y(0) - 0.4, 2.0), (sd * 0.6, y(0) - 1.2, 2.4)], 0.12, "metal")
    # 3e essieu + chaînes à neige
    for sd in (1, -1):
        wheel(c, sd * (W / 2 - P["tw"] / 2 + 0.12), y(0.84), P["r"], P["tw"], style="truck", rim="rim", disc=None)
        for t in (0.16, 0.66, 0.84):
            for k in range(8):
                a = 2 * math.pi * k / 8
                c.box((sd * (W / 2 - P["tw"] / 2 + 0.12), y(t) + (P["r"] + 0.03) * math.cos(a), P["r"] + (P["r"] + 0.03) * math.sin(a)),
                      (P["tw"] + 0.1, 0.1, 0.1), "chain", R=RX(math.degrees(a)), bevel=0.03, seg=1)
    return c


# ================================================================== ZONE 3 : volcan / magma
LAVA = (255, 110, 20)
LAVA2 = (255, 200, 60)


def lava_roles(c):
    c.role("lava", LAVA, "N")
    c.role("lava2", LAVA2, "N")


def cinder_buggy():
    c = Car("cinder_buggy", "Cinder Buggy", "Rare", 3, 100, 1.0)
    base_roles(c, (38, 36, 40), rim=(240, 110, 30), rim_mat="P")
    lava_roles(c)
    c.role("spring", (255, 120, 30), "P")
    y, zf, wi, roof = buggy(c, L=10.8, W=6.6, r=1.55, tw=1.35, ride=1.05, cage="dark", wing=False, lights=3, spare=False)
    # fissures de lave sur les panneaux (traits néon posés en surface)
    rng = random.Random(7)
    for k in range(14):
        t = rng.uniform(0.05, 0.95)
        sd = rng.choice((-1, 1))
        L_ = rng.uniform(0.5, 1.1)
        c.box((sd * (wi + 0.17), y(t), zf + rng.uniform(0.3, 0.9)), (0.04, L_, 0.07), "lava", R=RX(rng.uniform(-35, 35)), bevel=0.02, seg=1)
    for k in range(8):
        c.box((rng.uniform(-wi * 0.8, wi * 0.8), y(rng.uniform(0.04, 0.3)), zf + 1.0 + rng.uniform(0, 0.3)), (0.07, rng.uniform(0.5, 1.0), 0.04), "lava", R=RZ(rng.uniform(-40, 40)) @ RX(-15), bevel=0.02, seg=1)
    # échappements en feu
    flames(c, [(wi * 0.6, y(0.99), zf + 2.65), (-wi * 0.6, y(0.99), zf + 2.65)], "lava", "lava2", 1.3, d=(0, 0.15, 1))
    return c


def magma_interceptor():
    c = Car("magma_interceptor", "Magma Interceptor", "Epic", 3, 50, 1.0)
    base_roles(c, (36, 34, 38), rim=(30, 30, 34), rim_mat="P", light=(255, 210, 150), caliper=(255, 120, 30))
    lava_roles(c)
    b, cab, P = sports(c, L=13.4, W=6.1, r=1.25, axles=(0.18, 0.8), nose=1.75, hood=2.3, cowl=0.36, belt=2.5, tail=2.55,
                       deck=0.85, cab_t=(0.35, 0.45, 0.72, 0.86), roof=4.0, cab_w=(0.84, 0.7), fastback=0.35, round_=0.2,
                       head="angry", tail_light="bar", wing="duck", wing_role="paint", exhaust="quad", vents=True,
                       intake=False, rim_style="sport", spokes=5)
    side_cracks(c, b, "lava", n=6, seed=11, top=6)
    flames(c, [(1.95, b.y(1.0) + 0.4, 0.75), (-1.95, b.y(1.0) + 0.4, 0.75)], "lava", "lava2", 1.0)
    return c


def basalt_bruiser():
    c = Car("basalt_bruiser", "Basalt Bruiser", "Epic", 3, 50, 1.15)
    base_roles(c, (38, 36, 40), rim=(40, 40, 44), rim_mat="P")
    lava_roles(c)
    P = dict(L=15.0, W=7.0, r=1.6, tw=1.45, axles=(0.17, 0.8), ride=1.05, belt=3.4, roof=5.5, cab_t=(0.28, 0.35, 0.62, 0.66),
             flare=0.32, grille_bar="dark")
    b, cab = pickup(c, P)
    y = b.y
    side_cracks(c, b, "lava", n=6, seed=21, z0=1.6, z1=3.2, top=4)
    # pare-buffle, rampe de phares
    c.tube([(-2.6, y(0) - 0.55, 1.4), (-2.6, y(0) - 0.75, 3.1), (2.6, y(0) - 0.75, 3.1), (2.6, y(0) - 0.55, 1.4)], 0.16, "dark", fillet=0.5)
    c.tube([(-2.6, y(0) - 0.7, 2.3), (2.6, y(0) - 0.7, 2.3)], 0.12, "dark")
    c.box((0, y(0.355), P["roof"] + 0.25), (4.0, 0.4, 0.3), "dark", bevel=0.1)
    for k in range(5):
        x = -1.6 + k * 0.8
        c.cyl((x, y(0.355) - 0.24, P["roof"] + 0.32), 0.18, 0.06, "lava2", "Y", 14, 0.0)
    return c


def pyro_dragster():
    """Pro-mod de dragster : long capot plongeant, compresseur chromé qui traverse le capot,
    collecteurs « zoomies » qui crachent du feu, énormes pneus arrière, livrée flammes, barre anti-cabrage."""
    c = Car("pyro_dragster", "Pyro Dragster", "Legendary", 3, 100, 1.0)
    base_roles(c, (26, 26, 30), rim=(214, 218, 226), rim_mat="M", light=(255, 236, 200), caliper=(255, 140, 30))
    lava_roles(c)
    c.role("accent", (255, 120, 20), "P")
    c.role("accent2", (255, 210, 40), "P")
    c.role("chrome", (226, 230, 238), "M")
    b, cab, P = sports(c, L=15.2, W=6.4, r=1.0, rr=1.62, tw=1.3, axles=(0.13, 0.82), ride=0.38, fender_h=0.25, arch_gap=0.14, fender_max=0.55,
                       nose=1.2, hood=2.05, cowl=0.5, belt=2.4, deck=0.86, tail=2.55, round_=0.25, flare=0.3,
                       cab_t=(0.5, 0.6, 0.74, 0.9), roof=3.75, cab_w=(0.8, 0.64), fastback=0.25,
                       head="slit", tail_light="bar", grille=True, splitter=True, intake=False, vents=False,
                       wing="gt", wing_h=1.15, wing_role="accent", exhaust=None, diffuser=True, seams=False,
                       rim_style="mesh", spokes=10)
    y = b.y
    # livrée : grandes flammes orange puis jaunes, de l'avant vers les portes
    tongues = [(0.03, 0.85), (0.03, 2.0), (0.4, 2.12), (0.22, 1.86), (0.52, 1.66), (0.28, 1.45), (0.44, 1.18),
               (0.22, 1.02), (0.3, 0.78), (0.08, 0.72)]
    b.patch(chaikin([(y(t), z) for t, z in tongues], 2), "yz", 0, 8, "accent", lift=0.012, th=0.03, mirror=True)
    inner = [(0.03, 1.0), (0.03, 1.85), (0.3, 1.95), (0.16, 1.72), (0.38, 1.52), (0.2, 1.36), (0.3, 1.12), (0.08, 0.95)]
    b.patch(chaikin([(y(t), z) for t, z in inner], 2), "yz", 0, 8, "accent2", lift=0.03, th=0.03, mirror=True)
    # flammes sur le capot
    hood = [(-1.2, 0.02), (1.2, 0.02), (1.5, 0.26), (0.9, 0.2), (0.95, 0.36), (0.35, 0.28), (0.0, 0.42),
            (-0.35, 0.28), (-0.95, 0.36), (-0.9, 0.2), (-1.5, 0.26)]
    b.patch(chaikin([(x, y(t)) for x, t in hood], 2), "xy", 0, 12, "accent", lift=0.012, th=0.03)
    # compresseur : bloc moteur chromé qui sort du capot, courroie, papillons d'admission
    tz = 0.33
    zz = b.z_at(0, tz)
    c.box((0, y(tz), zz + 0.05), (2.3, 2.6, 0.5), "dark", bevel=0.12)
    c.box((0, y(tz), zz + 0.55), (1.6, 2.3, 0.7), "chrome", bevel=0.18)
    for k in range(5):
        c.box((0, y(tz) - 0.9 + k * 0.45, zz + 0.95), (1.75, 0.12, 0.16), "chrome", bevel=0.04)
    c.box((0, y(tz) - 1.25, zz + 0.45), (1.3, 0.3, 0.55), "dark", bevel=0.1)
    c.box((0, y(tz) - 0.1, zz + 1.25), (1.4, 1.3, 0.45), "dark", bevel=0.14)
    c.box((0, y(tz) - 0.1, zz + 1.52), (1.5, 1.4, 0.12), "accent", bevel=0.04)
    for sx in (-0.38, 0.38):
        c.cyl((sx, y(tz) - 0.1, zz + 1.62), 0.3, 0.12, "chrome", "Z", 16, 0.03)
        c.cyl((sx, y(tz) - 0.1, zz + 1.66), 0.22, 0.06, "dark", "Z", 16, 0.0)
    # collecteurs « zoomies » : 4 tubes chromés par côté qui sortent des ailes et crachent du feu vers le haut
    for k in range(4):
        tt = 0.25 + k * 0.045
        x0 = b.hw(tt) - 0.25
        z0 = 1.45
        c.tube([(x0, y(tt), z0), (x0 + 0.4, y(tt) + 0.05, z0 + 0.05), (x0 + 0.62, y(tt) + 0.45, z0 + 0.3)], 0.12, "chrome", fillet=0.3, mirror=True)
        for sd in (1, -1):
            flames(c, [(sd * (x0 + 0.66), y(tt) + 0.55, z0 + 0.34)], "lava", "lava2", 0.55, d=(sd * 0.25, 1, 0.3))
    # parachute de freinage et barre anti-cabrage
    zt_ = P["tail"]
    c.cyl((0, y(1.0) + 0.35, zt_ - 0.55), 0.42, 0.7, "dark", "Y", 16, 0.08)
    c.cyl((0, y(1.0) + 0.72, zt_ - 0.55), 0.36, 0.08, "accent", "Y", 16, 0.02)
    for sx in (-0.55, 0.55):
        c.tube([(sx, y(1.0) - 0.2, 0.65), (sx * 0.6, y(1.0) + 2.4, 0.42)], 0.08, "chrome", fillet=0.0)
    c.tube([(-0.5, y(1.0) + 2.4, 0.42), (0.5, y(1.0) + 2.4, 0.42)], 0.07, "chrome")
    for sx in (-0.6, 0.6):
        c.cyl((sx, y(1.0) + 2.45, 0.3), 0.3, 0.2, "tyre", "X", 16, 0.05)
        c.cyl((sx * 1.04, y(1.0) + 2.45, 0.3), 0.16, 0.06, "chrome", "X", 12, 0.0)
    # numéro de course sur la porte
    b.patch(ellipse(y(0.64), 1.35, 0.5, 0.42, 20), "yz", 0, 8, "accent2", lift=0.012, th=0.03, mirror=True)
    b.patch(rrect(y(0.64), 1.35, 0.14, 0.56, 0.04), "yz", 0, 8, "dark", lift=0.03, th=0.03, mirror=True)
    return c


def inferno_gt():
    c = Car("inferno_gt", "Inferno GT", "Mythic", 3, 100, 1.0)
    base_roles(c, (232, 107, 28), rim=(30, 30, 34), rim_mat="P", caliper=(255, 200, 40))
    lava_roles(c)
    c.role("flame", (255, 214, 60), "P")
    c.role("flame2", (210, 30, 20), "P")
    b, cab, P = sports(c, L=12.4, W=6.1, nose=1.45, hood=2.1, cowl=0.3, belt=2.35, tail=2.45, cab_t=(0.28, 0.41, 0.6, 0.86),
                       roof=3.55, cab_w=(0.8, 0.6), fastback=0.55, head="angry", wing="gt", wing_role="dark", exhaust="center",
                       vents=True, roof_role="dark", spokes=5)
    y = b.y
    # flammes peintes (jaune et rouge) depuis l'avant
    for (k, role) in ((0, "flame2"), (1, "flame")):
        for j in range(4):
            z = 0.95 + 0.33 * j
            ln = 0.42 + 0.12 * (j % 2) - 0.08 * k
            pts = [(y(0.04), z - 0.12), (y(0.04), z + 0.12), (y(ln), z + 0.06), (y(ln - 0.08), z), (y(ln + 0.05 - 0.04 * k), z - 0.1)]
            b.patch(chaikin(pts, 2), "yz", 0, 8, role, lift=0.012 + 0.008 * k, th=0.03, mirror=True)
    for j in range(3):
        x = -1.6 + 1.6 * j
        pts = [(x - 0.35, b.y(0.02)), (x + 0.35, b.y(0.02)), (x + 0.1, b.y(0.3)), (x + 0.0, b.y(0.22)), (x - 0.15, b.y(0.32))]
        b.patch(chaikin(pts, 2), "xy", 0, 12, "flame", lift=0.014, th=0.03)
    flames(c, [(0.25, y(1.0) + 0.35, 0.74), (-0.25, y(1.0) + 0.35, 0.74)], "lava", "lava2", 1.2)
    c.fx["fire"] = "true"
    return c



# ================================================================== ZONE 4 : cristal / jungle néon
def spore_rover():
    c = Car("spore_rover", "Spore Rover", "Rare", 4, 100, 1.0)
    base_roles(c, (32, 34, 36), rim=(30, 32, 36), rim_mat="P")
    c.role("glow", (110, 255, 90), "N")
    c.role("spring", (110, 255, 90), "N")
    c.role("accent", (60, 64, 70), "P")
    y, zf, wi, roof = buggy(c, L=11.0, W=6.6, r=1.55, tw=1.4, ride=1.05, cage="accent", wing=False, lights=4, spare=True, utv=True)
    # liserés néon verts sur la caisse et les jantes
    for sd in (1, -1):
        c.box((sd * (wi + 0.17), y(0.5), zf + 0.95), (0.05, y(0.62) - y(0.38), 0.08), "glow", bevel=0.02, seg=1)
        c.box((sd * (wi + 0.17), y(0.5), zf + 0.2), (0.05, y(0.62) - y(0.38), 0.08), "glow", bevel=0.02, seg=1)
    c.box((0, y(0.02) - 0.05, zf + 0.9), (wi * 1.6, 0.06, 0.08), "glow", bevel=0.02, seg=1)
    for t in (0.2, 0.8):
        for sd in (1, -1):
            torus(c, (sd * (3.3 - 0.7 + 0.72), y(t), 1.55), 0.93, 0.05, "glow", axis="X", segs=28, rsegs=4)
    # galerie de toit
    for sd in (1, -1):
        c.tube([(sd * wi * 0.85, y(0.33), roof + 0.45), (sd * wi * 0.85, y(0.68), roof + 0.45)], 0.07, "accent")
    for k in range(4):
        c.tube([(-wi * 0.85, y(0.36 + k * 0.1), roof + 0.45), (wi * 0.85, y(0.36 + k * 0.1), roof + 0.45)], 0.06, "accent")
    return c


def emerald_striker():
    c = Car("emerald_striker", "Emerald Striker", "Epic", 4, 50, 1.1)
    base_roles(c, (24, 170, 90), rim=(30, 32, 36), rim_mat="P", caliper=(120, 255, 120))
    c.role("accent", (14, 110, 60), "P")
    c.role("glow", (120, 255, 140), "N")
    b = formula(c, paint="paint", accent="accent", wing_role="paint", glow="glow")
    y = b.y
    # facettes « cristal » plus claires sur le fuselage
    c.role("crystal", (120, 235, 160), "P")
    for (t, z, s_) in ((0.15, 0.7, 0.5), (0.3, 1.0, 0.6), (0.62, 1.4, 0.5)):
        b.patch([(y(t) - s_, z - 0.15), (y(t), z + 0.25), (y(t) + s_, z - 0.05), (y(t) + 0.1, z - 0.3)], "yz", 0, 3, "crystal", lift=0.012, th=0.03, mirror=True)
    return c


def toxic_viper():
    c = Car("toxic_viper", "Toxic Viper", "Epic", 4, 50, 1.0)
    base_roles(c, (112, 48, 176), rim=(30, 30, 34), rim_mat="P", caliper=(140, 255, 60))
    c.role("accent", (140, 255, 60), "N")
    c.role("stripe", (30, 30, 34), "P")
    b, cab, P = sports(c, L=12.8, W=6.0, nose=1.5, hood=2.05, cowl=0.4, belt=2.35, tail=2.4, cab_t=(0.38, 0.49, 0.63, 0.86),
                       roof=3.6, cab_w=(0.78, 0.6), fastback=0.85, head="angry", wing="gt", wing_h=0.7, wing_role="paint",
                       exhaust="twin", vents=True, stripes=[(0.55, 0.35), (-0.55, 0.35)], stripe_role="stripe", spokes=5)
    y = b.y
    # flammes vertes toxiques sur les flancs
    for j in range(3):
        z = 1.1 + 0.32 * j
        pts = [(y(0.2), z - 0.1), (y(0.2), z + 0.1), (y(0.42 + 0.05 * j), z + 0.12), (y(0.36 + 0.05 * j), z), (y(0.5 + 0.05 * j), z - 0.1)]
        b.patch(chaikin(pts, 2), "yz", 0, 8, "accent", lift=0.012, th=0.03, mirror=True)
    # néon sous la caisse
    c.box((2.5, y(0.5), 0.36), (0.1, 5.2, 0.1), "accent", bevel=0.03, mirror=True)
    c.fx["underglow"] = "Color3.fromRGB(140, 255, 60)"
    return c


def prism_phantom():
    c = Car("prism_phantom", "Prism Phantom", "Legendary", 4, 100, 1.0)
    base_roles(c, (200, 240, 255), rim=(230, 232, 240), rim_mat="M", caliper=(255, 120, 220))
    c.role("p1", (255, 170, 230), "F")
    c.role("p2", (150, 240, 255), "F")
    c.role("p3", (190, 255, 190), "F")
    c.role("p4", (220, 190, 255), "F")
    b, cab, P = sports(c, L=12.6, W=6.1, nose=1.35, hood=1.95, cowl=0.3, belt=2.3, tail=2.45, cab_t=(0.27, 0.4, 0.58, 0.86),
                       roof=3.45, cab_w=(0.8, 0.58), fastback=0.6, head="angry", wing="duck", wing_role="paint",
                       exhaust="center", vents=True, side_strake=False, spokes=6)
    # reflets holographiques : grandes taches irisées qui se chevauchent
    y = b.y
    blobs(c, b, "p1", [(y(0.2), 1.2, 1.4, 0.5), (y(0.75), 1.7, 1.2, 0.45)], seed=31, lift=0.01)
    blobs(c, b, "p2", [(y(0.45), 1.0, 1.3, 0.5), (y(0.9), 1.1, 0.9, 0.4)], seed=32, lift=0.016)
    blobs(c, b, "p4", [(y(0.6), 1.9, 1.0, 0.3)], seed=33, lift=0.022)
    blobs(c, b, "p1", [(-1.0, y(0.12), 1.0, 1.0)], plane="xy", seed=34, lift=0.01)
    blobs(c, b, "p2", [(1.1, y(0.2), 0.9, 1.1), (0.0, y(0.9), 1.5, 0.6)], plane="xy", seed=35, lift=0.016)
    blobs(c, b, "p3", [(0.2, y(0.06), 0.8, 0.5)], plane="xy", seed=36, lift=0.022)
    return c


def bio_volt_apex():
    c = Car("bio_volt_apex", "Bio-Volt Apex", "Mythic", 4, 100, 1.0)
    base_roles(c, (24, 26, 32), rim=(24, 26, 32), rim_mat="P", light=(160, 250, 255), caliper=(60, 230, 255))
    c.role("glow", (60, 230, 255), "N")
    b, cab, P = sports(c, L=12.8, W=6.2, nose=1.35, hood=1.9, cowl=0.28, belt=2.3, tail=2.45, cab_t=(0.27, 0.4, 0.58, 0.86),
                       roof=3.4, cab_w=(0.78, 0.56), fastback=0.7, head="angry", wing="gt", wing_h=1.0, wing_role="paint",
                       exhaust="center", vents=False, spokes=6)
    y = b.y
    # circuits néon (style « tron ») sur les flancs, le capot et le toit
    for (pts, w) in (([(y(0.03), 1.3), (y(0.2), 1.3), (y(0.3), 1.7), (y(0.65), 1.7), (y(0.75), 1.25), (y(0.97), 1.25)], 0.07),
                     ([(y(0.1), 0.75), (y(0.35), 0.75), (y(0.42), 0.95), (y(0.6), 0.95), (y(0.66), 0.75), (y(0.9), 0.75)], 0.07)):
        b.patch(stroke(pts, w), "yz", 0, 8, "glow", lift=0.012, th=0.03, mirror=True)
    for sd in (1, -1):
        pts = [(sd * 0.7, y(0.02)), (sd * 0.7, y(0.12)), (sd * 1.3, y(0.2)), (sd * 1.3, y(0.3))]
        b.patch(stroke(pts, 0.07), "xy", 0, 12, "glow", lift=0.012, th=0.03)
        pts = [(sd * 1.1, y(0.88)), (sd * 1.1, y(0.97)), (sd * 2.2, y(0.98))]
        b.patch(stroke(pts, 0.07), "xy", 0, 12, "glow", lift=0.012, th=0.03)
    for t in (0.18, 0.81):
        for sd in (1, -1):
            torus(c, (sd * (3.1 - 0.55 + 0.6), y(t), 1.2), 0.82, 0.045, "glow", axis="X", segs=28, rsegs=4)
    return c



# ================================================================== ZONE 5 : bonbons / pastel
def donut_wheel(c, x, y, r, w, dough="dough", icing="icing", sprinkle=("spr1", "spr2", "spr3"), seed=1):
    """Roue en beignet : tore de pâte, glaçage dessus, vermicelles."""
    c.wheel_spot(x, y, r, r, w)
    sd = 1 if x > 0 else -1
    torus(c, (x, y, r), r * 0.68, r * 0.32, dough, axis="X", segs=28, rsegs=10)
    torus(c, (x + sd * w * 0.16, y, r), r * 0.68, r * 0.25, icing, axis="X", segs=28, rsegs=10)
    rng = random.Random(seed)
    for k in range(14):
        a = 2 * math.pi * k / 14 + rng.random() * 0.3
        rr = r * 0.68 + rng.uniform(-0.12, 0.12) * r
        p = (x + sd * (w * 0.16 + r * 0.24), y + rr * math.cos(a), r + rr * math.sin(a))
        c.box(p, (0.06, 0.2, 0.07), rng.choice(sprinkle), R=RX(rng.uniform(0, 180)), bevel=0.025, seg=1)
    c.cyl((x - sd * 0.1, y, r), r * 0.36, w * 0.5, "dark", "X", 14, 0.04)


def candy_roles(c):
    c.role("dough", (196, 130, 70), "P")
    c.role("icing", (255, 160, 200), "P")
    c.role("spr1", (90, 200, 255), "P")
    c.role("spr2", (255, 230, 90), "P")
    c.role("spr3", (140, 240, 140), "P")
    c.role("cream", (255, 246, 232), "P")
    c.role("wafer", (222, 172, 104), "P")
    c.role("choco", (92, 52, 30), "P")


def sprinkles_on(c, b, n=26, seed=9, roles=("spr1", "spr2", "spr3")):
    rng = random.Random(seed)
    for k in range(n):
        t = rng.uniform(0.04, 0.96)
        x = rng.uniform(-b.W * 0.4, b.W * 0.4)
        loc, nor = b.hit((x, b.y(t), 20), (0, 0, -1))
        if not loc:
            continue
        c.box(tuple(loc + nor * 0.04), (0.08, 0.26, 0.08), rng.choice(roles), R=look_R(nor) @ RZ(rng.uniform(0, 180)), bevel=0.03, seg=1)


def sugar_kart():
    c = Car("sugar_kart", "Sugar Kart", "Epic", 5, 50, 1.0)
    base_roles(c, (255, 182, 210), rim=(255, 246, 232), rim_mat="P")
    candy_roles(c)
    L = 9.4
    y = lambda t: -L / 2 + t * L
    # châssis bas en glaçage, nez arrondi
    floor = chaikin([(-2.1, y(0.06)), (2.1, y(0.06)), (2.4, y(0.3)), (2.4, y(0.85)), (2.0, y(0.98)), (-2.0, y(0.98)), (-2.4, y(0.85)), (-2.4, y(0.3))], 2)
    c.prism(floor, "xy", 0.45, 0.95, "paint", bevel=0.18)
    nose = chaikin([(y(0.0) - 0.2, 0.5), (y(0.0) - 0.2, 1.1), (y(0.12), 1.5), (y(0.36), 1.55), (y(0.4), 0.6)], 2)
    c.prism(nose, "yz", -1.6, 1.6, "paint", bevel=0.25)
    c.prism(chaikin([(y(0.0) - 0.15, 1.05), (y(0.12), 1.62), (y(0.3), 1.7), (y(0.3), 1.45), (y(0.1), 1.35)], 2), "yz", -1.5, 1.5, "cream", bevel=0.12)
    sprinkles = random.Random(3)
    for k in range(18):
        c.box((sprinkles.uniform(-1.3, 1.3), y(sprinkles.uniform(0.04, 0.3)), 1.72), (0.08, 0.26, 0.08), sprinkles.choice(("spr1", "spr2", "spr3")), R=RZ(sprinkles.uniform(0, 180)), bevel=0.03, seg=1)
    # siège gaufrette, volant, moteur
    c.box((0, y(0.56), 1.3), (1.6, 1.4, 0.4), "wafer", bevel=0.12)
    c.box((0, y(0.66), 2.05), (1.6, 0.4, 1.5), "wafer", R=RX(-14), bevel=0.12)
    for k in range(3):
        c.box((0, y(0.66) + 0.21, 1.55 + k * 0.45), (1.62, 0.06, 0.06), "dough", R=RX(-14), bevel=0.02, seg=1)
    steering(c, 0, y(0.38), 1.95, role="choco")
    c.box((0, y(0.86), 1.25), (1.8, 1.2, 0.7), "choco", bevel=0.2)
    c.tube([(0.5, y(0.9), 1.4), (0.6, y(0.98), 2.0)], 0.14, "metal", fillet=0.2)
    # aileron glacé avec vermicelles
    c.wing(y(0.97), 2.8, 4.2, 1.0, "icing", th=0.25, plate_role="cream", posts_role="cream", post_h=1.1)
    # petit cupcake à l'arrière
    c.lathe([(0.0, 0.0), (0.55, 0.0), (0.7, 0.6), (0.0, 0.6)], (0, y(0.86), 1.6), "spr1", axis="Z", segs=16)
    c.ball((0, y(0.86), 2.35), (0.75, 0.75, 0.45), "cream", segs=14)
    c.ball((0, y(0.86), 2.85), 0.2, "tail", segs=10)
    # roues beignets
    for t, rr in ((0.16, 1.0), (0.84, 1.15)):
        for sd in (1, -1):
            donut_wheel(c, sd * 2.75, y(t), rr, 0.9, seed=int(t * 100) + sd)
    return c


def mint_cruiser():
    c = Car("mint_cruiser", "Mint Cruiser", "Epic", 5, 50, 1.1)
    base_roles(c, (150, 214, 190), rim=(222, 228, 236), rim_mat="M")
    c.role("cream", (250, 244, 222), "P")
    c.role("seat", (236, 226, 196), "P")
    c.role("white", (250, 250, 250), "P")
    L, W, r = 15.0, 6.3, 1.15
    a0, a1 = 0.2, 0.78
    top = [(0.0, 1.85), (0.04, 2.15), (0.1, 2.3), (0.36, 2.35), (0.6, 2.3), (0.85, 2.45), (0.96, 2.6), (1.0, 2.2)]
    bot = [(0.0, 0.75), (0.05, 0.5), (0.95, 0.5), (1.0, 0.8)]
    b = Body(c, L, W, r, (a0, a1), 0.5, top=top, bot=bot, flare=0.05, round_=0.6, crown=0.03, shoulder=0.68, tumble=0.04,
             fender_h=0.0, arch_gap=0.18, well_x=W / 2 - 0.75,
             width=[(0.0, 0.92), (0.05, 0.98), (0.5, 1.0), (0.92, 0.98), (1.0, 0.9)],
             cuts=[((0, -L / 2 + 0.53 * L, 3.0), (W - 1.0, L * 0.3, 2.2), "seat")])
    b.bake()
    y = b.y
    # caisse bicolore : bas crème, ligne chromée
    b.patch(rrect(0, 1.05, 40, 0.75, 0.1), "yz", 0, W, "cream", lift=0.01, th=0.03, mirror=True)
    b.patch(rrect(0, 1.48, 40, 0.09, 0.03), "yz", 0, W, "metal", lift=0.02, th=0.03, mirror=True)
    # ailerons de requin à l'arrière
    for sd in (1, -1):
        fin = chaikin([(y(0.72), 2.4), (y(0.96), 2.6), (y(1.0) + 0.1, 3.15), (y(0.92), 2.75)], 1)
        c.prism(fin, "yz", sd * (W / 2 - 0.6), sd * (W / 2 - 0.15), "paint", bevel=0.1)
        b.patch(ellipse(W / 2 - 0.6, 2.4, 0.25, 0.32, 14), "xz", y(0.9), y(1) + 1, "tail", lift=0.02, th=0.04) if sd > 0 else \
            b.patch(ellipse(-(W / 2 - 0.6), 2.4, 0.25, 0.32, 14), "xz", y(0.9), y(1) + 1, "tail", lift=0.02, th=0.04)
    # face avant : phares ronds chromés, calandre chromée, pare-chocs
    b.patch(ellipse(W / 2 - 0.95, 1.85, 0.42, 0.42, 18), "xz", y(0) - 1, y(0.06), "metal", lift=0.012, th=0.05, mirror=True)
    b.patch(ellipse(W / 2 - 0.95, 1.85, 0.3, 0.3, 18), "xz", y(0) - 1, y(0.06), "light", lift=0.03, th=0.03, mirror=True)
    b.patch(rrect(0, 1.25, W * 0.5, 0.55, 0.2), "xz", y(0) - 1, y(0.05), "metal", lift=0.012, th=0.05)
    for k in range(4):
        b.patch(rrect(0, 1.07 + k * 0.12, W * 0.46, 0.05, 0.02), "xz", y(0) - 1, y(0.05), "dark", lift=0.03, th=0.03)
    c.box((0, y(0) - 0.15, 0.75), (W * 0.98, 0.45, 0.4), "metal", bevel=0.18)
    c.box((0, y(1) + 0.15, 0.8), (W * 0.98, 0.45, 0.4), "metal", bevel=0.18)
    for sd in (1, -1):
        c.ball((sd * 0.9, y(0) - 0.35, 0.8), 0.22, "metal", segs=12)
    # habitacle ouvert : pare-brise encadré, banquettes, volant
    ws = chaikin([(-2.3, 2.3), (2.3, 2.3), (2.2, 3.4), (-2.2, 3.4)], 1)
    obs = c.prism(ws, "xz", y(0.35) - 0.05, y(0.35) + 0.05, "glass", bevel=0.02)
    xform(obs, rot_about((0, y(0.35), 2.3), RX(-25)))
    c.tube([(-2.35, y(0.35), 2.3), (-2.3, y(0.35) + 0.5, 3.45), (2.3, y(0.35) + 0.5, 3.45), (2.35, y(0.35), 2.3)], 0.07, "metal", fillet=0.2)
    for tt in (0.47, 0.62):
        c.box((0, y(tt), 2.15), (W - 1.4, 1.2, 0.4), "seat", bevel=0.18)
        c.box((0, y(tt) + 0.6, 2.75), (W - 1.4, 0.35, 1.0), "seat", R=RX(-10), bevel=0.15)
    steering(c, 1.2, y(0.4), 2.75, role="white")
    # capote repliée
    c.box((0, y(0.73), 2.45), (W - 1.2, 0.9, 0.5), "cream", bevel=0.22)
    # roues : flancs blancs, enjoliveurs
    for t in (a0, a1):
        for sd in (1, -1):
            wheel(c, sd * (W / 2 - 0.5), y(t), r, 0.95, style="dish", rim="rim", disc=None)
            torus(c, (sd * (W / 2 - 0.5 + 0.47), y(t), r), r * 0.8, 0.09, "white", axis="X", segs=24, rsegs=4)
    b.cleanup()
    return c


def cotton_candy_coupe():
    c = Car("cotton_candy_coupe", "Cotton Candy Coupe", "Legendary", 5, 50, 1.0)
    base_roles(c, (250, 190, 222), rim=(240, 240, 250), rim_mat="P", caliper=(150, 200, 255))
    c.role("blue", (160, 210, 255), "P")
    c.role("lilac", (210, 180, 255), "P")
    c.role("white", (252, 252, 255), "P")
    for k, col in enumerate(((255, 120, 120), (255, 220, 100), (120, 230, 150), (110, 170, 255), (200, 130, 255))):
        c.role("rb%d" % k, col, "N")
    b, cab, P = sports(c, L=11.6, W=5.9, r=1.2, nose=1.5, hood=2.05, cowl=0.36, belt=2.4, tail=2.5, round_=0.7, crown=0.07,
                       cab_t=(0.33, 0.46, 0.62, 0.9), roof=3.75, cab_w=(0.8, 0.64), fastback=1.0, head="round",
                       tail_light="bar", wing="duck", wing_role="paint", exhaust="twin", intake=False, grille=False, spokes=5)
    y = b.y
    # tourbillons de barbe à papa
    blobs(c, b, "blue", [(y(0.25), 1.3, 1.6, 0.5), (y(0.8), 1.6, 1.2, 0.5)], seed=41, lift=0.01)
    blobs(c, b, "lilac", [(y(0.55), 1.0, 1.0, 0.35)], seed=42, lift=0.016)
    blobs(c, b, "blue", [(0.8, y(0.15), 1.0, 1.0), (-1.2, y(0.85), 0.9, 0.8)], plane="xy", seed=43, lift=0.01)
    # petites ailes blanches sur l'aileron
    angel_wings(c, (1.6, y(0.92), 2.7), 2.4, 1.2, "white", n=5, back=1.0, th=0.12)
    # jantes arc-en-ciel : anneau néon multicolore
    for t in (0.18, 0.81):
        for sd in (1, -1):
            x = sd * (5.9 / 2 - 0.55 + 0.56)
            for k in range(5):
                a0 = 2 * math.pi * k / 5
                c.box((x, y(t) + 0.8 * math.cos(a0), 1.2 + 0.8 * math.sin(a0)), (0.05, 0.25, 0.45), "rb%d" % k, R=RX(math.degrees(a0)), bevel=0.02, seg=1)
    return c


def caramel_gt():
    c = Car("caramel_gt", "Caramel GT", "Legendary", 5, 50, 1.1)
    base_roles(c, (214, 146, 50), rim=(150, 90, 30), rim_mat="M", caliper=(120, 60, 20))
    c.role("drip", (238, 188, 96), "M")
    c.role("dark2", (120, 70, 26), "P")
    b, cab, P = sports(c, L=12.0, W=6.0, nose=1.5, hood=2.1, cowl=0.36, belt=2.4, tail=2.5, round_=0.5, crown=0.05,
                       cab_t=(0.33, 0.45, 0.6, 0.8), roof=3.65, cab_w=(0.8, 0.62), fastback=0.75, head="slit",
                       wing="gt", wing_h=0.95, wing_role="paint", exhaust="center", spokes=6)
    y = b.y
    # coulures de caramel depuis le capot et le pavillon
    rng = random.Random(51)
    for k in range(9):
        t = 0.06 + k * 0.1
        zt = b.z_at(b.hw(t) * 0.9, t) - 0.05
        ln = rng.uniform(0.4, 0.9)
        pts = [(y(t) - 0.35, zt + 0.1), (y(t) + 0.35, zt + 0.1), (y(t) + 0.18, zt - ln * 0.5), (y(t) + 0.12, zt - ln), (y(t) - 0.02, zt - ln), (y(t) - 0.1, zt - ln * 0.4)]
        b.patch(chaikin(pts, 2), "yz", 0, 8, "drip", lift=0.012, th=0.03, mirror=True)
    blobs(c, b, "drip", [(0.0, y(0.12), 1.4, 0.6), (0.0, y(0.88), 1.2, 0.5)], plane="xy", seed=52, lift=0.012)
    return c


def berry_blitz():
    c = Car("berry_blitz", "Berry Blitz", "Mythic", 5, 100, 1.0)
    base_roles(c, (80, 70, 210), rim=(220, 40, 120), rim_mat="P", caliper=(255, 200, 230))
    c.role("berry", (230, 50, 140), "P")
    c.role("sparkle", (255, 230, 255), "N")
    b, cab, P = sports(c, L=12.6, W=6.1, nose=1.4, hood=1.95, cowl=0.3, belt=2.3, tail=2.45, cab_t=(0.28, 0.41, 0.58, 0.86),
                       roof=3.5, cab_w=(0.8, 0.6), fastback=0.6, head="angry", wing="gt", wing_h=1.1, wing_role="dark",
                       exhaust="quad", vents=True, spokes=5)
    y = b.y
    # moitié arrière framboise (dégradé en dents)
    poly = [(y(0.45), 0.2), (y(0.52), 1.2), (y(0.48), 1.7), (y(0.56), 2.6), (y(1.0) + 1, 2.6), (y(1.0) + 1, 0.2)]
    b.patch(poly, "yz", 0, 8, "berry", lift=0.01, th=0.03, mirror=True)
    b.patch([(-4, y(0.6)), (4, y(0.66)), (4, y(1.0) + 1), (-4, y(1.0) + 1)], "xy", 0, 12, "berry", lift=0.01, th=0.03)
    sparkles(c, b, "sparkle", n=22, seed=53)
    return c


def wafer_rocket():
    """Fusée-gaufrette : carrosserie de coupé effilée en gaufrette dorée quadrillée, bande de crème
    à mi-hauteur, coulures de chocolat, deux boosters en cornet à l'arrière qui crachent des flammes roses."""
    c = Car("wafer_rocket", "Wafer Rocket", "Secret", 5, 100, 1.0)
    base_roles(c, (228, 176, 104), rim=(255, 244, 226), rim_mat="P", tyre=(78, 44, 24), light=(255, 246, 230),
               caliper=(255, 120, 200), dark=(70, 40, 22))
    candy_roles(c)
    c.role("groove", (176, 116, 56), "P")
    c.role("flame", (255, 120, 220), "N")
    c.role("flame2", (255, 232, 250), "N")
    b, cab, P = sports(c, L=13.0, W=6.1, r=1.15, rr=1.25, axles=(0.17, 0.8), nose=1.35, hood=2.05, cowl=0.36, belt=2.35,
                       deck=0.84, tail=2.45, round_=0.45, flare=0.26, cab_t=(0.34, 0.46, 0.62, 0.84), roof=3.55,
                       cab_w=(0.78, 0.56), fastback=0.8, roof_role="choco", head="slit", tail_light="twin",
                       grille=True, splitter=True, intake=False, vents=False, wing=None, exhaust=None,
                       diffuser=False, seams=False, rim_style="dish", spokes=6)
    y = b.y
    # quadrillage de la gaufrette : rainures croisées sur le capot et le coffre
    for t in [0.05 + k * 0.045 for k in range(7)] + [0.86 + k * 0.035 for k in range(4)]:
        b.patch(rrect(0, y(t), 8.0, 0.1, 0.02), "xy", 0, 12, "groove", lift=0.01, th=0.03)
    for x in (-2.1, -1.4, -0.7, 0.0, 0.7, 1.4, 2.1):
        b.patch(rrect(x, y(0.19), 0.1, y(0.34) - y(0.03), 0.02), "xy", 0, 12, "groove", lift=0.01, th=0.03)
        b.patch(rrect(x, y(0.92), 0.1, y(0.99) - y(0.85), 0.02), "xy", 0, 12, "groove", lift=0.01, th=0.03)
    # flancs : losanges en relief puis la bande de crème
    for t in [0.28 + k * 0.06 for k in range(8)]:
        b.patch(rrect(y(t), 1.0, 0.09, 0.9, 0.02), "yz", 0, 8, "groove", lift=0.01, th=0.03, mirror=True)
    b.patch(rrect(0, 1.62, 40, 0.34, 0.08), "yz", 0, 8, "cream", lift=0.02, th=0.04, mirror=True)
    b.patch(rrect(0, 1.62, 40, 0.34, 0.08), "xz", y(0) - 1, y(0.04), "cream", lift=0.02, th=0.04)
    # coulures de chocolat sur le toit et le haut du pare-brise
    drips = [(-1.1, 0.0), (-0.6, 0.12), (-0.1, 0.04), (0.45, 0.15), (0.95, 0.02)]
    for x, d in drips:
        cab.patch(chaikin(rrect(x, y(P["cab_t"][1]) - 0.15 - d * 3, 0.32, 0.9 + d * 4, 0.15), 1), "xy", 0, 12, "choco", lift=0.02, th=0.03)
    sprinkles_on(c, cab, n=14, seed=31)
    # deux boosters en cornet de gaufrette sur les hanches arrière (pointe vers l'avant)
    zt_ = P["tail"]
    for sd in (1, -1):
        x, z = sd * 2.0, zt_ + 0.45
        yb_ = y(1.0) + 0.2
        prof = [(0.0, 0.2), (0.62, 0.05), (0.6, -1.2), (0.35, -2.6), (0.0, -3.0)]
        c.lathe(prof, (x, yb_, z), "paint", axis="Y", segs=12, smooth=False)
        for k in range(3):
            torus(c, (x, yb_ - 0.55 - 0.7 * k, z), 0.6 - 0.11 * k, 0.07, "groove", axis="Y", segs=12, rsegs=4)
        torus(c, (x, yb_ + 0.05, z), 0.6, 0.13, "cream", axis="Y", segs=14, rsegs=6)
        c.cyl((x, yb_ + 0.25, z), 0.42, 0.3, "choco", "Y", 14, 0.05)
        flames(c, [(x, yb_ + 0.4, z)], "flame", "flame2", 1.7, d=(0, 1, 0))
        # support entre le booster et la caisse
        c.box((sd * 1.55, yb_ - 1.2, zt_ + 0.12), (0.5, 1.6, 0.3), "choco", bevel=0.1)
        # aileron vertical en chocolat
        c.prism(chaikin([(yb_ - 1.8, 0.0), (yb_ + 0.1, 0.0), (yb_ + 0.2, 1.0), (yb_ - 0.6, 0.35)], 1), "yz",
                sd * 2.0 - 0.07, sd * 2.0 + 0.07, "choco", bevel=0.04)
    return c


def royal_confection():
    c = Car("royal_confection", "Royal Confection", "Divine", 5, 100, 1.0)
    base_roles(c, (250, 200, 225), rim=(240, 190, 70), rim_mat="M", caliper=(240, 190, 70))
    c.role("gold", (240, 190, 70), "M")
    c.role("gem", (255, 80, 160), "N")
    c.role("white", (252, 250, 255), "P")
    c.role("sparkle", (255, 240, 200), "N")
    b, cab, P = sports(c, L=12.6, W=6.1, nose=1.4, hood=2.0, cowl=0.3, belt=2.35, tail=2.45, cab_t=(0.28, 0.41, 0.6, 0.86),
                       roof=3.5, cab_w=(0.8, 0.6), fastback=0.6, head="angry", wing="swan", wing_h=0.9, wing_role="gold",
                       exhaust="twin", vents=True, stripes=[(0.0, 0.25)], stripe_role="gold", spokes=6)
    y = b.y
    b.patch(stroke([(y(0.05), 1.0), (y(0.4), 1.25), (y(0.7), 1.1), (y(0.96), 1.4)], 0.12), "yz", 0, 8, "gold", lift=0.012, th=0.03, mirror=True)
    crown(c, 0, y(0.5), P["roof"] + 0.05, s=1.1)
    angel_wings(c, (2.2, y(0.86), 2.6), 3.6, 1.6, "white", tip_role="gold", n=6, back=1.2)
    sparkles(c, b, "sparkle", n=18, seed=61)
    return c



# ================================================================== ZONE 6 : ruines anciennes
def stone_wheel(c, x, y, r, w, glow=None):
    c.wheel_spot(x, y, r, r, w)
    sd = 1 if x > 0 else -1
    prof = [(0.0, -w / 2), (r * 0.9, -w / 2), (r, -w / 2 + 0.15), (r, w / 2 - 0.15), (r * 0.9, w / 2), (r * 0.35, w / 2 + 0.1), (0.0, w / 2 + 0.1)]
    c.lathe([(a, b * sd) for (a, b) in prof] if sd > 0 else [(a, -b) for (a, b) in reversed(prof)], (x, y, r), "stone", segs=10, smooth=False)
    for k in range(6):
        a = 2 * math.pi * k / 6 + 0.3
        c.box((x + sd * (w / 2 + 0.02), y + r * 0.62 * math.cos(a), r + r * 0.62 * math.sin(a)), (0.12, 0.35, 0.35), "stone2", R=RX(math.degrees(a)), bevel=0.06)
    if glow:
        c.cyl((x + sd * (w / 2 + 0.08), y, r), r * 0.28, 0.08, glow, "X", 12, 0.02)


def stone_chariot():
    c = Car("stone_chariot", "Stone Chariot", "Epic", 6, 50, 1.0)
    base_roles(c, (150, 146, 134), rim=(120, 116, 106), rim_mat="S", light=(255, 220, 140))
    c.role("stone", (128, 124, 114), "S")
    c.role("stone2", (104, 100, 92), "S")
    c.role("copper", (190, 110, 60), "M")
    c.role("moss", (96, 140, 70), "K")
    P = dict(L=13.4, W=7.0, r=1.5, tw=1.4, axles=(0.18, 0.8), ride=1.0, belt=3.1, roof=5.1, cab_t=(0.27, 0.38, 0.78, 0.9),
             flare=0.38, round_=0.28, grille_bar="stone2", bumper="copper", body_role="paint", flares_role="stone2")
    c.roles["paint"] = ((150, 146, 134), "S", 0, 0)
    b, cab = pickup(c, P)
    y = b.y
    # blocs de pierre gravés sur les flancs et le capot
    rng = random.Random(71)
    for k in range(6):
        t = 0.3 + k * 0.09
        b.patch(rrect(y(t), 2.25, 0.95, 1.1, 0.12), "yz", 0, 8, "stone2", lift=0.03, th=0.06, mirror=True)
    b.patch(rrect(0, y(0.12), 3.0, 1.8, 0.2), "xy", 0, 12, "stone2", lift=0.03, th=0.06)
    blobs(c, b, "moss", [(y(0.25), 1.4, 0.6, 0.25), (y(0.75), 1.25, 0.7, 0.25)], seed=72, lift=0.04)
    for t in (0.18, 0.8):
        for sd in (1, -1):
            stone_wheel(c, sd * (7.0 / 2 - 0.58), y(t), 1.5, 1.4)
    return c


def temple_striker():
    c = Car("temple_striker", "Temple Striker", "Epic", 6, 50, 1.1)
    base_roles(c, (176, 170, 146), rim=(60, 200, 190), rim_mat="P", light=(140, 255, 240), caliper=(60, 200, 190))
    c.roles["paint"] = ((176, 170, 146), "S", 0, 0)
    c.role("glow", (60, 240, 220), "N")
    c.role("moss", (96, 150, 70), "K")
    c.role("gold", (220, 180, 80), "M")
    b, cab, P = sports(c, L=12.6, W=6.1, nose=1.4, hood=2.0, cowl=0.3, belt=2.35, tail=2.45, cab_t=(0.28, 0.41, 0.6, 0.86),
                       roof=3.5, cab_w=(0.8, 0.6), fastback=0.6, head="angry", wing="gt", wing_h=0.9, wing_role="gold",
                       exhaust="center", vents=True, spokes=5)
    y = b.y
    for (pts) in ([(y(0.08), 1.2), (y(0.2), 1.2), (y(0.25), 1.5), (y(0.4), 1.5)], [(y(0.6), 1.0), (y(0.7), 1.0), (y(0.74), 1.4), (y(0.92), 1.4)]):
        b.patch(stroke(pts, 0.08), "yz", 0, 8, "glow", lift=0.012, th=0.03, mirror=True)
    for sd in (1, -1):
        b.patch(stroke([(sd * 0.5, y(0.03)), (sd * 0.5, y(0.15)), (sd * 1.2, y(0.22))], 0.08), "xy", 0, 12, "glow", lift=0.012, th=0.03)
    blobs(c, b, "moss", [(y(0.12), 0.9, 0.6, 0.25), (y(0.55), 0.75, 0.9, 0.22), (y(0.95), 1.6, 0.5, 0.3)], seed=73, lift=0.02)
    blobs(c, b, "moss", [(1.5, y(0.08), 0.6, 0.5), (-1.7, y(0.9), 0.6, 0.5)], plane="xy", seed=74, lift=0.02)
    return c


def obsidian_stalker():
    c = Car("obsidian_stalker", "Obsidian Stalker", "Legendary", 6, 50, 1.0)
    base_roles(c, (22, 20, 30), rim=(24, 22, 30), rim_mat="P", light=(200, 120, 255), glass=(40, 20, 60), caliper=(170, 80, 255))
    c.role("glow", (170, 80, 255), "N")
    b, cab, P = sports(c, L=12.8, W=6.2, nose=1.3, hood=1.9, cowl=0.27, belt=2.3, tail=2.45, cab_t=(0.27, 0.4, 0.58, 0.87),
                       roof=3.4, cab_w=(0.78, 0.56), fastback=0.55, head="angry", wing="gt", wing_h=1.0, wing_role="paint",
                       exhaust="quad", vents=True, spokes=6)
    y = b.y
    b.patch(stroke([(y(0.06), 0.95), (y(0.3), 0.9), (y(0.5), 1.15), (y(0.85), 1.1), (y(0.97), 1.5)], 0.07), "yz", 0, 8, "glow", lift=0.012, th=0.03, mirror=True)
    b.patch(stroke([(y(0.42), 2.0), (y(0.6), 2.15), (y(0.8), 2.0)], 0.06), "yz", 0, 8, "glow", lift=0.012, th=0.03, mirror=True)
    for t in (0.18, 0.81):
        for sd in (1, -1):
            torus(c, (sd * (3.1 - 0.55 + 0.6), y(t), 1.2), 0.82, 0.04, "glow", axis="X", segs=28, rsegs=4)
    return c


def relic_raider():
    c = Car("relic_raider", "Relic Raider", "Legendary", 6, 50, 1.1)
    base_roles(c, (196, 168, 116), rim=(120, 100, 70), rim_mat="P", light=(255, 236, 190))
    c.role("gold", (214, 170, 70), "M")
    c.role("dirt", (140, 116, 76), "K")
    c.role("wood", (150, 100, 56), "W")
    c.role("cloth", (90, 96, 70), "K")
    P = dict(L=13.6, W=6.8, r=1.5, tw=1.4, axles=(0.18, 0.8), ride=1.05, belt=3.3, roof=5.8, cab_t=(0.27, 0.34, 0.84, 0.93),
             flare=0.32, round_=0.08, grille_bar="gold")
    b, cab = pickup(c, P)
    y = b.y
    blobs(c, b, "dirt", [(y(0.12), 1.4, 0.8, 0.35), (y(0.55), 1.3, 1.4, 0.3), (y(0.88), 1.6, 0.7, 0.35)], seed=81, lift=0.012)
    # pare-buffle doré, phares ronds
    c.tube([(-2.4, y(0) - 0.55, 1.3), (-2.4, y(0) - 0.8, 3.0), (2.4, y(0) - 0.8, 3.0), (2.4, y(0) - 0.55, 1.3)], 0.15, "gold", fillet=0.5)
    c.tube([(-1.4, y(0) - 0.8, 3.0), (-1.4, y(0) - 0.7, 1.6)], 0.11, "gold")
    c.tube([(1.4, y(0) - 0.8, 3.0), (1.4, y(0) - 0.7, 1.6)], 0.11, "gold")
    # galerie de toit avec caisses et projecteurs
    roof = P["roof"]
    c.tube([(-2.4, y(0.36), roof + 0.4), (-2.4, y(0.86), roof + 0.4), (2.4, y(0.86), roof + 0.4), (2.4, y(0.36), roof + 0.4)], 0.09, "gold", fillet=0.3, closed=True)
    for k in range(4):
        c.box((0, y(0.4 + k * 0.13), roof + 0.32), (4.8, 0.14, 0.12), "dark", bevel=0.04)
    c.box((-1.0, y(0.62), roof + 0.95), (1.6, 1.4, 0.9), "wood", bevel=0.08)
    c.box((1.1, y(0.7), roof + 0.85), (1.3, 1.6, 0.7), "cloth", bevel=0.2)
    c.box((-1.0, y(0.62), roof + 0.95), (1.62, 0.12, 0.92), "gold", bevel=0.03)
    for k in range(4):
        x = -1.5 + k
        c.cyl((x, y(0.37), roof + 0.75), 0.26, 0.3, "gold", "Y", 14, 0.05)
        c.cyl((x, y(0.37) - 0.16, roof + 0.75), 0.2, 0.04, "light", "Y", 14, 0.0)
    # roue de secours à l'arrière
    c.lathe([(0.0, 0.0), (1.0, 0.0), (1.15, 0.15), (1.15, 0.6), (1.0, 0.75), (0.0, 0.75)], (0, y(1.0) + 0.1, 2.6), "tyre", axis="Y", segs=22)
    c.cyl((0, y(1.0) + 0.9, 2.6), 0.6, 0.1, "gold", "Y", 18, 0.03)
    return c


def sarcophagus_v12():
    c = Car("sarcophagus_v12", "Sarcophagus V12", "Mythic", 6, 100, 1.0)
    base_roles(c, (18, 104, 108), rim=(230, 184, 70), rim_mat="M", caliper=(230, 184, 70), light=(255, 230, 160))
    c.role("gold", (230, 184, 70), "M")
    b, cab, P = sports(c, L=12.8, W=6.2, nose=1.4, hood=2.0, cowl=0.3, belt=2.35, tail=2.45, cab_t=(0.28, 0.41, 0.6, 0.86),
                       roof=3.5, cab_w=(0.8, 0.6), fastback=0.6, head="angry", wing="gt", wing_h=1.0, wing_role="gold",
                       exhaust="quad", vents=True, stripes=[(0.0, 0.9)], stripe_role="gold", spokes=10, rim_style="mesh")
    y = b.y
    for (pts, w) in (([(y(0.04), 1.05), (y(0.35), 1.05), (y(0.5), 1.4), (y(0.95), 1.4)], 0.14), ([(y(0.2), 0.75), (y(0.9), 0.75)], 0.08)):
        b.patch(stroke(pts, w), "yz", 0, 8, "gold", lift=0.012, th=0.03, mirror=True)
    # ailes de faucon sur les dérives de l'aileron
    for sd in (1, -1):
        feath = chaikin([(y(0.94) - 0.3, 3.4), (y(0.94) + 1.4, 4.6), (y(0.94) + 1.1, 3.95), (y(0.94) + 1.6, 3.9), (y(0.94) + 0.9, 3.4)], 1)
        c.prism(feath, "yz", sd * 2.9 - 0.06, sd * 2.9 + 0.06, "gold", bevel=0.03)
    return c


def colossus_of_ash():
    """Monster-truck de roche volcanique : caisse de basalte fendue de lave, gueule de lave à dents de
    pierre, yeux de braise, rochers et pics sur le toit, cheminées de cendre, roues de pierre géantes."""
    c = Car("colossus_of_ash", "Colossus of Ash", "Secret", 6, 100, 1.0)
    base_roles(c, (62, 58, 58), rim=(84, 80, 78), rim_mat="S", light=(255, 150, 40), tail=(255, 90, 20))
    c.roles["paint"] = ((62, 58, 58), "B", 0, 0)
    c.role("stone", (88, 84, 82), "S")
    c.role("stone2", (48, 45, 46), "B")
    c.role("ash", (150, 146, 140), "S")
    lava_roles(c)
    L, W, r = 14.0, 7.6, 1.9
    P = dict(L=L, W=W, r=r, tw=1.7, axles=(0.18, 0.8), ride=1.6, belt=4.0, roof=6.0, cab_t=(0.3, 0.38, 0.6, 0.66),
             flare=0.42, round_=0.2, grille_bar="stone2", bumper="stone2", flares_role="stone", wheels=False,
             bed=True, face=False)
    b, cab = pickup(c, P)
    y = b.y
    rng = random.Random(97)
    # fissures de lave sur les flancs, le capot et le toit
    side_cracks(c, b, "lava", n=7, seed=93, z0=2.1, z1=3.8, top=6, w=0.11)
    # face de bête : arcade de pierre, yeux de braise en fente, gueule sombre à dents de pierre et lave au fond
    yf0, yf1 = y(0) - 1, y(0.06)
    for sd in (1, -1):
        eye = chaikin([(sd * 0.75, 3.55), (sd * (W / 2 - 0.55), 3.85), (sd * (W / 2 - 0.65), 3.48), (sd * 1.1, 3.3)], 2)
        b.patch(eye if sd > 0 else list(reversed(eye)), "xz", yf0, yf1, "stone2", lift=0.012, th=0.06)
        eye2 = chaikin([(sd * 0.95, 3.55), (sd * (W / 2 - 0.75), 3.74), (sd * (W / 2 - 0.8), 3.52), (sd * 1.2, 3.42)], 2)
        b.patch(eye2 if sd > 0 else list(reversed(eye2)), "xz", yf0, yf1, "lava", lift=0.04, th=0.03)
    c.box((0, y(0) + 0.05, 4.05), (W - 0.6, 0.9, 0.38), "stone", R=RX(-8), bevel=0.14)
    mouth = chaikin([(-2.1, 3.1), (2.1, 3.1), (1.8, 2.35), (0.0, 2.2), (-1.8, 2.35)], 2)
    b.patch(mouth, "xz", yf0, yf1, "stone2", lift=0.012, th=0.06)
    b.patch(chaikin([(-1.6, 2.85), (1.6, 2.85), (1.4, 2.5), (0.0, 2.42), (-1.4, 2.5)], 2), "xz", yf0, yf1, "lava2", lift=0.03, th=0.03)
    for k in range(6):
        x = -1.6 + k * 0.64
        c.cyl((x, y(0) - 0.2, 2.86), 0.2, 0.5, "ash", "Z", 5, 0.03, r2=0.02, R=RX(180))
        if k < 5:
            c.cyl((x + 0.32, y(0) - 0.2, 2.45), 0.17, 0.4, "ash", "Z", 5, 0.03, r2=0.02)
    # cornes de basalte recourbées sur les ailes avant
    for sd in (1, -1):
        base = Vector((sd * (W / 2 - 0.9), y(0.12), 4.3))
        segs_ = [(0.0, 0.42), (0.55, 0.34), (1.05, 0.25), (1.45, 0.15), (1.7, 0.04)]
        prev = base
        for k in range(1, len(segs_)):
            a = math.radians(20 + 32 * k)
            pt = base + Vector((sd * 0.35 * k, -math.cos(a) * segs_[k][0] * 0.9, math.sin(a) * segs_[k][0]))
            d = pt - prev
            c.cyl(tuple((prev + pt) / 2), segs_[k - 1][1], d.length + 0.12, "ash", "Z", 7, 0.02, r2=segs_[k][1], R=look_R(tuple(d)))
            prev = pt
    # plaques de roche en relief sur les flancs (les fissures de lave passent entre elles)
    for (t, z, w_, h_) in ((0.3, 2.6, 1.5, 0.9), (0.42, 3.3, 1.2, 0.7), (0.52, 2.5, 1.4, 0.8), (0.64, 3.2, 1.3, 0.75)):
        b.patch(chaikin(rrect(y(t), z, w_, h_, 0.1), 1), "yz", 0, 10, "stone", lift=0.05, th=0.08, mirror=True)
    # pics de basalte et rocher sur le toit
    zr = P["roof"]
    for (x, t, h, rr_) in ((0.0, 0.47, 1.5, 0.42), (-1.3, 0.42, 1.1, 0.34), (1.3, 0.42, 1.1, 0.34), (-0.8, 0.55, 0.9, 0.3), (0.8, 0.55, 0.9, 0.3)):
        c.cyl((x, y(t), zr + h / 2 - 0.05), rr_, h, "stone2", "Z", 5, 0.03, r2=0.02, R=RY(x * 10) @ RX(12))
    c.ball((0, y(0.49), zr + 0.1), (1.2, 1.0, 0.45), "stone", segs=6)
    # benne pleine de braises : lit de lave et blocs de roche
    tb0 = P["cab_t"][3] + 0.02
    yb0, yb1 = y(tb0), y(0.975)
    c.box((0, (yb0 + yb1) / 2, P["belt"] - 0.2), (W - 1.0, yb1 - yb0 - 0.2, 0.25), "lava2", bevel=0.05)
    for k in range(9):
        t = tb0 + 0.03 + (0.94 - tb0) * rng.random()
        c.ball((rng.uniform(-2.3, 2.3), y(t), P["belt"] + 0.15), rng.uniform(0.35, 0.6), rng.choice(("stone", "stone2", "ash")), segs=5)
    # deux cheminées de cendre derrière la cabine, lave au sommet
    for sd in (1, -1):
        x = sd * (W / 2 - 0.7)
        c.cyl((x, y(0.69), zr + 0.3), 0.36, 3.2, "stone2", "Z", 7, 0.05, r2=0.3)
        c.cyl((x, y(0.69), zr + 1.95), 0.42, 0.25, "stone", "Z", 7, 0.05)
        c.cyl((x, y(0.69), zr + 2.1), 0.28, 0.08, "lava", "Z", 7, 0.0)
        # panache de cendre : chaque boule monte, grossit et s'efface en boucle (décalées dans le temps)
        for k, (dy, dz, rad) in enumerate(((0.1, 0.45, 0.42), (0.45, 1.05, 0.55), (0.95, 1.65, 0.68))):
            with c.anim("puff", "puff", (x + sd * 0.1 * k, y(0.69) + dy, zr + 2.1 + dz), (0.05 * sd, 0.35, 1), rise=1.8, speed=0.45, phase=k / 3):
                c.ball((x + sd * 0.1 * k, y(0.69) + dy, zr + 2.1 + dz), rad, "ash", segs=6)
        c.emit("smoke", (x, y(0.69), zr + 2.2), (0.05 * sd, 0.3, 1), size=1.6, color=(70, 64, 62))
        c.emit("embers", (x, y(0.69), zr + 2.2), (0, 0.2, 1), size=0.25, color=(255, 130, 30))
    # roues de pierre géantes, moyeux de lave, crampons de roche
    for t in P["axles"]:
        for sd in (1, -1):
            x = sd * (W / 2 - P["tw"] / 2 + 0.2)
            stone_wheel(c, x, y(t), r, P["tw"], glow="lava")
            for k in range(10):
                a = 2 * math.pi * k / 10
                c.box((x, y(t) + r * math.cos(a), r + r * math.sin(a)), (P["tw"] * 0.9, 0.36, 0.3), "stone2",
                      R=RX(math.degrees(a)), bevel=0.06, seg=1)
    return c


def chronos_relic():
    c = Car("chronos_relic", "Chronos Relic", "Divine", 6, 100, 1.0)
    base_roles(c, (226, 224, 216), rim=(230, 190, 80), rim_mat="M", caliper=(230, 190, 80), light=(255, 240, 200))
    c.role("gold", (230, 190, 80), "M")
    c.role("glyph", (255, 220, 120), "N")
    b, cab, P = sports(c, L=12.8, W=6.2, nose=1.35, hood=1.95, cowl=0.28, belt=2.3, tail=2.45, cab_t=(0.27, 0.4, 0.58, 0.86),
                       roof=3.45, cab_w=(0.8, 0.58), fastback=0.6, head="angry", wing="swan", wing_h=1.0, wing_role="gold",
                       exhaust="center", vents=True, spokes=6)
    y = b.y
    b.patch(stroke([(y(0.04), 1.0), (y(0.4), 1.2), (y(0.75), 1.05), (y(0.97), 1.45)], 0.1), "yz", 0, 8, "gold", lift=0.012, th=0.03, mirror=True)
    for k in range(5):
        b.patch(ellipse(y(0.15 + k * 0.17), 1.65, 0.18, 0.18, 10), "yz", 0, 8, "glyph", lift=0.014, th=0.03, mirror=True)
    # anneaux du temps qui tournent autour de la voiture
    orbit(c, (0, 0, 2.2), 5.0, "gold", tilt=(14, 0, 20), r=0.09, beads=8, bead_role="glyph")
    orbit(c, (0, 0, 2.4), 4.3, "glyph", tilt=(-12, 8, -30), r=0.05)
    c.decor_roles = ()
    return c


# ================================================================== ZONE 7 : astrale / divine
def starlight_gt():
    c = Car("starlight_gt", "Starlight GT", "Legendary", 7, 100, 1.0)
    base_roles(c, (24, 34, 96), rim=(230, 234, 246), rim_mat="M", caliper=(240, 200, 90), light=(220, 235, 255))
    c.role("gold", (240, 200, 90), "M")
    c.role("star", (255, 250, 220), "N")
    b, cab, P = sports(c, L=12.0, W=6.0, nose=1.5, hood=2.1, cowl=0.36, belt=2.4, tail=2.5, round_=0.5, crown=0.05,
                       cab_t=(0.33, 0.45, 0.6, 0.8), roof=3.65, cab_w=(0.8, 0.62), fastback=0.75, head="slit",
                       wing="duck", wing_role="paint", exhaust="twin", spokes=10, rim_style="mesh")
    y = b.y
    b.patch(stroke([(y(0.03), 0.75), (y(0.97), 0.75)], 0.08), "yz", 0, 8, "gold", lift=0.012, th=0.03, mirror=True)
    sparkles(c, b, "star", n=40, seed=101, size=(0.04, 0.1), targets=[b, cab])
    return c


def nebula_drift():
    c = Car("nebula_drift", "Nebula Drift", "Mythic", 7, 50, 1.0)
    base_roles(c, (60, 60, 200), rim=(230, 190, 90), rim_mat="M", caliper=(230, 190, 90))
    c.role("neb1", (200, 80, 220), "P")
    c.role("neb2", (120, 180, 255), "P")
    c.role("gold", (230, 190, 90), "M")
    c.role("star", (255, 240, 255), "N")
    b, cab, P = sports(c, L=12.6, W=6.1, nose=1.4, hood=2.0, cowl=0.3, belt=2.35, tail=2.45, cab_t=(0.28, 0.41, 0.6, 0.86),
                       roof=3.5, cab_w=(0.8, 0.6), fastback=0.6, head="angry", wing="gt", wing_h=0.9, wing_role="paint",
                       exhaust="twin", vents=True, spokes=5)
    y = b.y
    blobs(c, b, "neb1", [(y(0.3), 1.3, 1.6, 0.5), (y(0.8), 1.5, 1.2, 0.5)], seed=111, lift=0.01)
    blobs(c, b, "neb2", [(y(0.5), 1.0, 1.0, 0.3), (y(0.15), 1.6, 0.7, 0.25)], seed=112, lift=0.016)
    blobs(c, b, "neb1", [(0.8, y(0.12), 1.1, 0.9), (-0.9, y(0.88), 1.2, 0.8)], plane="xy", seed=113, lift=0.01)
    b.patch(stroke([(y(0.08), 0.8), (y(0.3), 0.8), (y(0.36), 1.0)], 0.1), "yz", 0, 8, "gold", lift=0.02, th=0.03, mirror=True)
    sparkles(c, b, "star", n=20, seed=114, size=(0.04, 0.09))
    return c


def solar_flare():
    c = Car("solar_flare", "Solar Flare", "Mythic", 7, 50, 1.0)
    base_roles(c, (255, 165, 45), rim=(240, 200, 90), rim_mat="M", caliper=(255, 80, 30), light=(255, 250, 220))
    c.role("sun", (255, 220, 90), "N")
    c.role("deep", (230, 90, 20), "P")
    b, cab, P = sports(c, L=12.8, W=6.2, nose=1.35, hood=1.95, cowl=0.28, belt=2.3, tail=2.45, cab_t=(0.27, 0.4, 0.58, 0.86),
                       roof=3.45, cab_w=(0.8, 0.58), fastback=0.6, head="angry", wing="gt", wing_h=1.0, wing_role="paint",
                       exhaust="center", vents=True, spokes=6)
    y = b.y
    blobs(c, b, "deep", [(y(0.2), 0.9, 1.3, 0.35), (y(0.75), 0.85, 1.4, 0.35)], seed=121, lift=0.01)
    for (pts, w) in (([(y(0.05), 1.3), (y(0.25), 1.5), (y(0.45), 1.35), (y(0.7), 1.7), (y(0.95), 1.55)], 0.1),):
        b.patch(stroke(pts, w), "yz", 0, 8, "sun", lift=0.014, th=0.03, mirror=True)
    sparkles(c, b, "sun", n=24, seed=122, size=(0.05, 0.11))
    return c


def aether_valkyrie():
    c = Car("aether_valkyrie", "Aether Valkyrie", "Secret", 7, 100, 1.0)
    base_roles(c, (244, 244, 250), rim=(236, 190, 80), rim_mat="M", caliper=(236, 190, 80), light=(255, 246, 220))
    c.role("gold", (236, 190, 80), "M")
    c.role("white", (255, 255, 255), "P")
    c.role("glow", (255, 230, 160), "N")
    b, cab, P = sports(c, L=12.8, W=6.2, nose=1.4, hood=2.0, cowl=0.3, belt=2.35, tail=2.45, cab_t=(0.28, 0.41, 0.6, 0.86),
                       roof=3.5, cab_w=(0.8, 0.6), fastback=0.6, head="angry", wing="duck", wing_role="paint",
                       exhaust="center", vents=True, stripes=[(0.0, 0.2)], stripe_role="gold", spokes=6)
    y = b.y
    b.patch(stroke([(y(0.04), 1.0), (y(0.4), 1.25), (y(0.75), 1.1), (y(0.97), 1.45)], 0.1), "yz", 0, 8, "gold", lift=0.012, th=0.03, mirror=True)
    angel_wings(c, (2.3, y(0.7), 2.5), 4.6, 2.0, "white", tip_role="gold", n=7, out=18)
    sparkles(c, b, "glow", n=14, seed=131)
    return c


def astral_sovereign():
    c = Car("astral_sovereign", "Astral Sovereign", "Divine", 7, 50, 1.0)
    base_roles(c, (44, 28, 104), rim=(236, 190, 80), rim_mat="M", caliper=(236, 190, 80), light=(220, 210, 255))
    c.role("gold", (236, 190, 80), "M")
    c.role("star", (255, 240, 200), "N")
    c.role("ring", (255, 215, 120), "N")
    b, cab, P = sports(c, L=12.8, W=6.2, nose=1.35, hood=1.95, cowl=0.28, belt=2.3, tail=2.45, cab_t=(0.27, 0.4, 0.58, 0.86),
                       roof=3.45, cab_w=(0.78, 0.56), fastback=0.6, head="angry", wing="gt", wing_h=1.0, wing_role="gold",
                       exhaust="quad", vents=True, spokes=6)
    y = b.y
    b.patch(stroke([(y(0.04), 0.9), (y(0.3), 0.9), (y(0.45), 1.3), (y(0.97), 1.3)], 0.1), "yz", 0, 8, "gold", lift=0.012, th=0.03, mirror=True)
    for sd in (1, -1):
        b.patch(stroke([(sd * 0.4, y(0.02)), (sd * 0.9, y(0.2)), (sd * 0.9, y(0.3))], 0.1), "xy", 0, 12, "gold", lift=0.012, th=0.03)
    sparkles(c, b, "star", n=30, seed=141, size=(0.04, 0.1), targets=[b, cab])
    orbit(c, (0, 0, 2.0), 5.2, "ring", tilt=(16, 0, 18), r=0.07, beads=6, bead_role="star")
    orbit(c, (0, 0, 2.3), 4.5, "ring", tilt=(-14, 6, -28), r=0.05)
    return c


def omnipotence_prime():
    c = Car("omnipotence_prime", "Omnipotence Prime", "Divine", 7, 50, 1.2)
    base_roles(c, (232, 182, 64), rim=(255, 236, 170), rim_mat="M", caliper=(255, 255, 255), light=(255, 252, 230))
    c.roles["paint"] = ((232, 182, 64), "M", 0, 0)
    c.role("white", (255, 252, 240), "P")
    c.role("halo", (255, 240, 170), "N")
    c.role("deep", (190, 140, 40), "M")
    b, cab, P = sports(c, L=12.8, W=6.2, nose=1.4, hood=2.0, cowl=0.3, belt=2.35, tail=2.45, cab_t=(0.28, 0.41, 0.6, 0.86),
                       roof=3.5, cab_w=(0.8, 0.6), fastback=0.6, head="angry", wing="swan", wing_h=1.0, wing_role="deep",
                       exhaust="center", vents=True, stripes=[(0.0, 0.3)], stripe_role="deep", spokes=6)
    y = b.y
    angel_wings(c, (2.3, y(0.72), 2.5), 4.8, 2.0, "white", tip_role="halo", n=7, out=16)
    halo(c, (0, y(0.5), P["roof"] + 1.2), 1.3, "halo", r=0.14)
    sparkles(c, b, "halo", n=16, seed=151)
    return c


ALL = [dune_hopper, canyon_runner, red_rock_v8, frost_rally, glacier_drift, snowplow_titan, cinder_buggy, magma_interceptor,
       basalt_bruiser, pyro_dragster, inferno_gt, spore_rover, emerald_striker, toxic_viper, prism_phantom, bio_volt_apex,
       sugar_kart, mint_cruiser, cotton_candy_coupe, caramel_gt, berry_blitz, wafer_rocket, royal_confection,
       stone_chariot, temple_striker, obsidian_stalker, relic_raider, sarcophagus_v12, colossus_of_ash, chronos_relic,
       starlight_gt, nebula_drift, solar_flare, aether_valkyrie, astral_sovereign, omnipotence_prime]
