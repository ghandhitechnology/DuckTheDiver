"""Makes the pixel art for the playground and the school of Empty Windows.

Run from the project folder:  python3 tools/make_yard_art.py
Names of steps after it draw only those:  python3 tools/make_yard_art.py view deep
Needs Pillow and numpy. It uses the palettes and the light of make_city_art.py.

Things that turn (the horses, the disc, the globe) are small solids. They are drawn once from every
side, so the game can show them turning without any 3D.
"""
import math
import os
import random
import sys

import numpy as np
from PIL import Image, ImageDraw

from make_art import OUT, bayer, branch, noise, ramp, rgb, save
from make_city_art import ID, TABLE, Sheet, edge_light, haze, leaves, shade_bark, thing

LEAN = 0.17  ## How far you look down on round things. The roundabout in the game uses the same number.
LIT, TONES = ["#7d8a58", "#9a9258", "#b59a56"], ["#36483d", "#4a5c44", "#5f6d48", "#77784a"]


def tones(value, mat, solid):
    """Colours for brightness 0 to 1 and a material for every pixel, dithered."""
    h, w = value.shape
    i = np.clip(np.floor(np.clip(value, 0, 1) * 6 + (bayer(h, w) - 0.5) * 0.6 + 0.5), 0, 6).astype(int)
    out = np.zeros((h, w, 4), np.uint8)
    out[..., :3] = TABLE[mat, i]
    out[..., 3] = solid * 255
    return Image.fromarray(out)


# --------------------------------------------------------------------------- solids

def capsule(a, b, ra, rb):
    a, b = np.array(a, float), np.array(b, float)

    def f(p):
        d = b - a
        t = np.clip(((p - a) @ d) / max(1e-6, d @ d), 0, 1)
        return np.linalg.norm(p - a - t[..., None] * d, axis=-1) - (ra + (rb - ra) * t)
    return f


def egg(c, r):
    c, r = np.array(c, float), np.array(r, float)
    return lambda p: (np.linalg.norm((p - c) / r, axis=-1) - 1) * r.min()


def turntable(parts, w, h, foot, turns, seed=1):
    """Draws a solid from every side. parts: (distance function, material, shade). x is its nose, y is up,
    z its side. foot is the pixel where (0, 0, 0) ends up."""
    e = math.asin(LEAN)
    ys, xs = np.mgrid[0:h, 0:w].astype(float)
    sx, sy = xs - foot[0] + 0.5, ys - foot[1] + 0.5
    light = np.array([0.36, 0.84, 0.4])
    light /= np.linalg.norm(light)
    chips = noise(64, 64, 9, 8, seed, 3)
    sheet = Image.new("RGBA", (w * turns, h))
    for k in range(turns):
        yaw = k * math.tau / turns
        c, s = math.cos(yaw), math.sin(yaw)

        def local(p):  # From what you see to the thing itself. p is right, up, towards you.
            return np.stack([p[..., 0] * c + p[..., 2] * s, p[..., 1], -p[..., 0] * s + p[..., 2] * c], -1)

        def nearest(p):
            q = local(p)
            return np.stack([f(q) for f, _, _ in parts])
        depth = np.full((h, w), np.nan)
        reach = 30.0
        for d in np.arange(reach, -reach, -0.5):
            p = np.stack([sx, -sy * math.cos(e) + d * math.sin(e), sy * math.sin(e) + d * math.cos(e)], -1)
            hit = (nearest(p).min(0) < 0) & np.isnan(depth)
            depth[hit] = d
        solid = ~np.isnan(depth)
        d = np.nan_to_num(depth)
        p = np.stack([sx, -sy * math.cos(e) + d * math.sin(e), sy * math.sin(e) + d * math.cos(e)], -1)
        all_d = nearest(p)
        which = all_d.argmin(0)
        n = np.stack([nearest(p + np.eye(3)[i] * 0.7).min(0) - nearest(p - np.eye(3)[i] * 0.7).min(0) for i in range(3)], -1)
        n /= np.maximum(1e-6, np.linalg.norm(n, axis=-1, keepdims=True))
        mats = np.array([ID[m] for _, m, _ in parts])[which]
        shade = np.array([s for _, _, s in parts])[which]
        q = local(p)
        chip = chips[(q[..., 1] * 2 + 20).astype(int) % 64, (q[..., 0] * 2 + q[..., 2] * 2 + 40).astype(int) % 64]
        worn = (chip > 0.66) & (which < 5)
        mats = np.where(worn, ID["wood"], mats)
        v = 0.34 + 0.4 * (n @ light) + shade + (chip - 0.5) * 0.12 - worn * 0.08
        sheet.paste(tones(v, mats, solid), (w * k, 0))
    return sheet


def horses():
    """Four small horses with chipped paint, each from 32 sides."""
    rows = []
    for mane, coat, saddle in (("wood", "teal", "ochre"), ("grey", "ochre", "teal"), ("rose", "china", "green"), ("wood", "green", "rose")):
        parts = [(egg((-1, 24, 0), (13.5, 6.4, 5.6)), coat, 0.0), (capsule((9, 26, 0), (15, 38, 0), 4.6, 3.2), coat, 0.0),
                 (capsule((15, 39, 0), (22, 34.5, 0), 3.5, 2.2), coat, 0.04), (egg((-9, 24.5, 0), (6.5, 6.6, 6.0)), coat, 0.0),
                 (egg((8, 24.5, 0), (6, 6.6, 5.4)), coat, 0.02),
                 (capsule((15, 41, 2), (15.4, 45, 2.4), 1.3, 0.6), coat, 0.04), (capsule((15, 41, -2), (15.4, 45, -2.4), 1.3, 0.6), coat, -0.04)]
        for x, z, knee, foot in ((9, 3.2, (15, 15), (12, 8)), (8, -3.2, (13, 13), (17, 6)), (-10, 3.4, (-13, 13), (-17, 5)), (-11, -3.4, (-16, 14), (-14, 6))):
            parts += [(capsule((x, 21, z), (knee[0], knee[1], z), 2.7, 1.7), coat, -0.03), (capsule((knee[0], knee[1], z), (foot[0], foot[1], z), 1.7, 1.3), coat, -0.05),
                      (capsule((foot[0], foot[1], z), (foot[0] + 0.6, foot[1] - 1.4, z), 1.7, 1.7), "metal", -0.12)]
        for i in range(5):  # Mane.
            parts.append((capsule((13.6 - i * 1.8, 41 - i * 3.2, 0), (10.4 - i * 1.6, 39 - i * 3.0, 0), 1.7, 1.2), mane, -0.02))
        parts += [(capsule((-14, 27, 0), (-20, 22, 0), 1.9, 2.4), mane, 0), (capsule((-20, 22, 0), (-21, 13, 0), 2.4, 0.9), mane, -0.04),
                  (egg((-1, 29.4, 0), (6.4, 2.4, 5.4)), saddle, 0.06), (egg((-1, 24.5, 0), (3.6, 6.0, 6.4)), saddle, -0.02),
                  (capsule((3, -2, 0), (3, 47, 0), 1.15, 1.15), "metal", 0.12), (capsule((3, 33.5, -4.5), (3, 33.5, 4.5), 1.0, 1.0), "metal", 0.1)]
        rows.append(turntable(parts, 48, 56, (24, 50), 32, len(rows) + 3))
    out = Image.new("RGBA", (48 * 32, 56 * 4))
    for i, r in enumerate(rows):
        out.paste(r, (0, 56 * i))
    save(out, "y_horses")


DISC = 88  ## Radius of the roundabout.


def disc():
    """The turning floor: eight painted wedges, worn through where children pushed off. A quarter turn in 15 steps."""
    w, h = DISC * 2 + 6, 44
    out = Image.new("RGBA", (w, h * 15))
    ys, xs = np.mgrid[0:h, 0:w].astype(float)
    cx, cy, b = w / 2, 17.0, DISC * LEAN
    worn = noise(256, 64, 64, 22, 7, 3)
    for k in range(15):
        x, z = (xs - cx + 0.5) / DISC, (ys - cy + 0.5) / b
        r = np.hypot(x, z)
        a = (np.arctan2(-z, x) - k * math.pi / 2 / 15) % math.tau
        top = r < 1
        rim = ~top & (np.abs(x) < 1) & (ys - cy + 0.5 > 0) & (ys - cy + 0.5 < b * np.sqrt(np.clip(1 - x * x, 0, 1)) + 7)
        wedge = (a // (math.pi / 4)).astype(int)
        q = worn[np.clip(r * 63, 0, 63).astype(int), ((a % (math.pi / 2)) / (math.pi / 2) * 255).astype(int)]
        mat = np.where(wedge % 2 == 0, ID["teal"], ID["ochre"])
        mat = np.where(q + (r > 0.66) * 0.06 > 0.68, ID["wood"], mat)
        v = 0.42 + (q - 0.5) * 0.24 + z * 0.07 + x * 0.05
        seam = np.abs((a % (math.pi / 4)) * r * DISC) < 0.9
        plank = np.abs(((r * DISC) % 14) - 0.5) < 0.6
        v -= seam * 0.2 + plank * 0.08
        v = np.where(r > 0.94, 0.56 + x * 0.12, v)
        mat = np.where(r > 0.94, ID["metal"], mat)
        mat = np.where(rim, ID["rust"], mat)
        v = np.where(rim, 0.34 + x * 0.12 + 0.12 * (np.sin(a * 8) > 0.2) - (ys - cy) * 0.006, v)
        moss = (q > 0.66) & (r > 0.8) & top
        mat = np.where(moss, ID["moss"], mat)
        out.paste(tones(v, mat, top | rim), (0, h * k))
    save(out, "y_disc")


def globe():
    """A school globe. Most of the countries on it are still there."""
    n, d = 24, 30
    out = Image.new("RGBA", (d * n, d))
    ys, xs = np.mgrid[0:d, 0:d].astype(float)
    x, y = (xs - d / 2 + 0.5) / 14, (ys - d / 2 + 0.5) / 14
    solid = np.hypot(x, y) < 1
    z = np.sqrt(np.clip(1 - x * x - y * y, 0, 1))
    tilt = 0.4
    x2, y2 = x * math.cos(tilt) + y * math.sin(tilt), -x * math.sin(tilt) + y * math.cos(tilt)
    land = noise(96, 48, 17, 13, 29, 3)
    lat = np.clip((np.arcsin(np.clip(y2, -1, 1)) / math.pi + 0.5) * 47, 0, 47).astype(int)
    for k in range(n):
        lon = (((np.arctan2(x2, z) / math.tau) - k / n) % 1 * 96).astype(int) % 96
        on_land = land[lat, lon] > 0.51
        ice = (lat < 4) | (lat > 43)
        grid = (lon % 12 == 0) | (lat % 8 == 0)
        mat = np.where(on_land, np.where(land[lat, (lon + 9) % 96] > 0.5, ID["ochre"], ID["moss"]), ID["teal"])
        mat = np.where(ice, ID["china"], mat)
        v = 0.5 + 0.34 * (x * 0.4 - y * 0.75 + z * 0.3) + on_land * 0.05 - grid * 0.07
        out.paste(tones(v, mat, solid), (d * k, 0))
    save(out, "sc_globe")

    def stand(s):  # The arm goes round the back of the globe, from pole to pole.
        q, a = np.hypot(s.xs - 20, s.ys - 18), np.arctan2(s.ys - 18, s.xs - 20)
        s.put((np.abs(q - 16.5) < 1.3) & (((a + 1.17) % math.tau) < math.pi), 5, "ochre", -0.08)
        s.box(18, 34, 22, 44, 4, "wood", 0)
        s.put((np.abs(s.xs - 20) < 4 + (s.ys - 40) * 1.4) & (s.ys >= 41), 5, "wood", 0.04)
    thing("sc_globe_stand", 40, 47, stand, 31)


# --------------------------------------------------------------------------- the yard

def tube(s, x0, y0, x1, y1, r, mat, shade=0.0, z=4.0):
    """A round bar from one point to another."""
    dx, dy = x1 - x0, y1 - y0
    t = np.clip(((s.xs - x0) * dx + (s.ys - y0) * dy) / max(1e-6, dx * dx + dy * dy), 0, 1)
    d = np.hypot(s.xs - x0 - t * dx, s.ys - y0 - t * dy)
    s.put(d < r, z + np.sqrt(np.clip(r * r - d * d, 0, None)), mat, shade)


def rust(s, mats, seed, much=0.62, cell=26):
    f = noise(max(32, s.w), max(8, s.h), cell, cell * 0.8, seed, 4)[:s.h, :s.w]
    hit = (f + s.ys / s.h * 0.1 > much) & (s.a > 0)
    for m in mats:
        s.m = np.where(hit & (s.m == ID[m]), ID["rust"], s.m)


HEAP_STEPS = ((350, 38), (294, 80), (236, 122), (180, 162))  # Left end and height.


def heap():
    """Half a house lies across Long Street. One wall came down in one piece, and it is as good as a slide."""
    def make(s):
        def top(x):  # How high the rubble is at x, from the ground.
            return 196 * np.exp(-np.maximum(0, x - 96) ** 2 / 128 ** 2 / 1.3) + 10 * np.sin(x * 0.07) - np.maximum(0, x - 330) * 0.25
        ground = s.h
        s.put(s.ys > ground - top(s.xs) + 14 + s.n * 18, 1, "road", -0.2, 0.6)
        for _ in range(110):
            x, w, h = s.r.randint(-20, 396), s.r.randint(14, 56), s.r.randint(9, 30)
            cx = x + w / 2
            high = max(8.0, float(top(cx)) - 6)
            y = ground - high + int(s.r.random() ** 1.6 * high * 0.95)
            t = s.r.uniform(-0.45, 0.35)
            s.put((np.abs(s.xs - cx) < w / 2) & (np.abs(s.ys - y - (s.xs - cx) * t) < h / 2), 3 + s.r.random() * 5,
                  s.r.choice(["grey", "grey", "rose", "green", "road"]), s.r.uniform(-0.22, 0.02))
        for _ in range(16):  # Bent iron that used to hold it all up.
            x = s.r.randint(20, 330)
            y = ground - float(top(x)) + s.r.randint(-4, 40)
            q = s.r.uniform(-1, 1)
            tube(s, x, y, x + q * 12, y - s.r.randint(8, 22), 1.2, "rust", -0.05, 9)
        # The fallen wall, its windows still in it.
        x0, y0, x1, y1 = 118, ground - 192, 368, ground - 4
        slope = (y1 - y0) / (x1 - x0)
        d = (s.ys - y0 - (s.xs - x0) * slope) * math.cos(math.atan(slope))
        slab = (d > 0) & (d < 17) & (s.xs > x0 - 6) & (s.xs < x1 + 4)
        s.put(slab, 6 - d * 0.12, "rose", 0.0, 0.4)
        s.put(slab & (d < 3), 9, "china", -0.1)
        along = (s.xs - x0) / math.cos(math.atan(slope))
        for a in (64, 178):
            s.put(slab & (along > a) & (along < a + 46) & (d > 3) & (d < 14), 1, "glass", -0.1)
            s.put(slab & (np.abs(along - a - 23) < 1.5) & (d > 3) & (d < 14), 5, "china", -0.2)
        s.put(slab & (d > 13) & ((along // 7) % 2 == 0), 5, "rose", -0.18)
        # The step at the top, where the way over comes out.
        s.box(36, ground - 192, 118, ground - 180, 8, "grey", 0.04)
        s.box(36, ground - 192, 118, ground - 189, 9, "china", -0.14)
        for x, y in HEAP_STEPS:  # Pieces of floor that stick out over it. The way back up.
            s.box(x, ground - y + 3, x + 40, ground - y + 13, 9, "grey", -0.04)
            s.box(x - 3, ground - y, x + 44, ground - y + 4, 11, "china", -0.14)
            tube(s, x + 40, ground - y + 8, x + 52, ground - y + 11, 1.1, "rust", 0, 10)
    thing("y_heap", 400, 214, make, 25, 0.42, 40)


def swing_frame():
    def make(s):
        top, foot = 12, 186
        for x in (30, 238):
            for q in (-1, 1):
                tube(s, x, top, x + q * 24, foot, 2.7, "teal", -0.04 - (q < 0) * 0.08)
            tube(s, x - 15, 118, x + 15, 118, 1.8, "teal", -0.1)
        tube(s, 18, top, 250, top, 3.4, "ochre", 0.02, 7)
        for x in (72, 112, 156, 196):
            s.box(x - 2, top + 1, x + 3, top + 7, 9, "metal", 0.1)
        rust(s, ["teal", "ochre"], 41, 0.6)
    thing("y_swings", 268, 188, make, 41, 0.24)

    def seat(s):
        s.box(0, 1, 44, 7, 4, "wood", 0.1)
        s.box(0, 6, 44, 7, 2, "wood", -0.16)
        for x in (3, 38):
            s.box(x, 0, x + 3, 8, 6, "metal", 0.05)
        s.dark(16, 1, 29, 3, 0.1)
    thing("y_seat", 44, 8, seat, 42, 0.16)


def slide():
    """The slide in two pieces, so that you sit inside the chute: what is behind you, and the near edge."""
    a, b = (98, 52), (250, 166)  # The chute, from top to bottom. The ground is at 180.

    def back(s):
        for y in range(62, 180, 22):
            s.box(24 + (180 - y) * 0.2, y, 60, y + 3, 4, "metal", 0.02)
        tube(s, 20, 180, 46, 18, 2.4, "ochre", 0)
        tube(s, 58, 180, 58, 20, 2.4, "ochre", -0.06)
        tube(s, 96, 180, 96, 20, 2.4, "ochre", -0.06)
        tube(s, 46, 20, 58, 14, 2.2, "ochre", 0.05)
        tube(s, 58, 14, 96, 20, 2.2, "ochre", 0.05)
        tube(s, 58, 120, 96, 170, 1.6, "ochre", -0.14)
        tube(s, 96, 120, 58, 170, 1.6, "ochre", -0.14)
        tube(s, 196, 128, 196, 180, 2.4, "ochre", -0.08)
        s.box(44, 52, 100, 58, 6, "wood", 0.06)
        for q in range(6):  # The far side and the bed of the chute.
            tube(s, a[0], a[1] - 6 + q, b[0], b[1] - 6 + q, 2.0, "metal", 0.1 + (q == 5) * 0.12, 3)
        tube(s, b[0], b[1], 288, 169, 3.4, "metal", 0.2, 3)
        rust(s, ["ochre"], 44, 0.6)
    thing("y_slide", 296, 180, back, 44, 0.14, 12)

    def near(s):
        tube(s, a[0] - 2, a[1] - 3, b[0], b[1] - 3, 2.8, "teal", 0.1, 5)
        tube(s, a[0] - 2, a[1] + 1, b[0], b[1] + 1, 2.4, "teal", -0.12, 4)
        tube(s, b[0], b[1] - 3, 288, 166, 2.8, "teal", 0.1, 5)
        tube(s, b[0], b[1] + 1, 288, 170, 2.4, "teal", -0.12, 4)
        rust(s, ["teal"], 45, 0.62)
    thing("y_slide_edge", 296, 180, near, 45, 0.12)


def climb():
    """A climbing frame. Three rows of bars, and not all of them held."""
    def make(s):
        for x in (4, 48, 92, 136):
            tube(s, x, 8 if x in (48, 92) else 52, x, 142, 2.2, "teal" if x % 88 else "ochre", -0.06)
        for y, x0, x1 in ((10, 48, 92), (54, 4, 136), (98, 4, 92), (98, 116, 136)):
            tube(s, x0, y, x1, y, 2.4, "ochre", 0.08, 6)
        tube(s, 96, 100, 110, 118, 2.2, "ochre", -0.05, 6)
        tube(s, 8, 97, 46, 56, 1.5, "teal", -0.16, 2)
        tube(s, 94, 140, 134, 100, 1.5, "teal", -0.16, 2)
        rust(s, ["teal", "ochre"], 47, 0.58)
    thing("y_climb", 141, 142, make, 47, 0.3)


def yard_tree():
    """It came up in the middle of the climbing frame. Somebody had already nailed boards into it by then."""
    w, h = 400, 470
    img = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(img)
    r = random.Random(33)
    ink = rgb("#2f2b37") + (255,)

    def spine(y):
        return 236 + 10 * math.sin(y * 0.013) + 4 * math.sin(y * 0.037)
    for y in range(0, 330):
        half = 17 * (1 - y / 560) + 22 * math.exp(-y / 14)
        d.ellipse([spine(y) - half, h - y - 3, spine(y) + half, h - y + 3], fill=ink)
    for k in range(-3, 4):
        d.line([(236 + k * 6, h - 12), (236 + k * 20, h - 1)], fill=ink, width=6)
    for high, side, ln in ((176, -1, 92), (218, 1, 70), (260, -1, 126)):
        x0 = spine(high)
        for i in range(ln):
            half = 5.5 * (1 - i / (ln * 1.25))
            d.ellipse([x0 + side * i - 2, h - high + 1, x0 + side * i + 2, h - high + 1 + half * 2], fill=ink)
        branch(d, x0 + side * ln * 0.8, h - high + 5, 0.7 if side > 0 else math.pi - 0.7, 12, 3, "#2f2b37", r, 4)
    for ang in (-2.7, -2.25, -1.85, -1.5, -1.1, -0.7, -0.35):
        branch(d, spine(320), h - 320 + r.randint(-14, 20), ang, r.randint(34, 50), 8, "#2f2b37", r, 7)
    img, solid = shade_bark(img, 33)
    d = ImageDraw.Draw(img)
    for _ in range(80):
        a, q = r.uniform(math.pi, math.tau), math.sqrt(r.random())
        x, y = 238 + math.cos(a) * 150 * q, 148 + math.sin(a) * 120 * q + r.randint(-6, 24)
        leaves(d, x, y, r.randint(12, 26), r, TONES, 48, (2, 5))
        leaves(d, x + 5, y - 8, r.randint(7, 15), r, LIT, 17, (2, 4))
    s = Sheet(w, h, 34)  # The tree house: a floor of odd boards, and half a wall.
    for i, x in enumerate(range(96, 214, 17)):
        s.box(x, 206 + i % 2, x + 16, 212 + (i * 7 % 3), 5, "wood", 0.06 - (i % 3) * 0.05)
    s.box(98, 214, 212, 218, 3, "wood", -0.18)
    for i, x in enumerate((100, 113, 126)):
        s.box(x, 172 + (i * 5) % 9, x + 11, 206, 3, "wood", -0.1 + (i % 2) * 0.05)
    s.box(98, 184, 140, 188, 5, "wood", 0)
    s.moss(0.3, 5)
    boards = s.image()
    img.alpha_composite(boards)
    save(img, "y_tree")


def seesaw():
    def beam(s):
        s.box(0, 4, 190, 11, 4, "ochre", 0.04)
        s.box(0, 10, 190, 12, 2, "ochre", -0.2)
        for x in (4, 150):
            s.box(x, 2, x + 36, 5, 6, "teal", 0.05)
        for x in (44, 143):
            s.box(x, 0, x + 3, 5, 7, "metal", 0.05)
        s.box(90, 3, 100, 13, 7, "metal", 0)
        rust(s, ["ochre"], 51, 0.6)
    thing("y_beam", 190, 14, beam, 51, 0.16)

    def foot(s):
        s.put((np.abs(s.xs - 20) < 5 + s.ys * 0.5) & (s.ys > 2), 4, "metal", -0.06)
        s.put((np.abs(s.xs - 20) < s.ys * 0.5 - 4) & (s.ys > 12), 0, "metal", -0.4)
        s.put(np.hypot(s.xs - 20, s.ys - 4) < 4, 7, "metal", 0.1)
    thing("y_beam_foot", 40, 26, foot, 52, 0.24)


def table():
    """A table for table tennis, made of concrete, so that nobody could take it home."""
    def make(s):
        for x in (18, 84):
            s.put((np.abs(s.xs - x - 9) < 9 - (s.ys - 14) * 0.08) & (s.ys > 14), 3, "grey", -0.12)
        s.box(0, 6, 120, 14, 5, "teal", -0.02)
        s.box(0, 6, 120, 8, 7, "china", 0.0)
        s.box(0, 13, 120, 15, 2, "grey", -0.2)
        s.box(59, 0, 61, 7, 8, "metal", 0.1)
        s.box(4, 3, 4, 4, 0, "metal", 0)
        rust(s, ["metal"], 54, 0.6)
    thing("y_table", 120, 52, make, 53, 0.34, 12)


def toys():
    def ball(s):  # Somebody with big teeth loved this ball.
        q = np.hypot(s.xs - 7.5, s.ys - 7.5)
        s.put(q < 7.6, 0.4 * np.sqrt(np.clip(60 - q * q, 0, None)), "ochre", 0.2 - q * 0.015)
        s.put((q < 7.6) & (np.abs(np.hypot(s.xs + 1, s.ys - 1) - 9) < 0.9), 3, "china", 0.12)
        s.put((q < 7.6) & (np.abs(np.hypot(s.xs - 16, s.ys - 14) - 8) < 0.9), 3, "china", 0.12)
        for x, y in ((11, 3.6), (13, 6)):
            s.put(np.hypot(s.xs - x, s.ys - y) < 1.1, 1, "ochre", -0.3)
        s.a = np.where(np.hypot(s.xs - 15.4, s.ys - 1.6) < 3.4, 0, s.a)
    thing("y_ball", 16, 16, ball, 61)

    def bucket(s):
        s.put((s.ys > 5) & (np.abs(s.xs - 8) < 7 - (s.ys - 5) * 0.2), 4, "teal", 0.1)
        s.box(1, 5, 16, 7, 6, "teal", 0.2)
        s.put((np.abs(np.hypot((s.xs - 8) / 1.2, s.ys - 6) - 5) < 0.7) & (s.ys < 6), 5, "china", 0.1)
    thing("y_bucket", 17, 18, bucket, 62)

    def spade(s):
        s.box(0, 2, 13, 4, 4, "wood", 0.15)
        s.box(0, 0, 3, 6, 5, "ochre", 0.15)
        s.put((s.xs > 12) & (np.abs(s.ys - 3) < 3.2 - np.maximum(0, s.xs - 17) * 0.7), 5, "ochre", 0.14)
    thing("y_spade", 22, 7, spade, 63)

    def shapes(s):  # A sand mould, a cup, a small car: whatever fits in a pocket.
        s.put((np.hypot(s.xs - 6, s.ys - 6) < 4 + 1.7 * np.cos(np.arctan2(s.ys - 6, s.xs - 6) * 5)), 4, "green", 0.2)
    thing("y_star", 13, 13, shapes, 64)

    def car(s):
        s.box(1, 4, 21, 9, 4, "ochre", 0.1)
        s.box(5, 1, 15, 5, 4, "ochre", 0.14)
        s.box(6, 2, 10, 4, 2, "glass", 0.1)
        s.box(11, 2, 14, 4, 2, "glass", 0.1)
        for x in (5, 16):
            s.put(np.hypot(s.xs - x, s.ys - 9) < 2.6, 6, "metal", -0.2)
    thing("y_car", 22, 12, car, 65)

    def bench(s):
        for x in (8, 96):
            s.box(x, 6, x + 7, 24, 3, "wood", -0.1)
        s.box(0, 0, 112, 5, 6, "wood", 0.1)
        s.box(4, 5, 108, 9, 3, "wood", -0.14)
    thing("y_bench", 112, 24, bench, 66, 0.2)

    out = Image.new("RGBA", (19 * 6, 18))  # Six pairs of rain boots, each a different child.
    for i, mat in enumerate(("teal", "ochre", "green", "rose", "china", "ochre")):
        s = Sheet(19, 18, 70 + i)
        tall = 3 + (i * 5) % 4
        for x in (1, 9):
            s.box(x, tall, x + 5, 16, 4, mat, 0.08)
            s.put((s.xs >= x) & (s.xs < x + 8) & (s.ys > 11 + np.maximum(0, s.xs - x - 5)) & (s.ys < 17), 5, mat, 0.1)
            s.box(x, tall, x + 5, tall + 2, 6, mat, 0.22 if i != 5 else -0.2)
            s.box(x, 16, x + 8, 17, 3, "metal", -0.2)
        out.paste(s.image(), (19 * i, 0))
    save(out, "y_boots")


def hut():
    """A playhouse, just big enough for three children and exactly right for a duck."""
    def make(s):
        s.box(12, 46, 118, 126, 2, "wood", -0.16)
        for x in range(12, 118, 13):
            s.box(x, 46, x + 1, 126, 0, "wood", -0.3)
        s.box(30, 72, 86, 126, -2, "wood", -0.5, 0.1)  # Wide open.
        for x in (26, 86):
            s.box(x, 66, x + 5, 126, 5, "china", -0.14)
        s.box(24, 64, 93, 70, 6, "china", -0.1)
        s.box(96, 74, 112, 92, 0, "glass", 0)
        s.box(94, 72, 114, 75, 5, "china", -0.1)
        s.box(94, 91, 114, 95, 6, "china", -0.05)
        s.box(103, 74, 105, 92, 4, "china", -0.14)
        s.box(96, 95, 113, 101, 7, "rust", 0)
        roof = np.abs(s.xs - 65) * 0.62
        s.put((s.ys > 8 + roof) & (s.ys < 50 + (np.abs(s.xs - 65) > 53) * 4) & (s.ys < 22 + roof + 30) & (np.abs(s.xs - 65) < 64), 5, "teal", -0.02)
        for k in range(6):
            s.put((np.abs(s.ys - 14 - k * 7 - roof * 0.2) < 0.8) & (s.ys > 8 + roof) & (s.ys < 50) & (np.abs(s.xs - 65) < 64), 3, "teal", -0.2)
        s.put((np.abs(s.ys - 10 - roof) < 2.6) & (np.abs(s.xs - 65) < 65), 8, "wood", 0.1)
        s.put(np.hypot(s.xs - 65, s.ys - 34) < 6, 0, "wood", -0.4)
        rust(s, ["teal"], 71, 0.66)
    thing("y_hut", 130, 128, make, 71, 0.5, 22)


def balcony():
    """The way up to the washing lines: an iron balcony, its door still open."""
    def make(s):
        s.box(56, 6, 116, 112, 3, "china", -0.18)
        s.box(61, 12, 111, 112, 0, "wood", -0.46, 0.1)
        s.box(61, 12, 111, 14, 1, "metal", -0.3)
        s.put((s.xs > 61) & (s.xs < 84) & (s.ys > 14) & (s.ys < 100 + np.sin(s.xs * 0.7) * 3), 3 + np.sin(s.xs * 0.9), "china", -0.2)
        s.box(111, 8, 128, 112, 4, "wood", -0.08)  # One wing of the door, folded back.
        s.box(114, 16, 125, 62, 1, "glass", 0.02)
        s.box(114, 70, 125, 106, 1, "wood", -0.16)
        s.box(0, 112, 150, 121, 6, "grey", 0.06)
        s.box(0, 112, 150, 114, 8, "china", -0.1)
        for x in (12, 138):  # What holds it up.
            tube(s, x, 121, x + (10 if x < 60 else -10), 138, 2.0, "metal", -0.05)
    img = thing("y_balcony", 150, 140, make, 81, 0.36, 24)

    def rail(s):
        for x in range(2, 148, 8):
            s.box(x, 4, x + 2, 34, 3, "metal", 0.02)
        s.box(0, 1, 148, 5, 5, "metal", 0.12)
        s.box(0, 31, 148, 33, 4, "metal", -0.04)
        rust(s, ["metal"], 82, 0.6)
    thing("y_rail", 148, 36, rail, 82, 0.3)
    return img


def fence():
    """The school fence, and the gate that nobody closed."""
    s = Sheet(128, 84, 91)
    for x in range(3, 128, 12):
        s.box(x, 8, x + 3, 84, 3, "metal", 0.0)
        s.put((np.abs(s.xs - x - 1) < (s.ys - 2) * 0.6) & (s.ys < 9), 4, "metal", 0.12)
    for y in (18, 70):
        s.box(0, y, 128, y + 4, 5, "metal", 0.06)
    rust(s, ["metal"], 91, 0.56, 32)
    f = noise(128, 84, 30, 34, 95, 4)
    s.grow(f > 0.6)
    save(s.image(), "y_fence")

    def gate(s):
        for x in (4, 114):
            s.box(x, 20, x + 18, 128, 5, "rose", -0.08)
            for y in range(24, 128, 9):
                s.box(x, y, x + 18, y + 1, 3, "rose", -0.22)
            s.box(x - 4, 14, x + 22, 21, 8, "china", -0.1)
            s.put(np.hypot(s.xs - x - 9, s.ys - 8) < 6, 8, "china", -0.06)
        q = np.abs(np.hypot((s.xs - 68) / 50, (s.ys - 40) / 32) - 1) * 32
        s.put((q < 2) & (s.ys < 40), 5, "metal", 0.1)
        q = np.abs(np.hypot((s.xs - 68) / 50, (s.ys - 44) / 26) - 1) * 26
        s.put((q < 1.4) & (s.ys < 40), 5, "metal", 0.0)
        for x in range(34, 104, 12):
            y = 40 - 30 * math.sqrt(max(0, 1 - ((x - 68) / 50) ** 2))
            s.box(x, y, x + 2, y + 8, 4, "metal", 0.04)
        s.box(22, 52, 26, 128, 6, "metal", 0.05)  # One wing, open and off its hinge.
        for i, x in enumerate(range(24, 54, 6)):
            s.box(x, 50 + i, x + 2, 124 + i * 0.6, 5, "metal", 0.04)
        for y in (58, 112):
            s.put((np.abs(s.ys - y - (s.xs - 24) * 0.12) < 2) & (s.xs > 22) & (s.xs < 54), 6, "metal", 0.06)
        rust(s, ["metal"], 92, 0.54, 30)
    thing("y_gate", 138, 128, gate, 92, 0.44, 20)


def school_front():
    """The school, a little way behind its fence."""
    s = Sheet(460, 300, 101)
    s.put(s.ys > 44, 2 + s.n, "green", -0.12, 0.34)
    s.box(170, 6, 290, 300, 4, "rose", -0.14)
    s.put((np.abs(s.xs - 230) < 66) & (s.ys < 14), 7, "grey", -0.05)
    s.box(0, 40, 460, 47, 6, "china", -0.2)
    for y in (66, 150):
        for x in list(range(16, 160, 50)) + list(range(302, 440, 50)):
            s.box(x - 3, y - 3, x + 40, y + 60, 4, "china", -0.28)
            s.box(x, y, x + 37, y + 56, 0, "glass", -0.18, 0.4)
            s.s += ((s.xs >= x) & (s.xs < x + 37) & (s.ys >= y) & (s.ys < y + 56) & (((s.xs - x) + (s.ys - y) * 0.7) % 60 < 13)) * 0.14
            for q in (12, 25):
                s.box(x + q, y, x + q + 2, y + 56, 3, "china", -0.3)
            s.box(x, y + 27, x + 37, y + 29, 3, "china", -0.3)
            if s.r.random() < 0.5:  # A paper star or a paper snowflake, still stuck to the glass.
                q, p = x + s.r.randint(4, 28), y + s.r.randint(6, 44)
                s.box(q, p, q + 5, p + 5, 3, s.r.choice(["ochre", "china", "rose"]), 0.05)
    q = np.hypot(s.xs - 230, s.ys - 52)
    s.put(q < 21, 6, "china", -0.2)
    s.put(q < 17, 4, "china", -0.02)
    for k in range(13):  # Stopped with all the others.
        s.box(230 - k * 0.3, 52 - k, 232 - k * 0.3, 53 - k, 5, "metal", -0.4)
    for k in range(8):
        s.box(230 + k, 52 + k * 0.5, 231 + k, 54 + k * 0.5, 5, "metal", -0.4)
    s.box(196, 110, 264, 116, 6, "china", -0.2)
    s.box(200, 180, 260, 300, 3, "china", -0.3)
    s.box(206, 186, 254, 300, 0, "wood", -0.42)
    for x in (188, 268):
        s.box(x, 176, x + 6, 300, 7, "china", -0.2)
    s.box(180, 168, 280, 178, 8, "grey", -0.04)
    s.streaks(120, 0.1, 80)
    vine = noise(460, 300, 60, 70, 105, 5) + np.abs(s.xs / 230 - 1) * 0.14 + s.ys / 300 * 0.06
    s.grow(vine > 0.7)
    img = haze(s.image(0.4, 0.14), 20, 300, "#5d6480", 0.5)
    a = np.array(img).astype(float)
    a[..., :3] = a[..., :3] * 0.78 + np.array(rgb("#4c5478")) * 0.22
    save(Image.fromarray(a.astype(np.uint8)), "y_school")


def sand():
    s = Sheet(64, 32, 111)
    s.put(np.ones((32, 64), bool), noise(64, 32, 5, 4, 5, 2) * 1.4, "ochre", 0.06, 0.4)
    s.s -= s.ys * 0.012
    save(s.image(), "y_sand")

    def box(s):
        s.box(0, 3, 150, 12, 4, "wood", 0.02)
        s.box(0, 2, 150, 5, 6, "wood", 0.14)
        for x in (0, 72, 142):
            s.box(x, 0, x + 8, 12, 6, "wood", 0.0)
    thing("y_sandbox", 150, 12, box, 112, 0.3)


# --------------------------------------------------------------------------- the school

def school_walls():
    """Four strips of wall, 256x176, one above the other: tiles, classroom, landing, corridor. They repeat sideways."""
    w = 256
    ys, xs = np.mgrid[0:176, 0:w]
    sheet = Image.new("RGBA", (w, 176 * 4))
    for i, (top, low, line, seed) in enumerate((("green", "china", 90, 121), ("ochre", "wood", 104, 122), ("rose", "teal", 96, 123), ("green", "teal", 92, 124))):
        s = Sheet(w, 176, seed)
        s.put(np.ones((176, w), bool), 1, top, 0.02 if i != 1 else -0.04, 0.26)
        if i == 1:  # Boards below, and the pale marks of everything that used to hang above them.
            s.box(0, line, w, 176, 1.2, low, -0.1)
            s.s += ((xs % 16 == 0) & (ys > line)) * -0.2 + ((xs % 16 == 1) & (ys > line)) * 0.07
            for x, y, q, h in ((8, 30, 18, 14), (52, 48, 14, 18), (94, 16, 26, 18), (150, 44, 20, 15), (196, 24, 16, 22), (226, 56, 18, 13)):
                s.dark(x, y, x + q, y + h, -0.07)
        else:
            s.box(0, line, w, 176, 1, low, -0.08)
        s.box(0, line - 3, w, line + 1, 3, "china" if i != 1 else "wood", -0.14 if i != 1 else 0.08)
        s.streaks(44, 0.07, 80)
        f = noise(w, 176, 40, 34, seed + 40, 4)
        s.put(f > 0.71, 0.3, "china", -0.24, 0.4)
        s.box(0, 169, w, 176, 2.4, "wood", -0.1)
        s.s -= np.clip((ys - 120) / 56, 0, 1) * 0.05 + np.clip((26 - ys) / 26, 0, 1) * 0.1
        s.grow((noise(w, 176, 26, 20, seed + 80, 4) + ys / 176 * 0.26) > 0.93)
        sheet.paste(s.image(0.42, 0.1), (0, 176 * i))
    save(sheet, "sc_walls")


def school_doors():
    def make(s):  # The way out: double doors, and the evening behind their glass.
        s.box(0, 0, 104, 122, 3, "china", -0.2)
        for x in (6, 53):
            s.box(x, 24, x + 45, 122, 4, "teal", -0.02)
            s.box(x + 8, 32, x + 37, 82, 1, "ochre", 0.3, 0.1)
            s.s += ((s.xs > x + 8) & (s.xs < x + 37) & (s.ys > 32) & (s.ys < 82)) * (s.ys - 40) * 0.006
            for q in range(32, 82, 12):
                s.box(x + 8, q, x + 37, q + 1, 3, "metal", -0.1)
            s.box(x + 22, 32, x + 23, 82, 3, "metal", -0.1)
            s.box(x + 6, 94, x + 39, 97, 7, "ochre", 0.05)
        s.box(6, 6, 98, 20, 1, "ochre", 0.24, 0.1)
        for x in (28, 52, 76):
            s.box(x, 6, x + 2, 20, 3, "china", -0.2)
        s.box(51, 24, 53, 122, 0, "metal", -0.4)
    thing("sc_doors", 104, 122, make, 131, 0.12, 10)


def school_corridor():
    def hooks(s):
        s.box(0, 4, 150, 12, 3, "wood", 0.06)
        for i, x in enumerate(range(8, 150, 19)):
            s.box(x, 6, x + 2, 15, 6, "metal", 0.14)
            s.box(x + 2, 13, x + 5, 15, 6, "metal", 0.14)
            s.box(x - 2, 0, x + 5, 4, 5, ["ochre", "teal", "rose", "green"][i % 4], 0.14)  # Everybody had a picture of their own.
    thing("sc_hooks", 150, 16, hooks, 132)

    def shoes(s):
        s.box(0, 14, 150, 19, 5, "wood", 0.08)
        for x in (4, 72, 141):
            s.box(x, 19, x + 5, 40, 3, "wood", -0.1)
        s.box(4, 30, 146, 33, 4, "wood", -0.06)
        for i, x in enumerate((8, 34, 78, 104, 128)):  # Small shoes, side by side.
            m = ["rose", "ochre", "teal", "china", "green"][i]
            for q in (0, 9):
                s.put((s.xs >= x + q) & (s.xs < x + q + 8) & (s.ys >= 9 + np.maximum(0, 3 - np.abs(s.xs - x - q - 1))) & (s.ys < 14), 6, m, 0.08)
        for i, x in enumerate((16, 52, 96)):
            m = ["ochre", "rose", "teal"][i]
            for q in (0, 9):
                s.put((s.xs >= x + q) & (s.xs < x + q + 8) & (s.ys >= 25) & (s.ys < 30), 6, m, -0.02)
    thing("sc_shoes", 150, 40, shoes, 133, 0.1)

    s = Sheet(150, 40, 134)  # Coats that slid off their hooks, one after the other.
    r = random.Random(8)
    mats = ["teal", "ochre", "rose", "green", "grey", "rust", "teal", "ochre"]
    s.put(s.ys > 40 - 20 * np.exp(-((s.xs - 75) / 40) ** 4) + np.sin(s.xs * 0.4), 3 + np.sin(s.xs * 0.5 + s.ys), "grey", -0.16)
    for i in range(24):
        x = 26 + r.random() * 98
        high = 31 * math.exp(-((x - 75) / 42) ** 2)
        y = 39 - r.random() * high * (0.35 + i / 34)
        m = r.choice(mats)
        lean = r.uniform(-0.5, 0.5)
        q = np.hypot((s.xs - x) / r.uniform(16, 27), (s.ys - y - (s.xs - x) * lean * 0.3) / r.uniform(4, 7))
        fold = np.sin((s.xs - x) * r.uniform(0.35, 0.6) + s.ys * r.uniform(0.3, 0.7)) * 0.9
        s.put(q < 1, 4 + i * 0.4 - q * 2.4 + fold, m, r.uniform(-0.1, 0.04))
        a0, ln = r.choice([0.2, 0.5, math.pi - 0.5, math.pi - 0.2]), r.uniform(13, 22)  # A sleeve hangs out.
        x1, y1 = min(143, max(6, x + math.cos(a0) * ln)), min(37, y + math.sin(a0) * ln * 0.7)
        tube(s, x, y - 1, x1, y1, 3.1, m, 0.04, 7 + i * 0.4)
        tube(s, x1, y1, x1 + math.cos(a0) * 1.5, y1 + 0.5, 3.1, "china" if i % 3 else m, 0.1 if i % 3 else -0.24, 7.4 + i * 0.4)
        if i % 4 == 1:  # Done up to the top, even now.
            for k in range(3):
                s.box(x - 5 + k * 5, y - 2 + (k - 1) * lean * 2, x - 3 + k * 5, y + (k - 1) * lean * 2, 18, "ochre", 0.3)
    for k in range(34):
        x, y = 72 + k, 12 + 3 * math.sin(k * 0.16) + k * 0.34
        s.box(x, y, x + 1, y + 5, 18, "china" if (k // 4) % 2 else "rose", 0.04)
    s.a[:, :3] = 0
    s.a[:, 147:] = 0
    save(s.image(), "sc_pile")

    def lockers(s):
        for i in range(4):
            x = i * 26
            s.box(x, 0, x + 26, 112, 3, "teal", -0.04 - (i % 2) * 0.03)
            s.box(x + 1, 2, x + 25, 54, 4, "teal", 0.0)
            s.box(x + 1, 57, x + 25, 109, 4, "teal", -0.02)
            for y in (8, 12, 16, 63, 67, 71):
                s.box(x + 7, y, x + 19, y + 1, 1, "metal", -0.3)
            for y in (30, 85):
                s.box(x + 20, y, x + 22, y + 6, 7, "metal", 0.16)
        s.box(53, 57, 77, 109, 0, "metal", -0.4)  # One is open. There is still a lunch box in it.
        s.box(78, 57, 84, 109, 7, "teal", 0.04)
        s.box(58, 96, 72, 109, 4, "ochre", 0.06)
        s.box(62, 93, 68, 96, 4, "ochre", -0.06)
        rust(s, ["teal"], 135, 0.68)
    thing("sc_lockers", 104, 112, lockers, 135, 0.16, 14)


def school_class():
    def desk(s):
        s.box(0, 10, 56, 14, 6, "wood", 0.12)
        s.box(3, 14, 53, 21, 2, "wood", -0.18)
        for x in (4, 47):
            s.box(x, 14, x + 4, 46, 4, "metal", 0)
        s.box(8, 37, 48, 39, 3, "metal", -0.1)
        s.box(12, 7, 26, 10, 6, "rose", 0.05)
        s.box(14, 5, 25, 7, 6, "china", 0.0)
        for k in range(6):  # A pencil, sharpened on both ends.
            s.box(33 + k * 2, 9, 35 + k * 2, 10, 7, "ochre", 0.15)
    thing("sc_desk", 56, 46, desk, 141, 0.16)

    def chair(s):  # Pushed in, the way they were told to.
        s.box(18, 0, 22, 24, 4, "wood", 0.08)
        s.box(16, 2, 19, 14, 5, "wood", 0.14)
        s.box(0, 22, 22, 26, 5, "wood", 0.1)
        for x in (2, 17):
            s.box(x, 26, x + 3, 44, 3, "metal", -0.02)
        s.box(3, 36, 18, 38, 3, "metal", -0.1)
    thing("sc_chair", 24, 44, chair, 142, 0.1)

    def teacher(s):
        s.box(0, 12, 124, 18, 6, "wood", 0.08)
        s.box(4, 18, 120, 62, 3, "wood", -0.08)
        s.box(84, 22, 116, 34, 4, "wood", -0.02)
        s.box(84, 37, 116, 58, 4, "wood", -0.04)
        for y in (27, 46):
            s.box(98, y, 103, y + 2, 7, "ochre", 0.1)
        s.box(8, 62, 14, 66, 3, "wood", -0.2)
        s.box(110, 62, 116, 66, 3, "wood", -0.2)
        for i, m in enumerate(("teal", "rose", "ochre")):  # Books to mark.
            s.box(12 + i, 9 - i * 3, 34 - i, 12 - i * 3, 7, m, 0.02)
        s.put(np.hypot(s.xs - 50, s.ys - 9) < 3.4, 7, "moss", 0.1)  # The apple did not last.
    thing("sc_teacher", 124, 66, teacher, 143, 0.2)

    s = Sheet(206, 92, 144)  # The blackboard. The sums were wiped off, more or less.
    s.box(0, 0, 206, 92, 5, "wood", 0.02)
    s.box(5, 5, 201, 80, 1, "green", -0.24, 0.3)
    s.box(0, 84, 206, 90, 8, "wood", 0.12)
    wipe = noise(206, 92, 60, 14, 145, 3)
    s.s += ((s.xs > 6) & (s.xs < 200) & (s.ys > 6) & (s.ys < 79)) * np.clip(wipe - 0.5, 0, 1) * 0.5
    img = s.image()
    d = ImageDraw.Draw(img)
    r = random.Random(3)
    chalk = [rgb(c) + (255,) for c in ("#c3c9bd", "#a7b3a8", "#8b9b92")]
    for y, x0, x1 in ((20, 18, 92), (33, 18, 120), (46, 18, 104)):  # A duck can't read this.
        x = x0
        while x < x1:
            n = r.randint(3, 8)
            for k in range(n):
                q = y + int(3 * math.sin(k * 1.9 + x)) - (4 if r.random() < 0.2 else 0)
                d.line([(x + k * 2, q), (x + k * 2 + 2, y + int(3 * math.sin((k + 1) * 1.9 + x)))], fill=chalk[r.randint(0, 1)])
            x += n * 2 + 6
    d.line([(18, 53), (74, 54)], fill=chalk[1])
    d.ellipse([146, 16, 162, 32], outline=chalk[1])  # A sun, a house and a hill, to show them how.
    for k in range(8):
        a = k * math.tau / 8
        d.line([(154 + math.cos(a) * 11, 24 + math.sin(a) * 11), (154 + math.cos(a) * 15, 24 + math.sin(a) * 15)], fill=chalk[2])
    d.line([(134, 70), (134, 50), (146, 40), (158, 50), (158, 70), (134, 70)], fill=chalk[0])
    d.line([(134, 50), (158, 50)], fill=chalk[1])
    d.arc([150, 56, 206, 90], 200, 290, fill=chalk[2])
    d.rectangle([20, 82, 27, 83], fill=chalk[0])
    d.rectangle([31, 82, 35, 83], fill=rgb("#c9a24f") + (255,))
    d.rectangle([168, 80, 186, 84], fill=rgb("#574653") + (255,))
    save(img, "sc_board")

    def shelf(s):
        s.box(0, 46, 120, 51, 5, "wood", 0.1)
        s.box(0, 88, 120, 93, 5, "wood", 0.06)
        for x in (4, 112):
            s.box(x, 51, x + 4, 88, 3, "wood", -0.1)
            s.box(x, 93, x + 4, 128, 3, "wood", -0.14)
        for x, w, h, m in ((9, 5, 27, "rose"), (15, 6, 31, "teal"), (22, 5, 24, "ochre"), (28, 7, 29, "green"), (37, 5, 25, "grey")):
            s.box(x, 88 - h, x + w, 88, 3, m, -0.04)
            s.box(x + 1, 92 - h, x + w - 1, 94 - h, 4, "ochre", 0)
        for x in (54, 72, 90):  # Beans in jars. One of them grew.
            s.box(x, 70, x + 13, 88, 3, "glass", 0.24)
            s.box(x, 68, x + 13, 71, 5, "china", 0)
            s.box(x + 1, 82, x + 12, 88, 4, "wood", -0.05)
        for k in range(38):
            q = 78 + 7 * math.sin(k * 0.3) + k * 0.5
            s.box(q, 82 - k * 1.6, q + 2, 84 - k * 1.6, 8, "moss", 0.2)
            if k % 5 == 2:
                s.box(q - 4, 81 - k * 1.6, q + 5, 84 - k * 1.6, 8, "moss", 0.3)
        for x, w, h, m in ((104, 7, 26, "ochre"), (112, 6, 30, "teal")):
            s.box(x, 46 - h, x + w, 46, 3, m, -0.05)
    thing("sc_shelf", 120, 128, shelf, 146, 0.16)

    img = Image.new("RGBA", (46, 38))  # A stuffed duck under glass. It is brown, like all of them were.
    d = ImageDraw.Draw(img)
    brown, dark, pale = [rgb(c) + (255,) for c in ("#7a5a43", "#543d35", "#a98563")]
    d.rectangle([4, 33, 41, 37], fill=rgb("#4d3730") + (255,))
    d.rectangle([4, 33, 41, 33], fill=rgb("#936f54") + (255,))
    d.rectangle([16, 35, 29, 36], fill=rgb("#d5b875") + (255,))
    d.line([(21, 29), (21, 33)], fill=rgb("#b9622f") + (255,))
    d.line([(25, 29), (25, 33)], fill=rgb("#b9622f") + (255,))
    d.ellipse([13, 19, 30, 30], fill=brown)
    d.polygon([(14, 24), (8, 19), (13, 29)], fill=dark)
    d.ellipse([15, 23, 26, 29], fill=dark)
    d.rectangle([25, 14, 30, 24], fill=brown)
    d.ellipse([24, 9, 34, 18], fill=dark)
    d.rectangle([33, 13, 38, 15], fill=rgb("#b98f4a") + (255,))
    d.point([(30, 12)], fill=rgb("#d6d3cb") + (255,))
    d.line([(16, 20), (24, 20)], fill=pale)
    d.line([(26, 9), (31, 9)], fill=pale)
    glass = Image.new("RGBA", img.size)
    g = ImageDraw.Draw(glass)
    g.rounded_rectangle([5, 1, 40, 33], 14, fill=rgb("#83999f") + (46,), outline=rgb("#abacae") + (190,))
    g.line([(34, 7), (37, 13), (37, 24)], fill=rgb("#e6ebe6") + (170,))
    g.rectangle([21, 0, 24, 1], fill=rgb("#c4c3bf") + (255,))
    img.alpha_composite(glass)
    save(img, "sc_duck")


def crayon(d, r, pts, color, width=1):
    """A line drawn by somebody who is six."""
    for a, b in zip(pts, pts[1:]):
        n = max(2, int(math.hypot(b[0] - a[0], b[1] - a[1]) / 3))
        last = a
        for i in range(1, n + 1):
            q = (a[0] + (b[0] - a[0]) * i / n + r.uniform(-0.6, 0.6), a[1] + (b[1] - a[1]) * i / n + r.uniform(-0.6, 0.6))
            d.line([last, q], fill=rgb(color) + (255,), width=width)
            last = q


def scribble(d, r, box, color, gap=2, slant=5, width=1):
    x = box[0] - slant
    while x < box[2]:
        a, b = max(box[0], x), min(box[2], x + slant)
        crayon(d, r, [(a, box[3] - r.uniform(0, 1.5)), (b, box[1] + r.uniform(0, 1.5))], color, width)
        x += gap


def person(d, r, x, y, h, dress, hair):
    head = h * 0.2
    d.ellipse([x - head, y - h, x + head, y - h + head * 2], fill=rgb("#e2bd96") + (255,))
    d.arc([x - head - 1, y - h - 1, x + head + 1, y - h + head * 2], 180, 360, fill=rgb(hair) + (255,), width=2)
    top = y - h + head * 2
    d.polygon([(x, top), (x - h * 0.2, y - h * 0.24), (x + h * 0.2, y - h * 0.24)], fill=rgb(dress) + (255,))
    crayon(d, r, [(x - h * 0.09, y - h * 0.24), (x - h * 0.1, y)], hair)
    crayon(d, r, [(x + h * 0.09, y - h * 0.24), (x + h * 0.1, y)], hair)
    crayon(d, r, [(x - h * 0.3, top + h * 0.1), (x, top + h * 0.05), (x + h * 0.3, top + h * 0.1)], "#e2bd96")


def drawings():
    """What they saw that week. Seven small ones for the wall, and one of them big enough to look at."""
    w, h = 34, 26
    out = Image.new("RGBA", (w * 8, h))
    r = random.Random(19)
    for k in range(8):
        img = Image.new("RGBA", (w, h), rgb(["#e6dcc0", "#dcd6c4", "#e2d3b4", "#d8d8c8"][k % 4]) + (255,))
        d = ImageDraw.Draw(img)
        d.line([(0, h - 1), (w, h - 1)], fill=rgb("#b6a98a") + (255,))
        if k == 0:  # Home.
            d.polygon([(8, 12), (17, 5), (26, 12)], fill=rgb("#8f5a4c") + (255,))
            d.rectangle([10, 12, 24, 22], fill=rgb("#d5b875") + (255,))
            d.rectangle([15, 16, 18, 22], fill=rgb("#6e5040") + (255,))
        elif k == 1:  # All of us.
            for x, t, c in ((8, 17, "#406874"), (16, 15, "#86707a"), (23, 11, "#b8944f"), (29, 8, "#688453")):
                person(d, r, x, 23, t, c, "#4d3730")
        elif k == 2:  # Her umbrella, and her dog.
            d.pieslice([4, 4, 18, 18], 180, 360, fill=rgb("#c23838") + (255,))
            person(d, r, 11, 23, 13, "#406874", "#6e5040")
            d.ellipse([19, 15, 29, 21], fill=rgb("#d9a441") + (255,))
            d.ellipse([26, 11, 32, 17], fill=rgb("#d9a441") + (255,))
            for x in (20, 23, 27):
                d.line([(x, 20), (x, 23)], fill=rgb("#d9a441") + (255,))
        elif k == 3:  # The chimneys. The smoke is every colour in the box.
            for x in (10, 19):
                d.rectangle([x, 10, x + 5, 22], fill=rgb("#747f90") + (255,))
                for j, c in enumerate(("#86707a", "#b8944f", "#5b8890")):
                    d.ellipse([x + j * 3 - 1, 6 - j * 2, x + j * 3 + 6, 11 - j * 2], outline=rgb(c) + (255,))
        elif k == 4:  # Ducks, all of them brown.
            d.rectangle([0, 18, w, h - 2], fill=rgb("#82aaaa") + (255,))
            for x, y in ((6, 16), (14, 17), (22, 16), (28, 17)):
                d.ellipse([x - 3, y - 2, x + 3, y + 2], fill=rgb("#6e5040") + (255,))
                d.ellipse([x + 1, y - 5, x + 5, y - 1], fill=rgb("#6e5040") + (255,))
        elif k == 5:  # A bus.
            d.rectangle([4, 9, 29, 19], fill=rgb("#b8944f") + (255,))
            for x in (7, 13, 19):
                d.rectangle([x, 11, x + 4, 14], fill=rgb("#b2cbc4") + (255,))
            for x in (9, 24):
                d.ellipse([x - 2, 17, x + 3, 22], fill=rgb("#1d2733") + (255,))
        elif k == 6:  # Flowers.
            for x, c in ((8, "#86707a"), (17, "#b8944f"), (26, "#5b8890")):
                crayon(d, r, [(x, 23), (x, 12)], "#486641")
                d.ellipse([x - 3, 7, x + 3, 13], fill=rgb(c) + (255,))
                d.point([(x, 10)], fill=rgb("#ead7a2") + (255,))
        if k in (0, 2, 5):
            d.ellipse([28, -3, 36, 5], fill=rgb("#dcbb66") + (255,))
        if k == 7:  # The empty place: a pale square and four pins.
            img = Image.new("RGBA", (w, h))
            d = ImageDraw.Draw(img)
            d.rectangle([0, 0, w - 1, h - 1], fill=rgb("#d5b875") + (70,))
            for x in (2, w - 4):
                for y in (2, h - 4):
                    d.rectangle([x, y, x + 1, y + 1], fill=rgb("#d6d3cb") + (255,))
                    d.point([(x + 1, y + 2)], fill=rgb("#2a2018") + (255,))
        out.paste(img, (w * k, 0))
    save(out, "sc_drawings")

    img = Image.new("RGBA", (220, 160), rgb("#ece3c8") + (255,))  # The same umbrella and the same dog, up close.
    d = ImageDraw.Draw(img)
    r = random.Random(77)
    scribble(d, r, (0, 0, 220, 26), "#9fbcc0", 3, 14)
    d.ellipse([186, 6, 212, 32], fill=rgb("#e0b956") + (255,))
    for k in range(9):
        a = k * math.tau / 9
        crayon(d, r, [(199 + math.cos(a) * 17, 19 + math.sin(a) * 17), (199 + math.cos(a) * 24, 19 + math.sin(a) * 24)], "#e0b956", 2)
    scribble(d, r, (0, 136, 220, 158), "#7d9a5c", 2, 7, 2)
    scribble(d, r, (14, 76, 56, 138), "#b9a08a", 2, 9)  # Home, with a light in the window.
    crayon(d, r, [(14, 138), (14, 76), (56, 76), (56, 138)], "#6e5040", 2)
    crayon(d, r, [(9, 77), (35, 52), (61, 77)], "#8f5a4c", 3)
    d.rectangle([22, 86, 34, 100], fill=rgb("#ecc968") + (255,))
    crayon(d, r, [(22, 86), (34, 86), (34, 100), (22, 100), (22, 86)], "#4d3730")
    d.rectangle([40, 110, 50, 138], fill=rgb("#6e5040") + (255,))
    d.pieslice([72, 34, 134, 96], 180, 360, fill=rgb("#cf3a38") + (255,))  # The umbrella is bigger than she is.
    for x in (72, 87, 103, 118):
        d.pieslice([x, 58, x + 16, 74], 180, 360, fill=rgb("#ece3c8") + (255,))
        crayon(d, r, [(103, 35), (x + (0 if x < 103 else 16), 65)], "#9c2530")
    crayon(d, r, [(103, 36), (103, 108)], "#4d3730", 2)
    person(d, r, 95, 138, 52, "#4b7480", "#6e4a34")
    gold, deep = "#dfa53c", "#b57a28"
    d.ellipse([128, 98, 178, 126], fill=rgb(gold) + (255,))  # And the dog is nearly as big as the house.
    d.ellipse([164, 72, 194, 104], fill=rgb(gold) + (255,))
    d.polygon([(164, 84), (180, 92), (172, 114), (158, 108)], fill=rgb(gold) + (255,))
    d.ellipse([184, 86, 202, 98], fill=rgb(gold) + (255,))
    d.ellipse([164, 76, 174, 98], fill=rgb(deep) + (255,))
    d.ellipse([197, 87, 202, 92], fill=rgb("#2d2320") + (255,))
    d.ellipse([181, 80, 184, 84], fill=rgb("#2d2320") + (255,))
    crayon(d, r, [(186, 95), (192, 98), (198, 95)], "#2d2320")
    for x in (134, 144, 162, 172):
        d.rectangle([x, 118, x + 5, 138], fill=rgb(gold if x in (134, 162) else deep) + (255,))
    crayon(d, r, [(130, 106), (118, 96), (112, 100), (116, 88), (122, 84)], gold, 4)
    scribble(d, r, (134, 100, 172, 122), deep, 5, 6)
    crayon(d, r, [(164, 103), (178, 106)], "#406874", 3)
    crayon(d, r, [(166, 106), (140, 92), (118, 104), (108, 104)], "#6e5040")  # The lead.
    save(img, "sc_drawing_dog")


def view():
    """From the last window of the school you can see all the way down the road. Something is sitting there."""
    w, h = 380, 190
    ys, xs = np.mgrid[0:h, 0:w].astype(float)
    n = noise(w, h, 150, 26, 5, 5)
    sun = np.hypot((xs - 226) / 210, (ys - 122) / 74)
    v = ys / 128 * 0.86 + (n - 0.5) * 0.2 + np.clip(1 - sun, 0, 1) * 0.42
    img = Image.fromarray(ramp(v, ["#2b3557", "#3a4569", "#515a7e", "#6f7191", "#9187a0", "#b59fa6", "#d6b6a5", "#ecc9a4", "#f7deb0", "#fdeecb"], 1.0)).convert("RGBA")
    d = ImageDraw.Draw(img)
    r = random.Random(12)
    for _ in range(26):
        d.point([(r.randrange(w), int(r.random() ** 1.6 * 60))], fill=rgb(r.choice(["#8b93b4", "#b9bdd0"])) + (255,))

    def blocks(spots, color, lit, dark, step, win):
        for x, bw, top in spots:
            d.rectangle([x, top, x + bw, 140], fill=rgb(color) + (255,))
            side = 226 - x - bw / 2
            q = x + bw - 2 if side > 0 else x
            d.rectangle([q, top, q + 2, 140], fill=rgb(lit) + (255,))
            for wy in range(top + 5, 132, step[1]):
                for wx in range(x + 4, x + bw - win[0] - 2, step[0]):
                    d.rectangle([wx, wy, wx + win[0], wy + win[1]], fill=rgb(dark) + (255,))
    blocks([(150, 20, 92), (174, 15, 104), (194, 12, 110), (248, 14, 107), (266, 18, 98), (288, 22, 88)], "#a48f9c", "#dcb9a0", "#97859a", (5, 7), (1, 2))
    blocks([(96, 40, 62), (138, 24, 84), (300, 26, 78), (324, 44, 56)], "#73708e", "#b79c9c", "#636383", (8, 10), (3, 4))
    blocks([(-10, 62, 22), (50, 44, 44), (354, 50, 30)], "#454d70", "#7d7690", "#373f61", (12, 15), (6, 8))
    road = (ys > 134) & (np.abs(xs - 226) < 12 + (ys - 134) * 4.1)
    ground = ys > 134
    a = np.array(img)
    k = np.clip((ys - 134) / 56, 0, 1)
    g = ramp(0.86 - k * 0.8 + (noise(w, h, 50, 5, 8, 4) - 0.5) * 0.34, ["#232b47", "#313a59", "#4a4f6e", "#6d6681", "#988494", "#c4a49c"], 1.0)
    a[ground, :3] = g[ground]
    wet = ramp(1.02 - k * 0.74 - np.abs(xs - 226) / (40 + (ys - 134) * 3.0) * 0.55 + (noise(w, h, 34, 3, 9, 4) - 0.5) * 0.5,
               ["#1f2740", "#2f3857", "#524f6d", "#8a7486", "#c79f92", "#edc79c", "#fbe5b6"], 1.0)
    a[road, :3] = wet[road]
    for side in (-1, 1):  # Kerbs.
        for y in range(134, h):
            x = int(226 + side * (12 + (y - 134) * 4.1))
            if 0 <= x < w - 2:
                a[y, x:x + 1 + (y - 134) // 14, :3] = rgb("#cbab9e")
    img = Image.fromarray(a)
    d = ImageDraw.Draw(img)
    ink, ink2 = rgb("#2a2c45") + (255,), rgb("#3b3a55") + (255,)
    for x0, y0, x1, y1 in ((0, 38, 380, 52), (0, 60, 380, 66)):  # Wires.
        d.line([(x, y0 + (y1 - y0) * x / 380 + 9 * math.sin(math.pi * ((x % 190) / 190))) for x in range(0, 381, 4)], fill=rgb("#4f5273") + (255,))
    for x, s0 in ((66, 58), (352, 66)):  # Trees in the middle of the pavement.
        branch(d, x, 156, -math.pi / 2, s0 * 0.3, 4, "#353650", r, 7)
        leaves(d, x, 156 - s0 * 0.95, s0 * 0.34, r, ["#4a4f63", "#5d5a66", "#6f6467", "#3d425c"], 170, (2, 3))
    # The last stop: a lamp that went out, a small roof with a bench under it, a sign on a pole.
    d.line([(243, 144), (243, 76)], fill=ink, width=2)
    d.line([(243, 77), (238, 73), (226, 73)], fill=ink, width=2)
    d.rectangle([219, 73, 229, 75], fill=ink)
    d.rectangle([253, 114, 286, 117], fill=ink)
    d.line([(256, 116), (256, 145)], fill=ink2)
    d.line([(283, 116), (283, 146)], fill=ink2, width=2)
    d.rectangle([260, 135, 278, 136], fill=ink)
    d.line([(262, 136), (262, 143)], fill=ink)
    d.line([(276, 136), (276, 143)], fill=ink)
    d.line([(199, 145), (199, 108)], fill=ink2)
    d.rectangle([194, 106, 204, 113], fill=ink)
    # And he sits there. The roof is made for people, and his head is higher than the roof.
    body = [(213, 145), (211, 138), (212, 130), (215, 123), (218, 117), (218, 112), (215, 108), (211, 107), (209, 104), (212, 102), (215, 101), (217, 97), (222, 95), (227, 97), (229, 101),
            (231, 107), (230, 112), (231, 118), (234, 126), (237, 134), (238, 141), (243, 144), (247, 143), (249, 145), (240, 147), (228, 147)]
    d.polygon(body, fill=rgb("#262339") + (255,))
    d.polygon([(224, 97), (229, 99), (230, 109), (226, 108)], fill=rgb("#1c1a2d") + (255,))
    for a0, b0 in (((217, 97), (222, 95)), ((212, 102), (215, 101)), ((218, 117), (215, 123)), ((215, 123), (212, 130)), ((212, 130), (211, 138))):
        d.line([a0, b0], fill=rgb("#d7a470") + (255,))
    d.line([(214, 138), (214, 146)], fill=rgb("#1c1a2d") + (255,))
    for y in range(148, 176):  # His shadow, all the way down the wet road towards you.
        half = 12 + (y - 148) * 0.5
        c = 226 - (y - 148) * 0.16
        for x in range(int(c - half), int(c + half)):
            if BAY(x, y) > 0.24 + (y - 148) / 34:
                img.putpixel((x, y), rgb("#3a3552") + (255,))
    save(img, "sc_view")


def BAY(x, y):
    return bayer(4, 4)[y % 4, x % 4]


def bell():
    def make(s):
        half = 5 + np.clip(s.ys - 6, 0, 30) * 0.16 + np.exp((s.ys - 27) / 2.4) * 2.4
        s.put((np.abs(s.xs - 13) < half) & (s.ys > 3) & (s.ys < 27), 4 - np.abs(s.xs - 13) * 0.24, "ochre", 0.02)
        s.box(2, 24, 25, 27, 6, "ochre", 0.1)
        s.box(11, 0, 16, 5, 6, "metal", 0)
    thing("sc_bell", 27, 28, make, 151, 0.12)


def deep():
    """The dining hall, under water. It still has its long tables, and at the far end the stairs go on down."""
    w, h = 1210, 176
    s = Sheet(w, h, 161)
    s.put(np.ones((h, w), bool), 1, "teal", -0.02, 0.3)
    s.box(0, 96, w, h, 1.4, "china", -0.26, 0.3)
    s.s += ((s.xs % 16 == 0) | (s.ys % 13 == 0)) * (s.ys > 96) * -0.09
    s.box(0, 92, w, 97, 3, "china", -0.2)
    for x in (24, 250, 420, 610, 800):  # Tall windows. The last light finds its way in through them.
        s.box(x - 6, 8, x + 76, 108, 4, "china", -0.24)
        s.box(x, 14, x + 70, 102, 0, "glass", 0.24, 0.2)
        for q in (22, 46):
            s.box(x + q, 14, x + q + 3, 102, 3, "china", -0.3)
        s.box(x, 54, x + 70, 57, 3, "china", -0.3)
    for x in (120, 330, 520, 700):  # Long tables, and the benches still pushed in.
        s.box(x, 128, x + 132, 134, 7, "wood", 0.02)
        for q in (8, 118):
            s.box(x + q, 134, x + q + 6, 168, 4, "wood", -0.12)
        s.box(x + 6, 148, x + 126, 152, 8, "wood", -0.02)
        for q in range(16, 124, 26):  # Bowls, one for everybody.
            s.put((np.hypot((s.xs - x - q) / 6, (s.ys - 124) / 4) < 1) & (s.ys > 123), 8, "china", 0.04)
    s.box(0, 166, w, h, 3, "wood", -0.14)
    s.box(930, 18, 1070, h, 5, "china", -0.2)  # An archway, and stairs that lead further down.
    s.put((s.xs > 942) & (s.xs < 1058) & (s.ys > 30 + ((s.xs - 1000) / 58) ** 2 * 22), 0, "glass", -0.06)
    for k in range(12):
        s.box(946 + k * 9, 100 + k * 6.4, 1058, 104 + k * 6.4 + 60, 0.4 + k * 0.05, "glass", 0.1 + k * 0.035)
        s.box(946 + k * 9, 100 + k * 6.4, 1058, 101.5 + k * 6.4, 2, "glass", 0.3 + k * 0.02)
    s.box(1100, 60, 1180, h, 3, "wood", -0.1)
    for y in (64, 90, 116, 142):
        s.box(1104, y, 1176, y + 22, 0, "wood", -0.34)
        for x in range(1108, 1170, 11):
            s.put((np.hypot((s.xs - x - 3) / 4.5, (s.ys - y - 18) / 4) < 1), 4, "china", -0.1)
    s.streaks(200, 0.06, 60)
    f = noise(w, h, 40, 30, 165, 5)
    s.grow(f + s.ys / h * 0.12 > 0.7)
    a = np.array(s.image(0.42, 0.13)).astype(float)
    glow = np.zeros((h, w))
    for x in (59, 285, 455, 645, 835):  # Light from the windows, and more of it from below.
        glow += np.exp(-((s.xs - x - (s.ys - 58) * 0.25) / 52) ** 2) * np.exp(-np.clip(s.ys - 50, 0, None) / 90) * 0.55
    glow += np.exp(-np.hypot((s.xs - 1010) / 74, (s.ys - 176) / 80) ** 2) * 1.25
    glow = np.floor(np.clip(glow, 0, 1) * 9 + bayer(h, w)) / 9
    a[..., :3] = a[..., :3] * (0.5 + 0.5 * glow[..., None]) * np.array([0.74, 0.95, 1.0]) + np.array(rgb("#7fc4b4")) * glow[..., None] * 0.36
    save(Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)), "sc_deep")


def floats():
    def table(s):
        s.box(0, 0, 104, 5, 6, "wood", 0.12)
        s.box(4, 5, 100, 11, 3, "wood", -0.14)
        for x in (8, 90):
            s.box(x, 11, x + 5, 40, 3, "wood", -0.1)
    thing("sc_float_table", 104, 40, table, 171, 0.3)

    def chair(s):  # On its back, with its legs in the air.
        s.box(0, 14, 34, 19, 5, "wood", 0.08)
        s.box(28, 0, 32, 16, 4, "wood", 0.02)
        s.box(8, 0, 12, 16, 4, "wood", -0.02)
        s.box(8, 6, 32, 9, 3, "wood", -0.12)
        s.box(30, 14, 36, 34, 3, "wood", -0.06)
    thing("sc_float_chair", 37, 34, chair, 172, 0.2)

    img = Image.new("RGBA", (24, 14))  # A paper boat.
    d = ImageDraw.Draw(img)
    d.polygon([(12, 0), (6, 9), (18, 9)], fill=rgb("#c9c4b2") + (255,))
    d.polygon([(12, 0), (12, 9), (18, 9)], fill=rgb("#e9e4d2") + (255,))
    d.polygon([(0, 5), (23, 5), (18, 13), (5, 13)], fill=rgb("#ddd7c4") + (255,))
    d.polygon([(0, 5), (12, 9), (5, 13)], fill=rgb("#b4b0a4") + (255,))
    d.line([(12, 9), (23, 5)], fill=rgb("#f4f0e2") + (255,))
    save(img, "sc_boat")


YARD = (horses, disc, heap, swing_frame, slide, climb, yard_tree, seesaw, table, toys, hut, balcony, fence, school_front, sand)
SCHOOL = (globe, school_walls, school_doors, school_corridor, school_class, drawings, view, bell, deep, floats)

if __name__ == "__main__":
    only = sys.argv[1:]
    for step in YARD + SCHOOL:
        if not only or step.__name__ in only:
            step()
    print("Wrote the yard and school art to", os.path.normpath(OUT))
