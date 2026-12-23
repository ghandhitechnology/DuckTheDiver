"""Makes the pixel art for Empty Windows, the abandoned city.

Run from the project folder:  python3 tools/make_city_art.py
Needs Pillow and numpy. Everything is seen from duckling height, so furniture is huge.
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw

from make_art import OUT, bayer, branch, noise, ramp, rgb, save

PAL = {
    "grey": ["#1c2433", "#2a3446", "#3c485c", "#566277", "#747f90", "#979fa9", "#bdbfc0"],
    "rose": ["#2a2230", "#3e3140", "#574653", "#756167", "#957f7c", "#b59f93", "#d2bfab"],
    "green": ["#1b2a2e", "#28393c", "#3b4f4f", "#546a66", "#728880", "#95a69a", "#b9c5b4"],
    "wood": ["#1d1518", "#332423", "#4d3730", "#6e5040", "#936f54", "#b9936e", "#dcbb91"],
    "metal": ["#10161f", "#1d2733", "#2f3c4a", "#495968", "#687a88", "#91a1aa", "#c4ced0"],
    "moss": ["#142019", "#1f3325", "#304b32", "#486641", "#688453", "#90a468", "#bdc68a"],
    "rust": ["#1a1418", "#2e2022", "#4b3029", "#6d4632", "#925f3e", "#b58253", "#d6ac79"],
    "road": ["#11151e", "#1b212c", "#28303d", "#394352", "#4f5a68", "#6b7581", "#8d959b"],
    "teal": ["#14222b", "#1e3540", "#2c4c58", "#406874", "#5b8890", "#82aaaa", "#b2cbc4"],
    "ochre": ["#2a2018", "#46341f", "#6a4f2a", "#927038", "#b8944f", "#d5b875", "#ead7a2"],
    "china": ["#2c3242", "#454b5b", "#666b78", "#8b8e96", "#abacae", "#c4c3bf", "#d6d3cb"],
    "glass": ["#10192a", "#18253a", "#24364d", "#365067", "#547186", "#83999f", "#c0beb0"],
}
NAMES = list(PAL)
TABLE = np.array([[rgb(c) for c in PAL[n]] for n in NAMES], dtype=np.uint8)
ID = {n: i for i, n in enumerate(NAMES)}


class Sheet:
    """A picture made of heights and materials. Light falls on it from above, a little from the right."""

    def __init__(self, w, h, seed=1):
        self.w, self.h = w, h
        self.ys, self.xs = np.mgrid[0:h, 0:w].astype(float)
        self.z = np.zeros((h, w))
        self.m = np.zeros((h, w), int)
        self.s = np.zeros((h, w))
        self.a = np.zeros((h, w))
        self.n = noise(max(w, 32), max(h, 8), 22, 18, seed, 4)[:h, :w] - 0.5
        self.r = random.Random(seed)

    def put(self, where, z, mat, shade=0.0, grain=0.3):
        self.z = np.where(where, z, self.z)
        self.m = np.where(where, ID[mat], self.m)
        self.s = np.where(where, shade + self.n * grain, self.s)
        self.a = np.where(where, 1.0, self.a)

    def box(self, x0, y0, x1, y1, z, mat, shade=0.0, grain=0.3):
        self.put((self.xs >= x0) & (self.xs < x1) & (self.ys >= y0) & (self.ys < y1), z, mat, shade, grain)

    def cut(self, x0, y0, x1, y1):
        self.a[int(y0):int(y1), int(x0):int(x1)] = 0

    def dark(self, x0, y0, x1, y1, by):
        self.s[max(0, int(y0)):int(y1), max(0, int(x0)):int(x1)] -= by

    def moss(self, amount, seed=4, low=0.0):
        """Moss that starts on anything facing up."""
        f = noise(max(self.w, 32), max(self.h, 8), 12, 9, seed, 4)[:self.h, :self.w]
        up = np.zeros_like(self.z)
        edge = (self.a > 0) & ((np.roll(self.a, 1, 0) == 0) | (self.z - np.roll(self.z, 1, 0) > 1.5))
        edge[0] = self.a[0] > 0
        for k in range(9):
            up = np.maximum(up, np.roll(edge, k, 0) * (1 - k / 9))
        self.grow(f + up * 0.34 + (self.ys / self.h - 0.5) * low * 0.2 > 0.9 - amount * 0.3)

    def grow(self, where):
        where = where & (self.a > 0)
        self.m = np.where(where, ID["moss"], self.m)
        self.z = self.z + where * 0.8

    def streaks(self, count, dark=0.12, long=60):
        for _ in range(count):
            x, y = self.r.randrange(self.w), self.r.randrange(max(1, self.h - 8))
            ln, wide = self.r.randint(8, long), self.r.choice([1, 1, 2, 3])
            for k in range(ln):
                if y + k < self.h:
                    self.s[y + k, x:x + wide] -= dark * (1 - k / ln)

    def image(self, base=0.44, strength=0.17):
        up = self.z - np.roll(self.z, 1, 0)
        right = self.z - np.roll(self.z, -1, 1)
        up[0] = 0
        v = np.clip(base + up * strength + right * strength * 0.5 + self.s, 0, 1) * 6
        i = np.clip(np.floor(v + (bayer(self.h, self.w) - 0.5) * 0.5 + 0.5), 0, 6).astype(int)
        out = np.zeros((self.h, self.w, 4), np.uint8)
        out[..., :3] = TABLE[self.m, i]
        out[..., 3] = (self.a > 0) * 255
        return Image.fromarray(out)


def layer(w=1280, h=360):
    return Image.new("RGBA", (w, h))


def haze(img, top, bottom, color, most):
    """Mist that gathers towards the ground."""
    a = np.array(img).astype(float)
    k = np.clip((np.arange(a.shape[0]) - top) / (bottom - top), 0, 1) ** 1.3 * most
    k = np.floor(k[:, None] * 12 + bayer(a.shape[0], a.shape[1])) / 12
    a[..., :3] = a[..., :3] * (1 - k[..., None]) + np.array(rgb(color)) * k[..., None]
    return Image.fromarray(a.astype(np.uint8))


def edge_light(img, color, amount):
    a = np.array(img).astype(float)
    solid = a[..., 3] > 0
    lit = solid & ~np.roll(solid, 1, 0)
    lit |= solid & ~np.roll(solid, -1, 1)
    a[lit, :3] = a[lit, :3] * (1 - amount) + np.array(rgb(color)) * amount
    return Image.fromarray(a.astype(np.uint8))


# --------------------------------------------------------------------------- far away
def sky():
    ys, xs = np.mgrid[0:360, 0:640] / np.array([360.0, 640.0])[:, None, None]
    n = noise(640, 360, 210, 34, 3, 5)
    v = ys * 1.12 + (n - 0.5) * 0.2 + (0.5 - np.abs(xs - 0.62)) * 0.1 * ys
    img = Image.fromarray(ramp(v, ["#2b3557", "#3a4569", "#515a7e", "#6f7191", "#9187a0", "#b59fa6", "#d6b6a5", "#ecc9a4", "#f4d6a8"], 1.0)).convert("RGB")
    d = ImageDraw.Draw(img)
    r = random.Random(4)
    for _ in range(46):
        x, y = r.randrange(640), int(r.random() ** 1.7 * 130)
        d.point([(x, y)], fill=rgb(r.choice(["#8b93b4", "#b9bdd0", "#6f789d"])))
    save(img, "city_sky")


def tower_block(d, x, top, w, base, color, dark, lit, r, step=(9, 11), win=(3, 4)):
    d.rectangle([x, top, x + w, base], fill=rgb(color) + (255,))
    d.rectangle([x + w - 3, top, x + w, base], fill=rgb(lit) + (255,))
    for wy in range(top + 7, base - 6, step[1]):
        for wx in range(x + 5, x + w - win[0] - 4, step[0]):
            c = dark if r.random() > 0.1 else lit
            d.rectangle([wx, wy, wx + win[0], wy + win[1]], fill=rgb(c) + (255,))
    if r.random() < 0.6:  # Lift houses, aerials, and a tree where the roof gave way.
        q = x + r.randint(6, max(7, w - 16))
        d.rectangle([q, top - 6, q + 9, top], fill=rgb(color) + (255,))
    for _ in range(r.randint(0, 3)):
        q = x + r.randint(3, w - 3)
        d.line([(q, top), (q, top - r.randint(8, 20))], fill=rgb(color) + (255,))


def far():
    img = layer()
    d = ImageDraw.Draw(img)
    c, dark, lit = "#6f7492", "#5f6585", "#8d8aa0"

    def cooling(x, top, waist, broken):
        for y in range(top, 300):
            t = (y - top) / (300 - top)
            half = waist * math.sqrt(1 + ((t - 0.28) / 0.55) ** 2)
            for px in range(int(x - half), int(x + half) + 1):
                k = (px - x) / half
                if broken and y < top + 34 + 20 * math.sin(k * 5) + 16 * k + (px * 7 % 5) and k > -0.45:
                    continue
                img.putpixel((px % 1280, y), rgb(lit if k > 0.6 else (c if k > -0.3 else dark)) + (255,))
        if broken:  # Bent ribs where the wall was.
            for k in range(-2, 6):
                a = x + k * waist * 0.16
                d.line([(a, top + 60), (a + k * 1.6, top + 14 + abs(k) * 5), (a + k * 3 + 3, top + 4 + abs(k) * 7)], fill=rgb(dark) + (255,))
    cooling(300, 128, 30, False)
    cooling(388, 118, 34, True)
    for x, top in ((462, 86), (474, 104)):
        d.rectangle([x, top, x + 6, 300], fill=rgb(c) + (255,))
    r = random.Random(8)
    x = -10
    while x < 1280:
        w = r.randint(30, 74)
        if not 240 < x < 470:
            tower_block(d, x, r.randint(150, 224), w, 330, c, dark, lit, r, (7, 9), (2, 3))
        x += w + r.randint(2, 26)
    x = 0
    while x < 1280:
        w, h = r.randint(18, 50), r.randint(20, 56)
        d.rectangle([x, 292 - h, x + w, 330], fill=rgb(dark) + (255,))
        x += w + r.randint(-4, 6)
    img = edge_light(img, "#d9b7a6", 0.35)
    save(haze(img, 170, 312, "#dfbfae", 0.9), "city_far")


def leaves(d, x, y, rad, r, colors, count, size=(1, 3)):
    for _ in range(count):
        a, q = r.uniform(0, math.tau), rad * math.sqrt(r.random())
        px, py, s = x + math.cos(a) * q, y + math.sin(a) * q * 0.75, r.randint(*size)
        d.ellipse([px, py, px + s, py + s * 0.8], fill=rgb(r.choice(colors)) + (255,))


def mid():
    img = layer(1280, 520)
    d = ImageDraw.Draw(img)
    r = random.Random(17)
    c, dark, lit = "#464f70", "#333b5b", "#6c6f8b"
    x = -30
    while x < 1270:
        w = r.randint(96, 190)
        top = r.randint(150, 300)
        tower_block(d, x, top, w, 520, c, dark, lit, r, (17, 21), (8, 10))
        for wy in range(top + 26, 470, 42):  # Balconies.
            if r.random() < 0.55:
                q = x + 5 + 17 * r.randint(0, max(1, w // 17 - 3))
                d.rectangle([q - 3, wy + 2, q + 28, wy + 9], fill=rgb(lit if r.random() < 0.3 else dark) + (255,))
        if r.random() < 0.55:
            tx = x + r.randint(20, w - 20)
            branch(d, tx, top + 2, -math.pi / 2 + r.uniform(-0.2, 0.2), r.randint(16, 26), 4, dark, r, 6)
            leaves(d, tx, top - 34, 26, r, ["#4d5a5c", "#5d6860", "#3c4a58"], 150)
        x += w + r.choice([-10, 8, 26, 60])
    for y0 in (258, 330):  # Tram wires.
        for px in range(1280):
            y = y0 + 16 * math.sin(math.pi * ((px % 320) / 320))
            img.putpixel((px, int(y)), rgb(dark) + (255,))
    img = edge_light(img, "#a99aa8", 0.4)
    save(haze(img, 250, 470, "#b9a3a8", 0.72), "city_mid")


def near():
    img = layer(1280, 520)
    d = ImageDraw.Draw(img)
    r = random.Random(29)
    c, dark, lit = "#2a3350", "#1f2740", "#4a5270"
    for x, w, top in ((40, 210, 300), (330, 150, 350), (660, 240, 280), (980, 170, 330)):
        d.rectangle([x, top, x + w, 520], fill=rgb(c) + (255,))
        d.polygon([(x - 8, top), (x + 16, top - 30), (x + w - 16, top - 30), (x + w + 8, top)], fill=rgb(dark) + (255,))
        for wy in range(top + 14, 480, 50):
            for wx in range(x + 14, x + w - 26, 38):
                d.rectangle([wx, wy, wx + 19, wy + 27], fill=rgb(dark) + (255,))
                d.rectangle([wx - 2, wy + 28, wx + 21, wy + 30], fill=rgb(lit) + (255,))
                d.line([(wx + 9, wy), (wx + 9, wy + 27)], fill=rgb(c) + (255,))
    for x, s in ((290, 48), (580, 54), (930, 44), (1200, 56)):
        branch(d, x, 520, -math.pi / 2 + r.uniform(-0.1, 0.1), s, 13, dark, r, 8)
        for _ in range(7):
            leaves(d, x + r.randint(-70, 70), 520 - s * r.uniform(2.6, 4.4), 26, r, ["#3b4a4e", "#4a5650", "#64603f", "#2f3e4a"], 90, (2, 4))
    for x in (150, 520, 860, 1130):  # Street lamps that will never be lit again.
        d.rectangle([x, 300, x + 3, 520], fill=rgb(dark) + (255,))
        d.line([(x + 1, 300), (x + 26, 292)], fill=rgb(dark) + (255,), width=3)
        d.rectangle([x + 22, 291, x + 38, 296], fill=rgb(lit) + (255,))
    img = edge_light(img, "#7f7c96", 0.45)
    save(haze(img, 330, 520, "#7f7c96", 0.55), "city_near")


def fore():
    img = layer(1280, 190)
    d = ImageDraw.Draw(img)
    r = random.Random(41)
    ink = "#0b101c"
    for x, y, a in ((-10, 40, 0.15), (520, -6, 1.2), (900, -8, 1.9), (1290, 56, math.pi - 0.2)):
        branch(d, x, y, a, 60, 9, ink, r, 7)
        for _ in range(9):
            q = r.uniform(30, 170)
            leaves(d, x + math.cos(a) * q + r.randint(-26, 26), y + math.sin(a) * q + r.randint(-24, 24), 15, r, [ink, "#131a28"], 34, (3, 7))
    save(img, "city_fore")


# --------------------------------------------------------------------------- walls and floors
def fills():
    s = Sheet(64, 64, 3)  # Plaster that has come off the bricks.
    row = s.ys // 8
    joint = (s.ys % 8 == 7) | ((s.xs + (row % 2) * 8) % 16 == 15)
    s.put(np.ones((64, 64), bool), np.where(joint, 0, 1.1), "rose", -0.1, 0.5)
    skin = noise(64, 64, 26, 22, 9, 3) > 0.44
    s.put(skin, 2.4, "grey", -0.04, 0.5)
    save(s.image(), "fill_plaster")
    s = Sheet(128, 16, 5)
    s.box(0, 0, 128, 3, 3, "china", -0.08)
    s.box(0, 3, 128, 16, 1.6, "grey", -0.08)
    s.a = np.where((s.ys >= 3) & (s.ys > 5 + noise(128, 16, 10, 40, 4, 3) * 9), 0, s.a)
    s.moss(0.52, 6)
    save(s.image(), "top_plaster")

    s = Sheet(64, 64, 7)
    s.put(np.ones((64, 64), bool), noise(64, 64, 9, 8, 6, 3) * 1.6, "road", -0.12, 0.6)
    for _ in range(26):
        x, y = s.r.randrange(60), s.r.randrange(62)
        s.box(x, y, x + s.r.randint(2, 5), y + 2, 2.6, "road", 0.02)
    save(s.image(), "fill_road")
    s = Sheet(256, 18, 8)
    s.box(0, 1, 256, 18, 2, "road", 0.1)
    lump = noise(256, 18, 26, 40, 12, 3)
    s.a = np.where(s.ys > 7 + lump * 9, 0, s.a)
    for _ in range(9):  # Cracks with grass in them.
        x = s.r.randrange(250)
        s.box(x, 1, x + 2, 9, 0, "road", -0.35)
        s.box(x - 3, 0, x + 5, 3, 3, "moss", 0.12)
    s.box(0, 1, 256, 2, 3, "road", 0.28)
    for x in range(30, 256, 128):  # What is left of the white line.
        s.box(x, 1, x + 44, 3, 3, "china", -0.02)
    s.moss(0.36, 9)
    save(s.image(), "top_road")

    s = Sheet(128, 14, 11)  # A wooden floor on a concrete slab, seen from the side.
    s.box(0, 0, 128, 4, 3, "wood", 0.12)
    s.box(0, 4, 128, 5, 0, "wood", -0.3)
    s.box(0, 5, 128, 14, 1.6, "grey", -0.16)
    for x in range(0, 128, 32):
        s.box(x, 0, x + 1, 4, 0, "wood", -0.2)
    s.streaks(8, 0.1, 9)
    save(s.image(), "floor_boards")


def wallpapers():
    """Four 64x176 strips of wall, one for every kind of room. They repeat sideways."""
    ys, xs = np.mgrid[0:176, 0:64]
    sheet = Image.new("RGBA", (64 * 4, 176))
    for i, (mat, seed) in enumerate((("green", 21), ("ochre", 22), ("rose", 23), ("teal", 24))):
        s = Sheet(64, 176, seed)
        s.put(np.ones((176, 64), bool), 1, mat, -0.06, 0.34)
        if i == 0:  # Kitchen: tiles below, paint above.
            tile = (ys > 84)
            s.put(tile, np.where((ys % 13 == 0) | (xs % 16 == 0), 0, 1.4), "china", -0.24, 0.3)
            s.box(0, 82, 64, 86, 2.6, "teal", -0.02)
        elif i == 1:  # Living room: stripes and small diamonds.
            s.s += np.where(xs % 16 < 7, 0.06, -0.03)
            s.s += (((np.abs(xs % 16 - 3) + np.abs(ys % 22 - 11)) < 3) * 0.12)
        elif i == 2:  # Bedroom: flowers.
            for fx, fy in ((10, 8), (42, 22), (24, 38)):
                q = np.hypot((xs - fx + 32) % 64 - 32, (ys - fy) % 44 - 8)
                s.s += (q < 3.4) * 0.15 - (q < 1.2) * 0.2
                s.s += ((np.abs((xs - fx + 32) % 64 - 32) < 1) & ((ys - fy) % 44 > 11) & ((ys - fy) % 44 < 22)) * -0.1
        else:  # Hall: two colours of old paint.
            s.box(0, 96, 64, 176, 1, "grey", -0.12)
            s.box(0, 94, 64, 97, 2.2, "china", -0.2)
        s.streaks(16, 0.09, 90)
        f = noise(64, 176, 30, 34, seed + 40, 4)
        s.put(f > 0.7, 0.2, "grey", -0.2, 0.5)  # Paper hanging off, bare wall behind.
        s.box(0, 168, 64, 176, 2.4, "wood", -0.06)
        s.s -= np.clip((ys - 120) / 56, 0, 1) * 0.06 + np.clip((26 - ys) / 26, 0, 1) * 0.12
        s.grow((noise(64, 176, 16, 14, seed + 80, 4) + ys / 176 * 0.34) > 0.94)
        sheet.paste(s.image(0.4, 0.1), (64 * i, 0))
    save(sheet, "city_walls")


def window(s, x, y, w, h, r, kind):
    s.box(x - 5, y - 5, x + w + 5, y + h + 4, 3.4, "china", -0.16)
    s.box(x - 9, y + h + 3, x + w + 9, y + h + 9, 5, "china", -0.02)
    s.dark(x - 7, y + h + 9, x + w + 7, y + h + 14, 0.16)
    s.box(x, y, x + w, y + h, 0, "glass", -0.12, 0.2)
    if kind == "boards":
        for k in range(5):
            top = y + 4 + k * (h // 5)
            s.put((np.abs(s.ys - top - (s.xs - x) * r.uniform(-0.05, 0.05)) < 6) & (s.xs > x - 6) & (s.xs < x + w + 6), 4 + k % 2, "wood", r.uniform(-0.12, 0.04))
        return
    refl = ((s.xs - x) + (s.ys - y) * 0.7) % 74  # The evening sky in the glass.
    pane = (s.xs >= x) & (s.xs < x + w) & (s.ys >= y) & (s.ys < y + h)
    s.s += pane * ((refl < 15) * 0.2 + (np.abs(refl - 22) < 3) * 0.13 + (1 - (s.ys - y) / h) * 0.1)
    side = r.choice([-1, 1])
    if kind != "bare":
        drape = r.uniform(0.2, 0.42) * w
        edge = (s.xs - x) if side < 0 else (x + w - 1 - s.xs)
        s.put(pane & (edge < drape + np.sin(s.ys * 0.06) * 3), 0.6 + np.sin(s.xs * 1.1) * 0.6, r.choice(["ochre", "teal", "rose"]), -0.24)
    s.box(x + w // 2 - 2, y, x + w // 2 + 2, y + h, 2.6, "china", -0.2)
    s.box(x, y + h // 3, x + w, y + h // 3 + 3, 2.6, "china", -0.2)
    if kind == "broken":
        cx, cy = x + w * r.uniform(0.6, 0.8), y + h * r.uniform(0.5, 0.75)
        a = np.arctan2(s.ys - cy, s.xs - cx)
        jag = 13 + 9 * np.abs(((a * 3.1) % 2) - 1) + 4 * np.sin(a * 7)
        s.put(pane & (np.hypot(s.xs - cx, s.ys - cy) < jag) & (s.m != ID["china"]), -1.5, "glass", -0.34)


def facades():
    """Fronts of houses, cut into 110x190 pieces: four for upper floors, three for the street."""
    for i, mat in enumerate(("grey", "rose", "green")):
        s = Sheet(110 * 7, 190, 50 + i)
        r = random.Random(60 + i)
        s.put(np.ones((190, 770), bool), 1 + s.n * 0.8, mat, -0.02, 0.34)
        peel = noise(770, 190, 70, 46, 70 + i, 4) > 0.64
        row = s.ys // 7
        joint = (s.ys % 7 == 6) | ((s.xs + (row % 2) * 7) % 14 == 13)
        s.put(peel, np.where(joint, -0.6, 0.3), "rose" if mat != "rose" else "grey", -0.16, 0.4)
        s.box(0, 0, 770, 5, 3, mat, 0.1)
        s.dark(0, 5, 770, 10, 0.12)
        for k in range(4):
            x = 110 * k
            window(s, x + 24, 44, 62, 88, r, ["half", "broken", "bare", "half"][k])
            if k == 3:  # A balcony that ivy has taken over.
                s.box(x + 8, 118, x + 102, 123, 6, "metal", 0.06)
                for q in range(x + 10, x + 102, 6):
                    s.box(q, 122, q + 2, 156, 5, "metal", -0.06)
                s.box(x + 4, 154, x + 106, 163, 6, "grey", 0.02)
                s.dark(x + 4, 163, x + 106, 171, 0.2)
        x = 440  # A shop with its shutter down.
        s.box(x + 5, 34, x + 105, 190, 2.4, "wood", -0.18)
        s.box(x + 10, 58, x + 100, 176, 1, "metal", -0.12)
        s.s += ((s.xs > x + 10) & (s.xs < x + 100) & (s.ys > 58) & (s.ys < 176) & (s.ys % 6 < 1)) * -0.2
        s.box(x + 2, 36, x + 108, 54, 5, "teal", -0.02)
        s.dark(x + 2, 54, x + 108, 62, 0.2)
        x = 550  # A front door that somebody locked carefully.
        s.box(x + 26, 40, x + 84, 190, 3, "china", -0.2)
        s.box(x + 31, 46, x + 79, 190, 1, "wood", -0.16)
        for q in (56, 98, 142):
            s.box(x + 37, q, x + 73, q + 34, 0, "wood", -0.24)
        s.box(x + 70, 116, x + 74, 124, 4, "ochre", 0.1)
        window(s, 660 + 18, 60, 74, 72, r, "boards")
        s.streaks(150, 0.1, 80)
        vine = noise(770, 190, 38, 60, 90 + i, 5) + np.abs(((s.xs + 40) % 220) / 110 - 1) * 0.16 + (s.ys / 190) * 0.05
        s.grow(vine > 0.735)
        save(s.image(0.42, 0.14), "facade_%d" % i)
    s = Sheet(128, 20, 77)  # The edge of a flat roof.
    s.box(0, 4, 128, 20, 2, "grey", -0.1)
    s.box(0, 1, 128, 6, 4, "china", -0.14)
    s.moss(0.5, 3)
    save(s.image(), "roof_edge")


# --------------------------------------------------------------------------- things people left
def thing(name, w, h, make, seed=1, moss=0.0, streaks=0):
    s = Sheet(w, h, seed)
    make(s)
    if streaks:
        s.streaks(streaks, 0.09, h // 2)
    if moss:
        s.moss(moss, seed + 9, 0.25)
    img = s.image()
    save(img, name)
    return img


def leg(s, x, y0, y1, w=5, mat="wood"):
    s.box(x, y0, x + w, y1, 3, mat, -0.08)
    s.box(x, y0, x + 1, y1, 2, mat, -0.2)


def furniture():
    def table(s):  # Laid for four. Dinner was thirty years ago.
        for x in (14, 121):
            leg(s, x, 34, 80, 6)
        s.box(4, 24, 136, 30, 4, "wood", 0.08)
        s.box(12, 30, 128, 36, 2, "wood", -0.16)
        cloth = (s.xs > 20) & (s.xs < 120) & (s.ys > 22) & (s.ys < 44 + np.abs((s.xs % 25) - 12) * 0.7)
        s.put(cloth, 5 + np.sin(s.xs * 0.5) * 0.7, "teal", -0.02 - (s.ys - 24) * 0.005)
        s.s += cloth * (((s.xs // 6 + s.ys // 6) % 2) * 0.07)
        for x in (30, 92):  # Plates and cups.
            s.box(x, 20, x + 20, 22, 7, "china", 0.1)
            s.box(x + 3, 22, x + 17, 23, 6, "china", -0.1)
            s.box(x + 6, 18, x + 14, 20, 6, "moss", 0)
        for x in (52, 86):
            s.box(x, 14, x + 7, 22, 7, "china", 0)
            s.box(x + 7, 16, x + 9, 20, 6, "china", -0.1)
        s.put((np.hypot((s.xs - 71) / 11, (s.ys - 14) / 8) < 1) & (s.ys < 22), 8 - np.abs(s.xs - 71) * 0.3, "metal", 0.02)
        s.box(60, 7, 82, 9, 8, "metal", 0.12)
        s.box(69, 3, 73, 7, 8, "wood", 0)
    thing("f_table", 140, 80, table, 2, 0.34)

    def chair(s):
        for x in (4, 34):
            leg(s, x, 48, 84, 5)
        leg(s, 4, 2, 48, 5)
        s.box(4, 44, 40, 50, 5, "wood", 0.08)
        for y in (6, 18, 30):
            s.box(6, y, 12, y + 5, 3, "wood", 0)
        s.box(9, 41, 38, 45, 5, "ochre", -0.05)
    thing("f_chair", 44, 84, chair, 3, 0.28)

    def stove(s):
        s.box(2, 14, 62, 72, 3, "china", -0.18)
        s.box(0, 12, 64, 17, 5, "metal", 0.04)
        s.box(8, 34, 56, 64, 1, "metal", -0.22)
        s.box(8, 29, 56, 32, 5, "metal", 0.1)
        for x in (10, 20, 30, 40, 50):
            s.put(np.hypot(s.xs - x - 2, s.ys - 23) < 3, 5, "metal", 0)
        s.put((np.hypot((s.xs - 44) / 9, (s.ys - 9) / 7) < 1) & (s.ys < 13), 6 - np.abs(s.xs - 44) * 0.3, "rust", 0.05)
        s.box(52, 4, 58, 6, 5, "rust", 0)
    thing("f_stove", 64, 72, stove, 4, 0.2, 14)

    def fridge(s):
        s.box(2, 2, 58, 126, 4 - 0, "china", -0.14)
        s.z -= np.clip(np.abs(s.xs - 30) - 24, 0, 6) * 0.5
        s.box(2, 42, 58, 44, 0, "metal", -0.3)
        s.box(8, 20, 11, 38, 7, "metal", 0.12)
        s.box(8, 50, 11, 76, 7, "metal", 0.12)
        s.box(30, 58, 48, 74, 5, "ochre", 0.12)
        s.box(4, 126, 12, 130, 2, "metal", -0.2)
        s.box(48, 126, 56, 130, 2, "metal", -0.2)
    thing("f_fridge", 60, 130, fridge, 5, 0.16, 22)

    def sofa(s):
        s.put((s.xs > 10) & (s.xs < 164) & (s.ys > 6 + np.cos((s.xs - 87) / 77 * 1.5) * -4), 3, "teal", -0.06)
        s.box(14, 38, 160, 56, 6, "teal", 0.04)
        s.box(86, 38, 88, 56, 1, "teal", -0.25)
        s.box(14, 56, 160, 70, 3, "teal", -0.18)
        for x in (2, 154):
            s.put((s.xs >= x) & (s.xs < x + 18) & (s.ys > 26 + ((s.xs - x - 9) / 9) ** 2 * 5) & (s.ys < 70), 7 - np.abs(s.xs - x - 9) * 0.3, "teal", 0)
        for x in (38, 87, 134):
            s.put(np.hypot(s.xs - x, s.ys - 22) < 1.6, 0, "teal", -0.3)
        leg(s, 10, 68, 76, 6)
        leg(s, 158, 68, 76, 6)
        s.put((np.abs(s.xs - 118 + (s.ys - 40) * 0.4) + np.abs(s.ys - 30) < 14), 8, "ochre", 0)
    thing("f_sofa", 174, 76, sofa, 6, 0.42)

    def shelf(s):
        s.box(0, 0, 100, 150, 3, "wood", -0.04)
        r = random.Random(5)
        for k in range(3):
            y = 6 + k * 48
            s.box(5, y, 95, y + 42, 0, "wood", -0.3)
            x = 7
            while x < 88:
                w, h = r.randint(4, 9), r.randint(22, 37)
                if r.random() < 0.8:
                    s.box(x, y + 42 - h, x + w, y + 42, 2 + r.random() * 2, r.choice(["rose", "teal", "ochre", "green", "grey"]), r.uniform(-0.18, 0.04))
                    s.box(x + 1, y + 46 - h, x + w - 1, y + 48 - h, 4, "ochre", -0.05)
                x += w + r.choice([0, 0, 1, 7])
        for y in (0, 48, 96, 144):
            s.box(0, y, 100, y + 6, 5, "wood", 0.06)
    thing("f_shelf", 100, 150, shelf, 7, 0.26)

    def tv(s):
        leg(s, 8, 58, 80)
        leg(s, 58, 58, 80)
        s.box(4, 52, 68, 60, 4, "wood", 0)
        s.box(6, 8, 66, 52, 5, "wood", -0.05)
        s.put((np.abs(s.xs - 30) ** 3 / 20 ** 3 + np.abs(s.ys - 30) ** 3 / 16 ** 3) < 1, 3 - np.hypot(s.xs - 30, s.ys - 30) * 0.1, "glass", 0.02)
        for y in (18, 28):
            s.put(np.hypot(s.xs - 58, s.ys - y) < 3, 7, "metal", 0.1)
        for k in range(8):
            s.box(36 - k * 2, 8 - k, 37 - k * 2, 9 - k, 5, "metal", 0.1)
            s.box(38 + k * 2, 8 - k, 39 + k * 2, 9 - k, 5, "metal", 0.1)
    thing("f_tv", 72, 80, tv, 8, 0.2)

    def bed(s):
        s.box(0, 0, 10, 80, 4, "wood", 0)
        s.box(176, 30, 186, 80, 4, "wood", 0)
        s.box(8, 54, 178, 66, 3, "wood", -0.1)
        s.put((s.xs > 9) & (s.xs < 177) & (s.ys > 38 + np.sin(s.xs * 0.09) * 1.5) & (s.ys < 56), 5, "china", -0.2)
        s.put((s.xs > 56) & (s.xs < 177) & (s.ys > 35 + np.sin(s.xs * 0.12) * 2) & (s.ys < 62 + np.sin(s.xs * 0.3) * 3), 6 + np.sin(s.xs * 0.2 + s.ys * 0.2), "ochre", -0.1)
        s.put(np.hypot((s.xs - 32) / 20, (s.ys - 33) / 8) < 1, 8 - np.hypot((s.xs - 32) / 20, (s.ys - 33) / 8) * 3, "china", -0.06)
    thing("f_bed", 186, 80, bed, 9, 0.44)

    def wardrobe(s):
        s.box(2, 4, 94, 150, 3, "wood", -0.06)
        s.box(0, 0, 96, 8, 6, "wood", 0.06)
        s.box(0, 142, 96, 152, 6, "wood", -0.06)
        s.box(8, 14, 46, 136, 2, "wood", -0.12)
        s.box(50, 14, 88, 136, -1, "wood", -0.36)  # One door hangs open.
        for x, m in ((54, "rose"), (62, "teal"), (71, "grey"), (79, "ochre")):
            s.box(x, 26, x + 7, 96 + (x % 5) * 6, 1, m, -0.24)
        s.box(50, 22, 88, 24, 3, "metal", 0)
        s.box(41, 70, 44, 82, 6, "ochre", 0.05)
    thing("f_wardrobe", 96, 152, wardrobe, 10, 0.2)

    def cases(s):  # Packed, by the door, ready for three days away.
        s.box(2, 22, 56, 60, 4, "wood", -0.02)
        s.box(2, 34, 56, 37, 6, "wood", -0.2)
        for x in (12, 42):
            s.box(x, 22, x + 5, 60, 6, "ochre", -0.06)
        s.box(20, 16, 38, 18, 4, "metal", 0)
        s.box(20, 16, 22, 22, 4, "metal", 0)
        s.box(36, 16, 38, 22, 4, "metal", 0)
        s.put((s.xs > 58) & (s.xs < 90) & (s.ys > 34 + ((s.xs - 74) / 16) ** 2 * 6), 5 - np.abs(s.xs - 74) * 0.1, "teal", -0.06)
        s.put(np.abs(np.hypot((s.xs - 74) / 9, (s.ys - 34) / 11) - 1) * 9 < 1.6, 6, "teal", -0.16)
    thing("f_cases", 92, 60, cases, 11, 0.24)

    def boxes(s):
        s.box(0, 40, 54, 84, 3, "ochre", -0.16)
        s.box(24, 40, 28, 84, 4, "ochre", -0.02)
        s.box(8, 0, 48, 40, 4, "ochre", -0.1)
        s.box(26, 0, 30, 40, 5, "ochre", 0.04)
        s.box(54, 56, 88, 84, 5, "wood", -0.08)
        for x in range(56, 88, 8):
            s.box(x, 58, x + 1, 82, 2, "wood", -0.3)
    thing("f_boxes", 88, 84, boxes, 12, 0.3)

    def post(s):  # Letter boxes in the hall. One is full.
        s.box(0, 0, 88, 58, 3, "metal", -0.06)
        for j in range(3):
            for i in range(4):
                x, y = 4 + i * 21, 4 + j * 18
                s.box(x, y, x + 18, y + 15, 5, "metal", 0.02 if (i, j) != (2, 1) else -0.3)
                s.box(x + 4, y + 4, x + 14, y + 6, 1, "metal", -0.35)
        s.put((np.abs(s.xs - 55) < 8) & (np.abs(s.ys - 28 + (s.xs - 55) * 0.3) < 3), 7, "china", 0.05)
    thing("f_post", 88, 58, post, 13, 0.1, 12)

    def radiator(s):
        for x in range(4, 76, 9):
            s.put((s.xs >= x) & (s.xs < x + 7) & (s.ys > 4) & (s.ys < 46), 5 - np.abs(s.xs - x - 3.5) * 0.9, "china", -0.2)
        s.box(0, 8, 80, 11, 4, "china", -0.24)
        s.box(0, 38, 80, 41, 4, "china", -0.24)
    thing("f_radiator", 80, 50, radiator, 14, 0.16, 8)

    def clock(s):  # Every clock in the city stopped together.
        q = np.hypot(s.xs - 13, s.ys - 13)
        s.put(q < 13, 4, "wood", 0)
        s.put(q < 10, 2, "china", 0)
        for k in range(8):
            s.box(13 - k * 0.3, 13 - k, 14 - k * 0.3, 14 - k, 3, "metal", -0.4)
        for k in range(5):
            s.box(13 + k, 13 + k * 0.5, 14 + k, 14 + k * 0.5, 3, "metal", -0.4)
    thing("f_clock", 26, 26, clock, 15)

    def picture(s):
        s.box(0, 0, 44, 34, 4, "wood", 0.04)
        s.box(4, 4, 40, 30, 1, "teal", 0.05)
        s.put((s.xs > 4) & (s.xs < 39) & (s.ys < 30) & (s.ys > 20 + np.sin(s.xs * 0.3) * 3), 1, "green", 0)
        s.put(np.hypot(s.xs - 30, s.ys - 11) < 4, 2, "ochre", 0.2)
    thing("f_picture", 44, 34, picture, 16)

    def shade(s):
        s.box(15, 0, 17, 40, 2, "metal", -0.2)
        s.put((s.ys >= 40) & (s.ys < 58) & (np.abs(s.xs - 16) < 5 + (s.ys - 40) * 0.6), 4 - np.abs(s.xs - 16) * 0.2, "rose", 0)
    thing("f_lamp", 32, 58, shade, 17)


def straw():
    """Somewhere soft to sleep, made of whatever was lying around."""
    img = Image.new("RGBA", (54, 17))
    d = ImageDraw.Draw(img)
    r = random.Random(15)
    for _ in range(190):
        a, rad = r.uniform(0.05, math.pi - 0.05), r.uniform(0.68, 1.0)
        x, y = 27 + math.cos(a) * 24 * rad, 2 + math.sin(a) * 13 * rad
        ln, q = r.uniform(4, 11), r.uniform(-0.5, 0.5) + (math.pi / 2 - a) * -0.9
        c = r.choice(["#4c4650", "#6a5a4e", "#8f7650", "#b0935c", "#3a3644", "#4f6a72", "#86707a"])
        d.line([(x - math.cos(q) * ln / 2, y - math.sin(q) * ln / 2), (x + math.cos(q) * ln / 2, y + math.sin(q) * ln / 2)], fill=rgb(c) + (255,))
    save(img, "nest_straw")


def street():
    def car(s):
        body = (s.xs > 6) & (s.xs < 254) & (s.ys > 46 + np.clip(20 - s.xs, 0, 20) * 0.6) & (s.ys < 88)
        roof = (s.ys > 8) & (s.ys <= 50) & (s.xs > 64 + (50 - s.ys) * 0.62) & (s.xs < 206 - (50 - s.ys) * 0.36)
        s.put(roof, 4, "teal", 0.02)
        s.put(body, 5 - np.abs(s.ys - 62) * 0.06, "teal", -0.04)
        for x0, x1 in ((98, 134), (142, 184)):
            s.put((s.ys > 15) & (s.ys < 45) & (s.xs > x0 + (45 - s.ys) * 0.2) & (s.xs < x1 + (s.ys - 15) * 0.1), 0, "glass", -0.14)
        s.box(137, 46, 138, 86, 2, "teal", -0.3)
        s.box(122, 56, 132, 59, 8, "metal", 0.1)
        s.box(0, 74, 12, 80, 7, "metal", 0.1)
        s.box(248, 74, 260, 80, 7, "metal", 0.1)
        s.put(np.hypot(s.xs - 246, s.ys - 60) < 6, 7, "china", -0.05)
        for x in (52, 208):  # Flat tyres.
            s.put((np.hypot(s.xs - x, (s.ys - 84) * 1.15) < 23), 0, "metal", -0.4)
            s.put((np.hypot(s.xs - x, (s.ys - 86) * 1.2) < 18) & (s.ys < 100), 5, "road", -0.12)
            s.put(np.hypot(s.xs - x, s.ys - 86) < 9, 7, "metal", -0.08)
        rusty = noise(260, 100, 34, 22, 33, 4) + (s.ys / 100) * 0.12 > 0.62
        s.m = np.where(rusty & (s.m == ID["teal"]) & (s.a > 0), ID["rust"], s.m)
    thing("s_car", 260, 100, car, 20, 0.46, 60)

    def bus(s):
        s.put((s.xs > 2) & (s.xs < 458) & (s.ys > 6) & (s.ys < 142), 4, "ochre", -0.06)
        s.box(2, 6, 458, 14, 7, "china", -0.1)
        s.box(2, 78, 458, 88, 6, "china", -0.16)
        for x in list(range(16, 330, 52)) + [388]:
            s.box(x - 2, 24, x + 44, 72, 6, "metal", -0.1)
            s.box(x, 26, x + 42, 70, 0, "glass", -0.12)
        s.box(336, 20, 376, 140, 1, "metal", -0.4)  # The door is still open.
        s.box(334, 18, 338, 142, 7, "metal", 0)
        s.box(374, 18, 378, 142, 7, "metal", 0)
        s.box(438, 96, 452, 108, 7, "china", 0)
        for x in (92, 300):
            s.put(np.hypot(s.xs - x, s.ys - 138) < 32, 0, "metal", -0.4)
            s.put((np.hypot(s.xs - x, s.ys - 138) < 25) & (s.ys < 158), 5, "road", -0.14)
            s.put(np.hypot(s.xs - x, s.ys - 138) < 12, 7, "metal", -0.1)
        rusty = noise(460, 158, 60, 34, 35, 4) + (s.ys / 158) * 0.14 > 0.66
        s.m = np.where(rusty & (s.m == ID["ochre"]) & (s.a > 0), ID["rust"], s.m)
    img = thing("s_bus", 460, 158, bus, 21, 0.44, 110)
    d = ImageDraw.Draw(img)  # Finger marks on a dusty window.
    for i, x in enumerate((134, 140, 146)):
        d.line([(x, 40 + i), (x + 1, 56)], fill=rgb("#83999f") + (255,))
    save(img, "s_bus")

    def bench(s):
        for x in (8, 78):
            s.box(x, 14, x + 5, 44, 4, "metal", -0.05)
        for y in (2, 9):
            s.box(2, y, 90, y + 5, 5, "wood", 0)
        s.box(0, 22, 92, 28, 6, "wood", 0.06)
    thing("s_bench", 92, 44, bench, 22, 0.42)

    def lamp(s):
        s.box(20, 14, 26, 230, 4, "metal", -0.04)
        s.box(14, 212, 32, 230, 6, "metal", 0)
        s.put((np.abs(s.ys - 14 + (s.xs - 22) * 0.12) < 3) & (s.xs > 20) & (s.xs < 74), 5, "metal", 0.04)
        s.box(56, 4, 88, 11, 6, "metal", 0.05)
        s.box(60, 11, 84, 14, 3, "china", -0.2)
    thing("s_lamp", 90, 230, lamp, 23, 0.14, 20)

    def sign(s):
        s.box(62, 40, 68, 128, 3, "metal", -0.1)
        s.box(0, 0, 130, 44, 4, "teal", -0.1)
        s.box(3, 3, 127, 41, 3, "teal", -0.02)
    for name, lines in (("s_sign_town", ("HARROW", "NEW TOWN")), ("s_sign_bus", ("BUSES", ">"))):
        img = thing(name, 130, 128, sign, 24, 0.12, 24)
        letters(img, lines)
        save(img, name)

    def hut(s):  # Where the guard sat. One small room with a big window.
        s.box(6, 22, 118, 134, 2, "wood", -0.24)  # The inside, seen through the missing front.
        s.box(12, 40, 60, 78, 1, "glass", 0.1)
        for x, y, w, h in ((10, 38, 52, 2), (10, 78, 52, 3), (10, 38, 2, 42), (60, 38, 2, 42), (35, 40, 2, 38)):
            s.box(x, y, x + w, y + h, 4, "china", -0.1)
        s.box(6, 92, 66, 97, 6, "wood", 0.04)  # A desk under it, with a telephone nobody answers.
        s.box(12, 97, 16, 134, 4, "wood", -0.1)
        s.box(18, 84, 32, 92, 6, "metal", -0.12)
        s.box(15, 81, 35, 85, 7, "metal", 0)
        for y in range(48, 84, 9):  # Hooks with keys, and a coat somebody left.
            s.box(74, y, 76, y + 4, 4, "metal", 0.1)
        wide = 6 + (s.ys - 52) * 0.17  # A coat on its hook, with its sleeves hanging down.
        s.put((np.abs(s.xs - 95) < wide) & (s.ys > 52) & (s.ys < 100), 5, "green", -0.12)
        for side in (-1, 1):
            s.put((np.abs(s.xs - 95 - side * (8 + (s.ys - 54) * 0.1)) < 3) & (s.ys > 54) & (s.ys < 88), 6, "green", -0.06)
        s.box(94, 54, 96, 100, 4, "green", -0.3)
        s.box(92, 48, 98, 54, 6, "green", -0.2)
        s.box(94, 45, 96, 49, 6, "metal", 0.1)
        s.box(0, 18, 7, 134, 6, "teal", -0.06)
        s.box(117, 18, 124, 60, 6, "teal", -0.02)
        s.box(117, 124, 124, 134, 6, "teal", -0.1)
        s.box(-4, 8, 132, 20, 8, "metal", 0.02)
        s.box(6, 3, 126, 9, 7, "metal", 0.08)
    thing("s_hut", 128, 134, hut, 31, 0.42, 26)

    def barrier(s):  # The end of the road, as far as the army was concerned.
        for x in (8, 146):
            s.box(x, 22, x + 9, 76, 4, "metal", -0.06)
            s.box(x - 5, 70, x + 14, 76, 6, "grey", 0)
        pole = np.abs(s.ys - 30 - (s.xs - 80) * 0.05) < 5
        s.put(pole, 6, "china", -0.1)
        s.put(pole & (((s.xs + s.ys) // 14) % 2 == 0), 6, "ochre", -0.06)
        s.box(60, 40, 102, 66, 5, "china", -0.12)
        for k in range(3):
            s.box(65, 46 + k * 6, 97 - k * 7, 48 + k * 6, 4, "metal", -0.3)
    thing("s_barrier", 170, 76, barrier, 27, 0.2, 16)

    def rubble(s):
        for _ in range(26):
            x, w, h = s.r.randint(0, 210), s.r.randint(16, 58), s.r.randint(10, 30)
            y = 118 - int(100 * math.exp(-((x + w / 2 - 150) / 74) ** 2)) + s.r.randint(-6, 8)
            t = s.r.uniform(-0.3, 0.3)
            s.put((np.abs(s.xs - x - w / 2) < w / 2) & (np.abs(s.ys - y - (s.xs - x - w / 2) * t) < h / 2), 3 + s.r.random() * 4, s.r.choice(["grey", "grey", "rose", "green"]), s.r.uniform(-0.18, 0.02))
        s.put((s.ys > 128 - 104 * np.exp(-((s.xs - 160) / 70) ** 2) + s.n * 26) & (s.a == 0), 1, "road", -0.2)
    thing("s_rubble", 260, 130, rubble, 25, 0.4)

    def grate(s):  # A cellar window in the pavement, still warm.
        s.box(0, 0, 84, 7, 3, "metal", -0.1)
        for x in range(4, 80, 7):
            s.box(x, 1, x + 4, 6, 0, "rust", -0.3)
        s.box(0, 0, 84, 1, 5, "metal", 0.1)
    thing("s_grate", 84, 7, grate, 26)


GLYPHS = {
    "A": "0110 1001 1001 1111 1001 1001", "B": "1110 1001 1110 1001 1001 1110", "E": "1111 1000 1110 1000 1000 1111",
    "H": "1001 1001 1111 1001 1001 1001", "N": "1001 1101 1101 1011 1011 1001", "O": "0110 1001 1001 1001 1001 0110",
    "R": "1110 1001 1001 1110 1010 1001", "S": "0111 1000 0110 0001 0001 1110", "T": "1111 0110 0110 0110 0110 0110",
    "U": "1001 1001 1001 1001 1001 0110", "W": "1001 1001 1001 1011 1111 0110", ">": "0100 0010 1111 1111 0010 0100", " ": "0000 0000 0000 0000 0000 0000",
}


def letters(img, lines):
    r = random.Random(len(lines[0]))
    for k, text in enumerate(lines):
        x, y = 65 - len(text) * 6, 8 + k * 17
        for ch in text:
            for j, row in enumerate(GLYPHS[ch].split()):
                for i, on in enumerate(row):
                    if on == "1":
                        for q in range(4):
                            if r.random() > 0.12:
                                img.putpixel((x + i * 2 + q % 2, y + j * 2 + q // 2), rgb("#c9c6b8") + (255,))
            x += 12


LIMBS = [(38, 1), (76, -1), (114, 1), (152, -1), (228, -1), (266, 1), (304, -1), (342, 1), (418, 1), (456, -1), (494, -1), (532, 1)]  # Height, side.
# Every floor ends on the side where the next one begins.


def shade_bark(img, seed):
    a = np.array(img)
    h, w = a.shape[:2]
    solid = a[..., 3] > 0
    for k, c in ((3, "#4b444f"), (1, "#6d6064")):  # Light down one side.
        a[solid & ~np.roll(solid, -k, 1), :3] = rgb(c)
    a[solid & ~np.roll(solid, 2, 0) & np.roll(solid, 1, 0), :3] = rgb("#554c55")
    a[solid & (noise(w, h, 5, 30, seed, 3) > 0.62), :3] = rgb("#1f1d28")
    moss = solid & ~np.roll(solid, 3, 0) & (noise(w, h, 16, 12, seed + 1, 3) > 0.42)
    a[moss, :3] = rgb("#5b6c44")
    return Image.fromarray(a), solid


def house_tree(tones, lit):
    """It came up through the hall floor, and the house made room. Its limbs are a staircase."""
    w, h = 640, 900
    img = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(img)
    r = random.Random(12)
    ink = rgb("#2f2b37") + (255,)

    def spine(y):
        return 320 + 9 * math.sin(y * 0.011) + 5 * math.sin(y * 0.031)
    for y in range(0, 720):
        half = 24 * (1 - y / 900) + 26 * math.exp(-y / 16)
        d.ellipse([spine(y) - half, h - y - 3, spine(y) + half, h - y + 3], fill=ink)
    for k in range(-3, 4):  # Roots over the floor.
        d.line([(320 + k * 8, h - 12), (320 + k * 26, h - 1)], fill=ink, width=7)
    for high, side in LIMBS:
        x0, y0 = spine(high), h - high
        for i in range(98):
            half = 6.5 * (1 - i / 118)
            top = y0 + 2 * math.sin(i * 0.09 + high) * (i / 98) - 1
            d.ellipse([x0 + side * i - 2, top, x0 + side * i + 2, top + half * 2], fill=ink)
        for _ in range(4):
            q = r.randint(40, 96)
            branch(d, x0 + side * q, y0 + 6, r.uniform(0.2, 1.1) if side > 0 else math.pi - r.uniform(0.2, 1.1), r.randint(8, 15), 3, "#2f2b37", r, 4)
    for ang in (-2.6, -2.2, -1.85, -1.5, -1.15, -0.75, -0.45):  # The crown, out in the open air.
        branch(d, spine(660), h - 660 + r.randint(-20, 30), ang, r.randint(52, 74), 11, "#2f2b37", r, 7)
    img, solid = shade_bark(img, 4)
    d = ImageDraw.Draw(img)
    for _ in range(120):
        a, q = r.uniform(math.pi, math.tau), math.sqrt(r.random())
        x, y = 322 + math.cos(a) * 250 * q, 200 + math.sin(a) * 175 * q + r.randint(-10, 34)
        leaves(d, x, y, r.randint(14, 30), r, tones, 54, (2, 5))
        leaves(d, x + 5, y - 9, r.randint(8, 18), r, lit, 20, (2, 4))
    for high, side in LIMBS:
        leaves(d, spine(high) + side * r.randint(76, 100), h - high + 8, 11, r, tones + lit[:1], 20, (2, 4))
    save(img, "t_house")


def trees():
    """A tree that grew up through a house, one that grew through a car, and ivy."""
    lit, tones = ["#7d8a58", "#9a9258", "#b59a56"], ["#36483d", "#4a5c44", "#5f6d48", "#77784a"]
    house_tree(tones, lit)
    w, h = 260, 300
    img = Image.new("RGBA", (w, h))
    r = random.Random(9)
    branch(ImageDraw.Draw(img), 130, h, -math.pi / 2, 58, 11, "#2f2b37", r, 9)
    img, solid = shade_bark(img, 9)
    d = ImageDraw.Draw(img)
    tips = np.argwhere(solid & (np.mgrid[0:h, 0:w][0] < h * 0.5))
    for _ in range(40):
        ty, tx = tips[r.randrange(len(tips))]
        leaves(d, tx, ty, r.randint(14, 30), r, tones, 60, (2, 5))
        leaves(d, tx + 3, ty - 7, r.randint(8, 18), r, lit, 20, (2, 4))
    save(img, "t_car")
    ivy = Image.new("RGBA", (128, 40))
    d = ImageDraw.Draw(ivy)
    r = random.Random(3)
    for _ in range(30):
        x, ln = r.randrange(128), r.randint(5, 36)
        for y in range(ln):
            d.point([((x + int(math.sin(y * 0.35 + x) * 1.6)) % 128, y)], fill=rgb("#2f4234") + (255,))
            if r.random() < 0.55:
                q = (x + r.choice([-2, 1])) % 126
                d.rectangle([q, y, q + 2, y + 1], fill=rgb(r.choice(tones + ["#8b8f5a"])) + (255,))
    save(ivy, "ivy")


if __name__ == "__main__":
    for step in (sky, far, mid, near, fore, fills, wallpapers, facades, furniture, straw, street, trees):
        step()
    print("Wrote the city art to", os.path.normpath(OUT))
